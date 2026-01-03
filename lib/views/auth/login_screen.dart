import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:animations/animations.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../widgets/login_widgets.dart';
import '../../services/firebase_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  late AnimationController _logoController;
  late AnimationController _welcomeController;
  late AnimationController _formController;
  late AnimationController _backgroundController;

  late Animation<double> _logoFade;
  late Animation<double> _logoScale;
  late Animation<Offset> _logoSlide;

  late Animation<double> _welcomeFade;
  late Animation<Offset> _welcomeSlide;

  late Animation<double> _formFade;
  late Animation<Offset> _formSlide;
  late Animation<double> _formScale;

  @override
  void initState() {
    super.initState();

    // Logo Animation
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    _logoScale = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.0, 0.8, curve: Curves.elasticOut),
      ),
    );

    _logoSlide = Tween<Offset>(begin: const Offset(0, -0.5), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _logoController,
            curve: const Interval(0.0, 0.8, curve: Curves.easeOut),
          ),
        );

    // Welcome Text Animation
    _welcomeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _welcomeFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _welcomeController,
        curve: const Interval(0.0, 1.0, curve: Curves.easeOut),
      ),
    );

    _welcomeSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _welcomeController,
            curve: const Interval(0.0, 1.0, curve: Curves.easeOut),
          ),
        );

    // Form Animation
    _formController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _formFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _formController,
        curve: const Interval(0.0, 1.0, curve: Curves.easeOut),
      ),
    );

    _formSlide = Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _formController,
            curve: const Interval(0.0, 1.0, curve: Curves.easeOut),
          ),
        );

    _formScale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _formController,
        curve: const Interval(0.0, 1.0, curve: Curves.easeOut),
      ),
    );

    // Background Animation
    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    // Start animations with delay
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        _logoController.forward();
      }
    });

    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) {
        _welcomeController.forward();
      }
    });

    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) {
        _formController.forward();
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _logoController.dispose();
    _welcomeController.dispose();
    _formController.dispose();
    _backgroundController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        // Login with Firebase
        Map<String, dynamic> result = await FirebaseService.loginUser(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );

        if (mounted) {
          setState(() {
            _isLoading = false;
          });

          if (result['success'] == true) {
            String role = result['role'] ?? 'user';
            // Get user name from userData
            Map<String, dynamic>? userData = result['userData'];
            String userName = userData?['name'] ?? 'User';

            // Show success message with user name
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Login successful! Welcome $userName'),
                backgroundColor: Colors.green,
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            );

            // Navigate based on role
            if (role == 'admin') {
              Navigator.pushReplacementNamed(context, AppRoutes.adminDashboard);
            } else {
              Navigator.pushReplacementNamed(context, AppRoutes.home);
            }
          } else {
            // Show error message with better formatting
            final errorMessage = result['error'] ?? 'Login failed';
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        errorMessage,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                margin: const EdgeInsets.all(16),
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

  void _navigateToRegister() {
    Navigator.pushNamed(context, AppRoutes.register);
  }

  Future<void> _handleForgotPassword() async {
    final emailController = TextEditingController();
    bool isSending = false;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.lock_reset,
                  color: AppTheme.primaryBlue,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Reset Password',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter your email address and we\'ll send you a link to reset your password.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: emailController,
                decoration: InputDecoration(
                  labelText: 'Email',
                  hintText: 'Enter your email',
                  prefixIcon: const Icon(Icons.email_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.primaryBlue, width: 2),
                  ),
                ),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                onSubmitted: (value) {
                  if (value.isNotEmpty && !isSending) {
                    _sendPasswordResetEmail(emailController.text.trim(), setDialogState, () {
                      isSending = true;
                    }, () {
                      isSending = false;
                    });
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSending
                  ? null
                  : () {
                      Navigator.pop(context);
                    },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSending
                  ? null
                  : () {
                      if (emailController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter your email address'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }
                      _sendPasswordResetEmail(
                        emailController.text.trim(),
                        setDialogState,
                        () {
                          isSending = true;
                        },
                        () {
                          isSending = false;
                        },
                      );
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: isSending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Send Reset Link'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendPasswordResetEmail(
    String email,
    StateSetter setDialogState,
    VoidCallback onStart,
    VoidCallback onEnd,
  ) async {
    // Validate email format
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid email address'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    setDialogState(onStart);

    try {
      await FirebaseService.auth.sendPasswordResetEmail(email: email);

      if (mounted) {
        setDialogState(onEnd);
        Navigator.pop(context); // Close dialog

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Password reset email sent to $email',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setDialogState(onEnd);

        String errorMessage = 'Failed to send reset email';
        if (e.toString().contains('user-not-found')) {
          errorMessage = 'No account found with this email address';
        } else if (e.toString().contains('invalid-email')) {
          errorMessage = 'Invalid email address';
        } else if (e.toString().contains('network')) {
          errorMessage = 'Network error. Please check your connection';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    errorMessage,
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: AnimatedBuilder(
        animation: _backgroundController,
        builder: (context, child) {
          return Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                stops: const [0.0, 0.3, 0.6, 0.85, 1.0],
                colors: [
                  AppTheme.primaryBlue,
                  AppTheme.primaryBlue.withOpacity(0.95),
                  const Color(0xFF5B9DFF),
                  const Color(0xFF4A8EFF),
                  const Color(0xFF3D7FFF),
                ],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Animated Background Circles
                ...List.generate(5, (index) {
                  return Positioned(
                    left: (screenWidth * 0.2 * index) % screenWidth,
                    top: (screenHeight * 0.15 * index) % screenHeight,
                    child:
                        Container(
                              width: 200 + (index * 50),
                              height: 200 + (index * 50),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    Colors.white.withOpacity(
                                      0.1 - (index * 0.015),
                                    ),
                                    Colors.white.withOpacity(0.0),
                                  ],
                                ),
                              ),
                            )
                            .animate(
                              onPlay: (controller) => controller.repeat(),
                            )
                            .moveY(
                              begin: 0,
                              end: 50,
                              duration: (3000 + index * 500).ms,
                              curve: Curves.easeInOut,
                            )
                            .then()
                            .moveY(
                              begin: 50,
                              end: 0,
                              duration: (3000 + index * 500).ms,
                              curve: Curves.easeInOut,
                            ),
                  );
                }),

                // Main Content
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: IntrinsicHeight(
                            child: Column(
                              children: [
                                // Top Section with Logo and Welcome
                                Expanded(
                                  flex: 2,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const SizedBox(height: 20),

                                      // Logo Section with Enhanced Animation
                                      const LoginLogoWidget()
                                          .animate()
                                          .fadeIn(
                                            duration: 800.ms,
                                            curve: Curves.easeOut,
                                          )
                                          .scale(
                                            begin: const Offset(0.3, 0.3),
                                            end: const Offset(1, 1),
                                            duration: 1000.ms,
                                            curve: Curves.elasticOut,
                                          )
                                          .slideY(
                                            begin: -0.3,
                                            end: 0,
                                            duration: 800.ms,
                                            curve: Curves.easeOut,
                                          )
                                          .shimmer(
                                            delay: 500.ms,
                                            duration: 1000.ms,
                                            color: Colors.white.withOpacity(
                                              0.3,
                                            ),
                                          ),
                                      const SizedBox(height: 20),

                                      // Welcome Text with Enhanced Animation
                                      const LoginWelcomeWidget(
                                            title: 'Welcome Back!',
                                            subtitle:
                                                'Login to continue exploring your city',
                                          )
                                          .animate()
                                          .fadeIn(
                                            duration: 600.ms,
                                            delay: 200.ms,
                                            curve: Curves.easeOut,
                                          )
                                          .slideY(
                                            begin: 0.3,
                                            end: 0,
                                            duration: 700.ms,
                                            delay: 200.ms,
                                            curve: Curves.easeOutCubic,
                                          )
                                          .blur(
                                            begin: const Offset(10, 0),
                                            end: Offset.zero,
                                            duration: 600.ms,
                                            delay: 200.ms,
                                          ),
                                    ],
                                  ),
                                ),

                                // Form Card Section - Moved up
                                Expanded(
                                  flex: 3,
                                  child: Container(
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: const BorderRadius.only(
                                        topLeft: Radius.circular(40),
                                        topRight: Radius.circular(40),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.15),
                                          blurRadius: 40,
                                          offset: const Offset(0, -15),
                                          spreadRadius: 5,
                                        ),
                                      ],
                                    ),
                                    child:
                                        SingleChildScrollView(
                                              physics:
                                                  const BouncingScrollPhysics(),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.fromLTRB(
                                                      24,
                                                      32,
                                                      24,
                                                      24,
                                                    ),
                                                child: Form(
                                                  key: _formKey,
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .stretch,
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      // Email Field
                                                      CustomEmailField(
                                                            controller:
                                                                _emailController,
                                                          )
                                                          .animate()
                                                          .fadeIn(
                                                            duration: 500.ms,
                                                            delay: 400.ms,
                                                            curve:
                                                                Curves.easeOut,
                                                          )
                                                          .slideX(
                                                            begin: -0.2,
                                                            end: 0,
                                                            duration: 600.ms,
                                                            delay: 400.ms,
                                                            curve: Curves
                                                                .easeOutCubic,
                                                          )
                                                          .scale(
                                                            begin: const Offset(
                                                              0.9,
                                                              0.9,
                                                            ),
                                                            end: const Offset(
                                                              1,
                                                              1,
                                                            ),
                                                            duration: 500.ms,
                                                            delay: 400.ms,
                                                          ),
                                                      const SizedBox(
                                                        height: 20,
                                                      ),

                                                      // Password Field
                                                      CustomPasswordField(
                                                            controller:
                                                                _passwordController,
                                                          )
                                                          .animate()
                                                          .fadeIn(
                                                            duration: 500.ms,
                                                            delay: 500.ms,
                                                            curve:
                                                                Curves.easeOut,
                                                          )
                                                          .slideX(
                                                            begin: -0.2,
                                                            end: 0,
                                                            duration: 600.ms,
                                                            delay: 500.ms,
                                                            curve: Curves
                                                                .easeOutCubic,
                                                          )
                                                          .scale(
                                                            begin: const Offset(
                                                              0.9,
                                                              0.9,
                                                            ),
                                                            end: const Offset(
                                                              1,
                                                              1,
                                                            ),
                                                            duration: 500.ms,
                                                            delay: 500.ms,
                                                          ),
                                                      // Forgot Password Link
                                                      Align(
                                                        alignment: Alignment.centerRight,
                                                        child: TextButton(
                                                          onPressed: _handleForgotPassword,
                                                          style: TextButton.styleFrom(
                                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                          ),
                                                          child: Text(
                                                            'Forgot Password?',
                                                            style: TextStyle(
                                                              color: AppTheme.primaryBlue,
                                                              fontSize: 14,
                                                              fontWeight: FontWeight.w600,
                                                            ),
                                                          ),
                                                        ),
                                                      )
                                                          .animate()
                                                          .fadeIn(
                                                            duration: 500.ms,
                                                            delay: 550.ms,
                                                            curve: Curves.easeOut,
                                                          )
                                                          .slideX(
                                                            begin: 0.1,
                                                            end: 0,
                                                            duration: 500.ms,
                                                            delay: 550.ms,
                                                            curve: Curves.easeOut,
                                                          ),
                                                      const SizedBox(
                                                        height: 20,
                                                      ),

                                                      // Login Button
                                                      CustomLoginButton(
                                                            onPressed:
                                                                _handleLogin,
                                                            isLoading:
                                                                _isLoading,
                                                          )
                                                          .animate()
                                                          .fadeIn(
                                                            duration: 500.ms,
                                                            delay: 600.ms,
                                                            curve:
                                                                Curves.easeOut,
                                                          )
                                                          .scale(
                                                            begin: const Offset(
                                                              0.8,
                                                              0.8,
                                                            ),
                                                            end: const Offset(
                                                              1,
                                                              1,
                                                            ),
                                                            duration: 600.ms,
                                                            delay: 600.ms,
                                                            curve: Curves
                                                                .elasticOut,
                                                          )
                                                          .shimmer(
                                                            delay: 1000.ms,
                                                            duration: 1500.ms,
                                                            color: Colors.white
                                                                .withOpacity(
                                                                  0.5,
                                                                ),
                                                          ),
                                                      const SizedBox(
                                                        height: 28,
                                                      ),

                                                      // Register Link
                                                      RegisterLinkWidget(
                                                            onTap:
                                                                _navigateToRegister,
                                                          )
                                                          .animate()
                                                          .fadeIn(
                                                            duration: 500.ms,
                                                            delay: 800.ms,
                                                            curve:
                                                                Curves.easeOut,
                                                          )
                                                          .slideY(
                                                            begin: 0.2,
                                                            end: 0,
                                                            duration: 500.ms,
                                                            delay: 800.ms,
                                                            curve:
                                                                Curves.easeOut,
                                                          ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            )
                                            .animate()
                                            .fadeIn(
                                              duration: 700.ms,
                                              delay: 300.ms,
                                              curve: Curves.easeOut,
                                            )
                                            .slideY(
                                              begin: 0.4,
                                              end: 0,
                                              duration: 800.ms,
                                              delay: 300.ms,
                                              curve: Curves.easeOutCubic,
                                            )
                                            .scale(
                                              begin: const Offset(0.9, 0.9),
                                              end: const Offset(1, 1),
                                              duration: 700.ms,
                                              delay: 300.ms,
                                              curve: Curves.easeOutBack,
                                            ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
