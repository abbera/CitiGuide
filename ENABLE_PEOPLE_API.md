# 🔧 Fix: People API Enable Karein

## Error:
```
403 Permission Denied
People API has not been used in project 851116198982 before or it is disabled
```

## Solution:
People API enable karni hogi Google Cloud Console mein.

---

## ✅ Step 1: People API Enable Karein

### Method 1: Direct Link (Easiest)
1. Yeh link open karein: https://console.developers.google.com/apis/api/people.googleapis.com/overview?project=851116198982
2. **"Enable"** button pe click karein
3. Wait karein 1-2 minutes (API enable hone mein time lagta hai)

### Method 2: Manual Steps
1. [Google Cloud Console](https://console.cloud.google.com/) open karein
2. Project select karein: **city-guide-mobile-application** (ya project ID: 851116198982)
3. Left sidebar se **APIs & Services** → **Library** pe jayein
4. Search box mein **"People API"** type karein
5. **"People API"** pe click karein
6. **"Enable"** button pe click karein
7. Wait karein 1-2 minutes

---

## ✅ Step 2: Verification

1. Google Cloud Console → **APIs & Services** → **Enabled APIs**
2. **"People API"** list mein dikhni chahiye
3. Status **"Enabled"** hona chahiye

---

## ✅ Step 3: App Test Karein

1. App ko restart karein (agar chal rahi hai)
2. Google Sign-In try karein
3. Error resolve ho jana chahiye

---

## ⚠️ Important Notes:

- API enable hone ke baad **1-2 minutes wait** karein (propagation time)
- Agar error abhi bhi aa raha hai, thoda aur wait karein
- Browser cache clear karein (agar web pe test kar rahe hain)

---

## 🔍 Alternative: Agar People API Enable Nahi Karna Chahte

Agar aap sirf basic Google Sign-In chahte hain (profile info ke bina), to code mein modification kar sakte hain. Lekin recommended hai ke People API enable karein kyunki yeh Google Sign-In ke liye standard hai.

---

## ✅ Quick Fix:

1. Link open karein: https://console.developers.google.com/apis/api/people.googleapis.com/overview?project=851116198982
2. **Enable** button click karein
3. 1-2 minutes wait karein
4. App restart karein
5. Test karein

Done! ✅

