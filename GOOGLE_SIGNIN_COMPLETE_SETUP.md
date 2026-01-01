# Google Sign-In Complete Setup Guide

## Ab Kya Karna Hai?

Google Sign-In enable ho gaya hai, ab do important steps complete karni hain:

---

## ✅ Step 1: Android ke liye SHA-1 Fingerprint Add Karein

### Method 1: Android Studio se (Easiest)

1. **Android Studio** open karein
2. Right side mein **Gradle** tab open karein
3. Navigate karein: `city_guide_app` → `android` → `Tasks` → `android` → `signingReport`
4. **signingReport** pe double-click karein
5. Output mein **SHA1:** ke neeche fingerprint dikhega
6. Fingerprint copy karein (format: `XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX`)

### Method 2: Command Line se (Agar Java installed hai)

**Windows PowerShell:**
```powershell
cd android
.\gradlew signingReport
```

**Ya directly keytool se:**
```powershell
keytool -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
```

Output mein **SHA1:** ke neeche fingerprint milega.

### Method 3: Flutter Command se (Agar Java setup hai)

```bash
cd android
flutter build apk --debug
```

Phir:
```bash
keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
```

### Firebase Console mein Add Karein:

1. Firebase Console → **Project Settings** (gear icon) pe jayein
2. Scroll down karein to **"Your apps"** section
3. Android app (**city_guide_app**) pe click karein
4. **"Add fingerprint"** button pe click karein
5. SHA-1 fingerprint paste karein
6. **Save** click karein

**Important:** Debug keystore ke liye ek SHA-1, aur Release keystore ke liye alag SHA-1 add karna hoga (jab release build banayenge).

---

## ✅ Step 2: iOS ke liye GoogleService-Info.plist Download Karein

### Firebase Console se:

1. Firebase Console → **Project Settings** (gear icon) pe jayein
2. **"Your apps"** section mein iOS app (**city_guide_app**) pe jayein
3. **"GoogleService-Info.plist"** button pe click karein (download icon)
4. File download ho jayegi

### File ko Project mein Add Karein:

1. Downloaded `GoogleService-Info.plist` file ko copy karein
2. `ios/Runner/` folder mein paste karein
3. Xcode mein file ko project mein add karein (agar Xcode use kar rahe hain)

**Ya manually:**
- File ko `ios/Runner/GoogleService-Info.plist` location pe copy karein

---

## ✅ Step 3: Updated google-services.json Download Karein (Android)

SHA-1 fingerprint add karne ke baad:

1. Firebase Console → **Project Settings** → **Your apps** → Android app
2. **"Download google-services.json"** button pe click karein
3. Purani `android/app/google-services.json` file ko replace karein
4. **Important:** File mein ab `oauth_client` section hoga with Google Sign-In client IDs

---

## ✅ Step 4: Web Client ID Update Karein (Web ke liye)

Agar web platform bhi use karna hai:

1. Firebase Console → **Authentication** → **Sign-in method** → **Google**
2. **Web client ID** copy karein
3. `web/index.html` file mein update karein:
   ```html
   <meta name="google-signin-client_id" content="YOUR_WEB_CLIENT_ID_HERE.apps.googleusercontent.com">
   ```

---

## ✅ Step 5: Verification

### Android:
1. App ko rebuild karein: `flutter clean && flutter pub get`
2. App run karein: `flutter run`
3. Google Sign-In try karein

### iOS:
1. `GoogleService-Info.plist` file verify karein ke `ios/Runner/` folder mein hai
2. Xcode se app run karein (agar iOS device/emulator hai)

---

## ⚠️ Important Notes:

1. **Debug vs Release Keystore:**
   - Debug keystore: Development ke liye (default)
   - Release keystore: Production ke liye (alag SHA-1 hoga)
   - Dono ke SHA-1 fingerprints Firebase mein add karein

2. **OAuth Client IDs:**
   - SHA-1 add karne ke baad Firebase automatically OAuth clients create karta hai
   - Updated `google-services.json` download karna zaroori hai

3. **Testing:**
   - Pehle debug build se test karein
   - Release build banane se pehle release keystore ka SHA-1 add karein

---

## 🔧 Troubleshooting:

### SHA-1 nahi mil raha?
- Java/JDK install karein
- Android Studio se Gradle signingReport use karein (easiest method)

### Google Sign-In still not working?
- `google-services.json` updated hai ya nahi check karein
- App ko clean build karein: `flutter clean && flutter pub get && flutter run`
- Firebase Console mein OAuth clients properly created hain ya nahi verify karein

### iOS mein issue?
- `GoogleService-Info.plist` file `ios/Runner/` folder mein hai ya nahi check karein
- Xcode mein file properly linked hai ya nahi verify karein

---

## 📝 Next Steps:

1. ✅ SHA-1 fingerprint add karein (Android)
2. ✅ GoogleService-Info.plist download karein (iOS)
3. ✅ Updated google-services.json download karein (Android)
4. ✅ Web Client ID update karein (agar web use karna hai)
5. ✅ App test karein

Setup complete hone ke baad Google Sign-In properly kaam karega! 🎉

