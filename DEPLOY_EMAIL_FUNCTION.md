# 🚀 Real Email Ke Liye Cloud Function Deploy Karein

## Step-by-Step Guide:

### Step 1: Firebase CLI Install Karein (Agar nahi hai)

Windows PowerShell mein:
```powershell
npm install -g firebase-tools
```

### Step 2: Firebase Login Karein

```powershell
firebase login
```
Browser mein login karein.

### Step 3: Functions Folder Mein Jao

```powershell
cd firebase-functions
```

### Step 4: Dependencies Install Karein (Agar nahi hain)

```powershell
npm install
```

### Step 5: Gmail App Password Generate Karein

1. **Google Account** kholo: https://myaccount.google.com/
2. **Security** tab pe jao
3. **2-Step Verification** enable karo (agar nahi hai)
4. **App Passwords** pe click karo
5. "Select app" → "Other (Custom name)" → "City Guide App"
6. **Generate** button click karo
7. **16-digit password copy karo** (yeh ek baar hi dikhega!)

### Step 6: Email Configuration Set Karein

PowerShell mein (functions folder se):
```powershell
firebase functions:config:set email.user="your-email@gmail.com" email.password="your-16-digit-app-password"
```

**Example:**
```powershell
firebase functions:config:set email.user="abeerayasin420@gmail.com" email.password="abcd efgh ijkl mnop"
```

### Step 7: Function File Mein Email Update Karein

`firebase-functions/send-otp-email.js` file mein line 31 par:
```javascript
from: 'City Guide App <your-email@gmail.com>',
```

Yeh line mein `your-email@gmail.com` ko apni actual Gmail ID se replace karein.

### Step 8: Deploy Function

```powershell
firebase deploy --only functions:sendOtpEmail
```

Deploy hone mein 2-3 minutes lag sakte hain.

### Step 9: Test Karein

1. Flutter app run karein
2. Email OTP Login screen par jao
3. Email enter karo
4. **Email inbox** check karo (aur **spam folder** bhi!)
5. OTP email aani chahiye! 🎉

---

## ⚠️ Important Notes:

1. **App Password Required**: Gmail ke liye normal password nahi chalega, App Password zaroori hai
2. **Spam Folder Check**: Gmail sometimes emails ko spam mein daal deta hai
3. **Deployment Time**: Function deploy hone mein 2-3 minutes lag sakte hain
4. **One-Time Setup**: Ek baar deploy karne ke baad automatically kaam karega

---

## 🔧 Troubleshooting:

### "Firebase login required"
```powershell
firebase login
```

### "Function not found"
Functions folder mein ho:
```powershell
cd firebase-functions
firebase deploy --only functions:sendOtpEmail
```

### Email nahi aa rahi?

1. **Spam folder check karo** - Sabse pehle!
2. **Logs check karo**:
   ```powershell
   firebase functions:log --only sendOtpEmail
   ```
3. **Config verify karo**:
   ```powershell
   firebase functions:config:get
   ```
4. **App Password verify karo** - Agar expire ho gaya ho to naya generate karo

---

## ✅ Quick Commands Summary:

```powershell
# 1. Login
firebase login

# 2. Functions folder mein jao
cd firebase-functions

# 3. Config set karo
firebase functions:config:set email.user="your-email@gmail.com" email.password="your-app-password"

# 4. Deploy karo
firebase deploy --only functions:sendOtpEmail

# 5. Logs check karo (agar issue ho)
firebase functions:log --only sendOtpEmail
```

---

## 🎯 After Deployment:

Function deploy hone ke baad:
- ✅ Real email automatically send hoga
- ✅ Console mein OTP print nahi hoga
- ✅ User ko email inbox mein OTP milega
- ✅ Spam folder bhi check karein!

---

**Status**: Abhi deploy karein aur real email test karein! 🚀

