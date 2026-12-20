"""Legal policy versioning, append-only consent management, and DPDP-compliant account deletion."""

from __future__ import annotations

import hashlib
import logging
import uuid
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional, Tuple

from sqlalchemy.exc import SQLAlchemyError

from config import UPLOAD_DIR
from database import (
    AppNotification,
    ChatHistory,
    CropHistory,
    DataDeletionRequest,
    DiseaseHistory,
    EmailOTPChallenge,
    FarmExpense,
    FarmerConsent,
    LegalPolicy,
    MarketplaceProduct,
    SavedCrop,
    User,
    WateringSchedule,
    db,
)
from services.firebase_service import (
    _mock_users_store,
    _save_mock_store,
    get_firestore_client,
    is_mock_mode,
    update_user_profile,
)

logger = logging.getLogger(__name__)

GRIEVANCE_EMAIL = "omkarunavane18plus@gmail.com"
DEFAULT_TERMS_VERSION = "1.0"
DEFAULT_PRIVACY_VERSION = "1.0"
DEFAULT_AI_DISCLAIMER_VERSION = "1.0"
DEFAULT_GUIDELINES_VERSION = "1.0"
DEFAULT_EFFECTIVE_DATE = "2026-12-19"

POLICY_DEFAULTS: Dict[str, Dict[str, Any]] = {
    "terms_and_conditions": {
        "version": DEFAULT_TERMS_VERSION,
        "effectiveDate": DEFAULT_EFFECTIVE_DATE,
        "titles": {
            "en": "Terms & Conditions",
            "mr": "अटी व शर्ती",
            "hi": "नियम और शर्तें",
        },
        "content_en": (
            "1. Introduction and Acceptance\n"
            "Welcome to AgriSora. By creating a farmer account or using the AgriSora mobile application, "
            "you agree to comply with these Terms & Conditions and all applicable laws of India.\n\n"
            "2. Eligibility\n"
            "You must be at least 18 years old or legally authorized to act on behalf of an agricultural "
            "household or farm operation to use AgriSora.\n\n"
            "3. Account Registration and Security\n"
            "Farmer authentication uses passwordless email verification via a time-limited 6-digit One-Time "
            "Password (OTP). You must provide accurate registration details and keep access to your email "
            "account and verification codes confidential.\n\n"
            "4. Application Usage Rules\n"
            "AgriSora provides AI crop disease detection, crop recommendations, local weather updates, "
            "smart irrigation planning, mandi price trends, expense tracking, and a farmer produce marketplace "
            "strictly for lawful agricultural purposes.\n\n"
            "5. Farmer Responsibilities\n"
            "You are responsible for keeping your profile accurate, verifying field conditions before applying "
            "fertilizers, pesticides, or irrigation, and complying with all state and local agricultural laws.\n\n"
            "6. Prohibited Activities\n"
            "You must not automate scraping or abuse OTP endpoints, upload non-plant or harmful images, post "
            "fraudulent marketplace listings, impersonate another farmer or administrator, or attempt unauthorized "
            "access to other users' data.\n\n"
            "7. AI-Based Service Limitations\n"
            "All AI disease diagnostics, crop suitability scores, market forecasts, and chatbot suggestions are "
            "decision-support aids only. Always verify critical farming decisions with a qualified agronomist or "
            "Krishi Vigyan Kendra (KVK).\n\n"
            "8. Marketplace Usage Conditions\n"
            "Farmers listing produce in the AgriSora Marketplace must state genuine quantities, prices, and quality. "
            "AgriSora facilitates discovery and contact only and is not a party to off-platform commercial transactions.\n\n"
            "9. Intellectual Property\n"
            "The AgriSora name, logo, software architecture, localized interfaces, and curated advisory content "
            "remain the intellectual property of the AgriSora project.\n\n"
            "10. Account Suspension and Termination\n"
            "Administrators may suspend or deactivate accounts that violate these Terms, submit fraudulent listings, "
            "or compromise platform security. You may request account deletion at any time in Settings.\n\n"
            "11. Limitation of Liability\n"
            "To the fullest extent permitted by law, AgriSora and its developers are not liable for crop loss, "
            "weather impacts, market fluctuations, or indirect damages arising from reliance on app outputs.\n\n"
            "12. Modifications to Terms\n"
            "When mandatory legal terms or privacy terms are materially updated, AgriSora will increment the policy "
            "version and request your renewed explicit consent before continued use.\n\n"
            f"13. Contact Information\nFor support or legal inquiries, contact: {GRIEVANCE_EMAIL}"
        ),
    },
    "privacy_policy": {
        "version": DEFAULT_PRIVACY_VERSION,
        "effectiveDate": DEFAULT_EFFECTIVE_DATE,
        "titles": {
            "en": "Privacy Policy",
            "mr": "गोपनीयता धोरण",
            "hi": "गोपनीयता नीति",
        },
        "content_en": (
            "1. Commitment & Legal Alignment (DPDP Act, India)\n"
            "AgriSora processes personal data in accordance with the Digital Personal Data Protection Act, 2023 "
            "(DPDP Act) and applicable Indian rules.\n\n"
            "2. Personal Information We Collect\n"
            "- Identity & Contact Data: Full name, verified email address, mobile number.\n"
            "- Farm & Location Data: State, district, taluka, village, optional farm land area (acres), optional profile photo.\n"
            "- Device & Telemetry Permissions: Optional GPS coordinates (when you tap Detect Location for profile or "
            "hyperlocal weather) and optional camera/gallery access (when you upload crop leaf photos or profile photos).\n"
            "- Activity & Farm Logs: Saved crops, irrigation schedules, farm expenses, marketplace listings, AI chat "
            "prompts, and disease scan results.\n\n"
            "3. Authentication, Storage & Security\n"
            "AgriSora uses Firebase Authentication, Cloud Firestore (project AgroSmart), and our Flask backend "
            "database. OTP codes are hashed server-side using salted PBKDF2-SHA256 and never stored in plaintext. "
            "Consent records are stored immutably with timestamps and versions.\n\n"
            "4. Third-Party Services & Actual Data Sharing\n"
            "Because real-time features rely on external service providers, specific data is shared solely to deliver "
            "those requested features:\n"
            "- Google Firebase (Authentication & Cloud Firestore) for identity and profile/consent storage.\n"
            "- Transactional Email Service (SMTP / Resend) to deliver 6-digit OTP verification emails.\n"
            "- Google Gemini API to generate responses when you submit questions in AI Agri Mitra.\n"
            "- Weather & Geocoding Providers (Open-Meteo, OpenWeatherMap, OpenStreetMap Nominatim) receive your "
            "GPS coordinates when fetching local weather or reverse-geocoding village/taluka names.\n"
            "AgriSora does NOT sell farmer personal data to advertisers or third-party data brokers.\n\n"
            "5. Data Retention\n"
            "Personal profile and farm records are retained while your account remains active. Upon verified account "
            "deletion, personal identifiers and farm records are erased or anonymized, except minimal non-PII security "
            "or compliance audit records permitted under applicable law.\n\n"
            "6. Account Deletion & Your DPDP Rights\n"
            "You have the right to review and update your profile, submit a formal Data Deletion Request, or permanently "
            "delete your account (verified via fresh Email OTP) directly inside Farmer Settings.\n\n"
            f"7. Grievance Officer & Contact\nFor privacy grievances or data access requests, write to: {GRIEVANCE_EMAIL}"
        ),
    },
    "ai_disclaimer": {
        "version": DEFAULT_AI_DISCLAIMER_VERSION,
        "effectiveDate": DEFAULT_EFFECTIVE_DATE,
        "titles": {
            "en": "AI Disclaimer",
            "mr": "AI अस्वीकरण (Disclaimer)",
            "hi": "AI अस्वीकरण (Disclaimer)",
        },
        "content_en": (
            "1. AI-Assisted Disease Identification\n"
            "Leaf image diagnostics depend on lighting, focus, camera angle, and crop stage. Models may misclassify "
            "symptoms or miss early infections.\n\n"
            "2. Crop Recommendations\n"
            "Soil NPK, pH, and rainfall recommendations are statistical decision-support suggestions, not guaranteed "
            "agronomic prescriptions.\n\n"
            "3. Weather Forecasts\n"
            "Hyperlocal weather and rainfall probabilities are sourced from meteorological APIs and can change rapidly.\n\n"
            "4. Market Price Predictions\n"
            "Mandi forecasts estimate historical trends and cannot predict sudden policy shifts or auction shocks.\n\n"
            "5. Professional Advice & No Guarantee\n"
            "Consult your local Krishi Vigyan Kendra (KVK) or certified agronomist before applying chemical pesticides "
            "or major investments. AgriSora does not guarantee yield, profit, or treatment outcomes."
        ),
    },
    "farmer_guidelines": {
        "version": DEFAULT_GUIDELINES_VERSION,
        "effectiveDate": DEFAULT_EFFECTIVE_DATE,
        "titles": {
            "en": "Farmer Usage Guidelines",
            "mr": "शेतकरी वापर मार्गदर्शक तत्त्वे",
            "hi": "किसान उपयोग दिशानिर्देश",
        },
        "content_en": (
            "1. Accurate Registration Details\n"
            "Provide your real name, valid contact details, and accurate village/taluka so weather and mandi insights match your region.\n\n"
            "2. Genuine Crop Images\n"
            "Capture clear, well-lit photos of actual crop leaves rather than screenshots or unrelated objects.\n\n"
            "3. Responsible AI Usage\n"
            "Do not spam AI Agri Mitra or submit automated bulk queries.\n\n"
            "4. Safe & Respectful Content\n"
            "Do not upload offensive, harmful, illegal, or misleading photos, chat messages, or produce descriptions.\n\n"
            "5. Account Security\n"
            "Never share your 6-digit Email OTP verification codes with anyone.\n\n"
            "6. Honest Marketplace Conduct\n"
            "List only genuine agricultural produce with accurate quantities, pricing, and availability status."
        ),
    },
}


def ensure_default_policies_seeded() -> None:
    """Seeds default legal policy documents if missing without overwriting admin-bumped versions."""
    now = datetime.now(timezone.utc)
    changed = False
    for pid, meta in POLICY_DEFAULTS.items():
        existing = LegalPolicy.query.filter_by(id=pid).first()
        if existing is None:
            policy = LegalPolicy(
                id=pid,
                title=meta["titles"]["en"],
                content=meta["content_en"],
                version=meta["version"],
                effective_date=meta["effectiveDate"],
                is_active=True,
                updated_at=now,
            )
            db.session.add(policy)
            changed = True
    if changed:
        db.session.commit()


def _load_firestore_policies() -> Dict[str, Dict[str, Any]]:
    if is_mock_mode():
        return {}
    db_fs = get_firestore_client()
    if db_fs is None:
        return {}
    result: Dict[str, Dict[str, Any]] = {}
    try:
        for doc in db_fs.collection("legalPolicies").stream():
            data = doc.to_dict() or {}
            if data.get("isActive", True):
                result[doc.id] = {
                    "policyId": doc.id,
                    "title": data.get("title") or doc.id,
                    "content": data.get("content") or "",
                    "version": str(data.get("version") or "1.0"),
                    "effectiveDate": str(data.get("effectiveDate") or DEFAULT_EFFECTIVE_DATE),
                    "isActive": bool(data.get("isActive", True)),
                    "updatedAt": str(data.get("updatedAt") or ""),
                }
    except Exception as exc:
        logger.warning("Could not read Firestore legalPolicies: %s", exc)
    return result


def get_active_policies() -> Dict[str, Any]:
    """Returns active legal policies and active version summary across SQLite and Firestore."""
    sql_policies: Dict[str, Dict[str, Any]] = {}
    try:
        ensure_default_policies_seeded()
        sql_policies = {p.id: p.to_dict() for p in LegalPolicy.query.filter_by(is_active=True).all()}
    except SQLAlchemyError as exc:
        logger.warning("Local policy DB unavailable; using Firestore/default policies: %s", type(exc).__name__)
    fs_policies = _load_firestore_policies()

    merged: Dict[str, Dict[str, Any]] = {}
    for pid in POLICY_DEFAULTS:
        merged[pid] = fs_policies.get(pid) or sql_policies.get(pid) or {
            "policyId": pid,
            "title": POLICY_DEFAULTS[pid]["titles"]["en"],
            "content": POLICY_DEFAULTS[pid]["content_en"],
            "version": POLICY_DEFAULTS[pid]["version"],
            "effectiveDate": POLICY_DEFAULTS[pid]["effectiveDate"],
            "isActive": True,
        }

    return {
        "termsVersion": merged["terms_and_conditions"]["version"],
        "privacyPolicyVersion": merged["privacy_policy"]["version"],
        "aiDisclaimerVersion": merged["ai_disclaimer"]["version"],
        "farmerGuidelinesVersion": merged["farmer_guidelines"]["version"],
        "grievanceEmail": GRIEVANCE_EMAIL,
        "policies": list(merged.values()),
    }


def upsert_policy_version(
    policy_id: str,
    version: str,
    title: Optional[str] = None,
    content: Optional[str] = None,
    effective_date: Optional[str] = None,
    is_active: bool = True,
) -> Dict[str, Any]:
    """Admin-only helper to publish an updated legal policy version in SQLite and Firestore."""
    if policy_id not in POLICY_DEFAULTS:
        raise ValueError("Unsupported policyId.")
    ensure_default_policies_seeded()

    now = datetime.now(timezone.utc)
    policy = LegalPolicy.query.filter_by(id=policy_id).first()
    eff_date = (effective_date or now.date().isoformat()).strip()
    if policy is None:
        policy = LegalPolicy(
            id=policy_id,
            title=title or POLICY_DEFAULTS[policy_id]["titles"]["en"],
            content=content or POLICY_DEFAULTS[policy_id]["content_en"],
            version=version.strip(),
            effective_date=eff_date,
            is_active=is_active,
            updated_at=now,
        )
        db.session.add(policy)
    else:
        if title:
            policy.title = title.strip()
        if content:
            policy.content = content.strip()
        policy.version = version.strip()
        policy.effective_date = eff_date
        policy.is_active = is_active
        policy.updated_at = now
    db.session.commit()

    payload = policy.to_dict()
    if not is_mock_mode():
        db_fs = get_firestore_client()
        if db_fs is not None:
            try:
                db_fs.collection("legalPolicies").document(policy_id).set(payload, merge=True)
            except Exception as exc:
                logger.warning("Failed syncing policy %s to Firestore: %s", policy_id, exc)
    return payload


def get_latest_consent(uid: str) -> Optional[Dict[str, Any]]:
    try:
        record = (
            FarmerConsent.query.filter_by(user_id=uid)
            .order_by(FarmerConsent.id.desc())
            .first()
        )
        if record:
            return record.to_dict()
    except SQLAlchemyError as exc:
        logger.warning("Consent DB query unavailable for %s: %s", uid, type(exc).__name__)

    if not is_mock_mode():
        db_fs = get_firestore_client()
        if db_fs is not None:
            try:
                docs = list(db_fs.collection("farmers").document(uid).collection("consents").stream())
                if not docs:
                    docs = list(db_fs.collection("users").document(uid).collection("consents").stream())
                if docs:
                    dicts = [d.to_dict() or {} for d in docs]
                    dicts.sort(key=lambda d: str(d.get("acceptedAt") or ""), reverse=True)
                    return dicts[0]
            except Exception as exc:
                logger.warning("Firestore consent lookup failed for %s: %s", uid, exc)
    return None


def get_consent_status(uid: str, profile: Optional[Dict[str, Any]] = None) -> Dict[str, Any]:
    active = get_active_policies()
    req_terms = active["termsVersion"]
    req_privacy = active["privacyPolicyVersion"]

    latest = get_latest_consent(uid)
    terms_accepted = bool(latest.get("termsAccepted")) if latest else bool(profile and profile.get("termsAccepted"))
    privacy_accepted = bool(latest.get("privacyAccepted")) if latest else bool(profile and profile.get("privacyAccepted"))
    accepted_terms_ver = (
        latest.get("termsVersion") if latest else (profile.get("termsVersion") if profile else None)
    )
    accepted_privacy_ver = (
        latest.get("privacyPolicyVersion") if latest else (profile.get("privacyPolicyVersion") if profile else None)
    )

    valid = (
        terms_accepted
        and privacy_accepted
        and accepted_terms_ver == req_terms
        and accepted_privacy_ver == req_privacy
    )

    try:
        history = [
            row.to_dict()
            for row in FarmerConsent.query.filter_by(user_id=uid)
            .order_by(FarmerConsent.id.desc())
            .limit(20)
            .all()
        ]
    except SQLAlchemyError:
        history = []

    return {
        "hasValidConsent": bool(valid),
        "needsRenewal": bool((terms_accepted or privacy_accepted) and not valid),
        "requiredTermsVersion": req_terms,
        "requiredPrivacyPolicyVersion": req_privacy,
        "acceptedTermsVersion": accepted_terms_ver,
        "acceptedPrivacyPolicyVersion": accepted_privacy_ver,
        "latestConsent": latest,
        "history": history,
    }


def record_farmer_consent(
    uid: str,
    terms_accepted: bool,
    privacy_accepted: bool,
    terms_version: Optional[str] = None,
    privacy_version: Optional[str] = None,
) -> Dict[str, Any]:
    """
    Appends a new immutable consent acceptance record in SQLite and Firestore
    (farmers/{uid}/consents/{consentId} + users/{uid}/consents/{consentId})
    and updates summary consent status on users/{uid}. Never overwrites history.
    """
    if not (terms_accepted and privacy_accepted):
        raise ValueError("Both Terms & Conditions and Privacy Policy must be explicitly accepted.")

    active = get_active_policies()
    eff_terms = (terms_version or active["termsVersion"]).strip()
    eff_privacy = (privacy_version or active["privacyPolicyVersion"]).strip()
    if eff_terms != active["termsVersion"] or eff_privacy != active["privacyPolicyVersion"]:
        raise ValueError("Submitted policy versions are outdated. Please review the latest policies.")

    now = datetime.now(timezone.utc)
    now_iso = now.isoformat()
    consent_id = f"consent_{uuid.uuid4().hex[:16]}"

    record = FarmerConsent(
        consent_id=consent_id,
        user_id=uid,
        terms_version=eff_terms,
        privacy_policy_version=eff_privacy,
        terms_accepted=True,
        privacy_accepted=True,
        consent_status="accepted",
        accepted_at=now,
    )
    db.session.add(record)
    db.session.commit()

    fs_consent = {
        "consentId": consent_id,
        "uid": uid,
        "termsVersion": eff_terms,
        "privacyPolicyVersion": eff_privacy,
        "termsAccepted": True,
        "privacyAccepted": True,
        "consentStatus": "accepted",
        "acceptedAt": now_iso,
    }

    summary_updates = {
        "termsAccepted": True,
        "privacyAccepted": True,
        "termsVersion": eff_terms,
        "privacyPolicyVersion": eff_privacy,
        "consentStatus": "accepted",
        "consentAcceptedAt": now_iso,
        "updatedAt": now_iso,
    }
    update_user_profile(uid, summary_updates, include_consent_fields=True)

    if not is_mock_mode():
        db_fs = get_firestore_client()
        if db_fs is not None:
            try:
                db_fs.collection("consents").document(consent_id).set(fs_consent)
                db_fs.collection("users").document(uid).collection("consents").document(consent_id).set(fs_consent)
                db_fs.collection("farmers").document(uid).collection("consents").document(consent_id).set(fs_consent)
            except Exception as exc:
                logger.warning("Failed storing Firestore consent record for %s: %s", uid, exc)

    return record.to_dict()


def create_data_deletion_request(uid: str, reason: str = "") -> Dict[str, Any]:
    """Logs a DPDP data deletion request for the authenticated farmer."""
    uid_hash = hashlib.sha256(uid.encode("utf-8")).hexdigest()
    now = datetime.now(timezone.utc)
    request_id = f"delreq_{uuid.uuid4().hex[:14]}"
    req = DataDeletionRequest(
        request_id=request_id,
        user_id_hash=uid_hash,
        reason=(reason or "").strip()[:500],
        request_type="erasure_request",
        status="pending",
        requested_at=now,
    )
    db.session.add(req)
    db.session.commit()

    payload = req.to_dict()
    if not is_mock_mode():
        db_fs = get_firestore_client()
        if db_fs is not None:
            try:
                db_fs.collection("dataDeletionRequests").document(request_id).set({
                    **payload,
                    "uid": uid,
                })
            except Exception as exc:
                logger.warning("Failed storing Firestore deletion request: %s", exc)
    return payload


def delete_farmer_account_and_data(uid: str, email: str, photo_url: Optional[str] = None) -> Dict[str, Any]:
    """
    Permanently deletes personal data and farmer records across SQLite, local uploads,
    Firestore, and Firebase Auth while recording an anonymized erasure audit entry.
    """
    clean_email = (email or "").strip().lower()

    # 1. Remove local uploaded files linked to this user's records/avatar
    candidate_files: List[str] = []
    if photo_url and photo_url.startswith("/uploads/"):
        candidate_files.append(photo_url.replace("/uploads/", "", 1))
    for dh in DiseaseHistory.query.filter_by(user_id=uid).all():
        if dh.image_filename:
            candidate_files.append(dh.image_filename)
    for mp in MarketplaceProduct.query.filter_by(farmer_uid=uid).all():
        if mp.image_filename:
            candidate_files.append(mp.image_filename)

    for fname in candidate_files:
        try:
            target = (UPLOAD_DIR / fname).resolve()
            if str(target).startswith(str(UPLOAD_DIR.resolve())) and target.is_file():
                target.unlink()
        except Exception as exc:
            logger.debug("Could not unlink upload %s: %s", fname, exc)

    # 2. Delete farmer-owned personal rows in SQLite
    DiseaseHistory.query.filter_by(user_id=uid).delete(synchronize_session=False)
    CropHistory.query.filter_by(user_id=uid).delete(synchronize_session=False)
    ChatHistory.query.filter_by(user_id=uid).delete(synchronize_session=False)
    SavedCrop.query.filter_by(user_id=uid).delete(synchronize_session=False)
    WateringSchedule.query.filter_by(user_id=uid).delete(synchronize_session=False)
    FarmExpense.query.filter_by(user_id=uid).delete(synchronize_session=False)
    MarketplaceProduct.query.filter_by(farmer_uid=uid).delete(synchronize_session=False)
    AppNotification.query.filter_by(user_id=uid).delete(synchronize_session=False)
    if clean_email:
        EmailOTPChallenge.query.filter_by(email=clean_email).delete(synchronize_session=False)
        User.query.filter_by(email=clean_email).delete(synchronize_session=False)
    User.query.filter_by(id=uid).delete(synchronize_session=False)
    # Remove direct UID from consent records or retain non-PII anonymized consent audit
    uid_hash = hashlib.sha256(uid.encode("utf-8")).hexdigest()
    FarmerConsent.query.filter_by(user_id=uid).update({"user_id": f"deleted_{uid_hash[:24]}"}, synchronize_session=False)

    # 3. Record non-PII deletion audit receipt
    now = datetime.now(timezone.utc)
    deletion_receipt = DataDeletionRequest(
        request_id=f"deleted_{uuid.uuid4().hex[:14]}",
        user_id_hash=uid_hash,
        reason="User-initiated account deletion via OTP reauthentication",
        request_type="account_deletion",
        status="completed",
        requested_at=now,
        processed_at=now,
    )
    db.session.add(deletion_receipt)
    db.session.commit()

    # 4. Delete from mock store or live Firebase Auth + Firestore (idempotent, audit-preserving)
    if is_mock_mode():
        _mock_users_store.pop(uid, None)
        _save_mock_store()
    else:
        req_id = deletion_receipt.request_id
        anonymized_uid = f"deleted_{uid_hash[:24]}"
        db_fs = get_firestore_client()
        if db_fs is not None:
            try:
                db_fs.collection("dataDeletionRequests").document(req_id).set({
                    "requestId": req_id,
                    "uidHash": uid_hash,
                    "requestType": "account_deletion",
                    "status": "in_progress",
                    "requestedAt": now.isoformat(),
                })
            except Exception as exc:
                logger.warning("Failed creating Firestore deletion request %s: %s", req_id, exc)

            # Anonymize top-level consents per legal retention requirements (preserve version/timestamp without PII)
            try:
                for cdoc in db_fs.collection("consents").where("uid", "==", uid).stream():
                    cdoc.reference.set({"uid": anonymized_uid, "accountDeleted": True}, merge=True)
            except Exception as exc:
                logger.warning("Failed anonymizing top-level consents for %s: %s", uid, exc)

            for col in ("users", "farmers"):
                try:
                    sub_consents = list(db_fs.collection(col).document(uid).collection("consents").stream())
                    for cdoc in sub_consents:
                        cdoc.reference.delete()
                    db_fs.collection(col).document(uid).delete()
                except Exception as exc:
                    logger.warning("Failed deleting Firestore %s/%s: %s", col, uid, exc)

        try:
            from firebase_admin import auth as fb_auth
            try:
                fb_auth.delete_user(uid)
            except fb_auth.UserNotFoundError:
                pass
        except Exception as exc:
            logger.warning("Failed deleting Firebase Auth user %s: %s", uid, exc)

        if db_fs is not None:
            try:
                db_fs.collection("dataDeletionRequests").document(req_id).set({
                    "status": "completed",
                    "processedAt": datetime.now(timezone.utc).isoformat(),
                }, merge=True)
            except Exception as exc:
                logger.warning("Failed finalizing Firestore deletion status %s: %s", req_id, exc)

    return deletion_receipt.to_dict()
