import pathlib, re
g = pathlib.Path('android/app/build.gradle.kts'); s = g.read_text()
s = s.replace('compileOptions {', 'compileOptions {\n        isCoreLibraryDesugaringEnabled = true', 1)
s += '\ndependencies { coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4") }\n'
g.write_text(s)
m = pathlib.Path('android/app/src/main/AndroidManifest.xml'); s = m.read_text()
s = s.replace('<application', '<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>\n    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>\n    <queries><intent><action android:name="android.intent.action.TTS_SERVICE"/></intent></queries>\n    <application', 1)
p = 'com.dexterous.flutterlocalnotifications.'
s = s.replace('</application>', f'''<receiver android:exported="false" android:name="{p}ScheduledNotificationReceiver"/>
        <receiver android:exported="false" android:name="{p}ScheduledNotificationBootReceiver">
            <intent-filter><action android:name="android.intent.action.BOOT_COMPLETED"/><action android:name="android.intent.action.MY_PACKAGE_REPLACED"/></intent-filter>
        </receiver>
    </application>''')
s = re.sub(r'android:label="[^"]*"', 'android:label="Heavenly Food"', s)
m.write_text(s)

# --- Play Store: package name, target API level and upload-key signing ---
def swap(s, old, new):
    assert s.count(old) == 1, f'Flutter template changed, not found: {old}'
    return s.replace(old, new)

s = g.read_text()
s = swap(s, 'applicationId = "com.heavenlyfood.heavenly_food"', 'applicationId = "com.heavenlyfood.app"')
s = swap(s, 'targetSdk = flutter.targetSdkVersion', 'targetSdk = 36')
s = swap(s, 'buildTypes {', '''signingConfigs {
        create("upload") {
            storeFile = file(System.getenv("KEYSTORE_FILE"))
            storePassword = System.getenv("KEYSTORE_PASSWORD")
            keyAlias = "upload"
            keyPassword = System.getenv("KEYSTORE_PASSWORD")
        }
    }

    buildTypes {''')
s = swap(s, 'signingConfig = signingConfigs.getByName("debug")', 'signingConfig = signingConfigs.getByName("upload")')
g.write_text(s)
