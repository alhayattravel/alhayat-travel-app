"""صلاحية الإنترنت + queries لـ url_launcher + اسم التطبيق."""
import pathlib
import re

p = pathlib.Path("android/app/src/main/AndroidManifest.xml")
s = p.read_text()
if "<queries>" not in s:
    s = s.replace("<application", """<uses-permission android:name="android.permission.INTERNET"/>
    <queries>
        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>
        <intent><action android:name="android.support.customtabs.action.CustomTabsService"/></intent>
    </queries>
    <application""", 1)
s = re.sub(r'android:label="[^"]*"', 'android:label="ALHAYAT TRAVEL"', s, count=1)
p.write_text(s)
