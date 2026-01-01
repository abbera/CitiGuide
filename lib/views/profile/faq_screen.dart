import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../config/theme.dart';

class FAQScreen extends StatefulWidget {
  const FAQScreen({super.key});

  @override
  State<FAQScreen> createState() => _FAQScreenState();
}

class _FAQScreenState extends State<FAQScreen>
    with SingleTickerProviderStateMixin {
  int? _expandedIndex;
  late AnimationController _animationController;

  final List<FAQItem> _faqs = [
    FAQItem(
      question: 'How do I search for attractions in my city?',
      answer:
          'You can search for attractions by tapping on the Search icon in the bottom navigation bar or using the search bar at the top. You can filter by category, location, or search by name. The app will show you all available attractions in your selected city.',
      icon: Icons.search_rounded,
      color: Colors.blue,
    ),
    FAQItem(
      question: 'How can I save my favorite places?',
      answer:
          'To save a place as favorite, simply tap on the heart icon (❤️) when viewing any attraction detail. You can view all your saved favorites by going to the "My Favorites" section from the drawer menu or bottom navigation.',
      icon: Icons.favorite_rounded,
      color: Colors.red,
    ),
    FAQItem(
      question: 'How do I change my selected city?',
      answer:
          'You can change your city by going to the drawer menu and selecting "Select City" option. This will show you a list of all available cities. Simply tap on the city you want to explore and it will be set as your current city.',
      icon: Icons.location_city_rounded,
      color: Colors.green,
    ),
    FAQItem(
      question: 'How can I contact support or get help?',
      answer:
          'You can contact our support team through the "Live Chat" feature available in the drawer menu. Our admin team is available to help you with any questions or issues you may have. You can also send us messages and we will respond as soon as possible.',
      icon: Icons.support_agent_rounded,
      color: Colors.purple,
    ),
    FAQItem(
      question: 'Can I share attractions with my friends?',
      answer:
          'Yes! You can share any attraction by tapping on the share icon when viewing attraction details. This will allow you to share the attraction information through various platforms like WhatsApp, Email, or other social media apps.',
      icon: Icons.share_rounded,
      color: Colors.orange,
    ),
    FAQItem(
      question: 'How do I update my profile information?',
      answer:
          'To update your profile, go to the Profile section from the drawer menu or bottom navigation. Tap on "Edit Profile" to modify your name, email, phone number, or profile picture. Make sure to save your changes after editing.',
      icon: Icons.person_rounded,
      color: Colors.teal,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final isTablet = screenWidth > 600;
    final isLargeTablet = screenWidth > 900;
    final isSmallScreen = screenWidth < 360;

    // Responsive values
    final horizontalPadding = isSmallScreen
        ? 12.0
        : isTablet
        ? isLargeTablet
              ? 32.0
              : 24.0
        : 16.0;
    final verticalPadding = isTablet ? 24.0 : 16.0;
    final appBarHeight = isSmallScreen
        ? 160.0
        : isTablet
        ? 220.0
        : 200.0;
    final iconSize = isSmallScreen
        ? 40.0
        : isTablet
        ? 60.0
        : 50.0;
    final titleFontSize = isSmallScreen
        ? 16.0
        : isTablet
        ? 24.0
        : 20.0;
    final subtitleFontSize = isSmallScreen
        ? 12.0
        : isTablet
        ? 16.0
        : 14.0;
    final questionFontSize = isSmallScreen
        ? 14.0
        : isTablet
        ? 18.0
        : 16.0;
    final answerFontSize = isSmallScreen
        ? 13.0
        : isTablet
        ? 16.0
        : 15.0;
    final faqIconSize = isSmallScreen
        ? 20.0
        : isTablet
        ? 30.0
        : 26.0;
    final helpIconSize = isSmallScreen
        ? 24.0
        : isTablet
        ? 40.0
        : 32.0;

    return Scaffold(
      backgroundColor: AppTheme.veryLightBlue,
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            expandedHeight: appBarHeight,
            floating: false,
            pinned: true,
            backgroundColor: AppTheme.primaryBlue,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.primaryBlue,
                      AppTheme.primaryBlue.withValues(alpha: 0.8),
                      AppTheme.lightBlue,
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    // Animated background pattern
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: Alignment.topRight,
                            radius: 1.5,
                            colors: [
                              Colors.white.withValues(alpha: 0.1),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Header Content
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                                padding: EdgeInsets.all(
                                  isSmallScreen
                                      ? 12
                                      : isTablet
                                      ? 24
                                      : 20,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.3),
                                    width: isSmallScreen ? 2 : 3,
                                  ),
                                ),
                                child: Container(
                                  width: iconSize,
                                  height: iconSize,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(
                                      isSmallScreen
                                          ? 8
                                          : isTablet
                                          ? 12
                                          : 10,
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '?',
                                      style: TextStyle(
                                        fontSize: iconSize * 0.6,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.primaryBlue,
                                      ),
                                    ),
                                  ),
                                ),
                              )
                              .animate()
                              .scale(
                                begin: const Offset(0, 0),
                                end: const Offset(1, 1),
                                duration: 600.ms,
                                curve: Curves.elasticOut,
                              )
                              .rotate(begin: -0.2, end: 0, duration: 600.ms),
                          SizedBox(height: isSmallScreen ? 8 : 16),
                          Text(
                                'Frequently Asked Questions',
                                style: TextStyle(
                                  fontSize: titleFontSize,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                                textAlign: TextAlign.center,
                              )
                              .animate()
                              .fadeIn(duration: 400.ms, delay: 200.ms)
                              .slideY(
                                begin: 0.2,
                                end: 0,
                                duration: 500.ms,
                                delay: 200.ms,
                              ),
                          SizedBox(height: isSmallScreen ? 4 : 6),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: isSmallScreen
                                  ? 20
                                  : isTablet
                                  ? 40
                                  : 24,
                            ),
                            child: Text(
                              'Find answers to common questions',
                              style: TextStyle(
                                fontSize: subtitleFontSize,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ).animate().fadeIn(duration: 400.ms, delay: 400.ms),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // FAQ Content
          SliverPadding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: verticalPadding,
            ),
            sliver: isLargeTablet
                ? SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: isLargeTablet ? 1.2 : 1.0,
                    ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final faq = _faqs[index];
                      final isExpanded = _expandedIndex == index;
                      return _buildFAQItem(
                        context: context,
                        faq: faq,
                        isExpanded: isExpanded,
                        index: index,
                        isSmallScreen: isSmallScreen,
                        isTablet: isTablet,
                        questionFontSize: questionFontSize,
                        answerFontSize: answerFontSize,
                        faqIconSize: faqIconSize,
                      );
                    }, childCount: _faqs.length),
                  )
                : SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      if (index == _faqs.length) {
                        // Help Section at the end
                        return Container(
                              margin: EdgeInsets.only(
                                top: 8,
                                bottom: isSmallScreen ? 16 : 20,
                              ),
                              padding: EdgeInsets.all(
                                isSmallScreen
                                    ? 16
                                    : isTablet
                                    ? 28
                                    : 24,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppTheme.primaryBlue.withValues(alpha: 0.1),
                                    AppTheme.primaryBlue.withValues(
                                      alpha: 0.05,
                                    ),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: AppTheme.primaryBlue.withValues(
                                    alpha: 0.3,
                                  ),
                                  width: 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.primaryBlue.withValues(
                                      alpha: 0.2,
                                    ),
                                    blurRadius: 15,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                        padding: EdgeInsets.all(
                                          isSmallScreen
                                              ? 12
                                              : isTablet
                                              ? 20
                                              : 16,
                                        ),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              AppTheme.primaryBlue,
                                              AppTheme.primaryBlue.withValues(
                                                alpha: 0.8,
                                              ),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            isSmallScreen ? 12 : 16,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppTheme.primaryBlue
                                                  .withValues(alpha: 0.4),
                                              blurRadius: 10,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          Icons.chat_bubble_rounded,
                                          color: Colors.white,
                                          size: helpIconSize,
                                        ),
                                      )
                                      .animate()
                                      .scale(
                                        begin: const Offset(0.8, 0.8),
                                        end: const Offset(1, 1),
                                        duration: 600.ms,
                                        delay: 800.ms,
                                      )
                                      .shimmer(
                                        duration: 2000.ms,
                                        delay: 1000.ms,
                                        color: Colors.white.withValues(
                                          alpha: 0.3,
                                        ),
                                      ),
                                  SizedBox(
                                    width: isSmallScreen
                                        ? 12
                                        : isTablet
                                        ? 24
                                        : 20,
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Still have questions?',
                                          style: TextStyle(
                                            fontSize: isSmallScreen
                                                ? 16
                                                : isTablet
                                                ? 20
                                                : 18,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black87,
                                          ),
                                        ),
                                        SizedBox(height: isSmallScreen ? 4 : 6),
                                        Text(
                                          'Contact us through Live Chat for instant support',
                                          style: TextStyle(
                                            fontSize: isSmallScreen
                                                ? 12
                                                : isTablet
                                                ? 16
                                                : 14,
                                            color: Colors.grey[700],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 800.ms)
                            .slideY(
                              begin: 0.2,
                              end: 0,
                              duration: 500.ms,
                              delay: 800.ms,
                            );
                      }

                      final faq = _faqs[index];
                      final isExpanded = _expandedIndex == index;

                      return _buildFAQItem(
                        context: context,
                        faq: faq,
                        isExpanded: isExpanded,
                        index: index,
                        isSmallScreen: isSmallScreen,
                        isTablet: isTablet,
                        questionFontSize: questionFontSize,
                        answerFontSize: answerFontSize,
                        faqIconSize: faqIconSize,
                      );
                    }, childCount: _faqs.length + 1),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFAQItem({
    required BuildContext context,
    required FAQItem faq,
    required bool isExpanded,
    required int index,
    required bool isSmallScreen,
    required bool isTablet,
    required double questionFontSize,
    required double answerFontSize,
    required double faqIconSize,
  }) {
    return Container(
          margin: EdgeInsets.only(
            bottom: isSmallScreen
                ? 12
                : isTablet
                ? 20
                : 16,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(
              isSmallScreen
                  ? 16
                  : isTablet
                  ? 24
                  : 20,
            ),
            border: Border.all(
              color: isExpanded
                  ? faq.color.withValues(alpha: 0.5)
                  : Colors.grey[200]!,
              width: isExpanded ? (isSmallScreen ? 1.5 : 2) : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: isExpanded
                    ? faq.color.withValues(alpha: 0.2)
                    : Colors.black.withValues(alpha: 0.08),
                blurRadius: isExpanded ? 20 : 10,
                offset: Offset(0, isExpanded ? 8 : 4),
                spreadRadius: isExpanded ? 2 : 0,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(
              isSmallScreen
                  ? 16
                  : isTablet
                  ? 24
                  : 20,
            ),
            child: Theme(
              data: Theme.of(
                context,
              ).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.symmetric(
                  horizontal: isSmallScreen
                      ? 12
                      : isTablet
                      ? 24
                      : 20,
                  vertical: isSmallScreen
                      ? 12
                      : isTablet
                      ? 20
                      : 16,
                ),
                childrenPadding: EdgeInsets.fromLTRB(
                  isSmallScreen
                      ? 12
                      : isTablet
                      ? 24
                      : 20,
                  0,
                  isSmallScreen
                      ? 12
                      : isTablet
                      ? 24
                      : 20,
                  isSmallScreen
                      ? 16
                      : isTablet
                      ? 28
                      : 24,
                ),
                backgroundColor: Colors.white,
                collapsedBackgroundColor: Colors.white,
                leading:
                    AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                          padding: EdgeInsets.all(
                            isSmallScreen
                                ? 8
                                : isTablet
                                ? 14
                                : 12,
                          ),
                          decoration: BoxDecoration(
                            gradient: isExpanded
                                ? LinearGradient(
                                    colors: [
                                      faq.color,
                                      faq.color.withValues(alpha: 0.7),
                                    ],
                                  )
                                : null,
                            color: isExpanded
                                ? null
                                : faq.color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(
                              isSmallScreen
                                  ? 10
                                  : isTablet
                                  ? 16
                                  : 14,
                            ),
                            boxShadow: isExpanded
                                ? [
                                    BoxShadow(
                                      color: faq.color.withValues(alpha: 0.4),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Icon(
                            faq.icon,
                            color: isExpanded ? Colors.white : faq.color,
                            size: faqIconSize,
                          ),
                        )
                        .animate(target: isExpanded ? 1 : 0)
                        .scale(
                          begin: const Offset(1, 1),
                          end: const Offset(1.1, 1.1),
                          duration: 300.ms,
                        )
                        .rotate(begin: 0, end: 0.1, duration: 300.ms),
                title: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 300),
                  style: TextStyle(
                    fontSize: questionFontSize,
                    fontWeight: FontWeight.w600,
                    color: isExpanded ? faq.color : Colors.black87,
                  ),
                  child: Text(
                    faq.question,
                    maxLines: isSmallScreen ? 2 : 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                trailing: AnimatedRotation(
                  turns: isExpanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  child: Container(
                    padding: EdgeInsets.all(
                      isSmallScreen
                          ? 6
                          : isTablet
                          ? 10
                          : 8,
                    ),
                    decoration: BoxDecoration(
                      color: isExpanded
                          ? faq.color.withValues(alpha: 0.1)
                          : Colors.grey[100],
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: isExpanded ? faq.color : Colors.grey[600],
                      size: isSmallScreen
                          ? 20
                          : isTablet
                          ? 28
                          : 24,
                    ),
                  ),
                ),
                onExpansionChanged: (expanded) {
                  if (mounted) {
                    setState(() {
                      _expandedIndex = expanded ? index : null;
                    });
                  }
                },
                children: [
                  Container(
                        padding: EdgeInsets.all(
                          isSmallScreen
                              ? 12
                              : isTablet
                              ? 20
                              : 16,
                        ),
                        decoration: BoxDecoration(
                          color: faq.color.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(
                            isSmallScreen
                                ? 10
                                : isTablet
                                ? 14
                                : 12,
                          ),
                          border: Border.all(
                            color: faq.color.withValues(alpha: 0.2),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: faq.color,
                              size: isSmallScreen
                                  ? 18
                                  : isTablet
                                  ? 24
                                  : 20,
                            ),
                            SizedBox(
                              width: isSmallScreen
                                  ? 8
                                  : isTablet
                                  ? 16
                                  : 12,
                            ),
                            Expanded(
                              child: Text(
                                faq.answer,
                                style: TextStyle(
                                  fontSize: answerFontSize,
                                  color: Colors.grey[800],
                                  height: isSmallScreen
                                      ? 1.5
                                      : isTablet
                                      ? 1.8
                                      : 1.7,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                      .animate()
                      .fadeIn(duration: 300.ms)
                      .slideY(begin: -0.1, end: 0, duration: 400.ms),
                ],
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 400.ms, delay: (index * 80).ms)
        .slideX(
          begin: -0.2,
          end: 0,
          duration: 500.ms,
          delay: (index * 80).ms,
          curve: Curves.easeOutCubic,
        )
        .scale(
          begin: const Offset(0.95, 0.95),
          end: const Offset(1, 1),
          duration: 400.ms,
          delay: (index * 80).ms,
        );
  }
}

class FAQItem {
  final String question;
  final String answer;
  final IconData icon;
  final Color color;

  FAQItem({
    required this.question,
    required this.answer,
    required this.icon,
    required this.color,
  });
}
