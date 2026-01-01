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
      return {
        'success': false,
        'error': errorMessage,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'An error occurred: ${e.toString()}',
      };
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
        errorMessage = 'No user found with this email. Please register first or check your email address.';
      } else if (e.code == 'wrong-password') {
        errorMessage = 'Wrong password. Please check your password and try again.';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'Invalid email address. Please enter a valid email.';
      } else if (e.code == 'user-disabled') {
        errorMessage = 'User account has been disabled. Please contact support.';
      } else if (e.code == 'too-many-requests') {
        errorMessage = 'Too many failed login attempts. Please try again later.';
      } else if (e.code == 'network-request-failed') {
        errorMessage = 'Network error. Please check your internet connection.';
      } else if (e.code == 'invalid-credential' || e.code == 'invalid-verification-code' || e.code == 'invalid-verification-id') {
        errorMessage = 'Invalid credentials. Please check your email and password. If you recently changed your password, try logging in again.';
      } else if (e.code == 'credential-already-in-use') {
        errorMessage = 'This credential is already associated with a different account.';
      } else {
        errorMessage = 'Login failed: ${e.message ?? e.code}. Please check your email and password.';
      }
      return {
        'success': false,
        'error': errorMessage,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'An error occurred: ${e.toString()}',
      };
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
        final callable = FirebaseFunctions.instanceFor().httpsCallable('sendOtpEmail');
        await callable.call({
          'email': email.trim(),
          'otp': otp,
        });
        
        return {
          'success': true,
          'message': 'OTP sent to email',
        };
      } catch (e) {
        // If Cloud Function not deployed, fallback to console
        print('⚠️ Cloud Function not available. OTP: $otp');
        print('📧 Setup Cloud Function to send actual emails. Check EMAIL_SETUP.md');
        
        // OTP is still stored in Firestore, user can check console
        return {
          'success': true,
          'message': 'OTP generated. Check console for OTP (Email service not configured)',
          'otp': otp, // For development/testing
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Failed to send OTP: ${e.toString()}',
      };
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
        return {
          'success': false,
          'error': 'Invalid OTP. Please try again.',
        };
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
        return {
          'success': false,
          'error': 'User not found.',
        };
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
        return {
          'success': false,
          'error': 'User not found',
        };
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
      return {
        'success': false,
        'error': 'Login failed: ${e.toString()}',
      };
    }
  }

  // Register with Google
  static Future<Map<String, dynamic>> registerWithGoogle() async {
    try {
      // Initialize Google Sign In
      final GoogleSignIn googleSignIn = GoogleSignIn(
        scopes: ['email', 'profile'],
        // Note: 'profile' scope requires People API to be enabled in Google Cloud Console
        // Enable it here: https://console.developers.google.com/apis/api/people.googleapis.com/overview?project=851116198982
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
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Get the email from Google account
      String email = googleUser.email.toLowerCase();

      // Check if user already exists in Firestore
      final querySnapshot = await firestore
          .collection(AppConstants.usersCollection)
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        // User already exists
        await googleSignIn.signOut(); // Sign out from Google to clear session
        return {
          'success': false,
          'error': 'An account with this email already exists. Please login instead.',
        };
      }

      // User doesn't exist - proceed with registration
      final UserCredential userCredential = await auth.signInWithCredential(credential);

      // Get user ID
      String userId = userCredential.user!.uid;

      // Determine role based on email
      String userRole = 'user';
      if (email == 'admin@gmail.com') {
        userRole = 'admin';
      }

      // Create user data in Firestore
      Map<String, dynamic> userData = {
        'uid': userId,
        'name': googleUser.displayName ?? '',
        'email': email,
        'phone': '',
        'role': userRole,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'profileImageUrl': googleUser.photoUrl ?? '',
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
        'role': userRole,
        'userData': userData,
        'message': 'Registration successful',
      };
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Google Registration failed';
      if (e.code == 'account-exists-with-different-credential') {
        errorMessage = 'An account already exists with this email using a different sign-in method.';
      } else if (e.code == 'invalid-credential') {
        errorMessage = 'Invalid credential. Please try again.';
      } else if (e.code == 'operation-not-allowed') {
        errorMessage = 'Google Sign-In is not enabled. Please contact support.';
      } else if (e.code == 'user-disabled') {
        errorMessage = 'This account has been disabled.';
      } else {
        errorMessage = 'Google Registration failed: ${e.message ?? e.code}';
      }
      return {
        'success': false,
        'error': errorMessage,
      };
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
      return {
        'success': false,
        'error': 'An error occurred: ${e.toString()}',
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
      final GoogleSignIn googleSignIn = GoogleSignIn(
        scopes: ['email', 'profile'],
        // For web, clientId is read from <meta name="google-signin-client_id"> in index.html
        // Make sure the Client ID in index.html matches your Firebase OAuth Client ID
        // Note: 'profile' scope requires People API to be enabled in Google Cloud Console
        // Enable it here: https://console.developers.google.com/apis/api/people.googleapis.com/overview?project=851116198982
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
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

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
          'error': 'No account found with this email. Please register first with email and password.',
        };
      }

      // User email EXISTS in database - proceed with Firebase authentication
      final UserCredential userCredential = await auth.signInWithCredential(credential);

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

        // Update document with new UID and Google account info
        await firestore
            .collection(AppConstants.usersCollection)
            .doc(userId)
            .set({
          ...userData,
          'uid': userId,
          'email': email,
          'name': googleUser.displayName ?? userData['name'] ?? '',
          'profileImageUrl': googleUser.photoUrl ?? userData['profileImageUrl'] ?? '',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        // Delete old document if it has different UID
        if (existingDoc.id != userId) {
          await firestore
              .collection(AppConstants.usersCollection)
              .doc(existingDoc.id)
              .delete();
        }

        userData = {
          ...userData,
          'uid': userId,
          'email': email,
          'name': googleUser.displayName ?? userData['name'] ?? '',
          'profileImageUrl': googleUser.photoUrl ?? userData['profileImageUrl'] ?? '',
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
        errorMessage = 'An account already exists with this email using a different sign-in method.';
      } else if (e.code == 'invalid-credential') {
        errorMessage = 'Invalid credential. Please try again.';
      } else if (e.code == 'operation-not-allowed') {
        errorMessage = 'Google Sign-In is not enabled. Please contact support.';
      } else if (e.code == 'user-disabled') {
        errorMessage = 'This account has been disabled.';
      } else {
        errorMessage = 'Google Sign-In failed: ${e.message ?? e.code}';
      }
      return {
        'success': false,
        'error': errorMessage,
      };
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
      return {
        'success': false,
        'error': 'An error occurred: ${e.toString()}',
      };
    }
  }
}

