#!/usr/bin/env python3
"""Prepare Android host for update installation and biometric authentication."""
from pathlib import Path
import xml.etree.ElementTree as ET

ANDROID_NS = "http://schemas.android.com/apk/res/android"
ET.register_namespace("android", ANDROID_NS)
manifest = Path("android/app/src/main/AndroidManifest.xml")
if not manifest.is_file():
    raise SystemExit("AndroidManifest.xml was not generated")
tree = ET.parse(manifest)
root = tree.getroot()
application = root.find("application")
if application is None:
    raise SystemExit("AndroidManifest.xml has no application element")
application.set(f"{{{ANDROID_NS}}}label", "eShokAbarrotes")
for permission in ("android.permission.REQUEST_INSTALL_PACKAGES", "android.permission.USE_BIOMETRIC"):
    if not any(node.tag == "uses-permission" and node.get(f"{{{ANDROID_NS}}}name") == permission for node in root):
        root.insert(list(root).index(application), ET.Element("uses-permission", {f"{{{ANDROID_NS}}}name": permission}))
tree.write(manifest, encoding="utf-8", xml_declaration=True)
activities = list(Path("android/app/src/main/kotlin").rglob("MainActivity.kt"))
if not activities:
    raise SystemExit("MainActivity.kt was not generated")
activities[0].write_text("package com.eshoktech.eshok_abarrotes\n\nimport io.flutter.embedding.android.FlutterFragmentActivity\n\nclass MainActivity : FlutterFragmentActivity()\n", encoding="utf-8")
print("Android host prepared for updates and biometrics.")
