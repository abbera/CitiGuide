import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:sizer/sizer.dart';
import '../config/routes.dart';
import '../config/theme.dart';

class AdminBottomAppBar extends StatelessWidget {
  final String currentRoute;

  const AdminBottomAppBar({
    super.key,
    required this.currentRoute,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    return SafeArea(
      top: false,
      child: Container(
        height: isMobile ? 55 : 60,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.primaryBlue,
              AppTheme.primaryBlue.withOpacity(0.9),
              AppTheme.primaryBlue.withOpacity(0.85),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryBlue.withOpacity(0.4),
              blurRadius: 15,
              offset: const Offset(0, -3),
              spreadRadius: 1,
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, -1),
            ),
          ],
        ),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 1.5.w : 2.w,
            vertical: isMobile ? 0.2.h : 0.3.h,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                context: context,
                icon: Icons.dashboard_rounded,
                label: 'Dashboard',
                route: AppRoutes.adminDashboard,
                isActive: currentRoute == AppRoutes.adminDashboard,
                delay: 0.ms,
                isMobile: isMobile,
              ),
              _buildNavItem(
                context: context,
                icon: Icons.add_location_alt_rounded,
                label: 'Cities',
                route: AppRoutes.adminCityManagement,
                isActive: currentRoute == AppRoutes.adminCityManagement,
                delay: 100.ms,
                isMobile: isMobile,
              ),
              _buildNavItem(
                context: context,
                icon: Icons.add_business_rounded,
                label: 'Attractions',
                route: AppRoutes.adminAttractionManagement,
                isActive: currentRoute == AppRoutes.adminAttractionManagement,
                delay: 200.ms,
                isMobile: isMobile,
              ),
              _buildNavItem(
                context: context,
                icon: Icons.analytics_rounded,
                label: 'Reports',
                route: AppRoutes.adminReports,
                isActive: currentRoute == AppRoutes.adminReports,
                delay: 300.ms,
                isMobile: isMobile,
              ),
              _buildNavItem(
                context: context,
                icon: Icons.person_rounded,
                label: 'Profile',
                route: AppRoutes.adminProfile,
                isActive: currentRoute == AppRoutes.adminProfile,
                delay: 400.ms,
                isMobile: isMobile,
              ),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms)
        .slideY(begin: 1, end: 0, duration: 500.ms, curve: Curves.easeOutCubic);
  }

  Widget _buildNavItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String route,
    required bool isActive,
    required Duration delay,
    required bool isMobile,
  }) {
    return Expanded(
      child: _NavItemWidget(
        icon: icon,
        route: route,
        isActive: isActive,
        delay: delay,
        isMobile: isMobile,
        currentRoute: currentRoute,
      ),
    );
  }
}

class _NavItemWidget extends StatefulWidget {
  final IconData icon;
  final String route;
  final bool isActive;
  final Duration delay;
  final bool isMobile;
  final String currentRoute;

  const _NavItemWidget({
    required this.icon,
    required this.route,
    required this.isActive,
    required this.delay,
    required this.isMobile,
    required this.currentRoute,
  });

  @override
  State<_NavItemWidget> createState() => _NavItemWidgetState();
}

class _NavItemWidgetState extends State<_NavItemWidget> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (widget.currentRoute != widget.route) {
          Navigator.pushReplacementNamed(context, widget.route);
        }
      },
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            constraints: BoxConstraints(
              minWidth: widget.isMobile ? 40 : 50,
              minHeight: widget.isMobile ? 40 : 50,
            ),
            padding: EdgeInsets.all(widget.isMobile ? 0.5.h : 0.6.h),
            decoration: BoxDecoration(
              color: (widget.isActive || _isHovered)
                  ? Colors.white.withOpacity(
                      widget.isActive ? 0.25 : 0.15,
                    )
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(
                widget.isMobile ? 12 : 14,
              ),
              boxShadow: (widget.isActive || _isHovered)
                  ? [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.2),
                        blurRadius: widget.isActive ? 8 : 4,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              widget.icon,
              color: widget.isActive
                  ? AppTheme.primaryBlue
                  : (_isHovered
                      ? Colors.white.withOpacity(0.9)
                      : Colors.white.withOpacity(0.8)),
              size: widget.isMobile ? 5.w : 4.5.w,
            ),
          )
              .animate()
              .fadeIn(duration: 300.ms, delay: widget.delay)
              .scale(
                begin: const Offset(0.8, 0.8),
                end: const Offset(1, 1),
                duration: 400.ms,
                delay: widget.delay,
                curve: Curves.easeOutBack,
              ),
        ),
      ),
    );
  }
}
