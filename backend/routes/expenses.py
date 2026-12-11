import math
import re
from datetime import datetime, timezone
from flask import Blueprint, g, jsonify, request
from database import FarmExpense, db

expenses_bp = Blueprint("expenses", __name__, url_prefix="/api/expenses")

ALLOWED_CATEGORIES = {
    "Seeds",
    "Fertilizers",
    "Pesticides",
    "Irrigation",
    "Labor",
    "Equipment",
    "Transport",
    "Other",
}
_DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")


def _uid():
    return (getattr(g, "current_user_profile", None) or {}).get("uid")


@expenses_bp.route("", methods=["GET"])
def list_expenses():
    user_id = _uid()
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    category = (request.args.get("category") or "").strip()
    crop_name = (request.args.get("crop_name") or "").strip()

    query = FarmExpense.query.filter_by(user_id=user_id)
    if category and category.lower() != "all":
        query = query.filter(FarmExpense.category == category)
    if crop_name:
        query = query.filter(FarmExpense.crop_name.ilike(f"%{crop_name}%"))

    items = query.order_by(FarmExpense.expense_date.desc(), FarmExpense.id.desc()).all()
    total_inr = round(sum(float(i.amount_inr) for i in items), 2)

    by_category = {}
    for item in items:
        by_category[item.category] = round(by_category.get(item.category, 0.0) + float(item.amount_inr), 2)

    return jsonify({
        "success": True,
        "data": {
            "expenses": [i.to_dict() for i in items],
            "total_expenses_inr": total_inr,
            "count": len(items),
            "by_category": by_category,
        },
        "error": None,
    })


@expenses_bp.route("", methods=["POST"])
def create_expense():
    user_id = _uid()
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    data = request.get_json(silent=True) or {}
    title = str(data.get("title") or "").strip()
    category = str(data.get("category") or "Other").strip()
    crop_name = str(data.get("crop_name") or "").strip()[:120]
    expense_date = str(data.get("expense_date") or datetime.now(timezone.utc).strftime("%Y-%m-%d")).strip()
    notes = str(data.get("notes") or "").strip()[:500]

    if not title or len(title) < 2 or len(title) > 160:
        return jsonify({"success": False, "data": None, "error": "Title must be between 2 and 160 characters."}), 400
    if category not in ALLOWED_CATEGORIES:
        return jsonify({"success": False, "data": None, "error": f"Category must be one of: {', '.join(sorted(ALLOWED_CATEGORIES))}."}), 400
    if not _DATE_RE.fullmatch(expense_date):
        return jsonify({"success": False, "data": None, "error": "Expense date must be YYYY-MM-DD."}), 400

    try:
        amount_inr = float(data.get("amount_inr"))
        if not math.isfinite(amount_inr) or amount_inr <= 0 or amount_inr > 100000000:
            return jsonify({"success": False, "data": None, "error": "Amount (INR) must be greater than 0."}), 400
    except (TypeError, ValueError):
        return jsonify({"success": False, "data": None, "error": "Enter a valid numerical amount in INR."}), 400

    item = FarmExpense(
        user_id=user_id,
        title=title,
        category=category,
        crop_name=crop_name,
        amount_inr=round(amount_inr, 2),
        expense_date=expense_date,
        notes=notes,
    )
    db.session.add(item)
    db.session.commit()
    return jsonify({"success": True, "data": item.to_dict(), "error": None}), 201


@expenses_bp.route("/<int:expense_id>", methods=["PATCH"])
def update_expense(expense_id: int):
    user_id = _uid()
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    item = FarmExpense.query.filter_by(id=expense_id, user_id=user_id).first()
    if not item:
        return jsonify({"success": False, "data": None, "error": "Expense record not found."}), 404

    data = request.get_json(silent=True) or {}
    if "title" in data:
        title = str(data.get("title") or "").strip()
        if not title or len(title) < 2 or len(title) > 160:
            return jsonify({"success": False, "data": None, "error": "Title must be 2 to 160 characters."}), 400
        item.title = title
    if "category" in data:
        cat = str(data.get("category") or "").strip()
        if cat not in ALLOWED_CATEGORIES:
            return jsonify({"success": False, "data": None, "error": "Invalid expense category."}), 400
        item.category = cat
    if "crop_name" in data:
        item.crop_name = str(data.get("crop_name") or "").strip()[:120]
    if "expense_date" in data:
        d_str = str(data.get("expense_date") or "").strip()
        if not _DATE_RE.fullmatch(d_str):
            return jsonify({"success": False, "data": None, "error": "Expense date must be YYYY-MM-DD."}), 400
        item.expense_date = d_str
    if "notes" in data:
        item.notes = str(data.get("notes") or "").strip()[:500]
    if "amount_inr" in data:
        try:
            amt = float(data["amount_inr"])
            if not math.isfinite(amt) or amt <= 0 or amt > 100000000:
                return jsonify({"success": False, "data": None, "error": "Amount (INR) must be greater than 0."}), 400
            item.amount_inr = round(amt, 2)
        except (TypeError, ValueError):
            return jsonify({"success": False, "data": None, "error": "Invalid amount_inr."}), 400

    db.session.commit()
    return jsonify({"success": True, "data": item.to_dict(), "error": None})


@expenses_bp.route("/<int:expense_id>", methods=["DELETE"])
def delete_expense(expense_id: int):
    user_id = _uid()
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    item = FarmExpense.query.filter_by(id=expense_id, user_id=user_id).first()
    if not item:
        return jsonify({"success": False, "data": None, "error": "Expense record not found."}), 404

    db.session.delete(item)
    db.session.commit()
    return jsonify({"success": True, "data": {"deleted_id": expense_id}, "error": None})


@expenses_bp.route("/calculate", methods=["POST"])
def calculate_profit_loss():
    user_id = _uid()
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    data = request.get_json(silent=True) or {}
    crop_filter = str(data.get("crop_name") or "").strip()

    try:
        expected_yield = float(data.get("expected_yield", 0))
        selling_price = float(data.get("selling_price_per_unit", 0))
        extra_cost = float(data.get("additional_cost", 0) or 0)
        if any(not math.isfinite(v) or v < 0 for v in (expected_yield, selling_price, extra_cost)):
            return jsonify({"success": False, "data": None, "error": "Yield, selling price, and costs must be non-negative numbers."}), 400
    except (TypeError, ValueError):
        return jsonify({"success": False, "data": None, "error": "Invalid numerical inputs for calculation."}), 400

    query = FarmExpense.query.filter_by(user_id=user_id)
    if crop_filter:
        query = query.filter(FarmExpense.crop_name.ilike(f"%{crop_filter}%"))
    saved_total = sum(float(i.amount_inr) for i in query.all())

    total_expenses = round(saved_total + extra_cost, 2)
    gross_revenue = round(expected_yield * selling_price, 2)
    net_profit = round(gross_revenue - total_expenses, 2)
    roi_pct = round((net_profit / total_expenses) * 100, 2) if total_expenses > 0 else 0.0
    break_even_price = round(total_expenses / expected_yield, 2) if expected_yield > 0 else 0.0

    return jsonify({
        "success": True,
        "data": {
            "saved_expenses_inr": round(saved_total, 2),
            "additional_cost_inr": round(extra_cost, 2),
            "total_expenses_inr": total_expenses,
            "expected_yield": round(expected_yield, 2),
            "selling_price_per_unit_inr": round(selling_price, 2),
            "gross_revenue_inr": gross_revenue,
            "net_profit_inr": net_profit,
            "is_profit": net_profit >= 0,
            "roi_pct": roi_pct,
            "break_even_price_inr": break_even_price,
        },
        "error": None,
    })
