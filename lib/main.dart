import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import 'config/theme.dart';
import 'config/routes.dart';
import 'providers/theme_provider.dart';
import 'firebase_options.dart';
import 'views/splash_screen.dart';
import 'views/onboarding_screen.dart';
import 'views/auth/login_screen.dart';
import 'views/auth/email_otp_login_screen.dart';
import 'views/auth/register_screen.dart';
import 'views/home/user_home_screen.dart';
import 'views/admin/admin_dashboard_screen.dart';
import 'views/admin/admin_city_management_screen.dart';
import 'views/admin/admin_attraction_management_screen.dart';
import 'views/admin/admin_review_management_screen.dart';
import 'views/admin/admin_notification_management_screen.dart';
import 'views/admin/admin_user_management_screen.dart';
import 'views/admin/admin_reports_screen.dart';
import 'views/admin/admin_profile_screen.dart';
import 'views/city/city_selection_screen.dart';
import 'views/attraction/attraction_list_screen.dart';
import 'views/attraction/attraction_detail_screen.dart';
import 'views/search/search_screen.dart';
import 'views/profile/edit_profile_screen.dart';
import 'views/profile/favorites_screen.dart';
import 'views/profile/user_settings_screen.dart';
import 'views/profile/faq_screen.dart';
import 'views/notifications/user_notifications_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return Sizer(
            builder: (context, orientation, deviceType) {
              return MaterialApp(
                title: 'City Guide',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: themeProvider.themeMode,
                initialRoute: AppRoutes.splash,
                routes: {
                  AppRoutes.splash: (context) => const SplashScreen(),
                  AppRoutes.onboarding: (context) => const OnboardingScreen(),
                  AppRoutes.login: (context) => const LoginScreen(),
                  AppRoutes.emailOtpLogin: (context) => const EmailOtpLoginScreen(),
                  AppRoutes.register: (context) => const RegisterScreen(),
                  AppRoutes.home: (context) => const UserHomeScreen(),
                  AppRoutes.adminDashboard: (context) => const AdminDashboardScreen(),
                  AppRoutes.adminCityManagement: (context) => const AdminCityManagementScreen(),
                  AppRoutes.adminAttractionManagement: (context) => const AdminAttractionManagementScreen(),
                  AppRoutes.adminReviewManagement: (context) => const AdminReviewManagementScreen(),
                  AppRoutes.adminNotificationManagement: (context) => const AdminNotificationManagementScreen(),
                  AppRoutes.adminUserManagement: (context) => const AdminUserManagementScreen(),
                  AppRoutes.adminReports: (context) => const AdminReportsScreen(),
                  AppRoutes.adminProfile: (context) => const AdminProfileScreen(),
                  AppRoutes.citySelection: (context) => const CitySelectionScreen(),
                  AppRoutes.attractionList: (context) => const AttractionListScreen(),
                  AppRoutes.attractionDetail: (context) => const AttractionDetailScreen(),
                  AppRoutes.search: (context) => const SearchScreen(),
                  AppRoutes.editProfile: (context) => const EditProfileScreen(),
                  AppRoutes.favorites: (context) => const FavoritesScreen(),
                  AppRoutes.userSettings: (context) => const UserSettingsScreen(),
                  AppRoutes.faq: (context) => const FAQScreen(),
                  AppRoutes.userNotifications: (context) => const UserNotificationsScreen(),
                },
              );
            },
          );
        },
      ),
    );
  }
}
