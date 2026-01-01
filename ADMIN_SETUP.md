# 🔐 Admin User Setup Guide

## Admin Login Credentials
- **Email**: `admin@gmail.com`
- **Password**: `admin123`

## Firebase Setup Steps

### Step 1: Register Admin User via App

**Easiest Method**: Use the Register screen in the app

1. Open the app
2. Go to **Register** screen
3. Fill the form:
   - **Name**: Admin (or any name)
   - **Email**: `admin@gmail.com`
   - **Password**: `admin123`
   - **Confirm Password**: `admin123`
   - **Phone**: (Optional)
4. Click **Register**

**Note**: The app automatically sets `role: 'admin'` when email is `admin@gmail.com`

### Step 2: Verify in Firebase Console

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project
3. Navigate to **Authentication** → **Users**
4. Verify `admin@gmail.com` exists

5. Go to **Firestore Database** → `users` collection
6. Find document with email `admin@gmail.com`
7. Verify `role` field is set to `"admin"`

### Alternative: Manual Setup in Firebase Console

If you prefer to create manually:

#### Step 1: Create Admin User in Firebase Authentication

1. Go to **Authentication** → **Users**
2. Click **Add user**
3. Enter:
   - Email: `admin@gmail.com`
   - Password: `admin123`
4. Click **Add user**

#### Step 2: Create Admin Document in Firestore

1. Go to **Firestore Database**
2. Navigate to `users` collection
3. Create new document with admin user's UID
4. Add fields:

```json
{
  "uid": "admin-user-uid-from-auth",
  "email": "admin@gmail.com",
  "name": "Admin",
  "role": "admin",
  "createdAt": "timestamp",
  "updatedAt": "timestamp",
  "phone": "",
  "profileImageUrl": "",
  "favoriteAttractions": []
}
```

**Important**: Make sure `role` field is set to `"admin"` (not `"user"`)

## Testing

1. Run the app
2. Go to Login screen
3. Enter:
   - Email: `admin@gmail.com`
   - Password: `admin123`
4. Click Login
5. Should navigate to Admin Dashboard

## Automatic Role Assignment

The app automatically assigns `role: 'admin'` when:
- Email is exactly `admin@gmail.com` (case-insensitive)
- User registers through the Register screen

For all other emails, `role: 'user'` is assigned by default.

## Security Notes

⚠️ **Important**: 
- Change admin password in production
- Use strong password
- Enable Firebase Security Rules
- Restrict admin access in Firestore rules

## Firestore Security Rules Example

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.uid == userId;
      
      // Admin can read/write all users
      allow read, write: if request.auth != null && 
        get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
  }
}
```

---

**Note**: Make sure admin user exists in both Firebase Authentication and Firestore with `role: 'admin'` before testing.

