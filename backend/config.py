import os
import secrets
import sys
from pathlib import Path
from dotenv import load_dotenv

BASE_DIR = Path(__file__).resolve().parent
DATA_DIR = BASE_DIR / "data"
MODELS_DIR = BASE_DIR / "ml" / "models"
UPLOAD_DIR = BASE_DIR / "uploads"

# Ensure runtime directories exist
DATA_DIR.mkdir(parents=True, exist_ok=True)
MODELS_DIR.mkdir(parents=True, exist_ok=True)
UPLOAD_DIR.mkdir(parents=True, exist_ok=True)


def _ensure_local_env_file(base_dir: Path) -> bool:
    """Bootstraps local .env from .env.example with unique random secrets if missing."""
    env_path = base_dir / ".env"
    example_path = base_dir / ".env.example"
    if env_path.is_file() or not example_path.is_file():
        return False
    txt = example_path.read_text(encoding="utf-8")
    s1, s2 = secrets.token_hex(32), secrets.token_hex(32)
    txt = txt.replace("SECRET_KEY=replace_with_strong_random_secret", f"SECRET_KEY={s1}")
    txt = txt.replace("AUTH_TOKEN_SECRET=replace_with_another_strong_random_secret", f"AUTH_TOKEN_SECRET={s2}")
    env_path.write_text(txt, encoding="utf-8")
    return True


if "pytest" not in sys.modules and not os.getenv("PYTEST_CURRENT_TEST"):
    _ensure_local_env_file(BASE_DIR)

# Load environment from .env file
load_dotenv(BASE_DIR / ".env")

class Config:
    SECRET_KEY = os.getenv("SECRET_KEY")
    AUTH_TOKEN_SECRET = os.getenv("AUTH_TOKEN_SECRET") or os.getenv("SECRET_KEY")
    AUTH_TOKEN_TTL_SECONDS = int(os.getenv("AUTH_TOKEN_TTL_SECONDS", 60 * 60 * 24))
    FLASK_ENV = os.getenv("FLASK_ENV", "development")
    DEBUG = FLASK_ENV == "development"
    PORT = int(os.getenv("PORT", 5000))
    
    # SQLAlchemy
    SQLALCHEMY_DATABASE_URI = os.getenv("DATABASE_URL", f"sqlite:///{BASE_DIR / 'smart_agri.db'}")
    SQLALCHEMY_TRACK_MODIFICATIONS = False
    SQLALCHEMY_ENGINE_OPTIONS = {"pool_pre_ping": True}
    DEV_OTP_LOG_PATH = BASE_DIR / ".dev_otp.log"
    
    # External APIs
    GEMINI_API_KEY = os.getenv("GEMINI_API_KEY", "")
    OPENWEATHER_API_KEY = os.getenv("OPENWEATHER_API_KEY", "")
    DATA_GOV_API_KEY = os.getenv("DATA_GOV_API_KEY", "")
    
    # Upload limits
    MAX_CONTENT_LENGTH = 5 * 1024 * 1024  # 5 MB
    ALLOWED_EXTENSIONS = {"png", "jpg", "jpeg"}
    
    # Cache duration in seconds (10 minutes for weather)
    WEATHER_CACHE_DURATION = 600

    # Firebase Admin SDK configuration
    FIREBASE_CREDENTIALS_PATH = os.getenv("FIREBASE_CREDENTIALS_PATH", str(BASE_DIR / "serviceAccountKey.json"))
    FIREBASE_SERVICE_ACCOUNT_JSON = os.getenv("FIREBASE_SERVICE_ACCOUNT_JSON", "")
    FIREBASE_PROJECT_ID = os.getenv("FIREBASE_PROJECT_ID", "agrosmart-1d7b1")

    # Plant Disease Detection Configuration & Quality Gate Thresholds
    DISEASE_CLASSES_PATH = os.getenv("DISEASE_CLASSES_PATH", str(MODELS_DIR / "classes.json"))
    DISEASE_FINETUNED_MODEL_PATH = os.getenv(
        "DISEASE_FINETUNED_MODEL_PATH", str(MODELS_DIR / "plant_disease_finetuned.pt")
    )
    DISEASE_BASE_MODEL_PATH = os.getenv(
        "DISEASE_BASE_MODEL_PATH", str(MODELS_DIR / "plant_disease_model_1_latest.pt")
    )
    DISEASE_HF_REPO_ID = os.getenv("DISEASE_HF_REPO_ID", "gopalkumr/Plant-disease-detection")
    DISEASE_AUTO_DOWNLOAD = os.getenv("DISEASE_AUTO_DOWNLOAD", "true").lower() == "true"
    DISEASE_NORMALIZE_MODE = os.getenv("DISEASE_NORMALIZE_MODE", "zero_one")  # 'zero_one' or 'imagenet'

    # Tuned Image Quality Gate Thresholds
    DISEASE_MIN_RESOLUTION = int(os.getenv("DISEASE_MIN_RESOLUTION", 128))
    DISEASE_MIN_BLUR_VARIANCE = float(os.getenv("DISEASE_MIN_BLUR_VARIANCE", 50.0))
    DISEASE_MIN_BRIGHTNESS = float(os.getenv("DISEASE_MIN_BRIGHTNESS", 35.0))
    DISEASE_MAX_BRIGHTNESS = float(os.getenv("DISEASE_MAX_BRIGHTNESS", 225.0))
    DISEASE_MIN_LEAF_RATIO = float(os.getenv("DISEASE_MIN_LEAF_RATIO", 0.08))
    DISEASE_BG_SOFT_THRESHOLD = float(os.getenv("DISEASE_BG_SOFT_THRESHOLD", 0.65))
    DISEASE_CONFIDENCE_THRESHOLD = float(os.getenv("DISEASE_CONFIDENCE_THRESHOLD", 0.60))
    DISEASE_HEALTHY_MARGIN_THRESHOLD = float(os.getenv("DISEASE_HEALTHY_MARGIN_THRESHOLD", 0.15))

    # Email OTP Delivery & Security Configuration
    SMTP_HOST = os.getenv("SMTP_HOST", "")
    SMTP_PORT = int(os.getenv("SMTP_PORT", 587))
    SMTP_USER = os.getenv("SMTP_USER", "")
    SMTP_PASSWORD = os.getenv("SMTP_PASSWORD", "")
    SMTP_FROM_EMAIL = os.getenv("SMTP_FROM_EMAIL", "") or SMTP_USER or "noreply@agrisora.app"
    SMTP_USE_TLS = os.getenv("SMTP_USE_TLS", "true").lower() == "true"
    RESEND_API_KEY = os.getenv("RESEND_API_KEY", "")

    OTP_EXPIRY_SECONDS = int(os.getenv("OTP_EXPIRY_SECONDS", 300))  # 5 minutes
    OTP_RESEND_COOLDOWN_SECONDS = int(os.getenv("OTP_RESEND_COOLDOWN_SECONDS", 60))
    OTP_MAX_ATTEMPTS = int(os.getenv("OTP_MAX_ATTEMPTS", 5))
    OTP_HOURLY_LIMIT = int(os.getenv("OTP_HOURLY_LIMIT", 6))

    @classmethod
    def validate_production_config(cls, config_map=None) -> None:
        """Fail fast on insecure defaults or missing credentials when running in production."""
        cfg = config_map or {}
        if cfg.get("TESTING") or os.getenv("PYTEST_CURRENT_TEST"):
            return

        flask_env = str(cfg.get("FLASK_ENV", cls.FLASK_ENV)).strip().lower()
        if flask_env != "production":
            return

        secret_key = str(cfg.get("SECRET_KEY") or cls.SECRET_KEY or "").strip()
        auth_secret = str(cfg.get("AUTH_TOKEN_SECRET") or cls.AUTH_TOKEN_SECRET or "").strip()
        placeholders = {
            "",
            "replace_with_a_random_secret_for_local_development",
            "replace_with_a_different_random_secret_for_local_development",
            "replace_with_strong_random_secret",
            "replace_with_another_strong_random_secret",
            "dev",
            "secret",
        }
        if secret_key in placeholders or len(secret_key) < 24:
            raise RuntimeError("Production startup blocked: strong SECRET_KEY is required.")
        if auth_secret in placeholders or len(auth_secret) < 24 or auth_secret == secret_key:
            raise RuntimeError(
                "Production startup blocked: strong AUTH_TOKEN_SECRET distinct from SECRET_KEY is required."
            )

        has_firebase_creds = bool(
            str(cfg.get("FIREBASE_SERVICE_ACCOUNT_JSON") or cls.FIREBASE_SERVICE_ACCOUNT_JSON).strip()
            or Path(str(cfg.get("FIREBASE_CREDENTIALS_PATH") or cls.FIREBASE_CREDENTIALS_PATH)).is_file()
            or os.getenv("GOOGLE_APPLICATION_CREDENTIALS")
        )
        if not has_firebase_creds:
            raise RuntimeError(
                "Production startup blocked: Firebase service account credentials are required."
            )

        resend_key = str(cfg.get("RESEND_API_KEY") or cls.RESEND_API_KEY or "").strip()
        smtp_host = str(cfg.get("SMTP_HOST") or cls.SMTP_HOST or "").strip()
        smtp_user = str(cfg.get("SMTP_USER") or cls.SMTP_USER or "").strip()
        smtp_pass = str(cfg.get("SMTP_PASSWORD") or cls.SMTP_PASSWORD or "").strip()
        has_smtp = bool(smtp_host and smtp_user and smtp_pass and smtp_pass != "your_16_char_app_password")
        if not (resend_key or has_smtp):
            raise RuntimeError(
                "Production startup blocked: Email OTP delivery (RESEND_API_KEY or SMTP credentials) must be configured."
            )
