import json
import time
from datetime import datetime, timezone, timedelta
import requests
from config import Config
from database import db, WeatherCache

# OpenWeatherMap condition translation dictionaries
WEATHER_DESC_TRANSLATIONS = {
    "clear sky": {"en": "Clear sky", "mr": "निरभ्र आकाश", "hi": "साफ आसमान"},
    "few clouds": {"en": "Few clouds", "mr": "अंशतः ढगाळ", "hi": "थोड़े बादल"},
    "scattered clouds": {"en": "Scattered clouds", "mr": "विखुरलेले ढग", "hi": "बिखरे हुए बादल"},
    "broken clouds": {"en": "Broken clouds", "mr": "ढगाळ वातावरण", "hi": "घने बादल"},
    "overcast clouds": {"en": "Overcast clouds", "mr": "दाट ढग", "hi": "बादल छाए रहेंगे"},
    "light rain": {"en": "Light rain", "mr": "हलका पाऊस", "hi": "हल्की बारिश"},
    "moderate rain": {"en": "Moderate rain", "mr": "मध्यम पाऊस", "hi": "मध्यम बारिश"},
    "heavy intensity rain": {"en": "Heavy rain", "mr": "मुसळधार पाऊस", "hi": "भारी बारिश"},
    "thunderstorm": {"en": "Thunderstorm", "mr": "वादळी पाऊस", "hi": "आंधी तूफान"},
    "mist": {"en": "Mist", "mr": "धुके", "hi": "धुंध"},
    "haze": {"en": "Haze", "mr": "धुरकट वातावरण", "hi": "धुंधलापन"},
}

def get_demo_weather(lat, lon, lang="en"):
    """Returns realistic mock weather data if API key is not configured."""
    now = datetime.now()
    forecast = []
    for i in range(1, 6):
        day_date = now + timedelta(days=i)
        forecast.append({
            "date": day_date.strftime("%Y-%m-%d"),
            "day_name": day_date.strftime("%A"),
            "temp_max": round(31.5 + (i % 3) * 1.2, 1),
            "temp_min": round(21.0 + (i % 2) * 1.1, 1),
            "humidity": 65 + (i * 3) % 20,
            "condition": "Scattered clouds" if i % 2 == 0 else "Partly sunny",
            "rain_prob": 20 if i != 2 else 70,
            "rain_mm": 0.0 if i != 2 else 12.5,
            "wind_speed": 12.0
        })
        
    weather_data = {
        "is_mock": True,
        "city": "Nashik / Regional Agricultural Zone",
        "lat": round(lat, 4),
        "lon": round(lon, 4),
        "temp": 28.5,
        "feels_like": 30.1,
        "temp_min": 21.0,
        "temp_max": 32.5,
        "humidity": 68,
        "pressure": 1012,
        "wind_speed": 14.4,
        "wind_deg": 240,
        "clouds": 40,
        "condition": "Scattered clouds",
        "description": "Scattered clouds with mild breeze",
        "icon": "03d",
        "rain_forecast_24h": {
            "expected": False,
            "amount_mm": 0.0,
            "probability": 20
        },
        "forecast": forecast
    }
    return localize_weather(weather_data, lang)

def localize_weather(data, lang="en"):
    if lang == "en":
        return data
        
    cond_raw = data.get("condition", "").lower()
    trans = WEATHER_DESC_TRANSLATIONS.get(cond_raw, None)
    if trans and lang in trans:
        data["condition"] = trans[lang]
        data["description"] = trans[lang]
        
    for item in data.get("forecast", []):
        f_cond = item.get("condition", "").lower()
        f_trans = WEATHER_DESC_TRANSLATIONS.get(f_cond, None)
        if f_trans and lang in f_trans:
            item["condition"] = f_trans[lang]
            
    return data

def fetch_weather_from_api(lat, lon, lang="en"):
    api_key = Config.OPENWEATHER_API_KEY
    if not api_key or api_key == "your_openweather_api_key_here":
        return get_demo_weather(lat, lon, lang)
        
    # Check 10-minute SQLite cache
    cache_key = f"{round(lat, 2)}_{round(lon, 2)}"
    try:
        cached = WeatherCache.query.filter_by(cache_key=cache_key).first()
        if cached:
            # Check age
            elapsed = (datetime.now(timezone.utc) - cached.updated_at.replace(tzinfo=timezone.utc)).total_seconds()
            if elapsed < Config.WEATHER_CACHE_DURATION:
                cached_data = json.loads(cached.weather_data_json)
                cached_data["cached"] = True
                return localize_weather(cached_data, lang)
    except Exception as db_err:
        print(f"Cache check note: {db_err}")

    # Fetch live current weather + 5-day forecast
    try:
        curr_url = "https://api.openweathermap.org/data/2.5/weather"
        curr_resp = requests.get(curr_url, params={
            "lat": lat, "lon": lon, "appid": api_key, "units": "metric"
        }, timeout=8)
        
        forecast_url = "https://api.openweathermap.org/data/2.5/forecast"
        fc_resp = requests.get(forecast_url, params={
            "lat": lat, "lon": lon, "appid": api_key, "units": "metric"
        }, timeout=8)
        
        if curr_resp.status_code != 200:
            print(f"OpenWeather API error: {curr_resp.text}")
            return get_demo_weather(lat, lon, lang)
            
        c_json = curr_resp.json()
        f_json = fc_resp.json() if fc_resp.status_code == 200 else {}
        
        # Aggregate 5-day daily forecast from 3-hour slices
        forecast = []
        rain_24h = 0.0
        rain_prob_24h = 0
        
        if "list" in f_json:
            daily_buckets = {}
            for idx, entry in enumerate(f_json["list"]):
                dt_txt = entry.get("dt_txt", "")
                date_str = dt_txt.split(" ")[0] if " " in dt_txt else ""
                
                # Check rain in first 24h (approx first 8 slices)
                if idx < 8:
                    rain_slice = entry.get("rain", {}).get("3h", 0.0)
                    rain_24h += rain_slice
                    pop = entry.get("pop", 0) * 100
                    if pop > rain_prob_24h:
                        rain_prob_24h = int(pop)
                        
                if date_str not in daily_buckets:
                    daily_buckets[date_str] = {
                        "temps": [],
                        "humidities": [],
                        "conditions": [],
                        "rain_mm": 0.0,
                        "rain_probs": [],
                        "dt": entry.get("dt")
                    }
                daily_buckets[date_str]["temps"].append(entry["main"]["temp"])
                daily_buckets[date_str]["humidities"].append(entry["main"]["humidity"])
                daily_buckets[date_str]["conditions"].append(entry["weather"][0]["main"])
                daily_buckets[date_str]["rain_mm"] += entry.get("rain", {}).get("3h", 0.0)
                daily_buckets[date_str]["rain_probs"].append(int(entry.get("pop", 0) * 100))

            for d_str, b_data in list(daily_buckets.items())[:5]:
                d_obj = datetime.strptime(d_str, "%Y-%m-%d")
                forecast.append({
                    "date": d_str,
                    "day_name": d_obj.strftime("%A"),
                    "temp_max": round(max(b_data["temps"]), 1),
                    "temp_min": round(min(b_data["temps"]), 1),
                    "humidity": int(sum(b_data["humidities"]) / len(b_data["humidities"])),
                    "condition": b_data["conditions"][len(b_data["conditions"])//2],
                    "rain_mm": round(b_data["rain_mm"], 1),
                    "rain_prob": max(b_data["rain_probs"]) if b_data["rain_probs"] else 0
                })

        weather_data = {
            "is_mock": False,
            "city": c_json.get("name", "Local Field"),
            "lat": lat,
            "lon": lon,
            "temp": round(c_json["main"]["temp"], 1),
            "feels_like": round(c_json["main"]["feels_like"], 1),
            "temp_min": round(c_json["main"]["temp_min"], 1),
            "temp_max": round(c_json["main"]["temp_max"], 1),
            "humidity": c_json["main"]["humidity"],
            "pressure": c_json["main"]["pressure"],
            "wind_speed": round(c_json["wind"]["speed"] * 3.6, 1),  # convert to km/h
            "wind_deg": c_json["wind"].get("deg", 0),
            "clouds": c_json.get("clouds", {}).get("all", 0),
            "condition": c_json["weather"][0]["main"],
            "description": c_json["weather"][0]["description"].capitalize(),
            "icon": c_json["weather"][0].get("icon", "02d"),
            "rain_forecast_24h": {
                "expected": rain_24h > 1.0 or rain_prob_24h > 50,
                "amount_mm": round(rain_24h, 1),
                "probability": rain_prob_24h
            },
            "forecast": forecast
        }

        # Cache in SQLite
        try:
            cache_entry = WeatherCache.query.filter_by(cache_key=cache_key).first()
            if not cache_entry:
                cache_entry = WeatherCache(
                    cache_key=cache_key,
                    lat=lat,
                    lon=lon,
                    weather_data_json=json.dumps(weather_data)
                )
                db.session.add(cache_entry)
            else:
                cache_entry.weather_data_json = json.dumps(weather_data)
                cache_entry.updated_at = datetime.now(timezone.utc)
            db.session.commit()
        except Exception as save_err:
            db.session.rollback()
            print(f"Cache write error: {save_err}")

        return localize_weather(weather_data, lang)
    except Exception as e:
        print(f"Weather request failed ({e}), using realistic demo data...")
        return get_demo_weather(lat, lon, lang)
