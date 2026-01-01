# 🔐 Password Reset Email Setup Guide

## Problem
Firebase ka built-in password reset email kaam nahi kar raha. Users ko email nahi aa rahi.

## Solution
Custom Firebase Cloud Function use karein jo reliable email send karega.

## Setup Steps

### Step 1: Firebase Functions Directory Setup

```bash
cd firebase-functions
npm install firebase-functions firebase-admin nodemailer
```

### Step 2: Email Configuration

Gmail account ke liye App Password generate karein:

1. Google Account → Security → 2-Step Verification (enable karein agar nahi hai)
2. App Passwords → Generate new app password
3. Password copy karein

Phir Firebase Functions mein configure karein:

```bash
firebase functions:config:set email.user="your-email@gmail.com"
firebase functions:config:set email.password="your-app-password"
```

**Important**: `your-email@gmail.com` ko apni actual Gmail ID se replace karein.

### Step 3: Update Email in Function

`firebase-functions/send-password-reset-email.js` file mein line 31 par:

```javascript
from: 'City Guide App <your-email@gmail.com>',
```

Is line mein `your-email@gmail.com` ko apni actual Gmail ID se replace karein.

### Step 4: Deploy Function

```bash
firebase deploy --only functions:sendPasswordResetEmail
```

### Step 5: Test

1. Flutter app run karein
2. Edit Profile screen par jao
3. "Send Reset Password Email" button click karo
4. Email inbox (aur spam folder) check karo

## Troubleshooting

### Email nahi aa rahi?

1. **Spam folder check karo** - Gmail sometimes emails ko spam mein daal deta hai
2. **Firebase Functions logs check karo**:
   ```bash
   firebase functions:log --only sendPasswordResetEmail
   ```
3. **Email configuration verify karo**:
   ```bash
   firebase functions:config:get
   ```
4. **Gmail App Password verify karo** - Agar password expire ho gaya ho to naya generate karein
5. **Function deployed hai ya nahi check karo**:
   ```bash
   firebase functions:list
   ```

### Common Errors

**Error: "Failed to send password reset email"**
- Email configuration check karo
- Gmail App Password sahi hai ya nahi verify karo
- Firebase Functions logs mein detailed error dekho

**Error: "No account found with this email address"**
- User ka email Firebase Authentication mein registered hai ya nahi check karo

**Error: "Function not found"**
- Function deploy ho gaya hai ya nahi check karo
- Function name sahi hai ya nahi verify karo (`sendPasswordResetEmail`)

## Verification

Function successfully deploy hone ke baad:

1. Firebase Console → Functions → Check `sendPasswordResetEmail` function deployed hai
2. App mein test karo - email aani chahiye
3. Email link click karo - password reset page open hona chahiye

## Notes

- Password reset link 1 hour ke liye valid hai
- Har request par naya link generate hota hai
- Email HTML format mein beautifully formatted hai
- Error handling properly implement ki gayi hai

---

**Status**: ✅ Code ready hai, bas Firebase Functions deploy karni hai!

