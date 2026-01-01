import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../config/constants.dart';
import '../../services/firebase_service.dart';

class CitySelectionScreen extends StatefulWidget {
  const CitySelectionScreen({super.key});

  @override
  State<CitySelectionScreen> createState() => _CitySelectionScreenState();
}

class _CitySelectionScreenState extends State<CitySelectionScreen> {
  List<Map<String, dynamic>> _cities = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadCities();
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

  Future<void> _loadCities() async {
    setState(() {
      _isLoading = true;
    });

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
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading cities: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredCities {
    if (_searchQuery.isEmpty) {
      return _cities;
    }
    return _cities.where((city) {
      final name = (city['name'] ?? '').toString().toLowerCase();
      final description = (city['description'] ?? '').toString().toLowerCase();
      return name.contains(_searchQuery) || description.contains(_searchQuery);
    }).toList();
  }

  void _onCitySelected(Map<String, dynamic> city) {
    Navigator.pushNamed(
      context,
      AppRoutes.attractionList,
      arguments: {
        'cityId': city['id'],
        'cityName': city['name'] ?? 'City',
      },
    );
  }

  // Responsive helper methods
  bool _isMobile(double width) => width < 600;
  bool _isTablet(double width) => width >= 600 && width < 1024;
  bool _isDesktop(double width) => width >= 1024;

  double _getChildAspectRatio(double screenWidth) {
    if (_isMobile(screenWidth)) return 0.75; // Taller cards for mobile
    if (_isTablet(screenWidth)) return 0.78; // Slightly taller for tablet
    return 0.80; // Desktop
  }

  double _getImageHeight(double screenWidth) {
    if (_isMobile(screenWidth)) return 120;
    if (_isTablet(screenWidth)) return 140;
    return 160;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = _isMobile(screenWidth);
    final isTablet = _isTablet(screenWidth);
    final isDesktop = _isDesktop(screenWidth);
    final crossAxisCount = isTablet ? 3 : (isDesktop ? 4 : 2);

    return Scaffold(
      backgroundColor: AppTheme.veryLightBlue,
      appBar: AppBar(
        title: const Text(
          'Select City',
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
          onPressed: () => Navigator.pop(context),
        )
            .animate()
            .fadeIn(duration: 300.ms, delay: 100.ms)
            .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 400.ms, delay: 100.ms),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppTheme.primaryBlue,
              ),
            )
          : _cities.isEmpty
              ? _buildEmptyState()
              : Column(
                  children: [
                    // Search Bar
                    Padding(
                      padding: EdgeInsets.all(isMobile ? 16.0 : (isTablet ? 20.0 : 24.0)),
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
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search cities...',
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
                            suffixIcon: _searchQuery.isNotEmpty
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
                                      _searchController.clear();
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
                        .slideY(begin: -0.2, end: 0, duration: 500.ms, curve: Curves.easeOutCubic),
                    // Cities Grid
                    Expanded(
                      child: _filteredCities.isEmpty
                          ? _buildNoResultsState()
                          : Padding(
                              padding: EdgeInsets.all(isMobile ? 16.0 : (isTablet ? 20.0 : 24.0)),
                              child: GridView.builder(
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: isMobile ? 12 : 16,
                                  mainAxisSpacing: isMobile ? 12 : 16,
                                  childAspectRatio: _getChildAspectRatio(screenWidth),
                                ),
                                itemCount: _filteredCities.length,
                                itemBuilder: (context, index) {
                                  return _buildCityCard(
                                    _filteredCities[index],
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
                    ),
                  ],
                ),
    );
  }

  Widget _buildCityCard(
    Map<String, dynamic> city,
    double screenWidth,
    bool isMobile,
    bool isTablet,
    bool isDesktop,
  ) {
    final imageUrl = city['imageUrl'] ?? '';
    final name = city['name'] ?? 'Unknown City';
    final description = city['description'] ?? '';
    final imageHeight = _getImageHeight(screenWidth);

    return GestureDetector(
      onTap: () => _onCitySelected(city),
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
            BoxShadow(
              color: AppTheme.primaryBlue.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // City Image
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              child: Container(
                height: imageHeight,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.primaryBlue,
                      AppTheme.lightBlue,
                    ],
                  ),
                ),
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _buildPlaceholderIcon(imageHeight);
                        },
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          );
                        },
                      )
                    : _buildPlaceholderIcon(imageHeight),
              ),
            ),
            // City Info
            Padding(
              padding: EdgeInsets.all(isMobile ? 12.0 : (isTablet ? 14.0 : 16.0)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // City Name
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: isMobile ? 16 : (isTablet ? 18 : 20),
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: isMobile ? 6 : 8),
                  // Description
                  Text(
                    description.isNotEmpty
                        ? description
                        : 'Explore amazing places and experiences',
                    style: TextStyle(
                      fontSize: isMobile ? 12 : (isTablet ? 13 : 14),
                      color: Colors.grey[600],
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: isMobile ? 10 : 12),
                  // Explore Button
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_rounded,
                        size: isMobile ? 14 : 16,
                        color: AppTheme.primaryBlue,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Explore',
                          style: TextStyle(
                            fontSize: isMobile ? 12 : (isTablet ? 13 : 14),
                            color: AppTheme.primaryBlue,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: isMobile ? 12 : 14,
                        color: AppTheme.primaryBlue,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderIcon(double height) {
    return Container(
      color: AppTheme.primaryBlue.withOpacity(0.1),
      child: Center(
        child: Icon(
          Icons.location_city_rounded,
          size: height * 0.4,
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
                Icons.location_city,
                size: 80,
                color: AppTheme.primaryBlue.withOpacity(0.5),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'No Cities Available',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'There are no active cities to explore at the moment.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _loadCities,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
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
        ),
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 24),
            const Text(
              'No Results Found',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Try searching with different keywords.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
