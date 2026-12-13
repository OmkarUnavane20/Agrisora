import sys
from pathlib import Path

import pytest
import requests

BASE_DIR = Path(__file__).resolve().parent.parent
sys.path.append(str(BASE_DIR))

from app import create_app
from database import db
from services.firebase_service import _mock_users_store, create_farmer_profile


@pytest.fixture
def client():
    _mock_users_store.clear()
    app = create_app({
        "TESTING": True,
        "SQLALCHEMY_DATABASE_URI": "sqlite:///:memory:",
    })
    with app.test_client() as client:
        with app.app_context():
            db.create_all()
            create_farmer_profile(
                uid="weather-test-user",
                email="weather-test@example.test",
                name="Weather Farmer",
                mobile="9876543212",
            )
        client.environ_base["HTTP_AUTHORIZATION"] = "Bearer mock_token_weather-test-user"
        yield client


class _FakeResp:
    def __init__(self, status_code, payload):
        self.status_code = status_code
        self._payload = payload

    def json(self):
        return self._payload


def _open_meteo_payload(temp: float, rain_prob: int, rain_mm: float, wind_speed: float, uv: float):
    return {
        "current": {
            "time": "2026-12-13T09:00",
            "temperature_2m": temp,
            "apparent_temperature": temp + 1.5,
            "relative_humidity_2m": 74,
            "precipitation": rain_mm,
            "weather_code": 63 if rain_mm > 0 else 1,
            "cloud_cover": 60 if rain_mm > 0 else 20,
            "surface_pressure": 1011,
            "wind_speed_10m": wind_speed,
            "wind_direction_10m": 270,
        },
        "hourly": {
            "time": [f"2026-12-{13 + (h // 24):02d}T{h % 24:02d}:00" for h in range(48)],
            "temperature_2m": [temp - 2 + (h % 5) for h in range(48)],
            "relative_humidity_2m": [70 for _ in range(48)],
            "precipitation_probability": [rain_prob for _ in range(48)],
            "precipitation": [round(rain_mm / 24, 2) for _ in range(48)],
            "weather_code": [63 if rain_mm > 0 else 1 for _ in range(48)],
            "wind_speed_10m": [wind_speed for _ in range(48)],
        },
        "daily": {
            "time": [f"2026-12-{13 + d:02d}" for d in range(7)],
            "weather_code": [63 if rain_mm > 0 and d == 0 else 1 for d in range(7)],
            "temperature_2m_max": [temp + 4 for _ in range(7)],
            "temperature_2m_min": [temp - 8 for _ in range(7)],
            "sunrise": ["2026-12-13T06:45" for _ in range(7)],
            "sunset": ["2026-12-13T18:02" for _ in range(7)],
            "uv_index_max": [uv for _ in range(7)],
            "precipitation_sum": [rain_mm if d == 0 else 0.0 for d in range(7)],
            "precipitation_probability_max": [rain_prob if d == 0 else 10 for d in range(7)],
            "wind_speed_10m_max": [wind_speed + 3 for _ in range(7)],
        },
    }


def test_different_villages_and_districts_get_coordinate_specific_weather(client, monkeypatch):
    def _fake_get(url, params=None, headers=None, timeout=None):
        lat = float(params.get("lat") or params.get("latitude") or 0)
        if "open-meteo.com" in url:
            # Village A (Rahuri area) vs Town B (Solapur district)
            if abs(lat - 19.386) < 0.05:
                return _FakeResp(200, _open_meteo_payload(temp=26.2, rain_prob=85, rain_mm=28.0, wind_speed=22.0, uv=5.2))
            return _FakeResp(200, _open_meteo_payload(temp=36.8, rain_prob=5, rain_mm=0.0, wind_speed=8.5, uv=9.1))
        if abs(lat - 19.386) < 0.05:
            return _FakeResp(200, {
                "address": {
                    "village": "Deolali Pravara",
                    "county": "Rahuri",
                    "state_district": "Ahilyanagar District",
                    "state": "Maharashtra",
                }
            })
        return _FakeResp(200, {
            "address": {
                "town": "Barshi",
                "county": "Barshi",
                "state_district": "Solapur District",
                "state": "Maharashtra",
            }
        })

    monkeypatch.setattr("services.weather_service.requests.get", _fake_get)

    res_village = client.get("/api/weather/current?lat=19.386&lon=74.648&lang=en")
    res_town = client.get("/api/weather/current?lat=18.234&lon=75.691&lang=en")

    assert res_village.status_code == 200
    assert res_town.status_code == 200

    v_data = res_village.get_json()["data"]
    t_data = res_town.get_json()["data"]

    assert v_data["location"]["village"] == "Deolali Pravara"
    assert v_data["location"]["taluka"] == "Rahuri"
    assert v_data["temp"] == 26.2
    assert v_data["rain_forecast_24h"]["expected"] is True
    assert any(w["type"] == "heavy_rain" for w in v_data["warnings"])

    assert t_data["location"]["locality"] == "Barshi"
    assert t_data["location"]["district"] == "Solapur District"
    assert t_data["temp"] == 36.8
    assert t_data["uv_index"] == 9.1
    assert any(w["type"] == "high_uv" for w in t_data["warnings"])
    assert len(t_data["hourly_forecast"]) == 24
    assert len(t_data["daily_forecast"]) == 7


def test_coordinate_validation_rejects_missing_or_out_of_bounds(client):
    assert client.get("/api/weather/current").status_code == 400
    assert client.get("/api/weather/current?lat=99.0&lon=74.0").status_code == 400
    assert client.get("/api/weather/current?lat=19.1&lon=abc").status_code == 400
    assert client.get("/api/weather?lat=19.1&lon=250.0").status_code == 400


def test_weather_api_unavailable_returns_503_without_silent_demo_fallback(client, monkeypatch):
    def _offline_get(*args, **kwargs):
        raise requests.exceptions.ConnectionError("Network unreachable")

    monkeypatch.setattr("services.weather_service.requests.get", _offline_get)

    res = client.get("/api/weather/current?lat=19.386&lon=74.648&lang=mr")
    assert res.status_code == 503
    body = res.get_json()
    assert body["success"] is False
    assert body["error_code"] == "weather_unavailable"

    # Irrigation endpoint still degrades gracefully offline
    irr_res = client.post(
        "/api/irrigation/suggest",
        json={"crop": "tomato", "soil_moisture": 25.0, "lat": 19.386, "lon": 74.648, "lang": "en"},
    )
    assert irr_res.status_code == 200
    assert irr_res.get_json()["data"]["status_code"] == "irrigate_now"
