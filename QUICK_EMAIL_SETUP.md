# 🚀 Quick Email Setup - Step by Step

## Issue:
Email nahi aa rahi kyunki Cloud Function deployed nahi hai.

## ✅ Solution - Deploy Karein:

### Step 1: PowerShell Mein Ye Commands Run Karein

```powershell
# 1. Firebase login (agar pehle se login nahi hai)
firebase login

# 2. Functions folder mein jao
cd d:\Abeera\Mobile-Application\e-project\firebase-functions

# 3. Gmail App Password generate karein (Browser mein):
#    https://myaccount.google.com/apppasswords
#    - Security → 2-Step Verification (enable karein agar nahi hai)
#    - App Passwords → Generate → "City Guide" → Generate
#    - 16-digit password copy karein (example: abcd efgh ijkl mnop)

# 4. Email config set karein (apni email aur password se replace karein):
firebase functions:config:set email.user="abeerayasin420@gmail.com" email.password="your-16-digit-app-password-here"

# 5. Function file mein email update karein:
#    firebase-functions/send-otp-email.js file kholo
#    Line 31 par: from: 'City Guide App <your-email@gmail.com>',
#    <your-email@gmail.com> ko apni email se replace karo

# 6. Deploy karein:
firebase deploy --only functions:sendOtpEmail
```

### Step 2: After Deployment

1. App restart karein
2. Email OTP request karein
3. **Email inbox** check karein (aur **spam folder** bhi!)
4. OTP email aani chahiye! 🎉

---

## ⚠️ Important:

1. **Gmail App Password zaroori hai** - Normal password nahi chalega
2. **Spam folder check karein** - Gmail sometimes emails ko spam mein daal deta hai
3. **Deployment time**: 2-3 minutes lag sakte hain

---

## 🔧 Troubleshooting:

### "Firebase login required"
```powershell
firebase login
```

### "Function deployment failed"
- Email config check karein: `firebase functions:config:get`
- App Password verify karein

### Email abhi bhi nahi aa rahi?
- Spam folder check karein
- Logs check karein: `firebase functions:log --only sendOtpEmail`

---

**Abhi deploy karein aur test karein!** 🚀

