import json
import logging
import uuid
from pathlib import Path

import joblib
from flask import Blueprint, g, jsonify, request
from werkzeug.utils import secure_filename

from database import DiseaseHistory, db
from ml.disease_cnn import QualityGateError, get_disease_engine, to_kb_class_name

logger = logging.getLogger(__name__)

disease_bp = Blueprint("disease", __name__, url_prefix="/api/disease")

BASE_DIR = Path(__file__).resolve().parent.parent
MODELS_DIR = BASE_DIR / "ml" / "models"
DATA_DIR = BASE_DIR / "data"
UPLOAD_DIR = BASE_DIR / "uploads"
UPLOAD_DIR.mkdir(parents=True, exist_ok=True)

MODEL_PKL_PATH = MODELS_DIR / "disease_classifier.pkl"
CLASS_NAMES_PATH = MODELS_DIR / "class_names.json"
KNOWLEDGE_PATH = DATA_DIR / "disease_knowledge.json"

MESSAGES = {
    "no_file": {
        "en": "No image file provided in upload.",
        "mr": "अपलोड करण्यासाठी कोणतीही प्रतिमा आढळली नाही.",
        "hi": "अपलोड के लिए कोई छवि प्रदान नहीं की गई।",
    },
    "invalid_extension": {
        "en": "Only JPG and PNG image formats are supported.",
        "mr": "केवळ JPG आणि PNG प्रतिमा स्वरूप समर्थित आहेत.",
        "hi": "केवल JPG और PNG प्रारूप समर्थित हैं।",
    },
    "invalid_image": {
        "en": "Could not decode image file. Please select a valid JPG or PNG photo.",
        "mr": "प्रतिमा वाचता आली नाही. कृपया वैध JPG किंवा PNG फोटो निवडा.",
        "hi": "छवि पढ़ी नहीं जा सकी। कृपया मान्य JPG या PNG फ़ोटो चुनें।",
    },
    "blurry": {
        "en": "Image is blurry, please retake in good light and hold steady.",
        "mr": "फोटो अस्पष्ट (धूसर) आहे, कृपया चांगल्या प्रकाशात कॅमेरा स्थिर ठेवून पुन्हा फोटो काढा.",
        "hi": "फ़ोटो धुंधली है, कृपया अच्छी रोशनी में कैमरा स्थिर रखकर दोबारा फ़ोटो लें।",
    },
    "too_dark": {
        "en": "Image is too dark. Please move to natural daylight and retake the photo.",
        "mr": "फोटो खूप गडद आहे. कृपया स्वच्छ नैसर्गिक प्रकाशात पुन्हा फोटो काढा.",
        "hi": "फ़ोटो बहुत अंधेरी है। कृपया दिन की रोशनी में दोबारा फ़ोटो लें।",
    },
    "overexposed": {
        "en": "Image is overexposed (too bright/glare). Avoid harsh direct glare and retake.",
        "mr": "फोटोमध्ये खूप जास्त प्रकाश/चकाकी आहे. थेट सूर्यप्रकाशाची चमक टाळून पुन्हा फोटो काढा.",
        "hi": "फ़ोटो में बहुत अधिक चमक है। सीधी चकाचौंध से बचकर दोबारा फ़ोटो लें।",
    },
    "low_resolution": {
        "en": "Image resolution is too small. Move closer and capture a sharper leaf photo.",
        "mr": "फोटोची स्पष्टता खूप कमी आहे. पानाजवळ जाऊन स्पष्ट फोटो काढा.",
        "hi": "फ़ोटो का रिज़ॉल्यूशन बहुत कम है। पत्ती के पास जाकर स्पष्ट फ़ोटो लें।",
    },
    "low_leaf_area": {
        "en": "Please move closer and fill the frame with one clear leaf.",
        "mr": "कृपया कॅमेरा पानाच्या अधिक जवळ न्या आणि फ्रेममध्ये एक स्पष्ट पान घ्या.",
        "hi": "कृपया कैमरा पत्ती के पास लाएं और फ्रेम में एक स्पष्ट पत्ती भरें।",
    },
    "uncertain_low_confidence": {
        "en": "Uncertain, please retake the photo in good lighting and hold steady. Review top 3 possibilities below.",
        "mr": "निदान अनिश्चित आहे, कृपया चांगल्या प्रकाशात पुन्हा स्पष्ट फोटो काढा. खालील ३ संभाव्य निदाने पहा.",
        "hi": "परिणाम अनिश्चित है, कृपया अच्छी रोशनी में दोबारा स्पष्ट फ़ोटो लें। नीचे शीर्ष 3 संभावनाएं देखें।",
    },
    "uncertain_healthy_margin": {
        "en": "Uncertain: possible early disease signs detected. Cannot confirm healthy — please retake a closer photo and check top 3 possibilities.",
        "mr": "अनिश्चित: रोगाची सुरुवातीची लक्षणे असू शकतात. पान पूर्णपणे निरोगी असल्याची खात्री नाही — कृपया जवळून फोटो काढा.",
        "hi": "अनिश्चित: रोग के शुरुआती लक्षण हो सकते हैं। स्वस्थ होने की पुष्टि नहीं की जा सकती — कृपया पास से दोबारा फ़ोटो लें।",
    },
    "auto_detect_label": {
        "en": "Not sure / Auto-detect",
        "mr": "माहित नाही / स्वयंचलित ओळखा",
        "hi": "पता नहीं / स्वतः पहचानें",
    },
    "disclaimer": {
        "en": "Disclaimer: This AI detection is for decision support only. Consult a local agricultural officer or Krishi Vigyan Kendra before applying chemical treatments.",
        "mr": "अस्वीकरण: हे AI रोग निदान केवळ निर्णय समर्थनासाठी आहे. रासायनिक उपचारापूर्वी स्थानिक कृषी अधिकारी किंवा कृषी विज्ञान केंद्राचा सल्ला घ्या.",
        "hi": "अस्वीकरण: यह AI पहचान केवल निर्णय सहायता के लिए है। किसी भी रासायनिक उपचार से पहले स्थानीय कृषि अधिकारी या कृषि विज्ञान केंद्र से परामर्श करें।",
    },
}

_knowledge_cache = None
_classifier_cache = None
_class_names_cache = None
_classifier_load_attempted = False


def load_knowledge():
    global _knowledge_cache
    if _knowledge_cache is None and KNOWLEDGE_PATH.exists():
        with open(KNOWLEDGE_PATH, "r", encoding="utf-8") as f:
            data = json.load(f)
            _knowledge_cache = {item["class_name"]: item for item in data}
    return _knowledge_cache or {}


def load_classifier():
    """
    Used by /api/health and fallback when PyTorch CNN weights cannot load.
    Prioritizes the PyTorch CNN engine.
    """
    global _classifier_cache, _class_names_cache, _classifier_load_attempted
    engine = get_disease_engine()
    if engine.ensure_loaded():
        return engine.model, engine.classes

    if _class_names_cache is None and CLASS_NAMES_PATH.exists():
        try:
            with open(CLASS_NAMES_PATH, "r", encoding="utf-8") as f:
                _class_names_cache = json.load(f)
        except Exception as e:
            logger.warning(f"Error loading class names: {e}")
            _class_names_cache = []

    if _classifier_cache is None and not _classifier_load_attempted:
        _classifier_load_attempted = True
        if MODEL_PKL_PATH.exists():
            try:
                _classifier_cache = joblib.load(MODEL_PKL_PATH)
            except Exception as e:
                logger.warning(f"Could not load fallback sklearn classifier: {e}")
                _classifier_cache = None

    return _classifier_cache, _class_names_cache


def _format_prediction_entry(class_name: str, confidence_pct: float, kb: dict, lang: str) -> dict:
    kb_key = to_kb_class_name(class_name)
    kb_info = kb.get(kb_key, {})
    crop = kb_info.get("crop", {}).get(lang) or kb_info.get("crop", {}).get("en") or class_name.split("___")[0]
    disease_name = (
        kb_info.get("disease_name", {}).get(lang)
        or kb_info.get("disease_name", {}).get("en")
        or class_name.split("___")[-1].replace("_", " ")
    )
    is_healthy = bool(kb_info.get("is_healthy", "healthy" in class_name.lower()))
    return {
        "class_name": class_name,
        "crop": crop,
        "disease_name": disease_name,
        "confidence": round(confidence_pct, 2),
        "is_healthy": is_healthy,
    }


@disease_bp.route("/plants", methods=["GET"])
def list_plants():
    """Returns selectable plant options derived dynamically from classes.json prefixes."""
    lang = request.args.get("lang", "en")
    if lang not in ["en", "mr", "hi"]:
        lang = "en"
    engine = get_disease_engine()
    plants = [{"id": "auto", "label": MESSAGES["auto_detect_label"][lang]}]
    plants.extend(engine.list_plants(lang=lang))
    return jsonify({"success": True, "data": plants, "error": None})


@disease_bp.route("/detect", methods=["POST"])
def detect_disease():
    lang = request.form.get("lang") or request.args.get("lang", "en")
    if lang not in ["en", "mr", "hi"]:
        lang = "en"

    device_id = request.form.get("device_id")
    selected_plant = request.form.get("plant") or request.args.get("plant") or "auto"

    if "image" not in request.files:
        return jsonify({"success": False, "data": None, "error": MESSAGES["no_file"][lang]}), 400

    file = request.files["image"]
    if not file.filename:
        return jsonify({"success": False, "data": None, "error": MESSAGES["no_file"][lang]}), 400

    ext = file.filename.rsplit(".", 1)[-1].lower() if "." in file.filename else ""
    if ext not in ["jpg", "jpeg", "png"]:
        return jsonify({"success": False, "data": None, "error": MESSAGES["invalid_extension"][lang]}), 400

    raw_bytes = file.read()
    if not raw_bytes:
        return jsonify({
            "success": False,
            "data": None,
            "error_code": "invalid_image",
            "error": MESSAGES["invalid_image"][lang],
        }), 400
    engine = get_disease_engine()

    # Decode RGB + fix EXIF rotation (Requirement D)
    try:
        pil_img = engine.load_rgb_image(raw_bytes)
    except Exception:
        return jsonify({
            "success": False,
            "data": None,
            "error_code": "invalid_image",
            "error": MESSAGES["invalid_image"][lang],
        }), 400

    # Run Quality Gate + Leaf Auto-Crop + PyTorch TTA Inference BEFORE saving file to disk
    try:
        result = engine.predict(pil_img, plant=selected_plant)
    except QualityGateError as qg:
        err_msg = MESSAGES.get(qg.code, MESSAGES["low_leaf_area"])[lang]
        return jsonify({
            "success": False,
            "data": None,
            "error_code": qg.code,
            "error": err_msg,
            "quality_metrics": qg.metrics,
        }), 422
    except Exception as model_err:
        logger.exception(f"PyTorch CNN inference failed: {model_err}")
        return jsonify({
            "success": False,
            "data": None,
            "error": "Disease detection model is temporarily unavailable. Please try again.",
        }), 503

    # Save validated RGB copy for history only after quality gate & inference succeed
    unique_filename = f"{uuid.uuid4().hex}_{secure_filename(file.filename)}"
    saved_path = UPLOAD_DIR / unique_filename
    try:
        pil_img.save(str(saved_path))
    except Exception as save_err:
        logger.warning(f"Could not save upload copy: {save_err}")

    kb = load_knowledge()
    predicted_class = result["predicted_class"]
    confidence_prob = result["confidence"]
    kb_key = to_kb_class_name(predicted_class)
    kb_info = kb.get(kb_key, {})

    crop_info = kb_info.get("crop", {}).get(lang) or kb_info.get("crop", {}).get("en") or predicted_class.split("___")[0]
    disease_name = (
        kb_info.get("disease_name", {}).get(lang)
        or kb_info.get("disease_name", {}).get("en")
        or predicted_class.split("___")[-1].replace("_", " ")
    )
    symptoms = kb_info.get("symptoms", {}).get(lang, "")
    causes = kb_info.get("causes", {}).get(lang, "")
    prevention = kb_info.get("prevention", {}).get(lang, [])
    management = kb_info.get("management", {}).get(lang, [])
    is_healthy = bool(kb_info.get("is_healthy", "healthy" in predicted_class.lower()))

    uncertain = result["uncertain"]
    uncertainty_reason = result["uncertainty_reason"]
    uncertainty_message = None

    if uncertain:
        # Never show a confident "Healthy" badge when margin is small or confidence < 60%
        is_healthy = False
        if uncertainty_reason == "small_healthy_margin":
            uncertainty_message = MESSAGES["uncertain_healthy_margin"][lang]
        else:
            uncertainty_message = MESSAGES["uncertain_low_confidence"][lang]

    top_predictions = [
        _format_prediction_entry(item["class_name"], item["confidence"], kb, lang)
        for item in result["top_3"]
    ]

    # Persist to DiseaseHistory
    user_id = (getattr(g, "current_user_profile", None) or {}).get("uid")
    try:
        history_item = DiseaseHistory(
            user_id=user_id,
            device_id=device_id,
            image_filename=unique_filename,
            predicted_class=predicted_class,
            confidence=round(confidence_prob * 100, 2),
            disease_name_en=kb_info.get("disease_name", {}).get("en", predicted_class),
            disease_name_localized=disease_name,
            is_healthy=is_healthy,
        )
        db.session.add(history_item)
        db.session.commit()
    except Exception as db_err:
        db.session.rollback()
        logger.warning(f"History save error: {db_err}")

    return jsonify({
        "success": True,
        "data": {
            "class_name": predicted_class,
            "crop": crop_info,
            "disease_name": disease_name,
            "confidence": round(confidence_prob * 100, 2),
            "is_healthy": is_healthy,
            "uncertain": uncertain,
            "uncertainty_reason": uncertainty_reason,
            "uncertainty_message": uncertainty_message,
            "top_predictions": top_predictions,
            "plant_filter": result["plant_filter"],
            "model_source": result["model_source"],
            "quality_metrics": result["quality_metrics"],
            "symptoms": symptoms,
            "causes": causes,
            "prevention": prevention,
            "management": management,
            "disclaimer": MESSAGES["disclaimer"][lang],
            "image_id": unique_filename,
        },
        "error": None,
    })


@disease_bp.route("/classes", methods=["GET"])
def list_disease_classes():
    kb = load_knowledge()
    lang = request.args.get("lang", "en")
    result = []
    for class_name, info in kb.items():
        result.append({
            "class_name": class_name,
            "crop": info.get("crop", {}).get(lang, info.get("crop", {}).get("en", "")),
            "disease_name": info.get("disease_name", {}).get(lang, info.get("disease_name", {}).get("en", "")),
            "is_healthy": info.get("is_healthy", False),
        })
    return jsonify({"success": True, "data": result, "error": None})


@disease_bp.route("/history", methods=["GET"])
def get_disease_history():
    """Returns recent plant disease detections scoped to the authenticated user."""
    user_id = (getattr(g, "current_user_profile", None) or {}).get("uid")
    if not user_id:
        return jsonify({"success": False, "data": None, "error": "Authentication required."}), 401

    lang = request.args.get("lang", "en")
    if lang not in ["en", "mr", "hi"]:
        lang = "en"

    try:
        limit = max(1, min(int(request.args.get("limit", 25)), 100))
    except (TypeError, ValueError):
        return jsonify({"success": False, "data": None, "error": "Invalid limit parameter."}), 400

    records = (
        DiseaseHistory.query.filter_by(user_id=user_id)
        .order_by(DiseaseHistory.created_at.desc())
        .limit(limit)
        .all()
    )
    kb = load_knowledge()
    items = []
    for rec in records:
        d = rec.to_dict()
        kb_info = kb.get(to_kb_class_name(rec.predicted_class), {})
        d["crop"] = kb_info.get("crop", {}).get(lang) or kb_info.get("crop", {}).get("en") or rec.predicted_class.split("___")[0]
        d["disease_name"] = (
            kb_info.get("disease_name", {}).get(lang)
            or kb_info.get("disease_name", {}).get("en")
            or rec.disease_name_localized
            or rec.disease_name_en
        )
        d["symptoms"] = kb_info.get("symptoms", {}).get(lang, "")
        d["prevention"] = kb_info.get("prevention", {}).get(lang, [])
        d["management"] = kb_info.get("management", {}).get(lang, [])
        items.append(d)

    return jsonify({"success": True, "data": items, "error": None})
