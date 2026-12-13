import io
import sys
from pathlib import Path
import pytest
import numpy as np
import cv2
import jwt
from datetime import datetime, timezone

BASE_DIR = Path(__file__).resolve().parent.parent
sys.path.append(str(BASE_DIR))

from app import create_app
from config import UPLOAD_DIR
from database import User, db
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
                uid="api-test-user",
                email="api-test@example.test",
                name="API Test",
                mobile="9876543210",
            )
        client.environ_base["HTTP_AUTHORIZATION"] = "Bearer mock_token_api-test-user"
        yield client

def test_health_check(client):
    res = client.get("/api/health")
    assert res.status_code == 200
    data = res.get_json()
    assert data["success"] is True
    assert data["modules"]["crop_recommendation"] is True
    assert data["modules"]["plant_disease_detection"] is True

def test_crop_recommendation_valid(client):
    payload = {
        "N": 80,
        "P": 45,
        "K": 40,
        "temperature": 25.5,
        "humidity": 80.0,
        "ph": 6.5,
        "rainfall": 200.0,
        "lang": "en"
    }
    res = client.post("/api/crop/recommend", json=payload)
    assert res.status_code == 200
    data = res.get_json()
    assert data["success"] is True
    assert len(data["data"]["top_crops"]) == 3
    assert "disclaimer" in data["data"]

def test_crop_recommendation_invalid(client):
    payload = {
        "N": 9999,  # Out of range
        "P": 45,
        "K": 40
    }
    res = client.post("/api/crop/recommend", json=payload)
    assert res.status_code == 400
    data = res.get_json()
    assert data["success"] is False

def test_crop_list(client):
    res = client.get("/api/crop/crops?lang=mr")
    assert res.status_code == 200
    data = res.get_json()
    assert data["success"] is True
    assert len(data["data"]) == 22

def test_disease_classes(client):
    res = client.get("/api/disease/classes?lang=hi")
    assert res.status_code == 200
    data = res.get_json()
    assert data["success"] is True
    assert len(data["data"]) == 38

def test_disease_plants(client):
    res = client.get("/api/disease/plants?lang=en")
    assert res.status_code == 200
    data = res.get_json()
    assert data["success"] is True
    ids = [item["id"] for item in data["data"]]
    assert ids[0] == "auto"
    assert "Tomato" in ids
    assert "Apple" in ids

def test_disease_detection_with_leaf(client):
    # Create textured green leaf-like image so blur & vegetal checks pass
    img = np.zeros((256, 256, 3), dtype=np.uint8)
    img[:, :] = [35, 145, 45]  # Green BGR
    cv2.line(img, (128, 20), (128, 236), (25, 100, 30), 3)
    for y in range(50, 210, 30):
        cv2.line(img, (128, y), (45, y - 20), (28, 110, 35), 2)
        cv2.line(img, (128, y), (210, y - 20), (28, 110, 35), 2)
    is_success, buffer = cv2.imencode(".jpg", img)
    io_buf = io.BytesIO(buffer)
    
    res = client.post(
        "/api/disease/detect",
        data={"image": (io_buf, "test_leaf.jpg"), "lang": "en", "plant": "Tomato"},
        content_type="multipart/form-data"
    )
    assert res.status_code == 200
    data = res.get_json()
    assert data["success"] is True
    assert data["data"]["plant_filter"] == "Tomato"
    assert len(data["data"]["top_predictions"]) == 3
    assert "symptoms" in data["data"]
    assert "disclaimer" in data["data"]
    img_id = data["data"].get("image_id")
    if img_id and (UPLOAD_DIR / img_id).exists():
        (UPLOAD_DIR / img_id).unlink()

def test_disease_detection_quality_gates(client):
    # 1. Pure black image -> too_dark
    dark = np.zeros((224, 224, 3), dtype=np.uint8)
    _, buf_dark = cv2.imencode(".jpg", dark)
    res_dark = client.post(
        "/api/disease/detect",
        data={"image": (io.BytesIO(buf_dark), "dark.jpg"), "lang": "en"},
        content_type="multipart/form-data"
    )
    assert res_dark.status_code == 422
    assert res_dark.get_json()["error_code"] == "too_dark"

    # 2. Blurry green image -> blurry
    blur = np.zeros((256, 256, 3), dtype=np.uint8)
    blur[:, :] = [40, 140, 50]
    _, buf_blur = cv2.imencode(".jpg", blur)
    res_blur = client.post(
        "/api/disease/detect",
        data={"image": (io.BytesIO(buf_blur), "blur.jpg"), "lang": "en"},
        content_type="multipart/form-data"
    )
    assert res_blur.status_code == 422
    assert res_blur.get_json()["error_code"] == "blurry"

    # 3. Low resolution image -> low_resolution
    tiny = np.zeros((64, 64, 3), dtype=np.uint8)
    _, buf_tiny = cv2.imencode(".jpg", tiny)
    res_tiny = client.post(
        "/api/disease/detect",
        data={"image": (io.BytesIO(buf_tiny), "tiny.jpg"), "lang": "en"},
        content_type="multipart/form-data"
    )
    assert res_tiny.status_code == 422
    assert res_tiny.get_json()["error_code"] == "low_resolution"

def test_weather_endpoint(client, monkeypatch):
    class _Resp:
        def __init__(self, status_code, payload):
            self.status_code = status_code
            self._payload = payload

        def json(self):
            return self._payload

    def _fake_get(url, params=None, headers=None, timeout=None):
        if "open-meteo.com" in url:
            return _Resp(200, {
                "current": {
                    "time": "2026-12-13T10:00",
                    "temperature_2m": 27.5,
                    "apparent_temperature": 28.4,
                    "relative_humidity_2m": 62,
                    "precipitation": 0.0,
                    "weather_code": 2,
                    "cloud_cover": 35,
                    "surface_pressure": 1014,
                    "wind_speed_10m": 11.2,
                    "wind_direction_10m": 225,
                },
                "hourly": {
                    "time": [
                        f"2026-12-{13 + (h // 24):02d}T{h % 24:02d}:00"
                        for h in range(48)
                    ],
                    "temperature_2m": [25.0 + (h % 6) for h in range(48)],
                    "relative_humidity_2m": [60 for _ in range(48)],
                    "precipitation_probability": [15 for _ in range(48)],
                    "precipitation": [0.0 for _ in range(48)],
                    "weather_code": [2 for _ in range(48)],
                    "wind_speed_10m": [10.0 for _ in range(48)],
                },
                "daily": {
                    "time": [f"2026-12-{13 + d:02d}" for d in range(7)],
                    "weather_code": [2 for _ in range(7)],
                    "temperature_2m_max": [31.0 for _ in range(7)],
                    "temperature_2m_min": [18.5 for _ in range(7)],
                    "sunrise": ["2026-12-13T06:48" for _ in range(7)],
                    "sunset": ["2026-12-13T17:58" for _ in range(7)],
                    "uv_index_max": [6.5 for _ in range(7)],
                    "precipitation_sum": [0.0 for _ in range(7)],
                    "precipitation_probability_max": [15 for _ in range(7)],
                    "wind_speed_10m_max": [14.0 for _ in range(7)],
                },
            })
        return _Resp(200, {
            "address": {
                "village": "Ozar",
                "county": "Niphad",
                "state_district": "Nashik District",
                "state": "Maharashtra",
            }
        })

    monkeypatch.setattr("services.weather_service.requests.get", _fake_get)
    res = client.get("/api/weather/current?lat=20.0882&lon=73.9277&lang=mr")
    assert res.status_code == 200
    data = res.get_json()
    assert data["success"] is True
    assert data["data"]["location"]["village"] == "Ozar"
    assert len(data["data"]["hourly_forecast"]) == 24
    assert len(data["data"]["forecast"]) == 7
    assert len(data["data"]["agri_insights"]) >= 5

def test_irrigation_suggest(client):
    payload = {
        "crop": "tomato",
        "soil_moisture": 30.0,  # Below min (45%) -> should say irrigate now
        "lang": "en"
    }
    res = client.post("/api/irrigation/suggest", json=payload)
    assert res.status_code == 200
    data = res.get_json()
    assert data["success"] is True
    assert data["data"]["status_code"] in ["irrigate_now", "irrigate_later", "no_irrigation"]
    assert len(data["data"]["reasons"]) > 0
    assert "disclaimer" in data["data"]

def test_price_commodities(client):
    res = client.get("/api/price/commodities?lang=hi")
    assert res.status_code == 200
    data = res.get_json()
    assert data["success"] is True
    assert len(data["data"]["commodities"]) > 0

def test_price_predict(client):
    res = client.get("/api/price/predict?commodity=Onion&lang=en")
    assert res.status_code == 200
    data = res.get_json()
    assert data["success"] is True
    assert "forecast_7_days" in data["data"]
    assert "trend" in data["data"]
    assert len(data["data"]["history"]) > 0

def test_chatbot(client):
    payload = {
        "message": "How much water does wheat need in winter?",
        "lang": "en"
    }
    res = client.post("/api/chat", json=payload)
    assert res.status_code == 200
    data = res.get_json()
    assert data["success"] is True
    assert len(data["data"]["reply"]) > 0
