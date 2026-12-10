import re
import os

m = 'android/app/src/main/AndroidManifest.xml'
s = open(m, encoding='utf-8').read()
perms = ''.join(
    '    <uses-permission android:name="android.permission.%s"/>\n' % p
    for p in ['VIBRATE', 'SYSTEM_ALERT_WINDOW', 'FOREGROUND_SERVICE',
              'FOREGROUND_SERVICE_SPECIAL_USE', 'POST_NOTIFICATIONS',
              'WAKE_LOCK', 'RECEIVE_BOOT_COMPLETED',
              'MANAGE_EXTERNAL_STORAGE', 'READ_EXTERNAL_STORAGE',
              'WRITE_EXTERNAL_STORAGE']
)
tts = '<intent><action android:name="android.intent.action.TTS_SERVICE"/></intent>'
svc = '''        <service android:name="flutter.overlay.window.flutter_overlay_window.OverlayService" android:exported="false" android:foregroundServiceType="specialUse">
            <property android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE" android:value="floating rafik counter button"/>
        </service>
        <service android:name="id.flutter.flutter_background_service.BackgroundService" android:foregroundServiceType="specialUse">
            <property android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE" android:value="dhikr message on unlock"/>
        </service>
    </application>'''

s = re.sub(r'android:label="[^"]*"', 'android:label="رَفِيق Rafik"', s, count=1)
s = re.sub(r'\s*android:extractNativeLibs="[^"]*"', '', s)
s = s.replace('<application', perms + '    <application android:extractNativeLibs="true"', 1)
s = s.replace('</application>', svc, 1)

if '<queries>' in s:
    s = s.replace('<queries>', '<queries>\n        ' + tts, 1)
else:
    s = s.replace('</manifest>', '    <queries>\n        ' + tts + '\n    </queries>\n</manifest>', 1)
open(m, 'w', encoding='utf-8').write(s)

g = 'android/app/build.gradle'
t = open(g, encoding='utf-8').read()
t2 = re.sub(r'minSdk(Version)?\s*=?\s*flutter\.minSdkVersion', 'minSdk = 24', t)
if t2 == t:
    print('WARNING: minSdk pattern not found')

# 1. حذف ملفات المحاكيات + الإبقاء على العربية والإنجليزية فقط
if 'abiFilters' not in t2:
    default_extra = '''defaultConfig {
        resConfigs "ar", "en"
        ndk {
            abiFilters 'arm64-v8a', 'armeabi-v7a'
        }
'''
    t2 = re.sub(r'defaultConfig\s*\{', default_extra, t2, count=1)
    print('ABI filters and resConfigs added')

# 2. تفعيل ضغط الكود وحذف الموارد غير المستخدمة لتقليل حجم التطبيق
shrink_block = '''        release {
            minifyEnabled true
            shrinkResources true
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
'''
if 'minifyEnabled' not in t2:
    t2 = re.sub(r'release\s*\{', shrink_block, t2, count=1)
    print('Code shrinking enabled')

open(g, 'w', encoding='utf-8').write(t2)

# إنشاء قواعد حماية لخدمات الخلفية والزر العائم من الحذف أثناء الضغط
proguard_path = 'android/app/proguard-rules.pro'
with open(proguard_path, 'w', encoding='utf-8') as pf:
    pf.write('-keep class id.flutter.flutter_background_service.** { *; }\n')
    pf.write('-keep class flutter.overlay.window.** { *; }\n')
print('proguard rules written')

b = 'android/build.gradle'
if os.path.exists(b):
    r = open(b, encoding='utf-8').read()
    if 'RAFIK_STDLIB_FIX' not in r:
        r += '''

// RAFIK_STDLIB_FIX
subprojects {
    configurations.all {
        resolutionStrategy {
            force "org.jetbrains.kotlin:kotlin-stdlib:1.9.24"
            force "org.jetbrains.kotlin:kotlin-stdlib-jdk7:1.9.24"
            force "org.jetbrains.kotlin:kotlin-stdlib-jdk8:1.9.24"
        }
    }
}
'''
        open(b, 'w', encoding='utf-8').write(r)
        print('stdlib fix added')
else:
    print('WARNING: android/build.gradle not found')
print('android patched')
