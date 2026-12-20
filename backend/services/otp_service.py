"""Server-side 6-digit OTP generation, salted PBKDF2 hashing, rate limiting, and verification."""

from __future__ import annotations

import hashlib
import hmac
import secrets
from datetime import datetime, timedelta, timezone
from typing import Optional, Tuple

from sqlalchemy.exc import SQLAlchemyError

from config import Config
from database import EmailOTPChallenge, db
from services.email_service import send_otp_email

OTP_ERRORS = {
    "cooldown": {
        "en": "Please wait {seconds}s before requesting another OTP.",
        "mr": "पुढील OTP मागण्यापूर्वी कृपया {seconds} सेकंद थांबा.",
        "hi": "अगला OTP मांगने से पहले कृपया {seconds} सेकंड प्रतीक्षा करें।",
    },
    "rate_limit": {
        "en": "Too many OTP requests for this email. Please try again later.",
        "mr": "या ईमेलसाठी खूप वेळा OTP मागितला आहे. कृपया थोड्या वेळाने प्रयत्न करा.",
        "hi": "इस ईमेल के लिए बहुत अधिक OTP अनुरोध किए गए हैं। कृपया बाद में पुनः प्रयास करें।",
    },
    "not_found": {
        "en": "No active verification code found. Please request a new OTP.",
        "mr": "सक्रिय OTP कोड आढळला नाही. कृपया नवीन OTP मागवा.",
        "hi": "कोई सक्रिय OTP कोड नहीं मिला। कृपया नया OTP मांगें।",
    },
    "expired": {
        "en": "OTP has expired after 5 minutes. Please tap Resend OTP.",
        "mr": "५ मिनिटांनंतर OTP कालबाह्य झाला आहे. कृपया पुन्हा OTP पाठवा.",
        "hi": "5 मिनट बाद OTP समाप्त हो गया है। कृपया नया OTP भेजें।",
    },
    "too_many_attempts": {
        "en": "Too many incorrect OTP attempts. Please request a new OTP.",
        "mr": "चुकीच्या OTP चे खूप प्रयत्न झाले आहेत. कृपया नवीन OTP मागवा.",
        "hi": "गलत OTP के बहुत अधिक प्रयास हो गए हैं। कृपया नया OTP मांगें।",
    },
    "invalid": {
        "en": "Incorrect OTP. {remaining} attempt(s) remaining.",
        "mr": "चुकीचा OTP. आणखी {remaining} प्रयत्न शिल्लक आहेत.",
        "hi": "गलत OTP। {remaining} प्रयास शेष हैं।",
    },
    "db_unavailable": {
        "en": "Verification service is temporarily unavailable. Please retry shortly.",
        "mr": "पडताळणी सेवा तात्पुरती अनुपलब्ध आहे. कृपया थोड्या वेळाने प्रयत्न करा.",
        "hi": "सत्यापन सेवा अस्थायी रूप से अनुपलब्ध है। कृपया थोड़ी देर बाद पुनः प्रयास करें।",
    },
}


def _utcnow() -> datetime:
    return datetime.now(timezone.utc)


def _as_utc(dt: datetime) -> datetime:
    return dt if dt.tzinfo is not None else dt.replace(tzinfo=timezone.utc)


def _hash_otp(otp: str, salt: str) -> str:
    digest = hashlib.pbkdf2_hmac(
        "sha256",
        otp.encode("utf-8"),
        bytes.fromhex(salt),
        100_000,
    )
    return digest.hex()


def create_and_send_otp(email: str, lang: str = "en") -> Tuple[bool, Optional[dict], Optional[str], int, Optional[str]]:
    """
    Creates a hashed 6-digit OTP challenge enforcing resend cooldown & hourly rate limit.
    Returns: (ok, response_data, error_msg, http_status, error_code)
    """
    clean_email = email.strip().lower()
    now = _utcnow()

    try:
        # 1. Check 60s resend cooldown on the latest unconsumed challenge
        latest = (
            EmailOTPChallenge.query.filter_by(email=clean_email, consumed=False)
            .order_by(EmailOTPChallenge.id.desc())
            .first()
        )
        if latest:
            resend_at = _as_utc(latest.resend_available_at)
            if now < resend_at:
                wait_sec = max(1, int((resend_at - now).total_seconds()))
                msg = OTP_ERRORS["cooldown"].get(lang, OTP_ERRORS["cooldown"]["en"]).format(seconds=wait_sec)
                return False, {"retry_after_seconds": wait_sec}, msg, 429, "otp_cooldown"

        # 2. Enforce hourly per-email rate limit
        one_hour_ago = now - timedelta(hours=1)
        recent_count = EmailOTPChallenge.query.filter(
            EmailOTPChallenge.email == clean_email,
            EmailOTPChallenge.created_at >= one_hour_ago,
        ).count()
        if recent_count >= Config.OTP_HOURLY_LIMIT:
            msg = OTP_ERRORS["rate_limit"].get(lang, OTP_ERRORS["rate_limit"]["en"])
            return False, None, msg, 429, "otp_rate_limited"

        # Invalidate older active challenges so only newest OTP stays valid
        EmailOTPChallenge.query.filter_by(email=clean_email, consumed=False).update({"consumed": True})

        otp_code = f"{secrets.randbelow(900000) + 100000:06d}"
        salt = secrets.token_hex(16)
        otp_hash = _hash_otp(otp_code, salt)

        challenge = EmailOTPChallenge(
            email=clean_email,
            otp_hash=otp_hash,
            salt=salt,
            attempts=0,
            max_attempts=Config.OTP_MAX_ATTEMPTS,
            expires_at=now + timedelta(seconds=Config.OTP_EXPIRY_SECONDS),
            resend_available_at=now + timedelta(seconds=Config.OTP_RESEND_COOLDOWN_SECONDS),
            consumed=False,
        )
        db.session.add(challenge)
        db.session.flush()

        delivered, channel_or_err = send_otp_email(
            clean_email,
            otp_code,
            lang=lang,
            expiry_seconds=Config.OTP_EXPIRY_SECONDS,
        )
        if not delivered:
            db.session.rollback()
            return False, None, channel_or_err, 503, "email_delivery_failed"

        db.session.commit()
        return (
            True,
            {
                "email": clean_email,
                "expires_in_seconds": Config.OTP_EXPIRY_SECONDS,
                "resend_cooldown_seconds": Config.OTP_RESEND_COOLDOWN_SECONDS,
                "delivery_channel": channel_or_err,
            },
            None,
            200,
            None,
        )
    except SQLAlchemyError:
        db.session.rollback()
        msg = OTP_ERRORS["db_unavailable"].get(lang, OTP_ERRORS["db_unavailable"]["en"])
        return False, None, msg, 503, "database_unavailable"


def verify_otp_challenge(email: str, otp: str, lang: str = "en") -> Tuple[bool, Optional[str], int, Optional[str]]:
    """
    Verifies a 6-digit OTP against the latest active challenge for email.
    Returns: (ok, error_msg, http_status, error_code)
    """
    clean_email = email.strip().lower()
    now = _utcnow()

    try:
        challenge = (
            EmailOTPChallenge.query.filter_by(email=clean_email, consumed=False)
            .order_by(EmailOTPChallenge.id.desc())
            .first()
        )
        if not challenge:
            return (
                False,
                OTP_ERRORS["not_found"].get(lang, OTP_ERRORS["not_found"]["en"]),
                400,
                "otp_not_found",
            )

        if now > _as_utc(challenge.expires_at):
            challenge.consumed = True
            db.session.commit()
            return (
                False,
                OTP_ERRORS["expired"].get(lang, OTP_ERRORS["expired"]["en"]),
                400,
                "otp_expired",
            )

        if challenge.attempts >= challenge.max_attempts:
            challenge.consumed = True
            db.session.commit()
            return (
                False,
                OTP_ERRORS["too_many_attempts"].get(lang, OTP_ERRORS["too_many_attempts"]["en"]),
                429,
                "otp_attempts_exceeded",
            )

        candidate_hash = _hash_otp(otp.strip(), challenge.salt)
        if hmac.compare_digest(candidate_hash, challenge.otp_hash):
            challenge.consumed = True
            db.session.commit()
            return True, None, 200, None

        challenge.attempts += 1
        if challenge.attempts >= challenge.max_attempts:
            challenge.consumed = True
            db.session.commit()
            return (
                False,
                OTP_ERRORS["too_many_attempts"].get(lang, OTP_ERRORS["too_many_attempts"]["en"]),
                429,
                "otp_attempts_exceeded",
            )

        db.session.commit()
        remaining = max(0, challenge.max_attempts - challenge.attempts)
        msg = OTP_ERRORS["invalid"].get(lang, OTP_ERRORS["invalid"]["en"]).format(remaining=remaining)
        return False, msg, 401, "otp_invalid"
    except SQLAlchemyError:
        db.session.rollback()
        msg = OTP_ERRORS["db_unavailable"].get(lang, OTP_ERRORS["db_unavailable"]["en"])
        return False, msg, 503, "database_unavailable"
