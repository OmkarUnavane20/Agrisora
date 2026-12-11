from flask import Blueprint, g, request, jsonify
from services.gemini_service import generate_chat_reply
from database import db, ChatHistory

chatbot_bp = Blueprint("chatbot", __name__, url_prefix="/api/chat")


@chatbot_bp.route("", methods=["POST"])
def chat():
    data = request.get_json(silent=True) or {}
    raw_message = data.get("message")
    message = raw_message.strip() if isinstance(raw_message, str) else ""
    lang = request.args.get("lang") or data.get("lang", "en")
    if lang not in ["en", "mr", "hi"]:
        lang = "en"

    history = data.get("history", [])
    device_id = data.get("device_id")
    user_id = (getattr(g, "current_user_profile", None) or {}).get("uid")

    if not message:
        return jsonify({"success": False, "data": None, "error": "Message content cannot be empty."}), 400
    if len(message) > 2000:
        return jsonify({"success": False, "data": None, "error": "Message is too long (max 2000 characters)."}), 400

    reply = generate_chat_reply(message, lang, history)

    # Save to ChatHistory
    try:
        user_msg = ChatHistory(user_id=user_id, device_id=device_id, role="user", message=message, lang=lang)
        model_msg = ChatHistory(user_id=user_id, device_id=device_id, role="model", message=reply, lang=lang)
        db.session.add(user_msg)
        db.session.add(model_msg)
        db.session.commit()
    except Exception as db_err:
        db.session.rollback()
        print(f"Chat save note: {db_err}")

    return jsonify({
        "success": True,
        "data": {
            "reply": reply,
            "lang": lang
        },
        "error": None
    })


@chatbot_bp.route("/history", methods=["GET"])
def get_chat_history():
    user_id = (getattr(g, "current_user_profile", None) or {}).get("uid")
    device_id = request.args.get("device_id")
    try:
        limit = max(1, min(int(request.args.get("limit", 40)), 100))
    except (TypeError, ValueError):
        return jsonify({"success": False, "data": None, "error": "Invalid limit parameter."}), 400

    query = ChatHistory.query
    if user_id:
        query = query.filter_by(user_id=user_id)
    elif device_id:
        query = query.filter_by(device_id=device_id)
    else:
        return jsonify({"success": True, "data": [], "error": None})

    # Fetch most recent `limit` messages, then return in chronological order
    records = query.order_by(ChatHistory.timestamp.desc(), ChatHistory.id.desc()).limit(limit).all()
    records.reverse()
    return jsonify({
        "success": True,
        "data": [r.to_dict() for r in records],
        "error": None
    })


@chatbot_bp.route("/history", methods=["DELETE"])
def clear_chat_history():
    user_id = (getattr(g, "current_user_profile", None) or {}).get("uid")
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401
    deleted = ChatHistory.query.filter_by(user_id=user_id).delete()
    db.session.commit()
    return jsonify({"success": True, "data": {"deleted": deleted}, "error": None})
