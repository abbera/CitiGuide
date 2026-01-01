# Google Maps API Key Setup Guide

## Problem
Map show nahi ho raha kyunke Google Maps API Key configure nahi hai.

## Solution

### Step 1: Google Cloud Console se API Key banayein

1. Google Cloud Console mein jayein: https://console.cloud.google.com/
2. Apna project select karein ya naya project banayein
3. **APIs & Services** → **Library** mein jayein
4. In APIs ko enable karein:
   - **Maps SDK for Android**
   - **Maps SDK for iOS** (agar iOS build karna hai)
   - **Places API** (optional, agar places search chahiye)

### Step 2: API Key banayein

1. **APIs & Services** → **Credentials** mein jayein
2. **Create Credentials** → **API Key** click karein
3. API Key copy karein

### Step 3: API Key ko Android mein add karein

**File:** `android/app/src/main/AndroidManifest.xml`

Line 54 pe jayein aur `YOUR_GOOGLE_MAPS_API_KEY` ko apni actual API key se replace karein:

```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="YOUR_ACTUAL_API_KEY_HERE"/>
```

### Step 4: API Key Restrictions (Recommended)

Security ke liye API key ko restrict karein:

1. Google Cloud Console → **Credentials** → Apni API key click karein
2. **Application restrictions** mein:
   - **Android apps** select karein
   - Package name add karein: `com.cityguide.city_guide_app`
   - SHA-1 certificate fingerprint add karein (debug aur release dono ke liye)

### Step 5: SHA-1 Certificate Fingerprint

Debug ke liye:
```bash
cd android
./gradlew signingReport
```

Release ke liye (agar keystore hai):
```bash
keytool -list -v -keystore android/app/keystore.jks -alias upload
```

### Step 6: iOS ke liye (agar iOS build karna hai)

**File:** `ios/Runner/AppDelegate.swift` ya `ios/Runner/AppDelegate.m`

```swift
GMSServices.provideAPIKey("YOUR_ACTUAL_API_KEY_HERE")
```

### Step 7: Build again

```bash
flutter clean
flutter pub get
flutter build apk --release
```

## Important Notes

1. **API Key ko git mein commit mat karein** - `.gitignore` mein add karein
2. **Billing enable karein** - Google Maps free tier limited hai
3. **API restrictions zaroor lagayein** - Security ke liye
4. **Debug aur Release dono ke liye** SHA-1 fingerprints add karein

## Testing

API key add karne ke baad:
1. App rebuild karein
2. Attraction detail screen mein map check karein
3. Admin attraction management mein map check karein

## Troubleshooting

Agar map abhi bhi show nahi ho raha:
1. Logcat check karein: `flutter logs`
2. API key restrictions verify karein
3. Package name verify karein
4. SHA-1 fingerprint verify karein
5. Billing account verify karein

