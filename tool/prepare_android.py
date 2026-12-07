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
for permission in ("android.permission.REQUEST_INSTALL_PACKAGES", "android.permission.USE_BIOMETRIC", "android.permission.CAMERA"):
    if not any(node.tag == "uses-permission" and node.get(f"{{{ANDROID_NS}}}name") == permission for node in root):
        root.insert(list(root).index(application), ET.Element("uses-permission", {f"{{{ANDROID_NS}}}name": permission}))
tree.write(manifest, encoding="utf-8", xml_declaration=True)

# mobile_scanner 7.5.x requires Android API 23 or newer.
kotlin_gradle = Path("android/app/build.gradle.kts")
groovy_gradle = Path("android/app/build.gradle")
if kotlin_gradle.is_file():
    gradle_path = kotlin_gradle
    gradle_text = gradle_path.read_text(encoding="utf-8")
    gradle_text = gradle_text.replace("minSdk = flutter.minSdkVersion", "minSdk = 23")
elif groovy_gradle.is_file():
    gradle_path = groovy_gradle
    gradle_text = gradle_path.read_text(encoding="utf-8")
    gradle_text = gradle_text.replace("minSdkVersion flutter.minSdkVersion", "minSdkVersion 23")
else:
    raise SystemExit("Android app Gradle file was not generated")
if "minSdk = 23" not in gradle_text and "minSdkVersion 23" not in gradle_text:
    raise SystemExit("Could not enforce Android minSdk 23 for camera scanning")
gradle_path.write_text(gradle_text, encoding="utf-8")

activities = list(Path("android/app/src/main/kotlin").rglob("MainActivity.kt"))
if not activities:
    raise SystemExit("MainActivity.kt was not generated")
activities[0].write_text("package com.eshoktech.eshok_abarrotes\n\nimport io.flutter.embedding.android.FlutterFragmentActivity\n\nclass MainActivity : FlutterFragmentActivity()\n", encoding="utf-8")
print("Android host prepared for updates and biometrics.")
