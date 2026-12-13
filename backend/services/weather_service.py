"""Hyperlocal coordinate-based weather, reverse geocoding, and agricultural intelligence."""

from __future__ import annotations

import json
import logging
import math
from datetime import datetime, timezone
from typing import Any

import requests

from config import Config
from database import WeatherCache, db

logger = logging.getLogger(__name__)


class WeatherServiceUnavailableError(RuntimeError):
    """Raised when live hyperlocal weather providers cannot be reached."""


WMO_WEATHER_MAP: dict[int, dict[str, Any]] = {
    0: {"icon": "01d", "en": "Clear sky", "mr": "निरभ्र आकाश", "hi": "साफ आसमान"},
    1: {"icon": "02d", "en": "Mainly clear", "mr": "मुख्यतः निरभ्र", "hi": "मुख्यतः साफ"},
    2: {"icon": "03d", "en": "Partly cloudy", "mr": "अंशतः ढगाळ", "hi": "आंशिक बादल"},
    3: {"icon": "04d", "en": "Overcast", "mr": "पूर्ण ढगाळ", "hi": "घने बादल"},
    45: {"icon": "50d", "en": "Fog", "mr": "धुके", "hi": "कोहरा"},
    48: {"icon": "50d", "en": "Depositing rime fog", "mr": "दाट धुके", "hi": "घना कोहरा"},
    51: {"icon": "09d", "en": "Light drizzle", "mr": "रिमझिम पाऊस", "hi": "हल्की फुहार"},
    53: {"icon": "09d", "en": "Moderate drizzle", "mr": "मध्यम रिमझिम", "hi": "मध्यम फुहार"},
    55: {"icon": "09d", "en": "Dense drizzle", "mr": "दाट रिमझिम पाऊस", "hi": "तेज फुहार"},
    56: {"icon": "09d", "en": "Freezing drizzle", "mr": "गार रिमझिम", "hi": "बर्फीली फुहार"},
    57: {"icon": "09d", "en": "Heavy freezing drizzle", "mr": "तीव्र गार रिमझिम", "hi": "घनी बर्फीली फुहार"},
    61: {"icon": "10d", "en": "Slight rain", "mr": "हलका पाऊस", "hi": "हल्की बारिश"},
    63: {"icon": "10d", "en": "Moderate rain", "mr": "मध्यम पाऊस", "hi": "मध्यम बारिश"},
    65: {"icon": "10d", "en": "Heavy rain", "mr": "मुसळधार पाऊस", "hi": "भारी बारिश"},
    66: {"icon": "10d", "en": "Freezing rain", "mr": "गारपीटयुक्त पाऊस", "hi": "बर्फीली बारिश"},
    67: {"icon": "10d", "en": "Heavy freezing rain", "mr": "तीव्र गारपीट पाऊस", "hi": "तेज बर्फीली बारिश"},
    71: {"icon": "13d", "en": "Slight snow", "mr": "हलकी बर्फवृष्टी", "hi": "हल्की बर्फबारी"},
    73: {"icon": "13d", "en": "Moderate snow", "mr": "मध्यम बर्फवृष्टी", "hi": "मध्यम बर्फबारी"},
    75: {"icon": "13d", "en": "Heavy snow", "mr": "जोरदार बर्फवृष्टी", "hi": "भारी बर्फबारी"},
    80: {"icon": "09d", "en": "Slight rain showers", "mr": "हलक्या पावसाच्या सरी", "hi": "हल्की बारिश की बौछारें"},
    81: {"icon": "09d", "en": "Moderate rain showers", "mr": "मध्यम सरी", "hi": "मध्यम बौछारें"},
    82: {"icon": "09d", "en": "Violent rain showers", "mr": "मुसळधार सरी", "hi": "तेज मूसलाधार बौछारें"},
    95: {"icon": "11d", "en": "Thunderstorm", "mr": "मेघगर्जनेसह वादळ", "hi": "गरज के साथ आंधी-तूफान"},
    96: {"icon": "11d", "en": "Thunderstorm with hail", "mr": "गारांसह वादळ", "hi": "ओलावृष्टि के साथ तूफान"},
    99: {"icon": "11d", "en": "Severe thunderstorm with hail", "mr": "तीव्र गारांचे वादळ", "hi": "भीषण ओलावृष्टि तूफान"},
}

WEATHER_DESC_TRANSLATIONS = {
    "clear sky": {"en": "Clear sky", "mr": "निरभ्र आकाश", "hi": "साफ आसमान"},
    "clear": {"en": "Clear", "mr": "निरभ्र", "hi": "साफ"},
    "few clouds": {"en": "Few clouds", "mr": "अंशतः ढगाळ", "hi": "थोड़े बादल"},
    "scattered clouds": {"en": "Scattered clouds", "mr": "विखुरलेले ढग", "hi": "बिखरे बादल"},
    "broken clouds": {"en": "Broken clouds", "mr": "ढगाळ वातावरण", "hi": "घने बादल"},
    "overcast clouds": {"en": "Overcast clouds", "mr": "दाट ढग", "hi": "घने बादल"},
    "clouds": {"en": "Cloudy", "mr": "ढगाळ", "hi": "बादल"},
    "light rain": {"en": "Light rain", "mr": "हलका पाऊस", "hi": "हल्की बारिश"},
    "moderate rain": {"en": "Moderate rain", "mr": "मध्यम पाऊस", "hi": "मध्यम बारिश"},
    "heavy intensity rain": {"en": "Heavy rain", "mr": "मुसळधार पाऊस", "hi": "भारी बारिश"},
    "rain": {"en": "Rain", "mr": "पाऊस", "hi": "बारिश"},
    "thunderstorm": {"en": "Thunderstorm", "mr": "वादळी पाऊस", "hi": "आंधी-तूफान"},
    "mist": {"en": "Mist", "mr": "धुके", "hi": "धुंध"},
    "haze": {"en": "Haze", "mr": "धुरकट वातावरण", "hi": "धुंधलापन"},
}

DAY_TRANSLATIONS = {
    "Monday": {"en": "Monday", "mr": "सोमवार", "hi": "सोमवार"},
    "Tuesday": {"en": "Tuesday", "mr": "मंगळवार", "hi": "मंगलवार"},
    "Wednesday": {"en": "Wednesday", "mr": "बुधवार", "hi": "बुधवार"},
    "Thursday": {"en": "Thursday", "mr": "गुरूवार", "hi": "गुरुवार"},
    "Friday": {"en": "Friday", "mr": "शुक्रवार", "hi": "शुक्रवार"},
    "Saturday": {"en": "Saturday", "mr": "शनिवार", "hi": "शनिवार"},
    "Sunday": {"en": "Sunday", "mr": "रविवार", "hi": "रविवार"},
}

COMPASS_DIRECTIONS = [
    {"en": "N", "mr": "उत्तर", "hi": "उत्तर"},
    {"en": "NE", "mr": "ईशान्य", "hi": "उत्तर-पूर्व"},
    {"en": "E", "mr": "पूर्व", "hi": "पूर्व"},
    {"en": "SE", "mr": "आग्नेय", "hi": "दक्षिण-पूर्व"},
    {"en": "S", "mr": "दक्षिण", "hi": "दक्षिण"},
    {"en": "SW", "mr": "नैऋत्य", "hi": "दक्षिण-पश्चिम"},
    {"en": "W", "mr": "पश्चिम", "hi": "पश्चिम"},
    {"en": "NW", "mr": "वायव्य", "hi": "उत्तर-पश्चिम"},
]


def _wind_deg_to_direction(deg: float | int | None, lang: str = "en") -> str:
    if deg is None or not math.isfinite(float(deg)):
        return COMPASS_DIRECTIONS[0].get(lang, "N")
    idx = int((float(deg) + 22.5) // 45) % 8
    return COMPASS_DIRECTIONS[idx].get(lang, COMPASS_DIRECTIONS[idx]["en"])


def _wmo_entry(code: int | None) -> dict[str, Any]:
    if code is None:
        return WMO_WEATHER_MAP[2]
    return WMO_WEATHER_MAP.get(int(code), {"icon": "03d", "en": f"Weather code {code}", "mr": "हवामान बदल", "hi": "मौसम परिवर्तन"})


def _localize_day(date_str: str, lang: str) -> str:
    try:
        day_en = datetime.strptime(date_str, "%Y-%m-%d").strftime("%A")
        return DAY_TRANSLATIONS.get(day_en, {}).get(lang, day_en)
    except ValueError:
        return date_str


def reverse_geocode_coordinates(lat: float, lon: float, lang: str = "en") -> dict[str, Any]:
    """Resolves village/locality, taluka, district, and state strictly from GPS coordinates."""
    fallback = {
        "locality": f"{lat:.4f}, {lon:.4f}",
        "village": "",
        "taluka": "",
        "district": "",
        "state": "",
        "display_name": f"GPS ({lat:.4f}, {lon:.4f})",
        "lat": round(lat, 5),
        "lon": round(lon, 5),
    }

    try:
        resp = requests.get(
            "https://nominatim.openstreetmap.org/reverse",
            params={
                "format": "jsonv2",
                "lat": lat,
                "lon": lon,
                "zoom": 16,
                "addressdetails": 1,
                "accept-language": f"{lang},en" if lang != "en" else "en",
            },
            headers={"User-Agent": "AgrisoraWeatherModule/1.0"},
            timeout=5,
        )
        if resp.status_code == 200:
            payload = resp.json()
            addr = payload.get("address") or {}
            village = (
                addr.get("village")
                or addr.get("hamlet")
                or addr.get("suburb")
                or addr.get("neighbourhood")
                or addr.get("town")
                or addr.get("city_district")
                or addr.get("city")
                or ""
            )
            taluka = addr.get("county") or addr.get("municipality") or ""
            district = addr.get("state_district") or addr.get("district") or addr.get("city") or ""
            state = addr.get("state") or ""

            # Clean common suffixes when locality and taluka match cleanly
            locality = village or taluka or district or fallback["locality"]
            parts = []
            for item in (locality, taluka, district, state):
                clean = str(item or "").strip()
                if clean and clean.lower() not in {p.lower() for p in parts}:
                    parts.append(clean)

            return {
                "locality": locality,
                "village": village,
                "taluka": taluka,
                "district": district,
                "state": state,
                "display_name": ", ".join(parts) if parts else fallback["display_name"],
                "lat": round(lat, 5),
                "lon": round(lon, 5),
            }
    except Exception as exc:
        logger.debug("Nominatim reverse geocode unavailable: %s", exc)

    # Secondary reverse geocode via OpenWeather Geo if key exists
    api_key = Config.OPENWEATHER_API_KEY
    if api_key and api_key != "your_openweather_api_key_here":
        try:
            resp = requests.get(
                "https://api.openweathermap.org/geo/1.0/reverse",
                params={"lat": lat, "lon": lon, "limit": 1, "appid": api_key},
                timeout=4,
            )
            if resp.status_code == 200 and isinstance(resp.json(), list) and resp.json():
                entry = resp.json()[0]
                local_names = entry.get("local_names") or {}
                locality = local_names.get(lang) or entry.get("name") or fallback["locality"]
                state = entry.get("state") or ""
                parts = [p for p in (locality, state) if p]
                return {
                    "locality": locality,
                    "village": locality,
                    "taluka": "",
                    "district": "",
                    "state": state,
                    "display_name": ", ".join(parts) if parts else fallback["display_name"],
                    "lat": round(lat, 5),
                    "lon": round(lon, 5),
                }
        except Exception as exc:
            logger.debug("OpenWeather reverse geocode unavailable: %s", exc)

    return fallback


def _build_warnings(
    current: dict[str, Any],
    rain_24h: float,
    rain_prob_24h: int,
    daily: list[dict[str, Any]],
    lang: str,
) -> list[dict[str, Any]]:
    warnings: list[dict[str, Any]] = []
    temp = float(current.get("temp") or 0)
    wind = float(current.get("wind_speed") or 0)
    uv = current.get("uv_index")
    code = int(current.get("condition_code") or 0)
    today_max = float((daily[0].get("temp_max") if daily else None) or temp)
    next_3d_min = min(
        [float(d.get("temp_min") or 20) for d in daily[:3]],
        default=float(current.get("temp_min") or temp),
    )

    if code in (95, 96, 99) or rain_24h >= 25.0 or rain_prob_24h >= 80:
        warnings.append({
            "type": "heavy_rain",
            "severity": "high",
            "title": {
                "en": "Heavy Rain / Storm Alert",
                "mr": "मुसळधार पाऊस / वादळ इशारा",
                "hi": "भारी बारिश / आंधी चेतावनी",
            }.get(lang, "Heavy Rain / Storm Alert"),
            "message": {
                "en": f"Expected {rain_24h:.1f} mm rain ({rain_prob_24h}% probability) in the next 24 hours.",
                "mr": f"पुढील २४ तासांत {rain_24h:.1f} मिमी पावसाचा ({rain_prob_24h}% शक्यता) अंदाज आहे.",
                "hi": f"अगले 24 घंटों में {rain_24h:.1f} मिमी बारिश ({rain_prob_24h}% संभावना) का अनुमान है।",
            }.get(lang),
        })

    if wind >= 30.0:
        warnings.append({
            "type": "high_wind",
            "severity": "medium",
            "title": {
                "en": "High Wind Advisory",
                "mr": "वेगवान वाऱ्याचा इशारा",
                "hi": "तेज़ हवा चेतावनी",
            }.get(lang),
            "message": {
                "en": f"Wind speed is {wind:.1f} km/h. Secure nursery covers and avoid spraying.",
                "mr": f"वाऱ्याचा वेग {wind:.1f} किमी/तास आहे. रोपवाटिका शेड सुरक्षित करा व फवारणी टाळा.",
                "hi": f"हवा की गति {wind:.1f} किमी/घंटा है। नर्सरी शेड सुरक्षित करें और छिड़काव टालें।",
            }.get(lang),
        })

    if temp >= 40.0 or today_max >= 41.0:
        warnings.append({
            "type": "extreme_heat",
            "severity": "high",
            "title": {
                "en": "Heat Stress Alert",
                "mr": "उष्णतेची लाट इशारा",
                "hi": "तेज गर्मी चेतावनी",
            }.get(lang),
            "message": {
                "en": f"Peak temperature around {max(temp, today_max):.1f}°C can stress seedlings and flowering crops.",
                "mr": f"कमाल तापमान सुमारे {max(temp, today_max):.1f}°C पर्यंत असल्याने पिकांना उष्णतेचा ताण येऊ शकतो.",
                "hi": f"अधिकतम तापमान {max(temp, today_max):.1f}°C के आसपास रहने से फसलों को ताप तनाव हो सकता है।",
            }.get(lang),
        })

    if next_3d_min <= 4.0:
        warnings.append({
            "type": "frost_risk",
            "severity": "high",
            "title": {
                "en": "Frost / Cold Wave Risk",
                "mr": "थंडी / दव पडण्याचा धोका",
                "hi": "पाला / शीतलहर जोखिम",
            }.get(lang),
            "message": {
                "en": f"Minimum temperature may drop to {next_3d_min:.1f}°C over the next 3 days.",
                "mr": f"पुढील ३ दिवसांत किमान तापमान {next_3d_min:.1f}°C पर्यंत खाली येऊ शकते.",
                "hi": f"अगले 3 दिनों में न्यूनतम तापमान {next_3d_min:.1f}°C तक गिर सकता है।",
            }.get(lang),
        })

    if uv is not None and float(uv) >= 8.0:
        warnings.append({
            "type": "high_uv",
            "severity": "info",
            "title": {
                "en": "Very High UV Index",
                "mr": "अतिउच्च अतिनील किरणे (UV)",
                "hi": "अत्यधिक UV सूचकांक",
            }.get(lang),
            "message": {
                "en": f"UV index {float(uv):.1f}: schedule midday fieldwork early morning or late afternoon.",
                "mr": f"UV निर्देशांक {float(uv):.1f}: दुपारचे शेतातील काम सकाळी किंवा संध्याकाळी करा.",
                "hi": f"UV सूचकांक {float(uv):.1f}: दोपहर का खेत कार्य सुबह या शाम को करें।",
            }.get(lang),
        })

    return warnings


def build_agriculture_insights(
    current: dict[str, Any],
    rain_24h: float,
    rain_prob_24h: int,
    daily: list[dict[str, Any]],
    lang: str = "en",
) -> list[dict[str, Any]]:
    """Builds transparent, data-grounded agricultural recommendations from coordinate weather."""
    temp = float(current.get("temp") or 26.0)
    humidity = float(current.get("humidity") or 60.0)
    wind = float(current.get("wind_speed") or 10.0)
    max_temp_24h = float((daily[0].get("temp_max") if daily else None) or temp)
    min_temp_3d = min(
        [float(d.get("temp_min") or 18.0) for d in daily[:3]],
        default=float(current.get("temp_min") or temp),
    )
    max_rain_7d = max([float(d.get("rain_mm") or 0.0) for d in daily], default=rain_24h)
    insights: list[dict[str, Any]] = []

    # 1. Irrigation Recommendation
    if rain_24h >= 5.0 or rain_prob_24h >= 60:
        insights.append({
            "key": "irrigation",
            "status": "caution",
            "title": {"en": "Irrigation Decision", "mr": "सिंचन सल्ला", "hi": "सिंचाई सलाह"}.get(lang),
            "recommendation": {
                "en": "Pause or delay scheduled irrigation",
                "mr": "नियोजित पाणी देणे तात्पुरते पुढे ढकला",
                "hi": "निर्धारित सिंचाई फिलहाल टालें",
            }.get(lang),
            "reason": {
                "en": f"Forecast shows {rain_prob_24h}% rain probability (~{rain_24h:.1f} mm) in the next 24h; excess watering can waterlog roots.",
                "mr": f"पुढील २४ तासांत पावसाची {rain_prob_24h}% शक्यता (~{rain_24h:.1f} मिमी) असल्याने मुळांशी पाणी साचू शकते.",
                "hi": f"अगले 24 घंटों में {rain_prob_24h}% वर्षा संभावना (~{rain_24h:.1f} मिमी) है; अतिरिक्त पानी से जलभराव हो सकता है।",
            }.get(lang),
        })
    elif temp >= 34.0 or (humidity < 45.0 and rain_24h < 1.0):
        insights.append({
            "key": "irrigation",
            "status": "alert",
            "title": {"en": "Irrigation Decision", "mr": "सिंचन सल्ला", "hi": "सिंचाई सलाह"}.get(lang),
            "recommendation": {
                "en": "Irrigate during early morning or evening",
                "mr": "सकाळी लवकर किंवा संध्याकाळी सिंचन करा",
                "hi": "सुबह जल्दी या शाम को सिंचाई करें",
            }.get(lang),
            "reason": {
                "en": f"Warm air ({temp:.1f}°C), {humidity:.0f}% humidity, and dry 24h forecast ({rain_24h:.1f} mm) raise crop water demand.",
                "mr": f"तापमान {temp:.1f}°C, आर्द्रता {humidity:.0f}% आणि कोरड्या हवामानामुळे बाष्पीभवन वेगाने होत आहे.",
                "hi": f"तापमान {temp:.1f}°C, नमी {humidity:.0f}% और शुष्क पूर्वानुमान से फसल की पानी की मांग बढ़ी है।",
            }.get(lang),
        })
    else:
        insights.append({
            "key": "irrigation",
            "status": "good",
            "title": {"en": "Irrigation Decision", "mr": "सिंचन सल्ला", "hi": "सिंचाई सलाह"}.get(lang),
            "recommendation": {
                "en": "Follow crop soil-moisture schedule",
                "mr": "मातीतील ओलावा तपासून नियमित पाणी द्या",
                "hi": "मिट्टी की नमी जांचकर सामान्य सिंचाई करें",
            }.get(lang),
            "reason": {
                "en": f"Mild conditions ({temp:.1f}°C, {humidity:.0f}% humidity, {rain_24h:.1f} mm 24h rain forecast) allow normal moisture checks.",
                "mr": f"सध्याचे तापमान ({temp:.1f}°C) व आर्द्रता ({humidity:.0f}%) संतुलित असल्याने माती तपासून पाणी देणे योग्य राहील.",
                "hi": f"सामान्य तापमान ({temp:.1f}°C) और नमी ({humidity:.0f}%) में मिट्टी की नमी के अनुसार सिंचाई करें।",
            }.get(lang),
        })

    # 2. Rainfall & Drainage Expectation
    insights.append({
        "key": "rainfall",
        "status": "caution" if (rain_24h >= 5.0 or rain_prob_24h >= 55) else "info",
        "title": {"en": "Rainfall & Drainage", "mr": "पाऊस व निचरा स्थिती", "hi": "वर्षा और जल निकास"}.get(lang),
        "recommendation": {
            "en": "Clear field bunds & drainage furrows" if (rain_24h >= 5.0 or rain_prob_24h >= 55) else "Dry weather suitable for harvesting & drying",
            "mr": "शेतातील अतिरिक्त पाण्याचे चरी व निचरा मार्ग स्वच्छ ठेवा" if (rain_24h >= 5.0 or rain_prob_24h >= 55) else "काढणी व धान्य सुकवण्यासाठी हवामान अनुकूल आहे",
            "hi": "खेत की मेड़ और जल निकास नालियां साफ रखें" if (rain_24h >= 5.0 or rain_prob_24h >= 55) else "कटाई और अनाज सुखाने के लिए मौसम अनुकूल है",
        }.get(lang),
        "reason": {
            "en": f"Next 24h forecast: {rain_prob_24h}% chance of rain (~{rain_24h:.1f} mm); 7-day daily peak is {max_rain_7d:.1f} mm.",
            "mr": f"पुढील २४ तासांत पावसाची शक्यता {rain_prob_24h}% (~{rain_24h:.1f} मिमी) व ७ दिवसांत कमाल दैनिक पाऊस {max_rain_7d:.1f} मिमी आहे.",
            "hi": f"अगले 24 घंटों में वर्षा संभावना {rain_prob_24h}% (~{rain_24h:.1f} मिमी) और 7 दिनों में अधिकतम दैनिक वर्षा {max_rain_7d:.1f} मिमी है।",
        }.get(lang),
    })

    # 3. Pesticide Spraying + Wind Effect
    if wind >= 18.0 or rain_prob_24h >= 50 or rain_24h >= 2.0:
        spray_status = "alert" if (wind >= 22.0 or rain_24h >= 5.0) else "caution"
        insights.append({
            "key": "spraying",
            "status": spray_status,
            "title": {"en": "Pesticide Spraying & Wind", "mr": "कीटकनाशक फवारणी व वारा", "hi": "कीटनाशक छिड़काव व हवा"}.get(lang),
            "recommendation": {
                "en": "Avoid spraying now due to drift or wash-off risk",
                "mr": "सध्या फवारणी टाळा (वाऱ्यामुळे अपव्यय किंवा पावसाने धुवून जाण्याचा धोका)",
                "hi": "फिलहाल छिड़काव टालें (तेज हवा से बहाव या बारिश से धुलने का खतरा)",
            }.get(lang),
            "reason": {
                "en": f"Current wind speed is {wind:.1f} km/h and 24h rain probability is {rain_prob_24h}%. Spray only when winds stay below 15 km/h.",
                "mr": f"वाऱ्याचा वेग {wind:.1f} किमी/तास व पावसाची शक्यता {rain_prob_24h}% आहे. फवारणीसाठी वारा १५ किमी/तासापेक्षा कमी असावा.",
                "hi": f"हवा की गति {wind:.1f} किमी/घंटा और वर्षा संभावना {rain_prob_24h}% है। छिड़काव 15 किमी/घंटा से कम हवा में ही करें।",
            }.get(lang),
        })
    else:
        insights.append({
            "key": "spraying",
            "status": "good",
            "title": {"en": "Pesticide Spraying & Wind", "mr": "कीटकनाशक फवारणी व वारा", "hi": "कीटनाशक छिड़काव व हवा"}.get(lang),
            "recommendation": {
                "en": "Favorable low-wind window during cool hours",
                "mr": "सकाळी किंवा संध्याकाळच्या शांत वेळी फवारणीसाठी योग्य स्थिती",
                "hi": "सुबह या शाम के शांत समय में छिड़काव के लिए अनुकूल",
            }.get(lang),
            "reason": {
                "en": f"Calm wind ({wind:.1f} km/h) and low 24h rain risk ({rain_prob_24h}%) minimize spray drift and wash-off.",
                "mr": f"वारा संथ ({wind:.1f} किमी/तास) व पावसाचा धोका कमी ({rain_prob_24h}%) असल्याने औषध पानांवर नीट टिकते.",
                "hi": f"हवा धीमी ({wind:.1f} किमी/घंटा) और बारिश का खतरा कम ({rain_prob_24h}%) होने से दवा पत्तियों पर टिकेगी।",
            }.get(lang),
        })

    # 4. Fertilizer Application Timing
    if rain_24h >= 12.0 or rain_prob_24h >= 70:
        insights.append({
            "key": "fertilizer",
            "status": "caution",
            "title": {"en": "Fertilizer Application", "mr": "खत व्यवस्थापन", "hi": "उर्वरक प्रबंधन"}.get(lang),
            "recommendation": {
                "en": "Delay fertilizer top-dressing until rain passes",
                "mr": "पाऊस ओसरेपर्यंत वरखते देणे थांबवा",
                "hi": "बारिश थमने तक उर्वरक छिड़काव टालें",
            }.get(lang),
            "reason": {
                "en": f"Expected rain ({rain_24h:.1f} mm, {rain_prob_24h}% prob) can wash nitrogen and soluble nutrients below the root zone.",
                "mr": f"संभाव्य पावसामुळे ({rain_24h:.1f} मिमी) दिलेले नत्र व विद्राव्य खते वाहून जाऊ शकतात.",
                "hi": f"अनुमानित वर्षा ({rain_24h:.1f} मिमी) के कारण घुलनशील पोषक तत्व बह सकते हैं।",
            }.get(lang),
        })
    else:
        insights.append({
            "key": "fertilizer",
            "status": "good",
            "title": {"en": "Fertilizer Application", "mr": "खत व्यवस्थापन", "hi": "उर्वरक प्रबंधन"}.get(lang),
            "recommendation": {
                "en": "Low runoff risk for scheduled basal or top-dressing",
                "mr": "खते देण्यासाठी वाहून जाण्याचा धोका कमी आहे",
                "hi": "निर्धारित उर्वरक देने के लिए बहाव जोखिम कम है",
            }.get(lang),
            "reason": {
                "en": f"Forecast precipitation ({rain_24h:.1f} mm in 24h) is below heavy-runoff thresholds; ensure adequate soil moisture before applying.",
                "mr": f"पुढील २४ तासांत जोरदार पावसाची शक्यता नसल्याने ({rain_24h:.1f} मिमी) ओलावा पाहून खत देता येईल.",
                "hi": f"अगले 24 घंटों में भारी बहाव जैसी वर्षा ({rain_24h:.1f} मिमी) नहीं है; नमी देखकर खाद दें।",
            }.get(lang),
        })

    # 5. Extreme Heat / Frost / Severe Weather Risk Check
    if max_temp_24h >= 38.0:
        insights.append({
            "key": "thermal_hazard",
            "status": "alert",
            "title": {"en": "Heat & Evaporation Risk", "mr": "उष्णता व बाष्पीभवन धोका", "hi": "गर्मी व वाष्पीकरण जोखिम"}.get(lang),
            "recommendation": {
                "en": "Apply organic mulch and shift irrigation to evening",
                "mr": "आच्छादन (मल्चिंग) करा व संध्याकाळी हलके पाणी द्या",
                "hi": "मल्चिंग करें और शाम के समय हल्की सिंचाई दें",
            }.get(lang),
            "reason": {
                "en": f"Forecast daytime peak reaches {max_temp_24h:.1f}°C, increasing flower drop and moisture loss.",
                "mr": f"कमाल तापमान {max_temp_24h:.1f}°C पर्यंत पोहोचत असल्याने फुलगळ आणि पाण्याचा ताण वाढू शकतो.",
                "hi": f"दिन का अधिकतम तापमान {max_temp_24h:.1f}°C तक जाने से फूल झड़ने और नमी हानि बढ़ सकती है।",
            }.get(lang),
        })
    elif min_temp_3d <= 5.0:
        insights.append({
            "key": "thermal_hazard",
            "status": "alert",
            "title": {"en": "Frost & Cold Risk", "mr": "दव व थंडी धोका", "hi": "पाला व ठंड जोखिम"}.get(lang),
            "recommendation": {
                "en": "Give light evening irrigation & cover young beds",
                "mr": "संध्याकाळी हलके पाणी द्या व रोपांवर आच्छादन टाका",
                "hi": "शाम को हल्की सिंचाई करें और नर्सरी ढकें",
            }.get(lang),
            "reason": {
                "en": f"Forecast night minimum dips to {min_temp_3d:.1f}°C over the next 3 days.",
                "mr": f"पुढील ३ दिवसांत रात्रीचे तापमान {min_temp_3d:.1f}°C पर्यंत खाली जाऊ शकते.",
                "hi": f"अगले 3 दिनों में न्यूनतम तापमान {min_temp_3d:.1f}°C तक गिर सकता है।",
            }.get(lang),
        })
    else:
        insights.append({
            "key": "thermal_hazard",
            "status": "good",
            "title": {"en": "Heat & Frost Risk", "mr": "उष्णता व थंडी स्थिती", "hi": "गर्मी व पाला स्थिति"}.get(lang),
            "recommendation": {
                "en": "No extreme heatwave or frost risk in 3-day outlook",
                "mr": "पुढील ३ दिवसांत तीव्र उष्णता किंवा दव पडण्याचा धोका नाही",
                "hi": "अगले 3 दिनों में लू या पाले का कोई गंभीर जोखिम नहीं",
            }.get(lang),
            "reason": {
                "en": f"Temperatures stay between {min_temp_3d:.1f}°C min and {max_temp_24h:.1f}°C max without critical cold or heat thresholds.",
                "mr": f"तापमान {min_temp_3d:.1f}°C ते {max_temp_24h:.1f}°C दरम्यान सामान्य मर्यादेत आहे.",
                "hi": f"तापमान {min_temp_3d:.1f}°C से {max_temp_24h:.1f}°C के बीच सामान्य सीमा में है।",
            }.get(lang),
        })

    return insights


def _format_clock(iso_dt: str | None) -> str:
    if not iso_dt:
        return ""
    if "T" in iso_dt:
        return iso_dt.split("T", 1)[1][:5]
    return iso_dt


def _fetch_open_meteo(lat: float, lon: float, lang: str) -> dict[str, Any]:
    resp = requests.get(
        "https://api.open-meteo.com/v1/forecast",
        params={
            "latitude": lat,
            "longitude": lon,
            "current": (
                "temperature_2m,relative_humidity_2m,apparent_temperature,"
                "precipitation,weather_code,cloud_cover,surface_pressure,"
                "wind_speed_10m,wind_direction_10m"
            ),
            "hourly": (
                "temperature_2m,relative_humidity_2m,precipitation_probability,"
                "precipitation,weather_code,wind_speed_10m"
            ),
            "daily": (
                "weather_code,temperature_2m_max,temperature_2m_min,"
                "sunrise,sunset,uv_index_max,precipitation_sum,"
                "precipitation_probability_max,wind_speed_10m_max"
            ),
            "timezone": "auto",
            "forecast_days": 7,
        },
        timeout=10,
    )
    if resp.status_code != 200:
        raise WeatherServiceUnavailableError(f"Open-Meteo HTTP {resp.status_code}")

    payload = resp.json()
    curr = payload.get("current") or {}
    hourly_raw = payload.get("hourly") or {}
    daily_raw = payload.get("daily") or {}

    if "temperature_2m" not in curr:
        raise WeatherServiceUnavailableError("Open-Meteo payload missing current temperature")

    code = int(curr.get("weather_code") or 0)
    wmo = _wmo_entry(code)
    wind_deg = int(curr.get("wind_direction_10m") or 0)

    # Hourly next 24h starting near current timestamp
    h_times = hourly_raw.get("time") or []
    h_temps = hourly_raw.get("temperature_2m") or []
    h_hums = hourly_raw.get("relative_humidity_2m") or []
    h_pops = hourly_raw.get("precipitation_probability") or []
    h_rains = hourly_raw.get("precipitation") or []
    h_codes = hourly_raw.get("weather_code") or []
    h_winds = hourly_raw.get("wind_speed_10m") or []

    curr_time_prefix = str(curr.get("time") or "")[:13]
    start_idx = 0
    for idx, t in enumerate(h_times):
        if str(t)[:13] >= curr_time_prefix:
            start_idx = idx
            break

    hourly_forecast: list[dict[str, Any]] = []
    for idx in range(start_idx, min(start_idx + 24, len(h_times))):
        h_code = int(h_codes[idx]) if idx < len(h_codes) and h_codes[idx] is not None else code
        h_wmo = _wmo_entry(h_code)
        hourly_forecast.append({
            "time": h_times[idx],
            "hour_label": _format_clock(h_times[idx]),
            "temp": round(float(h_temps[idx]), 1) if idx < len(h_temps) and h_temps[idx] is not None else round(float(curr["temperature_2m"]), 1),
            "humidity": int(h_hums[idx]) if idx < len(h_hums) and h_hums[idx] is not None else int(curr.get("relative_humidity_2m") or 0),
            "rain_prob": int(h_pops[idx]) if idx < len(h_pops) and h_pops[idx] is not None else 0,
            "rain_mm": round(float(h_rains[idx]), 1) if idx < len(h_rains) and h_rains[idx] is not None else 0.0,
            "wind_speed": round(float(h_winds[idx]), 1) if idx < len(h_winds) and h_winds[idx] is not None else 0.0,
            "condition": h_wmo.get(lang, h_wmo["en"]),
            "condition_code": h_code,
            "icon": h_wmo["icon"],
        })

    rain_24h = round(sum(item["rain_mm"] for item in hourly_forecast), 1)
    rain_prob_24h = max((item["rain_prob"] for item in hourly_forecast), default=0)

    # 7-Day Daily Forecast
    d_times = daily_raw.get("time") or []
    d_codes = daily_raw.get("weather_code") or []
    d_max = daily_raw.get("temperature_2m_max") or []
    d_min = daily_raw.get("temperature_2m_min") or []
    d_sunrise = daily_raw.get("sunrise") or []
    d_sunset = daily_raw.get("sunset") or []
    d_uv = daily_raw.get("uv_index_max") or []
    d_rain = daily_raw.get("precipitation_sum") or []
    d_pop = daily_raw.get("precipitation_probability_max") or []
    d_wind = daily_raw.get("wind_speed_10m_max") or []

    daily_forecast: list[dict[str, Any]] = []
    for i in range(min(7, len(d_times))):
        d_code = int(d_codes[i]) if i < len(d_codes) and d_codes[i] is not None else code
        d_wmo = _wmo_entry(d_code)
        daily_forecast.append({
            "date": d_times[i],
            "day_name": _localize_day(d_times[i], lang),
            "temp_max": round(float(d_max[i]), 1) if i < len(d_max) and d_max[i] is not None else None,
            "temp_min": round(float(d_min[i]), 1) if i < len(d_min) and d_min[i] is not None else None,
            "condition": d_wmo.get(lang, d_wmo["en"]),
            "condition_code": d_code,
            "icon": d_wmo["icon"],
            "rain_mm": round(float(d_rain[i]), 1) if i < len(d_rain) and d_rain[i] is not None else 0.0,
            "rain_prob": int(d_pop[i]) if i < len(d_pop) and d_pop[i] is not None else 0,
            "wind_speed": round(float(d_wind[i]), 1) if i < len(d_wind) and d_wind[i] is not None else 0.0,
            "uv_index_max": round(float(d_uv[i]), 1) if i < len(d_uv) and d_uv[i] is not None else None,
            "sunrise": _format_clock(d_sunrise[i]) if i < len(d_sunrise) else "",
            "sunset": _format_clock(d_sunset[i]) if i < len(d_sunset) else "",
        })

    today = daily_forecast[0] if daily_forecast else {}
    return {
        "provider": "open-meteo",
        "temp": round(float(curr["temperature_2m"]), 1),
        "feels_like": round(float(curr.get("apparent_temperature") or curr["temperature_2m"]), 1),
        "temp_min": today.get("temp_min"),
        "temp_max": today.get("temp_max"),
        "humidity": int(curr.get("relative_humidity_2m") or 0),
        "pressure": round(float(curr.get("surface_pressure") or 1013)),
        "wind_speed": round(float(curr.get("wind_speed_10m") or 0.0), 1),
        "wind_deg": wind_deg,
        "wind_direction": _wind_deg_to_direction(wind_deg, lang),
        "rainfall_mm": round(float(curr.get("precipitation") or 0.0), 1),
        "clouds": int(curr.get("cloud_cover") or 0),
        "sunrise": today.get("sunrise", ""),
        "sunset": today.get("sunset", ""),
        "uv_index": today.get("uv_index_max"),
        "condition_code": code,
        "condition": wmo.get(lang, wmo["en"]),
        "description": wmo.get(lang, wmo["en"]),
        "icon": wmo["icon"],
        "rain_forecast_24h": {
            "expected": rain_24h > 1.0 or rain_prob_24h >= 50,
            "amount_mm": rain_24h,
            "probability": rain_prob_24h,
        },
        "hourly_forecast": hourly_forecast,
        "forecast": daily_forecast,
        "daily_forecast": daily_forecast,
    }


def _fetch_openweather(lat: float, lon: float, lang: str) -> dict[str, Any]:
    api_key = Config.OPENWEATHER_API_KEY
    if not api_key or api_key == "your_openweather_api_key_here":
        raise WeatherServiceUnavailableError("OpenWeather API key is not configured")

    curr_resp = requests.get(
        "https://api.openweathermap.org/data/2.5/weather",
        params={"lat": lat, "lon": lon, "appid": api_key, "units": "metric"},
        timeout=8,
    )
    if curr_resp.status_code != 200:
        raise WeatherServiceUnavailableError(f"OpenWeather HTTP {curr_resp.status_code}")

    fc_resp = requests.get(
        "https://api.openweathermap.org/data/2.5/forecast",
        params={"lat": lat, "lon": lon, "appid": api_key, "units": "metric"},
        timeout=8,
    )
    c_json = curr_resp.json()
    f_json = fc_resp.json() if fc_resp.status_code == 200 else {}

    tz_offset = int(c_json.get("timezone") or 0)
    sunrise_ts = (c_json.get("sys") or {}).get("sunrise")
    sunset_ts = (c_json.get("sys") or {}).get("sunset")

    def _ts_to_clock(ts: int | None) -> str:
        if not ts:
            return ""
        return datetime.fromtimestamp(ts + tz_offset, tz=timezone.utc).strftime("%H:%M")

    hourly_forecast: list[dict[str, Any]] = []
    daily_buckets: dict[str, dict[str, Any]] = {}
    rain_24h = 0.0
    rain_prob_24h = 0

    for idx, entry in enumerate(f_json.get("list") or []):
        dt_txt = entry.get("dt_txt", "")
        date_str = dt_txt.split(" ")[0] if " " in dt_txt else ""
        clock_str = dt_txt.split(" ")[1][:5] if " " in dt_txt else ""
        rain_3h = float((entry.get("rain") or {}).get("3h") or 0.0)
        pop = int(round(float(entry.get("pop") or 0.0) * 100))
        w_desc = str(entry["weather"][0].get("description") or entry["weather"][0].get("main") or "Clear").lower()
        cond_loc = WEATHER_DESC_TRANSLATIONS.get(w_desc, {}).get(lang, w_desc.capitalize())

        if idx < 8:
            rain_24h += rain_3h
            rain_prob_24h = max(rain_prob_24h, pop)
            hourly_forecast.append({
                "time": dt_txt,
                "hour_label": clock_str,
                "temp": round(float(entry["main"]["temp"]), 1),
                "humidity": int(entry["main"]["humidity"]),
                "rain_prob": pop,
                "rain_mm": round(rain_3h, 1),
                "wind_speed": round(float((entry.get("wind") or {}).get("speed") or 0.0) * 3.6, 1),
                "condition": cond_loc,
                "condition_code": None,
                "icon": entry["weather"][0].get("icon", "02d"),
            })

        if date_str:
            bucket = daily_buckets.setdefault(
                date_str,
                {"temps": [], "rains": 0.0, "pops": [], "winds": [], "conds": [], "icons": []},
            )
            bucket["temps"].append(float(entry["main"]["temp"]))
            bucket["rains"] += rain_3h
            bucket["pops"].append(pop)
            bucket["winds"].append(round(float((entry.get("wind") or {}).get("speed") or 0.0) * 3.6, 1))
            bucket["conds"].append(cond_loc)
            bucket["icons"].append(entry["weather"][0].get("icon", "02d"))

    daily_forecast: list[dict[str, Any]] = []
    for d_str, b in list(daily_buckets.items())[:7]:
        mid = len(b["conds"]) // 2
        daily_forecast.append({
            "date": d_str,
            "day_name": _localize_day(d_str, lang),
            "temp_max": round(max(b["temps"]), 1),
            "temp_min": round(min(b["temps"]), 1),
            "condition": b["conds"][mid],
            "condition_code": None,
            "icon": b["icons"][mid],
            "rain_mm": round(b["rains"], 1),
            "rain_prob": max(b["pops"]) if b["pops"] else 0,
            "wind_speed": round(max(b["winds"]) if b["winds"] else 0.0, 1),
            "uv_index_max": None,
            "sunrise": "",
            "sunset": "",
        })

    w_main_desc = str(c_json["weather"][0].get("description") or c_json["weather"][0].get("main") or "Clear").lower()
    cond_localized = WEATHER_DESC_TRANSLATIONS.get(w_main_desc, {}).get(lang, w_main_desc.capitalize())
    wind_deg = int((c_json.get("wind") or {}).get("deg") or 0)
    rain_now = float((c_json.get("rain") or {}).get("1h") or (c_json.get("rain") or {}).get("3h") or 0.0)

    return {
        "provider": "openweather",
        "city_hint": c_json.get("name", ""),
        "temp": round(float(c_json["main"]["temp"]), 1),
        "feels_like": round(float(c_json["main"]["feels_like"]), 1),
        "temp_min": round(float(c_json["main"]["temp_min"]), 1),
        "temp_max": round(float(c_json["main"]["temp_max"]), 1),
        "humidity": int(c_json["main"]["humidity"]),
        "pressure": int(c_json["main"]["pressure"]),
        "wind_speed": round(float((c_json.get("wind") or {}).get("speed") or 0.0) * 3.6, 1),
        "wind_deg": wind_deg,
        "wind_direction": _wind_deg_to_direction(wind_deg, lang),
        "rainfall_mm": round(rain_now, 1),
        "clouds": int((c_json.get("clouds") or {}).get("all") or 0),
        "sunrise": _ts_to_clock(sunrise_ts),
        "sunset": _ts_to_clock(sunset_ts),
        "uv_index": None,
        "condition_code": None,
        "condition": cond_localized,
        "description": cond_localized,
        "icon": c_json["weather"][0].get("icon", "02d"),
        "rain_forecast_24h": {
            "expected": rain_24h > 1.0 or rain_prob_24h >= 50,
            "amount_mm": round(rain_24h, 1),
            "probability": rain_prob_24h,
        },
        "hourly_forecast": hourly_forecast,
        "forecast": daily_forecast,
        "daily_forecast": daily_forecast,
    }


def fetch_weather_from_api(
    lat: float,
    lon: float,
    lang: str = "en",
    force_refresh: bool = False,
) -> dict[str, Any]:
    """Fetches hyperlocal GPS-coordinate weather (Open-Meteo primary, OpenWeather secondary)."""
    if lang not in ("en", "mr", "hi"):
        lang = "en"

    if not (math.isfinite(lat) and math.isfinite(lon) and -90 <= lat <= 90 and -180 <= lon <= 180):
        raise ValueError("Latitude/longitude out of bounds.")

    # ~110m spatial precision + language key so cached responses match exact GPS spot and language
    cache_key = f"{round(lat, 3)}_{round(lon, 3)}_{lang}"
    if not force_refresh:
        try:
            cached = WeatherCache.query.filter_by(cache_key=cache_key).first()
            if cached:
                updated = cached.updated_at.replace(tzinfo=timezone.utc)
                elapsed = (datetime.now(timezone.utc) - updated).total_seconds()
                if elapsed < Config.WEATHER_CACHE_DURATION:
                    cached_data = json.loads(cached.weather_data_json)
                    if cached_data.get("is_live"):
                        cached_data["cached"] = True
                        return cached_data
        except Exception as db_err:
            logger.debug("Weather cache lookup skipped: %s", db_err)

    # Fetch live coordinate-exact forecast & locality
    raw_weather: dict[str, Any] | None = None
    last_error: Exception | None = None
    try:
        raw_weather = _fetch_open_meteo(lat, lon, lang)
    except Exception as exc:
        last_error = exc
        logger.warning("Open-Meteo fetch failed (%s), trying OpenWeather fallback...", exc)
        try:
            raw_weather = _fetch_openweather(lat, lon, lang)
        except Exception as ow_exc:
            last_error = ow_exc

    if raw_weather is None:
        raise WeatherServiceUnavailableError(
            f"Could not fetch live weather for coordinates ({lat:.4f}, {lon:.4f}): {last_error}"
        )

    location_info = reverse_geocode_coordinates(lat, lon, lang=lang)
    city_hint = raw_weather.pop("city_hint", "")
    if (not location_info.get("village")) and city_hint:
        location_info["locality"] = city_hint
        if city_hint.lower() not in location_info["display_name"].lower():
            location_info["display_name"] = f"{city_hint}, {location_info['display_name']}".strip(", ")

    daily = raw_weather.get("daily_forecast") or []
    rain_info = raw_weather.get("rain_forecast_24h") or {}
    rain_24h = float(rain_info.get("amount_mm") or 0.0)
    rain_prob_24h = int(rain_info.get("probability") or 0)

    warnings = _build_warnings(raw_weather, rain_24h, rain_prob_24h, daily, lang)
    insights = build_agriculture_insights(raw_weather, rain_24h, rain_prob_24h, daily, lang)
    updated_iso = datetime.now(timezone.utc).isoformat()

    result: dict[str, Any] = {
        **raw_weather,
        "is_live": True,
        "is_mock": False,
        "cached": False,
        "lat": round(lat, 5),
        "lon": round(lon, 5),
        "city": location_info["display_name"],
        "location": location_info,
        "warnings": warnings,
        "agri_insights": insights,
        "updated_at": updated_iso,
        "disclaimer": {
            "en": "Forecasts reflect meteorological estimates for your GPS coordinates. Recommendations are decision-support guidance only.",
            "mr": "अंदाज तुमच्या GPS ठिकाणच्या हवामान नोंदीवर आधारित आहेत. सल्ले केवळ निर्णय मदतीसाठी आहेत.",
            "hi": "पूर्वानुमान आपके GPS स्थान के मौसम डेटा पर आधारित हैं। सुझाव केवल निर्णय सहायता के लिए हैं।",
        }.get(lang),
    }

    try:
        cache_entry = WeatherCache.query.filter_by(cache_key=cache_key).first()
        if not cache_entry:
            cache_entry = WeatherCache(
                cache_key=cache_key,
                lat=lat,
                lon=lon,
                weather_data_json=json.dumps(result),
            )
            db.session.add(cache_entry)
        else:
            cache_entry.lat = lat
            cache_entry.lon = lon
            cache_entry.weather_data_json = json.dumps(result)
            cache_entry.updated_at = datetime.now(timezone.utc)
        db.session.commit()
    except Exception as save_err:
        db.session.rollback()
        logger.debug("Weather cache write error: %s", save_err)

    return result
