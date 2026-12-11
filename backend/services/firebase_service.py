import json
import logging
import os
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

import firebase_admin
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
    return bool(os.getenv("PYTEST_CURRENT_TEST"))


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


def init_firebase():
    """
    Initializes the Firebase Admin SDK and Firestore client.
    Supports:
    1. Direct JSON string via FIREBASE_SERVICE_ACCOUNT_JSON (ideal for Render/cloud env vars)
    2. File path via FIREBASE_CREDENTIALS_PATH (local development)
    3. Google Application Default Credentials
    4. Development fallback mode if credentials are not yet added
    """
    global _firebase_app, _firestore_db, _is_mock_mode

    if _firebase_app is not None:
        return _firebase_app, _firestore_db

    try:
        # Check if already initialized by another module
        _firebase_app = firebase_admin.get_app()
        _firestore_db = firestore.client()
        logger.info("Firebase Admin SDK already initialized.")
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
            logger.info("Loaded Firebase credentials from FIREBASE_SERVICE_ACCOUNT_JSON.")
        except Exception as e:
            logger.error(f"Failed to parse FIREBASE_SERVICE_ACCOUNT_JSON: {e}")

    # Option 2: File path
    if cred is None:
        key_path = Path(Config.FIREBASE_CREDENTIALS_PATH)
        if key_path.is_file():
            try:
                cred = credentials.Certificate(str(key_path))
                logger.info(f"Loaded Firebase credentials from file: {key_path}")
            except Exception as e:
                logger.error(f"Failed to load certificate from {key_path}: {e}")

    # Option 3: Standard Google Cloud Application Default Credentials
    if cred is None and os.getenv("GOOGLE_APPLICATION_CREDENTIALS"):
        try:
            cred = credentials.ApplicationDefault()
            logger.info("Using Google Application Default Credentials for Firebase.")
        except Exception as e:
            logger.warning(f"Failed to load ADC: {e}")

    if cred is not None:
        try:
            options = {}
            if Config.FIREBASE_PROJECT_ID:
                options["projectId"] = Config.FIREBASE_PROJECT_ID
            _firebase_app = firebase_admin.initialize_app(cred, options)
            _firestore_db = firestore.client()
            _is_mock_mode = False
            logger.info("Firebase Admin SDK & Firestore successfully connected!")
            return _firebase_app, _firestore_db
        except Exception as e:
            logger.error(f"Firebase initialization failed: {e}")

    # Option 4: Local development fallback mode
    logger.warning(
        "Notice: Firebase service account credentials not found. Running in Development Mock Mode.\n"
        "Place your 'serviceAccountKey.json' in 'backend/' or set FIREBASE_SERVICE_ACCOUNT_JSON in .env "
        "for live Firebase authentication."
    )
    _is_mock_mode = True
    _load_mock_store()
    return None, None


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


def verify_id_token(id_token: str) -> Dict[str, Any]:
    """
    Verifies a Firebase ID token sent from the Flutter client.
    Returns the decoded token claims dictionary.
    Raises ValueError / auth.InvalidIdTokenError on failure.
    """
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


def get_user_profile(uid: str) -> Optional[Dict[str, Any]]:
    """
    Retrieves a user profile from Cloud Firestore: users/{uid}
    """
    if is_mock_mode():
        if not _mock_users_store:
            _load_mock_store()
        return _mock_users_store.get(uid)

    db = get_firestore_client()
    if db is None:
        return None

    doc_ref = db.collection("users").document(uid)
    doc = doc_ref.get()
    if doc.exists:
        return _serialize_user_doc(doc.to_dict() or {})
    return None


def create_farmer_profile(
    uid: str,
    email: str,
    name: str,
    mobile: str,
    village: Optional[str] = None,
    district: Optional[str] = None,
    state: Optional[str] = "Maharashtra",
) -> Dict[str, Any]:
    """
    Creates a new farmer profile in Firestore under users/{uid}.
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
        "district": (district or "").strip(),
        "state": (state or "Maharashtra").strip(),
        "createdAt": firestore.SERVER_TIMESTAMP if not is_mock_mode() else now_iso,
    }

    if is_mock_mode():
        _mock_users_store[uid] = dict(profile)
        _save_mock_store()
        return _mock_users_store[uid]

    db = get_firestore_client()
    if db is not None:
        db.collection("users").document(uid).set(profile)
        # Fetch fresh doc
        return get_user_profile(uid) or _serialize_user_doc(profile)
    return _serialize_user_doc(profile)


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


def update_user_profile(uid: str, updates: Dict[str, Any]) -> Tuple[bool, Optional[str], Optional[Dict[str, Any]]]:
    """
    Updates safe profile fields (name, mobile, village, district, state, photo_url)
    for an existing user in Firestore or local mock store.
    Never modifies role, status, uid, or email.
    """
    allowed_fields = {"name", "mobile", "village", "district", "state", "photo_url"}
    sanitized = {k: v for k, v in updates.items() if k in allowed_fields}
    if not sanitized:
        return False, "No valid profile fields provided.", None

    if is_mock_mode():
        if not _mock_users_store:
            _load_mock_store()
        if uid not in _mock_users_store:
            return False, "User profile not found.", None
        _mock_users_store[uid].update(sanitized)
        _save_mock_store()
        return True, None, dict(_mock_users_store[uid])

    try:
        db = get_firestore_client()
        if db is None:
            return False, "Firestore is not connected.", None
        user_ref = db.collection("users").document(uid)
        doc = user_ref.get()
        if not doc.exists:
            return False, "User profile not found.", None
        user_ref.update(sanitized)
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
