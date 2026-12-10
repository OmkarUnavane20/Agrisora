#!/usr/bin/env python3
"""
Agrisora Admin Initialization Script
-------------------------------------
Securely initializes the single administrator account for Agrisora.
1. Creates or updates the administrator in Firebase Authentication.
2. Sets privileged Firebase Custom Claims: {"admin": True, "role": "admin"}.
3. Writes the administrator profile into Cloud Firestore at users/{uid}.
4. Never exposes passwords to source control or Flutter frontend.

Usage:
    python scripts/init_admin.py
    # Or non-interactive via flags:
    python scripts/init_admin.py --email admin@agrisora.app --password MySecurePassword123 --name "Agrisora Admin"
    # Or via environment variables:
    ADMIN_EMAIL=... ADMIN_PASSWORD=... python scripts/init_admin.py
"""

import argparse
import getpass
import os
import sys
from pathlib import Path

# Add backend directory to Python sys.path
backend_dir = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(backend_dir))

from services.firebase_service import create_admin_user, get_user_profile, init_firebase, is_mock_mode


def main():
    parser = argparse.ArgumentParser(description="Initialize Agrisora Administrator Account")
    parser.add_argument("--email", default=os.getenv("ADMIN_EMAIL", ""), help="Admin email address")
    parser.add_argument("--password", default=os.getenv("ADMIN_PASSWORD", ""), help="Admin password (min 8 chars)")
    parser.add_argument("--name", default="Agrisora Admin", help="Admin display name")
    args = parser.parse_args()

    print("==================================================================")
    print("            Agrisora - Admin Account Provisioning                ")
    print("==================================================================")

    init_firebase()
    if is_mock_mode():
        print("[WARNING] Firebase Service Account key not found in backend/serviceAccountKey.json.")
        print("[WARNING] Running in local mock mode. The admin user will be stored in memory.")
        print("          Place serviceAccountKey.json in backend/ to persist in live Firebase.\n")

    email = args.email.strip()
    if not email:
        email = input("Enter Administrator Email [admin@agrisora.app]: ").strip()
        if not email:
            email = "admin@agrisora.app"

    password = args.password
    if not password:
        while True:
            password = getpass.getpass("Enter Administrator Password (min 8 characters): ")
            if len(password) < 8:
                print("Error: Password must be at least 8 characters long.")
                continue
            confirm = getpass.getpass("Confirm Administrator Password: ")
            if password != confirm:
                print("Error: Passwords do not match. Please try again.")
                continue
            break

    name = args.name.strip() or "Agrisora Admin"

    print(f"\nProvisioning Administrator Account:")
    print(f" -> Email: {email}")
    print(f" -> Name : {name}")
    print(f" -> Role : admin (with Firebase custom claim 'admin: true')")

    success, result_uid, profile = create_admin_user(email=email, password=password, name=name)

    if success:
        print("\n[SUCCESS] Administrator account provisioned successfully!")
        print(f" -> UID             : {result_uid}")
        print(f" -> Custom Claims   : {{'admin': True, 'role': 'admin'}}")
        print(f" -> Firestore Record: users/{result_uid}")
        print(f" -> Status          : active")
        print("\nYou can now sign in using this account on the Agrisora Admin Portal.")
        print("==================================================================")
        sys.exit(0)
    else:
        print(f"\n[ERROR] Failed to provision administrator: {result_uid}")
        sys.exit(1)


if __name__ == "__main__":
    main()
