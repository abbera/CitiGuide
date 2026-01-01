import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../config/constants.dart';
import '../../services/firebase_service.dart';

class AttractionListScreen extends StatefulWidget {
  const AttractionListScreen({super.key});

  @override
  State<AttractionListScreen> createState() => _AttractionListScreenState();
}

class _AttractionListScreenState extends State<AttractionListScreen> {
  List<Map<String, dynamic>> _attractions = [];
  List<Map<String, dynamic>> _cities = [];
  Set<String> _favoriteAttractionIds = {};
  bool _isLoading = true;
  String? _selectedCategory;
  String? _selectedCityId;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadCities();
    _loadFavorites();
    
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
  }

  Future<void> _loadFavorites() async {
    final user = FirebaseService.currentUser;
    if (user == null) return;

    try {
      final snapshot = await FirebaseService.firestore
          .collection(AppConstants.favoritesCollection)
          .where('userId', isEqualTo: user.uid)
          .get();

      setState(() {
        _favoriteAttractionIds = snapshot.docs
            .map((doc) => doc.data()['attractionId'] as String? ?? '')
            .where((id) => id.isNotEmpty)
            .toSet();
      });
    } catch (e) {
      // Handle error
    }
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
    // Check if category or cityId filter was passed (after context is available)
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args != null && args is Map<String, dynamic>) {
      bool shouldReload = false;
      
      final category = args['category'];
      if (category != null && category != _selectedCategory) {
        setState(() {
          _selectedCategory = category;
        });
        shouldReload = true;
      }
      
      final cityId = args['cityId'];
      if (cityId != null && cityId != _selectedCityId) {
        setState(() {
          _selectedCityId = cityId;
        });
        shouldReload = true;
      }
      
      if (shouldReload) {
        _loadAttractions();
      }
    } else if (_attractions.isEmpty) {
      // Load attractions if not already loaded
      _loadAttractions();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

  Future<void> _loadAttractions() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      // Build query based on filters
      Query query = FirebaseService.firestore
          .collection(AppConstants.attractionsCollection)
          .where('status', isEqualTo: 'active');
      
      // Apply category filter if selected
      if (_selectedCategory != null && _selectedCategory!.isNotEmpty) {
        query = query.where('category', isEqualTo: _selectedCategory);
      }
      
      // Apply city filter if selected
      if (_selectedCityId != null && _selectedCityId!.isNotEmpty) {
        query = query.where('cityId', isEqualTo: _selectedCityId);
      }
      
      final snapshot = await query.get();
      
      // Sort by createdAt on client side if needed
      final attractionsList = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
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
      
      setState(() {
        _attractions = attractionsList;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading attractions: $e');
      setState(() {
        _isLoading = false;
      });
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
        return AppTheme.accentYellow;
      case 'hotel':
        return AppTheme.primaryBlue;
      case 'event':
        return Colors.purple;
      case 'place':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  List<Map<String, dynamic>> get _filteredAttractions {
    List<Map<String, dynamic>> filtered = _attractions;
    
    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((attraction) {
        final name = (attraction['name'] ?? '').toString().toLowerCase();
        final description = (attraction['description'] ?? '').toString().toLowerCase();
        return name.contains(_searchQuery) || description.contains(_searchQuery);
      }).toList();
    }
    
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;

    // Get city name if cityId is selected
    String? cityName;
    if (_selectedCityId != null && _selectedCityId!.isNotEmpty) {
      cityName = _getCityName(_selectedCityId);
    }
    
    // Build app bar title
    String appBarTitle = 'All Attractions';
    if (cityName != null && cityName != 'Unknown City') {
      appBarTitle = cityName;
    } else if (_selectedCategory != null && _selectedCategory!.isNotEmpty) {
      appBarTitle = _selectedCategory!;
    }

    return Scaffold(
      backgroundColor: AppTheme.veryLightBlue,
      appBar: AppBar(
        title: Text(appBarTitle),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: EdgeInsets.all(isTablet ? 20.0 : 16.0),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search attractions...',
                prefixIcon: const Icon(Icons.search, color: AppTheme.primaryBlue),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.grey[50],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppTheme.primaryBlue, width: 2),
                ),
              ),
            ),
          ),
          
          // Filter Chips
          Container(
            padding: EdgeInsets.symmetric(horizontal: isTablet ? 20.0 : 16.0, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All', null, _selectedCategory == null),
                  const SizedBox(width: 8),
                  _buildFilterChip('Restaurants', 'Restaurant', _selectedCategory == 'Restaurant'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Hotels', 'Hotel', _selectedCategory == 'Hotel'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Events', 'Event', _selectedCategory == 'Event'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Places', 'Place', _selectedCategory == 'Place'),
                ],
              ),
            ),
          ),
          
          // Attractions List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredAttractions.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.place_outlined, size: 100, color: Colors.grey[400]),
                            const SizedBox(height: 20),
                            Text(
                              'No attractions found',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[700],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Try adjusting your filters',
                              style: TextStyle(
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.all(isTablet ? 20.0 : 16.0),
                        itemCount: _filteredAttractions.length,
                        itemBuilder: (context, index) {
                          return _buildAttractionCard(_filteredAttractions[index], isTablet);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String? category, bool isSelected) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedCategory = selected ? category : null;
        });
        _loadAttractions();
      },
      selectedColor: AppTheme.primaryBlue,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black87,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }

  Widget _buildAttractionCard(Map<String, dynamic> attraction, bool isTablet) {
    final name = attraction['name'] ?? 'Unknown';
    final description = attraction['description'] ?? '';
    final imageUrl = attraction['imageUrl'] ?? '';
    final rating = (attraction['rating'] ?? 0.0).toDouble();
    final reviewCount = attraction['reviewCount'] ?? 0;
    final category = attraction['category'] ?? 'Place';
    final cityId = attraction['cityId'];
    final cityName = _getCityName(cityId);
    final contactNumber = attraction['contactNumber'] ?? '';

    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(context, AppRoutes.attractionDetail, arguments: attraction);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image with Favorite Icon
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  child: imageUrl.isNotEmpty
                      ? Image.network(
                          imageUrl,
                          width: double.infinity,
                          height: isTablet ? 250 : 200,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              height: isTablet ? 250 : 200,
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
                                  size: 80,
                                  color: AppTheme.primaryBlue.withOpacity(0.5),
                                ),
                              ),
                            );
                          },
                        )
                      : Container(
                          height: isTablet ? 250 : 200,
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
                              size: 80,
                              color: AppTheme.primaryBlue.withOpacity(0.5),
                            ),
                          ),
                        ),
                ),
                // Favorite Icon
                if (FirebaseService.currentUser != null)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.all(8),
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
                        _favoriteAttractionIds.contains(attraction['id'])
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: _favoriteAttractionIds.contains(attraction['id'])
                            ? Colors.red
                            : Colors.grey[600],
                        size: 20,
                      ),
                    ),
                  ),
              ],
            ),
            
            // Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getCategoryColor(category).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _getCategoryIcon(category),
                          size: 16,
                          color: _getCategoryColor(category),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          category,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _getCategoryColor(category),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Name
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  
                  // Description
                  if (description.isNotEmpty) ...[
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[700],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 12),
                  ],
                  
                  // Location
                  Row(
                    children: [
                      Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          cityName,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  
                  // Rating and Contact
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (rating > 0)
                        Row(
                          children: [
                            RatingBarIndicator(
                              rating: rating,
                              itemBuilder: (context, index) => const Icon(
                                Icons.star,
                                color: AppTheme.accentYellow,
                              ),
                              itemCount: 5,
                              itemSize: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              rating.toStringAsFixed(1),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[700],
                              ),
                            ),
                            if (reviewCount > 0) ...[
                              const SizedBox(width: 4),
                              Text(
                                '($reviewCount)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ],
                        )
                      else
                        Row(
                          children: [
                            Icon(
                              Icons.star_border,
                              size: 14,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'No rating',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[500],
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      if (contactNumber.isNotEmpty)
                        Row(
                          children: [
                            Icon(Icons.phone, size: 16, color: Colors.grey[600]),
                            const SizedBox(width: 4),
                            Text(
                              contactNumber,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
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
}

