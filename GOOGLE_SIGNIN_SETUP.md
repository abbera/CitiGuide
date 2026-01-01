# Google Sign-In Setup Guide

## Error: "The OAuth client was not found" / "Error 401: invalid_client"

Ye error isliye aa raha hai kyunki Google Sign-In Client ID properly configure nahi hai.

## Solution Steps:

### Step 1: Firebase Console mein Google Sign-In Enable Karein

1. [Firebase Console](https://console.firebase.google.com/) mein jayein
2. Apna project select karein: `city-guide-mobile-application`
3. **Authentication** → **Sign-in method** pe jayein
4. **Google** provider ko click karein
5. **Enable** button ko click karein (agar already enabled hai to edit karein)
6. **Save** click karein

### Step 2: Web Client ID Copy Karein

Google provider enable karne ke baad, Firebase automatically ek OAuth 2.0 Client ID create karta hai.

**Firebase Console se:**
1. Google provider settings mein **Web client ID** dikhega
2. Puri Client ID copy karein (format: `851116198982-xxxxxxxxxxxx.apps.googleusercontent.com`)

**Ya Google Cloud Console se:**
1. [Google Cloud Console](https://console.cloud.google.com/) mein jayein
2. Project select karein: `city-guide-mobile-application`
3. **APIs & Services** → **Credentials** pe jayein
4. **OAuth 2.0 Client IDs** section mein **Web client** (Firebase) wala dhundhein
5. **Client ID** copy karein

### Step 3: web/index.html Update Karein

1. `web/index.html` file open karein
2. Line 42 pe yeh line milti hai:
   ```html
   <meta name="google-signin-client_id" content="YOUR_WEB_CLIENT_ID_HERE.apps.googleusercontent.com">
   ```
3. `YOUR_WEB_CLIENT_ID_HERE.apps.googleusercontent.com` ko apni actual Client ID se replace karein
4. Example:
   ```html
   <meta name="google-signin-client_id" content="851116198982-abcdefghijklmnopqrstuvwxyz.apps.googleusercontent.com">
   ```

### Step 4: App Restart Karein

1. Flutter app stop karein (agar chal rahi hai)
2. `flutter clean` run karein (optional)
3. `flutter pub get` run karein
4. App ko restart karein

## Important Notes:

- Client ID aur API Key alag hoti hain
- Client ID ka format: `NUMBERS-LETTERS.apps.googleusercontent.com`
- Meta tag mein extra spaces nahi hone chahiye
- Client ID apke Firebase project ke liye unique hoti hai

## Verification:

Client ID update karne ke baad, Google Sign-In try karein. Error resolve ho jana chahiye.
