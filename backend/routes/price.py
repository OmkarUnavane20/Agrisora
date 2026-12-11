from pathlib import Path
from datetime import datetime, timedelta
from flask import Blueprint, request, jsonify
import pandas as pd
import numpy as np
import joblib

price_bp = Blueprint("price", __name__, url_prefix="/api/price")

BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "data"
MODELS_DIR = BASE_DIR / "ml" / "models"
CSV_PATH = DATA_DIR / "mandi_prices.csv"
MODEL_PATH = MODELS_DIR / "price_model.pkl"
METADATA_PATH = MODELS_DIR / "price_metadata.pkl"

COMMODITY_TRANSLATIONS = {
    "Wheat": {"en": "Wheat", "mr": "गहू", "hi": "गेहूं"},
    "Rice": {"en": "Rice", "mr": "भात (तांदूळ)", "hi": "चावल"},
    "Tomato": {"en": "Tomato", "mr": "टोमॅटो", "hi": "टमाटर"},
    "Potato": {"en": "Potato", "mr": "बटाटा", "hi": "आलू"},
    "Onion": {"en": "Onion", "mr": "कांदा", "hi": "प्याज"},
    "Cotton": {"en": "Cotton", "mr": "कापूस", "hi": "कपास"},
    "Maize": {"en": "Maize", "mr": "मका", "hi": "मक्का"},
    "Gram": {"en": "Gram (Chana)", "mr": "हरभरा (चना)", "hi": "चना"},
    "Soybean": {"en": "Soybean", "mr": "सोयाबीन", "hi": "सोयाबीन"},
}

TREND_TRANSLATIONS = {
    "Rising": {"en": "Rising", "mr": "वाढणारा (तेजी)", "hi": "बढ़ती प्रवृत्ति (तेजी)"},
    "Falling": {"en": "Falling", "mr": "घटणारा (मंदी)", "hi": "घटती प्रवृत्ति (मंदी)"},
    "Stable": {"en": "Stable", "mr": "स्थिर", "hi": "स्थिर"}
}

DISCLAIMER = {
    "en": "Note: Price predictions and trends are estimates based on historical mandi trends. Market prices depend on daily arrivals, quality, and seasonal demand. Verify with local APMC before selling.",
    "mr": "टीप: बाजारभावाचा अंदाज ऐतिहासिक बाजारभावांवर आधारित आहे. दैनंदिन आवक आणि गुणवत्तेनुसार प्रत्यक्ष दर बदलू शकतात. विक्रीपूर्वी स्थानिक कृषी उत्पन्न बाजार समितीशी (APMC) खात्री करा.",
    "hi": "नोट: मूल्य पूर्वानुमान और रुझान ऐतिहासिक मंडी आंकड़ों पर आधारित अनुमान हैं। वास्तविक दर दैनिक आवक और गुणवत्ता पर निर्भर करती है। बिक्री से पहले स्थानीय APMC से पुष्टि करें।"
}

_model = None
_metadata = None
_price_load_attempted = False
_csv_cache = None
_csv_cache_mtime = None


def _load_mandi_df():
    global _csv_cache, _csv_cache_mtime
    if not CSV_PATH.exists():
        return None
    mtime = CSV_PATH.stat().st_mtime
    if _csv_cache is None or _csv_cache_mtime != mtime:
        df = pd.read_csv(CSV_PATH)
        df["date"] = pd.to_datetime(df["date"])
        _csv_cache = df
        _csv_cache_mtime = mtime
    return _csv_cache


def get_price_resources():
    global _model, _metadata, _price_load_attempted
    if _model is None and not _price_load_attempted:
        _price_load_attempted = True
        if MODEL_PATH.exists() and METADATA_PATH.exists():
            try:
                _model = joblib.load(MODEL_PATH)
                _metadata = joblib.load(METADATA_PATH)
            except Exception as e:
                print(f"Warning: Could not load price ML model ({e}). Using statistical projection fallback.")
                _model = None
                _metadata = None
    return _model, _metadata

@price_bp.route("/commodities", methods=["GET"])
def get_commodities():
    lang = request.args.get("lang", "en")
    state_filter = request.args.get("state", "").strip()
    _, meta = get_price_resources()
    df = _load_mandi_df()

    commodity_markets = {}
    market_details = {}
    state_markets = {}
    if df is not None:
        view_df = df
        if state_filter:
            st_df = df[df["state"].str.lower() == state_filter.lower()]
            if not st_df.empty:
                view_df = st_df

        commodities = sorted(view_df["commodity"].unique().tolist())
        states = sorted(df["state"].unique().tolist())
        markets = sorted(view_df["market"].unique().tolist())
        for comm, grp in view_df.groupby("commodity"):
            commodity_markets[str(comm)] = sorted(grp["market"].unique().tolist())
        for st, grp in df.groupby("state"):
            state_markets[str(st)] = sorted(grp["market"].unique().tolist())
        for _, row in df.drop_duplicates(subset=["market"]).iterrows():
            mkt = str(row["market"])
            market_details[mkt] = {
                "market": mkt,
                "district": str(row.get("district") or ""),
                "state": str(row.get("state") or ""),
            }
    elif meta:
        commodities = meta["commodities"]
        states = meta["states"]
        markets = meta["markets"]
    else:
        commodities = list(COMMODITY_TRANSLATIONS.keys())
        states = ["Maharashtra", "Madhya Pradesh", "Punjab", "Uttar Pradesh", "Gujarat", "Karnataka"]
        markets = ["Lasalgaon", "Pimpalgaon", "Pune Mandi", "Nagpur Mandi", "Rahuri", "Rahata", "Indore Mandi"]

    comm_list = []
    for c in commodities:
        t = COMMODITY_TRANSLATIONS.get(c, {"en": c, "mr": c, "hi": c})
        comm_list.append({
            "key": c,
            "name": t.get(lang, t["en"]),
            "name_en": t["en"],
            "name_mr": t["mr"],
            "name_hi": t["hi"]
        })

    return jsonify({
        "success": True,
        "data": {
            "commodities": comm_list,
            "states": states,
            "markets": markets,
            "commodity_markets": commodity_markets,
            "state_markets": state_markets,
            "market_details": market_details,
        },
        "error": None
    })

@price_bp.route("/predict", methods=["GET"])
def predict_price():
    commodity = request.args.get("commodity", "Onion").strip()
    market = request.args.get("market", "").strip()
    state = request.args.get("state", "").strip()
    lang = request.args.get("lang", "en")
    if lang not in ["en", "mr", "hi"]:
        lang = "en"

    df = _load_mandi_df()
    if df is None:
        return jsonify({"success": False, "data": None, "error": "Mandi price data is not loaded."}), 500

    # Filter by commodity and normalize to canonical dataset casing for label encoding
    subset = df[df["commodity"].str.lower() == commodity.lower()]
    if subset.empty:
        commodity = str(df["commodity"].iloc[0])
        subset = df[df["commodity"] == commodity]
    else:
        commodity = str(subset["commodity"].iloc[0])

    market_matched = True
    if market:
        mkt_sub = subset[subset["market"].str.lower() == market.lower()]
        if not mkt_sub.empty:
            subset = mkt_sub
        else:
            market_matched = False

    # Sort chronologically and ensure a single coherent market series for history & lags
    if state:
        st_sub = subset[subset["state"].str.lower() == state.lower()]
        if not st_sub.empty:
            subset = st_sub

    if not market:
        mh_sub = subset[subset["state"].str.lower() == "maharashtra"]
        pick_df = mh_sub if not mh_sub.empty else subset
        market_used = str(pick_df.sort_values(by="date")["market"].iloc[-1])
        subset = subset[subset["market"] == market_used]
    else:
        subset = subset.sort_values(by="date")
        market_used = str(subset["market"].iloc[-1])

    subset = subset.sort_values(by="date")
    state_used = str(subset["state"].iloc[-1])
    
    # Last 20 days history for chart
    recent_history = []
    hist_slice = subset.tail(20)
    for _, row in hist_slice.iterrows():
        recent_history.append({
            "date": row["date"].strftime("%Y-%m-%d"),
            "modal_price": float(row["modal_price"]),
            "min_price": float(row["min_price"]),
            "max_price": float(row["max_price"]),
        })
        
    current_modal = float(subset["modal_price"].iloc[-1])
    current_date = subset["date"].iloc[-1]
    
    # ML Forecast
    model, meta = get_price_resources()
    if model and meta:
        try:
            comm_enc = meta["le_comm"].transform([commodity])[0]
        except Exception:
            comm_enc = 0
        try:
            state_enc = meta["le_state"].transform([state_used])[0]
        except Exception:
            state_enc = 0
        try:
            market_enc = meta["le_market"].transform([market_used])[0]
        except Exception:
            market_enc = 0
            
        future_date_7 = current_date + timedelta(days=7)
        future_date_30 = current_date + timedelta(days=30)
        
        lag_7 = float(subset["modal_price"].iloc[-7]) if len(subset) >= 7 else current_modal
        lag_30 = float(subset["modal_price"].iloc[-30]) if len(subset) >= 30 else current_modal
        roll_14 = float(subset["modal_price"].tail(14).mean())
        
        try:
            doy_7 = future_date_7.day_of_year
            doy_30 = future_date_30.day_of_year
        except AttributeError:
            doy_7 = future_date_7.timetuple().tm_yday
            doy_30 = future_date_30.timetuple().tm_yday
            
        feats_7 = pd.DataFrame([{
            "comm_enc": comm_enc, "state_enc": state_enc, "market_enc": market_enc,
            "month": future_date_7.month, "day_of_year": doy_7,
            "lag_7": current_modal, "lag_30": lag_7, "rolling_mean_14": roll_14
        }])
        
        feats_30 = pd.DataFrame([{
            "comm_enc": comm_enc, "state_enc": state_enc, "market_enc": market_enc,
            "month": future_date_30.month, "day_of_year": doy_30,
            "lag_7": current_modal, "lag_30": current_modal, "rolling_mean_14": roll_14
        }])
        
        pred_7 = round(float(model.predict(feats_7)[0]), 2)
        pred_30 = round(float(model.predict(feats_30)[0]), 2)
    else:
        # Statistical projection
        pct_change = (current_modal - subset["modal_price"].tail(7).mean()) / max(1.0, current_modal)
        pred_7 = round(current_modal * (1 + pct_change * 0.5), 2)
        pred_30 = round(current_modal * (1 + pct_change * 1.2), 2)
        
    diff = pred_7 - current_modal
    if diff > (current_modal * 0.02):
        trend_key = "Rising"
    elif diff < -(current_modal * 0.02):
        trend_key = "Falling"
    else:
        trend_key = "Stable"
        
    comm_trans = COMMODITY_TRANSLATIONS.get(commodity, {"en": commodity, "mr": commodity, "hi": commodity})
    
    return jsonify({
        "success": True,
        "data": {
            "commodity": comm_trans.get(lang, commodity),
            "commodity_raw": commodity,
            "market": market_used,
            "state": state_used,
            "market_matched": market_matched,
            "last_actual_date": current_date.strftime("%Y-%m-%d"),
            "current_price": current_modal,
            "forecast_7_days": pred_7,
            "forecast_30_days": pred_30,
            "trend": TREND_TRANSLATIONS[trend_key][lang],
            "trend_en": trend_key,
            "trend_change_pct": round(((pred_7 - current_modal) / max(1.0, current_modal)) * 100, 1),
            "history": recent_history,
            "disclaimer": DISCLAIMER[lang]
        },
        "error": None
    })
