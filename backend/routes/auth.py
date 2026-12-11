import io
import logging
import re
import uuid
from functools import wraps
from typing import Any, Dict, Optional

from flask import Blueprint, current_app, g, jsonify, request
from PIL import Image, ImageOps
from werkzeug.utils import secure_filename

from config import UPLOAD_DIR
from services.firebase_service import (
    create_farmer_profile,
    get_admin_metrics,
    get_user_profile,
    list_all_farmers,
    update_farmer_status,
    update_user_profile,
    verify_id_token,
)

logger = logging.getLogger(__name__)

auth_bp = Blueprint("auth", __name__, url_prefix="/api")
EMAIL_PATTERN = re.compile(r"^[^\s@]+@[^\s@]+\.[^\s@]+$")
MOBILE_PATTERN = re.compile(r"^\+?[0-9]{10,15}$")


def _error(message: str, status: int = 400):
    return jsonify({"success": False, "data": None, "error": message}), status


def _success(data: Any = None, status: int = 200, message: Optional[str] = None):
    response = {"success": True, "data": data, "error": None}
    if message:
        response["message"] = message
    return jsonify(response), status


def authenticate_request():
    """
    Extracts Bearer token from the Authorization header,
    verifies it using the Firebase Admin SDK,
    retrieves the user's Firestore profile,
    and enforces account status checks.
    """
    header = request.headers.get("Authorization", "")
    scheme, _, token = header.partition(" ")
    if scheme.lower() != "bearer" or not token.strip():
        return _error("Authentication required. Please provide a valid Firebase ID token.", 401)

    try:
        decoded_token = verify_id_token(token.strip())
    except Exception as e:
        logger.warning(f"Firebase token verification failed: {e}")
        return _error("Invalid or expired session. Please log in again.", 401)

    uid = decoded_token.get("uid")
    if not uid:
        return _error("Malformed authentication token.", 401)

    profile = get_user_profile(uid)
    if profile is None:
        # User is authenticated in Firebase Auth, but Firestore profile document doesn't exist yet
        g.firebase_user = decoded_token
        g.current_user_profile = {
            "uid": uid,
            "email": decoded_token.get("email"),
            "role": decoded_token.get("role", "pending"),
            "status": "pending",
        }
        return None

    # Check account status
    status = profile.get("status", "active")
    if status == "disabled":
        return _error("Your account has been deactivated. Please contact the administrator.", 403)

    g.firebase_user = decoded_token
    g.current_user_profile = profile
    return None


def require_auth(view):
    """Decorator requiring a valid Firebase authenticated user with an active account."""
    @wraps(view)
    def wrapped(*args, **kwargs):
        failure = authenticate_request()
        if failure:
            return failure
        return view(*args, **kwargs)

    return wrapped


def require_role(required_role: str):
    """Decorator ensuring the authenticated user has a specific role ('farmer' or 'admin')."""
    def decorator(view):
        @wraps(view)
        def wrapped(*args, **kwargs):
            failure = authenticate_request()
            if failure:
                return failure
            profile = getattr(g, "current_user_profile", {})
            user_role = profile.get("role")
            if user_role != required_role:
                return _error(f"Access denied. Requires {required_role} privileges.", 403)
            return view(*args, **kwargs)

        return wrapped
    return decorator


def require_admin(view):
    """
    Decorator requiring verified Administrator privileges.
    Checks custom claim 'admin' == True or role == 'admin' in Firestore.
    """
    @wraps(view)
    def wrapped(*args, **kwargs):
        failure = authenticate_request()
        if failure:
            return failure
        fb_user = getattr(g, "firebase_user", {})
        profile = getattr(g, "current_user_profile", {})
        is_admin_claim = fb_user.get("admin") is True
        is_admin_role = profile.get("role") == "admin"

        if not (is_admin_claim or is_admin_role):
            return _error("Access denied. Administrator privileges required.", 403)
        return view(*args, **kwargs)

    return wrapped


# =====================================================================
# Authentication Endpoints
# =====================================================================

@auth_bp.post("/auth/register")
def register_farmer():
    """
    POST /api/auth/register
    Creates a new farmer profile in Firestore after Firebase Authentication.
    Requirements:
    - User has signed up via Firebase Auth on Flutter and obtained an ID token.
    - Token is sent in the Authorization header.
    - Flutter supplies: name, mobile, village, district, state.
    - CRITICAL: Frontend CANNOT choose role. Backend assigns role='farmer', status='active'.
    """
    header = request.headers.get("Authorization", "")
    scheme, _, token = header.partition(" ")
    if scheme.lower() != "bearer" or not token.strip():
        return _error("Firebase authorization token is required to register profile.", 401)

    try:
        decoded_token = verify_id_token(token.strip())
    except Exception as e:
        logger.warning(f"Registration token verification error: {e}")
        return _error("Invalid or expired Firebase token.", 401)

    uid = decoded_token.get("uid")
    token_email = decoded_token.get("email", "").strip().lower()
    if not uid:
        return _error("Invalid token payload.", 401)

    data = request.get_json(silent=True) or {}

    raw_name = data.get("name") or data.get("full_name") or ""
    raw_mobile = data.get("mobile") or data.get("mobile_number") or ""
    raw_email = (data.get("email") or token_email).strip().lower()
    village = data.get("village", "").strip()
    district = data.get("district", "").strip()
    state = data.get("state", "Maharashtra").strip() or "Maharashtra"

    name = raw_name.strip()
    mobile = raw_mobile.strip()

    if not name or len(name) < 2 or len(name) > 120:
        return _error("Enter a valid full name between 2 and 120 characters.", 400)
    if not raw_email or not EMAIL_PATTERN.fullmatch(raw_email):
        return _error("Enter a valid email address.", 400)
    if not mobile or not MOBILE_PATTERN.fullmatch(mobile):
        return _error("Enter a valid mobile number with 10 to 15 digits.", 400)

    # Check if profile already exists in Firestore
    existing_profile = get_user_profile(uid)
    if existing_profile and existing_profile.get("role") != "pending":
        return _error("A user profile for this account already exists.", 409)

    # Automatically and strictly assign role as "farmer" and status as "active"
    profile = create_farmer_profile(
        uid=uid,
        email=raw_email,
        name=name,
        mobile=mobile,
        village=village,
        district=district,
        state=state,
    )

    return _success(data={"user": profile}, status=201, message="Farmer registration successful.")


@auth_bp.get("/auth/profile")
@require_auth
def get_current_profile():
    """
    GET /api/auth/profile
    Retrieves the currently authenticated user's profile from Firestore.
    Verifies that the account is active.
    """
    profile = getattr(g, "current_user_profile", None)
    if not profile:
        return _error("Profile not found. Please complete registration.", 404)

    return _success(data={"user": profile})


@auth_bp.patch("/auth/profile")
@require_auth
def update_current_profile():
    """
    PATCH /api/auth/profile
    Allows an authenticated user to update their own safe profile fields
    (name, mobile, village, district, state). Role, status, and uid cannot be changed.
    """
    profile = getattr(g, "current_user_profile", None)
    if not profile or profile.get("role") == "pending":
        return _error("Profile not found. Please complete registration.", 404)

    uid = profile.get("uid")
    data = request.get_json(silent=True) or {}
    updates: Dict[str, Any] = {}

    if "name" in data or "full_name" in data:
        name = str(data.get("name") if "name" in data else data.get("full_name") or "").strip()
        if len(name) < 2 or len(name) > 120:
            return _error("Enter a valid full name between 2 and 120 characters.", 400)
        updates["name"] = name

    if "mobile" in data or "mobile_number" in data:
        mobile = str(data.get("mobile") if "mobile" in data else data.get("mobile_number") or "").strip()
        mobile = re.sub(r"[\s\-]", "", mobile)
        if mobile and not MOBILE_PATTERN.fullmatch(mobile):
            return _error("Enter a valid mobile number with 10 to 15 digits.", 400)
        updates["mobile"] = mobile

    if "village" in data:
        updates["village"] = str(data.get("village") or "").strip()[:120]

    if "district" in data:
        updates["district"] = str(data.get("district") or "").strip()[:120]

    if "state" in data:
        state = str(data.get("state") or "").strip()[:120]
        updates["state"] = state or "Maharashtra"

    if not updates:
        return _error("No valid profile fields provided to update.", 400)

    ok, err, updated = update_user_profile(uid, updates)
    if not ok:
        return _error(err or "Failed to update profile.", 400)

    return _success(data={"user": updated}, message="Profile updated successfully.")


@auth_bp.post("/auth/profile/photo")
@require_auth
def upload_profile_photo():
    """
    POST /api/auth/profile/photo
    Uploads and validates a JPG/PNG profile avatar image and saves photo_url on the user profile.
    """
    profile = getattr(g, "current_user_profile", None)
    if not profile or profile.get("role") == "pending":
        return _error("Profile not found. Please complete registration.", 404)

    if "image" not in request.files:
        return _error("No image file provided.", 400)
    file = request.files["image"]
    if not file.filename:
        return _error("No image file provided.", 400)

    ext = file.filename.rsplit(".", 1)[-1].lower() if "." in file.filename else ""
    if ext not in {"jpg", "jpeg", "png"}:
        return _error("Only JPG and PNG image formats are supported.", 400)

    raw_bytes = file.read()
    if not raw_bytes:
        return _error("Uploaded image file is empty.", 400)

    try:
        pil_img = Image.open(io.BytesIO(raw_bytes))
        pil_img = ImageOps.exif_transpose(pil_img).convert("RGB")
        pil_img.thumbnail((512, 512))
    except Exception:
        return _error("Invalid image file. Please select a valid JPG or PNG photo.", 400)

    UPLOAD_DIR.mkdir(parents=True, exist_ok=True)
    safe_name = secure_filename(file.filename) or f"avatar.{ext}"
    filename = f"avatar_{profile['uid']}_{uuid.uuid4().hex[:12]}_{safe_name}"
    if not filename.lower().endswith((".jpg", ".jpeg", ".png")):
        filename = f"{filename}.jpg"
    target = UPLOAD_DIR / filename
    pil_img.save(str(target), format="JPEG" if ext in {"jpg", "jpeg"} else "PNG", quality=88)

    photo_url = f"/uploads/{filename}"
    ok, err, updated = update_user_profile(profile["uid"], {"photo_url": photo_url})
    if not ok:
        return _error(err or "Failed to save profile photo.", 400)

    return _success(data={"user": updated, "photo_url": photo_url}, message="Profile photo updated.")


@auth_bp.get("/auth/admin/verify")
@require_admin
def verify_admin_status():
    """
    GET /api/auth/admin/verify
    Verifies that the caller is an active administrator.
    Validates Firebase custom claims and Firestore admin document.
    """
    profile = getattr(g, "current_user_profile", {})
    return _success(
        data={
            "admin": True,
            "uid": profile.get("uid"),
            "email": profile.get("email"),
            "name": profile.get("name", "Administrator"),
            "status": profile.get("status", "active"),
        },
        message="Admin credentials verified successfully.",
    )


# =====================================================================
# Administrator Management Endpoints
# =====================================================================

@auth_bp.patch("/admin/farmers/<uid>/status")
@require_admin
def change_farmer_status(uid: str):
    """
    PATCH /api/admin/farmers/<uid>/status
    Admin-only: updates a farmer's account status ('active' or 'disabled').
    """
    data = request.get_json(silent=True) or {}
    new_status = str(data.get("status", "")).strip().lower()

    if new_status not in ["active", "disabled"]:
        return _error("Status must be either 'active' or 'disabled'.", 400)

    success, error_msg = update_farmer_status(uid, new_status)
    if not success:
        return _error(error_msg or "Failed to update farmer status.", 400)

    updated_profile = get_user_profile(uid)
    return _success(
        data={"user": updated_profile},
        message=f"Farmer account status updated to '{new_status}' successfully.",
    )


@auth_bp.get("/admin/farmers")
@require_admin
def get_all_farmers():
    """
    GET /api/admin/farmers
    Admin-only: Lists all registered farmers.
    """
    raw_limit = request.args.get("limit", "100")
    try:
        limit = max(1, min(int(raw_limit), 500))
    except (TypeError, ValueError):
        return _error("Query parameter 'limit' must be an integer.", 400)
    farmers = list_all_farmers(limit=limit)
    return _success(data={"farmers": farmers, "count": len(farmers)})


@auth_bp.get("/admin/metrics")
@require_admin
def get_system_metrics():
    """
    GET /api/admin/metrics
    Admin-only: Returns user statistics (total, active, disabled).
    """
    metrics = get_admin_metrics()
    return _success(data=metrics)
