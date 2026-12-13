import math
import re
from flask import Blueprint, g, request, jsonify
from database import db, WateringSchedule
from services.weather_service import WeatherServiceUnavailableError, fetch_weather_from_api

irrigation_bp = Blueprint("irrigation", __name__, url_prefix="/api/irrigation")

# Critical soil moisture thresholds (%) for major crops
CROP_THRESHOLDS = {
    "rice": {"min": 60, "max": 85, "name": {"en": "Rice (Paddy)", "mr": "भात (धान)", "hi": "धान (चावल)"}},
    "wheat": {"min": 40, "max": 65, "name": {"en": "Wheat", "mr": "गहू", "hi": "गेहूं"}},
    "maize": {"min": 40, "max": 65, "name": {"en": "Maize", "mr": "मका", "hi": "मक्का"}},
    "cotton": {"min": 35, "max": 60, "name": {"en": "Cotton", "mr": "कापूस", "hi": "कपास"}},
    "sugarcane": {"min": 55, "max": 75, "name": {"en": "Sugarcane", "mr": "ऊस", "hi": "गन्ना"}},
    "tomato": {"min": 45, "max": 70, "name": {"en": "Tomato", "mr": "टोमॅटो", "hi": "टमाटर"}},
    "potato": {"min": 45, "max": 70, "name": {"en": "Potato", "mr": "बटाटा", "hi": "आलू"}},
    "banana": {"min": 55, "max": 75, "name": {"en": "Banana", "mr": "केळी", "hi": "केला"}},
    "grapes": {"min": 40, "max": 60, "name": {"en": "Grapes", "mr": "द्राक्षे", "hi": "अंगूर"}},
    "chickpea": {"min": 30, "max": 50, "name": {"en": "Chickpea (Gram)", "mr": "हरभरा", "hi": "चना"}},
    "soybean": {"min": 40, "max": 65, "name": {"en": "Soybean", "mr": "सोयाबीन", "hi": "सोयाबीन"}},
    "onion": {"min": 45, "max": 65, "name": {"en": "Onion", "mr": "कांदा", "hi": "प्याज"}},
}

STATUS_TRANSLATIONS = {
    "irrigate_now": {
        "en": "Irrigate Now",
        "mr": "आत्ताच पाणी द्या",
        "hi": "अभी सिंचाई करें"
    },
    "irrigate_later": {
        "en": "Irrigate Later",
        "mr": "नंतर पाणी द्या",
        "hi": "बाद में सिंचाई करें"
    },
    "no_irrigation": {
        "en": "No Irrigation Needed",
        "mr": "पाण्याची गरज नाही",
        "hi": "सिंचाई की आवश्यकता नहीं है"
    }
}

DISCLAIMER = {
    "en": "Advisory Notice: This recommendation is for decision support only and does not control any electrical or pumping equipment. Always inspect soil condition manually before watering.",
    "mr": "सल्लागार सूचना: ही शिफारस केवळ निर्णय समर्थनासाठी आहे आणि कोणत्याही पंप किंवा उपकरणांचे स्वयंचलित नियंत्रण करत नाही. पाणी देण्यापूर्वी शेतातील वाफसा प्रत्यक्ष तपासा.",
    "hi": "सलाह सूचना: यह सिफारिश केवल निर्णय सहायता के लिए है और किसी पंप उपकरण को स्वचालित नियंत्रित नहीं करती है। सिंचाई से पूर्व खेत की नमी की स्वयं जांच करें।"
}

@irrigation_bp.route("/suggest", methods=["POST"])
def suggest_irrigation():
    data = request.get_json(silent=True) or {}
    lang = request.args.get("lang") or data.get("lang", "en")
    if lang not in ["en", "mr", "hi"]:
        lang = "en"
        
    crop_input = str(data.get("crop", "wheat")).strip().lower()
    try:
        soil_moisture = float(data.get("soil_moisture", data.get("moisture", -1)))
    except (TypeError, ValueError):
        return jsonify({"success": False, "data": None, "error": "Invalid soil moisture value."}), 400
        
    if not (0 <= soil_moisture <= 100) or not math.isfinite(soil_moisture):
        return jsonify({"success": False, "data": None, "error": "Soil moisture must be between 0% and 100%."}), 400

    try:
        lat = float(data.get("lat", 19.9975) if data.get("lat") is not None else 19.9975)
        lon = float(data.get("lon", 73.7898) if data.get("lon") is not None else 73.7898)
        if not (math.isfinite(lat) and math.isfinite(lon) and -90 <= lat <= 90 and -180 <= lon <= 180):
            raise ValueError("Out of bounds")
    except (TypeError, ValueError):
        return jsonify({"success": False, "data": None, "error": "Invalid latitude or longitude."}), 400
    
    # Threshold lookup
    thresholds = CROP_THRESHOLDS.get(crop_input, {"min": 40, "max": 65, "name": {"en": crop_input.capitalize(), "mr": crop_input, "hi": crop_input}})
    min_moisture = thresholds["min"]
    max_moisture = thresholds["max"]
    crop_display = thresholds["name"].get(lang, thresholds["name"]["en"])
    
    # Current Weather & Rain forecast (degrade gracefully if weather provider offline)
    try:
        weather = fetch_weather_from_api(lat, lon, lang)
        rain_info = weather.get("rain_forecast_24h", {})
        rain_expected = rain_info.get("expected", False)
        rain_prob = rain_info.get("probability", 0)
        rain_mm = rain_info.get("amount_mm", 0.0)
        current_temp = weather.get("temp", 28.0)
    except WeatherServiceUnavailableError:
        weather = {}
        rain_expected = False
        rain_prob = 0
        rain_mm = 0.0
        current_temp = 28.0
    
    reasons = []
    
    # Decision Matrix
    if soil_moisture >= max_moisture:
        status_key = "no_irrigation"
        if lang == "mr":
            reasons.append(f"मातीतील ओलावा ({soil_moisture}%) पिकाच्या कमाल मर्यादेपेक्षा ({max_moisture}%) जास्त आहे.")
            reasons.append("अतिरिक्त पाणी दिल्यास मुळांना ऑक्सिजन कमी पडून मुळकुजव्या रोगाची शक्यता वाढते.")
        elif lang == "hi":
            reasons.append(f"मिट्टी की नमी ({soil_moisture}%) फसल की ऊपरी सीमा ({max_moisture}%) से अधिक है।")
            reasons.append("अतिरिक्त पानी देने से जड़ों में सड़न और फफूंद जनित रोगों का खतरा बढ़ जाता है।")
        else:
            reasons.append(f"Current soil moisture ({soil_moisture}%) is above the upper threshold ({max_moisture}%).")
            reasons.append("Further watering will cause root waterlogging and increase susceptibility to fungal decay.")
            
    elif rain_expected and rain_prob >= 50:
        if soil_moisture < (min_moisture - 15):
            status_key = "irrigate_now"
            if lang == "mr":
                reasons.append(f"मातीतील ओलावा ({soil_moisture}%) अत्यंत कमी पातळीवर पोहोचला आहे.")
                reasons.append(f"पुढील २४ तासांत पावसाची {rain_prob}% शक्यता असली तरी रोपांना तत्काळ हलके पाणी देणे आवश्यक आहे.")
            elif lang == "hi":
                reasons.append(f"मिट्टी की नमी ({soil_moisture}%) अत्यंत कम स्तर पर पहुंच गई है।")
                reasons.append(f"अगले 24 घंटों में बारिश की {rain_prob}% संभावना के बावजूद फसल को तनाव से बचाने के लिए हल्की सिंचाई आवश्यक है।")
            else:
                reasons.append(f"Soil moisture ({soil_moisture}%) has dropped critically below safety levels.")
                reasons.append(f"Although rain ({rain_prob}%) is forecast within 24h, light irrigation is necessary to relieve drought stress.")
        else:
            status_key = "irrigate_later"
            if lang == "mr":
                reasons.append(f"पुढील २४ तासांत पावसाचा अंदाज ({rain_prob}% शक्यता, अंदाजे {rain_mm} मिमी पाऊस) आहे.")
                reasons.append(f"सध्याचा ओलावा ({soil_moisture}%) पुरेसा असल्याने पाऊस होईपर्यंत पाणी देणे पुढे ढकला.")
            elif lang == "hi":
                reasons.append(f"अगले 24 घंटों में वर्षा की संभावना ({rain_prob}% संभावना, लगभग {rain_mm} मिमी) है।")
                reasons.append(f"वर्तमान नमी ({soil_moisture}%) पौधों को जीवित रखने में सक्षम है, अतः बारिश की प्रतीक्षा करें।")
            else:
                reasons.append(f"Rainfall is forecast in the next 24 hours ({rain_prob}% chance, ~{rain_mm} mm expected).")
                reasons.append(f"Current soil moisture ({soil_moisture}%) is adequate until rainfall arrives, avoiding water wastage.")
                
    elif soil_moisture < min_moisture:
        status_key = "irrigate_now"
        if lang == "mr":
            reasons.append(f"{crop_display} पिकासाठी शिफारशीत किमान ओलावा {min_moisture}% आहे, परंतु सद्यस्थितीत ओलावा केवळ {soil_moisture}% आहे.")
            reasons.append(f"हवामानातील तापमान ({current_temp}°C) असल्याने बाष्पीभवन वेगाने होत आहे; तात्काळ पाणी द्या.")
        elif lang == "hi":
            reasons.append(f"{crop_display} के लिए अनुशंसित न्यूनतम नमी {min_moisture}% है, लेकिन वर्तमान में केवल {soil_moisture}% नमी है।")
            reasons.append(f"तापमान ({current_temp}°C) होने के कारण वाष्पीकरण बढ़ रहा है, इसलिए तुरंत सिंचाई करें।")
        else:
            reasons.append(f"Soil moisture ({soil_moisture}%) is below the critical threshold ({min_moisture}%) for {crop_display}.")
            reasons.append(f"Ambient temperature ({current_temp}°C) promotes high evapotranspiration; prompt irrigation recommended.")
            
    else:
        status_key = "no_irrigation"
        if lang == "mr":
            reasons.append(f"सध्याचा ओलावा ({soil_moisture}%) हा {crop_display} पिकाच्या आदर्श श्रेणीत ({min_moisture}% ते {max_moisture}%) आहे.")
            reasons.append("मातीमध्ये पिकाच्या वाढीसाठी अनुकूल वाफसा स्थिती आहे.")
        elif lang == "hi":
            reasons.append(f"वर्तमान नमी ({soil_moisture}%) {crop_display} के लिए अनुकूल श्रेणी ({min_moisture}% - {max_moisture}%) में है।")
            reasons.append("मिट्टी में फसल की वृद्धि के लिए पर्याप्त नमी उपलब्ध है।")
        else:
            reasons.append(f"Soil moisture ({soil_moisture}%) is within optimal range ({min_moisture}% - {max_moisture}%) for {crop_display}.")
            reasons.append("Soil currently maintains adequate water tension for healthy transpiration.")

    return jsonify({
        "success": True,
        "data": {
            "crop": crop_display,
            "crop_key": crop_input,
            "soil_moisture": soil_moisture,
            "min_threshold": min_moisture,
            "max_threshold": max_moisture,
            "status_code": status_key,
            "status": STATUS_TRANSLATIONS[status_key][lang],
            "status_en": STATUS_TRANSLATIONS[status_key]["en"],
            "reasons": reasons,
            "weather_summary": {
                "temp": current_temp,
                "humidity": weather.get("humidity"),
                "rain_expected_24h": rain_expected,
                "rain_prob": rain_prob
            },
            "disclaimer": DISCLAIMER[lang]
        },
        "error": None
    })

@irrigation_bp.route("/crops", methods=["GET"])
def list_irrigation_crops():
    lang = request.args.get("lang", "en")
    result = []
    for key, val in CROP_THRESHOLDS.items():
        result.append({
            "key": key,
            "name": val["name"].get(lang, val["name"]["en"]),
            "min_threshold": val["min"],
            "max_threshold": val["max"]
        })
    return jsonify({"success": True, "data": result, "error": None})


_DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
_TIME_RE = re.compile(r"^([01]\d|2[0-3]):[0-5]\d$")


@irrigation_bp.route("/schedules", methods=["GET"])
def list_watering_schedules():
    user_id = (getattr(g, "current_user_profile", None) or {}).get("uid")
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401
    items = (
        WateringSchedule.query.filter_by(user_id=user_id)
        .order_by(WateringSchedule.is_completed.asc(), WateringSchedule.scheduled_date.asc(), WateringSchedule.scheduled_time.asc())
        .all()
    )
    return jsonify({"success": True, "data": [s.to_dict() for s in items], "error": None})


@irrigation_bp.route("/schedules", methods=["POST"])
def create_watering_schedule():
    user_id = (getattr(g, "current_user_profile", None) or {}).get("uid")
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    data = request.get_json(silent=True) or {}
    crop_name = str(data.get("crop_name") or "").strip()
    scheduled_date = str(data.get("scheduled_date") or "").strip()
    scheduled_time = str(data.get("scheduled_time") or "").strip()
    notes = str(data.get("notes") or "").strip()[:500]

    if not crop_name or len(crop_name) > 120:
        return jsonify({"success": False, "data": None, "error": "Crop name is required (max 120 chars)."}), 400
    if not _DATE_RE.fullmatch(scheduled_date):
        return jsonify({"success": False, "data": None, "error": "Scheduled date must be YYYY-MM-DD."}), 400
    if not _TIME_RE.fullmatch(scheduled_time):
        return jsonify({"success": False, "data": None, "error": "Scheduled time must be HH:MM (24-hour)."}), 400

    try:
        frequency_days = int(data.get("frequency_days", 3))
        duration_minutes = int(data.get("duration_minutes", 30))
        if not (1 <= frequency_days <= 90):
            return jsonify({"success": False, "data": None, "error": "Frequency must be between 1 and 90 days."}), 400
        if not (1 <= duration_minutes <= 1440):
            return jsonify({"success": False, "data": None, "error": "Duration must be between 1 and 1440 minutes."}), 400
    except (TypeError, ValueError):
        return jsonify({"success": False, "data": None, "error": "Invalid frequency or duration."}), 400

    schedule = WateringSchedule(
        user_id=user_id,
        crop_name=crop_name,
        scheduled_date=scheduled_date,
        scheduled_time=scheduled_time,
        frequency_days=frequency_days,
        duration_minutes=duration_minutes,
        notes=notes,
        is_completed=bool(data.get("is_completed", False)),
    )
    db.session.add(schedule)
    db.session.commit()
    return jsonify({"success": True, "data": schedule.to_dict(), "error": None}), 201


@irrigation_bp.route("/schedules/<int:schedule_id>", methods=["PATCH"])
def update_watering_schedule(schedule_id: int):
    user_id = (getattr(g, "current_user_profile", None) or {}).get("uid")
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    schedule = WateringSchedule.query.filter_by(id=schedule_id, user_id=user_id).first()
    if not schedule:
        return jsonify({"success": False, "data": None, "error": "Watering schedule not found."}), 404

    data = request.get_json(silent=True) or {}
    if "crop_name" in data:
        val = str(data.get("crop_name") or "").strip()
        if not val or len(val) > 120:
            return jsonify({"success": False, "data": None, "error": "Invalid crop name."}), 400
        schedule.crop_name = val
    if "scheduled_date" in data:
        val = str(data.get("scheduled_date") or "").strip()
        if not _DATE_RE.fullmatch(val):
            return jsonify({"success": False, "data": None, "error": "Scheduled date must be YYYY-MM-DD."}), 400
        schedule.scheduled_date = val
    if "scheduled_time" in data:
        val = str(data.get("scheduled_time") or "").strip()
        if not _TIME_RE.fullmatch(val):
            return jsonify({"success": False, "data": None, "error": "Scheduled time must be HH:MM (24-hour)."}), 400
        schedule.scheduled_time = val
    if "frequency_days" in data:
        try:
            freq = int(data["frequency_days"])
            if not (1 <= freq <= 90):
                return jsonify({"success": False, "data": None, "error": "Frequency must be 1-90 days."}), 400
            schedule.frequency_days = freq
        except (TypeError, ValueError):
            return jsonify({"success": False, "data": None, "error": "Invalid frequency_days."}), 400
    if "duration_minutes" in data:
        try:
            dur = int(data["duration_minutes"])
            if not (1 <= dur <= 1440):
                return jsonify({"success": False, "data": None, "error": "Duration must be 1-1440 minutes."}), 400
            schedule.duration_minutes = dur
        except (TypeError, ValueError):
            return jsonify({"success": False, "data": None, "error": "Invalid duration_minutes."}), 400
    if "notes" in data:
        schedule.notes = str(data.get("notes") or "").strip()[:500]
    if "is_completed" in data:
        schedule.is_completed = bool(data["is_completed"])

    db.session.commit()
    return jsonify({"success": True, "data": schedule.to_dict(), "error": None})


@irrigation_bp.route("/schedules/<int:schedule_id>", methods=["DELETE"])
def delete_watering_schedule(schedule_id: int):
    user_id = (getattr(g, "current_user_profile", None) or {}).get("uid")
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    schedule = WateringSchedule.query.filter_by(id=schedule_id, user_id=user_id).first()
    if not schedule:
        return jsonify({"success": False, "data": None, "error": "Watering schedule not found."}), 404

    db.session.delete(schedule)
    db.session.commit()
    return jsonify({"success": True, "data": {"deleted_id": schedule_id}, "error": None})
