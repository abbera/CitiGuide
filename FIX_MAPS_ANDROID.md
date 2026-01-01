# Maps Not Showing on Android - Fix Guide

## Problem
Maps show ho rahe hain web par lekin mobile (Android) par nahi show ho rahe.

## Solution

### Step 1: Google Cloud Console mein Maps SDK for Android Enable Karein

1. Google Cloud Console mein jayein: https://console.cloud.google.com/
2. Apna project select karein
3. **APIs & Services** → **Library** mein jayein
4. Search karein: "Maps SDK for Android"
5. **Maps SDK for Android** ko enable karein

### Step 2: API Key Verify Karein

1. **APIs & Services** → **Credentials** mein jayein
2. Apni API key select karein: `AIzaSyDxq2t5bqD_WO73O2MyFu3yTUvcpRN5G0A`
3. Verify karein ke ye APIs enabled hain:
   - ✅ **Maps SDK for Android** (ZAROORI)
   - ✅ **Maps JavaScript API** (web ke liye)
   - ✅ **Places API** (optional)

### Step 3: API Key Restrictions Check Karein

Agar API key par restrictions hain:

1. API key ko click karein
2. **Application restrictions** mein:
   - Agar **None** selected hai, to theek hai
   - Agar **HTTP referrers** selected hai, to Android ke liye kaam nahi karega
   - Android ke liye **Android apps** select karein aur package name add karein: `com.cityguide.city_guide_app`

### Step 4: Build Clean Karein

```bash
flutter clean
flutter pub get
flutter build apk --release
```

### Step 5: Test Karein

1. App install karein device par
2. Attraction detail screen open karein
3. Map check karein

## Important Notes

- **Billing Enable Karein**: Google Maps free tier limited hai, billing account enable karna zaroori hai
- **SHA-1 Fingerprint**: Agar API key restrictions laga rahe hain, to SHA-1 certificate fingerprint add karein
- **Package Name**: Package name verify karein: `com.cityguide.city_guide_app`

## Current API Keys

- **Web**: `AIzaSyDxq2t5bqD_WO73O2MyFu3yTUvcpRN5G0A` (web/index.html)
- **Android**: `AIzaSyDxq2t5bqD_WO73O2MyFu3yTUvcpRN5G0A` (AndroidManifest.xml)

Ab dono same API key use kar rahe hain, bas Google Cloud Console mein **Maps SDK for Android** enable karna hai.

## Troubleshooting

Agar abhi bhi map show nahi ho raha:

1. Logcat check karein: `flutter logs` ya Android Studio mein Logcat tab
2. Error messages dekhein:
   - "API key not valid" → API key verify karein
   - "This API key is not authorized" → Maps SDK for Android enable karein
3. Google Cloud Console mein API usage check karein
4. Billing account verify karein

