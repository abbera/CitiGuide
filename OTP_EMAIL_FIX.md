# 📧 OTP Email Fix - Kaise Email Bhejein

## Current Issue:
Email nahi aa rahi kyunki Firebase Cloud Function deployed nahi hai. Abhi OTP console mein print ho raha hai.

## ✅ Quick Solution (Development):

Abhi ke liye console se OTP check karein:
1. App run karein
2. Email OTP Login screen par jayein
3. Email enter karein
4. **VS Code ya terminal console** mein OTP dekhein
5. OTP enter karein aur login karein

Console output: `OTP: 882936 (Check console)`

---

## 🚀 Production Solution - Firebase Cloud Functions Deploy Karein

### Step 1: Firebase CLI Install Karein

```bash
npm install -g firebase-tools
firebase login
```

### Step 2: Functions Directory Mein Jao

```bash
cd firebase-functions
npm install
```

### Step 3: Gmail App Password Generate Karein

1. Google Account → **Security**
2. **2-Step Verification** enable karein (agar nahi hai)
3. **App Passwords** → Generate new app password
4. Password copy karein

### Step 4: Email Configuration Set Karein

```bash
firebase functions:config:set email.user="your-email@gmail.com"
firebase functions:config:set email.password="your-app-password-here"
```

**Important:** `your-email@gmail.com` ko apni actual Gmail ID se replace karein.

### Step 5: Function File Update Karein

`firebase-functions/send-otp-email.js` file mein line 31 par:

```javascript
from: 'City Guide App <your-email@gmail.com>',
```

Yeh line mein `your-email@gmail.com` ko apni actual Gmail ID se replace karein.

### Step 6: Deploy Function

```bash
firebase deploy --only functions:sendOtpEmail
```

### Step 7: Test Karein

1. App run karein
2. Email OTP Login screen par jayein
3. Email enter karein
4. Email inbox (aur **spam folder**) check karein
5. OTP email aani chahiye

---

## ⚠️ Important Notes:

1. **Spam Folder Check Karein**: Gmail sometimes Firebase emails ko spam mein daal deta hai
2. **App Password Required**: Gmail ke liye App Password zaroori hai, normal password nahi chalega
3. **Function Deployment**: Function deploy hone mein 2-3 minutes lag sakte hain

---

## 🔧 Troubleshooting:

### Email nahi aa rahi?

1. **Spam folder check karo** - Sabse pehle yeh check karo!
2. **Firebase Functions logs check karo**:
   ```bash
   firebase functions:log --only sendOtpEmail
   ```
3. **Email configuration verify karo**:
   ```bash
   firebase functions:config:get
   ```
4. **App Password verify karo** - Agar password expire ho gaya ho to naya generate karein
5. **Function deployed hai ya nahi check karo**:
   ```bash
   firebase functions:list
   ```

### Common Errors:

**"Function not found"**
- Function deploy nahi hua
- `firebase deploy --only functions:sendOtpEmail` run karein

**"Authentication failed"**
- App Password galat hai
- Naya App Password generate karein

**"Email not sent"**
- Email configuration check karein
- Firebase Functions logs check karein

---

## ✅ Quick Summary:

**Development (Abhi ke liye):**
- Console se OTP check karein
- Terminal/VS Code console dekhein

**Production (Email chahiye):**
1. Firebase CLI install karein
2. Gmail App Password generate karein
3. Email config set karein
4. Function deploy karein
5. Test karein

---

**Status**: Abhi development mode mein console se OTP check karein. Production ke liye Cloud Functions deploy karein.

