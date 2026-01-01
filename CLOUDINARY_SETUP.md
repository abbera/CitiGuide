# Cloudinary Setup Guide

## Cloudinary Configuration

Apne Cloudinary account se **Cloud Name** nikal kar `lib/config/constants.dart` file mein update karein.

### Steps:

1. **Cloudinary Dashboard** mein jayein: https://cloudinary.com/console
2. Apna account login karein
3. Dashboard par **Cloud Name** dikhai dega (top right corner mein)
4. `lib/config/constants.dart` file mein line 27 par cloud name update karein:

```dart
static const String cloudinaryCloudName = 'YOUR_ACTUAL_CLOUD_NAME'; // Yahan apna cloud name add karein
```

### Current Configuration:

- **API Key**: `858966458454256` ✅
- **API Secret**: `NDPDSAswaaaU3d_puBea4VTtGAc` ✅
- **Cloud Name**: `dummy` ❌ (Yeh update karna hoga)

### Important Notes:

- Cloud Name Cloudinary dashboard se milta hai
- Cloud Name case-sensitive hota hai
- Cloud Name update karne ke baad app restart karein
- Images `city_images` aur `attraction_images` folders mein save hongi

### Testing:

Cloud Name set karne ke baad:
1. App restart karein
2. City ya Attraction add karein
3. Image upload karein
4. Agar error aaye to console mein check karein

