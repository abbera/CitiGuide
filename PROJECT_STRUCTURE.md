# 📁 Project Structure

## Directory Overview

```
e-project/
├── android/                 # Android platform-specific code
├── ios/                     # iOS platform-specific code
├── lib/                     # Main application code
│   ├── config/              # Configuration files
│   │   ├── theme.dart       # App theme & colors
│   │   ├── constants.dart   # App constants & API keys
│   │   └── routes.dart      # Route definitions
│   ├── models/              # Data models (Firestore documents)
│   │   ├── user_model.dart
│   │   ├── city_model.dart
│   │   ├── attraction_model.dart
│   │   └── review_model.dart
│   ├── views/               # UI Screens (View layer)
│   │   ├── auth/
│   │   │   ├── login_screen.dart
│   │   │   ├── register_screen.dart
│   │   │   └── email_otp_login_screen.dart
│   │   ├── home/
│   │   │   └── home_screen.dart
│   │   ├── city/
│   │   │   ├── city_selection_screen.dart
│   │   │   └── city_list_screen.dart
│   │   ├── attraction/
│   │   │   ├── attraction_list_screen.dart
│   │   │   └── attraction_detail_screen.dart
│   │   ├── profile/
│   │   │   ├── profile_screen.dart
│   │   │   └── edit_profile_screen.dart
│   │   └── admin/
│   │       └── admin_dashboard_screen.dart
│   ├── controllers/         # Business logic (Controller layer)
│   │   ├── auth_controller.dart
│   │   ├── city_controller.dart
│   │   ├── attraction_controller.dart
│   │   └── profile_controller.dart
│   ├── services/            # External services
│   │   ├── firebase_service.dart
│   │   ├── auth_service.dart
│   │   ├── storage_service.dart
│   │   └── maps_service.dart
│   ├── utils/               # Helper functions
│   │   ├── validators.dart
│   │   ├── helpers.dart
│   │   └── extensions.dart
│   ├── widgets/             # Reusable widgets
│   │   ├── custom_button.dart
│   │   ├── custom_text_field.dart
│   │   ├── attraction_card.dart
│   │   └── rating_widget.dart
│   └── main.dart            # App entry point
├── assets/                  # Assets folder
│   ├── images/              # App images
│   ├── icons/               # App icons
│   └── fonts/               # Custom fonts (Inter)
├── test/                    # Unit & widget tests
├── pubspec.yaml             # Dependencies & assets
├── README.md                # Project documentation
├── SETUP_GUIDE.md           # Setup instructions
└── PROJECT_STRUCTURE.md      # This file
```

## MVC Architecture Explanation

### Model Layer (`lib/models/`)
- Data structures define karti hai
- Firestore documents ko represent karti hai
- Business logic se separate hoti hai

**Example:**
```dart
class CityModel {
  final String id;
  final String name;
  final String description;
  final String imageUrl;
  
  CityModel({...});
  
  factory CityModel.fromFirestore(DocumentSnapshot doc) {...}
  Map<String, dynamic> toMap() {...}
}
```

### View Layer (`lib/views/`)
- User interface screens
- UI components aur layouts
- User interactions handle karti hai
- Controllers ko call karti hai

**Example:**
```dart
class LoginScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // UI code
    );
  }
}
```

### Controller Layer (`lib/controllers/`)
- Business logic handle karti hai
- Firebase se data fetch/update karti hai
- State management (Provider)
- View aur Model ke beech bridge

**Example:**
```dart
class AuthController extends ChangeNotifier {
  Future<void> login(String email, String password) async {
    // Business logic
    // Firebase call
    notifyListeners();
  }
}
```

## File Naming Conventions

- **Screens:** `*_screen.dart` (e.g., `login_screen.dart`)
- **Widgets:** `*_widget.dart` (e.g., `rating_widget.dart`)
- **Models:** `*_model.dart` (e.g., `user_model.dart`)
- **Controllers:** `*_controller.dart` (e.g., `auth_controller.dart`)
- **Services:** `*_service.dart` (e.g., `firebase_service.dart`)
- **Utils:** `*_utils.dart` ya `*_helpers.dart`

## Code Organization Rules

1. **One file = One class** (mostly)
2. **Related files ko same folder mein rakhein**
3. **Reusable code ko widgets/ ya utils/ mein rakhein**
4. **Constants ko config/constants.dart mein rakhein**
5. **Routes ko config/routes.dart mein rakhein**

## Dependencies Overview

### Core
- `flutter` - Flutter SDK
- `provider` - State management

### Firebase
- `firebase_core` - Firebase initialization
- `firebase_auth` - Authentication
- `cloud_firestore` - Database
- `firebase_storage` - File storage

### Maps & Location
- `google_maps_flutter` - Google Maps
- `geolocator` - Location services
- `geocoding` - Address conversion

### UI & Utilities
- `cached_network_image` - Image caching
- `image_picker` - Image selection
- `flutter_rating_bar` - Rating widget
- `shimmer` - Loading animations
- `intl` - Date/time formatting
- `shared_preferences` - Local storage
- `url_launcher` - Open URLs

## Next Steps

1. Models create karein (User, City, Attraction, Review)
2. Auth screens create karein (Login, Register, Email OTP)
3. Controllers implement karein
4. Services complete karein
5. UI screens build karein

---

**Note:** Is structure ko follow karein taake code maintainable aur scalable rahe.

