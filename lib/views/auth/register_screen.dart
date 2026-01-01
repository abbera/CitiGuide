import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../widgets/login_widgets.dart';
import '../../widgets/register_widgets.dart';
import '../../services/firebase_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isLoading = false;
  
  late AnimationController _backgroundController;

  @override
  void initState() {
    super.initState();
    
    // Background Animation
    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _phoneController.dispose();
    _backgroundController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        // Register user in Firebase
        Map<String, dynamic> result = await FirebaseService.registerUser(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim().isEmpty
              ? null
              : _phoneController.text.trim(),
        );

        if (mounted) {
          setState(() {
            _isLoading = false;
          });

          if (result['success'] == true) {
            // Show success message
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Registration successful!'),
                backgroundColor: Colors.green,
              ),
            );

            // Navigate to login screen after successful registration
            Future.delayed(const Duration(seconds: 1), () {
              if (mounted) {
                Navigator.pushReplacementNamed(context, AppRoutes.login);
              }
            });
          } else {
            // Show error message
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result['error'] ?? 'Registration failed'),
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

  void _navigateToLogin() {
    Navigator.pushReplacementNamed(context, AppRoutes.login);
  }

  Future<void> _handleGoogleRegister() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Register with Google
      Map<String, dynamic> result = await FirebaseService.registerWithGoogle();

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        if (result['success'] == true) {
          String role = result['role'] ?? 'user';
          // Get user name from userData
          Map<String, dynamic>? userData = result['userData'];
          String userName = userData?['name'] ?? 'User';

          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Registration successful! Welcome $userName'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );

          // Navigate based on role
          Future.delayed(const Duration(seconds: 1), () {
            if (mounted) {
              if (role == 'admin') {
                Navigator.pushReplacementNamed(context, AppRoutes.adminDashboard);
              } else {
                Navigator.pushReplacementNamed(context, AppRoutes.home);
              }
            }
          });
        } else {
          // Check if user canceled (closed popup)
          bool isCanceled = result['canceled'] == true;
          final errorMessage = result['error'] ?? 'Google Registration failed';
          
          // Only show error if user didn't cancel (silently handle cancel)
          if (!isCanceled) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.white, size: 20),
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
          // If canceled, don't show any error message (user intentionally closed)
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
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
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
                    child: Container(
                      width: 200 + (index * 50),
                      height: 200 + (index * 50),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withOpacity(0.1 - (index * 0.015)),
                            Colors.white.withOpacity(0.0),
                          ],
                        ),
                      ),
                    )
                        .animate(onPlay: (controller) => controller.repeat())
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
                                        .fadeIn(duration: 800.ms, curve: Curves.easeOut)
                                        .scale(begin: const Offset(0.3, 0.3), end: const Offset(1, 1), duration: 1000.ms, curve: Curves.elasticOut)
                                        .slideY(begin: -0.3, end: 0, duration: 800.ms, curve: Curves.easeOut)
                                        .shimmer(delay: 500.ms, duration: 1000.ms, color: Colors.white.withOpacity(0.3)),
                const SizedBox(height: 20),

                                      // Welcome Text with Enhanced Animation
                const LoginWelcomeWidget(
                  title: 'Create Account',
                  subtitle: 'Sign up to start exploring your city',
                                      )
                                          .animate()
                                        .fadeIn(duration: 600.ms, delay: 200.ms, curve: Curves.easeOut)
                                        .slideY(begin: 0.3, end: 0, duration: 700.ms, delay: 200.ms, curve: Curves.easeOutCubic)
                                        .blur(begin: const Offset(10, 0), end: Offset.zero, duration: 600.ms, delay: 200.ms),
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
                                    child: SingleChildScrollView(
                                      physics: const BouncingScrollPhysics(),
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                            mainAxisSize: MainAxisSize.min,
                      children: [
                        // Name Field
                        CustomNameField(
                          controller: _nameController,
                                              )
                                                  .animate()
                                                  .fadeIn(duration: 500.ms, delay: 400.ms, curve: Curves.easeOut)
                                                  .slideX(begin: -0.2, end: 0, duration: 600.ms, delay: 400.ms, curve: Curves.easeOutCubic)
                                                  .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1), duration: 500.ms, delay: 400.ms),
                        const SizedBox(height: 20),

                        // Email Field
                        CustomEmailField(
                          controller: _emailController,
                                              )
                                                  .animate()
                                                  .fadeIn(duration: 500.ms, delay: 450.ms, curve: Curves.easeOut)
                                                  .slideX(begin: -0.2, end: 0, duration: 600.ms, delay: 450.ms, curve: Curves.easeOutCubic)
                                                  .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1), duration: 500.ms, delay: 450.ms),
                        const SizedBox(height: 20),

                        // Password Field
                        CustomPasswordField(
                          controller: _passwordController,
                                              )
                                                  .animate()
                                                  .fadeIn(duration: 500.ms, delay: 500.ms, curve: Curves.easeOut)
                                                  .slideX(begin: -0.2, end: 0, duration: 600.ms, delay: 500.ms, curve: Curves.easeOutCubic)
                                                  .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1), duration: 500.ms, delay: 500.ms),
                        const SizedBox(height: 20),

                        // Confirm Password Field
                        CustomConfirmPasswordField(
                          controller: _confirmPasswordController,
                          passwordController: _passwordController,
                                              )
                                                  .animate()
                                                  .fadeIn(duration: 500.ms, delay: 550.ms, curve: Curves.easeOut)
                                                  .slideX(begin: -0.2, end: 0, duration: 600.ms, delay: 550.ms, curve: Curves.easeOutCubic)
                                                  .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1), duration: 500.ms, delay: 550.ms),
                        const SizedBox(height: 20),

                        // Phone Field (Optional)
                        CustomPhoneField(
                          controller: _phoneController,
                                              )
                                                  .animate()
                                                  .fadeIn(duration: 500.ms, delay: 600.ms, curve: Curves.easeOut)
                                                  .slideX(begin: -0.2, end: 0, duration: 600.ms, delay: 600.ms, curve: Curves.easeOutCubic)
                                                  .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1), duration: 500.ms, delay: 600.ms),
                                              const SizedBox(height: 28),

                        // Register Button
                        CustomRegisterButton(
                          onPressed: _handleRegister,
                          isLoading: _isLoading,
                                              )
                                                  .animate()
                                                  .fadeIn(duration: 500.ms, delay: 650.ms, curve: Curves.easeOut)
                                                  .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 600.ms, delay: 650.ms, curve: Curves.elasticOut)
                                                  .shimmer(delay: 1000.ms, duration: 1500.ms, color: Colors.white.withOpacity(0.5)),
                                              const SizedBox(height: 28),

                        // Divider
                        const CustomDividerWidget()
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 700.ms)
                            .scaleX(begin: 0, end: 1, duration: 500.ms, delay: 700.ms, curve: Curves.easeOut),
                        const SizedBox(height: 28),

                        // Google Register Button
                        CustomGoogleButton(
                          onPressed: _handleGoogleRegister,
                          text: 'Register with Google',
                        )
                            .animate()
                            .fadeIn(duration: 500.ms, delay: 750.ms, curve: Curves.easeOut)
                            .slideX(begin: 0.2, end: 0, duration: 600.ms, delay: 750.ms, curve: Curves.easeOutCubic),
                        const SizedBox(height: 28),

                        // Login Link
                        LoginLinkWidget(
                          onTap: _navigateToLogin,
                                              )
                                                  .animate()
                                                  .fadeIn(duration: 500.ms, delay: 800.ms, curve: Curves.easeOut)
                                                  .slideY(begin: 0.2, end: 0, duration: 500.ms, delay: 800.ms, curve: Curves.easeOut),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                      .animate()
                                      .fadeIn(duration: 700.ms, delay: 300.ms, curve: Curves.easeOut)
                                      .slideY(begin: 0.4, end: 0, duration: 800.ms, delay: 300.ms, curve: Curves.easeOutCubic)
                                      .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1), duration: 700.ms, delay: 300.ms, curve: Curves.easeOutBack),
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
