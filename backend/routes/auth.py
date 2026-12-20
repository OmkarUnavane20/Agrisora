import io
import logging
import re
import uuid
from functools import wraps
from typing import Any, Dict, Optional

from flask import Blueprint, current_app, g, jsonify, request
from PIL import Image, ImageOps
from werkzeug.utils import secure_filename

from config import UPLOAD_DIR
from services.firebase_service import (
    create_farmer_profile,
    find_user_by_email,
    get_admin_metrics,
    get_user_profile,
    issue_otp_auth_session,
    list_all_farmers,
    update_farmer_status,
    update_user_profile,
    verify_id_token,
)
from services.otp_service import create_and_send_otp, verify_otp_challenge
from services.legal_service import (
    create_data_deletion_request,
    delete_farmer_account_and_data,
    get_active_policies,
    get_consent_status,
    record_farmer_consent,
    upsert_policy_version,
)
from services.weather_service import reverse_geocode_coordinates

logger = logging.getLogger(__name__)

auth_bp = Blueprint("auth", __name__, url_prefix="/api")
EMAIL_PATTERN = re.compile(r"^[^\s@]+@[^\s@]+\.[^\s@]+$")
MOBILE_PATTERN = re.compile(r"^\+?[0-9]{10,15}$")
OTP_PATTERN = re.compile(r"^[0-9]{6}$")


def _error(message: str, status: int = 400, code: Optional[str] = None, data: Any = None):
    payload: Dict[str, Any] = {"success": False, "data": data, "error": message}
    if code:
        payload["code"] = code
    return jsonify(payload), status


def _parse_farm_area(raw_val: Any) -> Optional[float]:
    if raw_val is None or str(raw_val).strip() == "":
        return None
    try:
        area = float(raw_val)
    except (TypeError, ValueError):
        raise ValueError("Farm land area must be a valid positive number.")
    if area <= 0 or area > 100000:
        raise ValueError("Farm land area must be between 0.01 and 100000 acres.")
    return round(area, 2)


def _success(data: Any = None, status: int = 200, message: Optional[str] = None):
    response = {"success": True, "data": data, "error": None}
    if message:
        response["message"] = message
    return jsonify(response), status


def authenticate_request():
    """
    Extracts Bearer token from the Authorization header,
    verifies it using the Firebase Admin SDK,
    retrieves the user's Firestore profile,
    and enforces account status checks.
    """
    header = request.headers.get("Authorization", "")
    scheme, _, token = header.partition(" ")
    if scheme.lower() != "bearer" or not token.strip():
        return _error("Authentication required. Please provide a valid Firebase ID token.", 401)

    try:
        decoded_token = verify_id_token(token.strip())
    except Exception as e:
        logger.warning(f"Firebase token verification failed: {e}")
        return _error("Invalid or expired session. Please log in again.", 401)

    uid = decoded_token.get("uid")
    if not uid:
        return _error("Malformed authentication token.", 401)

    profile = get_user_profile(uid)
    if profile is None:
        # User is authenticated in Firebase Auth, but Firestore profile document doesn't exist yet
        g.firebase_user = decoded_token
        g.current_user_profile = {
            "uid": uid,
            "email": decoded_token.get("email"),
            "role": decoded_token.get("role", "pending"),
            "status": "pending",
        }
        return None

    # Check account status
    status = profile.get("status", "active")
    if status == "disabled":
        return _error("Your account has been deactivated. Please contact the administrator.", 403)

    g.firebase_user = decoded_token
    g.current_user_profile = profile
    return None


def require_auth(view):
    """Decorator requiring a valid Firebase authenticated user with an active account."""
    @wraps(view)
    def wrapped(*args, **kwargs):
        failure = authenticate_request()
        if failure:
            return failure
        return view(*args, **kwargs)

    return wrapped


def require_role(required_role: str):
    """Decorator ensuring the authenticated user has a specific role ('farmer' or 'admin')."""
    def decorator(view):
        @wraps(view)
        def wrapped(*args, **kwargs):
            failure = authenticate_request()
            if failure:
                return failure
            profile = getattr(g, "current_user_profile", {})
            user_role = profile.get("role")
            if user_role != required_role:
                return _error(f"Access denied. Requires {required_role} privileges.", 403)
            return view(*args, **kwargs)

        return wrapped
    return decorator


def require_admin(view):
    """
    Decorator requiring verified Administrator privileges.
    Checks custom claim 'admin' == True or role == 'admin' in Firestore.
    """
    @wraps(view)
    def wrapped(*args, **kwargs):
        failure = authenticate_request()
        if failure:
            return failure
        fb_user = getattr(g, "firebase_user", {})
        profile = getattr(g, "current_user_profile", {})
        is_admin_claim = fb_user.get("admin") is True
        is_admin_role = profile.get("role") == "admin"

        if not (is_admin_claim or is_admin_role):
            return _error("Access denied. Administrator privileges required.", 403)
        return view(*args, **kwargs)

    return wrapped


# =====================================================================
# Authentication Endpoints
# =====================================================================

@auth_bp.post("/auth/otp/send")
def send_farmer_otp():
    """
    POST /api/auth/otp/send
    Validates farmer email, enforces cooldown and hourly limits, generates a
    6-digit numeric OTP hashed server-side, and sends it via email.
    Does not reveal account existence, role, or status prior to OTP verification.
    """
    raw_json = request.get_json(silent=True)
    if raw_json is not None and not isinstance(raw_json, dict):
        return _error("Invalid request body format.", 400, code="invalid_payload")
    data = raw_json or {}
    email = str(data.get("email") or "").strip().lower()
    lang = str(data.get("lang") or "en").strip().lower()
    if lang not in {"en", "mr", "hi"}:
        lang = "en"

    if not email or len(email) > 254 or not EMAIL_PATTERN.fullmatch(email):
        return _error("Enter a valid email address.", 400, code="invalid_email")

    ok, otp_data, err_msg, status_code, err_code = create_and_send_otp(email, lang=lang)
    if not ok:
        return _error(
            err_msg or "Failed to send OTP.",
            status=status_code,
            code=err_code,
            data=otp_data,
        )

    channel = (otp_data or {}).get("delivery_channel")
    msg = (
        "Dev mode active: email provider not configured in backend/.env. Check Flask console or backend/.dev_otp.log for the 6-digit OTP."
        if channel == "dev_log"
        else "Verification code sent to your email address."
    )
    return _success(
        data=otp_data,
        message=msg,
    )


@auth_bp.post("/auth/otp/verify")
def verify_farmer_otp():
    """
    POST /api/auth/otp/verify
    Verifies the 6-digit OTP and returns a signed session token (plus Firebase custom
    token when Admin SDK is configured) along with registration status.
    """
    raw_json = request.get_json(silent=True)
    if raw_json is not None and not isinstance(raw_json, dict):
        return _error("Invalid request body format.", 400, code="invalid_payload")
    data = raw_json or {}
    email = str(data.get("email") or "").strip().lower()
    otp = re.sub(r"\s+", "", str(data.get("otp") or ""))
    lang = str(data.get("lang") or "en").strip().lower()
    if lang not in {"en", "mr", "hi"}:
        lang = "en"

    if not email or len(email) > 254 or not EMAIL_PATTERN.fullmatch(email):
        return _error("Enter a valid email address.", 400, code="invalid_email")
    if not OTP_PATTERN.fullmatch(otp):
        return _error("Enter a valid 6-digit OTP code.", 400, code="invalid_otp_format")

    ok, err_msg, status_code, err_code = verify_otp_challenge(email, otp, lang=lang)
    if not ok:
        return _error(err_msg or "Invalid or expired OTP.", status=status_code, code=err_code)

    try:
        firebase_custom_token, existing, session_info = issue_otp_auth_session(email)
    except PermissionError as exc:
        return _error(str(exc), 403, code="account_forbidden")
    except ConnectionError as exc:
        return _error(str(exc), 503, code="firebase_unavailable")
    except Exception as exc:
        logger.exception("Failed to issue OTP auth session: %s", type(exc).__name__)
        return _error("Could not start authenticated session. Please try again.", 500)

    is_new_user = existing is None
    registration_completed = bool(existing and existing.get("registration_completed"))
    consent_status = get_consent_status(session_info["uid"], existing)

    return _success(
        data={
            "uid": session_info["uid"],
            "email": email,
            "session_token": session_info["session_token"],
            "firebase_custom_token": firebase_custom_token,
            "expires_in": session_info["expires_in"],
            "is_new_user": is_new_user,
            "registration_completed": registration_completed,
            "consent": consent_status,
            "user": existing,
        },
        message="OTP verified successfully.",
    )


@auth_bp.post("/auth/complete-profile")
@require_auth
def complete_farmer_profile():
    """
    POST /api/auth/complete-profile
    Completes new/incomplete farmer profile after Email OTP verification.
    Prevents duplicate farmer profiles and trusts email & uid solely from token.
    """
    fb_user = getattr(g, "firebase_user", {}) or {}
    uid = fb_user.get("uid")
    verified_email = (fb_user.get("email") or "").strip().lower()
    if not uid or not verified_email:
        return _error("Invalid authenticated session. Please verify OTP again.", 401)

    existing = get_user_profile(uid)
    if existing and existing.get("role") == "admin":
        return _error("Administrator accounts cannot register as farmers.", 403)
    if existing and existing.get("role") == "farmer" and existing.get("registration_completed"):
        return _error("A completed farmer profile for this account already exists.", 409)

    email_owner = find_user_by_email(verified_email)
    if email_owner and email_owner.get("uid") != uid:
        return _error("An account with this verified email already exists.", 409)

    data = request.get_json(silent=True) or {}
    raw_name = str(data.get("name") or data.get("full_name") or "").strip()
    raw_mobile = re.sub(r"[\s\-]", "", str(data.get("mobile") or data.get("mobile_number") or "").strip())
    state = str(data.get("state") or "").strip()[:120]
    district = str(data.get("district") or "").strip()[:120]
    taluka = str(data.get("taluka") or "").strip()[:120]
    village = str(data.get("village") or "").strip()[:120]

    if not raw_name or len(raw_name) < 2 or len(raw_name) > 120:
        return _error("Enter a valid full name between 2 and 120 characters.", 400)
    if not raw_mobile or not MOBILE_PATTERN.fullmatch(raw_mobile):
        return _error("Enter a valid mobile number with 10 to 15 digits.", 400)
    if not state:
        return _error("Select or enter your state.", 400)
    if not district:
        return _error("Select or enter your district.", 400)
    if not taluka:
        return _error("Select or enter your taluka.", 400)
    if not village:
        return _error("Enter your village or town name.", 400)

    try:
        farm_area_acres = _parse_farm_area(data.get("farm_area_acres"))
    except ValueError as exc:
        return _error(str(exc), 400)

    if existing and existing.get("role") == "farmer":
        ok, err, updated = update_user_profile(
            uid,
            {
                "name": raw_name,
                "mobile": raw_mobile,
                "village": village,
                "taluka": taluka,
                "district": district,
                "state": state,
                "farm_area_acres": farm_area_acres,
                "registration_completed": True,
            },
        )
        if not ok:
            return _error(err or "Failed to complete farmer profile.", 400)
        return _success(data={"user": updated}, status=200, message="Farmer profile completed.")

    profile = create_farmer_profile(
        uid=uid,
        email=verified_email,
        name=raw_name,
        mobile=raw_mobile,
        village=village,
        taluka=taluka,
        district=district,
        state=state,
        farm_area_acres=farm_area_acres,
        registration_completed=True,
    )
    return _success(data={"user": profile}, status=201, message="Farmer registration completed.")


@auth_bp.get("/location/reverse")
@require_auth
def reverse_lookup_location():
    """
    GET /api/location/reverse?lat=...&lon=...&lang=en
    Resolves village, taluka, district, and state from GPS coordinates.
    """
    raw_lat = request.args.get("lat")
    raw_lon = request.args.get("lon")
    lang = str(request.args.get("lang") or "en").strip().lower()
    if lang not in {"en", "mr", "hi"}:
        lang = "en"

    try:
        lat = float(raw_lat)
        lon = float(raw_lon)
    except (TypeError, ValueError):
        return _error("Valid 'lat' and 'lon' query coordinates are required.", 400)

    if not (-90.0 <= lat <= 90.0 and -180.0 <= lon <= 180.0):
        return _error("Coordinates are out of valid geographic range.", 400)

    result = reverse_geocode_coordinates(lat, lon, lang=lang)
    return _success(data=result)


@auth_bp.post("/auth/register")
def register_farmer():
    """
    POST /api/auth/register
    Creates a new farmer profile in Firestore after Firebase Authentication.
    Requirements:
    - User has signed up via Firebase Auth on Flutter and obtained an ID token.
    - Token is sent in the Authorization header.
    - Flutter supplies: name, mobile, village, district, state.
    - CRITICAL: Frontend CANNOT choose role. Backend assigns role='farmer', status='active'.
    """
    header = request.headers.get("Authorization", "")
    scheme, _, token = header.partition(" ")
    if scheme.lower() != "bearer" or not token.strip():
        return _error("Firebase authorization token is required to register profile.", 401)

    try:
        decoded_token = verify_id_token(token.strip())
    except Exception as e:
        logger.warning(f"Registration token verification error: {e}")
        return _error("Invalid or expired Firebase token.", 401)

    uid = decoded_token.get("uid")
    token_email = decoded_token.get("email", "").strip().lower()
    if not uid:
        return _error("Invalid token payload.", 401)

    data = request.get_json(silent=True) or {}

    raw_name = data.get("name") or data.get("full_name") or ""
    raw_mobile = data.get("mobile") or data.get("mobile_number") or ""
    raw_email = (data.get("email") or token_email).strip().lower()
    village = data.get("village", "").strip()
    taluka = str(data.get("taluka") or "").strip()
    district = data.get("district", "").strip()
    state = data.get("state", "Maharashtra").strip() or "Maharashtra"
    try:
        farm_area_acres = _parse_farm_area(data.get("farm_area_acres"))
    except ValueError as exc:
        return _error(str(exc), 400)

    name = raw_name.strip()
    mobile = raw_mobile.strip()

    if not name or len(name) < 2 or len(name) > 120:
        return _error("Enter a valid full name between 2 and 120 characters.", 400)
    if not raw_email or not EMAIL_PATTERN.fullmatch(raw_email):
        return _error("Enter a valid email address.", 400)
    if not mobile or not MOBILE_PATTERN.fullmatch(mobile):
        return _error("Enter a valid mobile number with 10 to 15 digits.", 400)

    # Check if profile already exists in Firestore
    existing_profile = get_user_profile(uid)
    if existing_profile and existing_profile.get("role") != "pending":
        return _error("A user profile for this account already exists.", 409)

    # Automatically and strictly assign role as "farmer" and status as "active"
    profile = create_farmer_profile(
        uid=uid,
        email=raw_email,
        name=name,
        mobile=mobile,
        village=village,
        taluka=taluka,
        district=district,
        state=state,
        farm_area_acres=farm_area_acres,
        registration_completed=True,
    )

    return _success(data={"user": profile}, status=201, message="Farmer registration successful.")


@auth_bp.get("/auth/profile")
@require_auth
def get_current_profile():
    """
    GET /api/auth/profile
    Retrieves the currently authenticated user's profile from Firestore.
    Verifies that the account is active.
    """
    profile = getattr(g, "current_user_profile", None)
    if not profile:
        return _error("Profile not found. Please complete registration.", 404)

    consent_status = get_consent_status(profile.get("uid") or "", profile)
    return _success(data={"user": profile, "consent": consent_status})


@auth_bp.patch("/auth/profile")
@require_auth
def update_current_profile():
    """
    PATCH /api/auth/profile
    Allows an authenticated user to update their own safe profile fields
    (name, mobile, village, district, state). Role, status, and uid cannot be changed.
    """
    profile = getattr(g, "current_user_profile", None)
    if not profile or profile.get("role") == "pending":
        return _error("Profile not found. Please complete registration.", 404)

    uid = profile.get("uid")
    data = request.get_json(silent=True) or {}
    updates: Dict[str, Any] = {}

    if "name" in data or "full_name" in data:
        name = str(data.get("name") if "name" in data else data.get("full_name") or "").strip()
        if len(name) < 2 or len(name) > 120:
            return _error("Enter a valid full name between 2 and 120 characters.", 400)
        updates["name"] = name

    if "mobile" in data or "mobile_number" in data:
        mobile = str(data.get("mobile") if "mobile" in data else data.get("mobile_number") or "").strip()
        mobile = re.sub(r"[\s\-]", "", mobile)
        if mobile and not MOBILE_PATTERN.fullmatch(mobile):
            return _error("Enter a valid mobile number with 10 to 15 digits.", 400)
        updates["mobile"] = mobile

    if "village" in data:
        updates["village"] = str(data.get("village") or "").strip()[:120]

    if "taluka" in data:
        updates["taluka"] = str(data.get("taluka") or "").strip()[:120]

    if "district" in data:
        updates["district"] = str(data.get("district") or "").strip()[:120]

    if "state" in data:
        state = str(data.get("state") or "").strip()[:120]
        updates["state"] = state or "Maharashtra"

    if "farm_area_acres" in data:
        try:
            updates["farm_area_acres"] = _parse_farm_area(data.get("farm_area_acres"))
        except ValueError as exc:
            return _error(str(exc), 400)

    if not updates:
        return _error("No valid profile fields provided to update.", 400)

    ok, err, updated = update_user_profile(uid, updates)
    if not ok:
        return _error(err or "Failed to update profile.", 400)

    return _success(data={"user": updated}, message="Profile updated successfully.")


@auth_bp.post("/auth/profile/photo")
@require_auth
def upload_profile_photo():
    """
    POST /api/auth/profile/photo
    Uploads and validates a JPG/PNG profile avatar image and saves photo_url on the user profile.
    """
    profile = getattr(g, "current_user_profile", None)
    if not profile or profile.get("role") == "pending":
        return _error("Profile not found. Please complete registration.", 404)

    if "image" not in request.files:
        return _error("No image file provided.", 400)
    file = request.files["image"]
    if not file.filename:
        return _error("No image file provided.", 400)

    ext = file.filename.rsplit(".", 1)[-1].lower() if "." in file.filename else ""
    if ext not in {"jpg", "jpeg", "png"}:
        return _error("Only JPG and PNG image formats are supported.", 400)

    raw_bytes = file.read()
    if not raw_bytes:
        return _error("Uploaded image file is empty.", 400)

    try:
        pil_img = Image.open(io.BytesIO(raw_bytes))
        pil_img = ImageOps.exif_transpose(pil_img).convert("RGB")
        pil_img.thumbnail((512, 512))
    except Exception:
        return _error("Invalid image file. Please select a valid JPG or PNG photo.", 400)

    UPLOAD_DIR.mkdir(parents=True, exist_ok=True)
    safe_name = secure_filename(file.filename) or f"avatar.{ext}"
    filename = f"avatar_{profile['uid']}_{uuid.uuid4().hex[:12]}_{safe_name}"
    if not filename.lower().endswith((".jpg", ".jpeg", ".png")):
        filename = f"{filename}.jpg"
    target = UPLOAD_DIR / filename
    pil_img.save(str(target), format="JPEG" if ext in {"jpg", "jpeg"} else "PNG", quality=88)

    photo_url = f"/uploads/{filename}"
    ok, err, updated = update_user_profile(profile["uid"], {"photo_url": photo_url})
    if not ok:
        return _error(err or "Failed to save profile photo.", 400)

    return _success(data={"user": updated, "photo_url": photo_url}, message="Profile photo updated.")


# =====================================================================
# Legal Policies, Mandatory Consent & Account Deletion Endpoints
# =====================================================================


@auth_bp.get("/legal/policies")
def list_legal_policies():
    """
    GET /api/legal/policies
    Returns active legal policy documents and required versions.
    """
    return _success(data=get_active_policies())


@auth_bp.post("/admin/legal/policies")
@require_admin
def publish_legal_policy():
    """
    POST /api/admin/legal/policies
    Admin-only: Publishes or updates a policy version, triggering renewed consent
    if terms_and_conditions or privacy_policy version changes.
    """
    data = request.get_json(silent=True) or {}
    policy_id = str(data.get("policyId") or "").strip()
    version = str(data.get("version") or "").strip()
    title = str(data.get("title") or "").strip() or None
    content = str(data.get("content") or "").strip() or None
    effective_date = str(data.get("effectiveDate") or "").strip() or None
    is_active = bool(data.get("isActive", True))

    if not policy_id or not version:
        return _error("'policyId' and 'version' are required.", 400)
    try:
        updated = upsert_policy_version(
            policy_id=policy_id,
            version=version,
            title=title,
            content=content,
            effective_date=effective_date,
            is_active=is_active,
        )
    except ValueError as exc:
        return _error(str(exc), 400)
    return _success(data={"policy": updated}, message="Policy version updated.")


@auth_bp.get("/legal/consent/status")
@require_auth
def fetch_consent_status():
    """
    GET /api/legal/consent/status
    Returns farmer's consent validity against currently active policy versions.
    """
    fb_user = getattr(g, "firebase_user", {}) or {}
    profile = getattr(g, "current_user_profile", None)
    uid = fb_user.get("uid") or (profile or {}).get("uid") or ""
    return _success(data=get_consent_status(uid, profile))


@auth_bp.post("/legal/consent")
@require_auth
def submit_farmer_consent():
    """
    POST /api/legal/consent
    Appends an immutable consent record for Terms & Conditions and Privacy Policy.
    Never overwrites prior consent history when policy versions change.
    """
    fb_user = getattr(g, "firebase_user", {}) or {}
    profile = getattr(g, "current_user_profile", None) or {}
    uid = fb_user.get("uid") or profile.get("uid")
    if not uid:
        return _error("Authenticated user ID required.", 401)
    if profile.get("role") == "admin":
        return _error("Farmer legal consent is only applicable to farmer accounts.", 403)
    if not profile or profile.get("role") == "pending" or not profile.get("registration_completed"):
        return _error("Please complete your farmer profile before accepting legal consent.", 400)

    data = request.get_json(silent=True) or {}
    terms_accepted = data.get("termsAccepted") is True
    privacy_accepted = data.get("privacyAccepted") is True
    terms_version = data.get("termsVersion")
    privacy_version = data.get("privacyPolicyVersion")

    try:
        consent = record_farmer_consent(
            uid=uid,
            terms_accepted=terms_accepted,
            privacy_accepted=privacy_accepted,
            terms_version=str(terms_version) if terms_version else None,
            privacy_version=str(privacy_version) if privacy_version else None,
        )
    except ValueError as exc:
        return _error(str(exc), 400, code="consent_invalid")

    updated_profile = get_user_profile(uid)
    consent_status = get_consent_status(uid, updated_profile)
    return _success(
        data={"consent": consent, "consentStatus": consent_status, "user": updated_profile},
        status=201,
        message="Consent recorded.",
    )


@auth_bp.post("/auth/data-deletion-request")
@require_auth
def submit_data_deletion_request():
    """
    POST /api/auth/data-deletion-request
    Logs a DPDP Act data erasure request without immediately destroying the account.
    """
    fb_user = getattr(g, "firebase_user", {}) or {}
    profile = getattr(g, "current_user_profile", None) or {}
    uid = fb_user.get("uid") or profile.get("uid")
    if not uid:
        return _error("Authenticated session required.", 401)

    data = request.get_json(silent=True) or {}
    reason = str(data.get("reason") or "")
    req_record = create_data_deletion_request(uid=uid, reason=reason)
    return _success(
        data={"request": req_record},
        status=201,
        message="Data deletion request submitted.",
    )


@auth_bp.post("/auth/account/delete/send-otp")
@require_auth
def send_account_deletion_otp():
    """
    POST /api/auth/account/delete/send-otp
    Sends a fresh 6-digit OTP to the farmer's verified email for deletion reauthentication.
    """
    fb_user = getattr(g, "firebase_user", {}) or {}
    profile = getattr(g, "current_user_profile", None) or {}
    if profile.get("role") == "admin":
        return _error("Administrator accounts cannot be self-deleted here.", 403)

    verified_email = (profile.get("email") or fb_user.get("email") or "").strip().lower()
    if not verified_email:
        return _error("Verified email address not found for account.", 400)

    data = request.get_json(silent=True) or {}
    lang = str(data.get("lang") or "en").strip().lower()
    if lang not in {"en", "mr", "hi"}:
        lang = "en"

    ok, otp_data, err_msg, status_code, err_code = create_and_send_otp(verified_email, lang=lang)
    if not ok:
        return _error(err_msg or "Failed to send verification OTP.", status=status_code, code=err_code, data=otp_data)
    return _success(data=otp_data, message="Reauthentication OTP sent to your verified email.")


@auth_bp.post("/auth/account/delete")
@require_auth
def delete_farmer_account():
    """
    POST /api/auth/account/delete
    Requires fresh 6-digit Email OTP reauthentication, then permanently deletes personal
    data and farmer records across backend DB, local uploads, Firestore, and Firebase Auth.
    """
    fb_user = getattr(g, "firebase_user", {}) or {}
    profile = getattr(g, "current_user_profile", None) or {}
    uid = fb_user.get("uid") or profile.get("uid")
    verified_email = (profile.get("email") or fb_user.get("email") or "").strip().lower()

    if not uid or not verified_email:
        return _error("Valid authenticated session required.", 401)
    if profile.get("role") == "admin":
        return _error("Administrator accounts cannot be deleted via farmer account deletion.", 403)

    data = request.get_json(silent=True) or {}
    otp = re.sub(r"\s+", "", str(data.get("otp") or ""))
    lang = str(data.get("lang") or "en").strip().lower()
    if lang not in {"en", "mr", "hi"}:
        lang = "en"

    if not OTP_PATTERN.fullmatch(otp):
        return _error("Enter the 6-digit verification OTP sent to your email.", 400, code="invalid_otp_format")

    ok, err_msg, status_code, err_code = verify_otp_challenge(verified_email, otp, lang=lang)
    if not ok:
        return _error(err_msg or "Invalid or expired OTP.", status=status_code, code=err_code)

    receipt = delete_farmer_account_and_data(
        uid=uid,
        email=verified_email,
        photo_url=profile.get("photo_url"),
    )
    return _success(data={"deletion": receipt}, message="Your account and personal data have been deleted.")


@auth_bp.get("/auth/admin/verify")
@require_admin
def verify_admin_status():
    """
    GET /api/auth/admin/verify
    Verifies that the caller is an active administrator.
    Validates Firebase custom claims and Firestore admin document.
    """
    profile = getattr(g, "current_user_profile", {})
    return _success(
        data={
            "admin": True,
            "uid": profile.get("uid"),
            "email": profile.get("email"),
            "name": profile.get("name", "Administrator"),
            "status": profile.get("status", "active"),
        },
        message="Admin credentials verified successfully.",
    )


# =====================================================================
# Administrator Management Endpoints
# =====================================================================

@auth_bp.patch("/admin/farmers/<uid>/status")
@require_admin
def change_farmer_status(uid: str):
    """
    PATCH /api/admin/farmers/<uid>/status
    Admin-only: updates a farmer's account status ('active' or 'disabled').
    """
    data = request.get_json(silent=True) or {}
    new_status = str(data.get("status", "")).strip().lower()

    if new_status not in ["active", "disabled"]:
        return _error("Status must be either 'active' or 'disabled'.", 400)

    success, error_msg = update_farmer_status(uid, new_status)
    if not success:
        return _error(error_msg or "Failed to update farmer status.", 400)

    updated_profile = get_user_profile(uid)
    return _success(
        data={"user": updated_profile},
        message=f"Farmer account status updated to '{new_status}' successfully.",
    )


@auth_bp.get("/admin/farmers")
@require_admin
def get_all_farmers():
    """
    GET /api/admin/farmers
    Admin-only: Lists all registered farmers.
    """
    raw_limit = request.args.get("limit", "100")
    try:
        limit = max(1, min(int(raw_limit), 500))
    except (TypeError, ValueError):
        return _error("Query parameter 'limit' must be an integer.", 400)
    farmers = list_all_farmers(limit=limit)
    return _success(data={"farmers": farmers, "count": len(farmers)})


@auth_bp.get("/admin/metrics")
@require_admin
def get_system_metrics():
    """
    GET /api/admin/metrics
    Admin-only: Returns user statistics (total, active, disabled).
    """
    metrics = get_admin_metrics()
    return _success(data=metrics)
