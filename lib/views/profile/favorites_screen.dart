import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../config/constants.dart';
import '../../services/firebase_service.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<Map<String, dynamic>> _favorites = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    setState(() {
      _isLoading = true;
    });

    final user = FirebaseService.currentUser;
    if (user == null) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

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

      // Get attraction IDs
      final attractionIds = sortedFavorites
          .map((doc) => doc.data()['attractionId'] as String? ?? '')
          .where((id) => id.isNotEmpty)
          .toList();

      if (attractionIds.isEmpty) {
        setState(() {
          _favorites = [];
          _isLoading = false;
        });
        return;
      }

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
              // Store favorite document ID for removal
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
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading favorites: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _removeFavorite(String favoriteId, String attractionName) async {
    try {
      await FirebaseService.firestore
          .collection(AppConstants.favoritesCollection)
          .doc(favoriteId)
          .delete();

      // Reload favorites
      _loadFavorites();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('$attractionName removed from favorites')),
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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error removing favorite: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showRemoveFavoriteDialog(String favoriteId, String attractionName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Remove Favorite'),
        content: Text(
          'Are you sure you want to remove "$attractionName" from your favorites?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _removeFavorite(favoriteId, attractionName);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredFavorites {
    if (_searchQuery.isEmpty) {
      return _favorites;
    }
    return _favorites.where((attraction) {
      final name = (attraction['name'] ?? '').toString().toLowerCase();
      final description = (attraction['description'] ?? '')
          .toString()
          .toLowerCase();
      final category = (attraction['category'] ?? '').toString().toLowerCase();
      return name.contains(_searchQuery) ||
          description.contains(_searchQuery) ||
          category.contains(_searchQuery);
    }).toList();
  }

  // Responsive helper methods
  bool _isMobile(double width) => width < 600;
  bool _isTablet(double width) => width >= 600 && width < 1024;
  bool _isDesktop(double width) => width >= 1024;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseService.currentUser;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = _isMobile(screenWidth);
    final isTablet = _isTablet(screenWidth);
    final isDesktop = _isDesktop(screenWidth);

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            'My Favorites',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          backgroundColor: AppTheme.primaryBlue,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: Center(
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
                    Icons.favorite_border,
                    size: 80,
                    color: AppTheme.primaryBlue.withOpacity(0.5),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Login Required',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white
                        : Colors.black87,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Please login to view your favorite attractions.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white70
                        : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF121212)
          : AppTheme.veryLightBlue,
      appBar: AppBar(
        title:
            const Text(
                  'My Favorites',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontSize: 22,
                    letterSpacing: 0.5,
                  ),
                )
                .animate()
                .fadeIn(duration: 400.ms)
                .slideX(
                  begin: -0.2,
                  end: 0,
                  duration: 500.ms,
                  curve: Curves.easeOutCubic,
                ),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.primaryBlue,
                AppTheme.primaryBlue.withOpacity(0.95),
                const Color(0xFF5B9DFF),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _loadFavorites,
                tooltip: 'Refresh',
              )
              .animate()
              .fadeIn(duration: 400.ms, delay: 100.ms)
              .scale(
                begin: const Offset(0.8, 0.8),
                end: const Offset(1, 1),
                duration: 500.ms,
                delay: 100.ms,
              ),
        ],
      ),
      body: _isLoading
          ? Center(
              child:
                  CircularProgressIndicator(
                        color: AppTheme.primaryBlue,
                        strokeWidth: 3,
                      )
                      .animate()
                      .fadeIn(duration: 300.ms)
                      .scale(
                        begin: const Offset(0.8, 0.8),
                        end: const Offset(1, 1),
                        duration: 500.ms,
                        curve: Curves.easeOut,
                      )
                      .then()
                      .shimmer(
                        delay: 500.ms,
                        duration: 1500.ms,
                        color: AppTheme.primaryBlue.withOpacity(0.3),
                      ),
            )
          : _favorites.isEmpty
          ? _buildEmptyState()
          : Column(
              children: [
                // Search Bar
                Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Builder(
                        builder: (context) {
                          final searchTheme = Theme.of(context);
                          final searchIsDark =
                              searchTheme.brightness == Brightness.dark;

                          return Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: searchIsDark
                                    ? [
                                        const Color(0xFF1E1E1E),
                                        const Color(
                                          0xFF2C2C2C,
                                        ).withOpacity(0.8),
                                      ]
                                    : [
                                        Colors.white,
                                        AppTheme.veryLightBlue.withOpacity(0.4),
                                      ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.primaryBlue.withOpacity(0.15),
                                  blurRadius: 25,
                                  offset: const Offset(0, 8),
                                  spreadRadius: 2,
                                ),
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 15,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: TextField(
                              controller: _searchController,
                              style: TextStyle(
                                color: searchIsDark
                                    ? Colors.white
                                    : Colors.black87,
                                fontSize: 15,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Search favorites...',
                                hintStyle: TextStyle(
                                  color: searchIsDark
                                      ? Colors.white54
                                      : Colors.grey[500],
                                  fontSize: 15,
                                ),
                                prefixIcon: Container(
                                  margin: const EdgeInsets.all(12),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppTheme.primaryBlue.withOpacity(0.15),
                                        AppTheme.primaryBlue.withOpacity(0.1),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.search_rounded,
                                    color: AppTheme.primaryBlue,
                                    size: 24,
                                  ),
                                ),
                                suffixIcon: _searchQuery.isNotEmpty
                                    ? IconButton(
                                        icon: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: searchIsDark
                                                ? const Color(0xFF2C2C2C)
                                                : Colors.grey[200],
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            Icons.clear_rounded,
                                            size: 18,
                                            color: searchIsDark
                                                ? Colors.white70
                                                : Colors.grey,
                                          ),
                                        ),
                                        onPressed: () {
                                          _searchController.clear();
                                        },
                                      )
                                    : null,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  borderSide: BorderSide.none,
                                ),
                                filled: true,
                                fillColor: Colors.transparent,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 20,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    )
                    .animate()
                    .fadeIn(duration: 500.ms, curve: Curves.easeOut)
                    .slideY(
                      begin: -0.3,
                      end: 0,
                      duration: 600.ms,
                      curve: Curves.easeOutCubic,
                    )
                    .scale(
                      begin: const Offset(0.95, 0.95),
                      end: const Offset(1, 1),
                      duration: 500.ms,
                      curve: Curves.easeOut,
                    )
                    .shimmer(
                      delay: 2000.ms,
                      duration: 2000.ms,
                      color: AppTheme.primaryBlue.withOpacity(0.1),
                    ),
                // Favorites Count
                Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.red.withOpacity(0.1),
                              Colors.red.withOpacity(0.05),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.red.withOpacity(0.2),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.red.withOpacity(0.2),
                                    Colors.red.withOpacity(0.15),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.favorite_rounded,
                                color: Colors.red,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Text(
                              '${_filteredFavorites.length} ${_filteredFavorites.length == 1 ? 'favorite' : 'favorites'}',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.white
                                    : Colors.grey[800],
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .animate()
                    .fadeIn(
                      duration: 500.ms,
                      delay: 150.ms,
                      curve: Curves.easeOut,
                    )
                    .slideX(
                      begin: -0.3,
                      end: 0,
                      duration: 600.ms,
                      delay: 150.ms,
                      curve: Curves.easeOutCubic,
                    )
                    .scale(
                      begin: const Offset(0.9, 0.9),
                      end: const Offset(1, 1),
                      duration: 500.ms,
                      delay: 150.ms,
                    )
                    .shimmer(
                      delay: 2500.ms,
                      duration: 2000.ms,
                      color: Colors.red.withOpacity(0.1),
                    ),
                const SizedBox(height: 12),
                // Favorites List
                Expanded(
                  child: _filteredFavorites.isEmpty
                      ? _buildNoResultsState()
                      : GridView.builder(
                          padding: EdgeInsets.all(
                            isMobile ? 16.0 : (isTablet ? 24.0 : 32.0),
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: isTablet ? 3 : 2,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                childAspectRatio: isTablet ? 0.60 : 0.58,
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
                                  duration: 600.ms,
                                  delay: (index * 100).ms,
                                  curve: Curves.easeOut,
                                )
                                .scale(
                                  begin: const Offset(0.8, 0.8),
                                  end: const Offset(1, 1),
                                  duration: 700.ms,
                                  delay: (index * 100).ms,
                                  curve: Curves.easeOutBack,
                                )
                                .slideY(
                                  begin: 0.3,
                                  end: 0,
                                  duration: 700.ms,
                                  delay: (index * 100).ms,
                                  curve: Curves.easeOutCubic,
                                )
                                .shimmer(
                                  delay: (index * 100 + 800).ms,
                                  duration: 1500.ms,
                                  color: AppTheme.primaryBlue.withOpacity(0.1),
                                );
                          },
                        ),
                ),
              ],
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
    final cardTheme = Theme.of(context);
    final cardIsDark = cardTheme.brightness == Brightness.dark;

    final name = attraction['name'] ?? 'Unknown';
    final imageUrl = attraction['imageUrl'] ?? '';
    final rating = (attraction['rating'] ?? 0.0).toDouble();
    final reviewCount = attraction['reviewCount'] ?? 0;
    final category = attraction['category'] ?? 'Place';
    final favoriteId = attraction['favoriteId'] ?? '';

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
          color: cardIsDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryBlue.withOpacity(0.15),
              blurRadius: 30,
              offset: const Offset(0, 10),
              spreadRadius: 3,
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image with Remove Button
            Expanded(
              flex: 3,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                            imageUrl,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return _buildPlaceholderImage(
                                category,
                                screenWidth,
                              );
                            },
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) {
                                return child
                                    .animate()
                                    .fadeIn(
                                      duration: 400.ms,
                                      curve: Curves.easeOut,
                                    )
                                    .scale(
                                      begin: const Offset(1.05, 1.05),
                                      end: const Offset(1, 1),
                                      duration: 500.ms,
                                      curve: Curves.easeOutCubic,
                                    );
                              }
                              return Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: cardIsDark
                                        ? [
                                            const Color(0xFF2C2C2C),
                                            const Color(0xFF1E1E1E),
                                          ]
                                        : [
                                            Colors.grey[200]!,
                                            Colors.grey[100]!,
                                          ],
                                  ),
                                ),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    value:
                                        loadingProgress.expectedTotalBytes !=
                                            null
                                        ? loadingProgress
                                                  .cumulativeBytesLoaded /
                                              loadingProgress
                                                  .expectedTotalBytes!
                                        : null,
                                    color: AppTheme.primaryBlue,
                                  ),
                                ),
                              );
                            },
                          )
                        : _buildPlaceholderImage(category, screenWidth),
                  ),
                  // Remove Favorite Button with Animation
                  Positioned(
                    top: 12,
                    right: 12,
                    child:
                        Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () {
                                  _showRemoveFavoriteDialog(favoriteId, name);
                                },
                                borderRadius: BorderRadius.circular(24),
                                child: Container(
                                  padding: EdgeInsets.all(isMobile ? 9 : 11),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: cardIsDark
                                          ? [
                                              const Color(
                                                0xFF2C2C2C,
                                              ).withOpacity(0.98),
                                              const Color(
                                                0xFF1E1E1E,
                                              ).withOpacity(0.95),
                                            ]
                                          : [
                                              Colors.white.withOpacity(0.98),
                                              Colors.white.withOpacity(0.95),
                                            ],
                                    ),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.red.withOpacity(0.3),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                        spreadRadius: 1,
                                      ),
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.1),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    Icons.favorite_rounded,
                                    color: Colors.red,
                                    size: isMobile ? 22 : 24,
                                  ),
                                ),
                              ),
                            )
                            .animate(
                              onPlay: (controller) => controller.repeat(),
                            )
                            .scale(
                              begin: const Offset(1, 1),
                              end: const Offset(1.1, 1.1),
                              duration: 2000.ms,
                              curve: Curves.easeInOut,
                            )
                            .then()
                            .scale(
                              begin: const Offset(1.1, 1.1),
                              end: const Offset(1, 1),
                              duration: 2000.ms,
                              curve: Curves.easeInOut,
                            ),
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              flex: 2,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 10 : 12,
                  vertical: isMobile ? 10 : 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    // Category Badge with Animation
                    Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isMobile ? 8 : 10,
                            vertical: isMobile ? 4 : 5,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                _getCategoryColor(category).withOpacity(0.15),
                                _getCategoryColor(category).withOpacity(0.08),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _getCategoryColor(
                                category,
                              ).withOpacity(0.3),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _getCategoryColor(
                                  category,
                                ).withOpacity(0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _getCategoryIcon(category),
                                size: isMobile ? 12 : 13,
                                color: _getCategoryColor(category),
                              ),
                              SizedBox(width: isMobile ? 4 : 5),
                              Flexible(
                                child: Text(
                                  category,
                                  style: TextStyle(
                                    color: _getCategoryColor(category),
                                    fontWeight: FontWeight.w700,
                                    fontSize: isMobile ? 10 : 11,
                                    letterSpacing: 0.3,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        )
                        .animate()
                        .fadeIn(duration: 400.ms, delay: 200.ms)
                        .scale(
                          begin: const Offset(0.8, 0.8),
                          end: const Offset(1, 1),
                          duration: 500.ms,
                          delay: 200.ms,
                        ),
                    SizedBox(height: isMobile ? 8 : 10),
                    // Name - Using Flexible to allow proper text wrapping with Animation
                    Flexible(
                      flex: 2,
                      child:
                          Text(
                                name,
                                style: TextStyle(
                                  fontSize: isMobile
                                      ? 16
                                      : (isTablet ? 17 : 19),
                                  fontWeight: FontWeight.bold,
                                  color: cardIsDark
                                      ? Colors.white
                                      : Colors.black87,
                                  height: 1.3,
                                  letterSpacing: 0.2,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              )
                              .animate()
                              .fadeIn(duration: 500.ms, delay: 300.ms)
                              .slideX(
                                begin: -0.2,
                                end: 0,
                                duration: 600.ms,
                                delay: 300.ms,
                              ),
                    ),
                    SizedBox(height: isMobile ? 8 : 10),
                    // Rating with RatingBarIndicator - Fixed layout with Animation
                    Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (rating > 0)
                              RatingBarIndicator(
                                rating: rating,
                                itemBuilder: (context, index) => const Icon(
                                  Icons.star_rounded,
                                  color: AppTheme.accentYellow,
                                ),
                                itemCount: 5,
                                itemSize: isMobile ? 13 : 15,
                              )
                            else
                              Icon(
                                Icons.star_border_rounded,
                                size: isMobile ? 13 : 15,
                                color: cardIsDark
                                    ? Colors.white54
                                    : Colors.grey[400],
                              ),
                            SizedBox(width: isMobile ? 5 : 7),
                            Flexible(
                              child: Text(
                                rating > 0
                                    ? rating.toStringAsFixed(1)
                                    : 'No rating',
                                style: TextStyle(
                                  fontSize: isMobile
                                      ? 13
                                      : (isTablet ? 14 : 15),
                                  fontWeight: FontWeight.w700,
                                  color: rating > 0
                                      ? (cardIsDark
                                            ? Colors.white70
                                            : Colors.grey[800])
                                      : (cardIsDark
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
                              SizedBox(width: isMobile ? 4 : 5),
                              Flexible(
                                child: Text(
                                  '($reviewCount)',
                                  style: TextStyle(
                                    fontSize: isMobile ? 11 : 12,
                                    color: cardIsDark
                                        ? Colors.white60
                                        : Colors.grey[600],
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        )
                        .animate()
                        .fadeIn(duration: 500.ms, delay: 400.ms)
                        .slideX(
                          begin: 0.2,
                          end: 0,
                          duration: 600.ms,
                          delay: 400.ms,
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

  Widget _buildPlaceholderImage(String category, double screenWidth) {
    final isMobile = _isMobile(screenWidth);
    final isTablet = _isTablet(screenWidth);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF2C2C2C), const Color(0xFF1E1E1E)]
              : [AppTheme.veryLightBlue, AppTheme.lightBlue],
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

  Widget _buildEmptyState() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark
                          ? [
                              AppTheme.primaryBlue.withOpacity(0.2),
                              const Color(0xFF2C2C2C),
                              const Color(0xFF1E1E1E),
                            ]
                          : [
                              AppTheme.primaryBlue.withOpacity(0.1),
                              AppTheme.lightBlue.withOpacity(0.3),
                              AppTheme.veryLightBlue,
                            ],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryBlue.withOpacity(0.2),
                        blurRadius: 40,
                        spreadRadius: 8,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.favorite_border_rounded,
                    size: 100,
                    color: AppTheme.primaryBlue,
                  ),
                )
                .animate(onPlay: (controller) => controller.repeat())
                .fadeIn(duration: 800.ms, curve: Curves.easeOut)
                .scale(
                  begin: const Offset(0.3, 0.3),
                  end: const Offset(1, 1),
                  duration: 1000.ms,
                  curve: Curves.elasticOut,
                )
                .then()
                .shimmer(
                  delay: 2000.ms,
                  duration: 2000.ms,
                  color: AppTheme.primaryBlue.withOpacity(0.3),
                )
                .then()
                .scale(
                  begin: const Offset(1, 1),
                  end: const Offset(1.05, 1.05),
                  duration: 2000.ms,
                  curve: Curves.easeInOut,
                )
                .then()
                .scale(
                  begin: const Offset(1.05, 1.05),
                  end: const Offset(1, 1),
                  duration: 2000.ms,
                  curve: Curves.easeInOut,
                ),
            const SizedBox(height: 40),
            Text(
                  'No Favorites Yet',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white
                        : Colors.black87,
                    letterSpacing: 0.5,
                  ),
                )
                .animate()
                .fadeIn(duration: 600.ms, delay: 300.ms, curve: Curves.easeOut)
                .slideY(
                  begin: 0.3,
                  end: 0,
                  duration: 700.ms,
                  delay: 300.ms,
                  curve: Curves.easeOutCubic,
                )
                .blur(
                  begin: const Offset(10, 0),
                  end: Offset.zero,
                  duration: 600.ms,
                  delay: 300.ms,
                ),
            const SizedBox(height: 16),
            Text(
                  'Start exploring attractions and add them to your favorites!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white70
                        : Colors.grey[600],
                    height: 1.6,
                  ),
                )
                .animate()
                .fadeIn(duration: 600.ms, delay: 500.ms, curve: Curves.easeOut)
                .slideY(
                  begin: 0.3,
                  end: 0,
                  duration: 700.ms,
                  delay: 500.ms,
                  curve: Curves.easeOutCubic,
                )
                .blur(
                  begin: const Offset(10, 0),
                  end: Offset.zero,
                  duration: 600.ms,
                  delay: 500.ms,
                ),
            const SizedBox(height: 48),
            ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      AppRoutes.home,
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.explore_rounded, size: 24),
                  label: const Text(
                    'Explore Attractions',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 6,
                    shadowColor: AppTheme.primaryBlue.withOpacity(0.4),
                  ),
                )
                .animate()
                .fadeIn(duration: 600.ms, delay: 700.ms, curve: Curves.easeOut)
                .scale(
                  begin: const Offset(0.8, 0.8),
                  end: const Offset(1, 1),
                  duration: 700.ms,
                  delay: 700.ms,
                  curve: Curves.elasticOut,
                )
                .shimmer(
                  delay: 1500.ms,
                  duration: 2000.ms,
                  color: Colors.white.withOpacity(0.5),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoResultsState() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark
                          ? [
                              const Color(0xFF2C2C2C),
                              const Color(0xFF1E1E1E),
                              const Color(0xFF1A1A1A),
                            ]
                          : [
                              Colors.grey[200]!,
                              Colors.grey[100]!,
                              Colors.white,
                            ],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.3),
                        blurRadius: 30,
                        spreadRadius: 5,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.search_off_rounded,
                    size: 90,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white54
                        : Colors.grey[500],
                  ),
                )
                .animate()
                .fadeIn(duration: 700.ms, curve: Curves.easeOut)
                .scale(
                  begin: const Offset(0.4, 0.4),
                  end: const Offset(1, 1),
                  duration: 800.ms,
                  curve: Curves.elasticOut,
                )
                .then()
                .shimmer(
                  delay: 1500.ms,
                  duration: 2000.ms,
                  color: Colors.grey.withOpacity(0.2),
                ),
            const SizedBox(height: 36),
            Text(
                  'No Results Found',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white
                        : Colors.black87,
                    letterSpacing: 0.5,
                  ),
                )
                .animate()
                .fadeIn(duration: 600.ms, delay: 300.ms, curve: Curves.easeOut)
                .slideY(
                  begin: 0.3,
                  end: 0,
                  duration: 700.ms,
                  delay: 300.ms,
                  curve: Curves.easeOutCubic,
                )
                .blur(
                  begin: const Offset(10, 0),
                  end: Offset.zero,
                  duration: 600.ms,
                  delay: 300.ms,
                ),
            const SizedBox(height: 16),
            Text(
                  'Try searching with different keywords.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white70
                        : Colors.grey[600],
                    height: 1.6,
                  ),
                )
                .animate()
                .fadeIn(duration: 600.ms, delay: 500.ms, curve: Curves.easeOut)
                .slideY(
                  begin: 0.3,
                  end: 0,
                  duration: 700.ms,
                  delay: 500.ms,
                  curve: Curves.easeOutCubic,
                )
                .blur(
                  begin: const Offset(10, 0),
                  end: Offset.zero,
                  duration: 600.ms,
                  delay: 500.ms,
                ),
          ],
        ),
      ),
    );
  }
}
