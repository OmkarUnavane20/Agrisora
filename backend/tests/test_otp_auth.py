import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

import pytest

BASE_DIR = Path(__file__).resolve().parent.parent
sys.path.append(str(BASE_DIR))

from app import create_app
from database import EmailOTPChallenge, db
from services.firebase_service import (
    _mock_users_store,
    create_admin_user,
    create_farmer_profile,
)


@pytest.fixture
def otp_app(monkeypatch):
    _mock_users_store.clear()
    sent_otps = []

    def fake_send_otp(email, otp_code, lang="en", expiry_seconds=300):
        sent_otps.append({"email": email, "otp": otp_code, "lang": lang})
        return True, "test_mock"

    monkeypatch.setattr("services.otp_service.send_otp_email", fake_send_otp)

    app = create_app(
        {
            "TESTING": True,
            "SQLALCHEMY_DATABASE_URI": "sqlite:///:memory:",
        }
    )
    app.sent_otps = sent_otps  # type: ignore[attr-defined]
    yield app
    with app.app_context():
        db.session.remove()


def test_new_farmer_otp_registration_and_complete_profile(otp_app):
    with otp_app.test_client() as client:
        send_res = client.post(
            "/api/auth/otp/send",
            json={"email": "new.farmer@example.com", "lang": "en"},
        )
        assert send_res.status_code == 200
        send_json = send_res.get_json()
        assert send_json["success"] is True
        # OTP must NEVER be returned in HTTP responses
        assert "otp" not in send_json["data"]
        assert len(otp_app.sent_otps) == 1
        code = otp_app.sent_otps[0]["otp"]
        assert len(code) == 6 and code.isdigit()

        verify_res = client.post(
            "/api/auth/otp/verify",
            json={"email": "new.farmer@example.com", "otp": code, "lang": "en"},
        )
        assert verify_res.status_code == 200
        verify_data = verify_res.get_json()["data"]
        assert verify_data["is_new_user"] is True
        assert verify_data["registration_completed"] is False
        token = verify_data["session_token"]
        assert token

        headers = {"Authorization": f"Bearer {token}"}
        complete_res = client.post(
            "/api/auth/complete-profile",
            json={
                "name": "Suresh Patil",
                "mobile": "9876543210",
                "state": "Maharashtra",
                "district": "Ahilyanagar",
                "taluka": "Rahuri",
                "village": "Deolali Pravara",
                "farm_area_acres": 4.5,
            },
            headers=headers,
        )
        assert complete_res.status_code == 201
        user = complete_res.get_json()["data"]["user"]
        assert user["email"] == "new.farmer@example.com"
        assert user["taluka"] == "Rahuri"
        assert user["farm_area_acres"] == 4.5
        assert user["registration_completed"] is True
        assert user["role"] == "farmer"

        # Duplicate profile completion attempt must be blocked
        dup_res = client.post(
            "/api/auth/complete-profile",
            json={
                "name": "Suresh Patil",
                "mobile": "9876543210",
                "state": "Maharashtra",
                "district": "Ahilyanagar",
                "taluka": "Rahuri",
                "village": "Deolali Pravara",
                "farm_area_acres": 4.5,
            },
            headers=headers,
        )
        assert dup_res.status_code == 409


def test_existing_farmer_login_skips_registration(otp_app):
    create_farmer_profile(
        uid="existing_otp_uid",
        email="existing.otp@example.com",
        name="Ramesh Shinde",
        mobile="9123456789",
        village="Niphad",
        taluka="Niphad",
        district="Nashik",
        state="Maharashtra",
        farm_area_acres=6.0,
        registration_completed=True,
    )

    with otp_app.test_client() as client:
        send_res = client.post(
            "/api/auth/otp/send",
            json={"email": "existing.otp@example.com", "lang": "mr"},
        )
        assert send_res.status_code == 200
        code = otp_app.sent_otps[-1]["otp"]

        verify_res = client.post(
            "/api/auth/otp/verify",
            json={"email": "existing.otp@example.com", "otp": code, "lang": "mr"},
        )
        assert verify_res.status_code == 200
        data = verify_res.get_json()["data"]
        assert data["is_new_user"] is False
        assert data["registration_completed"] is True
        assert data["uid"] == "existing_otp_uid"
        assert data["user"]["taluka"] == "Niphad"

        profile_res = client.get(
            "/api/auth/profile",
            headers={"Authorization": f"Bearer {data['session_token']}"},
        )
        assert profile_res.status_code == 200
        assert profile_res.get_json()["data"]["user"]["uid"] == "existing_otp_uid"


def test_incomplete_farmer_resumes_completion(otp_app):
    create_farmer_profile(
        uid="partial_uid",
        email="partial@example.com",
        name="Partial User",
        mobile="9988776655",
        registration_completed=False,
    )

    with otp_app.test_client() as client:
        assert client.post("/api/auth/otp/send", json={"email": "partial@example.com"}).status_code == 200
        code = otp_app.sent_otps[-1]["otp"]
        verify_res = client.post(
            "/api/auth/otp/verify",
            json={"email": "partial@example.com", "otp": code},
        )
        data = verify_res.get_json()["data"]
        assert data["is_new_user"] is False
        assert data["registration_completed"] is False

        complete_res = client.post(
            "/api/auth/complete-profile",
            json={
                "name": "Partial Completed",
                "mobile": "9988776655",
                "state": "Maharashtra",
                "district": "Pune",
                "taluka": "Baramati",
                "village": "Malegaon",
                "farm_area_acres": 3.25,
            },
            headers={"Authorization": f"Bearer {data['session_token']}"},
        )
        assert complete_res.status_code == 200
        assert complete_res.get_json()["data"]["user"]["registration_completed"] is True
        assert complete_res.get_json()["data"]["user"]["taluka"] == "Baramati"


def test_otp_incorrect_attempts_and_expiry_and_cooldown(otp_app):
    with otp_app.test_client() as client:
        assert client.post("/api/auth/otp/send", json={"email": "bad-email"}).status_code == 400

        # Cooldown check
        assert client.post("/api/auth/otp/send", json={"email": "retry@example.com"}).status_code == 200
        cooldown_res = client.post("/api/auth/otp/send", json={"email": "retry@example.com"})
        assert cooldown_res.status_code == 429
        assert cooldown_res.get_json()["code"] == "otp_cooldown"
        assert cooldown_res.get_json()["data"]["retry_after_seconds"] >= 1

        # Expiry check
        with otp_app.app_context():
            challenge = EmailOTPChallenge.query.filter_by(email="retry@example.com", consumed=False).first()
            challenge.expires_at = datetime.now(timezone.utc) - timedelta(seconds=10)
            db.session.commit()

        expired_res = client.post(
            "/api/auth/otp/verify",
            json={"email": "retry@example.com", "otp": otp_app.sent_otps[-1]["otp"]},
        )
        assert expired_res.status_code == 400
        assert expired_res.get_json()["code"] == "otp_expired"

        # Max attempts check
        assert client.post("/api/auth/otp/send", json={"email": "lockout@example.com"}).status_code == 200
        for _ in range(4):
            wrong = client.post(
                "/api/auth/otp/verify",
                json={"email": "lockout@example.com", "otp": "000000"},
            )
            assert wrong.status_code == 401
            assert wrong.get_json()["code"] == "otp_invalid"

        locked = client.post(
            "/api/auth/otp/verify",
            json={"email": "lockout@example.com", "otp": "000000"},
        )
        assert locked.status_code == 429
        assert locked.get_json()["code"] == "otp_attempts_exceeded"


def test_admin_blocked_from_farmer_otp_and_reverse_location(otp_app, monkeypatch):
    create_admin_user(email="admin@agrisora.app", password="AdminPassword123!", name="Admin")

    monkeypatch.setattr(
        "routes.auth.reverse_geocode_coordinates",
        lambda lat, lon, lang="en": {
            "locality": "Rahuri",
            "village": "Rahuri",
            "taluka": "Rahuri",
            "district": "Ahilyanagar",
            "state": "Maharashtra",
            "display_name": "Rahuri, Ahilyanagar, Maharashtra",
            "lat": lat,
            "lon": lon,
        },
    )

    with otp_app.test_client() as client:
        # Public /otp/send must NOT reveal admin or disabled status (no email enumeration)
        admin_send = client.post("/api/auth/otp/send", json={"email": "admin@agrisora.app"})
        assert admin_send.status_code == 200
        assert "otp" not in admin_send.get_json()["data"]
        admin_code = otp_app.sent_otps[-1]["otp"]

        # Rejection happens only AFTER proving email ownership at /otp/verify
        admin_verify = client.post(
            "/api/auth/otp/verify",
            json={"email": "admin@agrisora.app", "otp": admin_code},
        )
        assert admin_verify.status_code == 403

        # Unauthenticated reverse geocode rejected
        assert client.get("/api/location/reverse?lat=19.39&lon=74.64").status_code == 401

        # Authenticated via OTP session token works
        assert client.post("/api/auth/otp/send", json={"email": "gps@example.com"}).status_code == 200
        verify_res = client.post(
            "/api/auth/otp/verify",
            json={"email": "gps@example.com", "otp": otp_app.sent_otps[-1]["otp"]},
        )
        token = verify_res.get_json()["data"]["session_token"]
        loc_res = client.get(
            "/api/location/reverse?lat=19.39&lon=74.64",
            headers={"Authorization": f"Bearer {token}"},
        )
        assert loc_res.status_code == 200
        assert loc_res.get_json()["data"]["taluka"] == "Rahuri"


def test_legal_policies_append_only_consent_and_version_renewal(otp_app):
    create_admin_user(email="legal_admin@agrisora.app", password="AdminPassword123!", name="Admin")

    with otp_app.test_client() as client:
        # 1. Public active policies endpoint
        policies_res = client.get("/api/legal/policies")
        assert policies_res.status_code == 200
        p_data = policies_res.get_json()["data"]
        assert p_data["termsVersion"] == "1.0"
        assert p_data["privacyPolicyVersion"] == "1.0"
        assert len(p_data["policies"]) == 4

        # 2. Authenticate new farmer via OTP + complete profile
        assert client.post("/api/auth/otp/send", json={"email": "consent.farmer@example.com"}).status_code == 200
        code = otp_app.sent_otps[-1]["otp"]
        verify_res = client.post(
            "/api/auth/otp/verify",
            json={"email": "consent.farmer@example.com", "otp": code},
        )
        token = verify_res.get_json()["data"]["session_token"]
        headers = {"Authorization": f"Bearer {token}"}

        assert client.post(
            "/api/auth/complete-profile",
            json={
                "name": "Meena Kale",
                "mobile": "9876501234",
                "state": "Maharashtra",
                "district": "Pune",
                "taluka": "Baramati",
                "village": "Malegaon",
            },
            headers=headers,
        ).status_code == 201

        # Before consent: consent status must report hasValidConsent=False
        status_before = client.get("/api/legal/consent/status", headers=headers)
        assert status_before.status_code == 200
        assert status_before.get_json()["data"]["hasValidConsent"] is False

        # Reject partial consent
        partial_consent = client.post(
            "/api/legal/consent",
            json={
                "termsAccepted": True,
                "privacyAccepted": False,
                "termsVersion": "1.0",
                "privacyPolicyVersion": "1.0",
            },
            headers=headers,
        )
        assert partial_consent.status_code == 400

        # Accept both policies
        ok_consent = client.post(
            "/api/legal/consent",
            json={
                "termsAccepted": True,
                "privacyAccepted": True,
                "termsVersion": "1.0",
                "privacyPolicyVersion": "1.0",
            },
            headers=headers,
        )
        assert ok_consent.status_code == 201
        assert ok_consent.get_json()["data"]["consentStatus"]["hasValidConsent"] is True

        # Non-admin cannot bump legal policy versions
        assert client.post(
            "/api/admin/legal/policies",
            json={"policyId": "terms_and_conditions", "version": "2.0"},
            headers=headers,
        ).status_code == 403

        # Admin bumps Terms version -> 2.0
        admin_headers = {"Authorization": "Bearer mock_token_admin_legal_admin"}
        bump_res = client.post(
            "/api/admin/legal/policies",
            json={"policyId": "terms_and_conditions", "version": "2.0"},
            headers=admin_headers,
        )
        assert bump_res.status_code == 200

        # Existing farmer now needs renewed consent
        status_after_bump = client.get("/api/legal/consent/status", headers=headers)
        bump_data = status_after_bump.get_json()["data"]
        assert bump_data["hasValidConsent"] is False
        assert bump_data["needsRenewal"] is True
        assert bump_data["requiredTermsVersion"] == "2.0"

        # Farmer accepts v2.0 -> historical v1.0 consent record stays intact (2 records in history!)
        renew_res = client.post(
            "/api/legal/consent",
            json={
                "termsAccepted": True,
                "privacyAccepted": True,
                "termsVersion": "2.0",
                "privacyPolicyVersion": "1.0",
            },
            headers=headers,
        )
        assert renew_res.status_code == 201
        history = renew_res.get_json()["data"]["consentStatus"]["history"]
        assert len(history) == 2
        assert {item["termsVersion"] for item in history} == {"1.0", "2.0"}


def test_data_deletion_request_and_otp_account_deletion(otp_app):
    from database import DiseaseHistory

    with otp_app.app_context():
        pass

    with otp_app.test_client() as client:
        assert client.post("/api/auth/otp/send", json={"email": "delete.me@example.com"}).status_code == 200
        code = otp_app.sent_otps[-1]["otp"]
        verify = client.post(
            "/api/auth/otp/verify",
            json={"email": "delete.me@example.com", "otp": code},
        )
        v_data = verify.get_json()["data"]
        token = v_data["session_token"]
        uid = v_data["uid"]
        headers = {"Authorization": f"Bearer {token}"}

        assert client.post(
            "/api/auth/complete-profile",
            json={
                "name": "Delete Farmer",
                "mobile": "9811122233",
                "state": "Maharashtra",
                "district": "Satara",
                "taluka": "Karad",
                "village": "Ogalewadi",
            },
            headers=headers,
        ).status_code == 201

        # Submit formal data deletion request
        req_res = client.post(
            "/api/auth/data-deletion-request",
            json={"reason": "No longer farming"},
            headers=headers,
        )
        assert req_res.status_code == 201
        assert req_res.get_json()["data"]["request"]["status"] == "pending"

        # Add a personal farm disease log
        with otp_app.app_context():
            from database import db as _db
            _db.session.add(
                DiseaseHistory(
                    user_id=uid,
                    predicted_class="Tomato_Early_Blight",
                    confidence=0.92,
                    disease_name_en="Early Blight",
                )
            )
            _db.session.commit()

        # Request deletion OTP (bypass cooldown cleanly on separate challenge or backdate cooldown)
        from database import EmailOTPChallenge, db as _db
        with otp_app.app_context():
            for ch in EmailOTPChallenge.query.filter_by(email="delete.me@example.com").all():
                ch.resend_available_at = datetime.now(timezone.utc) - timedelta(seconds=5)
            _db.session.commit()

        del_otp_res = client.post("/api/auth/account/delete/send-otp", json={"lang": "en"}, headers=headers)
        assert del_otp_res.status_code == 200
        del_code = otp_app.sent_otps[-1]["otp"]

        # Reject wrong OTP
        wrong_del = client.post("/api/auth/account/delete", json={"otp": "000000"}, headers=headers)
        assert wrong_del.status_code == 401

        # Confirm deletion with valid OTP
        ok_del = client.post("/api/auth/account/delete", json={"otp": del_code}, headers=headers)
        assert ok_del.status_code == 200
        assert ok_del.get_json()["data"]["deletion"]["status"] == "completed"

        # Verify personal data was erased
        with otp_app.app_context():
            assert DiseaseHistory.query.filter_by(user_id=uid).count() == 0
        assert client.get("/api/auth/profile", headers=headers).get_json()["data"]["user"]["role"] == "pending"


def test_otp_reuse_prevented_and_health_reports_persistence_mode(otp_app):
    with otp_app.test_client() as client:
        health = client.get("/api/health").get_json()
        assert health["persistence_mode"] in ("local_fallback", "live_firebase")
        assert health["email_delivery_mode"] in ("smtp", "resend", "dev_console_log")

        assert client.post("/api/auth/otp/send", json={"email": "reuse@example.com"}).status_code == 200
        code = otp_app.sent_otps[-1]["otp"]

        first = client.post("/api/auth/otp/verify", json={"email": "reuse@example.com", "otp": code})
        assert first.status_code == 200

        # Reusing the same OTP must be rejected
        second = client.post("/api/auth/otp/verify", json={"email": "reuse@example.com", "otp": code})
        assert second.status_code == 400
        assert second.get_json()["code"] == "otp_not_found"


def test_email_service_production_rejects_missing_smtp_and_handles_smtp_error(monkeypatch):
    from config import Config
    from services.email_service import send_otp_email

    monkeypatch.setattr(Config, "FLASK_ENV", "production")
    monkeypatch.setattr(Config, "DEBUG", False)
    monkeypatch.setattr(Config, "RESEND_API_KEY", "")
    monkeypatch.setattr(Config, "SMTP_HOST", "smtp.gmail.com")
    monkeypatch.setattr(Config, "SMTP_USER", "omkarunavane18plus@gmail.com")
    monkeypatch.setattr(Config, "SMTP_PASSWORD", "your_16_char_app_password")

    ok, msg = send_otp_email("farmer@example.com", "123456")
    assert ok is False
    assert "not configured" in msg.lower()

    # Simulate SMTP failure when real password is present
    monkeypatch.setattr(Config, "SMTP_PASSWORD", "abcdefghijklmnop")

    class BrokenSMTP:
        def __init__(self, *args, **kwargs):
            raise OSError("SMTP connection timed out")

    monkeypatch.setattr("services.email_service.smtplib.SMTP", BrokenSMTP)
    ok_err, err_msg = send_otp_email("farmer@example.com", "123456")
    assert ok_err is False
    assert "could not send verification email" in err_msg.lower()


def test_production_validation_blocks_missing_secrets_or_firebase_creds(monkeypatch):
    from config import Config
    from services import firebase_service

    monkeypatch.delenv("PYTEST_CURRENT_TEST", raising=False)
    monkeypatch.setattr(Config, "FLASK_ENV", "production")
    monkeypatch.setattr(Config, "SECRET_KEY", "replace_with_strong_random_secret")
    monkeypatch.setattr(Config, "AUTH_TOKEN_SECRET", "replace_with_another_strong_random_secret")

    with pytest.raises(RuntimeError, match="SECRET_KEY"):
        Config.validate_production_config({"FLASK_ENV": "production"})

    monkeypatch.setattr(Config, "SECRET_KEY", "a" * 32)
    monkeypatch.setattr(Config, "AUTH_TOKEN_SECRET", "b" * 32)
    monkeypatch.setattr(Config, "FIREBASE_CREDENTIALS_PATH", str(BASE_DIR / "nonexistent_key.json"))
    monkeypatch.setattr(Config, "FIREBASE_SERVICE_ACCOUNT_JSON", "")

    with pytest.raises(RuntimeError, match="Firebase service account"):
        Config.validate_production_config({"FLASK_ENV": "production"})

    with pytest.raises(RuntimeError, match="Firebase Admin credentials"):
        firebase_service._firebase_app = None
        monkeypatch.setattr(firebase_service.firebase_admin, "get_app", lambda: (_ for _ in ()).throw(ValueError("not initialized")))
        firebase_service.init_firebase(strict_production=True)


def test_live_firebase_custom_token_and_deletion_when_admin_sdk_mocked(monkeypatch):
    from types import SimpleNamespace
    from services import firebase_service, legal_service

    deleted_uids = []
    fs_writes = []

    class FakeDocRef:
        def __init__(self, path):
            self.path = path

        def set(self, data, merge=False):
            fs_writes.append((self.path, data, merge))

        def delete(self):
            fs_writes.append((self.path, "__DELETED__", False))

        def collection(self, sub):
            return FakeCollection(f"{self.path}/{sub}")

        def get(self):
            return SimpleNamespace(exists=False, to_dict=lambda: None)

    class FakeCollection:
        def __init__(self, name):
            self.name = name

        def document(self, doc_id):
            return FakeDocRef(f"{self.name}/{doc_id}")

        def where(self, *args, **kwargs):
            return self

        def limit(self, *args, **kwargs):
            return self

        def stream(self):
            return []

    class FakeFirestoreClient:
        def collection(self, name):
            return FakeCollection(name)

    monkeypatch.setattr(firebase_service, "is_mock_mode", lambda: False)
    monkeypatch.setattr(legal_service, "is_mock_mode", lambda: False)
    monkeypatch.setattr(firebase_service, "get_firestore_client", lambda: FakeFirestoreClient())
    monkeypatch.setattr(legal_service, "get_firestore_client", lambda: FakeFirestoreClient())

    monkeypatch.setattr(firebase_service.auth, "get_user_by_email", lambda em: SimpleNamespace(uid="live_fb_uid_1", email_verified=True))
    monkeypatch.setattr(firebase_service.auth, "create_custom_token", lambda uid, claims=None: b"custom_firebase_token_xyz")

    custom_tok, existing, info = firebase_service.issue_otp_auth_session("live.farmer@example.com")
    assert custom_tok == "custom_firebase_token_xyz"
    assert info["uid"] == "live_fb_uid_1"

    app = create_app({"TESTING": True, "SQLALCHEMY_DATABASE_URI": "sqlite:///:memory:"})
    with app.app_context():
        import firebase_admin.auth as fb_auth
        monkeypatch.setattr(fb_auth, "delete_user", lambda uid: deleted_uids.append(uid))
        receipt = legal_service.delete_farmer_account_and_data("live_fb_uid_1", "live.farmer@example.com")
        assert receipt["status"] == "completed"
        assert deleted_uids == ["live_fb_uid_1"]
        assert any(path.startswith("dataDeletionRequests/") for path, _, _ in fs_writes)


def test_unregistered_email_does_not_auto_create_account_until_completed(otp_app):
    from services.firebase_service import find_user_by_email

    with otp_app.test_client() as client:
        res = client.post("/api/auth/otp/send", json={"email": "unregistered.check@example.com"})
        assert res.status_code == 200
        assert find_user_by_email("unregistered.check@example.com") is None


def test_smtp_refusal_dict_fails_delivery_and_rolls_back_challenge(monkeypatch):
    from config import Config
    from database import EmailOTPChallenge, db
    from services.email_service import send_otp_email

    monkeypatch.setattr(Config, "RESEND_API_KEY", "")
    monkeypatch.setattr(Config, "SMTP_HOST", "smtp.gmail.com")
    monkeypatch.setattr(Config, "SMTP_USER", "omkarunavane18plus@gmail.com")
    monkeypatch.setattr(Config, "SMTP_PASSWORD", "abcdefghijklmnop")

    class RefusingSMTP:
        def __init__(self, *args, **kwargs):
            pass

        def __enter__(self):
            return self

        def __exit__(self, *args):
            return False

        def ehlo(self):
            pass

        def starttls(self):
            pass

        def login(self, u, p):
            pass

        def sendmail(self, sender, rcpts, msg_str):
            return {rcpts[0]: (550, b"5.1.1 User Unknown")}

    monkeypatch.setattr("services.email_service.smtplib.SMTP", RefusingSMTP)
    ok, err = send_otp_email("badrcpt@example.com", "654321")
    assert ok is False
    assert "rejected" in err.lower()

    # Now verify /api/auth/otp/send rolls back challenge and returns 503 if send_otp_email refuses
    app = create_app({"TESTING": True, "SQLALCHEMY_DATABASE_URI": "sqlite:///:memory:"})
    with app.test_client() as client:
        res = client.post("/api/auth/otp/send", json={"email": "badrcpt@example.com"})
        assert res.status_code == 503
        assert res.get_json()["code"] == "email_delivery_failed"
    with app.app_context():
        assert EmailOTPChallenge.query.filter_by(email="badrcpt@example.com").count() == 0
        db.session.remove()


def test_resend_invalidates_prior_otp_and_enforces_hourly_rate_limit(otp_app):
    with otp_app.test_client() as client:
        assert client.post("/api/auth/otp/send", json={"email": "ratelimit@example.com"}).status_code == 200
        first_code = otp_app.sent_otps[-1]["otp"]

        # Backdate cooldown so resend succeeds
        with otp_app.app_context():
            for ch in EmailOTPChallenge.query.filter_by(email="ratelimit@example.com").all():
                ch.resend_available_at = datetime.now(timezone.utc) - timedelta(seconds=5)
            db.session.commit()

        assert client.post("/api/auth/otp/send", json={"email": "ratelimit@example.com"}).status_code == 200
        second_code = otp_app.sent_otps[-1]["otp"]

        # First code must now be invalidated
        old_attempt = client.post(
            "/api/auth/otp/verify",
            json={"email": "ratelimit@example.com", "otp": first_code},
        )
        assert old_attempt.status_code == 401

        # Trigger hourly limit
        with otp_app.app_context():
            for _ in range(5):
                db.session.add(
                    EmailOTPChallenge(
                        email="ratelimit@example.com",
                        otp_hash="0" * 64,
                        salt="0" * 32,
                        attempts=0,
                        max_attempts=5,
                        expires_at=datetime.now(timezone.utc) + timedelta(minutes=5),
                        resend_available_at=datetime.now(timezone.utc) - timedelta(seconds=5),
                        consumed=True,
                    )
                )
            for ch in EmailOTPChallenge.query.filter_by(email="ratelimit@example.com").all():
                ch.resend_available_at = datetime.now(timezone.utc) - timedelta(seconds=5)
            db.session.commit()

        limited = client.post("/api/auth/otp/send", json={"email": "ratelimit@example.com"})
        assert limited.status_code == 429
        assert limited.get_json()["code"] == "otp_rate_limited"

        # Newest active code still works if not consumed
        ok_res = client.post(
            "/api/auth/otp/verify",
            json={"email": "ratelimit@example.com", "otp": second_code},
        )
        assert ok_res.status_code == 200


def test_firebase_unavailable_database_unavailable_and_expired_session(otp_app, monkeypatch):
    import jwt as pyjwt
    from sqlalchemy.exc import OperationalError
    from services import firebase_service

    with otp_app.test_client() as client:
        # 1. Expired OTP session JWT -> 401
        expired_jwt = pyjwt.encode(
            {
                "sub": "farmer_exp",
                "uid": "farmer_exp",
                "email": "exp@example.com",
                "role": "farmer",
                "token_type": "otp_session",
                "exp": int((datetime.now(timezone.utc) - timedelta(minutes=1)).timestamp()),
            },
            firebase_service._get_otp_token_secret(),
            algorithm="HS256",
        )
        exp_res = client.get("/api/auth/profile", headers={"Authorization": f"Bearer {expired_jwt}"})
        assert exp_res.status_code == 401

        # 2. Firebase unavailable during session issuance -> clean 503
        assert client.post("/api/auth/otp/send", json={"email": "fbdown@example.com"}).status_code == 200
        code = otp_app.sent_otps[-1]["otp"]
        monkeypatch.setattr(
            "routes.auth.issue_otp_auth_session",
            lambda em: (_ for _ in ()).throw(ConnectionError("Firebase Authentication service is temporarily unavailable.")),
        )
        fb_down_res = client.post("/api/auth/otp/verify", json={"email": "fbdown@example.com", "otp": code})
        assert fb_down_res.status_code == 503
        assert fb_down_res.get_json()["code"] == "firebase_unavailable"

        # 3. Database unavailable during OTP send -> clean 503
        class BrokenQuery:
            def filter_by(self, **kwargs):
                raise OperationalError("SELECT", {}, Exception("database is locked"))

        monkeypatch.setattr(EmailOTPChallenge, "query", BrokenQuery())
        db_down_res = client.post("/api/auth/otp/send", json={"email": "dbdown@example.com"})
        assert db_down_res.status_code == 503
        assert db_down_res.get_json()["code"] == "database_unavailable"


def test_dev_otp_fallback_works_when_email_unconfigured(monkeypatch):
    from config import Config
    from services.email_service import send_otp_email

    monkeypatch.setattr(Config, "FLASK_ENV", "development")
    monkeypatch.setattr(Config, "DEBUG", True)
    monkeypatch.setattr(Config, "RESEND_API_KEY", "")
    monkeypatch.setattr(Config, "SMTP_PASSWORD", "")

    ok, channel = send_otp_email("devtester@example.com", "739184")
    assert ok is True
    assert channel == "dev_log"


def test_bootstrap_local_env_creates_missing_env_safely(tmp_path):
    from config import _ensure_local_env_file

    example = tmp_path / ".env.example"
    example.write_text(
        "SECRET_KEY=replace_with_strong_random_secret\n"
        "AUTH_TOKEN_SECRET=replace_with_another_strong_random_secret\n",
        encoding="utf-8",
    )

    created = _ensure_local_env_file(tmp_path)
    assert created is True
    env_file = tmp_path / ".env"
    assert env_file.is_file()
    content = env_file.read_text(encoding="utf-8")
    assert "replace_with_strong_random_secret" not in content
    lines = dict(line.split("=", 1) for line in content.splitlines() if "=" in line)
    assert len(lines["SECRET_KEY"]) == 64
    assert len(lines["AUTH_TOKEN_SECRET"]) == 64
    assert lines["SECRET_KEY"] != lines["AUTH_TOKEN_SECRET"]

    # Must NEVER overwrite an existing .env file
    assert _ensure_local_env_file(tmp_path) is False


def test_fast_health_probe_and_usb_adb_bridge(otp_app, monkeypatch):
    from types import SimpleNamespace
    from services import usb_bridge

    with otp_app.test_client() as client:
        fast_res = client.get("/api/health?fast=1")
        assert fast_res.status_code == 200
        assert fast_res.get_json()["success"] is True

    commands = []

    def fake_run(cmd, **kwargs):
        commands.append(cmd)
        if cmd[1:] == ["devices"]:
            return SimpleNamespace(
                returncode=0,
                stdout="List of devices attached\nemulator-5554\tdevice\n17af8bc8\tdevice\n",
            )
        if cmd[1:] == ["-s", "17af8bc8", "reverse", "--list"]:
            return SimpleNamespace(returncode=0, stdout="")
        if cmd[1:] == ["-s", "17af8bc8", "reverse", "tcp:5000", "tcp:5000"]:
            return SimpleNamespace(returncode=0, stdout="5000\n")
        return SimpleNamespace(returncode=1, stdout="")

    monkeypatch.setattr(usb_bridge.subprocess, "run", fake_run)
    res = usb_bridge.sync_adb_reverse_for_port(5000, adb_path="adb")
    assert res == {"17af8bc8": True}
    assert ["adb", "-s", "17af8bc8", "reverse", "tcp:5000", "tcp:5000"] in commands
