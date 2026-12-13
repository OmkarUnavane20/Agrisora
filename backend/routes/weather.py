import math
from flask import Blueprint, jsonify, request
from services.weather_service import (
    WeatherServiceUnavailableError,
    fetch_weather_from_api,
)

weather_bp = Blueprint("weather", __name__, url_prefix="/api/weather")

WEATHER_ERROR_MESSAGES = {
    "missing_coords": {
        "en": "GPS coordinates (lat and lon) are required.",
        "mr": "GPS अक्षांश (lat) आणि रेखांश (lon) आवश्यक आहेत.",
        "hi": "GPS अक्षांश (lat) और देशांतर (lon) आवश्यक हैं।",
    },
    "invalid_coords": {
        "en": "Invalid latitude or longitude coordinates.",
        "mr": "अवैध अक्षांश किंवा रेखांश निर्देशांक.",
        "hi": "अमान्य अक्षांश या देशांतर निर्देशांक।",
    },
    "service_unavailable": {
        "en": "Live weather service is currently unavailable for your GPS coordinates. Please check internet connectivity and retry.",
        "mr": "तुमच्या GPS ठिकाणासाठी थेट हवामान सेवा सध्या उपलब्ध नाही. कृपया इंटरनेट तपासा आणि पुन्हा प्रयत्न करा.",
        "hi": "आपके GPS स्थान के लिए लाइव मौसम सेवा अभी उपलब्ध नहीं है। कृपया इंटरनेट जांचें और पुनः प्रयास करें।",
    },
}


def _handle_weather_request():
    lang = request.args.get("lang", "en")
    if lang not in ("en", "mr", "hi"):
        lang = "en"

    raw_lat = request.args.get("lat")
    raw_lon = request.args.get("lon")
    if raw_lat is None or raw_lon is None:
        return (
            jsonify({
                "success": False,
                "data": None,
                "error": WEATHER_ERROR_MESSAGES["missing_coords"][lang],
                "error_code": "missing_coords",
            }),
            400,
        )

    try:
        lat = float(raw_lat)
        lon = float(raw_lon)
        if not (math.isfinite(lat) and math.isfinite(lon) and -90 <= lat <= 90 and -180 <= lon <= 180):
            raise ValueError("Out of bounds")
    except (TypeError, ValueError):
        return (
            jsonify({
                "success": False,
                "data": None,
                "error": WEATHER_ERROR_MESSAGES["invalid_coords"][lang],
                "error_code": "invalid_coords",
            }),
            400,
        )

    force_refresh = str(request.args.get("force", "false")).strip().lower() in ("1", "true", "yes")

    try:
        data = fetch_weather_from_api(lat, lon, lang=lang, force_refresh=force_refresh)
        return jsonify({"success": True, "data": data, "error": None})
    except WeatherServiceUnavailableError:
        return (
            jsonify({
                "success": False,
                "data": None,
                "error": WEATHER_ERROR_MESSAGES["service_unavailable"][lang],
                "error_code": "weather_unavailable",
            }),
            503,
        )


@weather_bp.route("", methods=["GET"])
@weather_bp.route("/current", methods=["GET"])
def get_weather():
    return _handle_weather_request()
