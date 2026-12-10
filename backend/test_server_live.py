"""
End-to-end live testing script for Agrisora.
"""
import sys
from pathlib import Path
if hasattr(sys.stdout, 'reconfigure'):
    sys.stdout.reconfigure(encoding='utf-8')
BASE_DIR = Path(__file__).resolve().parent
sys.path.append(str(BASE_DIR))

from app import app
import json

def run_live_sanity_checks():
    client = app.test_client()
    client.environ_base["HTTP_AUTHORIZATION"] = "Bearer mock_token_live_test"
    print("=" * 60)
    print("AGRISORA - BACKEND ENDPOINTS VERIFICATION")
    print("=" * 60)
    
    # 1. Health
    res = client.get("/api/health")
    print(f"1. GET /api/health -> Status: {res.status_code}")
    print(f"   Response: {res.get_json()}\n")
    assert res.status_code == 200
    
    # 2. Crop Recommend
    crop_payload = {
        "N": 90, "P": 42, "K": 43,
        "temperature": 24.0, "humidity": 82.0, "ph": 6.2, "rainfall": 210.0,
        "lang": "mr"
    }
    res = client.post("/api/crop/recommend", json=crop_payload)
    print(f"2. POST /api/crop/recommend (lang=mr) -> Status: {res.status_code}")
    crop_data = res.get_json()["data"]
    print(f"   Top Crop: {crop_data['top_crops'][0]['crop_name']} ({crop_data['top_crops'][0]['confidence']}%)")
    print(f"   Disclaimer: {crop_data['disclaimer'][:80]}...\n")
    assert res.status_code == 200
    
    # 3. Irrigation Suggest
    irr_payload = {
        "crop": "rice", "soil_moisture": 45.0, "lat": 19.99, "lon": 73.78, "lang": "hi"
    }
    res = client.post("/api/irrigation/suggest", json=irr_payload)
    print(f"3. POST /api/irrigation/suggest (lang=hi) -> Status: {res.status_code}")
    irr_data = res.get_json()["data"]
    print(f"   Status: {irr_data['status']}")
    print(f"   Reasons: {irr_data['reasons']}\n")
    assert res.status_code == 200
    
    # 4. Mandi Price
    res = client.get("/api/price/predict?commodity=Onion&lang=en")
    print(f"4. GET /api/price/predict (Onion) -> Status: {res.status_code}")
    pr_data = res.get_json()["data"]
    print(f"   Commodity: {pr_data['commodity']} at {pr_data['market']}")
    print(f"   Current: Rs. {pr_data['current_price']} -> 7-Day Forecast: Rs. {pr_data['forecast_7_days']} ({pr_data['trend']})\n")
    assert res.status_code == 200
    
    # 5. Weather
    res = client.get("/api/weather?lat=19.99&lon=73.78&lang=en")
    print(f"5. GET /api/weather -> Status: {res.status_code}")
    w_data = res.get_json()["data"]
    print(f"   City: {w_data['city']} | Temp: {w_data['temp']}°C | Rain Expected 24h: {w_data['rain_forecast_24h']['expected']}\n")
    assert res.status_code == 200
    
    # 6. Chatbot
    chat_payload = {"message": "How to prevent blight in tomato?", "lang": "mr"}
    res = client.post("/api/chat", json=chat_payload)
    print(f"6. POST /api/chat (lang=mr) -> Status: {res.status_code}")
    ch_data = res.get_json()["data"]
    print(f"   Reply preview: {ch_data['reply'][:120]}...\n")
    assert res.status_code == 200

    print("=" * 60)
    print("ALL MODULE SANITY CHECKS PASSED SUCCESSFULLY!")
    print("=" * 60)

if __name__ == "__main__":
    run_live_sanity_checks()
