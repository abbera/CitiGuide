import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with TickerProviderStateMixin {
  final PageController pageController = PageController();
  int currentPage = 0;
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

  final List<OnboardingData> onboardingPages = [
    OnboardingData(
      title: 'Discover Amazing Places',
      description: 'Find the best restaurants, hotels, and tourist spots in your city',
      imageIcon: Icons.explore,
      color: AppTheme.primaryBlue,
    ),
    OnboardingData(
      title: 'Get Real Reviews',
      description: 'Read authentic reviews and ratings from other travelers',
      imageIcon: Icons.star_rate,
      color: Colors.orange,
    ),
    OnboardingData(
      title: 'Navigate Easily',
      description: 'Get directions and maps to reach your favorite destinations',
      imageIcon: Icons.map,
      color: Colors.green,
    ),
  ];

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
    pageController.dispose();
    _backgroundController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (currentPage < onboardingPages.length - 1) {
      pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _goToLogin();
    }
  }

  Future<void> _goToLogin() async {
    // Save onboarding completion status
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_onboarding', true);
    
    if (mounted) {
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  Future<void> _skipOnboarding() async {
    // Save onboarding completion status
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_onboarding', true);
    
    if (mounted) {
      Navigator.pushReplacementNamed(context, AppRoutes.login);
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
                ...List.generate(4, (index) {
                  return Positioned(
                    left: (screenWidth * 0.25 * index) % screenWidth,
                    top: (screenHeight * 0.2 * index) % screenHeight,
                    child: Container(
                      width: 150 + (index * 40),
                      height: 150 + (index * 40),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withOpacity(0.08 - (index * 0.01)),
                            Colors.white.withOpacity(0.0),
                          ],
                        ),
                      ),
                    )
                        .animate(onPlay: (controller) => controller.repeat())
                        .moveY(
                          begin: 0,
                          end: 40,
                          duration: (2500 + index * 400).ms,
                          curve: Curves.easeInOut,
                        )
                        .then()
                        .moveY(
                          begin: 40,
                          end: 0,
                          duration: (2500 + index * 400).ms,
                          curve: Curves.easeInOut,
                        ),
                  );
                }),
                
                // Main Content
                SafeArea(
                  child: Column(
                    children: [
                      // Skip Button
                      Align(
                        alignment: Alignment.topRight,
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: TextButton(
                            onPressed: _skipOnboarding,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(
                                  color: Colors.white.withOpacity(0.3),
                                  width: 1,
                                ),
                              ),
                            ),
                            child: Text(
                              'Skip',
                              style: TextStyle(
                                fontSize: _getResponsiveSize(screenWidth, mobile: 14, tablet: 15, desktop: 16),
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withOpacity(0.9),
                              ),
                            ),
                          ),
                        )
                            .animate()
                            .fadeIn(duration: 500.ms, delay: 200.ms)
                            .slideX(begin: 0.3, end: 0, duration: 600.ms, delay: 200.ms),
                      ),

                      // Page View
                      Flexible(
                        child: PageView.builder(
                          controller: pageController,
                          onPageChanged: (index) {
                            setState(() {
                              currentPage = index;
                            });
                          },
                          itemCount: onboardingPages.length,
                          itemBuilder: (context, index) {
                            return _buildOnboardingPage(onboardingPages[index], screenWidth, screenHeight);
                          },
                        ),
                      ),

                      // Page Indicator
                      Container(
                        padding: EdgeInsets.symmetric(
                          vertical: _getResponsivePadding(screenWidth, mobile: 12, tablet: 16, desktop: 20),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            onboardingPages.length,
                            (index) => _buildPageIndicator(index == currentPage, onboardingPages[index].color, screenWidth),
                          ),
                        ),
                      )
                          .animate()
                          .fadeIn(duration: 500.ms, delay: 400.ms),

                      // Next/Get Started Button
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          _getResponsivePadding(screenWidth, mobile: 20, tablet: 24, desktop: 24),
                          0,
                          _getResponsivePadding(screenWidth, mobile: 20, tablet: 24, desktop: 24),
                          _getResponsivePadding(screenWidth, mobile: 20, tablet: 28, desktop: 32),
                        ),
                        child: Container(
                          width: double.infinity,
                          height: _getResponsiveSize(screenWidth, mobile: 50, tablet: 54, desktop: 56),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.white,
                                Colors.white.withOpacity(0.95),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.15),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _nextPage,
                              borderRadius: BorderRadius.circular(28),
                              child: Center(
                                child: Text(
                                  currentPage == onboardingPages.length - 1 ? 'Get Started' : 'Next',
                                  style: TextStyle(
                                    fontSize: _getResponsiveSize(screenWidth, mobile: 16, tablet: 17, desktop: 18),
                                    fontWeight: FontWeight.bold,
                                    color: onboardingPages[currentPage].color,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                          .animate()
                          .fadeIn(duration: 500.ms, delay: 600.ms)
                          .slideY(begin: 0.3, end: 0, duration: 600.ms, delay: 600.ms, curve: Curves.easeOutCubic),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOnboardingPage(OnboardingData data, double screenWidth, double screenHeight) {
    // Responsive sizes
    final iconSize = _getResponsiveSize(screenWidth, mobile: screenWidth * 0.45, tablet: 220, desktop: 260);
    final iconInnerSize = iconSize * 0.73;
    final iconInnerPadding = iconSize * 0.14;
    final titleFontSize = _getResponsiveSize(screenWidth, mobile: 24, tablet: 28, desktop: 32);
    final descriptionFontSize = _getResponsiveSize(screenWidth, mobile: 14, tablet: 16, desktop: 17);
    final horizontalPadding = _getResponsivePadding(screenWidth, mobile: 20, tablet: 28, desktop: 32);
    final verticalPadding = _getResponsivePadding(screenWidth, mobile: 16, tablet: 32, desktop: 40);
    final iconSpacing = _getResponsivePadding(screenWidth, mobile: screenHeight * 0.03, tablet: 40, desktop: 60);
    final titleSpacing = _getResponsivePadding(screenWidth, mobile: 16, tablet: 20, desktop: 24);
    final iconIconSize = _getResponsiveSize(screenWidth, mobile: iconInnerSize * 0.4, tablet: 85, desktop: 90);
    
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: verticalPadding),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: screenHeight * 0.5,
            maxHeight: screenHeight * 0.85,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon with Animation
              Container(
                width: iconSize,
                height: iconSize,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withOpacity(0.25),
                      Colors.white.withOpacity(0.1),
                    ],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: Container(
                  margin: EdgeInsets.all(iconInnerPadding),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: data.color.withOpacity(0.3),
                        blurRadius: 30,
                        offset: const Offset(0, 15),
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Icon(
                    data.imageIcon,
                    size: iconIconSize,
                    color: data.color,
                  ),
                ),
              )
                  .animate()
                  .fadeIn(duration: 600.ms, delay: 200.ms)
                  .scale(begin: const Offset(0.5, 0.5), end: const Offset(1, 1), duration: 800.ms, delay: 200.ms, curve: Curves.elasticOut)
                  .shimmer(delay: 1000.ms, duration: 2000.ms, color: Colors.white.withOpacity(0.3)),
              
              SizedBox(height: iconSpacing),
              
              // Title
              Text(
                data.title,
                style: TextStyle(
                  fontSize: titleFontSize,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 0.5,
                  height: 1.2,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              )
                  .animate()
                  .fadeIn(duration: 600.ms, delay: 400.ms)
                  .slideY(begin: 0.3, end: 0, duration: 700.ms, delay: 400.ms, curve: Curves.easeOutCubic),
              
              SizedBox(height: titleSpacing),
              
              // Description
              Text(
                data.description,
                style: TextStyle(
                  fontSize: descriptionFontSize,
                  color: Colors.white.withOpacity(0.9),
                  height: 1.6,
                  letterSpacing: 0.3,
                ),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              )
                  .animate()
                  .fadeIn(duration: 600.ms, delay: 600.ms)
                  .slideY(begin: 0.3, end: 0, duration: 700.ms, delay: 600.ms, curve: Curves.easeOutCubic),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPageIndicator(bool isActive, Color color, double screenWidth) {
    final indicatorSize = _getResponsiveSize(screenWidth, mobile: 7, tablet: 7.5, desktop: 8);
    final activeWidth = _getResponsiveSize(screenWidth, mobile: 28, tablet: 30, desktop: 32);
    
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      margin: EdgeInsets.symmetric(horizontal: _getResponsivePadding(screenWidth, mobile: 4, tablet: 4.5, desktop: 5)),
      width: isActive ? activeWidth : indicatorSize,
      height: indicatorSize,
      decoration: BoxDecoration(
        color: isActive ? Colors.white : Colors.white.withOpacity(0.4),
        borderRadius: BorderRadius.circular(4),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: Colors.white.withOpacity(0.5),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
    );
  }
}

class OnboardingData {
  final String title;
  final String description;
  final IconData imageIcon;
  final Color color;

  OnboardingData({
    required this.title,
    required this.description,
    required this.imageIcon,
    required this.color,
  });
}
