import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../config/constants.dart';
import '../../services/firebase_service.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _allAttractions = [];
  List<Map<String, dynamic>> _filteredAttractions = [];
  List<Map<String, dynamic>> _cities = [];
  bool _isLoading = true;
  String _selectedCategory = 'All';
  String _selectedCityId = 'All';

  @override
  void initState() {
    super.initState();
    _loadAttractions();
    _loadCities();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _filterAttractions();
  }

  Future<void> _loadAttractions() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final snapshot = await FirebaseService.firestore
          .collection(AppConstants.attractionsCollection)
          .where('status', isEqualTo: 'active')
          .get();

      final attractionsList = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      setState(() {
        _allAttractions = attractionsList;
        _filteredAttractions = attractionsList;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading attractions: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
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

  void _filterAttractions() {
    final query = _searchController.text.toLowerCase().trim();
    
    setState(() {
      _filteredAttractions = _allAttractions.where((attraction) {
        // Search by name, description, or category
        final name = (attraction['name'] ?? '').toString().toLowerCase();
        final description = (attraction['description'] ?? '').toString().toLowerCase();
        final category = (attraction['category'] ?? '').toString().toLowerCase();
        
        bool matchesSearch = query.isEmpty ||
            name.contains(query) ||
            description.contains(query) ||
            category.contains(query);
        
        // Filter by category
        bool matchesCategory = _selectedCategory == 'All' ||
            (attraction['category'] ?? '').toString() == _selectedCategory;
        
        // Filter by city
        bool matchesCity = _selectedCityId == 'All' ||
            (attraction['cityId'] ?? '').toString() == _selectedCityId;
        
        return matchesSearch && matchesCategory && matchesCity;
      }).toList();
    });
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

  // Responsive helper methods
  bool _isMobile(double width) => width < 600;
  bool _isTablet(double width) => width >= 600 && width < 1024;
  bool _isDesktop(double width) => width >= 1024;

  double _getFontSize(double width, {required double mobile, required double tablet, required double desktop}) {
    if (_isMobile(width)) return mobile;
    if (_isTablet(width)) return tablet;
    return desktop;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = _isMobile(screenWidth);
    final isTablet = _isTablet(screenWidth);
    final isDesktop = _isDesktop(screenWidth);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return PopScope(
      canPop: true,
      onPopInvoked: (didPop) {
        if (didPop) {
          // Navigation already handled
          return;
        }
        // Ensure proper navigation back
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF121212) : AppTheme.veryLightBlue,
        appBar: AppBar(
          title: const Text(
            'Search',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          )
              .animate()
              .fadeIn(duration: 300.ms)
              .slideX(begin: -0.2, end: 0, duration: 400.ms),
          backgroundColor: AppTheme.primaryBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              }
            },
          )
              .animate()
              .fadeIn(duration: 300.ms, delay: 100.ms)
              .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 400.ms, delay: 100.ms),
        ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.all(16.0),
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF1E1E1E)
                : Colors.white,
            child: Column(
              children: [
                // Search Input
                Container(
                  decoration: BoxDecoration(
                    color: isDark 
                        ? const Color(0xFF2C2C2C)
                        : AppTheme.veryLightBlue,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    autofocus: false,
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search attractions, places, events...',
                      prefixIcon: const Icon(
                        Icons.search,
                        color: AppTheme.primaryBlue,
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: isDark 
                          ? const Color(0xFF2C2C2C)
                          : AppTheme.veryLightBlue,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      // Category Filter
                      _buildFilterChip(
                        'All',
                        _selectedCategory == 'All',
                        () {
                          setState(() {
                            _selectedCategory = 'All';
                          });
                          _filterAttractions();
                        },
                      )
                          .animate()
                          .fadeIn(duration: 300.ms, delay: 100.ms)
                          .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 400.ms, delay: 100.ms),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        'Restaurants',
                        _selectedCategory == 'Restaurant',
                        () {
                          setState(() {
                            _selectedCategory = 'Restaurant';
                          });
                          _filterAttractions();
                        },
                      )
                          .animate()
                          .fadeIn(duration: 300.ms, delay: 150.ms)
                          .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 400.ms, delay: 150.ms),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        'Hotels',
                        _selectedCategory == 'Hotel',
                        () {
                          setState(() {
                            _selectedCategory = 'Hotel';
                          });
                          _filterAttractions();
                        },
                      )
                          .animate()
                          .fadeIn(duration: 300.ms, delay: 200.ms)
                          .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 400.ms, delay: 200.ms),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        'Events',
                        _selectedCategory == 'Event',
                        () {
                          setState(() {
                            _selectedCategory = 'Event';
                          });
                          _filterAttractions();
                        },
                      )
                          .animate()
                          .fadeIn(duration: 300.ms, delay: 250.ms)
                          .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 400.ms, delay: 250.ms),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        'Places',
                        _selectedCategory == 'Place',
                        () {
                          setState(() {
                            _selectedCategory = 'Place';
                          });
                          _filterAttractions();
                        },
                      )
                          .animate()
                          .fadeIn(duration: 300.ms, delay: 300.ms)
                          .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 400.ms, delay: 300.ms),
                    ],
                  ),
                ),
                // City Filter Dropdown
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? [
                              const Color(0xFF2C2C2C),
                              const Color(0xFF1E1E1E).withOpacity(0.3),
                            ]
                          : [
                              Colors.white,
                              AppTheme.veryLightBlue.withOpacity(0.3),
                            ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.primaryBlue.withOpacity(0.2),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryBlue.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedCityId,
                      isExpanded: true,
                      icon: Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.primaryBlue),
                      style: TextStyle(
                        color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black87,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      items: [
                        DropdownMenuItem<String>(
                          value: 'All',
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryBlue.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(Icons.location_city_rounded, size: 18, color: AppTheme.primaryBlue),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'All Cities',
                                style: TextStyle(
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                              ),
                    ],
                  ),
                ),
                        ..._cities.where((city) => city['id'] != null && city['id'].toString().isNotEmpty).map((city) {
                          return DropdownMenuItem<String>(
                            value: city['id'].toString(),
                    child: Row(
                      children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF2C2C2C)
                                        : Colors.grey[100],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.location_on_rounded,
                                    size: 18,
                                    color: isDark
                                        ? Colors.white70
                                        : Colors.grey[700],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  city['name'] ?? 'City',
                                  style: TextStyle(
                                    color: isDark ? Colors.white : Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                      onChanged: (String? newValue) {
                                  setState(() {
                          _selectedCityId = newValue ?? 'All';
                                  });
                                  _filterAttractions();
                                },
                              ),
                  ),
                )
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 350.ms)
                    .slideY(begin: 0.2, end: 0, duration: 500.ms, delay: 350.ms, curve: Curves.easeOutCubic),
              ],
            ),
          ),
          // Results
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.primaryBlue,
                    ),
                  )
                : _filteredAttractions.isEmpty
                    ? _buildEmptyState()
                    : Column(
                        children: [
                          // Results Count
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                            color: Theme.of(context).brightness == Brightness.dark
                                ? const Color(0xFF1E1E1E)
                                : Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.03),
                                  blurRadius: 5,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryBlue.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.search_rounded,
                                  size: 18,
                                    color: AppTheme.primaryBlue,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '${_filteredAttractions.length} ${_filteredAttractions.length == 1 ? 'result' : 'results'} found',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? Colors.white
                                        : Colors.grey[700],
                                  ),
                                ),
                              ],
                            ),
                          )
                              .animate()
                              .fadeIn(duration: 400.ms, delay: 200.ms)
                              .slideX(begin: -0.1, end: 0, duration: 500.ms, delay: 200.ms),
                          // Attractions List
                          Expanded(
                            child: GridView.builder(
                              padding: EdgeInsets.all(isTablet ? 20.0 : 16.0),
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: isTablet ? 3 : 2,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                childAspectRatio: isTablet ? 0.72 : 0.75,
                              ),
                              itemCount: _filteredAttractions.length,
                              itemBuilder: (context, index) {
                                return _buildAttractionCard(
                                  _filteredAttractions[index],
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
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isSelected, VoidCallback onTap) {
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
        backgroundColor: Colors.white,
        side: BorderSide(
          color: isSelected ? AppTheme.primaryBlue : Colors.grey[300]!,
          width: isSelected ? 1.5 : 1,
        ),
        elevation: isSelected ? 2 : 0,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black87,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          fontSize: 13,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }

  Widget _buildAttractionCard(Map<String, dynamic> attraction, double screenWidth, bool isMobile, bool isTablet, bool isDesktop) {
    final name = attraction['name'] ?? 'Unknown';
    final imageUrl = attraction['imageUrl'] ?? '';
    final rating = (attraction['rating'] ?? 0.0).toDouble();
    final category = attraction['category'] ?? 'Place';
    final cityId = attraction['cityId'];
    final cityName = _getCityName(cityId);

    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          AppRoutes.attractionDetail,
          arguments: attraction,
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF1E1E1E)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
            BoxShadow(
              color: AppTheme.primaryBlue.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                          return _buildPlaceholderImage(category, screenWidth);
                      },
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          color: Colors.grey[200],
                          child: Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                  : null,
                              color: AppTheme.primaryBlue,
                            ),
                          ),
                        );
                      },
                    )
                    : _buildPlaceholderImage(category, screenWidth),
              ),
            ),
            // Content
            Expanded(
              flex: 2,
              child: Padding(
                padding: EdgeInsets.all(isMobile ? 10 : (isTablet ? 12 : 14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  mainAxisSize: MainAxisSize.min,
                children: [
                  // Category Badge
                  Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 6 : (isTablet ? 8 : 10),
                        vertical: isMobile ? 3 : (isTablet ? 4 : 5),
                      ),
                    decoration: BoxDecoration(
                      color: _getCategoryColor(category).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _getCategoryIcon(category),
                            size: _getFontSize(screenWidth, mobile: 10, tablet: 12, desktop: 13),
                          color: _getCategoryColor(category),
                        ),
                          SizedBox(width: isMobile ? 3 : 4),
                          Flexible(
                            child: Text(
                          category,
                          style: TextStyle(
                            color: _getCategoryColor(category),
                            fontWeight: FontWeight.w600,
                                fontSize: _getFontSize(screenWidth, mobile: 9, tablet: 10, desktop: 11),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Name
                    Flexible(
                      child: Text(
                    name,
                        style: TextStyle(
                          fontSize: _getFontSize(screenWidth, mobile: 12, tablet: 14, desktop: 16),
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black87,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                    ),
                  // Location
                    Flexible(
                      child: Row(
                    children: [
                      Icon(
                        Icons.location_on,
                          size: _getFontSize(screenWidth, mobile: 10, tablet: 12, desktop: 13),
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white70
                            : Colors.grey[600],
                      ),
                        SizedBox(width: isMobile ? 1 : 2),
                      Expanded(
                        child: Text(
                          cityName,
                          style: TextStyle(
                              fontSize: _getFontSize(screenWidth, mobile: 9, tablet: 10, desktop: 11),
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
                    ),
                  // Rating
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
                              itemSize: _getFontSize(screenWidth, mobile: 10, tablet: 12, desktop: 13),
                        )
                      else
                        Icon(
                          Icons.star_border,
                              size: _getFontSize(screenWidth, mobile: 10, tablet: 12, desktop: 13),
                          color: Colors.grey[400],
                        ),
                          SizedBox(width: isMobile ? 3 : 4),
                          Flexible(
                            child: Text(
                        rating > 0 ? rating.toStringAsFixed(1) : 'No rating',
                        style: TextStyle(
                                fontSize: _getFontSize(screenWidth, mobile: 9, tablet: 11, desktop: 12),
                          fontWeight: FontWeight.w600,
                          color: rating > 0
                              ? (Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white70
                                  : Colors.grey[700])
                              : (Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white54
                                  : Colors.grey[500]),
                          fontStyle: rating > 0 ? FontStyle.normal : FontStyle.italic,
                        ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                          ),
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
    );
  }

  Widget _buildPlaceholderImage(String category, double screenWidth) {
    final isMobile = _isMobile(screenWidth);
    final isTablet = _isTablet(screenWidth);
    return Container(
      width: double.infinity,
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
          size: isMobile ? 50 : (isTablet ? 60 : 70),
          color: AppTheme.primaryBlue.withOpacity(0.5),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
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
                Icons.search_off_rounded,
                size: 80,
                color: AppTheme.primaryBlue.withOpacity(0.5),
            ),
            )
                .animate()
                .fadeIn(duration: 500.ms)
                .scale(begin: const Offset(0.5, 0.5), end: const Offset(1, 1), duration: 600.ms, curve: Curves.elasticOut),
            const SizedBox(height: 24),
            Text(
              'No Results Found',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
              ),
            )
                .animate()
                .fadeIn(duration: 400.ms, delay: 200.ms)
                .slideY(begin: 0.2, end: 0, duration: 500.ms, delay: 200.ms),
            const SizedBox(height: 12),
            Text(
              _searchController.text.isEmpty
                  ? 'Start typing to search for attractions'
                  : 'Try adjusting your search or filters',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white70
                    : Colors.grey[600],
              ),
            )
                .animate()
                .fadeIn(duration: 400.ms, delay: 300.ms)
                .slideY(begin: 0.2, end: 0, duration: 500.ms, delay: 300.ms),
            if (_searchController.text.isNotEmpty) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _selectedCategory = 'All';
                    _selectedCityId = 'All';
                  });
                  _filterAttractions();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Clear Filters'),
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
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
