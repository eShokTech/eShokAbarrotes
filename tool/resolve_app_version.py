#!/usr/bin/env python3
"""Resolve the next visible version from the latest successfully published dev release."""
import argparse
import json
import os
import re
import subprocess
import tempfile
from pathlib import Path

def next_version(base, previous):
    if not re.fullmatch(r"\d+\.\d+\.\d+", base):
        raise SystemExit("Base version must contain exactly three numeric blocks.")
    sequence = 1
    if previous:
        match = re.fullmatch(re.escape(base) + r"\.(\d{3})", previous)
        if match:
            sequence = int(match.group(1)) + 1
    if sequence > 999:
        raise SystemExit("Sequence reached .999; explicit base-version change required.")
    return f"{base}.{sequence:03d}"

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--base", required=True)
    parser.add_argument("--output", required=True)
    args = parser.parse_args()
    previous = None
    releases = subprocess.run(["gh", "release", "list", "--limit", "100", "--json", "tagName,isPrerelease"], capture_output=True, text=True)
    if releases.returncode == 0:
        devs = [r for r in json.loads(releases.stdout) if r.get("isPrerelease") and re.fullmatch(r"dev-\d+", r.get("tagName", ""))]
        devs.sort(key=lambda r: int(r["tagName"][4:]), reverse=True)
        if devs:
            with tempfile.TemporaryDirectory(prefix="eshok-version-") as directory:
                downloaded = subprocess.run(["gh", "release", "download", devs[0]["tagName"], "--pattern", "eshok-abarrotes-update.json", "--dir", directory], capture_output=True, text=True)
                manifest = Path(directory, "eshok-abarrotes-update.json")
                if downloaded.returncode == 0 and manifest.exists():
                    previous = json.loads(manifest.read_text(encoding="utf-8")).get("version")
    version = next_version(args.base, previous)
    Path(args.output).write_text(f"APP_BUILD_NAME={version}\n", encoding="utf-8")
    print(version)
if __name__ == "__main__":
    main()
