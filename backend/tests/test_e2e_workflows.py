import io
import sys
from pathlib import Path

import cv2
import numpy as np
import pytest

BASE_DIR = Path(__file__).resolve().parent.parent
sys.path.append(str(BASE_DIR))

from app import create_app
from config import UPLOAD_DIR
from database import db
from services.firebase_service import _mock_users_store, create_farmer_profile


@pytest.fixture
def e2e_client(tmp_path):
    _mock_users_store.clear()
    db_file = tmp_path / "e2e.sqlite"
    app = create_app({
        "TESTING": True,
        "SQLALCHEMY_DATABASE_URI": f"sqlite:///{db_file.as_posix()}",
    })
    with app.test_client() as client:
        with app.app_context():
            db.create_all()
            create_farmer_profile(
                uid="farmer_a",
                email="farmera@example.test",
                name="Farmer A",
                mobile="9876543210",
                village="Niphad",
                district="Nashik",
                state="Maharashtra",
            )
            create_farmer_profile(
                uid="farmer_b",
                email="farmerb@example.test",
                name="Farmer B",
                mobile="9876543211",
                village="Yeola",
                district="Nashik",
                state="Maharashtra",
            )
        yield client
        with app.app_context():
            db.session.remove()
            db.engine.dispose()


def _headers(uid: str):
    return {"Authorization": f"Bearer mock_token_{uid}"}


def test_workflow_1_profile_edit_and_saved_crops(e2e_client):
    h_a = _headers("farmer_a")
    h_b = _headers("farmer_b")

    # Update profile (role escalation in payload must be ignored)
    upd = e2e_client.patch(
        "/api/auth/profile",
        json={
            "name": "Ramesh Updated",
            "mobile": "+919876500000",
            "village": "Sinnar",
            "role": "admin",
            "status": "disabled",
        },
        headers=h_a,
    )
    assert upd.status_code == 200
    user = upd.get_json()["data"]["user"]
    assert user["name"] == "Ramesh Updated"
    assert user["village"] == "Sinnar"
    assert user["role"] == "farmer"
    assert user["status"] == "active"

    # Crop recommendation + Save Crop + Update + User isolation
    rec = e2e_client.post(
        "/api/crop/recommend",
        json={
            "N": 85, "P": 45, "K": 40,
            "temperature": 25.0, "humidity": 80.0, "ph": 6.5, "rainfall": 200.0,
            "lang": "en",
        },
        headers=h_a,
    )
    assert rec.status_code == 200
    top_crop = rec.get_json()["data"]["top_crops"][0]

    saved = e2e_client.post(
        "/api/crop/saved",
        json={
            "crop_key": top_crop["key"],
            "crop_name": top_crop["crop_name"],
            "season": "Kharif",
            "area_acres": 3.5,
            "planting_date": "2026-06-20",
        },
        headers=h_a,
    )
    assert saved.status_code == 201
    crop_id = saved.get_json()["data"]["id"]

    # Farmer B cannot update or see Farmer A's saved crops
    assert len(e2e_client.get("/api/crop/saved", headers=h_b).get_json()["data"]) == 0
    assert e2e_client.patch(
        f"/api/crop/saved/{crop_id}",
        json={"area_acres": 5.0},
        headers=h_b,
    ).status_code == 404

    # Farmer A updates and lists saved crop
    patch_crop = e2e_client.patch(
        f"/api/crop/saved/{crop_id}",
        json={"area_acres": 4.0, "status": "harvested"},
        headers=h_a,
    )
    assert patch_crop.status_code == 200
    assert patch_crop.get_json()["data"]["status"] == "harvested"

    hist = e2e_client.get("/api/crop/history", headers=h_a)
    assert hist.status_code == 200
    assert len(hist.get_json()["data"]) == 1


def test_workflow_2_disease_history_and_rejected_upload_cleanup(e2e_client):
    h_a = _headers("farmer_a")
    before_uploads = set(p.name for p in UPLOAD_DIR.glob("*"))

    # Rejected dark image must NOT leave file in UPLOAD_DIR
    dark = np.zeros((224, 224, 3), dtype=np.uint8)
    _, buf_dark = cv2.imencode(".jpg", dark)
    res_dark = e2e_client.post(
        "/api/disease/detect",
        data={"image": (io.BytesIO(buf_dark), "dark_cleanup_test.jpg"), "lang": "en"},
        content_type="multipart/form-data",
        headers=h_a,
    )
    assert res_dark.status_code == 422
    after_dark_uploads = set(p.name for p in UPLOAD_DIR.glob("*"))
    assert after_dark_uploads == before_uploads

    # Valid leaf image succeeds and creates history entry
    img = np.zeros((256, 256, 3), dtype=np.uint8)
    img[:, :] = [35, 145, 45]
    cv2.line(img, (128, 20), (128, 236), (25, 100, 30), 3)
    for y in range(50, 210, 30):
        cv2.line(img, (128, y), (45, y - 20), (28, 110, 35), 2)
        cv2.line(img, (128, y), (210, y - 20), (28, 110, 35), 2)
    _, buf_leaf = cv2.imencode(".jpg", img)

    res_ok = e2e_client.post(
        "/api/disease/detect",
        data={"image": (io.BytesIO(buf_leaf), "leaf_e2e_test.jpg"), "lang": "en", "plant": "Tomato"},
        content_type="multipart/form-data",
        headers=h_a,
    )
    assert res_ok.status_code == 200
    img_id = res_ok.get_json()["data"]["image_id"]

    # Clean up test uploaded image after checking history
    try:
        hist = e2e_client.get("/api/disease/history?lang=en", headers=h_a)
        assert hist.status_code == 200
        items = hist.get_json()["data"]
        assert len(items) == 1
        assert items[0]["image_filename"] == img_id
        # Farmer B cannot see Farmer A's disease history
        assert len(e2e_client.get("/api/disease/history", headers=_headers("farmer_b")).get_json()["data"]) == 0
    finally:
        if img_id and (UPLOAD_DIR / img_id).exists():
            (UPLOAD_DIR / img_id).unlink()


def test_workflow_3_chatbot_multilingual_history_and_isolation(e2e_client):
    h_a = _headers("farmer_a")
    h_b = _headers("farmer_b")

    # Empty message rejected
    assert e2e_client.post("/api/chat", json={"message": "   ", "lang": "en"}, headers=h_a).status_code == 400

    for lang, msg in [
        ("en", "How to control stem borers in maize?"),
        ("mr", "टोमॅटो पिकाला किती दिवसांनी पाणी द्यावे?"),
        ("hi", "गेहूं के लिए सबसे अच्छी जैविक खाद कौन सी है?"),
    ]:
        res = e2e_client.post("/api/chat", json={"message": msg, "lang": lang}, headers=h_a)
        assert res.status_code == 200
        assert len(res.get_json()["data"]["reply"]) > 10

    hist_a = e2e_client.get("/api/chat/history?limit=10", headers=h_a).get_json()["data"]
    assert len(hist_a) == 6
    assert hist_a[0]["role"] == "user"
    assert hist_a[-1]["role"] == "model"

    # Farmer B must not see Farmer A's chat even if guessing device_id
    hist_b = e2e_client.get("/api/chat/history?limit=10", headers=h_b).get_json()["data"]
    assert len(hist_b) == 0

    # Clear Farmer A history
    assert e2e_client.delete("/api/chat/history", headers=h_a).status_code == 200
    assert len(e2e_client.get("/api/chat/history", headers=h_a).get_json()["data"]) == 0


def test_workflow_4_watering_schedules_and_notifications(e2e_client):
    h_a = _headers("farmer_a")

    # Create a due watering schedule
    res = e2e_client.post(
        "/api/irrigation/schedules",
        json={
            "crop_name": "Tomato",
            "scheduled_date": "2026-01-01",
            "scheduled_time": "06:30",
            "frequency_days": 3,
            "duration_minutes": 45,
            "notes": "Morning drip irrigation",
        },
        headers=h_a,
    )
    assert res.status_code == 201
    sched_id = res.get_json()["data"]["id"]

    # Notifications endpoint surfaces due watering reminder + welcome
    notif_res = e2e_client.get("/api/notifications", headers=h_a).get_json()["data"]
    assert notif_res["unread_count"] >= 2
    first_id = notif_res["notifications"][0]["id"]

    # Toggle read -> unread -> mark all read
    assert e2e_client.patch(
        f"/api/notifications/{first_id}/read", json={"is_read": True}, headers=h_a
    ).get_json()["data"]["is_read"] is True
    assert e2e_client.post("/api/notifications/read-all", json={}, headers=h_a).status_code == 200
    assert e2e_client.get("/api/notifications", headers=h_a).get_json()["data"]["unread_count"] == 0

    # Complete & delete schedule
    assert e2e_client.patch(
        f"/api/irrigation/schedules/{sched_id}",
        json={"is_completed": True},
        headers=h_a,
    ).get_json()["data"]["is_completed"] is True
    assert e2e_client.delete(f"/api/irrigation/schedules/{sched_id}", headers=h_a).status_code == 200


def test_workflow_5_expenses_and_inr_profit_calculation(e2e_client):
    h_a = _headers("farmer_a")

    # Add two expenses
    e1 = e2e_client.post(
        "/api/expenses",
        json={
            "title": "Onion Seeds",
            "category": "Seeds",
            "crop_name": "Onion",
            "amount_inr": 4500.50,
            "expense_date": "2026-06-15",
        },
        headers=h_a,
    )
    assert e1.status_code == 201
    e2 = e2e_client.post(
        "/api/expenses",
        json={
            "title": "Urea & DAP",
            "category": "Fertilizers",
            "crop_name": "Onion",
            "amount_inr": 5499.50,
            "expense_date": "2026-07-01",
        },
        headers=h_a,
    )
    assert e2.status_code == 201

    listed = e2e_client.get("/api/expenses", headers=h_a).get_json()["data"]
    assert listed["total_expenses_inr"] == 10000.0

    # Profit scenario: 20 quintals * Rs 1800 = Rs 36000; extra cost Rs 2000 -> total cost 12000 -> net profit 24000
    profit = e2e_client.post(
        "/api/expenses/calculate",
        json={
            "crop_name": "Onion",
            "expected_yield": 20,
            "selling_price_per_unit": 1800,
            "additional_cost": 2000,
        },
        headers=h_a,
    ).get_json()["data"]
    assert profit["total_expenses_inr"] == 12000.0
    assert profit["gross_revenue_inr"] == 36000.0
    assert profit["net_profit_inr"] == 24000.0
    assert profit["is_profit"] is True
    assert profit["break_even_price_inr"] == 600.0

    # Loss scenario
    loss = e2e_client.post(
        "/api/expenses/calculate",
        json={
            "crop_name": "Onion",
            "expected_yield": 5,
            "selling_price_per_unit": 1000,
            "additional_cost": 0,
        },
        headers=h_a,
    ).get_json()["data"]
    assert loss["net_profit_inr"] == -5000.0
    assert loss["is_profit"] is False


def test_workflow_6_marketplace_crud_search_and_ownership(e2e_client):
    h_a = _headers("farmer_a")
    h_b = _headers("farmer_b")

    create_res = e2e_client.post(
        "/api/marketplace/products",
        json={
            "title": "Nashik Red Onions Grade A",
            "category": "Vegetables",
            "quantity": 25,
            "unit": "Quintal",
            "price_per_unit_inr": 1950,
            "description": "Sun-cured export quality bulbs",
        },
        headers=h_a,
    )
    assert create_res.status_code == 201
    product = create_res.get_json()["data"]
    pid = product["id"]
    assert product["farmer_name"] == "Farmer A"
    assert product["farmer_mobile"] == "9876543210"

    # Farmer B can search and see Farmer A's product
    search_res = e2e_client.get("/api/marketplace/products?q=Nashik", headers=h_b).get_json()["data"]
    assert len(search_res) == 1
    assert search_res[0]["id"] == pid

    # Farmer B CANNOT edit or delete Farmer A's listing
    assert e2e_client.patch(
        f"/api/marketplace/products/{pid}",
        json={"price_per_unit_inr": 1},
        headers=h_b,
    ).status_code == 403
    assert e2e_client.delete(f"/api/marketplace/products/{pid}", headers=h_b).status_code == 403

    # Farmer A can edit and delete
    assert e2e_client.patch(
        f"/api/marketplace/products/{pid}",
        json={"price_per_unit_inr": 2100},
        headers=h_a,
    ).get_json()["data"]["price_per_unit_inr"] == 2100.0
    assert e2e_client.delete(f"/api/marketplace/products/{pid}", headers=h_a).status_code == 200


def test_price_case_insensitive_prediction_consistency(e2e_client):
    h_a = _headers("farmer_a")
    res_upper = e2e_client.get("/api/price/predict?commodity=Onion&lang=en", headers=h_a).get_json()["data"]
    res_lower = e2e_client.get("/api/price/predict?commodity=onion&lang=en", headers=h_a).get_json()["data"]
    assert res_upper["commodity_raw"] == "Onion"
    assert res_lower["commodity_raw"] == "Onion"
    assert res_upper["forecast_7_days"] == res_lower["forecast_7_days"]
    assert res_upper["forecast_30_days"] == res_lower["forecast_30_days"]

    comm_res = e2e_client.get("/api/price/commodities?lang=en", headers=h_a).get_json()["data"]
    assert "commodity_markets" in comm_res
    assert "Onion" in comm_res["commodity_markets"]
    assert "state_markets" in comm_res
    assert "Maharashtra" in comm_res["state_markets"]
    assert "Rahuri" in comm_res["commodity_markets"]["Onion"]
    assert "market_details" in comm_res
    assert comm_res["market_details"]["Rahuri"]["district"] == "Ahmednagar"

    rahuri_res = e2e_client.get(
        "/api/price/predict?commodity=Onion&state=Maharashtra&market=Rahuri&lang=en",
        headers=h_a,
    ).get_json()["data"]
    assert rahuri_res["market"] == "Rahuri"
    assert rahuri_res["state"] == "Maharashtra"
    assert len(rahuri_res["history"]) == 20
