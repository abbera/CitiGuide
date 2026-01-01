# 🔧 Fix: People API Error - Google Sign-In

## Problem:
Jab user Google account select karta hai, tab error aa raha hai:
```
403 Permission Denied
People API has not been used in project 851116198982 before or it is disabled
```

## Reason:
Code mein line 455 pe `scopes: ['email', 'profile']` hai. `'profile'` scope People API use karta hai user profile information (name, photo, etc.) fetch karne ke liye.

## Solution: People API Enable Karein

### ✅ Step 1: Direct Link (Sabse Aasaan)

1. **Yeh link open karein:**
   https://console.developers.google.com/apis/api/people.googleapis.com/overview?project=851116198982

2. **"Enable" button pe click karein**

3. **1-2 minutes wait karein** (API enable hone mein time lagta hai)

### ✅ Step 2: Verification

1. Google Cloud Console → **APIs & Services** → **Enabled APIs**
2. **"People API"** list mein dikhni chahiye
3. Status **"Enabled"** hona chahiye

### ✅ Step 3: App Test Karein

1. App restart karein
2. Google Sign-In try karein
3. User account select karein
4. Error resolve ho jana chahiye

---

## ⚠️ Alternative (Agar People API Enable Nahi Karna Chahte)

Agar aap profile information nahi chahte, to scopes se `'profile'` remove kar sakte hain, lekin phir user ka name aur photo nahi milega.

**Code modification:**
```dart
final GoogleSignIn googleSignIn = GoogleSignIn(
  scopes: ['email'], // 'profile' remove kar diya
);
```

**Lekin recommended hai ke People API enable karein** kyunki:
- User ka name aur photo mil jayega
- Better user experience
- Standard Google Sign-In practice

---

## ✅ Quick Fix:

1. Link open karein: https://console.developers.google.com/apis/api/people.googleapis.com/overview?project=851116198982
2. **Enable** button click karein
3. 1-2 minutes wait karein
4. App restart karein
5. Test karein

Done! ✅

---

## 📝 Summary:

- **Problem:** People API enable nahi hai
- **Solution:** Google Cloud Console se enable karein
- **Time:** 1-2 minutes
- **Result:** Google Sign-In properly kaam karega with user profile information

