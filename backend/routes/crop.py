import json
import math
from pathlib import Path
from flask import Blueprint, g, request, jsonify
import joblib
import numpy as np
import pandas as pd
from database import db, CropHistory, SavedCrop
from data.crop_profiles import get_localized_crop_profile

crop_bp = Blueprint("crop", __name__, url_prefix="/api/crop")

BASE_DIR = Path(__file__).resolve().parent.parent
MODEL_PATH = BASE_DIR / "ml" / "models" / "crop_model.pkl"
ENCODER_PATH = BASE_DIR / "ml" / "models" / "crop_label_encoder.pkl"

# Complete 22 crop translation dictionary
CROP_TRANSLATIONS = {
    "rice": {"en": "Rice", "mr": "भात (तांदूळ)", "hi": "चावल (धान)"},
    "maize": {"en": "Maize", "mr": "मका", "hi": "मक्का"},
    "chickpea": {"en": "Chickpea", "mr": "हरभरा", "hi": "चना"},
    "kidneybeans": {"en": "Kidney Beans", "mr": "राजमा", "hi": "राजमा"},
    "pigeonpeas": {"en": "Pigeon Peas", "mr": "तूर", "hi": "अरहर (तूर)"},
    "mothbeans": {"en": "Moth Beans", "mr": "मटकी", "hi": "मोठ"},
    "mungbean": {"en": "Mung Bean", "mr": "मूग", "hi": "मूंग"},
    "blackgram": {"en": "Black Gram", "mr": "उडीद", "hi": "उड़द"},
    "lentil": {"en": "Lentil", "mr": "मसूर", "hi": "मसूर"},
    "pomegranate": {"en": "Pomegranate", "mr": "डाळिंब", "hi": "अनार"},
    "banana": {"en": "Banana", "mr": "केळी", "hi": "केला"},
    "mango": {"en": "Mango", "mr": "आंबा", "hi": "आम"},
    "grapes": {"en": "Grapes", "mr": "द्राक्षे", "hi": "अंगूर"},
    "watermelon": {"en": "Watermelon", "mr": "कलिंगड", "hi": "तरबूज"},
    "muskmelon": {"en": "Muskmelon", "mr": "खरबूज", "hi": "खरबूजा"},
    "apple": {"en": "Apple", "mr": "सफरचंद", "hi": "सेब"},
    "orange": {"en": "Orange", "mr": "संत्री", "hi": "संतरा"},
    "papaya": {"en": "Papaya", "mr": "पपई", "hi": "पपीता"},
    "coconut": {"en": "Coconut", "mr": "नारळ", "hi": "नारियल"},
    "cotton": {"en": "Cotton", "mr": "कापूस", "hi": "कपास"},
    "jute": {"en": "Jute", "mr": "ताग", "hi": "पटसन (जूट)"},
    "coffee": {"en": "Coffee", "mr": "कॉफी", "hi": "कॉफी"}
}

DISCLAIMER = {
    "en": "Note: Recommendations are based on machine learning models for decision support only. Please consult local agricultural extension officers before major planting decisions.",
    "mr": "टीप: या शिफारसी मशीन लर्निंग मॉडेलवर आधारित केवळ निर्णय समर्थनासाठी आहेत. पेरणीपूर्वी स्थानिक कृषी अधिकाऱ्यांचा सल्ला घ्या.",
    "hi": "नोट: सिफारिशें केवल निर्णय सहायता के लिए मशीन लर्निंग मॉडल पर आधारित हैं। बुवाई से पहले स्थानीय कृषि अधिकारी से परामर्श करें।"
}

_model = None
_encoder = None
_model_load_attempted = False

def get_crop_model():
    global _model, _encoder, _model_load_attempted
    if _model is None and not _model_load_attempted:
        _model_load_attempted = True
        if MODEL_PATH.exists() and ENCODER_PATH.exists():
            try:
                _model = joblib.load(MODEL_PATH)
                _encoder = joblib.load(ENCODER_PATH)
            except Exception as e:
                print(f"Warning: Could not load crop ML model ({e}). Using rule-based fallback.")
                _model = None
                _encoder = None
    return _model, _encoder

@crop_bp.route("/recommend", methods=["POST"])
def recommend_crop():
    data = request.get_json(silent=True) or {}
    lang = request.args.get("lang") or data.get("lang", "en")
    if lang not in ["en", "mr", "hi"]:
        lang = "en"
        
    device_id = data.get("device_id")
    
    # Required inputs & range validation
    try:
        n = float(data.get("N", data.get("n", -1)))
        p = float(data.get("P", data.get("p", -1)))
        k = float(data.get("K", data.get("k", -1)))
        temp = float(data.get("temperature", -999))
        hum = float(data.get("humidity", -1))
        ph = float(data.get("ph", -1))
        rain = float(data.get("rainfall", -1))
    except (TypeError, ValueError):
        return jsonify({"success": False, "data": None, "error": "Invalid numerical parameters."}), 400

    if any(not math.isfinite(v) for v in (n, p, k, temp, hum, ph, rain)):
        return jsonify({"success": False, "data": None, "error": "Invalid numerical parameters."}), 400
        
    # Range checks
    errors = []
    if not (0 <= n <= 300):
        errors.append("Nitrogen (N) must be between 0 and 300 kg/ha.")
    if not (0 <= p <= 300):
        errors.append("Phosphorus (P) must be between 0 and 300 kg/ha.")
    if not (0 <= k <= 300):
        errors.append("Potassium (K) must be between 0 and 300 kg/ha.")
    if not (-10 <= temp <= 60):
        errors.append("Temperature must be between -10°C and 60°C.")
    if not (0 <= hum <= 100):
        errors.append("Humidity must be between 0% and 100%.")
    if not (1 <= ph <= 14):
        errors.append("Soil pH must be between 1 and 14.")
    if not (0 <= rain <= 1000):
        errors.append("Rainfall must be between 0 and 1000 mm.")
        
    if errors:
        return jsonify({"success": False, "data": None, "error": " ".join(errors)}), 400
        
    inputs_dict = {
        "N": n,
        "P": p,
        "K": k,
        "temperature": temp,
        "humidity": hum,
        "ph": ph,
        "rainfall": rain,
    }

    model, encoder = get_crop_model()
    if model is None or encoder is None:
        # Rule-based fallback recommendation across crops based on input features
        fallback_crops = ["rice", "maize", "chickpea", "cotton", "wheat"]
        if rain > 150:
            fallback_crops = ["rice", "banana", "coconut", "jute", "papaya"]
        elif rain < 50:
            fallback_crops = ["chickpea", "mothbeans", "lentil", "cotton", "maize"]
        elif temp > 30:
            fallback_crops = ["cotton", "maize", "pomegranate", "banana", "mango"]

        top_crops = []
        for i, crop_key in enumerate(fallback_crops[:3]):
            conf = round(88.5 - (i * 12.0), 2)
            trans = CROP_TRANSLATIONS.get(crop_key, {"en": crop_key.capitalize(), "mr": crop_key, "hi": crop_key})
            display_name = trans.get(lang, trans["en"])
            profile = get_localized_crop_profile(
                crop_key, display_name, lang=lang, inputs=inputs_dict, confidence=conf
            )
            top_crops.append({
                "key": crop_key,
                "crop_name": display_name,
                "crop_name_en": trans["en"],
                "crop_name_mr": trans["mr"],
                "crop_name_hi": trans["hi"],
                "confidence": conf,
                **profile,
            })
    else:
        # Predict probabilities
        input_features = pd.DataFrame([{
            "N": n, "P": p, "K": k,
            "temperature": temp, "humidity": hum,
            "ph": ph, "rainfall": rain
        }])
        
        probs = model.predict_proba(input_features)[0]
        top_indices = np.argsort(probs)[::-1][:3]

        top_crops = []
        for idx in top_indices:
            crop_key = encoder.classes_[idx]
            confidence = round(float(probs[idx]) * 100, 2)
            trans = CROP_TRANSLATIONS.get(crop_key, {"en": crop_key.capitalize(), "mr": crop_key, "hi": crop_key})
            display_name = trans.get(lang, trans["en"])
            profile = get_localized_crop_profile(
                crop_key, display_name, lang=lang, inputs=inputs_dict, confidence=confidence
            )
            top_crops.append({
                "key": crop_key,
                "crop_name": display_name,
                "crop_name_en": trans["en"],
                "crop_name_mr": trans["mr"],
                "crop_name_hi": trans["hi"],
                "confidence": confidence,
                **profile,
            })
        
    # Save to history if DB active
    user_id = (getattr(g, "current_user_profile", None) or {}).get("uid")
    try:
        history_entry = CropHistory(
            user_id=user_id,
            device_id=device_id,
            n=n, p=p, k=k,
            temperature=temp,
            humidity=hum,
            ph=ph,
            rainfall=rain,
            top_crops_json=json.dumps(top_crops)
        )
        db.session.add(history_entry)
        db.session.commit()
    except Exception as db_err:
        db.session.rollback()
        # Non-fatal logging
        print(f"Warning: History not recorded: {db_err}")
        
    return jsonify({
        "success": True,
        "data": {
            "top_crops": top_crops,
            "disclaimer": DISCLAIMER.get(lang, DISCLAIMER["en"]),
            "input_summary": {
                "N": n, "P": p, "K": k,
                "temperature": temp, "humidity": hum,
                "ph": ph, "rainfall": rain
            }
        },
        "error": None
    })

@crop_bp.route("/crops", methods=["GET"])
def list_crops():
    """Returns list of all supported crops with translations."""
    lang = request.args.get("lang", "en")
    if lang not in ("en", "mr", "hi"):
        lang = "en"
    result = []
    for key, trans in CROP_TRANSLATIONS.items():
        display_name = trans.get(lang, trans["en"])
        profile = get_localized_crop_profile(key, display_name, lang=lang)
        result.append({
            "key": key,
            "name": display_name,
            "name_en": trans["en"],
            "name_mr": trans["mr"],
            "name_hi": trans["hi"],
            **profile,
        })
    return jsonify({"success": True, "data": result, "error": None})


@crop_bp.route("/profile/<string:crop_key>", methods=["GET"])
def get_crop_profile_endpoint(crop_key: str):
    """Returns localized agronomic profile & details for a supported crop key."""
    key = crop_key.strip().lower()
    lang = request.args.get("lang", "en")
    if lang not in ("en", "mr", "hi"):
        lang = "en"
    if key not in CROP_TRANSLATIONS:
        return jsonify({"success": False, "data": None, "error": "Crop profile not found."}), 404
    trans = CROP_TRANSLATIONS[key]
    display_name = trans.get(lang, trans["en"])
    profile = get_localized_crop_profile(key, display_name, lang=lang)
    return jsonify({
        "success": True,
        "data": {
            "key": key,
            "crop_name": display_name,
            "crop_name_en": trans["en"],
            "crop_name_mr": trans["mr"],
            "crop_name_hi": trans["hi"],
            **profile,
        },
        "error": None,
    })


@crop_bp.route("/history", methods=["GET"])
def get_crop_history():
    """Returns recent crop recommendation history scoped to the authenticated user."""
    user_id = (getattr(g, "current_user_profile", None) or {}).get("uid")
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401
    try:
        limit = max(1, min(int(request.args.get("limit", 20)), 50))
    except (TypeError, ValueError):
        return jsonify({"success": False, "data": None, "error": "Invalid limit parameter."}), 400

    records = (
        CropHistory.query.filter_by(user_id=user_id)
        .order_by(CropHistory.created_at.desc())
        .limit(limit)
        .all()
    )
    return jsonify({"success": True, "data": [r.to_dict() for r in records], "error": None})


@crop_bp.route("/saved", methods=["GET"])
def list_saved_crops():
    """Lists the farmer's saved crops."""
    user_id = (getattr(g, "current_user_profile", None) or {}).get("uid")
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401
    crops = (
        SavedCrop.query.filter_by(user_id=user_id)
        .order_by(SavedCrop.created_at.desc())
        .all()
    )
    return jsonify({"success": True, "data": [c.to_dict() for c in crops], "error": None})


@crop_bp.route("/saved", methods=["POST"])
def add_saved_crop():
    """Saves a selected or recommended crop to the farmer's farm list."""
    user_id = (getattr(g, "current_user_profile", None) or {}).get("uid")
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    data = request.get_json(silent=True) or {}
    crop_key = str(data.get("crop_key") or "").strip().lower()
    crop_name = str(data.get("crop_name") or "").strip()
    if not crop_name and crop_key:
        crop_name = CROP_TRANSLATIONS.get(crop_key, {}).get("en", crop_key.capitalize())
    if not crop_name:
        return jsonify({"success": False, "data": None, "error": "Crop name is required."}), 400
    if not crop_key:
        crop_key = crop_name.lower().replace(" ", "_")

    season = str(data.get("season") or "Kharif").strip()[:64] or "Kharif"
    soil_type = str(data.get("soil_type") or "").strip()[:80]
    planting_date = str(data.get("planting_date") or "").strip()[:32]
    notes = str(data.get("notes") or "").strip()[:500]
    status = str(data.get("status") or "active").strip().lower()
    if status not in {"active", "planned", "harvested"}:
        status = "active"

    try:
        area_acres = float(data.get("area_acres", 1.0))
        if not math.isfinite(area_acres) or area_acres <= 0 or area_acres > 10000:
            return jsonify({"success": False, "data": None, "error": "Area must be between 0.01 and 10000 acres."}), 400
    except (TypeError, ValueError):
        return jsonify({"success": False, "data": None, "error": "Invalid area_acres value."}), 400

    saved = SavedCrop(
        user_id=user_id,
        crop_key=crop_key[:64],
        crop_name=crop_name[:120],
        season=season,
        area_acres=round(area_acres, 2),
        soil_type=soil_type,
        planting_date=planting_date,
        notes=notes,
        status=status,
    )
    db.session.add(saved)
    db.session.commit()
    return jsonify({"success": True, "data": saved.to_dict(), "error": None}), 201


@crop_bp.route("/saved/<int:crop_id>", methods=["PATCH"])
def update_saved_crop(crop_id: int):
    """Updates a saved crop belonging to the authenticated farmer."""
    user_id = (getattr(g, "current_user_profile", None) or {}).get("uid")
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    saved = SavedCrop.query.filter_by(id=crop_id, user_id=user_id).first()
    if not saved:
        return jsonify({"success": False, "data": None, "error": "Saved crop not found."}), 404

    data = request.get_json(silent=True) or {}
    if "crop_name" in data:
        name = str(data.get("crop_name") or "").strip()
        if not name:
            return jsonify({"success": False, "data": None, "error": "Crop name cannot be empty."}), 400
        saved.crop_name = name[:120]
    if "season" in data:
        saved.season = str(data.get("season") or "Kharif").strip()[:64] or "Kharif"
    if "soil_type" in data:
        saved.soil_type = str(data.get("soil_type") or "").strip()[:80]
    if "planting_date" in data:
        saved.planting_date = str(data.get("planting_date") or "").strip()[:32]
    if "notes" in data:
        saved.notes = str(data.get("notes") or "").strip()[:500]
    if "status" in data:
        status = str(data.get("status") or "").strip().lower()
        if status not in {"active", "planned", "harvested"}:
            return jsonify({"success": False, "data": None, "error": "Invalid status."}), 400
        saved.status = status
    if "area_acres" in data:
        try:
            area = float(data["area_acres"])
            if not math.isfinite(area) or area <= 0 or area > 10000:
                return jsonify({"success": False, "data": None, "error": "Area must be positive."}), 400
            saved.area_acres = round(area, 2)
        except (TypeError, ValueError):
            return jsonify({"success": False, "data": None, "error": "Invalid area_acres value."}), 400

    db.session.commit()
    return jsonify({"success": True, "data": saved.to_dict(), "error": None})


@crop_bp.route("/saved/<int:crop_id>", methods=["DELETE"])
def delete_saved_crop(crop_id: int):
    """Deletes a saved crop belonging to the authenticated farmer."""
    user_id = (getattr(g, "current_user_profile", None) or {}).get("uid")
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    saved = SavedCrop.query.filter_by(id=crop_id, user_id=user_id).first()
    if not saved:
        return jsonify({"success": False, "data": None, "error": "Saved crop not found."}), 404

    db.session.delete(saved)
    db.session.commit()
    return jsonify({"success": True, "data": {"deleted_id": crop_id}, "error": None})
