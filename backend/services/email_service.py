"""Server-side transactional email delivery for 6-digit farmer OTP verification."""

from __future__ import annotations

import logging
import os
import re
import smtplib
from datetime import datetime, timezone
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
from email.utils import formataddr, formatdate, make_msgid
from typing import Tuple

import requests

from config import Config

logger = logging.getLogger(__name__)

OTP_SUBJECTS = {
    "en": "Your AgriSora Verification Code",
    "mr": "तुमचा AgriSora पडताळणी OTP कोड",
    "hi": "आपका AgriSora सत्यापन OTP कोड",
}

OTP_BODY_TEXT = {
    "en": (
        "Hello Farmer Friend,\n\n"
        "Your 6-digit AgriSora email verification code is: {otp}\n\n"
        "This code expires in {minutes} minutes. Never share it with anyone.\n"
        "If you did not request this code, you can ignore this email.\n\n"
        "- AgriSora Team"
    ),
    "mr": (
        "नमस्कार शेतकरी मित्र,\n\n"
        "तुमचा ६-अंकी AgriSora ईमेल पडताळणी OTP कोड आहे: {otp}\n\n"
        "हा कोड पुढील {minutes} मिनिटांत कालबाह्य होईल. हा कोड कोणाशीही शेअर करू नका.\n\n"
        "- AgriSora टीम"
    ),
    "hi": (
        "नमस्ते किसान भाई,\n\n"
        "आपका 6-अंकीय AgriSora ईमेल सत्यापन OTP कोड है: {otp}\n\n"
        "यह कोड अगले {minutes} मिनट में समाप्त हो जाएगा। इसे किसी के साथ साझा न करें।\n\n"
        "- AgriSora टीम"
    ),
}


def _extract_email_addr(raw: str) -> str:
    cleaned = (raw or "").strip()
    if "<" in cleaned and ">" in cleaned:
        return cleaned.split("<", 1)[1].split(">", 1)[0].strip()
    return cleaned


def _record_dev_otp(email: str, otp_code: str, minutes: int) -> None:
    """Writes OTP strictly in local development mode when no external mail provider is configured."""
    logger.warning(
        "[DEV OTP DELIVERY] Email provider not configured in .env. "
        "Generated 6-digit OTP for %s (valid %dm): %s",
        email,
        minutes,
        otp_code,
    )
    if os.getenv("PYTEST_CURRENT_TEST"):
        return
    try:
        log_path = Config.DEV_OTP_LOG_PATH
        timestamp = datetime.now(timezone.utc).isoformat()
        with log_path.open("a", encoding="utf-8") as fh:
            fh.write(f"{timestamp} | {email} | OTP={otp_code} | valid={minutes}m\n")
    except Exception as exc:
        logger.debug("Could not append dev OTP log: %s", exc)


def get_email_delivery_mode() -> str:
    """Returns active OTP email delivery channel ('resend', 'smtp', or 'dev_console_log')."""
    if (Config.RESEND_API_KEY or "").strip():
        return "resend"
    use_dev_override = str(os.getenv("OTP_DEV_CONSOLE_ONLY", "")).strip().lower() == "true"
    smtp_host = (Config.SMTP_HOST or "").strip()
    smtp_user = (Config.SMTP_USER or "").strip()
    raw_smtp_pass = (Config.SMTP_PASSWORD or "").strip()
    smtp_pass = re.sub(r"\s+", "", raw_smtp_pass) if raw_smtp_pass != "your_16_char_app_password" else ""
    if not use_dev_override and smtp_host and smtp_user and smtp_pass:
        return "smtp"
    return "dev_console_log"


def send_otp_email(email: str, otp_code: str, lang: str = "en", expiry_seconds: int = 300) -> Tuple[bool, str]:
    """Delivers the 6-digit OTP via Resend or SMTP. Returns (ok, error_or_channel)."""
    if lang not in ("en", "mr", "hi"):
        lang = "en"

    minutes = max(1, expiry_seconds // 60)
    subject = OTP_SUBJECTS.get(lang, OTP_SUBJECTS["en"])
    text_body = OTP_BODY_TEXT.get(lang, OTP_BODY_TEXT["en"]).format(otp=otp_code, minutes=minutes)
    html_expiry = {
        "en": f"Expires in {minutes} minutes. Never share this verification code.",
        "mr": f"हा कोड {minutes} मिनिटांत कालबाह्य होईल. हा कोड कोणाशीही शेअर करू नका.",
        "hi": f"यह कोड {minutes} मिनट में समाप्त हो जाएगा। इसे किसी के साथ साझा न करें।",
    }[lang]
    html_body = (
        "<div style='font-family:Arial,sans-serif;max-width:480px;margin:auto;padding:24px;"
        "border:1px solid #d9e6db;border-radius:12px;background:#f8faf7'>"
        "<h2 style='color:#2e7d32;margin-top:0'>AgriSora</h2>"
        f"<p style='color:#26352b;font-size:15px'>{subject}</p>"
        f"<div style='font-size:32px;font-weight:bold;letter-spacing:8px;color:#1b5e20;"
        f"background:#e8f5e9;padding:14px 20px;border-radius:10px;text-align:center;margin:18px 0'>{otp_code}</div>"
        f"<p style='color:#546558;font-size:13px'>{html_expiry}</p>"
        "</div>"
    )

    resend_key = (Config.RESEND_API_KEY or "").strip()
    if resend_key:
        try:
            resp = requests.post(
                "https://api.resend.com/emails",
                headers={
                    "Authorization": f"Bearer {resend_key}",
                    "Content-Type": "application/json",
                },
                json={
                    "from": Config.SMTP_FROM_EMAIL,
                    "to": [email],
                    "subject": subject,
                    "text": text_body,
                    "html": html_body,
                },
                timeout=10,
            )
            if 200 <= resp.status_code < 300:
                logger.info("OTP email accepted by Resend for %s", email)
                return True, "resend"
            logger.error("Resend email delivery failed (%s)", resp.status_code)
            return False, "Failed to send verification email via mail service."
        except Exception as exc:
            logger.error("Resend delivery failed: %s", type(exc).__name__)
            return False, "Could not connect to email delivery service."

    smtp_host = (Config.SMTP_HOST or "").strip()
    smtp_user = (Config.SMTP_USER or "").strip()
    raw_smtp_pass = (Config.SMTP_PASSWORD or "").strip()
    smtp_pass = re.sub(r"\s+", "", raw_smtp_pass) if raw_smtp_pass != "your_16_char_app_password" else ""
    use_dev_override = str(os.getenv("OTP_DEV_CONSOLE_ONLY", "")).strip().lower() == "true"

    if not use_dev_override and smtp_host and smtp_user and smtp_pass:
        sender_addr = _extract_email_addr(Config.SMTP_FROM_EMAIL or smtp_user)
        sender_domain = sender_addr.split("@", 1)[1] if "@" in sender_addr else "agrisora.app"
        try:
            msg = MIMEMultipart("alternative")
            msg["Subject"] = subject
            msg["From"] = formataddr(("AgriSora", sender_addr))
            msg["To"] = email
            msg["Reply-To"] = sender_addr
            msg["Date"] = formatdate(localtime=True)
            msg["Message-ID"] = make_msgid(domain=sender_domain)
            msg.attach(MIMEText(text_body, "plain", "utf-8"))
            msg.attach(MIMEText(html_body, "html", "utf-8"))

            with smtplib.SMTP(smtp_host, Config.SMTP_PORT, timeout=15) as server:
                server.ehlo()
                if Config.SMTP_USE_TLS:
                    server.starttls()
                    server.ehlo()
                server.login(smtp_user, smtp_pass)
                refused = server.sendmail(sender_addr, [email], msg.as_string())
                if refused:
                    logger.error("SMTP refused recipient %s: %s", email, list(refused.keys()))
                    return False, "Verification email was rejected by the mail server."

            logger.info("OTP email accepted by SMTP (%s) for %s", smtp_host, email)
            return True, "smtp"
        except smtplib.SMTPAuthenticationError as exc:
            logger.error("SMTP authentication failed (%s): verify SMTP_USER/App Password", exc.smtp_code)
            return False, "Email server authentication failed. Please contact support."
        except Exception as exc:
            logger.error("SMTP email delivery failed (%s): %s", type(exc).__name__, exc)
            return False, "Could not send verification email. Please verify SMTP configuration or try later."

    is_prod = (Config.FLASK_ENV or "").strip().lower() == "production" and not Config.DEBUG
    if not is_prod and (Config.DEBUG or (Config.FLASK_ENV or "").strip().lower() == "development"):
        _record_dev_otp(email, otp_code, minutes)
        return True, "dev_log"

    logger.error("Email delivery service is not configured on the server (production).")
    return False, "Email delivery service is not configured on the server."
