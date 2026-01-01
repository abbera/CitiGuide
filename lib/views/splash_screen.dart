import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../services/firebase_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _backgroundController;

  // Responsive helper methods
  bool _isMobile(double width) => width < 600;
  bool _isTablet(double width) => width >= 600 && width < 1024;

  double _getResponsiveSize(double width, {
    required double mobile,
    required double tablet,
    required double desktop,
  }) {
    if (_isMobile(width)) return mobile;
    if (_isTablet(width)) return tablet;
    return desktop;
  }

  double _getResponsivePadding(double width, {
    required double mobile,
    required double tablet,
    required double desktop,
  }) {
    if (_isMobile(width)) return mobile;
    if (_isTablet(width)) return tablet;
    return desktop;
  }

  @override
  void initState() {
    super.initState();
    _checkAuthAndNavigate();
    
    // Background Animation
    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _backgroundController.dispose();
    super.dispose();
  }

  Future<void> _checkAuthAndNavigate() async {
    // Splash screen always shows for 3 seconds
    await Future.delayed(const Duration(seconds: 3));
    
    if (!mounted) return;
    
    // IMPORTANT: Firebase Auth automatically persists login state
    // User will stay logged in even after app reload/close until manual logout
    // Check if user is logged in (persisted from previous session)
    final user = FirebaseService.currentUser;
    
    if (user != null) {
      // User is already logged in (from previous session - persisted by Firebase Auth)
      // User will remain logged in until they manually click logout
      // Navigate directly to home/admin dashboard based on role (skip login)
      try {
        final userDoc = await FirebaseService.firestore
            .collection('users')
            .doc(user.uid)
            .get();
        
        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          final role = userData['role'] ?? 'user';
          
          if (mounted) {
            if (role == 'admin') {
              Navigator.pushReplacementNamed(context, AppRoutes.adminDashboard);
            } else {
              Navigator.pushReplacementNamed(context, AppRoutes.home);
            }
            return;
          }
        }
      } catch (e) {
        // If error getting user data, navigate to home
        if (mounted) {
          Navigator.pushReplacementNamed(context, AppRoutes.home);
          return;
        }
      }
    }
    
    // User is not logged in, check if onboarding has been seen before
    if (!mounted) return;
    
    final prefs = await SharedPreferences.getInstance();
    final hasSeenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;
    
    if (mounted) {
      if (hasSeenOnboarding) {
        // Old user: Has seen onboarding before
        // Flow: Splash → Login (skip onboarding)
        Navigator.pushReplacementNamed(context, AppRoutes.login);
      } else {
        // New user: First time downloading the app
        // Flow: Splash → Onboarding → Login
        Navigator.pushReplacementNamed(context, AppRoutes.onboarding);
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
                Center(
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: _getResponsivePadding(screenWidth, mobile: 20, tablet: 32, desktop: 40),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Logo with Animation
                          Container(
                            width: _getResponsiveSize(screenWidth, mobile: 120, tablet: 140, desktop: 160),
                            height: _getResponsiveSize(screenWidth, mobile: 120, tablet: 140, desktop: 160),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.white.withOpacity(0.3),
                                  blurRadius: 40,
                                  offset: const Offset(0, 20),
                                  spreadRadius: 10,
                                ),
                                BoxShadow(
                                  color: AppTheme.primaryBlue.withOpacity(0.3),
                                  blurRadius: 30,
                                  offset: const Offset(0, 15),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                _getResponsiveSize(screenWidth, mobile: 60, tablet: 70, desktop: 80),
                              ),
                              child: Image.asset(
                                'assets/images/city.png',
                                width: _getResponsiveSize(screenWidth, mobile: 120, tablet: 140, desktop: 160),
                                height: _getResponsiveSize(screenWidth, mobile: 120, tablet: 140, desktop: 160),
                                fit: BoxFit.cover,
                              ),
                            ),
                          )
                              .animate()
                              .fadeIn(duration: 800.ms, curve: Curves.easeOut)
                              .scale(begin: const Offset(0.0, 0.0), end: const Offset(1, 1), duration: 1000.ms, curve: Curves.elasticOut)
                              .shimmer(delay: 1000.ms, duration: 2000.ms, color: Colors.white.withOpacity(0.5)),
                          
                          SizedBox(height: _getResponsivePadding(screenWidth, mobile: 30, tablet: 36, desktop: 40)),
                          
                          // App Name
                          Text(
                            'City Guide',
                            style: TextStyle(
                              fontSize: _getResponsiveSize(screenWidth, mobile: 32, tablet: 38, desktop: 42),
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 1.2,
                            ),
                          )
                              .animate()
                              .fadeIn(duration: 600.ms, delay: 400.ms, curve: Curves.easeOut)
                              .slideY(begin: 0.3, end: 0, duration: 700.ms, delay: 400.ms, curve: Curves.easeOutCubic),
                          
                          SizedBox(height: _getResponsivePadding(screenWidth, mobile: 10, tablet: 11, desktop: 12)),
                          
                          // Tagline
                          Text(
                            'Explore Your City',
                            style: TextStyle(
                              fontSize: _getResponsiveSize(screenWidth, mobile: 16, tablet: 17, desktop: 18),
                              color: Colors.white.withOpacity(0.9),
                              letterSpacing: 0.5,
                            ),
                          )
                              .animate()
                              .fadeIn(duration: 600.ms, delay: 600.ms, curve: Curves.easeOut)
                              .slideY(begin: 0.3, end: 0, duration: 700.ms, delay: 600.ms, curve: Curves.easeOutCubic),
                          
                          SizedBox(height: _getResponsivePadding(screenWidth, mobile: 50, tablet: 55, desktop: 60)),
                          
                          // Loading Indicator
                          SizedBox(
                            width: _getResponsiveSize(screenWidth, mobile: 45, tablet: 48, desktop: 50),
                            height: _getResponsiveSize(screenWidth, mobile: 45, tablet: 48, desktop: 50),
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white.withOpacity(0.9)),
                              strokeWidth: 4,
                            ),
                          )
                              .animate()
                              .fadeIn(duration: 500.ms, delay: 800.ms)
                              .scale(begin: const Offset(0.5, 0.5), end: const Offset(1, 1), duration: 600.ms, delay: 800.ms),
                        ],
                      ),
                    ),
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
