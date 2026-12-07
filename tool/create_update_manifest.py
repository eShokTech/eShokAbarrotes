#!/usr/bin/env python3
"""Create the public metadata file attached to an internal Android release."""

import argparse
import hashlib
import json
import os
from datetime import datetime, timezone
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument("--apk", required=True)
parser.add_argument("--tag", required=True)
parser.add_argument("--version", required=True)
parser.add_argument("--version-code", required=True, type=int)
parser.add_argument(
    "--channel", choices=("stable", "beta", "development"), default="development"
)
parser.add_argument("--output", required=True)
args = parser.parse_args()

apk_path = Path(args.apk)
if not apk_path.is_file():
    raise SystemExit(f"APK not found: {apk_path}")
if args.version_code <= 0:
    raise SystemExit("version-code must be positive")

digest = hashlib.sha256()
with apk_path.open("rb") as apk:
    for chunk in iter(lambda: apk.read(1024 * 1024), b""):
        digest.update(chunk)

manifest = {
    "schemaVersion": 1,
    "applicationId": "com.eshoktech.eshok_abarrotes",
    "version": args.version,
    "versionCode": args.version_code,
    "channel": args.channel,
    "minSupportedVersionCode": 1,
    "apkUrl": (
        "https://github.com/eShokTech/eShokAbarrotes/releases/download/"
        f"{args.tag}/eshok-abarrotes.apk"
    ),
    "sha256": digest.hexdigest(),
    "sizeBytes": apk_path.stat().st_size,
    "releaseNotes": (
        f"Compilación automática del canal {args.channel}. "
        "Incluye los cambios del commit publicado en esta ejecución."
    ),
    "publishedAt": datetime.now(timezone.utc).isoformat().replace("+00:00", "Z"),
}

Path(args.output).write_text(
    json.dumps(manifest, ensure_ascii=False, indent=2) + os.linesep,
    encoding="utf-8",
)
print(f"Update manifest generated for {args.version} ({args.version_code}).")
