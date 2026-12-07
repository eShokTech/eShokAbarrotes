#!/usr/bin/env python3
"""Apply the Android-only update installation permission to a fresh Flutter host."""

from pathlib import Path
import xml.etree.ElementTree as ET

ANDROID_NS = "http://schemas.android.com/apk/res/android"
ET.register_namespace("android", ANDROID_NS)

manifest_path = Path("android/app/src/main/AndroidManifest.xml")
if not manifest_path.is_file():
    raise SystemExit("Flutter did not generate android/app/src/main/AndroidManifest.xml")

tree = ET.parse(manifest_path)
root = tree.getroot()
permission_name = "android.permission.REQUEST_INSTALL_PACKAGES"
permission_tag = "uses-permission"
already_declared = any(
    node.tag == permission_tag
    and node.get(f"{{{ANDROID_NS}}}name") == permission_name
    for node in root
)
if not already_declared:
    permission = ET.Element(
        permission_tag,
        {f"{{{ANDROID_NS}}}name": permission_name},
    )
    application = root.find("application")
    if application is None:
        raise SystemExit("AndroidManifest.xml has no application element")
    root.insert(list(root).index(application), permission)

application = root.find("application")
if application is None:
    raise SystemExit("AndroidManifest.xml has no application element")
application.set(f"{{{ANDROID_NS}}}label", "eShokAbarrotes")

tree.write(manifest_path, encoding="utf-8", xml_declaration=True)
print("Android manifest prepared: update-install permission and app label.")
