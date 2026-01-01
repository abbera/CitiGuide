import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/theme.dart';
import '../../config/constants.dart';
import '../../services/firebase_service.dart';

class AttractionDetailScreen extends StatefulWidget {
  const AttractionDetailScreen({super.key});

  @override
  State<AttractionDetailScreen> createState() => _AttractionDetailScreenState();
}

class _AttractionDetailScreenState extends State<AttractionDetailScreen> {
  Map<String, dynamic>? _attraction;
  bool _isLoading = true;
  bool _isFavorite = false;
  bool _isSubmittingRating = false;
  double _userRating = 0.0;
  String? _userReviewText;
  final TextEditingController _reviewController = TextEditingController();
  List<Map<String, dynamic>> _reviews = [];
  String? _userName;
  String? _userId;
  bool _hasUserRated = false;
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  bool _isMapLoading = true;
  bool _mapLoadError = false;
  // Track user's like/dislike status for each review (reviewId -> 'like'/'dislike'/null)
  Map<String, String> _reviewReactions = {};

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args != null && args is Map<String, dynamic>) {
      _attraction = args;
      _loadAttractionData();
      _checkFavoriteStatus();
      _loadReviews();
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _reviewController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final user = FirebaseService.currentUser;
    if (user != null) {
      _userId = user.uid;
      try {
        final userDoc = await FirebaseService.firestore
            .collection(AppConstants.usersCollection)
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          setState(() {
            _userName = userData['name'] ?? 'User';
          });
        }
      } catch (e) {
        // Handle error
      }
    }
  }

  Future<void> _loadAttractionData() async {
    if (_attraction == null || _attraction!['id'] == null) return;

    try {
      final doc = await FirebaseService.firestore
          .collection(AppConstants.attractionsCollection)
          .doc(_attraction!['id'])
          .get();

      if (doc.exists) {
        setState(() {
          _attraction = doc.data();
          _attraction!['id'] = doc.id;
          _isLoading = false;
        });
        _updateMapMarker();
        _checkUserRating();
        _loadReviews(); // Reload reviews after attraction data is loaded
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

  Future<void> _checkFavoriteStatus() async {
    if (_userId == null || _attraction == null || _attraction!['id'] == null) {
      return;
    }

    try {
      final favoriteDoc = await FirebaseService.firestore
          .collection(AppConstants.favoritesCollection)
          .where('userId', isEqualTo: _userId)
          .where('attractionId', isEqualTo: _attraction!['id'])
          .limit(1)
          .get();

      setState(() {
        _isFavorite = favoriteDoc.docs.isNotEmpty;
      });
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _checkUserRating() async {
    if (_userId == null || _attraction == null || _attraction!['id'] == null) {
      return;
    }

    try {
      final reviewDoc = await FirebaseService.firestore
          .collection(AppConstants.reviewsCollection)
          .where('userId', isEqualTo: _userId)
          .where('attractionId', isEqualTo: _attraction!['id'])
          .limit(1)
          .get();

      if (reviewDoc.docs.isNotEmpty) {
        final reviewData = reviewDoc.docs.first.data();
        setState(() {
          _hasUserRated = true;
          _userRating = (reviewData['rating'] ?? 0.0).toDouble();
          _userReviewText = reviewData['reviewText'] ?? '';
          if (_userReviewText != null && _userReviewText!.isNotEmpty) {
            _reviewController.text = _userReviewText!;
          }
        });
      }
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _loadReviewReactions() async {
    if (_userId == null || _reviews.isEmpty) return;

    try {
      final reviewIds = _reviews.map((r) => r['id'] as String).whereType<String>().toList();
      if (reviewIds.isEmpty) return;

      for (final reviewId in reviewIds) {
        try {
          final reviewDoc = await FirebaseService.firestore
              .collection(AppConstants.reviewsCollection)
              .doc(reviewId)
              .get();

          if (reviewDoc.exists) {
            final data = reviewDoc.data()!;
            final likedBy = List<String>.from(data['likedBy'] ?? []);
            final dislikedBy = List<String>.from(data['dislikedBy'] ?? []);

            if (likedBy.contains(_userId)) {
              _reviewReactions[reviewId] = 'like';
            } else if (dislikedBy.contains(_userId)) {
              _reviewReactions[reviewId] = 'dislike';
            } else {
              _reviewReactions[reviewId] = '';
            }
          }
        } catch (e) {
          // Continue if error fetching reaction
        }
      }
      if (mounted) setState(() {});
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _loadReviews() async {
    if (_attraction == null || _attraction!['id'] == null) return;

    final attractionId = _attraction!['id'];

    try {
      // First, try to get all reviews for this attraction
      final snapshot = await FirebaseService.firestore
          .collection(AppConstants.reviewsCollection)
          .where('attractionId', isEqualTo: attractionId)
          .get();

      // Filter reviews manually to handle cases where approved/blocked fields might be missing
      final allReviews = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      // Fetch user profile images for reviews that don't have them (in parallel)
      final reviewsNeedingProfileImages = allReviews
          .where(
            (review) =>
                (review['userProfileImageUrl'] == null ||
                    review['userProfileImageUrl'].toString().isEmpty) &&
                review['userId'] != null,
          )
          .toList();

      if (reviewsNeedingProfileImages.isNotEmpty) {
        final profileImageFutures = reviewsNeedingProfileImages.map((
          review,
        ) async {
          try {
            final userDoc = await FirebaseService.firestore
                .collection(AppConstants.usersCollection)
                .doc(review['userId'])
                .get();
            if (userDoc.exists) {
              review['userProfileImageUrl'] =
                  userDoc.data()?['profileImageUrl'] ?? '';
            }
          } catch (e) {
            // Continue if error fetching profile image
          }
        }).toList();

        await Future.wait(profileImageFutures);
      }

      // Filter: Show all reviews that are NOT blocked
      // If approved field is missing or null, show the review (backward compatibility)
      final filteredReviews = allReviews.where((review) {
        final blocked = review['blocked'] ?? false;
        // Show all reviews that are not blocked
        return blocked != true;
      }).toList();

      // Sort by createdAt manually (newest first)
      filteredReviews.sort((a, b) {
        final aDate = a['createdAt'] ?? '';
        final bDate = b['createdAt'] ?? '';
        if (aDate is String && bDate is String) {
          try {
            return DateTime.parse(bDate).compareTo(DateTime.parse(aDate));
          } catch (e) {
            return 0;
          }
        }
        return 0;
      });

      setState(() {
        _reviews = filteredReviews.take(50).toList(); // Limit to 50 reviews
      });
      
      // Load user's reactions to reviews
      _loadReviewReactions();
    } catch (e) {
      // If query fails, try simpler approach
      try {
        final snapshot = await FirebaseService.firestore
            .collection(AppConstants.reviewsCollection)
            .where('attractionId', isEqualTo: attractionId)
            .get();

        final allReviews = snapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return data;
        }).toList();

        // Filter and sort
        final filteredReviews = allReviews.where((review) {
          final blocked = review['blocked'] ?? false;
          // Show all reviews that are not blocked
          return blocked != true;
        }).toList();

        filteredReviews.sort((a, b) {
          final aDate = a['createdAt'] ?? '';
          final bDate = b['createdAt'] ?? '';
          if (aDate is String && bDate is String) {
            try {
              return DateTime.parse(bDate).compareTo(DateTime.parse(aDate));
            } catch (e) {
              return 0;
            }
          }
          return 0;
        });

        setState(() {
          _reviews = filteredReviews.take(50).toList();
        });
      } catch (e2) {
        // If still fails, show all reviews without filtering
        try {
          final snapshot = await FirebaseService.firestore
              .collection(AppConstants.reviewsCollection)
              .where('attractionId', isEqualTo: attractionId)
              .get();

          final allReviews = snapshot.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return data;
          }).toList();

          allReviews.sort((a, b) {
            final aDate = a['createdAt'] ?? '';
            final bDate = b['createdAt'] ?? '';
            if (aDate is String && bDate is String) {
              try {
                return DateTime.parse(bDate).compareTo(DateTime.parse(aDate));
              } catch (e) {
                return 0;
              }
            }
            return 0;
          });

          setState(() {
            _reviews = allReviews.take(50).toList();
          });
        } catch (e3) {
          // Last resort: set empty list
          setState(() {
            _reviews = [];
          });
        }
      }
    }
  }

  Future<void> _toggleFavorite() async {
    if (_userId == null || _attraction == null || _attraction!['id'] == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please login to add favorites'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    try {
      if (_isFavorite) {
        // Remove from favorites
        final favoriteDoc = await FirebaseService.firestore
            .collection(AppConstants.favoritesCollection)
            .where('userId', isEqualTo: _userId)
            .where('attractionId', isEqualTo: _attraction!['id'])
            .limit(1)
            .get();

        if (favoriteDoc.docs.isNotEmpty) {
          await FirebaseService.firestore
              .collection(AppConstants.favoritesCollection)
              .doc(favoriteDoc.docs.first.id)
              .delete();
        }
      } else {
        // Add to favorites
        await FirebaseService.firestore
            .collection(AppConstants.favoritesCollection)
            .add({
              'userId': _userId,
              'userName': _userName ?? 'User',
              'attractionId': _attraction!['id'],
              'attractionName': _attraction!['name'] ?? '',
              'createdAt': DateTime.now().toIso8601String(),
            });
      }

      setState(() {
        _isFavorite = !_isFavorite;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  _isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: Colors.white,
                ),
                const SizedBox(width: 12),
                Text(
                  _isFavorite
                      ? 'Added to favorites!'
                      : 'Removed from favorites!',
                ),
              ],
            ),
            backgroundColor: _isFavorite ? Colors.red : Colors.grey,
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
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _submitRating() async {
    if (_userId == null || _attraction == null || _attraction!['id'] == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please login to rate'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    if (_userRating == 0.0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a rating'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    setState(() {
      _isSubmittingRating = true;
    });

    try {
      // Check if user already rated
      final existingReview = await FirebaseService.firestore
          .collection(AppConstants.reviewsCollection)
          .where('userId', isEqualTo: _userId)
          .where('attractionId', isEqualTo: _attraction!['id'])
          .limit(1)
          .get();

      // Get user profile image URL
      String? userProfileImageUrl;
      try {
        final userDoc = await FirebaseService.firestore
            .collection(AppConstants.usersCollection)
            .doc(_userId)
            .get();
        if (userDoc.exists) {
          userProfileImageUrl = userDoc.data()?['profileImageUrl'] ?? '';
        }
      } catch (e) {
        // If error, continue without profile image
      }

      final reviewData = {
        'userId': _userId,
        'userName': _userName ?? 'User',
        'userProfileImageUrl': userProfileImageUrl ?? '',
        'attractionId': _attraction!['id'],
        'attractionName': _attraction!['name'] ?? '',
        'rating': _userRating,
        'reviewText': _reviewController.text.trim(),
        'approved': false, // Admin approval required
        'blocked': false,
        'likedBy': <String>[],
        'dislikedBy': <String>[],
        'createdAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      };

      if (existingReview.docs.isNotEmpty) {
        // Update existing review
        await FirebaseService.firestore
            .collection(AppConstants.reviewsCollection)
            .doc(existingReview.docs.first.id)
            .update(reviewData);
      } else {
        // Create new review
        await FirebaseService.firestore
            .collection(AppConstants.reviewsCollection)
            .add(reviewData);
      }

      // Update attraction's average rating
      await _updateAttractionRating();

      setState(() {
        _hasUserRated = true;
        _isSubmittingRating = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('Rating submitted successfully!'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
          ),
        );
      }

      _loadReviews();
    } catch (e) {
      setState(() {
        _isSubmittingRating = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _updateAttractionRating() async {
    if (_attraction == null || _attraction!['id'] == null) return;

    try {
      // Get all reviews for this attraction (approved + pending, but not blocked)
      final reviewsSnapshot = await FirebaseService.firestore
          .collection(AppConstants.reviewsCollection)
          .where('attractionId', isEqualTo: _attraction!['id'])
          .where('blocked', isEqualTo: false)
          .get();

      if (reviewsSnapshot.docs.isEmpty) {
        // If no reviews, set default values
        await FirebaseService.firestore
            .collection(AppConstants.attractionsCollection)
            .doc(_attraction!['id'])
            .update({
              'rating': 0.0,
              'reviewCount': 0,
              'updatedAt': DateTime.now().toIso8601String(),
            });
        return;
      }

      double totalRating = 0.0;
      int approvedCount = 0;

      for (var doc in reviewsSnapshot.docs) {
        final reviewData = doc.data();
        final isApproved = reviewData['approved'] ?? false;
        final rating = (reviewData['rating'] ?? 0.0).toDouble();

        // Count all reviews for total average (including pending)
        totalRating += rating;

        // Count only approved for review count
        if (isApproved) {
          approvedCount++;
        }
      }

      // Calculate average from all reviews (approved + pending)
      final averageRating = totalRating / reviewsSnapshot.docs.length;

      // Update attraction with average rating and approved review count
      await FirebaseService.firestore
          .collection(AppConstants.attractionsCollection)
          .doc(_attraction!['id'])
          .update({
            'rating': averageRating,
            'reviewCount': approvedCount,
            'updatedAt': DateTime.now().toIso8601String(),
          });

      // Update local state to reflect new rating
      setState(() {
        _attraction!['rating'] = averageRating;
        _attraction!['reviewCount'] = approvedCount;
      });
    } catch (e) {
      // Handle error
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: AppTheme.primaryBlue,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryBlue),
        ),
      );
    }

    if (_attraction == null) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: AppTheme.primaryBlue,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: Text('Attraction not found')),
      );
    }

    final imageUrl = _attraction!['imageUrl'] ?? '';
    final name = _attraction!['name'] ?? 'Unknown';
    final description = _attraction!['description'] ?? '';
    final category = _attraction!['category'] ?? 'Place';
    final rating = (_attraction!['rating'] ?? 0.0).toDouble();
    final reviewCount = _attraction!['reviewCount'] ?? 0;
    final contactNumber = _attraction!['contactNumber'] ?? '';
    final website = _attraction!['website'] ?? '';
    final openingHours = _attraction!['openingHours'] ?? '';
    final latitude = (_attraction!['latitude'] ?? 0.0).toDouble();
    final longitude = (_attraction!['longitude'] ?? 0.0).toDouble();
    final hasLocation = latitude != 0.0 && longitude != 0.0;

    return Scaffold(
      backgroundColor: AppTheme.veryLightBlue,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            floating: false,
            pinned: true,
            backgroundColor: AppTheme.primaryBlue,
            flexibleSpace: FlexibleSpaceBar(
              background: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return _buildPlaceholderImage();
                      },
                    )
                  : _buildPlaceholderImage(),
            ),
            actions: [
              IconButton(
                icon: Icon(
                  _isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: _isFavorite ? Colors.red : Colors.white,
                ),
                onPressed: _toggleFavorite,
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category Badge
                  _buildCategoryBadge(category),
                  const SizedBox(height: 16),
                  // Name
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Rating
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
                          itemSize: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          rating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (reviewCount > 0) ...[
                          const SizedBox(width: 4),
                          Text(
                            '($reviewCount ${reviewCount == 1 ? 'review' : 'reviews'})',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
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
                          color: Colors.grey[400],
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'No rating yet',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 24),
                  // User Rating Section
                  if (_userId != null) _buildRatingSection(),
                  const SizedBox(height: 24),
                  // Description
                  _buildSectionTitle('Description'),
                  const SizedBox(height: 12),
                  Text(
                    description.isNotEmpty
                        ? description
                        : 'No description available.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[700],
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Contact Info
                  if (contactNumber.isNotEmpty) ...[
                    _buildSectionTitle('Contact'),
                    const SizedBox(height: 12),
                    _buildInfoRow(Icons.phone, contactNumber),
                    const SizedBox(height: 24),
                  ],
                  // Website
                  if (website.isNotEmpty) ...[
                    _buildSectionTitle('Website'),
                    const SizedBox(height: 12),
                    _buildInfoRow(Icons.language, website),
                    const SizedBox(height: 24),
                  ],
                  // Opening Hours
                  if (openingHours.isNotEmpty) ...[
                    _buildSectionTitle('Opening Hours'),
                    const SizedBox(height: 12),
                    _buildInfoRow(Icons.access_time, openingHours),
                    const SizedBox(height: 24),
                  ],
                  // Location Map
                  if (hasLocation) ...[
                    _buildSectionTitle('Location'),
                    const SizedBox(height: 12),
                    _buildLocationMap(latitude, longitude, name),
                    const SizedBox(height: 12),
                    _buildOpenInGoogleMapsButton(latitude, longitude, name),
                    const SizedBox(height: 24),
                  ],
                  // Reviews Section
                  _buildSectionTitle('Reviews'),
                  const SizedBox(height: 12),
                  if (_reviews.isEmpty)
                    _buildEmptyReviewsState()
                  else
                    ..._reviews.map((review) => _buildReviewCard(review)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderImage() {
    return Container(
      color: AppTheme.primaryBlue.withOpacity(0.1),
      child: Center(
        child: Icon(
          Icons.image,
          size: 80,
          color: AppTheme.primaryBlue.withOpacity(0.5),
        ),
      ),
    );
  }

  Widget _buildCategoryBadge(String category) {
    Color categoryColor;
    switch (category.toLowerCase()) {
      case 'restaurant':
        categoryColor = Colors.orange;
        break;
      case 'hotel':
        categoryColor = Colors.blue;
        break;
      case 'event':
        categoryColor = Colors.purple;
        break;
      default:
        categoryColor = Colors.green;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: categoryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: categoryColor.withOpacity(0.3)),
      ),
      child: Text(
        category,
        style: TextStyle(
          color: categoryColor,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildRatingSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _hasUserRated ? 'Your Rating' : 'Rate this attraction',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          RatingBar.builder(
            initialRating: _userRating,
            minRating: 1,
            direction: Axis.horizontal,
            allowHalfRating: true,
            itemCount: 5,
            itemSize: 40,
            itemPadding: const EdgeInsets.symmetric(horizontal: 4.0),
            itemBuilder: (context, _) =>
                const Icon(Icons.star, color: AppTheme.accentYellow),
            onRatingUpdate: (rating) {
              setState(() {
                _userRating = rating;
              });
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _reviewController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Write a review (optional)',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Colors.grey[50],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSubmittingRating ? null : _submitRating,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isSubmittingRating
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_hasUserRated ? 'Update Rating' : 'Submit Rating'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.primaryBlue, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 16, color: Colors.black87),
          ),
        ),
      ],
    );
  }

  Future<void> _handleLikeReview(String reviewId, String reviewUserId) async {
    if (_userId == null || _userId == reviewUserId) return; // Can't like own review

    try {
      final reviewRef = FirebaseService.firestore
          .collection(AppConstants.reviewsCollection)
          .doc(reviewId);

      final reviewDoc = await reviewRef.get();
      if (!reviewDoc.exists) return;

      final data = reviewDoc.data()!;
      final likedBy = List<String>.from(data['likedBy'] ?? []);
      final dislikedBy = List<String>.from(data['dislikedBy'] ?? []);

      final currentReaction = _reviewReactions[reviewId] ?? '';

      if (currentReaction == 'like') {
        // Remove like
        likedBy.remove(_userId);
        _reviewReactions[reviewId] = '';
      } else {
        // Add like, remove dislike if exists
        if (!likedBy.contains(_userId!)) {
          likedBy.add(_userId!);
        }
        dislikedBy.remove(_userId);
        _reviewReactions[reviewId] = 'like';
      }

      await reviewRef.update({
        'likedBy': likedBy,
        'dislikedBy': dislikedBy,
      });

      // Update local review data
      final reviewIndex = _reviews.indexWhere((r) => r['id'] == reviewId);
      if (reviewIndex != -1) {
        _reviews[reviewIndex]['likedBy'] = likedBy;
        _reviews[reviewIndex]['dislikedBy'] = dislikedBy;
      }

      if (mounted) setState(() {});
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _handleDislikeReview(String reviewId, String reviewUserId) async {
    if (_userId == null || _userId == reviewUserId) return; // Can't dislike own review

    try {
      final reviewRef = FirebaseService.firestore
          .collection(AppConstants.reviewsCollection)
          .doc(reviewId);

      final reviewDoc = await reviewRef.get();
      if (!reviewDoc.exists) return;

      final data = reviewDoc.data()!;
      final likedBy = List<String>.from(data['likedBy'] ?? []);
      final dislikedBy = List<String>.from(data['dislikedBy'] ?? []);

      final currentReaction = _reviewReactions[reviewId] ?? '';

      if (currentReaction == 'dislike') {
        // Remove dislike
        dislikedBy.remove(_userId);
        _reviewReactions[reviewId] = '';
      } else {
        // Add dislike, remove like if exists
        if (!dislikedBy.contains(_userId!)) {
          dislikedBy.add(_userId!);
        }
        likedBy.remove(_userId);
        _reviewReactions[reviewId] = 'dislike';
      }

      await reviewRef.update({
        'likedBy': likedBy,
        'dislikedBy': dislikedBy,
      });

      // Update local review data
      final reviewIndex = _reviews.indexWhere((r) => r['id'] == reviewId);
      if (reviewIndex != -1) {
        _reviews[reviewIndex]['likedBy'] = likedBy;
        _reviews[reviewIndex]['dislikedBy'] = dislikedBy;
      }

      if (mounted) setState(() {});
    } catch (e) {
      // Handle error
    }
  }

  Widget _buildReviewCard(Map<String, dynamic> review) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final reviewId = review['id'] ?? '';
    final userName = review['userName'] ?? 'Anonymous';
    final reviewUserId = review['userId'] ?? '';
    final rating = (review['rating'] ?? 0.0).toDouble();
    final reviewText = review['reviewText'] ?? '';
    final createdAt = review['createdAt'] ?? '';
    final likedBy = List<String>.from(review['likedBy'] ?? []);
    final dislikedBy = List<String>.from(review['dislikedBy'] ?? []);
    final likeCount = likedBy.length;
    final dislikeCount = dislikedBy.length;
    final currentReaction = _reviewReactions[reviewId] ?? '';
    final canInteract = _userId != null && _userId != reviewUserId && _userId!.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppTheme.primaryBlue,
                backgroundImage:
                    (review['userProfileImageUrl'] != null &&
                        review['userProfileImageUrl'].toString().isNotEmpty)
                    ? NetworkImage(review['userProfileImageUrl'].toString())
                    : null,
                child:
                    (review['userProfileImageUrl'] == null ||
                        review['userProfileImageUrl'].toString().isEmpty)
                    ? Text(
                        userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                        style: const TextStyle(color: Colors.white),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    RatingBarIndicator(
                      rating: rating,
                      itemBuilder: (context, index) =>
                          const Icon(Icons.star, color: AppTheme.accentYellow),
                      itemCount: 5,
                      itemSize: 14,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (reviewText.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              reviewText,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white70 : Colors.grey[700],
                height: 1.5,
              ),
            ),
          ],
          if (createdAt.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _formatDate(createdAt),
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white54 : Colors.grey[500],
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          // Like/Dislike buttons
          if (canInteract || likeCount > 0 || dislikeCount > 0) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                // Like button
                InkWell(
                  onTap: canInteract ? () => _handleLikeReview(reviewId, reviewUserId) : null,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: currentReaction == 'like'
                          ? Colors.green.withValues(alpha: 0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: currentReaction == 'like'
                            ? Colors.green
                            : (isDark ? Colors.grey[700]! : Colors.grey[300]!),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.thumb_up,
                          size: 16,
                          color: currentReaction == 'like'
                              ? Colors.green
                              : (isDark ? Colors.grey[400] : Colors.grey[600]),
                        ),
                        if (likeCount > 0) ...[
                          const SizedBox(width: 6),
                          Text(
                            likeCount.toString(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: currentReaction == 'like'
                                  ? Colors.green
                                  : (isDark ? Colors.grey[400] : Colors.grey[600]),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Dislike button
                InkWell(
                  onTap: canInteract ? () => _handleDislikeReview(reviewId, reviewUserId) : null,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: currentReaction == 'dislike'
                          ? Colors.red.withValues(alpha: 0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: currentReaction == 'dislike'
                            ? Colors.red
                            : (isDark ? Colors.grey[700]! : Colors.grey[300]!),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.thumb_down,
                          size: 16,
                          color: currentReaction == 'dislike'
                              ? Colors.red
                              : (isDark ? Colors.grey[400] : Colors.grey[600]),
                        ),
                        if (dislikeCount > 0) ...[
                          const SizedBox(width: 6),
                          Text(
                            dislikeCount.toString(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: currentReaction == 'dislike'
                                  ? Colors.red
                                  : (isDark ? Colors.grey[400] : Colors.grey[600]),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays == 0) {
        if (difference.inHours == 0) {
          if (difference.inMinutes == 0) {
            return 'Just now';
          }
          return '${difference.inMinutes} ${difference.inMinutes == 1 ? 'minute' : 'minutes'} ago';
        }
        return '${difference.inHours} ${difference.inHours == 1 ? 'hour' : 'hours'} ago';
      } else if (difference.inDays < 7) {
        return '${difference.inDays} ${difference.inDays == 1 ? 'day' : 'days'} ago';
      } else if (difference.inDays < 30) {
        final weeks = (difference.inDays / 7).floor();
        return '$weeks ${weeks == 1 ? 'week' : 'weeks'} ago';
      } else if (difference.inDays < 365) {
        final months = (difference.inDays / 30).floor();
        return '$months ${months == 1 ? 'month' : 'months'} ago';
      } else {
        final years = (difference.inDays / 365).floor();
        return '$years ${years == 1 ? 'year' : 'years'} ago';
      }
    } catch (e) {
      return '';
    }
  }

  Widget _buildEmptyReviewsState() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            Icons.reviews_outlined,
            size: 60,
            color: isDark ? Colors.white54 : Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No reviews yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Be the first to review this attraction!',
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white70 : Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _updateMapMarker() {
    if (_attraction == null) return;

    final latitude = (_attraction!['latitude'] ?? 0.0).toDouble();
    final longitude = (_attraction!['longitude'] ?? 0.0).toDouble();

    if (latitude != 0.0 && longitude != 0.0) {
      final location = LatLng(latitude, longitude);

      setState(() {
        _markers.clear();
        _markers.add(
          Marker(
            markerId: const MarkerId('attraction_location'),
            position: location,
            infoWindow: InfoWindow(title: _attraction!['name'] ?? 'Location'),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueRed,
            ),
          ),
        );
      });

      // Move camera to location
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(location, 15.0));
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    setState(() {
      _isMapLoading = false;
      _mapLoadError = false;
    });
    _updateMapMarker();
  }

  Widget _buildLocationMap(double latitude, double longitude, String name) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final location = LatLng(latitude, longitude);

    return Container(
      height: 250,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            if (!_mapLoadError)
              GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: location,
                  zoom: 15.0,
                ),
                markers: _markers.isEmpty
                    ? {
                        Marker(
                          markerId: const MarkerId('attraction_location'),
                          position: location,
                          infoWindow: InfoWindow(title: name),
                          icon: BitmapDescriptor.defaultMarkerWithHue(
                            BitmapDescriptor.hueRed,
                          ),
                        ),
                      }
                    : _markers,
                onMapCreated: _onMapCreated,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: true,
                mapType: MapType.normal,
                compassEnabled: true,
                liteModeEnabled: false,
              )
            else
              Container(
                color: Colors.grey[100],
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.map_outlined,
                        size: 48,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Map Not Available',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[700],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'Please configure Google Maps API Key in AndroidManifest.xml',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_isMapLoading && !_mapLoadError)
              Container(
                color: Colors.white.withValues(alpha: 0.8),
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOpenInGoogleMapsButton(
    double latitude,
    double longitude,
    String name,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: () => _openInGoogleMaps(latitude, longitude, name),
        icon: const Icon(Icons.open_in_new, size: 20),
        label: const Text('Open in Google Maps'),
        style: ElevatedButton.styleFrom(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          foregroundColor: isDark ? Colors.white : AppTheme.primaryBlue,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: isDark
                  ? Colors.white24
                  : AppTheme.primaryBlue.withOpacity(0.3),
              width: 1,
            ),
          ),
          elevation: 0,
        ),
      ),
    );
  }

  Future<void> _openInGoogleMaps(
    double latitude,
    double longitude,
    String name,
  ) async {
    // Create Google Maps URL
    final url = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude&query_place_id=${Uri.encodeComponent(name)}',
    );

    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not open Google Maps'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
