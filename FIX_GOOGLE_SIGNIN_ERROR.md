# 🔧 Fix Google Sign-In Error 401: invalid_client

## Problem:
- `google-services.json` mein `oauth_client` empty hai
- `web/index.html` mein Web Client ID placeholder hai

## Solution (2 Steps):

---

## ✅ Step 1: Updated google-services.json Download Karein

### Firebase Console se:

1. **Firebase Console** open karein: https://console.firebase.google.com/
2. Project select karein: **City Guide Mobile Application**
3. Left sidebar se **Project Settings** (gear icon) pe click karein
4. **"Your apps"** section mein **Android app** (`city_guide_app`) pe click karein
5. **"Download google-services.json"** button pe click karein
6. Downloaded file ko open karein aur verify karein ke `oauth_client` section mein data hai (empty nahi hai)
7. Purani file ko replace karein:
   - Downloaded file ko copy karein
   - `android/app/google-services.json` pe paste karein (purani file replace karein)

**Important:** Updated file mein `oauth_client` array mein Google Sign-In client IDs hongi, jo SHA-1 fingerprint add karne ke baad automatically create hui hain.

---

## ✅ Step 2: Web Client ID Update Karein

### Firebase Console se Web Client ID Copy Karein:

**Method 1: Authentication Settings se (Easiest)**
1. Firebase Console → **Authentication** → **Sign-in method**
2. **Google** provider pe click karein
3. **"Web client ID"** field mein value dikhegi
4. Puri Client ID copy karein (format: `851116198982-xxxxxxxxxxxx.apps.googleusercontent.com`)

**Method 2: Google Cloud Console se**
1. [Google Cloud Console](https://console.cloud.google.com/) open karein
2. Project select karein: **city-guide-mobile-application**
3. **APIs & Services** → **Credentials** pe jayein
4. **OAuth 2.0 Client IDs** section mein **Web client (Firebase)** wala dhundhein
5. **Client ID** copy karein

### web/index.html Update Karein:

1. `web/index.html` file open karein
2. Line 42 pe yeh line hai:
   ```html
   <meta name="google-signin-client_id" content="YOUR_WEB_CLIENT_ID_HERE.apps.googleusercontent.com">
   ```
3. `YOUR_WEB_CLIENT_ID_HERE.apps.googleusercontent.com` ko apni actual Client ID se replace karein
4. Example:
   ```html
   <meta name="google-signin-client_id" content="851116198982-abcdefghijklmnopqrstuvwxyz.apps.googleusercontent.com">
   ```

---

## ✅ Step 3: App Rebuild Karein

1. App ko stop karein (agar chal rahi hai)
2. Terminal mein yeh commands run karein:
   ```bash
   flutter clean
   flutter pub get
   flutter run
   ```

---

## ✅ Verification:

1. App run karein
2. Login page pe **"Continue with Google"** button pe click karein
3. Google Sign-In popup properly open hona chahiye
4. Error 401: invalid_client resolve ho jana chahiye

---

## ⚠️ Important Notes:

- **Updated `google-services.json` download karna zaroori hai** - SHA-1 add karne ke baad Firebase automatically OAuth clients create karta hai, lekin file manually update nahi hoti
- **Web Client ID** Firebase Console se copy karein, kisi aur source se nahi
- Dono files update karne ke baad app ko rebuild karein

---

## 🔍 Troubleshooting:

### Agar error abhi bhi aa raha hai:

1. **Verify karein:**
   - `google-services.json` updated hai (oauth_client empty nahi hai)
   - `web/index.html` mein actual Web Client ID hai (placeholder nahi hai)

2. **App clean build karein:**
   ```bash
   flutter clean
   flutter pub get
   flutter run
   ```

3. **Browser cache clear karein** (agar web pe test kar rahe hain)

4. **Firebase Console verify karein:**
   - SHA-1 fingerprint properly add hai
   - Google Sign-In provider enabled hai
   - OAuth clients created hain

---

## ✅ Summary:

1. ✅ Updated `google-services.json` download karein (Firebase Console se)
2. ✅ Web Client ID copy karein (Firebase Console se)
3. ✅ `web/index.html` update karein
4. ✅ App rebuild karein

Ye steps complete karne ke baad Google Sign-In properly kaam karega! 🎉

