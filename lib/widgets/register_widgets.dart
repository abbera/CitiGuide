import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/theme.dart';

// Register Form Card Widget
class RegisterFormCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;

  const RegisterFormCard({
    super.key,
    required this.child,
    this.margin,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin ?? const EdgeInsets.symmetric(horizontal: 24.0),
      padding: padding ?? const EdgeInsets.all(28.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: child,
    );
  }
}

// Custom Name Field Widget
class CustomNameField extends StatelessWidget {
  final TextEditingController controller;
  final String? Function(String?)? validator;

  const CustomNameField({
    super.key,
    required this.controller,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.name,
      textCapitalization: TextCapitalization.words,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Colors.black87,
        letterSpacing: 0.2,
      ),
      decoration: InputDecoration(
        labelText: 'Full Name',
        labelStyle: TextStyle(
          color: Colors.grey[600],
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
        hintText: 'Enter your full name',
        hintStyle: TextStyle(
          color: Colors.grey[400],
          fontWeight: FontWeight.w400,
        ),
        prefixIcon: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.primaryBlue.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.person_outlined,
            color: AppTheme.primaryBlue,
            size: 22,
          ),
        ),
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: Colors.grey[200]!,
            width: 2,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: AppTheme.primaryBlue,
            width: 3,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: Colors.red,
            width: 2.5,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: Colors.red,
            width: 3,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 20,
        ),
      ),
      validator: validator ??
          (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter your name';
            }
            if (value.length < 2) {
              return 'Name must be at least 2 characters';
            }
            return null;
          },
    );
  }
}

// Custom Confirm Password Field Widget
class CustomConfirmPasswordField extends StatefulWidget {
  final TextEditingController controller;
  final TextEditingController passwordController;
  final String? Function(String?)? validator;

  const CustomConfirmPasswordField({
    super.key,
    required this.controller,
    required this.passwordController,
    this.validator,
  });

  @override
  State<CustomConfirmPasswordField> createState() =>
      _CustomConfirmPasswordFieldState();
}

class _CustomConfirmPasswordFieldState
    extends State<CustomConfirmPasswordField> {
  bool _isPasswordVisible = false;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: !_isPasswordVisible,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Colors.black87,
        letterSpacing: 0.2,
      ),
      decoration: InputDecoration(
        labelText: 'Confirm Password',
        labelStyle: TextStyle(
          color: Colors.grey[600],
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
        hintText: 'Re-enter your password',
        hintStyle: TextStyle(
          color: Colors.grey[400],
          fontWeight: FontWeight.w400,
        ),
        prefixIcon: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.primaryBlue.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.lock_outlined,
            color: AppTheme.primaryBlue,
            size: 22,
          ),
        ),
        suffixIcon: Container(
          margin: const EdgeInsets.only(right: 8),
          child: IconButton(
            icon: Icon(
              _isPasswordVisible
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: AppTheme.primaryBlue,
              size: 24,
            ),
            onPressed: () {
              setState(() {
                _isPasswordVisible = !_isPasswordVisible;
              });
            },
          ),
        ),
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: Colors.grey[200]!,
            width: 2,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: AppTheme.primaryBlue,
            width: 3,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: Colors.red,
            width: 2.5,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: Colors.red,
            width: 3,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 20,
        ),
      ),
      validator: widget.validator ??
          (value) {
            if (value == null || value.isEmpty) {
              return 'Please confirm your password';
            }
            if (value != widget.passwordController.text) {
              return 'Passwords do not match';
            }
            return null;
          },
    );
  }
}

// Custom Phone Field Widget for Pakistani Numbers
class CustomPhoneField extends StatefulWidget {
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final bool isRequired;

  const CustomPhoneField({
    super.key,
    required this.controller,
    this.validator,
    this.isRequired = false,
  });

  @override
  State<CustomPhoneField> createState() => _CustomPhoneFieldState();
}

class _CustomPhoneFieldState extends State<CustomPhoneField> {
  static const String countryCode = '+92';
  static const int maxDigits = 10; // 10 digits after country code

  @override
  void initState() {
    super.initState();
    // Add listener to format phone number
    widget.controller.addListener(_formatPhoneNumber);
    // Set initial value if empty
    if (widget.controller.text.isEmpty) {
      widget.controller.text = countryCode;
      widget.controller.selection = TextSelection.fromPosition(
        TextPosition(offset: countryCode.length),
      );
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_formatPhoneNumber);
    super.dispose();
  }

  void _formatPhoneNumber() {
    final text = widget.controller.text;

    // If text doesn't start with +92, add it
    if (!text.startsWith(countryCode)) {
      // Remove all non-digits
      final digitsOnly = text.replaceAll(RegExp(r'[^\d]'), '');
      
      // If empty or just country code digits, set to +92
      if (digitsOnly.isEmpty || digitsOnly == '92') {
        widget.controller.value = TextEditingValue(
          text: countryCode,
          selection: TextSelection.collapsed(offset: countryCode.length),
        );
        return;
      }

      // Remove country code if user typed it
      String phoneDigits = digitsOnly;
      if (phoneDigits.startsWith('92') && phoneDigits.length > 2) {
        phoneDigits = phoneDigits.substring(2);
      }

      // Limit to 10 digits
      if (phoneDigits.length > maxDigits) {
        phoneDigits = phoneDigits.substring(0, maxDigits);
      }

      // Format as +92XXXXXXXXXX
      final formatted = '$countryCode$phoneDigits';
      final newOffset = formatted.length;

      widget.controller.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: newOffset),
      );
    } else {
      // Text already starts with +92, just keep digits
      final digitsAfterCode = text.substring(countryCode.length);
      final digitsOnly = digitsAfterCode.replaceAll(RegExp(r'[^\d]'), '');
      
      // Limit to 10 digits
      final limitedDigits = digitsOnly.length > maxDigits
          ? digitsOnly.substring(0, maxDigits)
          : digitsOnly;

      final formatted = '$countryCode$limitedDigits';
      final newOffset = formatted.length;

      widget.controller.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: newOffset),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      keyboardType: TextInputType.phone,
      inputFormatters: [
        // Only allow digits and + sign
        FilteringTextInputFormatter.allow(RegExp(r'[\d+]')),
      ],
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Colors.black87,
        letterSpacing: 0.2,
      ),
      decoration: InputDecoration(
        labelText: 'Phone Number (Optional)',
        labelStyle: TextStyle(
          color: Colors.grey[600],
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
        hintText: '+92XXXXXXXXXX',
        hintStyle: TextStyle(
          color: Colors.grey[400],
          fontWeight: FontWeight.w400,
        ),
        prefixIcon: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.primaryBlue.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.phone_outlined,
            color: AppTheme.primaryBlue,
            size: 22,
          ),
        ),
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: Colors.grey[200]!,
            width: 2,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: AppTheme.primaryBlue,
            width: 3,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: Colors.red,
            width: 2.5,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: Colors.red,
            width: 3,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 20,
        ),
      ),
      validator: widget.isRequired
          ? (widget.validator ??
              (value) {
                if (value == null || value.isEmpty || value == countryCode) {
                  return 'Please enter your phone number';
                }
                // Remove country code and check digits
                final digitsOnly = value.replaceAll(RegExp(r'[^\d]'), '');
                String phoneDigits = digitsOnly;
                if (phoneDigits.startsWith('92') && phoneDigits.length > 2) {
                  phoneDigits = phoneDigits.substring(2);
                }
                if (phoneDigits.length != maxDigits) {
                  return 'Phone number must be exactly 10 digits';
                }
                // Check if starts with valid Pakistani mobile prefix (03XX or 3XX)
                if (!phoneDigits.startsWith('03') && !phoneDigits.startsWith('3')) {
                  return 'Pakistani mobile number must start with 03 or 3';
                }
                return null;
              })
          : (value) {
              // Optional validation - if user enters something, validate it
              if (value != null && value.isNotEmpty && value != countryCode) {
                final digitsOnly = value.replaceAll(RegExp(r'[^\d]'), '');
                String phoneDigits = digitsOnly;
                if (phoneDigits.startsWith('92') && phoneDigits.length > 2) {
                  phoneDigits = phoneDigits.substring(2);
                }
                if (phoneDigits.isNotEmpty && phoneDigits.length != maxDigits) {
                  return 'Phone number must be exactly 10 digits';
                }
                if (phoneDigits.isNotEmpty && 
                    !phoneDigits.startsWith('03') && 
                    !phoneDigits.startsWith('3')) {
                  return 'Pakistani mobile number must start with 03 or 3';
                }
              }
              return widget.validator?.call(value);
            },
    );
  }
}

// Custom Register Button Widget
class CustomRegisterButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLoading;
  final String text;

  const CustomRegisterButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
    this.text = 'Register',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryBlue.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryBlue,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: isLoading
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(
                text,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1,
                ),
              ),
      ),
    );
  }
}

// Login Link Widget
class LoginLinkWidget extends StatelessWidget {
  final VoidCallback onTap;
  final String questionText;
  final String linkText;

  const LoginLinkWidget({
    super.key,
    required this.onTap,
    this.questionText = 'Already have an account? ',
    this.linkText = 'Login',
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          questionText,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 15,
          ),
        ),
        GestureDetector(
          onTap: onTap,
          child: const Text(
            'Login',
            style: TextStyle(
              color: AppTheme.primaryBlue,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ),
      ],
    );
  }
}

