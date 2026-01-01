import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:async';
import 'dart:typed_data';
import 'dart:io';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../config/constants.dart';
import '../../services/firebase_service.dart';
import '../../services/chat_service.dart';
import '../../services/cloudinary_service.dart';
import '../../services/notification_service.dart';
import '../search/search_screen.dart';

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  int _currentIndex = 0;
  String? _userName;
  String? _userEmail;
  String? _profileImageUrl;
  bool _isLoading = true;
  List<Map<String, dynamic>> _attractions = [];
  List<Map<String, dynamic>> _popularAttractions = [];
  List<Map<String, dynamic>> _cities = [];
  bool _isLoadingAttractions = false;
  List<Map<String, dynamic>> _favorites = [];
  bool _isLoadingFavorites = false;
  final TextEditingController _favoritesSearchController =
      TextEditingController();
  String _selectedFavoritesCategory = 'All';
  String _selectedFavoritesCityId = 'All';
  Uint8List? _profileImageBytes;
  bool _isUploadingProfileImage = false;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadAttractions();
    _loadPopularAttractions();
    _loadCities();
    _loadFavorites();
    _favoritesSearchController.addListener(_onFavoritesSearchChanged);
  }

  @override
  void dispose() {
    _favoritesSearchController.dispose();
    super.dispose();
  }

  void _onFavoritesSearchChanged() {
    setState(() {
      // Trigger rebuild to update filtered list
    });
  }

  List<Map<String, dynamic>> get _filteredFavorites {
    final query = _favoritesSearchController.text.toLowerCase().trim();

    return _favorites.where((attraction) {
      // Search by name, description, or category
      final name = (attraction['name'] ?? '').toString().toLowerCase();
      final description = (attraction['description'] ?? '')
          .toString()
          .toLowerCase();
      final category = (attraction['category'] ?? '').toString().toLowerCase();

      bool matchesSearch =
          query.isEmpty ||
          name.contains(query) ||
          description.contains(query) ||
          category.contains(query);

      // Filter by category
      bool matchesCategory =
          _selectedFavoritesCategory == 'All' ||
          (attraction['category'] ?? '').toString() ==
              _selectedFavoritesCategory;

      // Filter by city
      bool matchesCity =
          _selectedFavoritesCityId == 'All' ||
          (attraction['cityId'] ?? '').toString() == _selectedFavoritesCityId;

      return matchesSearch && matchesCategory && matchesCity;
    }).toList();
  }

  Future<void> _loadAttractions() async {
    setState(() {
      _isLoadingAttractions = true;
    });

    try {
      // Load all active attractions (without orderBy to avoid index issues)
      final snapshot = await FirebaseService.firestore
          .collection(AppConstants.attractionsCollection)
          .where('status', isEqualTo: 'active')
          .get();

      // Sort by createdAt on client side
      final attractionsList = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      // Sort by createdAt descending
      attractionsList.sort((a, b) {
        final aDate = a['createdAt'];
        final bDate = b['createdAt'];
        if (aDate == null && bDate == null) return 0;
        if (aDate == null) return 1;
        if (bDate == null) return -1;

        try {
          DateTime aDateTime;
          DateTime bDateTime;

          if (aDate is String) {
            aDateTime = DateTime.parse(aDate);
          } else {
            return 0;
          }

          if (bDate is String) {
            bDateTime = DateTime.parse(bDate);
          } else {
            return 0;
          }

          return bDateTime.compareTo(aDateTime);
        } catch (e) {
          return 0;
        }
      });

      // Limit to 10 for featured section
      setState(() {
        _attractions = attractionsList.take(10).toList();
        _isLoadingAttractions = false;
      });
    } catch (e) {
      print('Error loading attractions: $e');
      setState(() {
        _isLoadingAttractions = false;
      });
    }
  }

  Future<void> _loadPopularAttractions() async {
    try {
      // Load all active attractions
      final snapshot = await FirebaseService.firestore
          .collection(AppConstants.attractionsCollection)
          .where('status', isEqualTo: 'active')
          .get();

      // Convert to list and sort by rating (descending)
      final attractionsList = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      // Sort by rating (highest first), then by review count
      attractionsList.sort((a, b) {
        final aRating = (a['rating'] ?? 0.0).toDouble();
        final bRating = (b['rating'] ?? 0.0).toDouble();
        final aReviewCount = a['reviewCount'] ?? 0;
        final bReviewCount = b['reviewCount'] ?? 0;

        // First sort by rating
        if (bRating != aRating) {
          return bRating.compareTo(aRating);
        }
        // If ratings are equal, sort by review count
        return (bReviewCount as int).compareTo(aReviewCount as int);
      });

      // Get top 3 popular attractions
      setState(() {
        _popularAttractions = attractionsList.take(3).toList();
      });
    } catch (e) {
      print('Error loading popular attractions: $e');
    }
  }

  Future<void> _loadCities() async {
    try {
      final snapshot = await FirebaseService.firestore
          .collection(AppConstants.citiesCollection)
          .where('status', isEqualTo: 'active')
          .get();

      setState(() {
        _cities = snapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return data;
        }).toList();
      });
    } catch (e) {
      // Handle error
    }
  }

  String _getCityName(String? cityId) {
    if (cityId == null || cityId.isEmpty) return 'Unknown City';
    final city = _cities.firstWhere(
      (c) => c['id'] == cityId,
      orElse: () => {'name': 'Unknown City'},
    );
    return city['name'] ?? 'Unknown City';
  }

  Future<void> _loadFavorites() async {
    final user = FirebaseService.currentUser;
    if (user == null) {
      setState(() {
        _favorites = [];
        _isLoadingFavorites = false;
      });
      return;
    }

    setState(() {
      _isLoadingFavorites = true;
    });

    try {
      // Load user's favorites
      final favoritesSnapshot = await FirebaseService.firestore
          .collection(AppConstants.favoritesCollection)
          .where('userId', isEqualTo: user.uid)
          .get();

      // Sort favorites by createdAt (descending) on client side
      final sortedFavorites = favoritesSnapshot.docs.toList();
      sortedFavorites.sort((a, b) {
        final aDate = a.data()['createdAt'] ?? '';
        final bDate = b.data()['createdAt'] ?? '';
        if (aDate is String && bDate is String) {
          try {
            return DateTime.parse(bDate).compareTo(DateTime.parse(aDate));
          } catch (e) {
            return 0;
          }
        }
        return 0;
      });

      // Load attraction details for each favorite
      List<Map<String, dynamic>> favoritesList = [];
      for (var favoriteDoc in sortedFavorites) {
        final favoriteData = favoriteDoc.data();
        final attractionId = favoriteData['attractionId'] as String? ?? '';

        if (attractionId.isNotEmpty) {
          try {
            final attractionDoc = await FirebaseService.firestore
                .collection(AppConstants.attractionsCollection)
                .doc(attractionId)
                .get();

            if (attractionDoc.exists) {
              final attractionData =
                  attractionDoc.data() as Map<String, dynamic>;
              attractionData['id'] = attractionId;
              attractionData['favoriteId'] = favoriteDoc.id;
              favoritesList.add(attractionData);
            }
          } catch (e) {
            // If attraction not found, skip it
            continue;
          }
        }
      }

      setState(() {
        _favorites = favoritesList;
        _isLoadingFavorites = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingFavorites = false;
      });
    }
  }

  Future<void> _loadUserData() async {
    try {
      final user = FirebaseService.currentUser;
      if (user != null) {
        final userDoc = await FirebaseService.firestore
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          // Get user name from database, fallback to email or 'User'
          String? name = userData['name'];
          if (name == null || name.isEmpty || name.trim().isEmpty) {
            // If name is not available, try to use email username part
            String? email = userData['email'] ?? user.email;
            if (email != null && email.isNotEmpty) {
              name = email.split('@')[0];
              // Capitalize first letter
              name = name[0].toUpperCase() + name.substring(1);
            } else {
              name = 'User';
            }
          }
          setState(() {
            _userName = name;
            _userEmail = userData['email'] ?? user.email ?? '';
            _profileImageUrl = userData['profileImageUrl'] ?? '';
            _isLoading = false;
          });
        } else {
          // If user document doesn't exist, use email username or 'User'
          String? email = user.email;
          String name = 'User';
          if (email != null && email.isNotEmpty) {
            name = email.split('@')[0];
            name = name[0].toUpperCase() + name.substring(1);
          }
          setState(() {
            _userName = name;
            _userEmail = email ?? '';
            _profileImageUrl = '';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _handleLogout() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await FirebaseService.auth.signOut();
              if (context.mounted) {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRoutes.login,
                  (route) => false,
                );
              }
            },
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // Responsive helper methods
  bool _isMobile(double width) => width < 600;
  bool _isTablet(double width) => width >= 600 && width < 1024;
  bool _isDesktop(double width) => width >= 1024;

  double _getHorizontalPadding(double width) {
    if (_isMobile(width)) return 16.0;
    if (_isTablet(width)) return 20.0;
    return 32.0;
  }

  double _getSectionSpacing(double width) {
    if (_isMobile(width)) return 8.0;
    if (_isTablet(width)) return 12.0;
    return 16.0;
  }

  int _getCategoryGridCount(double width) {
    if (_isMobile(width)) return 2;
    if (_isTablet(width)) return 4;
    return 6;
  }

  double _getCategoryAspectRatio(double width) {
    if (_isMobile(width)) return 1.1;
    if (_isTablet(width)) return 0.85;
    return 0.9;
  }

  double _getCardWidth(double width) {
    if (_isMobile(width)) return 180;
    if (_isTablet(width)) return 200;
    return 220;
  }

  double _getCityCardHeight(double width) {
    if (_isMobile(width)) return 160;
    if (_isTablet(width)) return 200;
    return 220;
  }

  double _getAttractionCardHeight(double width) {
    if (_isMobile(width)) return 240;
    if (_isTablet(width)) return 280;
    return 320;
  }

  double _getFontSize(
    double width, {
    required double mobile,
    required double tablet,
    required double desktop,
  }) {
    if (_isMobile(width)) return mobile;
    if (_isTablet(width)) return tablet;
    return desktop;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isMobile = _isMobile(screenWidth);
    final isTablet = _isTablet(screenWidth);
    final isDesktop = _isDesktop(screenWidth);

    return Scaffold(
      drawer: _buildDrawer(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildBody(
              screenWidth,
              screenHeight,
              isMobile,
              isTablet,
              isDesktop,
            ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildBody(
    double screenWidth,
    double screenHeight,
    bool isMobile,
    bool isTablet,
    bool isDesktop,
  ) {
    switch (_currentIndex) {
      case 0:
        return _buildHomeTab(
          screenWidth,
          screenHeight,
          isMobile,
          isTablet,
          isDesktop,
        );
      case 1:
        return _buildSearchTab();
      case 2:
        return _buildFavoritesTab();
      case 3:
        return _buildProfileTab();
      default:
        return _buildHomeTab(
          screenWidth,
          screenHeight,
          isMobile,
          isTablet,
          isDesktop,
        );
    }
  }

  Widget _buildHomeTab(
    double screenWidth,
    double screenHeight,
    bool isMobile,
    bool isTablet,
    bool isDesktop,
  ) {
    final padding = _getHorizontalPadding(screenWidth);
    final sectionSpacing = _getSectionSpacing(screenWidth);

    return CustomScrollView(
      slivers: [
        // App Bar with Gradient
        SliverAppBar(
          expandedHeight: isMobile ? 180 : (isTablet ? 200 : 220),
          floating: false,
          pinned: true,
          backgroundColor: AppTheme.primaryBlue,
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu, color: Colors.white),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppTheme.primaryBlue, AppTheme.lightBlue],
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: padding,
                    right: padding,
                    bottom: 16.0,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome back,',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: _getFontSize(
                            screenWidth,
                            mobile: 13,
                            tablet: 16,
                            desktop: 18,
                          ),
                          fontWeight: FontWeight.normal,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _userName ?? 'User',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: _getFontSize(
                            screenWidth,
                            mobile: 20,
                            tablet: 24,
                            desktop: 28,
                          ),
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          actions: [
            StreamBuilder<int>(
              stream: NotificationService.getUnreadCountStream(),
              builder: (context, snapshot) {
                final unreadCount = snapshot.data ?? 0;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.notifications_outlined),
                      color: Colors.white,
                      onPressed: () {
                        Navigator.pushNamed(context, AppRoutes.userNotifications);
                      },
                    ),
                    if (unreadCount > 0)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Container(
                          padding: unreadCount > 9 
                              ? const EdgeInsets.symmetric(horizontal: 5, vertical: 2)
                              : const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppTheme.primaryBlue,
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.red.withOpacity(0.5),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Center(
                            child: Text(
                              unreadCount > 99 ? '99+' : unreadCount.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(width: 8),
          ],
        ),

        // Search Bar
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              padding,
              padding,
              padding,
              sectionSpacing,
            ),
            child: GestureDetector(
              onTap: () {
                Navigator.pushNamed(context, AppRoutes.search);
              },
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 20 : 24,
                  vertical: isMobile ? 18 : 20,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryBlue.withOpacity(0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                      spreadRadius: 2,
                    ),
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(isMobile ? 10 : 12),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.search,
                        color: AppTheme.primaryBlue,
                        size: isMobile ? 22 : 24,
                      ),
                    ),
                    SizedBox(width: isMobile ? 16 : 20),
                    Expanded(
                      child: Text(
                        'Search attractions, places...',
                        style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white70
                              : Colors.grey[600],
                          fontSize: _getFontSize(
                            screenWidth,
                            mobile: 16,
                            tablet: 18,
                            desktop: 20,
                          ),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.all(isMobile ? 10 : 12),
                      decoration: BoxDecoration(
                        color: AppTheme.veryLightBlue,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppTheme.primaryBlue.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        Icons.tune,
                        color: AppTheme.primaryBlue,
                        size: isMobile ? 20 : 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // City Selection Section
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryBlue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.location_city,
                              color: AppTheme.primaryBlue,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Select City',
                              style: TextStyle(
                                fontSize: _getFontSize(
                                  screenWidth,
                                  mobile: 20,
                                  tablet: 22,
                                  desktop: 24,
                                ),
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                                letterSpacing: 0.3,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pushNamed(context, AppRoutes.citySelection);
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Text(
                            'View All',
                            style: TextStyle(
                              color: AppTheme.primaryBlue,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_ios,
                            size: 14,
                            color: AppTheme.primaryBlue,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () {
                    Navigator.pushNamed(context, AppRoutes.citySelection);
                  },
                  child: Container(
                    height: _getCityCardHeight(screenWidth),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppTheme.primaryBlue,
                          AppTheme.primaryBlue.withOpacity(0.8),
                          AppTheme.lightBlue,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryBlue.withOpacity(0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        // Decorative circles
                        Positioned(
                          top: -30,
                          right: -30,
                          child: Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withOpacity(0.1),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: -20,
                          left: -20,
                          child: Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withOpacity(0.1),
                            ),
                          ),
                        ),
                        // Content
                        Padding(
                          padding: EdgeInsets.all(isMobile ? 20.0 : 24.0),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: isMobile ? 10 : 12,
                                        vertical: isMobile ? 5 : 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        'Explore',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: isMobile ? 11 : 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: isMobile ? 10 : 12),
                                    Text(
                                      'Choose Your City',
                                      style: TextStyle(
                                        fontSize: _getFontSize(
                                          screenWidth,
                                          mobile: 20,
                                          tablet: 22,
                                          desktop: 24,
                                        ),
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    SizedBox(height: isMobile ? 6 : 8),
                                    Flexible(
                                      child: Text(
                                        'Discover amazing places and experiences',
                                        style: TextStyle(
                                          fontSize: _getFontSize(
                                            screenWidth,
                                            mobile: 12,
                                            tablet: 14,
                                            desktop: 16,
                                          ),
                                          color: Colors.white70,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.arrow_forward_ios,
                                color: Colors.white,
                                size: isMobile ? 20 : 24,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 32)),

        // Categories Section
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: isTablet ? 20.0 : 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.category,
                        color: AppTheme.primaryBlue,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Categories',
                        style: TextStyle(
                          fontSize: _getFontSize(
                            screenWidth,
                            mobile: 20,
                            tablet: 22,
                            desktop: 24,
                          ),
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          letterSpacing: 0.3,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                GridView.count(
                  crossAxisCount: _getCategoryGridCount(screenWidth),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: isMobile ? 12 : 16,
                  crossAxisSpacing: isMobile ? 12 : 16,
                  childAspectRatio: _getCategoryAspectRatio(screenWidth),
                  children: [
                    _buildCategoryCard(
                          icon: Icons.restaurant,
                          label: 'Restaurants',
                          color: AppTheme.accentYellow,
                          onTap: () {
                            _navigateToCategory('Restaurant');
                          },
                        )
                        .animate()
                        .fadeIn(duration: 400.ms, delay: 100.ms)
                        .scale(
                          begin: const Offset(0.8, 0.8),
                          end: const Offset(1, 1),
                          duration: 500.ms,
                          delay: 100.ms,
                          curve: Curves.easeOutCubic,
                        ),
                    _buildCategoryCard(
                          icon: Icons.hotel,
                          label: 'Hotels',
                          color: AppTheme.primaryBlue,
                          onTap: () {
                            _navigateToCategory('Hotel');
                          },
                        )
                        .animate()
                        .fadeIn(duration: 400.ms, delay: 200.ms)
                        .scale(
                          begin: const Offset(0.8, 0.8),
                          end: const Offset(1, 1),
                          duration: 500.ms,
                          delay: 200.ms,
                          curve: Curves.easeOutCubic,
                        ),
                    _buildCategoryCard(
                          icon: Icons.event,
                          label: 'Events',
                          color: Colors.purple,
                          onTap: () {
                            _navigateToCategory('Event');
                          },
                        )
                        .animate()
                        .fadeIn(duration: 400.ms, delay: 300.ms)
                        .scale(
                          begin: const Offset(0.8, 0.8),
                          end: const Offset(1, 1),
                          duration: 500.ms,
                          delay: 300.ms,
                          curve: Curves.easeOutCubic,
                        ),
                    _buildCategoryCard(
                          icon: Icons.place,
                          label: 'Places',
                          color: Colors.green,
                          onTap: () {
                            _navigateToCategory('Place');
                          },
                        )
                        .animate()
                        .fadeIn(duration: 400.ms, delay: 400.ms)
                        .scale(
                          begin: const Offset(0.8, 0.8),
                          end: const Offset(1, 1),
                          duration: 500.ms,
                          delay: 400.ms,
                          curve: Curves.easeOutCubic,
                        ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 32)),

        // Featured Attractions Section
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryBlue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.star_rounded,
                              color: AppTheme.primaryBlue,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Featured Attractions',
                              style: TextStyle(
                                fontSize: _getFontSize(
                                  screenWidth,
                                  mobile: 20,
                                  tablet: 22,
                                  desktop: 24,
                                ),
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                                letterSpacing: 0.3,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pushNamed(context, AppRoutes.attractionList);
                      },
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 8 : 12,
                          vertical: isMobile ? 6 : 8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'See All',
                            style: TextStyle(
                              color: AppTheme.primaryBlue,
                              fontWeight: FontWeight.w600,
                              fontSize: _getFontSize(
                                screenWidth,
                                mobile: 13,
                                tablet: 15,
                                desktop: 16,
                              ),
                            ),
                          ),
                          SizedBox(width: isMobile ? 3 : 4),
                          Icon(
                            Icons.arrow_forward_ios,
                            size: isMobile ? 12 : 14,
                            color: AppTheme.primaryBlue,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _isLoadingAttractions
                    ? SizedBox(
                        height: _getAttractionCardHeight(screenWidth),
                        child: const Center(child: CircularProgressIndicator()),
                      )
                    : _attractions.isEmpty
                    ? SizedBox(
                        height: _getAttractionCardHeight(screenWidth),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.place_outlined,
                                size: isMobile ? 64 : 80,
                                color: Theme.of(context).brightness == Brightness.dark
                                    ? Colors.white54
                                    : Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No attractions available',
                                style: TextStyle(
                                  fontSize: _getFontSize(
                                    screenWidth,
                                    mobile: 16,
                                    tablet: 18,
                                    desktop: 20,
                                  ),
                                  color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white70
                              : Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : SizedBox(
                        height: _getAttractionCardHeight(screenWidth),
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: EdgeInsets.only(right: padding),
                          itemCount: _attractions.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: EdgeInsets.only(
                                right: index == _attractions.length - 1
                                    ? 0
                                    : 16,
                              ),
                              child:
                                  _buildAttractionCard(
                                        _attractions[index],
                                        screenWidth,
                                        isMobile,
                                        isTablet,
                                        isDesktop,
                                      )
                                      .animate()
                                      .fadeIn(
                                        duration: 400.ms,
                                        delay: (index * 100).ms,
                                        curve: Curves.easeOut,
                                      )
                                      .slideX(
                                        begin: 0.3,
                                        end: 0,
                                        duration: 500.ms,
                                        delay: (index * 100).ms,
                                        curve: Curves.easeOutCubic,
                                      )
                                      .scale(
                                        begin: const Offset(0.9, 0.9),
                                        end: const Offset(1, 1),
                                        duration: 500.ms,
                                        delay: (index * 100).ms,
                                        curve: Curves.easeOutCubic,
                                      ),
                            );
                          },
                        ),
                      ),
              ],
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 24)),

        // Popular This Week Section
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Popular This Week',
                  style: TextStyle(
                    fontSize: _getFontSize(
                      screenWidth,
                      mobile: 20,
                      tablet: 22,
                      desktop: 24,
                    ),
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 16),
                _popularAttractions.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Center(
                          child: Text(
                            'No popular attractions yet',
                            style: TextStyle(
                              color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white70
                              : Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _popularAttractions.length,
                        itemBuilder: (context, index) {
                          return _buildPopularCard(
                                _popularAttractions[index],
                                screenWidth,
                                isMobile,
                                isTablet,
                                isDesktop,
                              )
                              .animate()
                              .fadeIn(
                                duration: 400.ms,
                                delay: (index * 100).ms,
                                curve: Curves.easeOut,
                              )
                              .slideY(
                                begin: 0.2,
                                end: 0,
                                duration: 500.ms,
                                delay: (index * 100).ms,
                                curve: Curves.easeOutCubic,
                              )
                              .scale(
                                begin: const Offset(0.9, 0.9),
                                end: const Offset(1, 1),
                                duration: 500.ms,
                                delay: (index * 100).ms,
                                curve: Curves.easeOutCubic,
                              );
                        },
                      ),
              ],
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }

  Widget _buildCategoryCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF1E1E1E)
                : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withOpacity(0.1), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.1),
                blurRadius: 15,
                offset: const Offset(0, 6),
                spreadRadius: 1,
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [color.withOpacity(0.15), color.withOpacity(0.08)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: color.withOpacity(0.2), width: 1),
                ),
                child: Icon(icon, size: 26, color: color),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white
                        : Colors.black87,
                    letterSpacing: 0.2,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAttractionCard(
    Map<String, dynamic> attraction,
    double screenWidth,
    bool isMobile,
    bool isTablet,
    bool isDesktop,
  ) {
    final name = attraction['name'] ?? 'Unknown';
    final imageUrl = attraction['imageUrl'] ?? '';
    final rating = (attraction['rating'] ?? 0.0).toDouble();
    final reviewCount = attraction['reviewCount'] ?? 0;
    final category = attraction['category'] ?? 'Place';

    return GestureDetector(
      onTap: () {
        // Navigate to attraction detail
        Navigator.pushNamed(
          context,
          AppRoutes.attractionDetail,
          arguments: attraction,
        );
      },
      child: Container(
        width: _getCardWidth(screenWidth),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF1E1E1E)
              : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppTheme.veryLightBlue,
                                  AppTheme.lightBlue,
                                ],
                              ),
                            ),
                            child: Center(
                              child: Icon(
                                _getCategoryIcon(category),
                                size: 60,
                                color: AppTheme.primaryBlue.withOpacity(0.5),
                              ),
                            ),
                          );
                        },
                      )
                    : Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppTheme.veryLightBlue,
                              AppTheme.lightBlue,
                            ],
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            _getCategoryIcon(category),
                            size: 60,
                            color: AppTheme.primaryBlue.withOpacity(0.5),
                          ),
                        ),
                      ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: EdgeInsets.all(isMobile ? 10.0 : 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        style: TextStyle(
                          fontSize: _getFontSize(
                            screenWidth,
                            mobile: 13,
                            tablet: 14,
                            desktop: 16,
                          ),
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white
                              : Colors.black87,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Flexible(
                      child: Row(
                        children: [
                          if (rating > 0)
                            RatingBarIndicator(
                              rating: rating,
                              itemBuilder: (context, index) => const Icon(
                                Icons.star,
                                color: AppTheme.accentYellow,
                              ),
                              itemCount: 5,
                              itemSize: isMobile ? 12 : 14,
                            )
                          else
                            Icon(
                              Icons.star_border,
                              size: isMobile ? 12 : 14,
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white54
                                  : Colors.grey[400],
                            ),
                          SizedBox(width: isMobile ? 4 : 6),
                          Flexible(
                            child: Text(
                              rating > 0
                                  ? rating.toStringAsFixed(1)
                                  : 'No rating',
                              style: TextStyle(
                                fontSize: _getFontSize(
                                  screenWidth,
                                  mobile: 12,
                                  tablet: 13,
                                  desktop: 14,
                                ),
                                fontWeight: FontWeight.w600,
                                color: rating > 0
                                    ? (Theme.of(context).brightness == Brightness.dark
                                        ? Colors.white70
                                        : Colors.grey[700])
                                    : (Theme.of(context).brightness == Brightness.dark
                                        ? Colors.white54
                                        : Colors.grey[500]),
                                fontStyle: rating > 0
                                    ? FontStyle.normal
                                    : FontStyle.italic,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (reviewCount > 0) ...[
                            SizedBox(width: isMobile ? 6 : 8),
                            Flexible(
                              child: Text(
                                '($reviewCount)',
                                style: TextStyle(
                                  fontSize: _getFontSize(
                                    screenWidth,
                                    mobile: 11,
                                    tablet: 12,
                                    desktop: 13,
                                  ),
                                  color: Theme.of(context).brightness == Brightness.dark
                                      ? Colors.white60
                                      : Colors.grey[500],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'restaurant':
        return Icons.restaurant;
      case 'hotel':
        return Icons.hotel;
      case 'event':
        return Icons.event;
      case 'place':
        return Icons.place;
      default:
        return Icons.place;
    }
  }

  void _navigateToCategory(String category) {
    Navigator.pushNamed(
      context,
      AppRoutes.attractionList,
      arguments: {'category': category},
    );
  }

  Widget _buildPopularCard(
    Map<String, dynamic> attraction,
    double screenWidth,
    bool isMobile,
    bool isTablet,
    bool isDesktop,
  ) {
    final name = attraction['name'] ?? 'Unknown';
    final imageUrl = attraction['imageUrl'] ?? '';
    final rating = (attraction['rating'] ?? 0.0).toDouble();
    final reviewCount = attraction['reviewCount'] ?? 0;
    final cityId = attraction['cityId'];
    final cityName = _getCityName(cityId);
    final category = attraction['category'] ?? 'Place';

    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          AppRoutes.attractionDetail,
          arguments: attraction,
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF1E1E1E)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                bottomLeft: Radius.circular(16),
              ),
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      width: isMobile ? 90 : (isTablet ? 100 : 110),
                      height: isMobile ? 90 : (isTablet ? 100 : 110),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return _buildPopularPlaceholderImage(category);
                      },
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return _buildPopularPlaceholderImage(category);
                      },
                    )
                  : _buildPopularPlaceholderImage(category),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(
                  isMobile ? 12.0 : (isTablet ? 16.0 : 18.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: _getFontSize(
                          screenWidth,
                          mobile: 14,
                          tablet: 15,
                          desktop: 17,
                        ),
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : Colors.black87,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: isMobile ? 6 : 8),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          size: _getFontSize(
                            screenWidth,
                            mobile: 13,
                            tablet: 14,
                            desktop: 15,
                          ),
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white70
                              : Colors.grey,
                        ),
                        SizedBox(width: isMobile ? 3 : 4),
                        Expanded(
                          child: Text(
                            cityName,
                            style: TextStyle(
                              fontSize: _getFontSize(
                                screenWidth,
                                mobile: 11,
                                tablet: 12,
                                desktop: 13,
                              ),
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white70
                                  : Colors.grey[600],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: isMobile ? 6 : 8),
                    Row(
                      children: [
                        if (rating > 0)
                          RatingBarIndicator(
                            rating: rating,
                            itemBuilder: (context, index) => const Icon(
                              Icons.star,
                              color: AppTheme.accentYellow,
                            ),
                            itemCount: 5,
                            itemSize: _getFontSize(
                              screenWidth,
                              mobile: 13,
                              tablet: 14,
                              desktop: 15,
                            ),
                          )
                        else
                          Icon(
                            Icons.star_border,
                            size: _getFontSize(
                              screenWidth,
                              mobile: 13,
                              tablet: 14,
                              desktop: 15,
                            ),
                            color: Theme.of(context).brightness == Brightness.dark
                                ? Colors.white54
                                : Colors.grey[400],
                          ),
                        SizedBox(width: isMobile ? 4 : 6),
                        Flexible(
                            child: Text(
                              rating > 0
                                  ? rating.toStringAsFixed(1)
                                  : 'No rating',
                              style: TextStyle(
                              fontSize: _getFontSize(
                                screenWidth,
                                mobile: 12,
                                tablet: 13,
                                desktop: 14,
                              ),
                              fontWeight: FontWeight.w600,
                              color: rating > 0
                                  ? (Theme.of(context).brightness == Brightness.dark
                                      ? Colors.white70
                                      : Colors.grey[700])
                                  : (Theme.of(context).brightness == Brightness.dark
                                      ? Colors.white54
                                      : Colors.grey[500]),
                              fontStyle: rating > 0
                                  ? FontStyle.normal
                                  : FontStyle.italic,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (reviewCount > 0) ...[
                          SizedBox(width: isMobile ? 3 : 4),
                          Flexible(
                            child: Text(
                              '($reviewCount)',
                              style: TextStyle(
                                fontSize: _getFontSize(
                                  screenWidth,
                                  mobile: 11,
                                  tablet: 12,
                                  desktop: 13,
                                ),
                                color: Colors.grey[500],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPopularPlaceholderImage(String category) {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.veryLightBlue, AppTheme.lightBlue],
        ),
      ),
      child: Icon(
        _getCategoryIcon(category),
        size: 40,
        color: AppTheme.primaryBlue.withOpacity(0.3),
      ),
    );
  }

  Widget _buildSearchTab() {
    // Return the SearchScreen directly
    return const SearchScreen();
  }

  Widget _buildFavoritesTab() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = _isMobile(screenWidth);
    final isTablet = _isTablet(screenWidth);
    final isDesktop = _isDesktop(screenWidth);
    final user = FirebaseService.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Favorites'),
          backgroundColor: AppTheme.primaryBlue,
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black87),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.favorite_border,
                  size: 100,
                  color: AppTheme.primaryBlue.withOpacity(0.5),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Login Required',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Please login to view your favorite attractions.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[600], fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF121212)
          : AppTheme.veryLightBlue,
      appBar: AppBar(
        title: const Text('Favorites'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            setState(() {
              _currentIndex = 0; // Navigate to home tab
            });
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadFavorites,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoadingFavorites
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryBlue),
            )
          : _favorites.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppTheme.veryLightBlue,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.favorite_border_rounded,
                            size: 80,
                            color: AppTheme.primaryBlue.withOpacity(0.5),
                          ),
                        )
                        .animate()
                        .fadeIn(duration: 500.ms)
                        .scale(
                          begin: const Offset(0.5, 0.5),
                          end: const Offset(1, 1),
                          duration: 600.ms,
                          curve: Curves.elasticOut,
                        ),
                    const SizedBox(height: 24),
                    Text(
                          'No Favorites Yet',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        )
                        .animate()
                        .fadeIn(duration: 400.ms, delay: 200.ms)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          duration: 500.ms,
                          delay: 200.ms,
                        ),
                    const SizedBox(height: 12),
                    Text(
                          'Start exploring attractions and add them to your favorites!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white70
                              : Colors.grey[600],
                            fontSize: 16,
                          ),
                        )
                        .animate()
                        .fadeIn(duration: 400.ms, delay: 300.ms)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          duration: 500.ms,
                          delay: 300.ms,
                        ),
                    const SizedBox(height: 32),
                    ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              _currentIndex = 0;
                            });
                          },
                          icon: const Icon(Icons.explore_rounded),
                          label: const Text('Explore Attractions'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 4,
                          ),
                        )
                        .animate()
                        .fadeIn(duration: 400.ms, delay: 400.ms)
                        .scale(
                          begin: const Offset(0.9, 0.9),
                          end: const Offset(1, 1),
                          duration: 500.ms,
                          delay: 400.ms,
                        ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                // Search Bar
                Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white,
                              AppTheme.veryLightBlue.withOpacity(0.3),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryBlue.withOpacity(0.1),
                              blurRadius: 15,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _favoritesSearchController,
                          autofocus: false,
                          onChanged: (value) {
                            setState(() {
                              // Trigger rebuild to update filtered list
                            });
                          },
                          decoration: InputDecoration(
                            hintText: 'Search favorites...',
                            prefixIcon: Container(
                              margin: const EdgeInsets.all(12),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryBlue.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.search_rounded,
                                color: AppTheme.primaryBlue,
                                size: 20,
                              ),
                            ),
                            suffixIcon:
                                _favoritesSearchController.text.isNotEmpty
                                ? IconButton(
                                    icon: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: Colors.grey[200],
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.clear_rounded,
                                        size: 18,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _favoritesSearchController.clear();
                                      });
                                    },
                                  )
                                : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: Colors.transparent,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                          ),
                        ),
                      ),
                    )
                    .animate()
                    .fadeIn(duration: 400.ms, curve: Curves.easeOut)
                    .slideY(
                      begin: -0.2,
                      end: 0,
                      duration: 500.ms,
                      curve: Curves.easeOutCubic,
                    ),
                const SizedBox(height: 8),
                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _buildFavoritesFilterChip(
                            'All',
                            _selectedFavoritesCategory == 'All',
                            () {
                              setState(() {
                                _selectedFavoritesCategory = 'All';
                              });
                            },
                          )
                          .animate()
                          .fadeIn(duration: 300.ms, delay: 100.ms)
                          .scale(
                            begin: const Offset(0.8, 0.8),
                            end: const Offset(1, 1),
                            duration: 400.ms,
                            delay: 100.ms,
                          ),
                      const SizedBox(width: 8),
                      _buildFavoritesFilterChip(
                            'Restaurants',
                            _selectedFavoritesCategory == 'Restaurant',
                            () {
                              setState(() {
                                _selectedFavoritesCategory = 'Restaurant';
                              });
                            },
                          )
                          .animate()
                          .fadeIn(duration: 300.ms, delay: 150.ms)
                          .scale(
                            begin: const Offset(0.8, 0.8),
                            end: const Offset(1, 1),
                            duration: 400.ms,
                            delay: 150.ms,
                          ),
                      const SizedBox(width: 8),
                      _buildFavoritesFilterChip(
                            'Hotels',
                            _selectedFavoritesCategory == 'Hotel',
                            () {
                              setState(() {
                                _selectedFavoritesCategory = 'Hotel';
                              });
                            },
                          )
                          .animate()
                          .fadeIn(duration: 300.ms, delay: 200.ms)
                          .scale(
                            begin: const Offset(0.8, 0.8),
                            end: const Offset(1, 1),
                            duration: 400.ms,
                            delay: 200.ms,
                          ),
                      const SizedBox(width: 8),
                      _buildFavoritesFilterChip(
                            'Events',
                            _selectedFavoritesCategory == 'Event',
                            () {
                              setState(() {
                                _selectedFavoritesCategory = 'Event';
                              });
                            },
                          )
                          .animate()
                          .fadeIn(duration: 300.ms, delay: 250.ms)
                          .scale(
                            begin: const Offset(0.8, 0.8),
                            end: const Offset(1, 1),
                            duration: 400.ms,
                            delay: 250.ms,
                          ),
                      const SizedBox(width: 8),
                      _buildFavoritesFilterChip(
                            'Places',
                            _selectedFavoritesCategory == 'Place',
                            () {
                              setState(() {
                                _selectedFavoritesCategory = 'Place';
                              });
                            },
                          )
                          .animate()
                          .fadeIn(duration: 300.ms, delay: 300.ms)
                          .scale(
                            begin: const Offset(0.8, 0.8),
                            end: const Offset(1, 1),
                            duration: 400.ms,
                            delay: 300.ms,
                          ),
                    ],
                  ),
                ),
                // City Filter Dropdown
                if (_cities.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedFavoritesCityId,
                          isExpanded: true,
                          icon: Icon(
                            Icons.keyboard_arrow_down,
                            color: AppTheme.primaryBlue,
                          ),
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          items: [
                            DropdownMenuItem<String>(
                              value: 'All',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.location_city,
                                    size: 18,
                                    color: AppTheme.primaryBlue,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text('All Cities'),
                                ],
                              ),
                            ),
                            ..._cities
                                .where(
                                  (city) =>
                                      city['id'] != null &&
                                      city['id'].toString().isNotEmpty,
                                )
                                .map((city) {
                                  return DropdownMenuItem<String>(
                                    value: city['id'].toString(),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.location_on,
                                          size: 18,
                                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white70
                              : Colors.grey[600],
                                        ),
                                        const SizedBox(width: 8),
                                        Text(city['name'] ?? 'City'),
                                      ],
                                    ),
                                  );
                                }),
                          ],
                          onChanged: (String? newValue) {
                            setState(() {
                              _selectedFavoritesCityId = newValue ?? 'All';
                            });
                          },
                        ),
                      ),
                    ),
                  ),
                ],
                // Favorites Count
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      const Icon(Icons.favorite, color: Colors.red, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        '${_filteredFavorites.length} ${_filteredFavorites.length == 1 ? 'favorite' : 'favorites'}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[700],
                        ),
                      ),
                    ],
                  ),
                ),
                // Favorites List
                Expanded(
                  child: _filteredFavorites.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.search_off,
                                  size: 80,
                                  color: Theme.of(context).brightness == Brightness.dark
                                    ? Colors.white54
                                    : Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No favorites found',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey[700],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Try adjusting your search or filters',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white70
                              : Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : GridView.builder(
                          padding: EdgeInsets.all(
                            isMobile ? 16.0 : (isTablet ? 24.0 : 32.0),
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: isTablet ? 3 : 2,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                childAspectRatio: isTablet ? 0.70 : 0.68,
                              ),
                          itemCount: _filteredFavorites.length,
                          itemBuilder: (context, index) {
                            return _buildFavoriteCard(
                                  _filteredFavorites[index],
                                  screenWidth,
                                  isMobile,
                                  isTablet,
                                  isDesktop,
                                )
                                .animate()
                                .fadeIn(
                                  duration: 400.ms,
                                  delay: (index * 100).ms,
                                  curve: Curves.easeOut,
                                )
                                .scale(
                                  begin: const Offset(0.9, 0.9),
                                  end: const Offset(1, 1),
                                  duration: 500.ms,
                                  delay: (index * 100).ms,
                                  curve: Curves.easeOutCubic,
                                )
                                .slideY(
                                  begin: 0.2,
                                  end: 0,
                                  duration: 500.ms,
                                  delay: (index * 100).ms,
                                  curve: Curves.easeOutCubic,
                                );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildFavoritesFilterChip(
    String label,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: AppTheme.primaryBlue.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) => onTap(),
        selectedColor: AppTheme.primaryBlue,
        checkmarkColor: Colors.white,
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF1E1E1E)
            : Colors.white,
        side: BorderSide(
          color: isSelected 
              ? AppTheme.primaryBlue 
              : (Theme.of(context).brightness == Brightness.dark
                  ? Colors.white24
                  : Colors.grey[300]!),
          width: isSelected ? 1.5 : 1,
        ),
        elevation: isSelected ? 2 : 0,
        labelStyle: TextStyle(
          color: isSelected 
              ? Colors.white 
              : (Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black87),
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          fontSize: 13,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }

  Widget _buildFavoriteCard(
    Map<String, dynamic> attraction,
    double screenWidth,
    bool isMobile,
    bool isTablet,
    bool isDesktop,
  ) {
    final name = attraction['name'] ?? 'Unknown';
    final imageUrl = attraction['imageUrl'] ?? '';
    final rating = (attraction['rating'] ?? 0.0).toDouble();
    final category = attraction['category'] ?? 'Place';

    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          AppRoutes.attractionDetail,
          arguments: attraction,
        ).then((_) {
          // Reload favorites when returning from detail screen
          _loadFavorites();
        });
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Expanded(
              flex: 3,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                            imageUrl,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return _buildFavoritePlaceholderImage(
                                category,
                                screenWidth,
                              );
                            },
                          )
                        : _buildFavoritePlaceholderImage(category, screenWidth),
                  ),
                  // Favorite Icon
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: EdgeInsets.all(isMobile ? 6 : 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.9),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.favorite,
                        color: Colors.red,
                        size: isMobile ? 18 : 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              flex: 2,
              child: Padding(
                padding: EdgeInsets.all(isMobile ? 10 : 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Category Badge
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 6 : 8,
                        vertical: isMobile ? 3 : 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getCategoryColor(category).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _getCategoryIcon(category),
                            size: isMobile ? 10 : 12,
                            color: _getCategoryColor(category),
                          ),
                          SizedBox(width: isMobile ? 3 : 4),
                          Flexible(
                            child: Text(
                              category,
                              style: TextStyle(
                                color: _getCategoryColor(category),
                                fontWeight: FontWeight.w600,
                                fontSize: isMobile ? 9 : 10,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: isMobile ? 6 : 8),
                    // Name
                    Expanded(
                      child: Text(
                        name,
                        style: TextStyle(
                          fontSize: isMobile ? 13 : (isTablet ? 15 : 17),
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(height: isMobile ? 4 : 6),
                    // Rating
                    Row(
                      children: [
                        if (rating > 0)
                          RatingBarIndicator(
                            rating: rating,
                            itemBuilder: (context, index) => const Icon(
                              Icons.star,
                              color: AppTheme.accentYellow,
                            ),
                            itemCount: 5,
                            itemSize: isMobile ? 12 : 14,
                          )
                        else
                          Icon(
                            Icons.star_border,
                            size: isMobile ? 12 : 14,
                            color: Colors.grey[400],
                          ),
                        SizedBox(width: isMobile ? 3 : 4),
                        Flexible(
                          child: Text(
                            rating > 0
                                ? rating.toStringAsFixed(1)
                                : 'No rating',
                            style: TextStyle(
                              fontSize: isMobile ? 11 : (isTablet ? 12 : 13),
                              fontWeight: FontWeight.w600,
                              color: rating > 0
                                  ? Colors.grey[700]
                                  : Colors.grey[500],
                              fontStyle: rating > 0
                                  ? FontStyle.normal
                                  : FontStyle.italic,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFavoritePlaceholderImage(String category, double screenWidth) {
    final isMobile = _isMobile(screenWidth);
    final isTablet = _isTablet(screenWidth);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.veryLightBlue, AppTheme.lightBlue],
        ),
      ),
      child: Center(
        child: Icon(
          _getCategoryIcon(category),
          size: isMobile ? 50 : (isTablet ? 60 : 70),
          color: AppTheme.primaryBlue.withOpacity(0.5),
        ),
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'restaurant':
        return Colors.orange;
      case 'hotel':
        return Colors.blue;
      case 'event':
        return Colors.purple;
      case 'place':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Widget _buildProfileTab() {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 200,
          floating: false,
          pinned: true,
          backgroundColor: AppTheme.primaryBlue,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppTheme.primaryBlue, AppTheme.lightBlue],
                ),
              ),
            ),
            title: const Text(
              'Profile',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                // Profile Picture
                Stack(
                  children: [
                    GestureDetector(
                          onTap: _pickProfileImage,
                          child: CircleAvatar(
                            radius: 60,
                            backgroundColor: AppTheme.primaryBlue,
                            backgroundImage:
                                _profileImageUrl != null &&
                                    _profileImageUrl!.isNotEmpty
                                ? NetworkImage(_profileImageUrl!)
                                : null,
                            child:
                                _profileImageUrl == null ||
                                    _profileImageUrl!.isEmpty
                                ? const Icon(
                                    Icons.person_rounded,
                                    size: 60,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        )
                        .animate()
                        .fadeIn(duration: 500.ms, delay: 200.ms)
                        .scale(
                          begin: const Offset(0.5, 0.5),
                          end: const Offset(1, 1),
                          duration: 600.ms,
                          delay: 200.ms,
                          curve: Curves.elasticOut,
                        ),
                    Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _pickProfileImage,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.accentYellow,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: _isUploadingProfileImage
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.camera_alt_rounded,
                                      size: 20,
                                      color: Colors.white,
                                    ),
                            ),
                          ),
                        )
                        .animate()
                        .fadeIn(duration: 400.ms, delay: 400.ms)
                        .scale(
                          begin: const Offset(0.5, 0.5),
                          end: const Offset(1, 1),
                          duration: 500.ms,
                          delay: 400.ms,
                        ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                      _userName ?? 'User',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : Colors.black87,
                      ),
                    )
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 300.ms)
                    .slideY(
                      begin: 0.2,
                      end: 0,
                      duration: 500.ms,
                      delay: 300.ms,
                    ),
                if (_userEmail != null && _userEmail!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFF2C2C2C)
                              : AppTheme.veryLightBlue,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _userEmail!,
                          style: TextStyle(
                            fontSize: 14,
                            color: Theme.of(context).brightness == Brightness.dark
                                ? Colors.white70
                                : Colors.grey[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      )
                      .animate()
                      .fadeIn(duration: 400.ms, delay: 400.ms)
                      .slideY(
                        begin: 0.2,
                        end: 0,
                        duration: 500.ms,
                        delay: 400.ms,
                      ),
                ],
                const SizedBox(height: 32),

                // Profile Options
                _buildProfileOption(
                      icon: Icons.person_outline_rounded,
                      title: 'Edit Profile',
                      subtitle: 'Update your personal information',
                      onTap: () {
                        Navigator.pushNamed(context, AppRoutes.editProfile);
                      },
                    )
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 500.ms)
                    .slideX(
                      begin: -0.2,
                      end: 0,
                      duration: 500.ms,
                      delay: 500.ms,
                    ),
                const SizedBox(height: 12),
                _buildProfileOption(
                      icon: Icons.favorite_outline_rounded,
                      title: 'My Favorites',
                      subtitle: 'View your saved places',
                      onTap: () {
                        Navigator.pushNamed(context, AppRoutes.favorites);
                      },
                    )
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 600.ms)
                    .slideX(
                      begin: -0.2,
                      end: 0,
                      duration: 500.ms,
                      delay: 600.ms,
                    ),
                const SizedBox(height: 12),
                _buildProfileOption(
                      icon: Icons.help_outline_rounded,
                      title: 'FAQ',
                      subtitle: 'Frequently asked questions',
                      onTap: () {
                        Navigator.pushNamed(context, AppRoutes.faq);
                      },
                    )
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 700.ms)
                    .slideX(
                      begin: -0.2,
                      end: 0,
                      duration: 500.ms,
                      delay: 700.ms,
                    ),
                const SizedBox(height: 12),
                _buildProfileOption(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'Live Chat',
                      subtitle: 'Chat with admin support',
                      onTap: () {
                        _showLiveChatDialog();
                      },
                    )
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 800.ms)
                    .slideX(
                      begin: -0.2,
                      end: 0,
                      duration: 500.ms,
                      delay: 800.ms,
                    ),
                const SizedBox(height: 32),
                _buildProfileOption(
                      icon: Icons.logout_rounded,
                      title: 'Logout',
                      subtitle: 'Sign out from your account',
                      titleColor: Colors.red,
                      iconColor: Colors.red,
                      onTap: _handleLogout,
                    )
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 900.ms)
                    .slideX(
                      begin: -0.2,
                      end: 0,
                      duration: 500.ms,
                      delay: 900.ms,
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileOption({
    required IconData icon,
    required String title,
    String? subtitle,
    Color? titleColor,
    Color? iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF1E1E1E)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (iconColor ?? AppTheme.primaryBlue).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: iconColor ?? AppTheme.primaryBlue,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: titleColor ?? (Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black87),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white70
                            : Colors.grey[600],
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white54
                  : Colors.grey[400],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.4 : 0.15),
            blurRadius: 25,
            offset: const Offset(0, -8),
            spreadRadius: 0,
          ),
          BoxShadow(
            color: AppTheme.primaryBlue.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) {
              setState(() {
                _currentIndex = index;
              });
              // Reload favorites when switching to favorites tab
              if (index == 2) {
                _loadFavorites();
              }
            },
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.transparent,
            selectedItemColor: AppTheme.primaryBlue,
            unselectedItemColor: isDark ? Colors.white54 : Colors.grey[600],
            selectedFontSize: 12,
            unselectedFontSize: 11,
            elevation: 0,
            showSelectedLabels: true,
            showUnselectedLabels: true,
            selectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              letterSpacing: 0.8,
            ),
            unselectedLabelStyle: TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 11,
              letterSpacing: 0.5,
              color: isDark ? Colors.white54 : Colors.grey[600],
            ),
            items: [
              _buildNavItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: 'Home',
                index: 0,
                isDark: isDark,
              ),
              _buildNavItem(
                icon: Icons.search_outlined,
                activeIcon: Icons.search_rounded,
                label: 'Search',
                index: 1,
                isDark: isDark,
              ),
              _buildNavItem(
                icon: Icons.favorite_border_rounded,
                activeIcon: Icons.favorite_rounded,
                label: 'Favorites',
                index: 2,
                isDark: isDark,
              ),
              _buildNavItem(
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
                label: 'Profile',
                index: 3,
                isDark: isDark,
              ),
            ],
          ),
        ),
      ),
    );
  }

  BottomNavigationBarItem _buildNavItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int index,
    required bool isDark,
  }) {
    final isSelected = _currentIndex == index;
    
    return BottomNavigationBarItem(
      icon: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: isSelected
              ? AppTheme.primaryBlue.withOpacity(0.15)
              : Colors.transparent,
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.primaryBlue.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                    spreadRadius: 0,
                  ),
                ]
              : null,
        ),
        child: Icon(
          isSelected ? activeIcon : icon,
          size: isSelected ? 26 : 24,
          color: isSelected
              ? AppTheme.primaryBlue
              : (isDark ? Colors.white54 : Colors.grey[600]),
        ),
      )
          .animate(target: isSelected ? 1 : 0)
          .scale(
            begin: const Offset(0.9, 0.9),
            end: const Offset(1.0, 1.0),
            duration: 200.ms,
            curve: Curves.easeOut,
          ),
      activeIcon: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.primaryBlue.withOpacity(0.25),
              AppTheme.primaryBlue.withOpacity(0.15),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryBlue.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
              spreadRadius: 0,
            ),
            BoxShadow(
              color: AppTheme.primaryBlue.withOpacity(0.1),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          activeIcon,
          size: 26,
          color: AppTheme.primaryBlue,
        ),
      )
          .animate()
          .scale(
            begin: const Offset(0.8, 0.8),
            end: const Offset(1.0, 1.0),
            duration: 300.ms,
            curve: Curves.elasticOut,
          ),
      label: label,
    );
  }

  void _showLiveChatDialog() {
    final messageController = TextEditingController();
    final scrollController = ScrollController();
    final userId = FirebaseService.currentUser?.uid ?? '';
    final userName = _userName ?? 'User';
    
    // Use a ValueNotifier to manage typing timer across rebuilds
    final typingTimerNotifier = ValueNotifier<Timer?>(null);
    // Use ValueNotifier for isSending to avoid unnecessary rebuilds
    final isSendingNotifier = ValueNotifier<bool>(false);

    // Set user online when chat opens
    ChatService.updateUserOnlineStatus(userId, true);

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return FutureBuilder<String>(
          future: ChatService.getChatId(userId),
          builder: (context, chatIdSnapshot) {
            if (chatIdSnapshot.connectionState == ConnectionState.waiting) {
              return Dialog(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  child: const Center(child: CircularProgressIndicator()),
                ),
              );
            }

            if (!chatIdSnapshot.hasData) {
              return Dialog(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  child: const Text('Error loading chat'),
                ),
              );
            }

            final currentChatId = chatIdSnapshot.data!;

            // Mark messages as read when chat opens (only once)
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ChatService.markMessagesAsRead(currentChatId, userId);
            });

            // Set user offline when dialog closes
            return WillPopScope(
              onWillPop: () async {
                ChatService.updateUserOnlineStatus(userId, false);
                typingTimerNotifier.value?.cancel();
                typingTimerNotifier.dispose();
                isSendingNotifier.dispose();
                messageController.dispose();
                scrollController.dispose();
                return true;
              },
              child: _buildEnhancedChatDialog(
                context,
                currentChatId,
                userId,
                userName,
                messageController,
                scrollController,
                isSendingNotifier,
                typingTimerNotifier,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildEnhancedChatDialog(
    BuildContext context,
    String currentChatId,
    String userId,
    String userName,
    TextEditingController messageController,
    ScrollController scrollController,
    ValueNotifier<bool> isSendingNotifier,
    ValueNotifier<Timer?> typingTimerNotifier,
  ) {
    // Responsive sizing
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isMobile = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1024;
    
    // Full screen on mobile, dialog on larger screens
    final dialogWidth = isMobile 
        ? screenWidth 
        : isTablet 
            ? 600.0 
            : 500.0;
    final dialogHeight = isMobile 
        ? screenHeight 
        : isTablet 
            ? 700.0 
            : 700.0;

    return Dialog(
      insetPadding: isMobile ? EdgeInsets.zero : const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(
        borderRadius: isMobile 
            ? BorderRadius.zero 
            : BorderRadius.circular(24),
      ),
      child: Container(
        width: dialogWidth,
        height: dialogHeight,
        constraints: BoxConstraints(
          maxWidth: isMobile ? screenWidth : 600,
          maxHeight: isMobile ? screenHeight : 800,
        ),
        decoration: BoxDecoration(
          borderRadius: isMobile 
              ? BorderRadius.zero 
              : BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              AppTheme.veryLightBlue.withOpacity(0.2),
            ],
          ),
        ),
        child: Column(
          children: [
            // Enhanced Header with Online Status
            _buildChatHeader(context, currentChatId, userId),
            const Divider(height: 1),
            
            // Messages Area with Typing Indicator
            Expanded(
              child: _buildMessagesArea(
                context,
                currentChatId,
                userId,
                scrollController,
              ),
            ),
            
            // Typing Indicator
            StreamBuilder<DocumentSnapshot>(
              stream: ChatService.getTypingIndicatorStream(currentChatId),
              builder: (context, typingSnapshot) {
                if (typingSnapshot.hasData) {
                  final data = typingSnapshot.data!.data() as Map<String, dynamic>?;
                  final typing = data?['typing'] ?? false;
                  final typingUserId = data?['typingUserId'] ?? '';
                  
                  if (typing && typingUserId != userId) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      child: Row(
                        children: [
                          _buildTypingIndicator(),
                          const SizedBox(width: 8),
                          Text(
                            'Admin is typing...',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.2, end: 0);
                  }
                }
                return const SizedBox.shrink();
              },
            ),
            
            // Enhanced Message Input
            _buildMessageInput(
              context,
              currentChatId,
              userId,
              userName,
              messageController,
              isSendingNotifier,
              typingTimerNotifier,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatHeader(BuildContext context, String chatId, String userId) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    
    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryBlue,
            AppTheme.primaryBlue.withOpacity(0.8),
          ],
        ),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(isMobile ? 0 : 24),
          topRight: Radius.circular(isMobile ? 0 : 24),
        ),
      ),
      child: Row(
        children: [
          // Avatar with Online Status
          Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.support_agent_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ],
          )
              .animate()
              .fadeIn(duration: 400.ms)
              .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 500.ms),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Support Chat',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    )
                        .animate()
                        .fadeIn(duration: 400.ms, delay: 100.ms)
                        .slideX(begin: -0.2, end: 0, duration: 500.ms, delay: 100.ms),
                    const SizedBox(width: 8),
                    // Online Status Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green, width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Online',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                        .animate()
                        .fadeIn(duration: 400.ms, delay: 200.ms)
                        .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 500.ms, delay: 200.ms),
                  ],
                ),
                const SizedBox(height: 4),
                StreamBuilder<DocumentSnapshot>(
                  stream: ChatService.getUserStatusStream('admin'),
                  builder: (context, snapshot) {
                    String statusText = 'Admin Support';
                    if (snapshot.hasData) {
                      final data = snapshot.data!.data() as Map<String, dynamic>?;
                      final isOnline = data?['isOnline'] ?? false;
                      final lastSeen = data?['lastSeen'] as Timestamp?;
                      
                      if (isOnline) {
                        statusText = 'Online now';
                      } else if (lastSeen != null) {
                        final now = DateTime.now();
                        final seen = lastSeen.toDate();
                        final difference = now.difference(seen);
                        
                        if (difference.inMinutes < 1) {
                          statusText = 'Just now';
                        } else if (difference.inMinutes < 60) {
                          statusText = '${difference.inMinutes}m ago';
                        } else if (difference.inHours < 24) {
                          statusText = '${difference.inHours}h ago';
                        } else {
                          statusText = '${difference.inDays}d ago';
                        }
                        statusText = 'Last seen $statusText';
                      }
                    }
                    return Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    )
                        .animate()
                        .fadeIn(duration: 400.ms, delay: 200.ms)
                        .slideX(begin: -0.2, end: 0, duration: 500.ms, delay: 200.ms);
                  },
                ),
              ],
            ),
          ),
            IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.white),
            onPressed: () {
              ChatService.updateUserOnlineStatus(userId, false);
              Navigator.pop(context);
            },
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withOpacity(0.2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          )
              .animate()
              .fadeIn(duration: 400.ms, delay: 100.ms)
              .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 500.ms, delay: 100.ms),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      width: 280,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.primaryBlue,
              AppTheme.lightBlue,
              AppTheme.primaryBlue.withOpacity(0.9),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Drawer Header
              Container(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    // Profile Picture with Border
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withOpacity(0.3),
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 45,
                        backgroundColor: Colors.white.withOpacity(0.2),
                        backgroundImage:
                            _profileImageUrl != null &&
                                _profileImageUrl!.isNotEmpty
                            ? NetworkImage(_profileImageUrl!)
                            : null,
                        child:
                            _profileImageUrl == null ||
                                _profileImageUrl!.isEmpty
                            ? const Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 45,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 20),
                    // User Name
                    Text(
                      _userName ?? 'User',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    // User Email
                    if (_userEmail != null && _userEmail!.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _userEmail!,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
              // Menu Items
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: [
                            // Main Navigation
                            _buildDrawerSectionTitle('Main'),
                            const SizedBox(height: 8),
                            _buildDrawerItem(
                              icon: Icons.home_rounded,
                              title: 'Home',
                              isSelected: _currentIndex == 0,
                              onTap: () {
                                Navigator.pop(context);
                                setState(() {
                                  _currentIndex = 0;
                                });
                              },
                            ),
                            _buildDrawerItem(
                              icon: Icons.search_rounded,
                              title: 'Search',
                              isSelected: _currentIndex == 1,
                              onTap: () {
                                Navigator.pop(context);
                                setState(() {
                                  _currentIndex = 1;
                                });
                              },
                            ),
                            _buildDrawerItem(
                              icon: Icons.favorite_rounded,
                              title: 'My Favorites',
                              isSelected: _currentIndex == 2,
                              onTap: () {
                                Navigator.pop(context);
                                setState(() {
                                  _currentIndex = 2;
                                });
                                _loadFavorites();
                              },
                            ),
                            _buildDrawerItem(
                              icon: Icons.person_rounded,
                              title: 'Profile',
                              isSelected: _currentIndex == 3,
                              onTap: () {
                                Navigator.pop(context);
                                setState(() {
                                  _currentIndex = 3;
                                });
                              },
                            ),
                            const SizedBox(height: 24),
                            // Other Options
                            _buildDrawerSectionTitle('Options'),
                            const SizedBox(height: 8),
                            _buildDrawerItem(
                              icon: Icons.location_city_rounded,
                              title: 'Select City',
                              onTap: () {
                                Navigator.pop(context);
                                Navigator.pushNamed(
                                  context,
                                  AppRoutes.citySelection,
                                );
                              },
                            ),
                            _buildDrawerItem(
                              icon: Icons.help_outline_rounded,
                              title: 'FAQ',
                              onTap: () {
                                Navigator.pop(context);
                                Navigator.pushNamed(
                                  context,
                                  AppRoutes.faq,
                                );
                              },
                            ),
                            _buildDrawerItem(
                              icon: Icons.chat_bubble_rounded,
                              title: 'Live Chat',
                              onTap: () {
                                Navigator.pop(context);
                                _showLiveChatDialog();
                              },
                            ),
                            const SizedBox(height: 24),
                            // Logout
                            _buildDrawerItem(
                              icon: Icons.logout_rounded,
                              title: 'Logout',
                              isDestructive: true,
                              onTap: () {
                                Navigator.pop(context);
                                _handleLogout();
                              },
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title,
        style: TextStyle(
          color: Colors.grey[600],
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isDestructive = false,
    bool isSelected = false,
  }) {
    final backgroundColor = isSelected
        ? AppTheme.primaryBlue.withOpacity(0.1)
        : Colors.transparent;
    final iconColor = isDestructive
        ? Colors.red
        : (isSelected ? AppTheme.primaryBlue : Colors.grey[700]!);
    final textColor = isDestructive
        ? Colors.red
        : (isSelected ? AppTheme.primaryBlue : Colors.black87);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: isSelected
            ? Border.all(color: AppTheme.primaryBlue.withOpacity(0.3), width: 1)
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDestructive
                        ? Colors.red.withOpacity(0.1)
                        : (isSelected
                              ? AppTheme.primaryBlue.withOpacity(0.15)
                              : Colors.grey[200]),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 15,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
                  ),
                ),
                if (isSelected)
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.primaryBlue,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickProfileImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image != null) {
        setState(() {
          _isUploadingProfileImage = true;
        });

        final bytes = await image.readAsBytes();
        setState(() {
          _profileImageBytes = bytes;
        });

        // Upload to Cloudinary
        await _uploadProfileImage();
      }
    } catch (e) {
      setState(() {
        _isUploadingProfileImage = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Error picking image: ${e.toString()}')),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  Future<void> _uploadProfileImage() async {
    if (_profileImageBytes == null) return;

    try {
      final user = FirebaseService.currentUser;
      if (user == null) {
        setState(() {
          _isUploadingProfileImage = false;
        });
        return;
      }

      // Upload to Cloudinary
      final imageUrl = await CloudinaryService().uploadImage(
        imageBytes: _profileImageBytes!,
        folder: 'profile_images',
        fileName:
            'profile_${user.uid}_${DateTime.now().millisecondsSinceEpoch}',
      );

      if (imageUrl != null) {
        // Update user document in Firestore
        await FirebaseService.firestore
            .collection(AppConstants.usersCollection)
            .doc(user.uid)
            .update({
              'profileImageUrl': imageUrl,
              'updatedAt': DateTime.now().toIso8601String(),
            });

        setState(() {
          _profileImageUrl = imageUrl;
          _profileImageBytes = null;
          _isUploadingProfileImage = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 12),
                  Text('Profile picture updated successfully!'),
                ],
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }
      } else {
        throw Exception('Failed to upload image');
      }
    } catch (e) {
      setState(() {
        _isUploadingProfileImage = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Error uploading image: ${e.toString()}')),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  // Helper methods for enhanced chat
  Widget _buildMessagesArea(
    BuildContext context,
    String currentChatId,
    String userId,
    ScrollController scrollController,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(16),
      child: StreamBuilder<QuerySnapshot>(
        stream: ChatService.getMessagesStream(currentChatId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.chat_bubble_outline,
                    size: 64,
                    color: Colors.grey[400],
                  )
                      .animate()
                      .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 600.ms)
                      .fadeIn(duration: 400.ms),
                  const SizedBox(height: 16),
                  Text(
                    'Start a conversation with admin',
                    style: TextStyle(color: Colors.grey[600], fontSize: 16),
                  )
                      .animate()
                      .fadeIn(duration: 400.ms, delay: 200.ms)
                      .slideY(begin: 0.2, end: 0, duration: 500.ms, delay: 200.ms),
                ],
              ),
            );
          }

          // Auto-scroll to bottom when new message arrives
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (scrollController.hasClients) {
              scrollController.animateTo(
                scrollController.position.maxScrollExtent,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              );
            }
          });

          return ListView.builder(
            controller: scrollController,
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final messageDoc = snapshot.data!.docs[index];
              final messageData = messageDoc.data() as Map<String, dynamic>;
              final senderRole = messageData['senderRole'] ?? 'user';
              final isUser = senderRole == 'user';
              final message = messageData['message'] ?? '';
              final senderName = messageData['senderName'] ?? '';
              final timestamp = messageData['timestamp'] as Timestamp?;
              final isRead = messageData['read'] ?? false;
              final messageType = messageData['messageType'] ?? 'text';
              final imageUrl = messageData['imageUrl'] as String?;
              final fileUrl = messageData['fileUrl'] as String?;
              final fileName = messageData['fileName'] as String?;
              final fileType = messageData['fileType'] as String?;

              return _buildMessageBubble(
                message: message,
                senderName: senderName,
                isUser: isUser,
                timestamp: timestamp,
                isRead: isRead,
                index: index,
                messageType: messageType,
                imageUrl: imageUrl,
                fileUrl: fileUrl,
                fileName: fileName,
                fileType: fileType,
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildMessageBubble({
    required String message,
    required String senderName,
    required bool isUser,
    Timestamp? timestamp,
    required bool isRead,
    required int index,
    String messageType = 'text',
    String? imageUrl,
    String? fileUrl,
    String? fileName,
    String? fileType,
  }) {
    // Responsive message width
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    final maxMessageWidth = isMobile ? screenWidth * 0.7 : 300.0;
    
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(maxWidth: maxMessageWidth),
        child: Column(
          crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: isUser
                    ? LinearGradient(
                        colors: [
                          AppTheme.primaryBlue,
                          AppTheme.primaryBlue.withOpacity(0.8),
                        ],
                      )
                    : null,
                color: isUser ? null : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isUser ? 16 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isUser)
                    Text(
                      senderName,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[600],
                      ),
                    ),
                  if (!isUser) const SizedBox(height: 4),
                  
                  // Image Message
                  if (messageType == 'image' && imageUrl != null)
                    _buildImageMessage(imageUrl, isUser)
                  // Video Message
                  else if (messageType == 'video' && fileUrl != null)
                    _buildVideoMessage(fileUrl, fileName ?? 'Video', isUser)
                  // File Message
                  else if (messageType == 'file' && fileUrl != null)
                    _buildFileMessage(fileUrl, fileName ?? 'File', fileType ?? 'file', isUser)
                  // Text Message
                  else if (message.isNotEmpty)
                    Text(
                      message,
                      style: TextStyle(
                        fontSize: 15,
                        color: isUser ? Colors.white : Colors.black87,
                        height: 1.4,
                      ),
                    ),
                  
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (timestamp != null)
                        Text(
                          _formatTime(timestamp.toDate()),
                          style: TextStyle(
                            fontSize: 10,
                            color: isUser ? Colors.white70 : Colors.grey[500],
                          ),
                        ),
                      if (isUser) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.done_all,
                          size: 14,
                          color: isRead ? Colors.white : Colors.white70,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            )
                .animate()
                .fadeIn(duration: 300.ms, delay: (index * 50).ms)
                .slideX(
                  begin: isUser ? 0.2 : -0.2,
                  end: 0,
                  duration: 400.ms,
                  delay: (index * 50).ms,
                )
                .scale(
                  begin: const Offset(0.9, 0.9),
                  end: const Offset(1, 1),
                  duration: 300.ms,
                  delay: (index * 50).ms,
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageInput(
    BuildContext context,
    String currentChatId,
    String userId,
    String userName,
    TextEditingController messageController,
    ValueNotifier<bool> isSendingNotifier,
    ValueNotifier<Timer?> typingTimerNotifier,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    
    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Attachment Button
          IconButton(
            icon: Icon(
              Icons.attach_file_rounded, 
              color: AppTheme.primaryBlue,
              size: isMobile ? 20 : 24,
            ),
            padding: EdgeInsets.all(isMobile ? 8 : 12),
            constraints: BoxConstraints(
              minWidth: isMobile ? 36 : 48,
              minHeight: isMobile ? 36 : 48,
            ),
            onPressed: isSendingNotifier.value ? null : () => _showAttachmentOptions(
              context,
              currentChatId,
              userId,
              userName,
              messageController,
              isSendingNotifier,
              typingTimerNotifier,
            ),
            tooltip: 'Attach file or image',
          ),
          SizedBox(width: isMobile ? 4 : 8),
          Expanded(
            child: TextField(
              controller: messageController,
              style: TextStyle(fontSize: isMobile ? 14 : 16),
              onChanged: (value) {
                // Cancel previous timer
                typingTimerNotifier.value?.cancel();
                
                if (value.isNotEmpty) {
                  // Set typing indicator
                  ChatService.setTypingIndicator(currentChatId, userId, true);
                  
                  // Set new timer to clear typing after 2 seconds of no typing
                  typingTimerNotifier.value = Timer(const Duration(seconds: 2), () {
                    ChatService.setTypingIndicator(currentChatId, userId, false);
                  });
                } else {
                  // Clear typing immediately if input is empty
                  ChatService.setTypingIndicator(currentChatId, userId, false);
                }
              },
              decoration: InputDecoration(
                hintText: 'Type your message...',
                hintStyle: TextStyle(fontSize: isMobile ? 14 : 16),
                filled: true,
                fillColor: Colors.grey[50],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(isMobile ? 20 : 24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 16 : 20,
                  vertical: isMobile ? 10 : 12,
                ),
              ),
              maxLines: null,
              textInputAction: TextInputAction.send,
              onSubmitted: (value) async {
                if (value.isEmpty || isSendingNotifier.value) return;
                
                typingTimerNotifier.value?.cancel();
                ChatService.setTypingIndicator(currentChatId, userId, false);
                
                isSendingNotifier.value = true;
                try {
                  await ChatService.sendMessage(
                    chatId: currentChatId,
                    senderId: userId,
                    senderName: userName,
                    senderRole: 'user',
                    message: value,
                  );
                  messageController.clear();
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: ${e.toString()}')),
                    );
                  }
                } finally {
                  isSendingNotifier.value = false;
                }
              },
            ),
          ),
          const SizedBox(width: 12),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryBlue,
                  AppTheme.primaryBlue.withOpacity(0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(isMobile ? 20 : 24),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryBlue.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ValueListenableBuilder<bool>(
              valueListenable: isSendingNotifier,
              builder: (context, isSending, _) {
                return IconButton(
                  icon: isSending
                      ? SizedBox(
                          width: isMobile ? 18 : 20,
                          height: isMobile ? 18 : 20,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          Icons.send_rounded, 
                          color: Colors.white,
                          size: isMobile ? 20 : 24,
                        ),
                  padding: EdgeInsets.all(isMobile ? 8 : 12),
                  constraints: BoxConstraints(
                    minWidth: isMobile ? 36 : 48,
                    minHeight: isMobile ? 36 : 48,
                  ),
                  onPressed: isSending
                      ? null
                      : () async {
                          if (messageController.text.isEmpty) return;
                          
                          typingTimerNotifier.value?.cancel();
                          ChatService.setTypingIndicator(currentChatId, userId, false);
                          
                          isSendingNotifier.value = true;
                          try {
                            await ChatService.sendMessage(
                              chatId: currentChatId,
                              senderId: userId,
                              senderName: userName,
                              senderRole: 'user',
                              message: messageController.text,
                            );
                            messageController.clear();
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error: ${e.toString()}')),
                              );
                            }
                          } finally {
                            isSendingNotifier.value = false;
                          }
                        },
                );
              },
            ),
          )
              .animate()
              .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1), duration: 200.ms),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return SizedBox(
      width: 40,
      height: 20,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildTypingDot(0),
          const SizedBox(width: 4),
          _buildTypingDot(1),
          const SizedBox(width: 4),
          _buildTypingDot(2),
        ],
      ),
    );
  }

  Widget _buildTypingDot(int index) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: Colors.grey[400],
        shape: BoxShape.circle,
      ),
    )
        .animate(onPlay: (controller) => controller.repeat())
        .fadeIn(duration: 400.ms, delay: (index * 200).ms)
        .then()
        .fadeOut(duration: 400.ms);
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    }
  }

  void _showAttachmentOptions(
    BuildContext context,
    String currentChatId,
    String userId,
    String userName,
    TextEditingController messageController,
    ValueNotifier<bool> isSendingNotifier,
    ValueNotifier<Timer?> typingTimerNotifier,
  ) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              runSpacing: 16,
              children: [
                _buildAttachmentOption(
                  context,
                  icon: Icons.image_rounded,
                  label: 'Photo',
                  color: Colors.blue,
                  onTap: () {
                    Navigator.pop(context);
                    _pickAndSendImage(
                      context,
                      currentChatId,
                      userId,
                      userName,
                      messageController,
                      isSendingNotifier,
                      typingTimerNotifier,
                    );
                  },
                ),
                _buildAttachmentOption(
                  context,
                  icon: Icons.camera_alt_rounded,
                  label: 'Camera',
                  color: Colors.green,
                  onTap: () {
                    Navigator.pop(context);
                    _pickAndSendImageFromCamera(
                      context,
                      currentChatId,
                      userId,
                      userName,
                      messageController,
                      isSendingNotifier,
                      typingTimerNotifier,
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentOption(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndSendImage(
    BuildContext context,
    String currentChatId,
    String userId,
    String userName,
    TextEditingController messageController,
    ValueNotifier<bool> isSendingNotifier,
    ValueNotifier<Timer?> typingTimerNotifier,
  ) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (image == null) return;

      await _uploadAndSendImage(
        context,
        File(image.path),
        currentChatId,
        userId,
        userName,
        messageController,
        isSendingNotifier,
        typingTimerNotifier,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _pickAndSendImageFromCamera(
    BuildContext context,
    String currentChatId,
    String userId,
    String userName,
    TextEditingController messageController,
    ValueNotifier<bool> isSendingNotifier,
    ValueNotifier<Timer?> typingTimerNotifier,
  ) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );

      if (image == null) return;

      await _uploadAndSendImage(
        context,
        File(image.path),
        currentChatId,
        userId,
        userName,
        messageController,
        isSendingNotifier,
        typingTimerNotifier,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error taking photo: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _uploadAndSendImage(
    BuildContext context,
    File imageFile,
    String currentChatId,
    String userId,
    String userName,
    TextEditingController messageController,
    ValueNotifier<bool> isSendingNotifier,
    ValueNotifier<Timer?> typingTimerNotifier,
  ) async {
    typingTimerNotifier.value?.cancel();
    ChatService.setTypingIndicator(currentChatId, userId, false);
    isSendingNotifier.value = true;

    try {
      // Show uploading indicator
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Text('Uploading image...'),
              ],
            ),
            duration: Duration(seconds: 2),
          ),
        );
      }

      // Upload image to Cloudinary
      final imageBytes = await imageFile.readAsBytes();
      final imageUrl = await CloudinaryService().uploadImage(
        imageBytes: imageBytes,
        folder: 'chat_images',
        fileName: 'chat_${userId}_${DateTime.now().millisecondsSinceEpoch}',
      );

      if (imageUrl == null) {
        throw Exception('Failed to upload image');
      }

      // Send message with image
      await ChatService.sendMessage(
        chatId: currentChatId,
        senderId: userId,
        senderName: userName,
        senderRole: 'user',
        message: '',
        imageUrl: imageUrl,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error uploading image: ${e.toString()}')),
        );
      }
    } finally {
      isSendingNotifier.value = false;
    }
  }

  Future<void> _pickAndSendVideo(
    BuildContext context,
    String currentChatId,
    String userId,
    String userName,
    TextEditingController messageController,
    ValueNotifier<bool> isSendingNotifier,
    ValueNotifier<Timer?> typingTimerNotifier,
  ) async {
    try {
      final XFile? video = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
      );

      if (video == null) return;

      await _uploadAndSendVideo(
        context,
        File(video.path),
        video.name,
        currentChatId,
        userId,
        userName,
        messageController,
        isSendingNotifier,
        typingTimerNotifier,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking video: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _uploadAndSendVideo(
    BuildContext context,
    File videoFile,
    String fileName,
    String currentChatId,
    String userId,
    String userName,
    TextEditingController messageController,
    ValueNotifier<bool> isSendingNotifier,
    ValueNotifier<Timer?> typingTimerNotifier,
  ) async {
    typingTimerNotifier.value?.cancel();
    ChatService.setTypingIndicator(currentChatId, userId, false);
    isSendingNotifier.value = true;

    try {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Expanded(child: Text('Uploading video...')),
              ],
            ),
            duration: Duration(seconds: 10),
          ),
        );
      }

      final videoBytes = await videoFile.readAsBytes();
      final videoUrl = await CloudinaryService().uploadFile(
        fileBytes: videoBytes,
        folder: 'chat_videos',
        fileName: 'chat_${userId}_${DateTime.now().millisecondsSinceEpoch}',
        resourceType: 'video',
      );

      if (videoUrl == null) {
        throw Exception('Failed to upload video');
      }

      await ChatService.sendMessage(
        chatId: currentChatId,
        senderId: userId,
        senderName: userName,
        senderRole: 'user',
        message: '',
        fileUrl: videoUrl,
        fileName: fileName,
        fileType: 'video',
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error uploading video: ${e.toString()}')),
        );
      }
    } finally {
      isSendingNotifier.value = false;
    }
  }

  Future<void> _pickAndSendFile(
    BuildContext context,
    String currentChatId,
    String userId,
    String userName,
    TextEditingController messageController,
    ValueNotifier<bool> isSendingNotifier,
    ValueNotifier<Timer?> typingTimerNotifier,
  ) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );

      if (result == null) return;

      // Handle web platform differently
      if (kIsWeb || result.files.single.path == null) {
        // Web platform - use bytes
        final fileBytes = result.files.single.bytes;
        final fileName = result.files.single.name;
        final fileExtension = result.files.single.extension ?? 'file';
        
        if (fileBytes == null) return;

        await _uploadAndSendFileFromBytes(
          context,
          fileBytes,
          fileName,
          fileExtension,
          currentChatId,
          userId,
          userName,
          messageController,
          isSendingNotifier,
          typingTimerNotifier,
        );
      } else {
        // Mobile/Desktop platform - use file path
        final filePath = result.files.single.path!;
        final fileName = result.files.single.name;
        final fileExtension = result.files.single.extension ?? 'file';

        await _uploadAndSendFile(
          context,
          File(filePath),
          fileName,
          fileExtension,
          currentChatId,
          userId,
          userName,
          messageController,
          isSendingNotifier,
          typingTimerNotifier,
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking file: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _uploadAndSendFile(
    BuildContext context,
    File file,
    String fileName,
    String fileType,
    String currentChatId,
    String userId,
    String userName,
    TextEditingController messageController,
    ValueNotifier<bool> isSendingNotifier,
    ValueNotifier<Timer?> typingTimerNotifier,
  ) async {
    typingTimerNotifier.value?.cancel();
    ChatService.setTypingIndicator(currentChatId, userId, false);
    isSendingNotifier.value = true;

    try {
      // Show uploading indicator
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text('Uploading $fileName...')),
              ],
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      }

      // Upload file to Firebase Storage
      final fileUrl = await _uploadFileToStorage(file, fileName);

      // Send message with file
      await ChatService.sendMessage(
        chatId: currentChatId,
        senderId: userId,
        senderName: userName,
        senderRole: 'user',
        message: '',
        fileUrl: fileUrl,
        fileName: fileName,
        fileType: fileType,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error uploading file: ${e.toString()}')),
        );
      }
    } finally {
      isSendingNotifier.value = false;
    }
  }

  Future<void> _uploadAndSendFileFromBytes(
    BuildContext context,
    Uint8List fileBytes,
    String fileName,
    String fileType,
    String currentChatId,
    String userId,
    String userName,
    TextEditingController messageController,
    ValueNotifier<bool> isSendingNotifier,
    ValueNotifier<Timer?> typingTimerNotifier,
  ) async {
    typingTimerNotifier.value?.cancel();
    ChatService.setTypingIndicator(currentChatId, userId, false);
    isSendingNotifier.value = true;

    try {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text('Uploading $fileName...')),
              ],
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      }

      final fileUrl = await CloudinaryService().uploadFile(
        fileBytes: fileBytes,
        folder: 'chat_files',
        fileName: '${DateTime.now().millisecondsSinceEpoch}_$fileName',
        resourceType: 'raw',
      );

      if (fileUrl == null) {
        throw Exception('Failed to upload file to Cloudinary');
      }

      await ChatService.sendMessage(
        chatId: currentChatId,
        senderId: userId,
        senderName: userName,
        senderRole: 'user',
        message: '',
        fileUrl: fileUrl,
        fileName: fileName,
        fileType: fileType,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error uploading file: ${e.toString()}')),
        );
      }
    } finally {
      isSendingNotifier.value = false;
    }
  }

  Future<String> _uploadFileToStorage(File file, String fileName) async {
    try {
      // Upload file to Cloudinary instead of Firebase Storage
      final fileBytes = await file.readAsBytes();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      
      final fileUrl = await CloudinaryService().uploadFile(
        fileBytes: fileBytes,
        folder: 'chat_files',
        fileName: '${timestamp}_$fileName',
        resourceType: 'raw', // 'raw' for non-image files
      );

      if (fileUrl == null) {
        throw Exception('Failed to upload file to Cloudinary');
      }

      return fileUrl;
    } catch (e) {
      print('Error uploading file: $e');
      rethrow;
    }
  }

  Widget _buildImageMessage(String imageUrl, bool isUser) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: GestureDetector(
        onTap: () {
          _showFullScreenImage(context, imageUrl);
        },
        child: Image.network(
          imageUrl,
          width: 250,
          height: 250,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            final screenWidth = MediaQuery.of(context).size.width;
            final isMobile = screenWidth < 600;
            final imageSize = isMobile ? screenWidth * 0.6 : 250.0;
            return Container(
              width: imageSize,
              height: imageSize,
              color: Colors.grey[200],
              child: Center(
                child: CircularProgressIndicator(
                  value: loadingProgress.expectedTotalBytes != null
                      ? loadingProgress.cumulativeBytesLoaded /
                          loadingProgress.expectedTotalBytes!
                      : null,
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            final screenWidth = MediaQuery.of(context).size.width;
            final isMobile = screenWidth < 600;
            final imageSize = isMobile ? screenWidth * 0.6 : 250.0;
            return Container(
              width: imageSize,
              height: imageSize,
              color: Colors.grey[200],
              child: const Icon(Icons.error, color: Colors.red),
            );
          },
        ),
      ),
    );
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => _FullScreenImageScreen(imageUrl: imageUrl),
        fullscreenDialog: true,
      ),
    );
  }

  Widget _buildFileMessage(String fileUrl, String fileName, String fileType, bool isUser) {
    IconData fileIcon;
    Color fileColor;
    
    // Determine icon based on file type
    if (fileType.contains('pdf')) {
      fileIcon = Icons.picture_as_pdf;
      fileColor = Colors.red;
    } else if (fileType.contains('doc') || fileType.contains('docx')) {
      fileIcon = Icons.description;
      fileColor = Colors.blue;
    } else if (fileType.contains('xls') || fileType.contains('xlsx')) {
      fileIcon = Icons.table_chart;
      fileColor = Colors.green;
    } else if (fileType.contains('zip') || fileType.contains('rar')) {
      fileIcon = Icons.folder_zip;
      fileColor = Colors.orange;
    } else {
      fileIcon = Icons.insert_drive_file;
      fileColor = Colors.grey;
    }

    return GestureDetector(
      onTap: () async {
        // Open file URL - can use url_launcher here
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isUser 
              ? Colors.white.withOpacity(0.2)
              : Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isUser 
                ? Colors.white.withOpacity(0.3)
                : Colors.grey[300]!,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(fileIcon, color: isUser ? Colors.white : fileColor, size: 24),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isUser ? Colors.white : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    fileType.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      color: isUser ? Colors.white70 : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.download_rounded,
              color: isUser ? Colors.white70 : Colors.grey[600],
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoMessage(String videoUrl, String fileName, bool isUser) {
    // Responsive video size
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    final videoWidth = isMobile ? screenWidth * 0.6 : 250.0;
    
    return Container(
      width: videoWidth,
      constraints: const BoxConstraints(maxHeight: 300),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Video thumbnail or player
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: videoWidth,
              height: 200,
              color: Colors.black,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.play_circle_filled,
                    color: Colors.white,
                    size: 60,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    fileName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          // Play button overlay
          Positioned.fill(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  // TODO: Open video player
                  // Can use video_player package or open in browser
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Full Screen Image Viewer Widget
class _FullScreenImageScreen extends StatelessWidget {
  final String imageUrl;

  const _FullScreenImageScreen({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // Full screen image with zoom and pan
            Center(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                            : null,
                        color: Colors.white,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.white,
                            size: 64,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Failed to load image',
                            style: TextStyle(color: Colors.white, fontSize: 16),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            
            // Close button
            Positioned(
              top: 16,
              right: 16,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 28),
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Close',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
