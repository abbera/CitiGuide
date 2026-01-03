import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../firebase_options.dart';
import '../config/constants.dart';

class FirebaseService {
  static FirebaseAuth get auth => FirebaseAuth.instance;
  static FirebaseFirestore get firestore => FirebaseFirestore.instance;
  static FirebaseStorage get storage => FirebaseStorage.instance;

  // Initialize Firebase (ab main.dart mein directly call ho raha hai)
  static Future<void> initialize() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  // Get current user
  // Note: Firebase Auth automatically persists authentication state
  // User stays logged in across app restarts until manual logout
  static User? get currentUser => auth.currentUser;

  // Check if user is logged in
  // Returns true if user is authenticated (persisted session)
  static bool get isLoggedIn => currentUser != null;

  // Register user with email and password
  static Future<Map<String, dynamic>> registerUser({
    required String email,
    required String password,
    required String name,
    String? phone,
  }) async {
    try {
      // Create user in Firebase Authentication
      UserCredential userCredential = await auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      // Get user ID
      String userId = userCredential.user!.uid;

      // Determine role based on email
      String userRole = 'user';
      if (email.trim().toLowerCase() == 'admin@gmail.com') {
        userRole = 'admin';
      }

      // Create user data map
      Map<String, dynamic> userData = {
        'uid': userId,
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone?.trim() ?? '',
        'role': userRole, // Admin if email is admin@gmail.com, else user
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'profileImageUrl': '',
        'favoriteAttractions': [],
      };

      // Store user data in Firestore
      await firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .set(userData);

      return {
        'success': true,
        'user': userCredential.user,
        'message': 'Registration successful',
      };
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Registration failed';
      if (e.code == 'weak-password') {
        errorMessage = 'Password is too weak';
      } else if (e.code == 'email-already-in-use') {
        errorMessage = 'Email is already registered';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'Invalid email address';
      }
      return {'success': false, 'error': errorMessage};
    } catch (e) {
      return {'success': false, 'error': 'An error occurred: ${e.toString()}'};
    }
  }

  // Check if email exists in Firestore
  static Future<bool> checkEmailExists(String email) async {
    try {
      final querySnapshot = await firestore
          .collection(AppConstants.usersCollection)
          .where('email', isEqualTo: email.trim())
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  // Login user with email and password
  static Future<Map<String, dynamic>> loginUser({
    required String email,
    required String password,
  }) async {
    try {
      // Sign in with Firebase Authentication
      UserCredential userCredential = await auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      // Get user ID
      String userId = userCredential.user!.uid;

      // Get user data from Firestore
      DocumentSnapshot userDoc = await firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .get();

      if (userDoc.exists) {
        Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
        String role = userData['role'] ?? 'user';

        return {
          'success': true,
          'user': userCredential.user,
          'role': role,
          'userData': userData,
          'message': 'Login successful',
        };
      } else {
        // If user doesn't exist in Firestore, try to find by email
        final querySnapshot = await firestore
            .collection(AppConstants.usersCollection)
            .where('email', isEqualTo: email.trim().toLowerCase())
            .limit(1)
            .get();

        if (querySnapshot.docs.isNotEmpty) {
          // User found by email, update with correct UID
          final existingDoc = querySnapshot.docs.first;
          final userData = existingDoc.data();
          final role = userData['role'] ?? 'user';

          // Update document with correct UID
          await firestore
              .collection(AppConstants.usersCollection)
              .doc(userId)
              .set({
                ...userData,
                'uid': userId,
                'updatedAt': FieldValue.serverTimestamp(),
              }, SetOptions(merge: true));

          return {
            'success': true,
            'user': userCredential.user,
            'role': role,
            'userData': {...userData, 'uid': userId},
            'message': 'Login successful',
          };
        } else {
          // If user doesn't exist in Firestore, create basic entry
          Map<String, dynamic> userData = {
            'uid': userId,
            'email': email.trim().toLowerCase(),
            'role': 'user',
            'createdAt': FieldValue.serverTimestamp(),
          };

          await firestore
              .collection(AppConstants.usersCollection)
              .doc(userId)
              .set(userData);

          return {
            'success': true,
            'user': userCredential.user,
            'role': 'user',
            'userData': userData,
            'message': 'Login successful',
          };
        }
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Login failed';
      if (e.code == 'user-not-found') {
        errorMessage =
            'No user found with this email. Please register first or check your email address.';
      } else if (e.code == 'wrong-password') {
        errorMessage =
            'Wrong password. Please check your password and try again.';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'Invalid email address. Please enter a valid email.';
      } else if (e.code == 'user-disabled') {
        errorMessage =
            'User account has been disabled. Please contact support.';
      } else if (e.code == 'too-many-requests') {
        errorMessage =
            'Too many failed login attempts. Please try again later.';
      } else if (e.code == 'network-request-failed') {
        errorMessage = 'Network error. Please check your internet connection.';
      } else if (e.code == 'invalid-credential' ||
          e.code == 'invalid-verification-code' ||
          e.code == 'invalid-verification-id') {
        errorMessage =
            'Invalid credentials. Please check your email and password. If you recently changed your password, try logging in again.';
      } else if (e.code == 'credential-already-in-use') {
        errorMessage =
            'This credential is already associated with a different account.';
      } else {
        errorMessage =
            'Login failed: ${e.message ?? e.code}. Please check your email and password.';
      }
      return {'success': false, 'error': errorMessage};
    } catch (e) {
      return {'success': false, 'error': 'An error occurred: ${e.toString()}'};
    }
  }

  // Get user role from Firestore
  static Future<String> getUserRole(String userId) async {
    try {
      DocumentSnapshot userDoc = await firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .get();

      if (userDoc.exists) {
        Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
        return userData['role'] ?? 'user';
      }
      return 'user';
    } catch (e) {
      return 'user';
    }
  }

  // Generate and send OTP via email
  static Future<Map<String, dynamic>> sendOtpToEmail(String email) async {
    try {
      // Check if email exists in Firestore
      bool emailExists = await checkEmailExists(email.trim());

      if (!emailExists) {
        return {
          'success': false,
          'error': 'Email not found. Please register first.',
        };
      }

      // Generate 6-digit OTP
      String otp = _generateOtp();

      // Store OTP in Firestore with expiry (10 minutes)
      DateTime expiryTime = DateTime.now().add(const Duration(minutes: 10));

      await firestore.collection('otps').doc(email.trim()).set({
        'email': email.trim(),
        'otp': otp,
        'expiresAt': Timestamp.fromDate(expiryTime),
        'createdAt': FieldValue.serverTimestamp(),
        'verified': false,
      });

      // Send email via Firebase Cloud Function
      try {
        // Call Firebase Cloud Function to send email
        final callable = FirebaseFunctions.instanceFor().httpsCallable(
          'sendOtpEmail',
        );
        await callable.call({'email': email.trim(), 'otp': otp});

        return {'success': true, 'message': 'OTP sent to email'};
      } catch (e) {
        // If Cloud Function not deployed, fallback to console
        print('⚠️ Cloud Function not available. OTP: $otp');
        print(
          '📧 Setup Cloud Function to send actual emails. Check EMAIL_SETUP.md',
        );

        // OTP is still stored in Firestore, user can check console
        return {
          'success': true,
          'message':
              'OTP generated. Check console for OTP (Email service not configured)',
          'otp': otp, // For development/testing
        };
      }
    } catch (e) {
      return {'success': false, 'error': 'Failed to send OTP: ${e.toString()}'};
    }
  }

  // Generate 6-digit OTP
  static String _generateOtp() {
    return (100000 + (DateTime.now().millisecondsSinceEpoch % 900000))
        .toString();
  }

  // Verify OTP
  static Future<Map<String, dynamic>> verifyOtp({
    required String email,
    required String otp,
  }) async {
    try {
      // Get OTP document from Firestore
      DocumentSnapshot otpDoc = await firestore
          .collection('otps')
          .doc(email.trim())
          .get();

      if (!otpDoc.exists) {
        return {
          'success': false,
          'error': 'OTP not found. Please request a new OTP.',
        };
      }

      Map<String, dynamic> otpData = otpDoc.data() as Map<String, dynamic>;

      // Check if OTP is already verified
      if (otpData['verified'] == true) {
        return {
          'success': false,
          'error': 'OTP already used. Please request a new OTP.',
        };
      }

      // Check if OTP is expired
      Timestamp expiresAt = otpData['expiresAt'] as Timestamp;
      if (DateTime.now().isAfter(expiresAt.toDate())) {
        return {
          'success': false,
          'error': 'OTP expired. Please request a new OTP.',
        };
      }

      // Verify OTP
      if (otpData['otp'] != otp) {
        return {'success': false, 'error': 'Invalid OTP. Please try again.'};
      }

      // Mark OTP as verified
      await firestore.collection('otps').doc(email.trim()).update({
        'verified': true,
        'verifiedAt': FieldValue.serverTimestamp(),
      });

      // Get user data from Firestore
      final querySnapshot = await firestore
          .collection(AppConstants.usersCollection)
          .where('email', isEqualTo: email.trim())
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return {'success': false, 'error': 'User not found.'};
      }

      DocumentSnapshot userDoc = querySnapshot.docs.first;
      Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
      String role = userData['role'] ?? 'user';

      // Sign in user using email link (passwordless)
      // For OTP login, we'll use signInWithEmailLink or create a session
      // For now, return user data and role

      return {
        'success': true,
        'message': 'OTP verified successfully',
        'userData': userData,
        'role': role,
        'userId': userDoc.id,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'OTP verification failed: ${e.toString()}',
      };
    }
  }

  // Login user after OTP verification (passwordless)
  static Future<Map<String, dynamic>> loginWithOtpVerified({
    required String email,
    required String userId,
  }) async {
    try {
      // Get user data
      DocumentSnapshot userDoc = await firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        return {'success': false, 'error': 'User not found'};
      }

      Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
      String role = userData['role'] ?? 'user';

      // For passwordless login, we can use Firebase Custom Auth Token
      // Or use email link authentication
      // For now, return success with user data
      // In production, implement proper passwordless authentication

      return {
        'success': true,
        'role': role,
        'userData': userData,
        'message': 'Login successful',
      };
    } catch (e) {
      return {'success': false, 'error': 'Login failed: ${e.toString()}'};
    }
  }

  // Register with Google
  static Future<Map<String, dynamic>> registerWithGoogle() async {
    GoogleSignIn? googleSignIn;
    try {
      // Initialize Google Sign In
      // Using only 'email' scope to avoid People API requirement
      // 'profile' scope requires People API to be enabled in Google Cloud Console
      googleSignIn = GoogleSignIn(scopes: ['email']);

      // Sign out from any previous Google session first
      try {
        await googleSignIn.signOut();
      } catch (_) {
        // Ignore if already signed out
      }

      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        // User canceled the sign-in or closed the popup
        return {
          'success': false,
          'error': 'Sign-in canceled',
          'canceled': true, // Flag to indicate user canceled
        };
      }

      // Obtain the auth details from the request
      // Note: On web, accessing googleUser.email might trigger People API
      GoogleSignInAuthentication googleAuth;
      try {
        googleAuth = await googleUser.authentication;
      } catch (e) {
        await googleSignIn.signOut();
        // Check if it's a People API error
        String errorString = e.toString().toLowerCase();
        if (errorString.contains('people api') ||
            errorString.contains('permission_denied') ||
            errorString.contains('service_disabled')) {
          // Even if People API error, check if we can proceed with access token
          // On web, sometimes idToken might not be available but accessToken is
          return {
            'success': false,
            'error':
                'Google Sign-In configuration issue. Please enable People API or use email/password to register.',
          };
        }
        return {
          'success': false,
          'error': 'Failed to authenticate with Google. Please try again.',
        };
      }

      // Validate that we have the required tokens
      // For web, idToken is REQUIRED for Firebase Auth
      if (googleAuth.idToken == null || googleAuth.idToken!.isEmpty) {
        // On web, Flutter google_sign_in package sometimes doesn't return idToken
        // This is a known issue with the package on web platform
        await googleSignIn.signOut();
        return {
          'success': false,
          'error':
              'Google Sign-In is not working on web. Please use email/password to register, or try on mobile app.',
        };
      }

      // Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // First, try to sign in with credential (this will create user in Firebase Auth if new)
      // We'll get email from Firebase Auth user after sign-in to avoid People API issues
      UserCredential userCredential;
      try {
        userCredential = await auth.signInWithCredential(credential);
      } on FirebaseAuthException catch (e) {
        await googleSignIn.signOut();
        if (e.code == 'account-exists-with-different-credential') {
          return {
            'success': false,
            'error':
                'An account already exists with this email using a different sign-in method. Please login with your existing account.',
          };
        } else if (e.code == 'invalid-credential') {
          return {
            'success': false,
            'error':
                'Authentication failed. Please try again or use email/password to register.',
          };
        }
        rethrow; // Re-throw to be caught by outer catch block
      }

      // Get user ID and email from Firebase Auth user (avoids People API issues)
      String userId = userCredential.user!.uid;
      String email = userCredential.user!.email ?? '';

      // Firebase Auth user should have email from idToken (no People API needed)
      if (email.isEmpty) {
        // If email is not available from Firebase Auth, it's a problem
        // Don't try to get it from googleUser as it triggers People API
        await auth.signOut();
        await googleSignIn.signOut();
        return {
          'success': false,
          'error':
              'Unable to get email from Google account. Please use email/password to register.',
        };
      }

      email = email.toLowerCase();

      // Check if user already exists in Firestore (by email or UID)
      final emailQuery = await firestore
          .collection(AppConstants.usersCollection)
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      final userDoc = await firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .get();

      // If user exists in Firestore, they should login instead
      if (emailQuery.docs.isNotEmpty || userDoc.exists) {
        await auth.signOut(); // Sign out from Firebase
        await googleSignIn.signOut(); // Sign out from Google
        return {
          'success': false,
          'error':
              'An account with this email already exists. Please login instead.',
        };
      }

      // User doesn't exist - proceed with registration
      // Determine role based on email
      String userRole = 'user';
      if (email == 'admin@gmail.com') {
        userRole = 'admin';
      }

      // Get profile information without triggering People API
      // On web, accessing displayName/photoUrl triggers People API call even with only 'email' scope
      // So we'll use email-based name and skip profile image to avoid People API requirement
      String userName = email.split('@')[0]; // Use email username as name
      String profileImageUrl = ''; // Leave empty to avoid People API call

      // Create user data in Firestore
      Map<String, dynamic> userData = {
        'uid': userId,
        'name': userName,
        'email': email,
        'phone': '',
        'role': userRole,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'profileImageUrl': profileImageUrl,
        'favoriteAttractions': [],
      };

      // Store user data in Firestore
      // Wrap in try-catch to handle any errors after user is created in Firebase Auth
      try {
        await firestore
            .collection(AppConstants.usersCollection)
            .doc(userId)
            .set(userData);
      } catch (e) {
        // If Firestore write fails but user is already in Firebase Auth,
        // sign out and return error
        await auth.signOut();
        try {
          await googleSignIn.signOut();
        } catch (_) {}
        String errorString = e.toString().toLowerCase();
        if (errorString.contains('people api')) {
          return {
            'success': false,
            'error':
                'Account created but failed to save profile. Please login with your email and password.',
          };
        }
        rethrow;
      }

      return {
        'success': true,
        'user': userCredential.user,
        'role': userRole,
        'userData': userData,
        'message': 'Registration successful',
      };
    } on FirebaseAuthException catch (e) {
      // Sign out from Google on error
      try {
        await googleSignIn?.signOut();
      } catch (_) {}

      String errorMessage = 'Google Registration failed';
      if (e.code == 'account-exists-with-different-credential') {
        errorMessage =
            'An account already exists with this email using a different sign-in method. Please login with your existing account.';
      } else if (e.code == 'invalid-credential') {
        errorMessage =
            'Authentication failed. Please try again or use email/password to register.';
      } else if (e.code == 'operation-not-allowed') {
        errorMessage = 'Google Sign-In is not enabled. Please contact support.';
      } else if (e.code == 'user-disabled') {
        errorMessage = 'This account has been disabled.';
      } else if (e.code == 'email-already-in-use') {
        errorMessage =
            'An account with this email already exists. Please login instead.';
      } else {
        errorMessage = 'Google Registration failed: ${e.message ?? e.code}';
      }
      return {'success': false, 'error': errorMessage};
    } catch (e) {
      // Log the error for debugging (can be removed in production)
      print('Google Sign-In Error: ${e.toString()}');

      // First, check if user was successfully created in Firebase Auth before the error
      // This handles cases where error occurs after successful authentication
      User? currentUser = auth.currentUser;
      if (currentUser != null) {
        // User was created successfully in Firebase Auth
        // Check Firestore and return success
        try {
          final userDoc = await firestore
              .collection(AppConstants.usersCollection)
              .doc(currentUser.uid)
              .get();

          if (userDoc.exists) {
            // User exists in both Auth and Firestore - return success
            Map<String, dynamic> userData =
                userDoc.data() as Map<String, dynamic>;
            return {
              'success': true,
              'user': currentUser,
              'role': userData['role'] ?? 'user',
              'userData': userData,
              'message': 'Registration successful',
            };
          } else {
            // User in Auth but not in Firestore - create Firestore document
            String email = currentUser.email ?? '';
            if (email.isEmpty) {
              // If email is not available, we can't proceed
              await auth.signOut();
              try {
                await googleSignIn?.signOut();
              } catch (_) {}
              return {
                'success': false,
                'error':
                    'Account created but email not available. Please use email/password to register.',
              };
            }

            String userRole = 'user';
            if (email.toLowerCase() == 'admin@gmail.com') {
              userRole = 'admin';
            }

            Map<String, dynamic> userData = {
              'uid': currentUser.uid,
              'name': email.split('@')[0],
              'email': email,
              'phone': '',
              'role': userRole,
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
              'profileImageUrl': '',
              'favoriteAttractions': [],
            };

            await firestore
                .collection(AppConstants.usersCollection)
                .doc(currentUser.uid)
                .set(userData);

            return {
              'success': true,
              'user': currentUser,
              'role': userRole,
              'userData': userData,
              'message': 'Registration successful',
            };
          }
        } catch (firestoreError) {
          // If Firestore check fails, still return success since user is in Auth
          String email = currentUser.email ?? '';
          return {
            'success': true,
            'user': currentUser,
            'role': 'user',
            'userData': {
              'uid': currentUser.uid,
              'email': email,
              'name': email.isNotEmpty ? email.split('@')[0] : 'User',
            },
            'message': 'Registration successful',
          };
        }
      }

      // If user was not created, handle the error
      try {
        await googleSignIn?.signOut();
      } catch (_) {}

      // Handle specific error types
      String errorString = e.toString().toLowerCase();

      // Handle People API errors - but first check if user was created
      // People API errors often occur after successful authentication
      bool isPeopleApiError =
          errorString.contains('people api') ||
          errorString.contains('people.googleapis.com') ||
          errorString.contains('service_disabled') ||
          errorString.contains('permission_denied');

      if (isPeopleApiError) {
        // If user was created, return success (People API error is non-critical)
        if (currentUser != null) {
          // This case is already handled above, but just in case
          return {
            'success': true,
            'user': currentUser,
            'role': 'user',
            'userData': {
              'uid': currentUser.uid,
              'email': currentUser.email ?? '',
              'name': (currentUser.email ?? '').split('@')[0],
            },
            'message': 'Registration successful',
          };
        }

        // If user was not created, return error
        return {
          'success': false,
          'error':
              'Google Sign-In requires People API. Please enable it in Google Cloud Console or use email/password to register.',
        };
      }

      // Handle popup_closed or other errors
      if (errorString.contains('popup_closed') ||
          errorString.contains('popup closed') ||
          errorString.contains('cancelled') ||
          errorString.contains('canceled')) {
        return {
          'success': false,
          'error': 'Sign-in canceled',
          'canceled': true,
        };
      }

      // For other errors, show a generic message
      return {
        'success': false,
        'error':
            'Google Sign-In failed. Please try again or use email/password to register.',
      };
    }
  }

  // Sign in with Google
  static Future<Map<String, dynamic>> signInWithGoogle() async {
    try {
      // Initialize Google Sign In
      // For web, clientId should be set in index.html meta tag
      // Or you can pass it directly here if needed
      // Get clientId from Firebase Console > Authentication > Sign-in method > Google
      // Using only 'email' scope to avoid People API requirement
      final GoogleSignIn googleSignIn = GoogleSignIn(
        scopes: ['email'],
        // For web, clientId is read from <meta name="google-signin-client_id"> in index.html
        // Make sure the Client ID in index.html matches your Firebase OAuth Client ID
      );

      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        // User canceled the sign-in or closed the popup
        return {
          'success': false,
          'error': 'Sign-in canceled',
          'canceled': true, // Flag to indicate user canceled
        };
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Get the email from Google account
      String email = googleUser.email.toLowerCase();

      // IMPORTANT: Check if user exists in Firestore database BEFORE authentication
      // Only allow login if email exists in database
      final querySnapshot = await firestore
          .collection(AppConstants.usersCollection)
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        // User email NOT found in database - reject login
        await googleSignIn.signOut(); // Sign out from Google to clear session
        return {
          'success': false,
          'error':
              'No account found with this email. Please register first with email and password.',
        };
      }

      // User email EXISTS in database - proceed with Firebase authentication
      final UserCredential userCredential = await auth.signInWithCredential(
        credential,
      );

      // Get user ID
      String userId = userCredential.user!.uid;

      // Get user data from Firestore
      DocumentSnapshot userDoc = await firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .get();

      Map<String, dynamic> userData;
      String role;

      if (userDoc.exists) {
        // User document exists with this UID
        userData = userDoc.data() as Map<String, dynamic>;
        role = userData['role'] ?? 'user';
      } else {
        // User exists with email but different UID, update the document
        final existingDoc = querySnapshot.docs.first;
        userData = existingDoc.data();
        role = userData['role'] ?? 'user';

        // Get profile information without triggering People API
        // On web, accessing displayName/photoUrl triggers People API call
        // So we'll use existing values or email-based name
        String userName = userData['name'] ?? email.split('@')[0];
        String profileImageUrl = userData['profileImageUrl'] ?? '';
        // Don't access googleUser.displayName or photoUrl to avoid People API call

        // Update document with new UID and Google account info
        await firestore
            .collection(AppConstants.usersCollection)
            .doc(userId)
            .set({
              ...userData,
              'uid': userId,
              'email': email,
              'name': userName,
              'profileImageUrl': profileImageUrl,
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));

        // Delete old document if it has different UID
        if (existingDoc.id != userId) {
          await firestore
              .collection(AppConstants.usersCollection)
              .doc(existingDoc.id)
              .delete();
        }

        // Update userData with the new values
        userData = {
          ...userData,
          'uid': userId,
          'email': email,
          'name': userName,
          'profileImageUrl': profileImageUrl,
        };
      }

      return {
        'success': true,
        'user': userCredential.user,
        'role': role,
        'userData': userData,
        'message': 'Login successful',
      };
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Google Sign-In failed';
      if (e.code == 'account-exists-with-different-credential') {
        errorMessage =
            'An account already exists with this email using a different sign-in method.';
      } else if (e.code == 'invalid-credential') {
        errorMessage = 'Invalid credential. Please try again.';
      } else if (e.code == 'operation-not-allowed') {
        errorMessage = 'Google Sign-In is not enabled. Please contact support.';
      } else if (e.code == 'user-disabled') {
        errorMessage = 'This account has been disabled.';
      } else {
        errorMessage = 'Google Sign-In failed: ${e.message ?? e.code}';
      }
      return {'success': false, 'error': errorMessage};
    } catch (e) {
      // Handle popup_closed or other errors
      String errorString = e.toString().toLowerCase();
      if (errorString.contains('popup_closed') ||
          errorString.contains('popup closed') ||
          errorString.contains('cancelled') ||
          errorString.contains('canceled')) {
        return {
          'success': false,
          'error': 'Sign-in canceled',
          'canceled': true,
        };
      }
      return {'success': false, 'error': 'An error occurred: ${e.toString()}'};
    }
  }

  // Transfer database data from current user to target email
  // Ye function current logged-in user ki saari data ko target email par transfer karega
  static Future<Map<String, dynamic>> transferDatabaseToEmail({
    required String targetEmail,
  }) async {
    try {
      // Get current user
      User? currentUser = auth.currentUser;
      if (currentUser == null) {
        return {
          'success': false,
          'error': 'No user logged in. Please login first.',
        };
      }

      String currentUserId = currentUser.uid;
      String currentEmail = currentUser.email ?? '';

      // Check if transferring to same email
      if (currentEmail.toLowerCase() == targetEmail.toLowerCase()) {
        return {
          'success': false,
          'error': 'You are already logged in with this email.',
        };
      }

      print('🔄 Starting database transfer...');
      print('📤 From: $currentEmail (UID: $currentUserId)');
      print('📥 To: $targetEmail');

      // Find or create target user account
      String targetUserId;
      final targetUserQuery = await firestore
          .collection(AppConstants.usersCollection)
          .where('email', isEqualTo: targetEmail.toLowerCase())
          .limit(1)
          .get();

      if (targetUserQuery.docs.isNotEmpty) {
        // Target user exists in Firestore
        targetUserId = targetUserQuery.docs.first.id;
        print('✅ Target user found in Firestore: $targetUserId');
      } else {
        // User not found in Firestore, check Firebase Auth
        print('⚠️ User not found in Firestore, checking Firebase Auth...');

        // Get all users from Firebase Auth to find the target email
        // Note: We need to check if user exists in Auth
        // If user exists in Auth but not in Firestore, create Firestore document
        try {
          // Try to find user in Auth by attempting to fetch user list
          // Since we can't directly query Auth users, we'll create a placeholder
          // The user should register/login first to create Auth account
          // But we can create the Firestore document with a temporary UID structure

          // Check if there's a way to get the user UID from Auth
          // For now, we'll require the user to be registered first
          // But we'll create a helpful message

          print('❌ Target email not found in Firestore database.');
          print('📝 Creating user document manually...');

          // We can't get UID from email in Auth without the user logging in first
          // So we'll return an error with clear instructions
          return {
            'success': false,
            'error':
                'Target email (abeeraface@gmail.com) not found in database.\n\n'
                'Please do the following:\n'
                '1. Logout from current account\n'
                '2. Register/Login with abeeraface@gmail.com in the app\n'
                '3. Then come back and transfer your data\n\n'
                'Or register abeeraface@gmail.com first, then transfer.',
          };
        } catch (e) {
          return {
            'success': false,
            'error':
                'Target email not found. Please register abeeraface@gmail.com first in the app by:\n'
                '1. Going to Register screen\n'
                '2. Registering with abeeraface@gmail.com\n'
                '3. Then use this transfer function again.',
          };
        }
      }

      // Get current user data
      DocumentSnapshot currentUserDoc = await firestore
          .collection(AppConstants.usersCollection)
          .doc(currentUserId)
          .get();

      if (!currentUserDoc.exists) {
        return {
          'success': false,
          'error': 'Current user data not found in database.',
        };
      }

      Map<String, dynamic> currentUserData =
          currentUserDoc.data() as Map<String, dynamic>;

      // Step 1: Transfer/Update user document
      print('📝 Step 1: Transferring user document...');
      await firestore
          .collection(AppConstants.usersCollection)
          .doc(targetUserId)
          .set({
            ...currentUserData,
            'uid': targetUserId,
            'email': targetEmail.toLowerCase(),
            'updatedAt': FieldValue.serverTimestamp(),
            'transferredFrom': currentUserId,
            'transferredAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      // Step 2: Transfer reviews
      print('📝 Step 2: Transferring reviews...');
      final reviewsSnapshot = await firestore
          .collection(AppConstants.reviewsCollection)
          .where('userId', isEqualTo: currentUserId)
          .get();

      int reviewsTransferred = 0;
      for (var reviewDoc in reviewsSnapshot.docs) {
        await firestore
            .collection(AppConstants.reviewsCollection)
            .doc(reviewDoc.id)
            .update({
              'userId': targetUserId,
              'updatedAt': FieldValue.serverTimestamp(),
            });
        reviewsTransferred++;
      }
      print('✅ Transferred $reviewsTransferred reviews');

      // Step 3: Transfer favorites
      print('📝 Step 3: Transferring favorites...');
      final favoritesSnapshot = await firestore
          .collection(AppConstants.favoritesCollection)
          .where('userId', isEqualTo: currentUserId)
          .get();

      int favoritesTransferred = 0;
      for (var favoriteDoc in favoritesSnapshot.docs) {
        // Check if favorite already exists for target user
        final existingFavorite = await firestore
            .collection(AppConstants.favoritesCollection)
            .where('userId', isEqualTo: targetUserId)
            .where(
              'attractionId',
              isEqualTo: favoriteDoc.data()['attractionId'],
            )
            .limit(1)
            .get();

        if (existingFavorite.docs.isEmpty) {
          await firestore
              .collection(AppConstants.favoritesCollection)
              .doc(favoriteDoc.id)
              .update({
                'userId': targetUserId,
                'updatedAt': FieldValue.serverTimestamp(),
              });
          favoritesTransferred++;
        } else {
          // Delete duplicate favorite
          await firestore
              .collection(AppConstants.favoritesCollection)
              .doc(favoriteDoc.id)
              .delete();
        }
      }
      print('✅ Transferred $favoritesTransferred favorites');

      // Step 4: Update review reactions (likedBy/dislikedBy arrays)
      print('📝 Step 4: Updating review reactions...');
      final allReviewsSnapshot = await firestore
          .collection(AppConstants.reviewsCollection)
          .get();

      int reactionsUpdated = 0;
      for (var reviewDoc in allReviewsSnapshot.docs) {
        Map<String, dynamic> reviewData = reviewDoc.data();
        List<dynamic> likedBy = List.from(reviewData['likedBy'] ?? []);
        List<dynamic> dislikedBy = List.from(reviewData['dislikedBy'] ?? []);

        bool needsUpdate = false;
        Map<String, dynamic> updates = {};

        if (likedBy.contains(currentUserId)) {
          likedBy.remove(currentUserId);
          if (!likedBy.contains(targetUserId)) {
            likedBy.add(targetUserId);
          }
          updates['likedBy'] = likedBy;
          needsUpdate = true;
        }

        if (dislikedBy.contains(currentUserId)) {
          dislikedBy.remove(currentUserId);
          if (!dislikedBy.contains(targetUserId)) {
            dislikedBy.add(targetUserId);
          }
          updates['dislikedBy'] = dislikedBy;
          needsUpdate = true;
        }

        if (needsUpdate) {
          await firestore
              .collection(AppConstants.reviewsCollection)
              .doc(reviewDoc.id)
              .update(updates);
          reactionsUpdated++;
        }
      }
      print('✅ Updated $reactionsUpdated review reactions');

      // Step 5: Transfer notifications
      print('📝 Step 5: Transferring notifications...');
      final notificationsSnapshot = await firestore
          .collection(AppConstants.notificationsCollection)
          .where('userId', isEqualTo: currentUserId)
          .get();

      int notificationsTransferred = 0;
      for (var notificationDoc in notificationsSnapshot.docs) {
        await firestore
            .collection(AppConstants.notificationsCollection)
            .doc(notificationDoc.id)
            .update({
              'userId': targetUserId,
              'updatedAt': FieldValue.serverTimestamp(),
            });
        notificationsTransferred++;
      }
      print('✅ Transferred $notificationsTransferred notifications');

      // Step 6: Transfer chats
      print('📝 Step 6: Transferring chats...');
      final chatsSnapshot = await firestore
          .collection(AppConstants.chatsCollection)
          .where('userId', isEqualTo: currentUserId)
          .get();

      int chatsTransferred = 0;
      for (var chatDoc in chatsSnapshot.docs) {
        await firestore
            .collection(AppConstants.chatsCollection)
            .doc(chatDoc.id)
            .update({
              'userId': targetUserId,
              'updatedAt': FieldValue.serverTimestamp(),
            });
        chatsTransferred++;
      }
      print('✅ Transferred $chatsTransferred chats');

      // Step 7: Transfer messages
      print('📝 Step 7: Transferring messages...');
      final messagesSnapshot = await firestore
          .collection(AppConstants.messagesCollection)
          .where('userId', isEqualTo: currentUserId)
          .get();

      int messagesTransferred = 0;
      for (var messageDoc in messagesSnapshot.docs) {
        await firestore
            .collection(AppConstants.messagesCollection)
            .doc(messageDoc.id)
            .update({
              'userId': targetUserId,
              'updatedAt': FieldValue.serverTimestamp(),
            });
        messagesTransferred++;
      }
      print('✅ Transferred $messagesTransferred messages');

      // Step 8: Transfer activity logs
      print('📝 Step 8: Transferring activity logs...');
      final activityLogsSnapshot = await firestore
          .collection(AppConstants.activityLogsCollection)
          .where('userId', isEqualTo: currentUserId)
          .get();

      int logsTransferred = 0;
      for (var logDoc in activityLogsSnapshot.docs) {
        await firestore
            .collection(AppConstants.activityLogsCollection)
            .doc(logDoc.id)
            .update({
              'userId': targetUserId,
              'updatedAt': FieldValue.serverTimestamp(),
            });
        logsTransferred++;
      }
      print('✅ Transferred $logsTransferred activity logs');

      // Step 9: Update user's favoriteAttractions array if exists
      if (currentUserData['favoriteAttractions'] != null) {
        print('📝 Step 9: Updating favorite attractions array...');
        final targetUserDoc = await firestore
            .collection(AppConstants.usersCollection)
            .doc(targetUserId)
            .get();

        if (targetUserDoc.exists) {
          Map<String, dynamic> targetUserData =
              targetUserDoc.data() as Map<String, dynamic>;
          List<dynamic> targetFavorites = List.from(
            targetUserData['favoriteAttractions'] ?? [],
          );
          List<dynamic> currentFavorites = List.from(
            currentUserData['favoriteAttractions'] ?? [],
          );

          // Merge favorites, avoiding duplicates
          for (var favorite in currentFavorites) {
            if (!targetFavorites.contains(favorite)) {
              targetFavorites.add(favorite);
            }
          }

          await firestore
              .collection(AppConstants.usersCollection)
              .doc(targetUserId)
              .update({
                'favoriteAttractions': targetFavorites,
                'updatedAt': FieldValue.serverTimestamp(),
              });
        }
      }

      print('✅ Database transfer completed successfully!');
      print('📊 Summary:');
      print('   - Reviews: $reviewsTransferred');
      print('   - Favorites: $favoritesTransferred');
      print('   - Review Reactions: $reactionsUpdated');
      print('   - Notifications: $notificationsTransferred');
      print('   - Chats: $chatsTransferred');
      print('   - Messages: $messagesTransferred');
      print('   - Activity Logs: $logsTransferred');

      return {
        'success': true,
        'message': 'Database successfully transferred to $targetEmail',
        'summary': {
          'reviews': reviewsTransferred,
          'favorites': favoritesTransferred,
          'reactions': reactionsUpdated,
          'notifications': notificationsTransferred,
          'chats': chatsTransferred,
          'messages': messagesTransferred,
          'activityLogs': logsTransferred,
        },
      };
    } catch (e) {
      print('❌ Error during database transfer: ${e.toString()}');
      return {
        'success': false,
        'error': 'Database transfer failed: ${e.toString()}',
      };
    }
  }

  // Create Test User/Admin Account (for development/testing)
  // Ye function test account create karta hai
  static Future<Map<String, dynamic>> createTestAccount({
    required bool isAdmin,
  }) async {
    try {
      String email = isAdmin ? 'admin@gmail.com' : 'testuser@gmail.com';
      String password = '123456';
      String name = isAdmin ? 'Admin User' : 'Test User';

      // Check if user already exists
      bool emailExists = await checkEmailExists(email);
      if (emailExists) {
        return {
          'success': false,
          'error':
              'Account already exists with email: $email\nPassword: $password',
        };
      }

      // Create user account
      Map<String, dynamic> result = await registerUser(
        email: email,
        password: password,
        name: name,
      );

      if (result['success'] == true) {
        return {
          'success': true,
          'message':
              '${isAdmin ? "Admin" : "User"} account created successfully!',
          'email': email,
          'password': password,
        };
      } else {
        return result;
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Failed to create test account: ${e.toString()}',
      };
    }
  }
}
