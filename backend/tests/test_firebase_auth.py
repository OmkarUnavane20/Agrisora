import sys
from pathlib import Path
import pytest

BASE_DIR = Path(__file__).resolve().parent.parent
sys.path.append(str(BASE_DIR))

from app import create_app
from services.firebase_service import _mock_users_store, create_admin_user, create_farmer_profile


@pytest.fixture
def auth_client():
    _mock_users_store.clear()
    app = create_app({"TESTING": True})
    with app.test_client() as client:
        yield client


def test_unauthenticated_requests_blocked(auth_client):
    """Endpoints must deny access when no Authorization header is present."""
    res = auth_client.get("/api/auth/profile")
    assert res.status_code == 401
    assert "Authentication required" in res.get_json()["error"]

    res_admin = auth_client.get("/api/auth/admin/verify")
    assert res_admin.status_code == 401


def test_farmer_registration_success(auth_client):
    """Farmers can register profile with valid token; role is automatically assigned by backend."""
    token = "mock_token_farmer_123"
    headers = {"Authorization": f"Bearer {token}"}
    payload = {
        "name": "Ramesh Patil",
        "email": "ramesh@example.com",
        "mobile": "9876543210",
        "village": "Niphad",
        "district": "Nashik",
        "state": "Maharashtra",
        "role": "admin",  # Attacker attempts to forge admin role - MUST be ignored/overridden!
    }
    res = auth_client.post("/api/auth/register", json=payload, headers=headers)
    assert res.status_code == 201
    data = res.get_json()
    assert data["success"] is True
    user = data["data"]["user"]
    assert user["uid"] == "farmer_123"
    assert user["name"] == "Ramesh Patil"
    # CRITICAL: Backend must enforce role='farmer' regardless of client input
    assert user["role"] == "farmer"
    assert user["status"] == "active"


def test_duplicate_registration_rejected(auth_client):
    """Duplicate registrations for the same account must be rejected with 409."""
    create_farmer_profile(
        uid="existing_farmer",
        email="existing@example.com",
        name="Existing Farmer",
        mobile="9876543210",
    )
    headers = {"Authorization": "Bearer mock_token_existing_farmer"}
    payload = {
        "name": "Existing Farmer",
        "email": "existing@example.com",
        "mobile": "9876543210",
    }
    res = auth_client.post("/api/auth/register", json=payload, headers=headers)
    assert res.status_code == 409
    assert "already exists" in res.get_json()["error"]


def test_farmer_profile_retrieval(auth_client):
    """Authenticated active farmer can retrieve their own profile."""
    create_farmer_profile(
        uid="farmer_profile_test",
        email="test_profile@example.com",
        name="Profile Test Farmer",
        mobile="9123456789",
        village="Yeola",
        district="Nashik",
    )
    headers = {"Authorization": "Bearer mock_token_farmer_profile_test"}
    res = auth_client.get("/api/auth/profile", headers=headers)
    assert res.status_code == 200
    data = res.get_json()
    assert data["success"] is True
    assert data["data"]["user"]["name"] == "Profile Test Farmer"
    assert data["data"]["user"]["role"] == "farmer"


def test_farmer_cannot_access_admin_portal(auth_client):
    """Farmers must be blocked with 403 Forbidden when attempting to access admin APIs."""
    create_farmer_profile(
        uid="regular_farmer",
        email="regular@example.com",
        name="Regular Farmer",
        mobile="9876543210",
    )
    headers = {"Authorization": "Bearer mock_token_regular_farmer"}
    res = auth_client.get("/api/auth/admin/verify", headers=headers)
    assert res.status_code == 403
    assert "Administrator privileges required" in res.get_json()["error"]

    res_list = auth_client.get("/api/admin/farmers", headers=headers)
    assert res_list.status_code == 403


def test_admin_verification_and_farmer_management(auth_client):
    """Admin can verify credentials, list registered farmers, and toggle farmer status."""
    create_admin_user(email="admin@agrisora.app", password="SecretPassword123", name="Super Admin")
    admin_headers = {"Authorization": "Bearer mock_token_admin_admin"}

    # 1. Admin Verification
    res_verify = auth_client.get("/api/auth/admin/verify", headers=admin_headers)
    assert res_verify.status_code == 200
    assert res_verify.get_json()["data"]["admin"] is True

    # 2. Populate sample farmers
    create_farmer_profile(uid="farmer_one", email="one@farm.com", name="Farmer One", mobile="9876500001")
    create_farmer_profile(uid="farmer_two", email="two@farm.com", name="Farmer Two", mobile="9876500002")

    # 3. Admin lists farmers
    res_list = auth_client.get("/api/admin/farmers", headers=admin_headers)
    assert res_list.status_code == 200
    farmers = res_list.get_json()["data"]["farmers"]
    assert len(farmers) == 2

    # 4. Admin deactivates farmer_two
    res_deactivate = auth_client.patch(
        "/api/admin/farmers/farmer_two/status",
        json={"status": "disabled"},
        headers=admin_headers,
    )
    assert res_deactivate.status_code == 200
    assert res_deactivate.get_json()["data"]["user"]["status"] == "disabled"

    # 5. Disabled farmer tries to access profile -> MUST be denied 403
    farmer_two_headers = {"Authorization": "Bearer mock_token_farmer_two"}
    res_blocked = auth_client.get("/api/auth/profile", headers=farmer_two_headers)
    assert res_blocked.status_code == 403
    assert "deactivated" in res_blocked.get_json()["error"]
