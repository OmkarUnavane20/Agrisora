from datetime import datetime, timezone
from flask import Blueprint, g, jsonify, request
from database import AppNotification, WateringSchedule, db

notifications_bp = Blueprint("notifications", __name__, url_prefix="/api/notifications")


def _uid():
    return (getattr(g, "current_user_profile", None) or {}).get("uid")


def _sync_watering_reminders(user_id: str) -> None:
    """Ensures due watering schedules surface as actionable unread notifications once."""
    today = datetime.now(timezone.utc).strftime("%Y-%m-%d")
    due_schedules = WateringSchedule.query.filter(
        WateringSchedule.user_id == user_id,
        WateringSchedule.is_completed == False,  # noqa: E712
        WateringSchedule.scheduled_date <= today,
    ).all()
    if not due_schedules:
        return

    existing_titles = {
        n.title
        for n in AppNotification.query.filter_by(user_id=user_id, category="watering").all()
    }
    added = False
    for sch in due_schedules:
        title = f"Watering Due: {sch.crop_name} ({sch.scheduled_date})"
        if title not in existing_titles:
            db.session.add(
                AppNotification(
                    user_id=user_id,
                    title=title,
                    body=(
                        f"Scheduled for {sch.scheduled_date} at {sch.scheduled_time} "
                        f"({sch.duration_minutes} mins)."
                    ),
                    category="watering",
                    is_read=False,
                )
            )
            added = True
    if added:
        db.session.commit()


@notifications_bp.route("", methods=["GET"])
def list_notifications():
    user_id = _uid()
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    # Seed an initial welcome notification on first visit
    existing_count = AppNotification.query.filter_by(user_id=user_id).count()
    if existing_count == 0:
        db.session.add(
            AppNotification(
                user_id=user_id,
                title="Welcome to AgroSmart",
                body="Explore AI Crop Advisory, Disease Detection, Weather Forecast, and Farmer Marketplace.",
                category="system",
                is_read=False,
            )
        )
        db.session.commit()

    _sync_watering_reminders(user_id)

    items = (
        AppNotification.query.filter_by(user_id=user_id)
        .order_by(AppNotification.is_read.asc(), AppNotification.created_at.desc(), AppNotification.id.desc())
        .all()
    )
    unread_count = sum(1 for n in items if not n.is_read)

    return jsonify({
        "success": True,
        "data": {
            "notifications": [n.to_dict() for n in items],
            "unread_count": unread_count,
        },
        "error": None,
    })


@notifications_bp.route("/<int:notif_id>/read", methods=["PATCH"])
def toggle_notification_read(notif_id: int):
    user_id = _uid()
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    notif = AppNotification.query.filter_by(id=notif_id, user_id=user_id).first()
    if not notif:
        return jsonify({"success": False, "data": None, "error": "Notification not found."}), 404

    data = request.get_json(silent=True) or {}
    notif.is_read = bool(data.get("is_read", True))
    db.session.commit()
    return jsonify({"success": True, "data": notif.to_dict(), "error": None})


@notifications_bp.route("/read-all", methods=["POST"])
def mark_all_read():
    user_id = _uid()
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    updated = AppNotification.query.filter_by(user_id=user_id, is_read=False).update({"is_read": True})
    db.session.commit()
    return jsonify({"success": True, "data": {"marked_read": updated}, "error": None})


@notifications_bp.route("/<int:notif_id>", methods=["DELETE"])
def delete_notification(notif_id: int):
    user_id = _uid()
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    notif = AppNotification.query.filter_by(id=notif_id, user_id=user_id).first()
    if not notif:
        return jsonify({"success": False, "data": None, "error": "Notification not found."}), 404

    db.session.delete(notif)
    db.session.commit()
    return jsonify({"success": True, "data": {"deleted_id": notif_id}, "error": None})
