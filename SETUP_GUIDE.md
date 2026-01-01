# 🚀 City Guide App - Setup Guide

## Prerequisites

1. **Flutter SDK** (3.9.2 ya higher)
   ```bash
   flutter --version
   ```

2. **Android Studio** ya **VS Code** with Flutter extensions

3. **Firebase Account** - [Firebase Console](https://console.firebase.google.com/)

4. **Google Cloud Account** - Google Maps API key ke liye

## Step 1: Dependencies Install Karein

```bash
flutter pub get
```

## Step 2: Firebase Setup

### 2.1 Firebase Project Create Karein

1. [Firebase Console](https://console.firebase.google.com/) mein jayein
2. "Add project" click karein
3. Project name enter karein (e.g., "City Guide")
4. Google Analytics enable/disable karein (optional)
5. Project create karein

### 2.2 Android App Add Karein

1. Firebase project mein "Add app" → Android select karein
2. Package name enter karein: `com.cityguide.city_guide_app`
3. App nickname (optional)
4. `google-services.json` download karein
5. `google-services.json` ko `android/app/` folder mein copy karein

### 2.3 iOS App Add Karein (agar iOS develop karna hai)

1. Firebase project mein "Add app" → iOS select karein
2. Bundle ID enter karein
3. `GoogleService-Info.plist` download karein
4. `GoogleService-Info.plist` ko `ios/Runner/` folder mein copy karein

### 2.4 Firebase Services Enable Karein

1. **Authentication:**
   - Firebase Console → Authentication → Get Started
   - Sign-in method enable karein:
     - Email/Password
     - (Optional) Phone, Google, etc.

2. **Firestore Database:**
   - Firebase Console → Firestore Database → Create Database
   - Start in test mode (baad mein security rules update karein)
   - Location select karein

3. **Storage:**
   - Firebase Console → Storage → Get Started
   - Start in test mode
   - Location select karein

## Step 3: Google Maps API Key Setup

### 3.1 API Key Generate Karein

1. [Google Cloud Console](https://console.cloud.google.com/) mein jayein
2. Project select karein (ya naya project create karein)
3. APIs & Services → Credentials
4. "Create Credentials" → "API Key"
5. API key copy karein

### 3.2 Maps SDK Enable Karein

1. Google Cloud Console → APIs & Services → Library
2. "Maps SDK for Android" enable karein
3. "Maps SDK for iOS" enable karein (agar iOS develop karna hai)
4. "Geocoding API" enable karein
5. "Places API" enable karein (optional)

### 3.3 API Key Configure Karein

**Android:**
1. `android/app/src/main/AndroidManifest.xml` mein:
   ```xml
   <meta-data
       android:name="com.google.android.geo.API_KEY"
       android:value="YOUR_API_KEY_HERE"/>
   ```

**iOS (agar iOS develop karna hai):**
1. `ios/Runner/AppDelegate.swift` mein:
   ```swift
   GMSServices.provideAPIKey("YOUR_API_KEY_HERE")
   ```

**Constants File:**
1. `lib/config/constants.dart` mein:
   ```dart
   static const String googleMapsApiKey = 'YOUR_API_KEY_HERE';
   ```

## Step 4: Android Build Configuration

### 4.1 Minimum SDK Version

`android/app/build.gradle.kts` mein check karein:
```kotlin
minSdk = 21  // ya higher
```

### 4.2 Google Services Plugin

`android/build.gradle.kts` mein check karein:
```kotlin
dependencies {
    classpath("com.google.gms:google-services:4.4.0")
}
```

`android/app/build.gradle.kts` mein check karein:
```kotlin
plugins {
    id("com.google.gms.google-services")
}
```

## Step 5: Run Application

```bash
# Connected device check karein
flutter devices

# App run karein
flutter run

# Ya specific device par
flutter run -d <device-id>
```

## Step 6: Project Structure Verify Karein

```
lib/
├── config/
│   ├── theme.dart          ✅
│   ├── constants.dart      ✅
│   └── routes.dart         ✅
├── models/                 (abhi empty)
├── views/                  (abhi empty)
├── controllers/            (abhi empty)
├── services/
│   └── firebase_service.dart ✅
├── utils/
│   └── validators.dart     ✅
└── widgets/                (abhi empty)
```

## Common Issues & Solutions

### Issue 1: Firebase Not Initialized
**Solution:** `google-services.json` file check karein ke `android/app/` folder mein hai

### Issue 2: Google Maps Not Showing
**Solution:** 
- API key verify karein
- API restrictions check karein (Android app restrictions add karein)
- Billing enable karein (Google Maps requires billing)

### Issue 3: Build Errors
**Solution:**
```bash
flutter clean
flutter pub get
flutter run
```

### Issue 4: Permission Denied
**Solution:** AndroidManifest.xml mein permissions check karein

## Next Steps

1. ✅ Firebase setup complete
2. ✅ Google Maps API key configure
3. ⏭️ Login/Register screens create karein
4. ⏭️ Email OTP login implement karein
5. ⏭️ City selection screen
6. ⏭️ Attraction listing screens
7. ⏭️ Profile management

## Resources

- [Flutter Documentation](https://docs.flutter.dev/)
- [Firebase Documentation](https://firebase.google.com/docs)
- [Google Maps Flutter Plugin](https://pub.dev/packages/google_maps_flutter)
- [Provider State Management](https://pub.dev/packages/provider)

---

**Note:** API keys ko kabhi bhi Git mein commit mat karein. `.gitignore` file mein add karein.

