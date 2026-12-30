"""يفعّل Google Services و minSdk 23 والتوقيع الاختياري بعد flutter create."""
import pathlib
import re

PLUGIN_ID = "com.google.gms.google-services"

# settings
for name in ("android/settings.gradle.kts", "android/settings.gradle"):
    p = pathlib.Path(name)
    if not p.exists():
        continue
    s = p.read_text()
    if PLUGIN_ID not in s:
        if name.endswith(".kts"):
            s = re.sub(r'(id\("org\.jetbrains\.kotlin\.android"\)[^\n]*\n)',
                       r'\1    id("com.google.gms.google-services") version "4.4.2" apply false\n', s, count=1)
        else:
            s = re.sub(r'(id "org\.jetbrains\.kotlin\.android"[^\n]*\n)',
                       r'\1    id "com.google.gms.google-services" version "4.4.2" apply false\n', s, count=1)
    p.write_text(s)

SIGNING = '''
// توقيع النسخة (اختياري): يُفعَّل فقط عند وجود Secrets الخاصة بالمفتاح
if (System.getenv("KS_PATH") != null) {
    android {
        signingConfigs {
            create("upload") {
                storeFile = file(System.getenv("KS_PATH"))
                storePassword = System.getenv("KS_PASS")
                keyAlias = System.getenv("KS_ALIAS")
                keyPassword = System.getenv("KS_KEYPASS")
            }
        }
        buildTypes {
            getByName("release") {
                signingConfig = signingConfigs.getByName("upload")
            }
        }
    }
}
'''

# app/build
for name in ("android/app/build.gradle.kts", "android/app/build.gradle"):
    p = pathlib.Path(name)
    if not p.exists():
        continue
    s = p.read_text()
    if PLUGIN_ID not in s:
        if name.endswith(".kts"):
            s = re.sub(r'(id\("dev\.flutter\.flutter-gradle-plugin"\)[^\n]*\n)',
                       r'\1    id("com.google.gms.google-services")\n', s, count=1)
        else:
            s = re.sub(r'(id "dev\.flutter\.flutter-gradle-plugin"[^\n]*\n)',
                       r'\1    id "com.google.gms.google-services"\n', s, count=1)
    s = re.sub(r'minSdk(Version)?\s*=\s*flutter\.minSdkVersion', 'minSdk = 23', s)
    s = re.sub(r'minSdkVersion\s+flutter\.minSdkVersion', 'minSdkVersion 23', s)
    if name.endswith(".kts") and "KS_PATH" not in s:
        s += SIGNING
    p.write_text(s)
