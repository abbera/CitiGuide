import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../widgets/login_widgets.dart';
import '../../services/firebase_service.dart';

class EmailOtpLoginScreen extends StatefulWidget {
  const EmailOtpLoginScreen({super.key});

  @override
  State<EmailOtpLoginScreen> createState() => _EmailOtpLoginScreenState();
}

class _EmailOtpLoginScreenState extends State<EmailOtpLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final List<TextEditingController> _otpControllers = List.generate(
    6,
    (index) => TextEditingController(),
  );
  final List<FocusNode> _otpFocusNodes = List.generate(
    6,
    (index) => FocusNode(),
  );

  bool _isOtpSent = false;
  bool _isLoading = false;
  bool _isVerifying = false;
  int _resendTimer = 0;
  String _userEmail = '';

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    for (var controller in _otpControllers) {
      controller.dispose();
    }
    for (var node in _otpFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _userEmail = _emailController.text.trim();
      });

      try {
        // Send OTP via Firebase
        Map<String, dynamic> result = await FirebaseService.sendOtpToEmail(
          _userEmail,
        );

        if (mounted) {
          setState(() {
            _isLoading = false;
          });

          if (result['success'] == true) {
            setState(() {
              _isOtpSent = true;
              _resendTimer = 60; // 60 seconds timer
            });
            _startResendTimer();
            _focusFirstOtpField();

            // Show OTP in console for development (remove in production)
            String otp = result['otp'] ?? '';
            if (otp.isNotEmpty) {
              print('🔐 OTP for $_userEmail: $otp');
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('OTP sent to $_userEmail\nOTP: $otp (Check console)'),
                  backgroundColor: AppTheme.primaryBlue,
                  duration: const Duration(seconds: 5),
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('OTP sent to $_userEmail'),
                  backgroundColor: AppTheme.primaryBlue,
                ),
              );
            }
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result['error'] ?? 'Failed to send OTP'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  void _startResendTimer() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted && _resendTimer > 0) {
        setState(() {
          _resendTimer--;
        });
        _startResendTimer();
      }
    });
  }

  void _focusFirstOtpField() {
    FocusScope.of(context).requestFocus(_otpFocusNodes[0]);
  }

  void _handleOtpInput(int index, String value) {
    if (value.length == 1) {
      _otpControllers[index].text = value;
      if (index < 5) {
        FocusScope.of(context).requestFocus(_otpFocusNodes[index + 1]);
      } else {
        _otpFocusNodes[index].unfocus();
        _verifyOtp();
      }
    } else if (value.isEmpty && index > 0) {
      FocusScope.of(context).requestFocus(_otpFocusNodes[index - 1]);
    }
  }

  Future<void> _verifyOtp() async {
    String otp = _otpControllers.map((controller) => controller.text).join();

    if (otp.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter complete OTP'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isVerifying = true;
    });

    try {
      // Verify OTP via Firebase
      Map<String, dynamic> result = await FirebaseService.verifyOtp(
        email: _userEmail,
        otp: otp,
      );

      if (mounted) {
        setState(() {
          _isVerifying = false;
        });

        if (result['success'] == true) {
          String role = result['role'] ?? 'user';
          String userId = result['userId'] ?? '';

          // Login user after OTP verification
          Map<String, dynamic> loginResult =
              await FirebaseService.loginWithOtpVerified(
            email: _userEmail,
            userId: userId,
          );

          if (loginResult['success'] == true) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Login successful!'),
                backgroundColor: Colors.green,
              ),
            );

            // Navigate based on role
            Future.delayed(const Duration(seconds: 1), () {
              if (mounted) {
                if (role == 'admin') {
                  Navigator.pushReplacementNamed(
                      context, AppRoutes.adminDashboard);
                } else {
                  Navigator.pushReplacementNamed(context, AppRoutes.home);
                }
              }
            });
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(loginResult['error'] ?? 'Login failed'),
                backgroundColor: Colors.red,
              ),
            );
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['error'] ?? 'Invalid OTP'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isVerifying = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _resendOtp() {
    if (_resendTimer == 0) {
      setState(() {
        _isOtpSent = false;
        for (var controller in _otpControllers) {
          controller.clear();
        }
        _resendTimer = 60;
      });
      _sendOtp();
    }
  }

  void _goBackToLogin() {
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryBlue,
      body: GradientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 20),

                // Back Button
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: IconButton(
                      icon: const Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                        size: 28,
                      ),
                      onPressed: _goBackToLogin,
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Logo Section
                const LoginLogoWidget(),
                const SizedBox(height: 30),

                // Welcome Text
                LoginWelcomeWidget(
                  title: _isOtpSent ? 'Enter OTP' : 'Email OTP Login',
                  subtitle: _isOtpSent
                      ? 'We sent a 6-digit code to $_userEmail'
                      : 'Enter your email to receive OTP',
                ),
                const SizedBox(height: 50),

                // Form Card
                LoginFormCard(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!_isOtpSent) ...[
                          // Email Field
                          CustomEmailField(
                            controller: _emailController,
                          ),
                          const SizedBox(height: 32),

                          // Send OTP Button
                          CustomLoginButton(
                            onPressed: _sendOtp,
                            isLoading: _isLoading,
                            text: 'Send OTP',
                          ),
                        ] else ...[
                          // OTP Input Fields
                          const Text(
                            'Enter 6-digit OTP',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),

                          // OTP Pin Fields
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: List.generate(
                              6,
                              (index) => SizedBox(
                                width: 45,
                                height: 55,
                                child: TextFormField(
                                  controller: _otpControllers[index],
                                  focusNode: _otpFocusNodes[index],
                                  textAlign: TextAlign.center,
                                  keyboardType: TextInputType.number,
                                  maxLength: 1,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  decoration: InputDecoration(
                                    counterText: '',
                                    filled: true,
                                    fillColor: AppTheme.veryLightBlue,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none,
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: AppTheme.primaryBlue,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  onChanged: (value) {
                                    _handleOtpInput(index, value);
                                  },
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),

                          // Verify Button
                          CustomLoginButton(
                            onPressed: _verifyOtp,
                            isLoading: _isVerifying,
                            text: 'Verify OTP',
                          ),
                          const SizedBox(height: 24),

                          // Resend OTP
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "Didn't receive code? ",
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 14,
                                ),
                              ),
                              if (_resendTimer > 0)
                                Text(
                                  'Resend in ${_resendTimer}s',
                                  style: const TextStyle(
                                    color: AppTheme.primaryBlue,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              else
                                GestureDetector(
                                  onTap: _resendOtp,
                                  child: const Text(
                                    'Resend OTP',
                                    style: TextStyle(
                                      color: AppTheme.primaryBlue,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Change Email
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _isOtpSent = false;
                                for (var controller in _otpControllers) {
                                  controller.clear();
                                }
                                _resendTimer = 0;
                              });
                            },
                            child: const Text(
                              'Change Email',
                              style: TextStyle(
                                color: AppTheme.primaryBlue,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

