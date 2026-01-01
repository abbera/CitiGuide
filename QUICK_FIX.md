# ⚡ Quick Fix - Google Sign-In Error

## Problem:
`google-services.json` mein `oauth_client` empty hai (line 15)

## Solution:
Updated file Firebase Console se download karein.

## Steps:

1. **Firebase Console** open karein: https://console.firebase.google.com/
2. Project: **City Guide Mobile Application**
3. **Project Settings** (gear icon) → **Your apps** → **Android app**
4. **"Download google-services.json"** button click karein
5. Downloaded file ko `android/app/google-services.json` pe replace karein

## Verification:
Updated file mein `oauth_client` array empty nahi hoga, ismein Google Sign-In client IDs hongi.

## After Update:
```bash
flutter clean
flutter pub get
flutter run
```

Done! ✅

