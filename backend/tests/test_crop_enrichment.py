import sys
from pathlib import Path

import pytest

BASE_DIR = Path(__file__).resolve().parent.parent
sys.path.append(str(BASE_DIR))

from app import create_app
from data.crop_profiles import RAW_PROFILES, get_mandi_price_estimate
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
                uid="crop-enrich-user",
                email="crop-enrich@example.test",
                name="Crop Test Farmer",
                mobile="9876543211",
            )
        client.environ_base["HTTP_AUTHORIZATION"] = "Bearer mock_token_crop-enrich-user"
        yield client


@pytest.mark.parametrize("lang", ["en", "mr", "hi"])
def test_recommend_returns_enriched_localized_crop_profiles(client, lang):
    res = client.post(
        f"/api/crop/recommend?lang={lang}",
        json={
            "N": 80,
            "P": 45,
            "K": 40,
            "temperature": 25.0,
            "humidity": 82.0,
            "ph": 6.4,
            "rainfall": 220.0,
            "lang": lang,
        },
    )
    assert res.status_code == 200
    body = res.get_json()
    assert body["success"] is True
    crops = body["data"]["top_crops"]
    assert len(crops) == 3

    for item in crops:
        assert item["crop_name"]
        assert item["category"]
        assert item["season"]
        assert item["soil_suitability"]
        assert item["water_level"]
        assert item["growing_duration"]
        assert item["expected_yield"]
        assert item["explanation"]
        details = item["details"]
        for section in (
            "overview",
            "growing_requirements",
            "soil_preparation",
            "sowing_info",
            "water_management",
            "fertilizer_recommendations",
            "diseases_prevention",
            "harvesting_info",
        ):
            assert details[section], f"Missing {section} for {item['key']} in {lang}"


def test_mandi_price_estimate_only_uses_real_csv_commodities():
    assert get_mandi_price_estimate("rice", "en") is not None
    assert get_mandi_price_estimate("chickpea", "mr") is not None
    assert get_mandi_price_estimate("cotton", "hi") is not None
    assert get_mandi_price_estimate("coffee", "en") is None


def test_crop_profile_endpoint_supports_all_22_crops(client):
    assert len(RAW_PROFILES) == 22
    for key in RAW_PROFILES:
        res = client.get(f"/api/crop/profile/{key}?lang=mr")
        assert res.status_code == 200
        data = res.get_json()["data"]
        assert data["key"] == key
        assert data["crop_name"]
        assert data["details"]["overview"]
