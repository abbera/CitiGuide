# 📱 City Guide Mobile Application

Flutter + Dart + Firebase | MVC Architecture

## 🚀 Project Setup

### Prerequisites
- Flutter SDK (3.9.2 or higher)
- Dart SDK
- Firebase Account
- Android Studio / VS Code
- Git

### Installation Steps

1. **Dependencies Install Karein:**
   ```bash
   flutter pub get
   ```

2. **Firebase Setup:**
   - Firebase Console se project create karein
   - `google-services.json` (Android) aur `GoogleService-Info.plist` (iOS) download karein
   - Android: `android/app/google-services.json` mein copy karein
   - iOS: `ios/Runner/GoogleService-Info.plist` mein copy karein

3. **Google Maps API Key:**
   - Google Cloud Console se API key generate karein
   - `lib/config/constants.dart` mein `googleMapsApiKey` update karein
   - Android: `android/app/src/main/AndroidManifest.xml` mein API key add karein
   - iOS: `ios/Runner/AppDelegate.swift` mein API key add karein

4. **Run Application:**
   ```bash
   flutter run
   ```

## 📁 Project Structure

```
lib/
├── config/          # Configuration files (theme, routes, constants)
├── models/          # Data models
├── views/           # UI screens
├── controllers/     # Business logic & state management
├── services/        # Firebase & API services
├── utils/           # Helper functions & validators
└── widgets/         # Reusable widgets
```

## 🎨 Design Guidelines

### Colors
- Primary Blue: #4285F4
- Light Blue: #C4D9FC
- Very Light Blue: #ECF3FE
- Cream: #FFF7E8
- Light Yellow: #FEE6B7
- Accent Yellow: #FBAE17

### Font
- Inter (Regular, Medium, Bold)

## 🔧 Features

- User Registration & Authentication
- Email OTP Login
- City Selection
- Attraction Listings
- Detailed Attraction Information
- Maps & Directions
- Reviews & Ratings
- Search & Filters
- User Profile Management
- Admin Dashboard

## 📝 Notes

- Project MVC architecture follow karti hai
- Firebase Authentication, Firestore, aur Storage use hota hai
- Google Maps integration hai
- Provider state management use hota hai

## 👨‍💻 Development

Project abhi setup stage mein hai. Features gradually add kiye jayenge.
