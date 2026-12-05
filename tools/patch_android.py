"""Patch the generated Android project: permissions and app label."""
import re

MANIFEST = "android/app/src/main/AndroidManifest.xml"

PERMS = """    <uses-permission android:name="android.permission.INTERNET"/>
    <queries>
        <intent>
            <action android:name="android.intent.action.VIEW"/>
            <data android:scheme="https"/>
        </intent>
    </queries>
"""

s = open(MANIFEST, encoding="utf8").read()
if "android.permission.INTERNET" not in s:
    s = s.replace("<application", PERMS + "    <application", 1)
s = re.sub(r'android:label="[^"]*"', 'android:label="صائد الألعاب"', s, count=1)
open(MANIFEST, "w", encoding="utf8").write(s)
print("patched")
