import hashlib
import json
import logging
import os
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

import firebase_admin
import jwt
from firebase_admin import auth, credentials, firestore

from config import BASE_DIR, Config

logger = logging.getLogger(__name__)

_firebase_app = None
_firestore_db = None
_is_mock_mode = False

# In-memory / local dev mock store when serviceAccountKey is not yet configured
_mock_users_store: Dict[str, Dict[str, Any]] = {}
_DEV_STORE_PATH = BASE_DIR / ".dev_firestore_users.json"


def _is_testing() -> bool:
    return bool(os.getenv("PYTEST_CURRENT_TEST") or "pytest" in sys.modules)


def _load_mock_store() -> None:
    if _is_testing() or not _DEV_STORE_PATH.is_file():
        return
    try:
        data = json.loads(_DEV_STORE_PATH.read_text(encoding="utf-8"))
        if isinstance(data, dict):
            _mock_users_store.update(data)
    except Exception as e:
        logger.warning(f"Could not load dev user store: {e}")


def _save_mock_store() -> None:
    if _is_testing():
        return
    try:
        _DEV_STORE_PATH.write_text(
            json.dumps(_mock_users_store, indent=2),
            encoding="utf-8",
        )
    except Exception as e:
        logger.warning(f"Could not persist dev user store: {e}")


def _serialize_user_doc(data: Dict[str, Any]) -> Dict[str, Any]:
    """Convert Firestore Timestamps / Sentinels into JSON-safe ISO strings."""
    cleaned = dict(data)
    created_at = cleaned.get("createdAt")
    if created_at is None:
        return cleaned
    if hasattr(created_at, "isoformat"):
        cleaned["createdAt"] = created_at.isoformat()
    elif hasattr(created_at, "timestamp"):
        cleaned["createdAt"] = datetime.fromtimestamp(
            created_at.timestamp(), tz=timezone.utc
        ).isoformat()
    elif not isinstance(created_at, str):
        cleaned["createdAt"] = datetime.now(timezone.utc).isoformat()
    return cleaned


def _get_otp_token_secret() -> str:
    if Config.AUTH_TOKEN_SECRET:
        return Config.AUTH_TOKEN_SECRET
    if Config.FLASK_ENV == "production":
        raise RuntimeError("AUTH_TOKEN_SECRET or SECRET_KEY must be set in production.")
    return "agrisora-dev-otp-session-secret-change-in-prod"


def _is_registration_completed(profile: Dict[str, Any]) -> bool:
    if "registration_completed" in profile and profile.get("registration_completed") is not None:
        return bool(profile.get("registration_completed"))
    role = profile.get("role")
    if role == "admin":
        return True
    if role == "farmer":
        return bool((profile.get("name") or "").strip()) and bool((profile.get("mobile") or "").strip())
    return False


def _with_completion_flag(profile: Optional[Dict[str, Any]]) -> Optional[Dict[str, Any]]:
    if profile is None:
        return None
    cleaned = _serialize_user_doc(profile)
    cleaned.setdefault("taluka", "")
    cleaned.setdefault("farm_area_acres", None)
    cleaned["registration_completed"] = _is_registration_completed(cleaned)
    return cleaned


def _is_production_runtime() -> bool:
    return (Config.FLASK_ENV or "").strip().lower() == "production" and not _is_testing()


def init_firebase(strict_production: Optional[bool] = None):
    """
    Initializes the Firebase Admin SDK and Firestore client.
    Supports:
    1. Direct JSON string via FIREBASE_SERVICE_ACCOUNT_JSON (ideal for Render/cloud env vars)
    2. File path via FIREBASE_CREDENTIALS_PATH (local development)
    3. Google Application Default Credentials
    4. Local persistence fallback strictly in non-production environments.
       In production (FLASK_ENV=production), missing or invalid credentials fail safely.
    """
    global _firebase_app, _firestore_db, _is_mock_mode
    enforce_prod = _is_production_runtime() if strict_production is None else strict_production

    # Keep automated pytest runs isolated from live production Firebase unless explicitly opted in
    if _is_testing() and not enforce_prod and os.getenv("FIREBASE_ALLOW_LIVE_IN_TESTS") != "1":
        _is_mock_mode = True
        return None, None

    if _firebase_app is not None:
        return _firebase_app, _firestore_db

    try:
        _firebase_app = firebase_admin.get_app()
        _firestore_db = firestore.client()
        _is_mock_mode = False
        logger.info("Firebase Admin SDK already initialized (persistence mode: LIVE_FIREBASE).")
        return _firebase_app, _firestore_db
    except ValueError:
        pass

    cred = None

    # Option 1: Direct JSON string from environment variable
    json_str = Config.FIREBASE_SERVICE_ACCOUNT_JSON.strip()
    if json_str:
        try:
            cert_dict = json.loads(json_str)
            cred = credentials.Certificate(cert_dict)
            logger.info("Loaded Firebase service account credentials from environment JSON.")
        except Exception as e:
            logger.error("Failed to parse FIREBASE_SERVICE_ACCOUNT_JSON: %s", type(e).__name__)
            if enforce_prod:
                raise RuntimeError("Invalid FIREBASE_SERVICE_ACCOUNT_JSON in production.") from e

    # Option 2: File path (e.g., backend/serviceAccountKey.json)
    if cred is None:
        key_path = Path(Config.FIREBASE_CREDENTIALS_PATH)
        if key_path.is_file():
            try:
                cred = credentials.Certificate(str(key_path))
                logger.info("Loaded Firebase service account file from configured path.")
            except Exception as e:
                logger.error("Failed to load Firebase service account file: %s", type(e).__name__)
                if enforce_prod:
                    raise RuntimeError("Invalid Firebase service account file in production.") from e

    # Option 3: Standard Google Cloud Application Default Credentials
    if cred is None and os.getenv("GOOGLE_APPLICATION_CREDENTIALS"):
        try:
            cred = credentials.ApplicationDefault()
            logger.info("Loaded Google Application Default Credentials for Firebase.")
        except Exception as e:
            logger.warning("Failed to load ADC for Firebase: %s", type(e).__name__)

    if cred is not None:
        try:
            options = {}
            if Config.FIREBASE_PROJECT_ID:
                options["projectId"] = Config.FIREBASE_PROJECT_ID
            _firebase_app = firebase_admin.initialize_app(cred, options)
            _firestore_db = firestore.client()
            _is_mock_mode = False
            logger.info(
                "Firebase Admin SDK & Cloud Firestore connected (project=%s, mode=LIVE_FIREBASE).",
                Config.FIREBASE_PROJECT_ID or "default",
            )
            return _firebase_app, _firestore_db
        except Exception as e:
            logger.error("Firebase initialization failed: %s", type(e).__name__)
            if enforce_prod:
                raise RuntimeError("Failed to initialize Firebase Admin SDK in production.") from e

    if enforce_prod:
        raise RuntimeError(
            "Firebase Admin credentials are required in production. "
            "Place serviceAccountKey.json in backend/ or set FIREBASE_SERVICE_ACCOUNT_JSON."
        )

    # Option 4: Local development fallback mode (never used silently in production)
    logger.warning(
        "Persistence mode: LOCAL_FALLBACK (SQLite + .dev_firestore_users.json + HS256 JWT). "
        "Place serviceAccountKey.json in backend/ for live Firebase Authentication & Cloud Firestore."
    )
    _is_mock_mode = True
    _load_mock_store()
    return None, None


def get_persistence_mode() -> str:
    """Returns active persistence mode ('live_firebase' or 'local_fallback')."""
    if _firebase_app is None and not _is_mock_mode:
        init_firebase()
    return "local_fallback" if _is_mock_mode else "live_firebase"


def is_mock_mode() -> bool:
    """Returns True if running in local development fallback mode without real service account."""
    if _firebase_app is None and not _is_mock_mode:
        init_firebase()
    return _is_mock_mode


def get_firestore_client():
    """Returns the Firestore client, initializing if needed."""
    global _firestore_db
    if _firestore_db is None and not _is_mock_mode:
        _, _firestore_db = init_firebase()
    return _firestore_db


def _verify_otp_session_token(token: str) -> Optional[Dict[str, Any]]:
    """Verify an HS256 otp_session JWT issued after verified Email OTP."""
    try:
        header = jwt.get_unverified_header(token)
    except jwt.PyJWTError:
        return None

    if header.get("alg") != "HS256":
        return None

    payload = jwt.decode(
        token,
        _get_otp_token_secret(),
        algorithms=["HS256"],
        options={"require": ["exp", "uid", "token_type"]},
    )
    if payload.get("token_type") != "otp_session":
        raise ValueError("Invalid session token type.")

    return {
        "uid": payload["uid"],
        "email": (payload.get("email") or "").strip().lower(),
        "admin": False,
        "role": payload.get("role") or "farmer",
        "auth_provider": "email_otp",
    }


def verify_id_token(id_token: str) -> Dict[str, Any]:
    """
    Verifies a Firebase ID token or signed Email OTP session JWT sent from the Flutter client.
    Returns the decoded token claims dictionary.
    Raises ValueError / auth.InvalidIdTokenError / jwt.PyJWTError on failure.
    """
    otp_claims = _verify_otp_session_token(id_token)
    if otp_claims is not None:
        return otp_claims

    if is_mock_mode():
        # Development / PyTest fallback: support synthetic test tokens
        if id_token.startswith("mock_token_"):
            uid = id_token.replace("mock_token_", "")
            user = _mock_users_store.get(uid, {"uid": uid, "role": "farmer", "status": "active"})
            return {
                "uid": uid,
                "email": user.get("email", f"{uid}@example.com"),
                "admin": user.get("role") == "admin",
                "role": user.get("role", "farmer"),
            }

        # Verify real Firebase ID token cryptographically via Google public certs
        # even when serviceAccountKey.json is not yet configured for Firestore Admin.
        from google.auth.transport import requests as google_requests
        from google.oauth2 import id_token as google_id_token

        audience = Config.FIREBASE_PROJECT_ID or "agrosmart-1d7b1"
        claims = google_id_token.verify_firebase_token(
            id_token,
            google_requests.Request(),
            audience=audience,
        )
        if not claims:
            raise ValueError("Invalid Firebase ID token")
        uid = claims.get("user_id") or claims.get("sub")
        claims["uid"] = uid

        # In mock mode, link any pre-provisioned mock admin record matching this email
        if not _mock_users_store:
            _load_mock_store()
        token_email = (claims.get("email") or "").strip().lower()
        if uid and uid not in _mock_users_store and token_email:
            for existing_uid, existing_doc in list(_mock_users_store.items()):
                if (existing_doc.get("email") or "").strip().lower() == token_email:
                    migrated = dict(existing_doc)
                    migrated["uid"] = uid
                    _mock_users_store[uid] = migrated
                    if existing_uid.startswith("admin_"):
                        _mock_users_store.pop(existing_uid, None)
                    _save_mock_store()
                    break

        user_doc = _mock_users_store.get(uid, {})
        if user_doc.get("role") == "admin":
            claims["admin"] = True
            claims["role"] = "admin"
        return claims

    return auth.verify_id_token(id_token)


def _normalize_farmer_doc(doc_id: str, data: Dict[str, Any]) -> Dict[str, Any]:
    """Converts a farmers/{uid} schema document into unified backend profile shape."""
    normalized = {
        "uid": data.get("uid") or doc_id,
        "name": data.get("fullName") or data.get("name") or "",
        "email": (data.get("email") or "").strip().lower(),
        "mobile": data.get("mobileNumber") or data.get("mobile") or "",
        "role": "farmer",
        "status": data.get("accountStatus") or data.get("status") or "active",
        "village": data.get("village") or "",
        "taluka": data.get("taluka") or "",
        "district": data.get("district") or "",
        "state": data.get("state") or "Maharashtra",
        "farm_area_acres": data.get("farmLandArea", data.get("farm_area_acres")),
        "photo_url": data.get("profilePhoto") or data.get("photo_url"),
        "registration_completed": data.get("profileCompleted", data.get("registration_completed")),
        "termsAccepted": data.get("termsAccepted", False),
        "privacyAccepted": data.get("privacyAccepted", False),
        "termsVersion": data.get("termsVersion"),
        "privacyPolicyVersion": data.get("privacyPolicyVersion"),
        "consentStatus": data.get("consentStatus"),
        "consentAcceptedAt": data.get("consentAcceptedAt"),
        "createdAt": data.get("createdAt"),
        "updatedAt": data.get("updatedAt"),
    }
    return _with_completion_flag(normalized) or normalized


def get_user_profile(uid: str) -> Optional[Dict[str, Any]]:
    """
    Retrieves a user profile from Cloud Firestore (users/{uid}, falling back to farmers/{uid}).
    """
    if is_mock_mode():
        if not _mock_users_store:
            _load_mock_store()
        return _with_completion_flag(_mock_users_store.get(uid))

    db = get_firestore_client()
    if db is None:
        return None

    doc_ref = db.collection("users").document(uid)
    doc = doc_ref.get()
    if doc.exists:
        return _with_completion_flag(doc.to_dict() or {})

    farmer_doc = db.collection("farmers").document(uid).get()
    if farmer_doc.exists:
        return _normalize_farmer_doc(uid, farmer_doc.to_dict() or {})
    return None


def find_user_by_email(email: str) -> Optional[Dict[str, Any]]:
    """Look up an existing user profile by normalized email address across users and farmers."""
    normalized = email.strip().lower()
    if not normalized:
        return None

    if is_mock_mode():
        if not _mock_users_store:
            _load_mock_store()
        for doc in _mock_users_store.values():
            if (doc.get("email") or "").strip().lower() == normalized:
                return _with_completion_flag(doc)
        return None

    db = get_firestore_client()
    if db is not None:
        for collection_name in ("users", "farmers"):
            try:
                docs = (
                    db.collection(collection_name)
                    .where(filter=firestore.FieldFilter("email", "==", normalized))
                    .limit(1)
                    .stream()
                )
                for doc in docs:
                    data = doc.to_dict() or {}
                    data.setdefault("uid", doc.id)
                    if collection_name == "farmers":
                        return _normalize_farmer_doc(doc.id, data)
                    return _with_completion_flag(data)
            except Exception as exc:
                logger.warning("Firestore %s email lookup warning: %s", collection_name, type(exc).__name__)

    try:
        fb_user = auth.get_user_by_email(normalized)
        return get_user_profile(fb_user.uid)
    except auth.UserNotFoundError:
        return None
    except Exception as exc:
        logger.warning("Firebase Auth email lookup unavailable: %s", type(exc).__name__)
        return None


def issue_otp_auth_session(email: str) -> Tuple[Optional[str], Optional[Dict[str, Any]], Dict[str, Any]]:
    """
    Issues a verified farmer auth session after Email OTP verification.
    Prevents duplicate farmer UIDs per email, blocks admin logins here, and supports
    both Firebase Admin custom tokens (when configured) and signed HS256 session JWTs.
    """
    normalized = email.strip().lower()
    existing = find_user_by_email(normalized)

    if existing:
        if existing.get("role") == "admin":
            raise PermissionError("Administrator accounts must sign in using the Admin Portal.")
        if existing.get("status") == "disabled":
            raise PermissionError("Your account has been deactivated. Please contact the administrator.")

    firebase_custom_token: Optional[str] = None
    if is_mock_mode():
        uid = existing["uid"] if existing and existing.get("uid") else (
            f"farmer_{hashlib.sha256(normalized.encode('utf-8')).hexdigest()[:20]}"
        )
    else:
        try:
            try:
                fb_user = auth.get_user_by_email(normalized)
                if not getattr(fb_user, "email_verified", False):
                    auth.update_user(fb_user.uid, email_verified=True)
            except auth.UserNotFoundError:
                create_kwargs: Dict[str, Any] = {"email": normalized, "email_verified": True}
                if existing and existing.get("uid"):
                    create_kwargs["uid"] = existing["uid"]
                fb_user = auth.create_user(**create_kwargs)
            uid = fb_user.uid
            raw_custom = auth.create_custom_token(uid, {"role": "farmer", "otp_verified": True})
            firebase_custom_token = raw_custom.decode("utf-8") if isinstance(raw_custom, bytes) else str(raw_custom)
        except PermissionError:
            raise
        except Exception as exc:
            logger.error("Firebase Authentication service unavailable during session issue: %s", type(exc).__name__)
            raise ConnectionError("Firebase Authentication service is temporarily unavailable. Please retry.") from exc

    now = datetime.now(timezone.utc)
    exp = now + timedelta(seconds=Config.AUTH_TOKEN_TTL_SECONDS)
    role = existing.get("role", "farmer") if existing else "pending"
    session_token = jwt.encode(
        {
            "sub": uid,
            "uid": uid,
            "email": normalized,
            "role": role,
            "token_type": "otp_session",
            "iat": int(now.timestamp()),
            "exp": int(exp.timestamp()),
        },
        _get_otp_token_secret(),
        algorithm="HS256",
    )

    return (
        firebase_custom_token,
        existing,
        {
            "uid": uid,
            "session_token": session_token,
            "expires_in": Config.AUTH_TOKEN_TTL_SECONDS,
        },
    )


def create_farmer_profile(
    uid: str,
    email: str,
    name: str,
    mobile: str,
    village: Optional[str] = None,
    taluka: Optional[str] = None,
    district: Optional[str] = None,
    state: Optional[str] = "Maharashtra",
    farm_area_acres: Optional[float] = None,
    registration_completed: bool = True,
) -> Dict[str, Any]:
    """
    Creates or completes a farmer profile in Firestore under users/{uid}.
    CRITICAL: The backend assigns role='farmer' and status='active'.
    User roles supplied by frontend are never trusted.
    """
    now_iso = datetime.now(timezone.utc).isoformat()
    profile = {
        "uid": uid,
        "name": name.strip(),
        "email": email.strip().lower(),
        "mobile": mobile.strip(),
        "role": "farmer",
        "status": "active",
        "village": (village or "").strip(),
        "taluka": (taluka or "").strip(),
        "district": (district or "").strip(),
        "state": (state or "Maharashtra").strip(),
        "farm_area_acres": farm_area_acres,
        "registration_completed": bool(registration_completed),
        "updatedAt": firestore.SERVER_TIMESTAMP if not is_mock_mode() else now_iso,
        "createdAt": firestore.SERVER_TIMESTAMP if not is_mock_mode() else now_iso,
    }

    if is_mock_mode():
        _mock_users_store[uid] = dict(profile)
        _save_mock_store()
        return _with_completion_flag(_mock_users_store[uid]) or dict(profile)

    db = get_firestore_client()
    if db is not None:
        db.collection("users").document(uid).set(profile, merge=True)
        farmer_doc = {
            "uid": uid,
            "fullName": profile["name"],
            "email": profile["email"],
            "mobileNumber": profile["mobile"],
            "state": profile["state"],
            "district": profile["district"],
            "taluka": profile["taluka"],
            "village": profile["village"],
            "farmLandArea": farm_area_acres,
            "profilePhoto": profile.get("photo_url", ""),
            "profileCompleted": bool(registration_completed),
            "accountStatus": "active",
            "createdAt": profile["createdAt"],
            "updatedAt": profile["updatedAt"],
        }
        db.collection("farmers").document(uid).set(farmer_doc, merge=True)
        return get_user_profile(uid) or (_with_completion_flag(profile) or dict(profile))
    return _with_completion_flag(profile) or dict(profile)


def create_admin_user(
    email: str,
    password: str,
    name: str = "Agrisora Administrator",
) -> Tuple[bool, str, Optional[Dict[str, Any]]]:
    """
    Server-side administrative account creation.
    1. Creates/retrieves user in Firebase Auth.
    2. Sets Firebase custom claims: {"admin": True, "role": "admin"}.
    3. Saves admin profile in Cloud Firestore: users/{uid}.
    """
    if is_mock_mode():
        uid = f"admin_{email.split('@')[0]}"
        profile = {
            "uid": uid,
            "email": email.lower(),
            "name": name,
            "role": "admin",
            "status": "active",
            "createdAt": datetime.now(timezone.utc).isoformat(),
        }
        _mock_users_store[uid] = profile
        _save_mock_store()
        return True, uid, profile

    try:
        # Check if already exists in Firebase Auth
        try:
            user = auth.get_user_by_email(email)
            uid = user.uid
            # Update password
            auth.update_user(uid, password=password, display_name=name)
        except auth.UserNotFoundError:
            # Create new Firebase Auth user
            user = auth.create_user(
                email=email,
                password=password,
                display_name=name,
            )
            uid = user.uid

        # Set custom claims on Firebase Auth user
        auth.set_custom_user_claims(uid, {"admin": True, "role": "admin"})
        logger.info(f"Custom claims 'admin=True' set for UID: {uid}")

        # Store profile in Firestore
        profile = {
            "uid": uid,
            "email": email.lower(),
            "name": name,
            "role": "admin",
            "status": "active",
            "createdAt": firestore.SERVER_TIMESTAMP,
        }
        db = get_firestore_client()
        if db is not None:
            db.collection("users").document(uid).set(profile, merge=True)

        return True, uid, _serialize_user_doc(profile)
    except Exception as e:
        logger.exception("Failed to create admin user")
        return False, str(e), None


def update_farmer_status(uid: str, new_status: str) -> Tuple[bool, Optional[str]]:
    """
    Admin-only: updates a farmer's account status ('active' or 'disabled').
    """
    if new_status not in ["active", "disabled"]:
        return False, "Invalid status. Must be 'active' or 'disabled'."

    if is_mock_mode():
        if not _mock_users_store:
            _load_mock_store()
        if uid in _mock_users_store:
            if _mock_users_store[uid].get("role") == "admin":
                return False, "Cannot modify administrator account status."
            _mock_users_store[uid]["status"] = new_status
            _save_mock_store()
            return True, None
        return False, "User not found in mock store."

    try:
        db = get_firestore_client()
        if db is None:
            return False, "Firestore is not connected."

        user_ref = db.collection("users").document(uid)
        user_doc = user_ref.get()
        if not user_doc.exists:
            return False, "User account not found."

        data = user_doc.to_dict() or {}
        if data.get("role") == "admin":
            return False, "Cannot modify administrator account status."

        user_ref.update({"status": new_status})

        # Also disable in Firebase Auth if disabled
        try:
            auth.update_user(uid, disabled=(new_status == "disabled"))
        except Exception as auth_err:
            logger.warning(f"Could not update Firebase Auth disabled flag: {auth_err}")

        return True, None
    except Exception as e:
        logger.exception("Failed to update user status")
        return False, str(e)


def list_all_farmers(limit: int = 100) -> List[Dict[str, Any]]:
    """
    Admin-only: Lists registered farmers from Cloud Firestore.
    """
    safe_limit = max(1, min(int(limit or 100), 500))
    if is_mock_mode():
        if not _mock_users_store:
            _load_mock_store()
        farmers = [u for u in _mock_users_store.values() if u.get("role") == "farmer"]
        return farmers[:safe_limit]

    farmers = []
    try:
        db = get_firestore_client()
        if db is None:
            return []
        users_ref = db.collection("users").where("role", "==", "farmer").limit(safe_limit)
        docs = users_ref.stream()
        for doc in docs:
            farmers.append(_serialize_user_doc(doc.to_dict() or {}))
    except Exception:
        logger.exception("Failed to list farmers from Firestore")
    return farmers


def update_user_profile(
    uid: str,
    updates: Dict[str, Any],
    include_consent_fields: bool = False,
) -> Tuple[bool, Optional[str], Optional[Dict[str, Any]]]:
    """
    Updates safe profile fields (name, mobile, village, taluka, district, state,
    farm_area_acres, photo_url, registration_completed) for an existing user in
    Firestore or local mock store. Never modifies role, status, uid, or email.
    """
    allowed_fields = {
        "name",
        "mobile",
        "village",
        "taluka",
        "district",
        "state",
        "farm_area_acres",
        "photo_url",
        "registration_completed",
        "updatedAt",
    }
    if include_consent_fields:
        allowed_fields.update({
            "termsAccepted",
            "privacyAccepted",
            "termsVersion",
            "privacyPolicyVersion",
            "consentStatus",
            "consentAcceptedAt",
        })
    sanitized = {k: v for k, v in updates.items() if k in allowed_fields}
    if not sanitized:
        return False, "No valid profile fields provided.", None
    sanitized.setdefault("updatedAt", datetime.now(timezone.utc).isoformat())

    if is_mock_mode():
        if not _mock_users_store:
            _load_mock_store()
        if uid not in _mock_users_store:
            return False, "User profile not found.", None
        _mock_users_store[uid].update(sanitized)
        _save_mock_store()
        return True, None, _with_completion_flag(_mock_users_store[uid])

    try:
        db = get_firestore_client()
        if db is None:
            return False, "Firestore is not connected.", None
        user_ref = db.collection("users").document(uid)
        doc = user_ref.get()
        if not doc.exists:
            return False, "User profile not found.", None
        user_ref.update(sanitized)
        farmer_mirror: Dict[str, Any] = {"updatedAt": sanitized["updatedAt"]}
        key_map = {
            "name": "fullName",
            "mobile": "mobileNumber",
            "farm_area_acres": "farmLandArea",
            "photo_url": "profilePhoto",
            "registration_completed": "profileCompleted",
        }
        for src_key, val in sanitized.items():
            if src_key in key_map:
                farmer_mirror[key_map[src_key]] = val
            elif src_key in {
                "state",
                "district",
                "taluka",
                "village",
                "termsAccepted",
                "privacyAccepted",
                "termsVersion",
                "privacyPolicyVersion",
                "consentStatus",
                "consentAcceptedAt",
            }:
                farmer_mirror[src_key] = val
        if farmer_mirror:
            db.collection("farmers").document(uid).set(farmer_mirror, merge=True)
        updated = get_user_profile(uid)
        return True, None, updated
    except Exception as e:
        logger.exception("Failed to update user profile")
        return False, str(e), None


def get_admin_metrics() -> Dict[str, int]:
    """
    Admin-only: Computes aggregate farmer metrics for the dashboard.
    """
    if is_mock_mode():
        if not _mock_users_store:
            _load_mock_store()
        farmers = [u for u in _mock_users_store.values() if u.get("role") == "farmer"]
        active = sum(1 for f in farmers if f.get("status") == "active")
        disabled = sum(1 for f in farmers if f.get("status") == "disabled")
        return {"total_farmers": len(farmers), "active_farmers": active, "disabled_farmers": disabled}

    try:
        db = get_firestore_client()
        if db is None:
            return {"total_farmers": 0, "active_farmers": 0, "disabled_farmers": 0}

        farmers_ref = db.collection("users").where("role", "==", "farmer")
        docs = list(farmers_ref.stream())
        total = len(docs)
        active = sum(1 for d in docs if (d.to_dict() or {}).get("status") == "active")
        disabled = total - active
        return {"total_farmers": total, "active_farmers": active, "disabled_farmers": disabled}
    except Exception as e:
        logger.exception("Failed to compute admin metrics")
        return {"total_farmers": 0, "active_farmers": 0, "disabled_farmers": 0}
