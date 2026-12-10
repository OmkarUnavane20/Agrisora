"""
End-to-End Test Script for Improved Plant Disease Detection Pipeline
---------------------------------------------------------------------
Runs sample leaf images (real ground-truth photos from gopalkumr/Plant-disease-detection
plus synthetic quality-gate failure images) through the full Flask API pipeline:
  EXIF/RGB -> Quality Gate (Blur, Brightness, Min Res) -> HSV Leaf Mask & Auto-Crop ->
  Batched 4-view TTA -> Plant Logit Masking & Softmax -> Top-3 & Uncertainty Check -> Knowledge Base.

Usage:
    cd C:\\Agrisora\\backend
    python test_disease_pipeline.py
"""

import io
import sys
from pathlib import Path

import cv2
import numpy as np

BASE_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(BASE_DIR))

from app import create_app
from services.firebase_service import _mock_users_store, create_farmer_profile


def run_pipeline_checks():
    _mock_users_store.clear()
    app = create_app({"TESTING": True, "SQLALCHEMY_DATABASE_URI": "sqlite:///:memory:"})

    with app.test_client() as client:
        create_farmer_profile(
            uid="pipeline_tester",
            email="tester@agrisora.app",
            name="Pipeline Tester",
            mobile="9876543210",
        )
        headers = {"Authorization": "Bearer mock_token_pipeline_tester"}

        print("\n=== 1. Plant Options Endpoint (/api/disease/plants) ===")
        plants_res = client.get("/api/disease/plants?lang=en", headers=headers).get_json()
        print(f"Loaded {len(plants_res['data'])} options. First 5:", plants_res["data"][:5])

        print("\n=== 2. Real Leaf Samples (Auto vs Plant-Filtered) ===")
        samples_dir = BASE_DIR / "data" / "sample_leaves"
        sample_cases = [
            ("Apple_scab.JPG", "Apple", "Apple___Apple_scab"),
            ("apple_black_rot.JPG", "Apple", "Apple___Black_rot"),
            ("cherry_healthy.JPG", "Cherry", "Cherry___healthy"),
            ("cherry_powdery_mildew.JPG", "Cherry", "Cherry___Powdery_mildew"),
            ("potato_healthy.JPG", "Potato", "Potato___healthy"),
        ]

        passed = 0
        for fname, plant, expected in sample_cases:
            path = samples_dir / fname
            if not path.exists():
                print(f"[SKIP] Missing sample file: {path}")
                continue

            with open(path, "rb") as f:
                res = client.post(
                    "/api/disease/detect",
                    data={"image": (f, fname), "plant": plant, "lang": "en"},
                    content_type="multipart/form-data",
                    headers=headers,
                )
            body = res.get_json()
            d = body["data"]
            ok = d["class_name"] == expected
            passed += int(ok)
            status = "PASS" if ok else "FAIL"
            print(
                f"[{status}] {fname:26s} | plant={plant:6s} -> {d['class_name']} "
                f"({d['confidence']}%, uncertain={d['uncertain']}, crop={d['quality_metrics']['auto_cropped']})"
            )
            print("       Top 3:", [(x["class_name"], x["confidence"]) for x in d["top_predictions"]])

        print(f"\nSample Accuracy: {passed}/{len(sample_cases)}")

        print("\n=== 3. Quality Gate Failure Cases ===")
        # A. Blurry image
        blur_img = cv2.GaussianBlur(cv2.imread(str(samples_dir / "cherry_healthy.JPG")), (15, 15), 0)
        _, buf = cv2.imencode(".jpg", blur_img)
        r = client.post(
            "/api/disease/detect",
            data={"image": (io.BytesIO(buf), "blurry.jpg"), "plant": "Cherry", "lang": "en"},
            content_type="multipart/form-data",
            headers=headers,
        )
        print("Blurry check ->", r.status_code, r.get_json()["error_code"], "|", r.get_json()["error"])

        # B. Dark image
        dark_img = np.full((256, 256, 3), 10, dtype=np.uint8)
        _, buf = cv2.imencode(".jpg", dark_img)
        r = client.post(
            "/api/disease/detect",
            data={"image": (io.BytesIO(buf), "dark.jpg"), "lang": "en"},
            content_type="multipart/form-data",
            headers=headers,
        )
        print("Dark check   ->", r.status_code, r.get_json()["error_code"], "|", r.get_json()["error"])

        # C. Non-leaf textured blue sky / concrete image (passes blur/brightness, fails soft leaf area)
        sky_img = np.full((256, 256, 3), (200, 120, 40), dtype=np.uint8)  # Blue BGR
        cv2.putText(sky_img, "SKY TEXTURE", (20, 130), cv2.FONT_HERSHEY_SIMPLEX, 1.0, (255, 255, 255), 3)
        _, buf = cv2.imencode(".jpg", sky_img)
        r = client.post(
            "/api/disease/detect",
            data={"image": (io.BytesIO(buf), "sky.jpg"), "lang": "en"},
            content_type="multipart/form-data",
            headers=headers,
        )
        print("No-leaf check->", r.status_code, r.get_json()["error_code"], "|", r.get_json()["error"])


if __name__ == "__main__":
    run_pipeline_checks()
