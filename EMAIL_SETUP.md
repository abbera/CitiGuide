# 📧 Email OTP Setup Guide

## Current Status

OTP abhi **console mein print** ho raha hai development ke liye. Actual email send karne ke liye neeche diye gaye steps follow karein.

## Method 1: Firebase Cloud Functions (Recommended)

### Step 1: Install Firebase CLI

```bash
npm install -g firebase-tools
firebase login
```

### Step 2: Initialize Functions

```bash
cd firebase-functions
npm init
npm install firebase-functions firebase-admin nodemailer
```

### Step 3: Configure Email

```bash
firebase functions:config:set email.user="your-email@gmail.com"
firebase functions:config:set email.password="your-app-password"
```

**Note**: Gmail ke liye App Password generate karein:
1. Google Account → Security → 2-Step Verification
2. App Passwords → Generate
3. Password copy karein

### Step 4: Deploy Functions

```bash
# Deploy OTP email function
firebase deploy --only functions:sendOtpEmail

# Deploy password reset email function
firebase deploy --only functions:sendPasswordResetEmail

# Or deploy all functions at once
firebase deploy --only functions
```

### Step 5: Update Flutter Code

`lib/services/firebase_service.dart` mein uncomment karein:

```dart
final callable = FirebaseFunctions.instance.httpsCallable('sendOtpEmail');
await callable.call({
  'email': email.trim(),
  'otp': otp,
});
```

## Method 2: Direct Email Service (SendGrid/Mailgun)

### SendGrid Setup

1. **pubspec.yaml** mein add karein:
```yaml
dependencies:
  http: ^1.2.2
```

2. **Firebase Service** mein add karein:

```dart
import 'package:http/http.dart' as http;
import 'dart:convert';

static Future<void> _sendEmailViaSendGrid(String email, String otp) async {
  const apiKey = 'YOUR_SENDGRID_API_KEY';
  const url = 'https://api.sendgrid.com/v3/mail/send';
  
  final response = await http.post(
    Uri.parse(url),
    headers: {
      'Authorization': 'Bearer $apiKey',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'personalizations': [
        {
          'to': [{'email': email}],
        }
      ],
      'from': {'email': 'noreply@cityguide.com'},
      'subject': 'Your OTP for City Guide Login',
      'content': [
        {
          'type': 'text/html',
          'value': '''
            <h2>City Guide - OTP Verification</h2>
            <p>Your OTP is: <strong>$otp</strong></p>
            <p>This OTP will expire in 10 minutes.</p>
          ''',
        }
      ],
    }),
  );
  
  if (response.statusCode != 202) {
    throw Exception('Failed to send email');
  }
}
```

## Method 3: Simple SMTP (Development)

### Using mailer package

1. **pubspec.yaml**:
```yaml
dependencies:
  mailer: ^6.0.1
```

2. **Firebase Service** mein:

```dart
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

static Future<void> _sendEmailViaSMTP(String email, String otp) async {
  final smtpServer = gmail('your-email@gmail.com', 'your-app-password');
  
  final message = Message()
    ..from = Address('your-email@gmail.com', 'City Guide')
    ..recipients.add(email)
    ..subject = 'Your OTP for City Guide Login'
    ..html = '''
      <h2>City Guide - OTP Verification</h2>
      <p>Your OTP is: <strong>$otp</strong></p>
      <p>This OTP will expire in 10 minutes.</p>
    ''';
  
  await send(message, smtpServer);
}
```

## Quick Test (Current Setup)

Abhi ke liye:
1. App run karein
2. Email OTP Login screen par jayein
3. Email enter karein
4. Console mein OTP dekhein
5. OTP enter karein aur login karein

## Password Reset Email Setup

Password reset email ke liye bhi same Cloud Function setup use karein:

### Step 1: Deploy Password Reset Function

```bash
cd firebase-functions
firebase deploy --only functions:sendPasswordResetEmail
```

### Step 2: Verify Function

Flutter app mein Edit Profile screen par jao aur "Send Reset Password Email" button click karo. Email inbox mein aani chahiye.

**Note**: Agar email nahi aa rahi:
1. Spam folder check karo
2. Firebase Functions logs check karo: `firebase functions:log`
3. Email configuration verify karo: `firebase functions:config:get`
4. Gmail App Password sahi hai ya nahi check karo

## Production Checklist

- [ ] Email service setup (Cloud Functions/SendGrid/Mailgun)
- [ ] Email templates design
- [ ] Error handling for email failures
- [ ] Rate limiting for OTP requests
- [ ] Password reset email function deployed
- [ ] Remove console OTP printing
- [ ] Test email delivery (OTP and Password Reset)
- [ ] Monitor email delivery rates

## Troubleshooting

### Email nahi aa raha?
1. Check spam folder
2. Verify email service configuration
3. Check Firebase Functions logs
4. Verify API keys/credentials
5. Check email service quotas

### OTP console mein aa raha hai?
- Ye development ke liye hai
- Production mein email service setup karein
- Console OTP code remove karein

---

**Note**: Abhi development mode mein OTP console mein print ho raha hai. Production ke liye email service setup karein.

