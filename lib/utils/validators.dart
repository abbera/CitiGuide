class Validators {
  // Email validation
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email required hai';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value)) {
      return 'Valid email address enter karein';
    }
    return null;
  }

  // Password validation
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password required hai';
    }
    if (value.length < 6) {
      return 'Password kam se kam 6 characters ka hona chahiye';
    }
    return null;
  }

  // Name validation
  static String? validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Name required hai';
    }
    if (value.length < 2) {
      return 'Name kam se kam 2 characters ka hona chahiye';
    }
    return null;
  }

  // Phone validation
  static String? validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Phone number required hai';
    }
    final phoneRegex = RegExp(r'^[0-9]{10,11}$');
    if (!phoneRegex.hasMatch(value)) {
      return 'Valid phone number enter karein';
    }
    return null;
  }

  // OTP validation
  static String? validateOTP(String? value) {
    if (value == null || value.isEmpty) {
      return 'OTP required hai';
    }
    if (value.length != 6) {
      return 'OTP 6 digits ka hona chahiye';
    }
    if (!RegExp(r'^[0-9]{6}$').hasMatch(value)) {
      return 'Sirf numbers allowed hain';
    }
    return null;
  }

  // Required field validation
  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return '$fieldName required hai';
    }
    return null;
  }
}

