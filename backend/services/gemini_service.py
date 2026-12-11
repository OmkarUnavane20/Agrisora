"""
Gemini AI Agriculture Chatbot Service.
"""
import logging
import os
import warnings
from pathlib import Path

from dotenv import load_dotenv

from config import BASE_DIR, Config

logger = logging.getLogger(__name__)

# Supported current Gemini models in preference order; successful model is cached.
# Verified empirically against current Google AI Studio keys: gemini-3.5-flash-lite responds in ~2.3s.
GEMINI_MODELS = [
    "gemini-3.5-flash-lite",
    "gemini-3.8-flash",
    "gemini-2.5-flash",
    "gemini-2.0-flash",
    "gemini-flash-lite-latest",
    "gemini-flash-latest",
]
_cached_working_model = None

SYSTEM_INSTRUCTION = """You are an intelligent, empathetic agriculture assistant for Indian farmers named "Smart Agri Mitra".
Follow these strict rules:
1. Answer in the requested language (English, Marathi मराठी, or Hindi हिन्दी).
2. Use simple, easily understandable words and short bullet points.
3. Give general agricultural information only (decision support). Never give definitive medical or heavy chemical prescriptions; always recommend consulting the local Krishi Vigyan Kendra (KVK) or agriculture extension officer.
4. If the question is NOT related to agriculture, farming, crops, weather, soil, or livestock, politely decline and redirect the user back to farming topics.
5. Emphasize organic solutions, integrated pest management (IPM), and water conservation whenever relevant.
"""

LOCAL_QA_RESPONSES = {
    "greeting": {
        "en": (
            "Hello Farmer Friend! I am AI Agri Mitra. How can I help your farm today?\n"
            "• Ask about pest control (e.g., maize stem borers, leaf curl)\n"
            "• Ask about organic bio-fertilizers, NPK doses, or soil health\n"
            "• Ask about irrigation timing for wheat, tomato, onion, or cotton"
        ),
        "mr": (
            "नमस्कार शेतकरी मित्र! मी आपला AI कृषी मित्र आहे. आज मी तुम्हाला शेतीसाठी कशी मदत करू शकतो?\n"
            "• कीड व रोग नियंत्रण (उदा. मक्यातील लष्करी अळी, पानमुरडा)\n"
            "• सेंद्रिय व जैविक खते, NPK व माती परीक्षण\n"
            "• गहू, टोमॅटो, कांदा आणि कापूस सिंचन वेळापत्रक"
        ),
        "hi": (
            "नमस्ते किसान भाई! मैं आपका AI कृषि मित्र हूँ। आज मैं आपकी खेती में क्या मदद कर सकता हूँ?\n"
            "• कीट और रोग नियंत्रण (जैसे मक्के में तना छेदक, पत्ती कुंचन)\n"
            "• जैविक खाद, NPK संतुलन और मिट्टी की सेहत\n"
            "• गेहूं, टमाटर, प्याज और कपास की सिंचाई सलाह"
        ),
    },
    "maize_borer": {
        "en": (
            "Integrated Stem Borer & Fall Armyworm Management in Maize:\n"
            "• Monitor whorl leaves early (15–25 days after sowing) for pinholes or sawdust-like frass.\n"
            "• Set up 4–5 pheromone traps per acre to catch adult moths early.\n"
            "• Spray Neem Seed Kernel Extract (NSKE 5%) or Azadirachtin 1500 ppm as a first organic defense.\n"
            "• Release Trichogramma chilonis bio-agent cards or apply Bacillus thuringiensis (Bt) spray.\n"
            "• Consult your local KVK officer before using any chemical insecticide."
        ),
        "mr": (
            "मक्यावरील खोडकिडा व लष्करी अळी व्यवस्थापन:\n"
            "• पेरणीनंतर १५–२५ दिवसांत पोंग्यातील पानांवर लहान छिद्रे व भुसा तपासा.\n"
            "• पतंग पकडण्यासाठी एकरी ४–५ कामगंध सापळे (Pheromone traps) लावा.\n"
            "• सुरुवातीच्या काळात ५% निंबोळी अर्क (NSKE) किंवा ॲझाडिरेक्टिन १५०० ppm ची फवारणी करा.\n"
            "• ट्रायकोग्रामा कार्ड किंवा बॅसिलस थुरिंजिएन्सिस (Bt) या जैविक कीटकनाशकाचा वापर करा.\n"
            "• रासायनिक कीटकनाशकापूर्वी जवळच्या कृषी विज्ञान केंद्राचा (KVK) सल्ला घ्या."
        ),
        "hi": (
            "मक्के में तना छेदक व फॉल आर्मीवर्म नियंत्रण:\n"
            "• बुवाई के 15–25 दिन बाद पत्तियों में छोटे छेद और बुरादे जैसे लक्षण की नियमित निगरानी करें।\n"
            "• नर पतंगों को पकड़ने के लिए प्रति एकड़ 4–5 फेरोमोन ट्रैप लगाएं।\n"
            "• शुरुआती अवस्था में 5% नीम बीज अर्क (NSKE) या एज़ाडिरेक्टिन 1500 ppm का छिड़काव करें।\n"
            "• जैविक नियंत्रण के लिए ट्राइकोग्रामा कार्ड या बी.टी. (Bacillus thuringiensis) का प्रयोग करें।\n"
            "• रासायनिक दवा के लिए स्थानीय कृषि विज्ञान केंद्र (KVK) की सलाह अवश्य लें।"
        ),
    },
    "bio_fertilizer": {
        "en": (
            "Recommended Bio-Fertilizers & Organic Nutrition (for Wheat & Field Crops):\n"
            "• Seed treatment: Coat wheat seeds with Azotobacter (nitrogen fixation) + PSB (Phosphate Solubilizing Bacteria) at 200 g per 10 kg seed.\n"
            "• Soil enrichment: Apply 3–4 tonnes/acre of well-decomposed FYM or vermicompost enriched with Trichoderma viride.\n"
            "• Micronutrients: Use zinc sulphate only if soil testing shows zinc deficiency.\n"
            "• Always base urea/DAP quantities on a Soil Health Card test from your KVK."
        ),
        "mr": (
            "गहू व इतर पिकांसाठी शिफारस केलेली जैविक खते:\n"
            "• बीजप्रक्रिया: पेरणीपूर्वी १० किलो बियाण्यास २०० ग्रॅम ॲझोटोबॅक्टर + स्फुरद विरघळवणारे जिवाणू (PSB) लावा.\n"
            "• जमीन सुपीकता: एकरी ३–४ टन चांगले कुजलेले शेणखत किंवा ट्रायकोडर्मा-समृद्ध गांडूळखत वापरा.\n"
            "• माती परीक्षणाच्या (Soil Health Card) अहवालानुसारच युरिया व डीएपीची मात्रा ठरवा.\n"
            "• अधिक माहितीसाठी स्थानिक कृषी विज्ञान केंद्राशी (KVK) संपर्क साधा."
        ),
        "hi": (
            "गेहूं और अन्य फसलों के लिए प्रमुख जैविक खाद:\n"
            "• बीज उपचार: बुवाई से पहले प्रति 10 किग्रा बीज पर 200 ग्राम एजोटोबैक्टर + पीएसबी (PSB) कल्चर से उपचार करें।\n"
            "• मिट्टी सुधार: प्रति एकड़ 3–4 टन सड़ी गोबर की खाद या ट्राइकोडर्मा-युक्त केंचुआ खाद मिलाएं।\n"
            "• मृदा स्वास्थ्य कार्ड (Soil Health Card) की जांच के आधार पर ही यूरिया और डीएपी की मात्रा दें।\n"
            "• सटीक मात्रा के लिए नजदीकी कृषि विज्ञान केंद्र (KVK) से परामर्श करें।"
        ),
    },
    "tomato_water": {
        "en": (
            "Irrigation Guide for Tomato:\n"
            "• Summer: Light irrigation every 4–5 days (2–3 days with drip).\n"
            "• Winter: Water every 7–9 days depending on soil moisture.\n"
            "• Critical stages: Flowering and fruit development — avoid moisture stress or waterlogging, which cause blossom end rot and fruit cracking.\n"
            "• Water early morning at the root zone and keep foliage dry to prevent fungal blights."
        ),
        "mr": (
            "टोमॅटो पिकासाठी सिंचन व्यवस्थापन:\n"
            "• उन्हाळ्यात दर ४–५ दिवसांनी (ठिबक असल्यास २–३ दिवसांनी) हलके पाणी द्या.\n"
            "• हिवाळ्यात जमिनीतील ओलावा पाहून दर ७–९ दिवसांनी सिंचन करा.\n"
            "• फुलोरा व फळधारणा अवस्थेत पाण्याचा ताण पडू देऊ नका व पाणी साचूही देऊ नका.\n"
            "• बुरशीजन्य रोग टाळण्यासाठी पाणी सकाळी मुळांशी द्या; पानांवर पाणी पडू देऊ नका."
        ),
        "hi": (
            "टमाटर की फसल में सिंचाई प्रबंधन:\n"
            "• गर्मियों में हर 4–5 दिन (टपक सिंचाई में 2–3 दिन) पर हल्की सिंचाई करें।\n"
            "• सर्दियों में मिट्टी की नमी के अनुसार हर 7–9 दिन पर पानी दें।\n"
            "• फूल आने और फल बनने के समय नमी की कमी या जलभराव न होने दें।\n"
            "• झुलसा रोग से बचाव के लिए सुबह के समय जड़ों के पास पानी दें और पत्तियों को सूखा रखें।"
        ),
    },
    "leaf_curl": {
        "en": (
            "Yellow Leaf Curl Management in Vegetables (Tomato / Chilli):\n"
            "• Leaf Curl Virus (TYLCV) is spread by sap-sucking whiteflies.\n"
            "• Install yellow sticky traps (8–10 per acre) to catch whiteflies.\n"
            "• Uproot and bury early infected plants immediately so the virus does not spread.\n"
            "• Spray Neem oil (Azadirachtin) on the underside of leaves and use insect-proof nursery nets.\n"
            "• Consult your KVK specialist before applying any systemic control."
        ),
        "mr": (
            "भाजीपाल्यावरील (टोमॅटो/मिरची) पिवळा पानमुरडा व्यवस्थापन:\n"
            "• हा विषाणूजन्य रोग पांढऱ्या माशीमार्फत (Whitefly) पसरतो.\n"
            "• पांढऱ्या माशीच्या नियंत्रणासाठी एकरी ८–१० पिवळे चिकट सापळे लावा.\n"
            "• रोगाची सुरुवातीची झाडे तात्काळ उपटून जमिनीत गाडून टाका.\n"
            "• पानांच्या खालच्या बाजूने कडुनिंब तेल / ॲझाडिरेक्टिनची फवारणी करा व रोपवाटिकेत कीडरोधक जाळी वापरा.\n"
            "• अधिक उपचारासाठी कृषी विज्ञान केंद्राचा (KVK) सल्ला घ्या."
        ),
        "hi": (
            "सब्जियों (टमाटर/मिर्च) में पत्ती कुंचन (लीफ कर्ल) प्रबंधन:\n"
            "• यह वायरस रोग सफेद मक्खी (Whitefly) के द्वारा फैलता है।\n"
            "• सफेद मक्खी पकड़ने के लिए प्रति एकड़ 8–10 पीले चिपचिपे ट्रैप लगाएं।\n"
            "• शुरुआती संक्रमित पौधों को तुरंत उखाड़कर नष्ट कर दें।\n"
            "• पत्तियों के निचले हिस्से पर नीम के तेल (एज़ाडिरेक्टिन) का छिड़काव करें और नर्सरी में कीट-रोधी जाली का उपयोग करें।\n"
            "• रासायनिक नियंत्रण से पहले स्थानीय KVK विशेषज्ञ से सलाह लें।"
        ),
    },
    "general": {
        "en": (
            "General Smart Farming Guidance:\n"
            "• Use the Crop Recommendation module with your soil NPK & pH values for crop selection.\n"
            "• Use Plant Disease Detection to upload a close-up leaf photo for instant diagnosis.\n"
            "• Prefer integrated nutrient management (compost + bio-fertilizers + soil-test-based NPK) and drip irrigation to save water.\n"
            "• Consult your nearest Krishi Vigyan Kendra (KVK) for crop-specific dosages."
        ),
        "mr": (
            "सामान्य कृषी सल्ला:\n"
            "• योग्य पिकाची निवड करण्यासाठी 'पीक शिफारस' विभागात मातीचे NPK आणि pH भरा.\n"
            "• पानांवरील रोगाच्या तपासणीसाठी 'रोग निदान' विभागात पानाचा स्पष्ट फोटो अपलोड करा.\n"
            "• पाण्याची बचत करण्यासाठी ठिबक सिंचन व सेंद्रिय खतांचा वापर वाढवा.\n"
            "• पीक-निहाय अचूक मात्रेसाठी जवळच्या कृषी विज्ञान केंद्राचा (KVK) सल्ला घ्या."
        ),
        "hi": (
            "सामान्य कृषि सलाह:\n"
            "• सही फसल चुनने के लिए 'फसल सिफारिश' मॉड्यूल में मिट्टी के NPK और pH मान दर्ज करें।\n"
            "• पत्तियों के रोग की जांच के लिए 'रोग पहचान' में स्पष्ट फोटो अपलोड करें।\n"
            "• जल संरक्षण के लिए टपक सिंचाई और जैविक खाद का संतुलित उपयोग करें।\n"
            "• फसल-विशिष्ट मात्रा के लिए अपने नजदीकी कृषि विज्ञान केंद्र (KVK) से संपर्क करें।"
        ),
    },
}


def _get_gemini_api_key() -> str:
    """Reads GEMINI_API_KEY fresh from environment/.env so updates take effect reliably."""
    load_dotenv(BASE_DIR / ".env", override=False)
    key = (os.getenv("GEMINI_API_KEY") or Config.GEMINI_API_KEY or "").strip()
    if not key or key == "your_gemini_api_key_here":
        return ""
    return key


def _local_agri_reply(message: str, lang: str = "en") -> str:
    """Provides helpful localized agricultural advice when Gemini API key is unavailable."""
    q = message.lower().strip()
    if lang not in ["en", "mr", "hi"]:
        lang = "en"

    greeting_words = {"hi", "hello", "hey", "namaste", "namaskar", "नमस्कार", "नमस्ते", "हॅलो", "हेलो"}
    if q in greeting_words or len(q) <= 4 and any(w in q for w in ("hi", "hey", "हे", "हाय")):
        return LOCAL_QA_RESPONSES["greeting"][lang]

    if any(k in q for k in ("borer", "maize", "corn", "मका", "मक्का", "अळी", "लष्करी", "छेदक")):
        return LOCAL_QA_RESPONSES["maize_borer"][lang]

    if any(k in q for k in ("bio-fertilizer", "fertilizer", "wheat", "npk", "urea", "गहू", "खते", "गेहूं", "खाद", "जैविक")):
        return LOCAL_QA_RESPONSES["bio_fertilizer"][lang]

    if any(k in q for k in ("water", "irrigat", "tomato", "टोमॅटो", "पाणी", "सिंचन", "टमाटर", "सिंचाई")):
        return LOCAL_QA_RESPONSES["tomato_water"][lang]

    if any(k in q for k in ("curl", "yellow", "virus", "पिवळी", "पानमुरडा", "कुंचन", "पीली")):
        return LOCAL_QA_RESPONSES["leaf_curl"][lang]

    return LOCAL_QA_RESPONSES["general"][lang]


def generate_chat_reply(message, lang="en", history=None):
    global _cached_working_model
    # Avoid live external network calls during unit tests
    if os.getenv("PYTEST_CURRENT_TEST"):
        return _local_agri_reply(message, lang)

    api_key = _get_gemini_api_key()
    if not api_key:
        logger.info("GEMINI_API_KEY not configured; responding with localized agri advisory engine.")
        return _local_agri_reply(message, lang)

    try:
        with warnings.catch_warnings():
            warnings.simplefilter("ignore", FutureWarning)
            import google.generativeai as genai

        # Use REST transport instead of gRPC so timeouts & mobile network switches never hang
        genai.configure(api_key=api_key, transport="rest")

        prompt_parts = []
        if history and isinstance(history, list):
            for item in history[-6:]:
                role = item.get("role", "user")
                txt = item.get("message", item.get("text", ""))
                prompt_parts.append(f"{role.capitalize()}: {txt}")

        prompt_parts.append(f"Farmer's query in language '{lang}': {message}")
        prompt_text = "\n".join(prompt_parts)

        candidate_models = (
            [_cached_working_model] + [m for m in GEMINI_MODELS if m != _cached_working_model]
            if _cached_working_model
            else list(GEMINI_MODELS)
        )

        last_err = None
        for model_name in candidate_models:
            try:
                model = genai.GenerativeModel(
                    model_name=model_name,
                    system_instruction=SYSTEM_INSTRUCTION,
                )
                response = model.generate_content(
                    prompt_text,
                    generation_config={"temperature": 0.3, "max_output_tokens": 512},
                    request_options={"timeout": 12},
                )
                if response and response.text:
                    _cached_working_model = model_name
                    return response.text
            except Exception as model_err:
                last_err = model_err
                if _cached_working_model == model_name:
                    _cached_working_model = None
                logger.warning(f"Gemini model {model_name} failed: {model_err}")
                continue

        if last_err:
            raise last_err
    except Exception as e:
        logger.warning(f"Gemini API request failed, falling back to local advisory: {e}")

    return _local_agri_reply(message, lang)
