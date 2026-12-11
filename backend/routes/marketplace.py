import io
import math
import uuid
from flask import Blueprint, g, jsonify, request
from PIL import Image, ImageOps
from sqlalchemy import or_
from werkzeug.utils import secure_filename

from config import UPLOAD_DIR
from database import MarketplaceProduct, db

marketplace_bp = Blueprint("marketplace", __name__, url_prefix="/api/marketplace")

ALLOWED_MARKETPLACE_CATEGORIES = {
    "Grains",
    "Vegetables",
    "Fruits",
    "Pulses",
    "Oilseeds",
    "Spices",
    "Cotton & Fiber",
    "Seeds & Saplings",
    "Other",
}


def _current_user():
    return getattr(g, "current_user_profile", None) or {}


def _save_product_image(file_storage):
    if not file_storage or not file_storage.filename:
        return None, None
    ext = file_storage.filename.rsplit(".", 1)[-1].lower() if "." in file_storage.filename else ""
    if ext not in {"jpg", "jpeg", "png"}:
        return None, "Only JPG and PNG product images are supported."
    raw = file_storage.read()
    if not raw:
        return None, "Uploaded image file is empty."
    try:
        img = Image.open(io.BytesIO(raw))
        img = ImageOps.exif_transpose(img).convert("RGB")
        img.thumbnail((1024, 1024))
    except Exception:
        return None, "Invalid image file."

    UPLOAD_DIR.mkdir(parents=True, exist_ok=True)
    safe_name = secure_filename(file_storage.filename) or f"product.{ext}"
    filename = f"mkt_{uuid.uuid4().hex[:14]}_{safe_name}"
    if not filename.lower().endswith((".jpg", ".jpeg", ".png")):
        filename = f"{filename}.jpg"
    img.save(str(UPLOAD_DIR / filename), format="JPEG" if ext in {"jpg", "jpeg"} else "PNG", quality=88)
    return filename, None


@marketplace_bp.route("/products", methods=["GET"])
def list_products():
    user = _current_user()
    uid = user.get("uid")

    search = (request.args.get("q") or "").strip()
    category = (request.args.get("category") or "").strip()
    mine = (request.args.get("mine") or "").lower() == "true"
    include_unavailable = (request.args.get("include_unavailable") or "").lower() == "true"

    query = MarketplaceProduct.query
    if mine:
        if not uid:
            return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401
        query = query.filter_by(farmer_uid=uid)
    elif not include_unavailable:
        query = query.filter_by(is_available=True)

    if category and category.lower() != "all":
        query = query.filter(MarketplaceProduct.category == category)

    if search:
        pattern = f"%{search}%"
        query = query.filter(
            or_(
                MarketplaceProduct.title.ilike(pattern),
                MarketplaceProduct.description.ilike(pattern),
                MarketplaceProduct.category.ilike(pattern),
                MarketplaceProduct.farmer_name.ilike(pattern),
                MarketplaceProduct.farmer_location.ilike(pattern),
            )
        )

    products = query.order_by(MarketplaceProduct.created_at.desc(), MarketplaceProduct.id.desc()).all()
    return jsonify({
        "success": True,
        "data": [p.to_dict() for p in products],
        "error": None,
    })


@marketplace_bp.route("/products", methods=["POST"])
def create_product():
    user = _current_user()
    uid = user.get("uid")
    if not uid:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    if request.content_type and "multipart/form-data" in request.content_type:
        data = request.form
        image_file = request.files.get("image")
    else:
        data = request.get_json(silent=True) or {}
        image_file = None

    title = str(data.get("title") or "").strip()
    category = str(data.get("category") or "Other").strip()
    unit = str(data.get("unit") or "Quintal").strip()[:32] or "Quintal"
    description = str(data.get("description") or "").strip()[:1000]

    if not title or len(title) < 2 or len(title) > 160:
        return jsonify({"success": False, "data": None, "error": "Product title must be 2 to 160 characters."}), 400
    if category not in ALLOWED_MARKETPLACE_CATEGORIES:
        return jsonify({
            "success": False,
            "data": None,
            "error": f"Category must be one of: {', '.join(sorted(ALLOWED_MARKETPLACE_CATEGORIES))}.",
        }), 400

    try:
        quantity = float(data.get("quantity"))
        price = float(data.get("price_per_unit_inr"))
        if not math.isfinite(quantity) or quantity <= 0 or quantity > 1000000:
            return jsonify({"success": False, "data": None, "error": "Quantity must be greater than 0."}), 400
        if not math.isfinite(price) or price <= 0 or price > 10000000:
            return jsonify({"success": False, "data": None, "error": "Price per unit (INR) must be greater than 0."}), 400
    except (TypeError, ValueError):
        return jsonify({"success": False, "data": None, "error": "Quantity and price must be valid numbers."}), 400

    image_filename = None
    if image_file:
        image_filename, img_err = _save_product_image(image_file)
        if img_err:
            return jsonify({"success": False, "data": None, "error": img_err}), 400

    location_parts = [user.get("village") or "", user.get("district") or "", user.get("state") or ""]
    farmer_location = ", ".join(p.strip() for p in location_parts if p and str(p).strip())
    farmer_name = str(user.get("name") or "AgroSmart Farmer").strip()
    farmer_mobile = str(user.get("mobile") or data.get("contact_mobile") or "").strip()[:24]

    product = MarketplaceProduct(
        farmer_uid=uid,
        farmer_name=farmer_name,
        farmer_mobile=farmer_mobile,
        farmer_location=farmer_location or "India",
        title=title,
        category=category,
        quantity=round(quantity, 2),
        unit=unit,
        price_per_unit_inr=round(price, 2),
        description=description,
        image_filename=image_filename,
        is_available=True,
    )
    db.session.add(product)
    db.session.commit()
    return jsonify({"success": True, "data": product.to_dict(), "error": None}), 201


@marketplace_bp.route("/products/<int:product_id>", methods=["PATCH"])
def update_product(product_id: int):
    user = _current_user()
    uid = user.get("uid")
    if not uid:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    product = MarketplaceProduct.query.filter_by(id=product_id).first()
    if not product:
        return jsonify({"success": False, "data": None, "error": "Product not found."}), 404

    is_admin = user.get("role") == "admin"
    if product.farmer_uid != uid and not is_admin:
        return jsonify({"success": False, "data": None, "error": "You can only edit your own listings."}), 403

    data = request.get_json(silent=True) or {}
    if "title" in data:
        title = str(data.get("title") or "").strip()
        if not title or len(title) < 2 or len(title) > 160:
            return jsonify({"success": False, "data": None, "error": "Product title must be 2 to 160 characters."}), 400
        product.title = title
    if "category" in data:
        cat = str(data.get("category") or "").strip()
        if cat not in ALLOWED_MARKETPLACE_CATEGORIES:
            return jsonify({"success": False, "data": None, "error": "Invalid category."}), 400
        product.category = cat
    if "unit" in data:
        product.unit = str(data.get("unit") or "Quintal").strip()[:32] or "Quintal"
    if "description" in data:
        product.description = str(data.get("description") or "").strip()[:1000]
    if "is_available" in data:
        product.is_available = bool(data["is_available"])
    if "quantity" in data:
        try:
            qty = float(data["quantity"])
            if not math.isfinite(qty) or qty <= 0:
                return jsonify({"success": False, "data": None, "error": "Quantity must be greater than 0."}), 400
            product.quantity = round(qty, 2)
        except (TypeError, ValueError):
            return jsonify({"success": False, "data": None, "error": "Invalid quantity."}), 400
    if "price_per_unit_inr" in data:
        try:
            price = float(data["price_per_unit_inr"])
            if not math.isfinite(price) or price <= 0:
                return jsonify({"success": False, "data": None, "error": "Price must be greater than 0."}), 400
            product.price_per_unit_inr = round(price, 2)
        except (TypeError, ValueError):
            return jsonify({"success": False, "data": None, "error": "Invalid price_per_unit_inr."}), 400

    db.session.commit()
    return jsonify({"success": True, "data": product.to_dict(), "error": None})


@marketplace_bp.route("/products/<int:product_id>", methods=["DELETE"])
def delete_product(product_id: int):
    user = _current_user()
    uid = user.get("uid")
    if not uid:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    product = MarketplaceProduct.query.filter_by(id=product_id).first()
    if not product:
        return jsonify({"success": False, "data": None, "error": "Product not found."}), 404

    is_admin = user.get("role") == "admin"
    if product.farmer_uid != uid and not is_admin:
        return jsonify({"success": False, "data": None, "error": "You can only delete your own listings."}), 403

    db.session.delete(product)
    db.session.commit()
    return jsonify({"success": True, "data": {"deleted_id": product_id}, "error": None})
