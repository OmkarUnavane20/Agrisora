"""Automatic USB ADB reverse port-forwarding bridge for local development."""

from __future__ import annotations

import logging
import os
import shutil
import subprocess
import threading
import time
from pathlib import Path
from typing import Dict, List, Optional

logger = logging.getLogger(__name__)

_watcher_started = False
_watcher_lock = threading.Lock()


def find_adb_executable() -> Optional[str]:
    """Locates the Android platform-tools adb binary on Windows, macOS, or Linux."""
    in_path = shutil.which("adb")
    if in_path:
        return in_path

    candidates: List[Path] = []
    local_app_data = os.getenv("LOCALAPPDATA")
    if local_app_data:
        candidates.append(Path(local_app_data) / "Android" / "Sdk" / "platform-tools" / "adb.exe")
    user_profile = os.getenv("USERPROFILE")
    if user_profile:
        candidates.append(Path(user_profile) / "AppData" / "Local" / "Android" / "Sdk" / "platform-tools" / "adb.exe")
    candidates.extend([
        Path(r"C:\Android\platform-tools\adb.exe"),
        Path.home() / "Library" / "Android" / "sdk" / "platform-tools" / "adb",
        Path.home() / "Android" / "Sdk" / "platform-tools" / "adb",
    ])
    for candidate in candidates:
        if candidate.is_file():
            return str(candidate)
    return None


def _list_connected_devices(adb_path: str) -> List[str]:
    """Returns serial IDs of Android devices/emulators currently in 'device' state."""
    try:
        res = subprocess.run(
            [adb_path, "devices"],
            capture_output=True,
            text=True,
            timeout=4,
            check=False,
        )
    except Exception:
        return []

    if res.returncode != 0:
        return []

    serials: List[str] = []
    for line in res.stdout.splitlines():
        parts = line.strip().split()
        if len(parts) >= 2 and parts[1] == "device":
            serials.append(parts[0])
    return serials


def sync_adb_reverse_for_port(port: int = 5000, adb_path: Optional[str] = None) -> Dict[str, bool]:
    """
    Ensures `adb -s <serial> reverse tcp:<port> tcp:<port>` is active for every connected
    physical device (so USB phones reach http://127.0.0.1:<port> seamlessly even after
    cable replugs or restarts). Skips emulator-* virtual devices where 10.0.2.2 is native.
    """
    resolved_adb = adb_path or find_adb_executable()
    if not resolved_adb:
        return {}

    target_spec = f"tcp:{int(port)}"
    results: Dict[str, bool] = {}

    for serial in _list_connected_devices(resolved_adb):
        if serial.startswith("emulator-"):
            continue
        try:
            existing = subprocess.run(
                [resolved_adb, "-s", serial, "reverse", "--list"],
                capture_output=True,
                text=True,
                timeout=4,
                check=False,
            )
            if existing.returncode == 0 and target_spec in existing.stdout:
                results[serial] = True
                continue

            applied = subprocess.run(
                [resolved_adb, "-s", serial, "reverse", target_spec, target_spec],
                capture_output=True,
                text=True,
                timeout=4,
                check=False,
            )
            ok = applied.returncode == 0
            results[serial] = ok
            if ok:
                logger.info("Auto-forwarded USB ADB reverse %s -> %s for device %s", target_spec, target_spec, serial)
        except Exception as exc:
            logger.debug("ADB reverse check failed for %s: %s", serial, exc)
            results[serial] = False

    return results


def start_usb_adb_watcher(port: int = 5000, interval_seconds: float = 4.0) -> bool:
    """
    Starts a lightweight background daemon thread keeping USB `adb reverse` active
    for as long as the local Flask development server runs.
    """
    global _watcher_started
    with _watcher_lock:
        if _watcher_started:
            return False
        if not find_adb_executable():
            return False
        _watcher_started = True

    # Apply immediately before spawning loop so first phone request works right away
    sync_adb_reverse_for_port(port)

    def _loop() -> None:
        while True:
            time.sleep(interval_seconds)
            try:
                sync_adb_reverse_for_port(port)
            except Exception:
                pass

    thread = threading.Thread(target=_loop, name="usb-adb-reverse-watcher", daemon=True)
    thread.start()
    return True
