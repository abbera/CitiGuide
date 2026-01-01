# iOS Build Information

## Important: iOS Builds Require macOS

⚠️ **iOS builds CANNOT be done on Windows!**

iOS apps build karne ke liye zaroori hai:
- **macOS** operating system (Mac computer)
- **Xcode** (Apple ka development tool, sirf macOS par available)
- **Apple Developer Account** (App Store ke liye)

## Current Status

✅ iOS configuration files ready hain:
- ✅ `ios/Runner/AppDelegate.swift` - Google Maps API key configured
- ✅ `ios/Runner/Info.plist` - Location permissions configured
- ✅ Package name: `com.cityguide.cityGuideApp`

## iOS Build Options

### Option 1: Mac Computer Use Karein (Recommended)
Agar aapke paas Mac hai:
```bash
flutter build ios --release
```

### Option 2: Cloud Build Services
Agar Mac nahi hai, to cloud services use kar sakte hain:

#### Codemagic (Free tier available)
1. GitHub repository connect karein
2. iOS build automatically configure hoga
3. Signing certificates setup karein

#### Bitrise
1. GitHub/GitLab/Bitbucket connect karein
2. iOS workflow select karein
3. Build run karein

#### AppCircle
1. Repository connect karein
2. iOS build configure karein
3. Automatic signing support

#### GitHub Actions (macOS Runner)
1. `.github/workflows/ios.yml` file banayein
2. macOS runner use karein
3. Self-hosted runner ya GitHub-hosted macOS runner

## iOS Build Prerequisites

Jab Mac mile, to ye steps follow karein:

### 1. Xcode Install Karein
- Mac App Store se Xcode download karein (free)
- Xcode Command Line Tools install karein

### 2. CocoaPods Install Karein (if needed)
```bash
sudo gem install cocoapods
cd ios
pod install
```

### 3. Apple Developer Account
- https://developer.apple.com/ se account banayein
- $99/year (personal) ya free (if just testing)

### 4. Google Cloud Console - Maps SDK for iOS Enable Karein
1. Google Cloud Console mein jayein
2. **APIs & Services** → **Library**
3. "Maps SDK for iOS" search karein
4. Enable karein
5. API key par restrictions check karein

### 5. Build Commands

**Debug build:**
```bash
flutter build ios --debug
```

**Release build:**
```bash
flutter build ios --release
```

**IPA file (for distribution):**
```bash
flutter build ipa --release
```

## Current API Key Configuration

All platforms use the same API key now:
- **Web**: `AIzaSyDxq2t5bqD_WO73O2MyFu3yTUvcpRN5G0A` (web/index.html)
- **Android**: `AIzaSyDxq2t5bqD_WO73O2MyFu3yTUvcpRN5G0A` (AndroidManifest.xml)
- **iOS**: `AIzaSyDxq2t5bqD_WO73O2MyFu3yTUvcpRN5G0A` (AppDelegate.swift)

## Next Steps

1. ✅ Android build - Ready (Windows par kar sakte hain)
2. ✅ Web build - Ready (Windows par kar sakte hain)
3. ⏳ iOS build - Configuration ready, Mac ki zaroorat hai

Agar iOS build chahiye aur Mac nahi hai, to cloud build service use karein (Codemagic recommended - free tier available).

