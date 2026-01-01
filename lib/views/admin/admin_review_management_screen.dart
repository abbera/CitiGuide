import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../services/firebase_service.dart';
import '../../config/constants.dart';
import '../../widgets/admin_bottom_app_bar.dart';

class AdminReviewManagementScreen extends StatefulWidget {
  const AdminReviewManagementScreen({super.key});

  @override
  State<AdminReviewManagementScreen> createState() => _AdminReviewManagementScreenState();
}

class _AdminReviewManagementScreenState extends State<AdminReviewManagementScreen> {
  bool _isLoading = false;
  List<Map<String, dynamic>> _reviews = [];
  List<Map<String, dynamic>> _filteredReviews = [];
  String _filter = 'all'; // all, pending, approved, blocked
  String _ratingFilter = 'all'; // all, 5, 4, 3, 2, 1
  String _sortBy = 'newest'; // newest, oldest, highest, lowest
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadReviews();
    _searchController.addListener(_filterReviews);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterReviews() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredReviews = _reviews.where((review) {
        // Search by username
        final username = (review['userName'] ?? 'Anonymous').toString().toLowerCase();
        final reviewText = (review['reviewText'] ?? '').toString().toLowerCase();
        final matchesSearch = query.isEmpty || username.contains(query) || reviewText.contains(query);
        
        // Filter by rating
        final rating = review['rating'] ?? 0.0;
        final matchesRating = _ratingFilter == 'all' || 
            (_ratingFilter == '5' && rating == 5.0) ||
            (_ratingFilter == '4' && rating >= 4.0 && rating < 5.0) ||
            (_ratingFilter == '3' && rating >= 3.0 && rating < 4.0) ||
            (_ratingFilter == '2' && rating >= 2.0 && rating < 3.0) ||
            (_ratingFilter == '1' && rating >= 1.0 && rating < 2.0);
        
        return matchesSearch && matchesRating;
      }).toList();
      
      // Sort reviews
      _filteredReviews.sort((a, b) {
        final aDate = a['createdAt'] != null ? DateTime.tryParse(a['createdAt']) : null;
        final bDate = b['createdAt'] != null ? DateTime.tryParse(b['createdAt']) : null;
        final aRating = (a['rating'] ?? 0.0).toDouble();
        final bRating = (b['rating'] ?? 0.0).toDouble();
        
        switch (_sortBy) {
          case 'oldest':
            if (aDate == null || bDate == null) return 0;
            return aDate.compareTo(bDate);
          case 'highest':
            return bRating.compareTo(aRating);
          case 'lowest':
            return aRating.compareTo(bRating);
          case 'newest':
          default:
            if (aDate == null || bDate == null) return 0;
            return bDate.compareTo(aDate);
        }
      });
    });
  }

  Future<void> _loadReviews() async {
    setState(() {
      _isLoading = true;
    });

    try {
      var query = FirebaseService.firestore
          .collection(AppConstants.reviewsCollection)
          .orderBy('createdAt', descending: true);

      if (_filter == 'pending') {
        query = query.where('approved', isEqualTo: false);
      } else if (_filter == 'approved') {
        query = query.where('approved', isEqualTo: true);
      } else if (_filter == 'blocked') {
        query = query.where('blocked', isEqualTo: true);
      }

      final snapshot = await query.get();

      setState(() {
        _reviews = snapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return data;
        }).toList();
        _isLoading = false;
      });
      _filterReviews();
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _approveReview(String reviewId) async {
    try {
      await FirebaseService.firestore
          .collection(AppConstants.reviewsCollection)
          .doc(reviewId)
          .update({
        'approved': true,
        'blocked': false,
        'updatedAt': DateTime.now().toIso8601String(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              const Expanded(child: Text('Review approved successfully!')),
            ],
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );

      _loadReviews();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(child: Text('Error: ${e.toString()}')),
            ],
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<void> _blockReview(String reviewId) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Block Review'),
        content: const Text('Are you sure you want to block this review?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await FirebaseService.firestore
                    .collection(AppConstants.reviewsCollection)
                    .doc(reviewId)
                    .update({
                  'blocked': true,
                  'approved': false,
                  'updatedAt': DateTime.now().toIso8601String(),
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Review blocked successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );

                _loadReviews();
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error: ${e.toString()}'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text(
              'Block',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteReview(String reviewId) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Review'),
        content: const Text('Are you sure you want to delete this review?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await FirebaseService.firestore
                    .collection(AppConstants.reviewsCollection)
                    .doc(reviewId)
                    .delete();

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Review deleted successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );

                _loadReviews();
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error: ${e.toString()}'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;

    return Scaffold(
      backgroundColor: AppTheme.veryLightBlue,
      appBar: AppBar(
        title: LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 600;
            final iconSize = isMobile ? 20.0 : 24.0;
            final iconPadding = isMobile ? 6.0 : 8.0;
            final spacing = isMobile ? 8.0 : 12.0;
            final titleText = isMobile ? 'Reviews' : 'Review Management';
            
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.all(iconPadding),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.reviews, size: iconSize),
                )
                    .animate()
                    .fadeIn(duration: 600.ms)
                    .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 700.ms),
                SizedBox(width: spacing),
                Flexible(
                  child: Text(
                    titleText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isMobile ? 16 : 18,
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 600.ms, delay: 100.ms)
                      .slideX(begin: -0.2, end: 0, duration: 700.ms, delay: 100.ms),
                ),
              ],
            );
          },
        ),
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
            child: StatefulBuilder(
              builder: (context, setStateSB) {
                return TextField(
                  controller: _searchController,
                  onChanged: (_) {
                    setStateSB(() {});
                    _filterReviews();
                  },
                  decoration: InputDecoration(
                    hintText: 'Search by username or review text...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setStateSB(() {});
                              _filterReviews();
                            },
                          )
                        : null,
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
                  borderSide: BorderSide(color: AppTheme.primaryBlue, width: 2),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
                );
              },
            ),
          )
              .animate()
              .fadeIn(duration: 500.ms)
              .slideY(begin: -0.3, end: 0, duration: 600.ms),
          
          // Filter Chips with better design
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 24,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBlue,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    )
                        .animate()
                        .fadeIn(duration: 600.ms)
                        .scaleY(begin: 0, end: 1, duration: 500.ms),
                    const SizedBox(width: 12),
                    const Text(
                      'Filter & Sort',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    )
                        .animate()
                        .fadeIn(duration: 600.ms, delay: 100.ms)
                        .slideX(begin: -0.2, end: 0, duration: 600.ms, delay: 100.ms),
                  ],
                ),
                const SizedBox(height: 16),
                // Status Filter
                Text(
                  'Status:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[700],
                  ),
                )
                    .animate()
                    .fadeIn(duration: 500.ms, delay: 200.ms),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildEnhancedFilterChip('All', 'all', Icons.list_rounded, 0),
                      const SizedBox(width: 12),
                      _buildEnhancedFilterChip('Pending', 'pending', Icons.pending_actions_rounded, 100),
                      const SizedBox(width: 12),
                      _buildEnhancedFilterChip('Approved', 'approved', Icons.check_circle_rounded, 200),
                      const SizedBox(width: 12),
                      _buildEnhancedFilterChip('Blocked', 'blocked', Icons.block_rounded, 300),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Rating Filter
                Text(
                  'Rating:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[700],
                  ),
                )
                    .animate()
                    .fadeIn(duration: 500.ms, delay: 400.ms),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildRatingFilterChip('All', 'all', 0),
                      const SizedBox(width: 8),
                      _buildRatingFilterChip('5 Stars', '5', 100),
                      const SizedBox(width: 8),
                      _buildRatingFilterChip('4 Stars', '4', 200),
                      const SizedBox(width: 8),
                      _buildRatingFilterChip('3 Stars', '3', 300),
                      const SizedBox(width: 8),
                      _buildRatingFilterChip('2 Stars', '2', 400),
                      const SizedBox(width: 8),
                      _buildRatingFilterChip('1 Star', '1', 500),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Sort Options
                Text(
                  'Sort By:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[700],
                  ),
                )
                    .animate()
                    .fadeIn(duration: 500.ms, delay: 600.ms),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildSortChip('Newest', 'newest', Icons.access_time, 0),
                      const SizedBox(width: 8),
                      _buildSortChip('Oldest', 'oldest', Icons.history, 100),
                      const SizedBox(width: 8),
                      _buildSortChip('Highest Rating', 'highest', Icons.arrow_upward, 200),
                      const SizedBox(width: 8),
                      _buildSortChip('Lowest Rating', 'lowest', Icons.arrow_downward, 300),
                    ],
                  ),
                ),
              ],
            ),
          )
              .animate()
              .fadeIn(duration: 500.ms, delay: 100.ms)
              .slideY(begin: -0.2, end: 0, duration: 600.ms, delay: 100.ms),

          // Reviews List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                    .animate()
                    .fadeIn(duration: 300.ms)
                    .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 500.ms)
                : _filteredReviews.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(32),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 20,
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.reviews_outlined,
                                size: 80,
                                color: Colors.grey[400],
                              ),
                            )
                                .animate()
                                .fadeIn(duration: 600.ms)
                                .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 800.ms),
                            const SizedBox(height: 24),
                            Text(
                              _reviews.isEmpty ? 'No reviews found' : 'No matching reviews',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[700],
                              ),
                            )
                                .animate()
                                .fadeIn(duration: 600.ms, delay: 200.ms)
                                .slideY(begin: 0.2, end: 0, duration: 600.ms, delay: 200.ms),
                            const SizedBox(height: 8),
                            Text(
                              _reviews.isEmpty ? 'Reviews will appear here' : 'Try adjusting your filters',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            )
                                .animate()
                                .fadeIn(duration: 600.ms, delay: 400.ms)
                                .slideY(begin: 0.2, end: 0, duration: 600.ms, delay: 400.ms),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.all(isTablet ? 24.0 : 16.0),
                        itemCount: _filteredReviews.length,
                        itemBuilder: (context, index) {
                          final review = _filteredReviews[index];
                          return _buildEnhancedReviewCard(review, isTablet, index);
                        },
                      ),
          ),
        ],
      ),
      bottomNavigationBar: const AdminBottomAppBar(
        currentRoute: AppRoutes.adminReviewManagement,
      ),
    );
  }

  Widget _buildEnhancedFilterChip(String label, String value, IconData icon, int delay) {
    final isSelected = _filter == value;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _filter = value;
          });
          _loadReviews();
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
                    colors: [AppTheme.primaryBlue, AppTheme.primaryBlue.withValues(alpha: 0.8)],
                  )
                : null,
            color: isSelected ? null : Colors.grey[100],
            borderRadius: BorderRadius.circular(20),
            border: isSelected
                ? null
                : Border.all(color: Colors.grey[300]!, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.white : Colors.grey[700],
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey[700],
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms, delay: delay.ms)
        .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 500.ms, delay: delay.ms);
  }

  Widget _buildRatingFilterChip(String label, String value, int delay) {
    final isSelected = _ratingFilter == value;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _ratingFilter = value;
          });
          _filterReviews();
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
                    colors: [AppTheme.accentYellow, AppTheme.accentYellow.withValues(alpha: 0.8)],
                  )
                : null,
            color: isSelected ? null : Colors.grey[100],
            borderRadius: BorderRadius.circular(20),
            border: isSelected
                ? null
                : Border.all(color: Colors.grey[300]!, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.star,
                size: 16,
                color: isSelected ? Colors.white : AppTheme.accentYellow,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey[700],
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms, delay: delay.ms)
        .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 500.ms, delay: delay.ms);
  }

  Widget _buildSortChip(String label, String value, IconData icon, int delay) {
    final isSelected = _sortBy == value;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _sortBy = value;
          });
          _filterReviews();
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
                    colors: [Colors.purple, Colors.purple.withValues(alpha: 0.8)],
                  )
                : null,
            color: isSelected ? null : Colors.grey[100],
            borderRadius: BorderRadius.circular(20),
            border: isSelected
                ? null
                : Border.all(color: Colors.grey[300]!, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? Colors.white : Colors.grey[700],
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey[700],
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms, delay: delay.ms)
        .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 500.ms, delay: delay.ms);
  }

  Widget _buildEnhancedReviewCard(Map<String, dynamic> review, bool isTablet, int index) {
    final isApproved = review['approved'] == true;
    final isBlocked = review['blocked'] == true;
    final rating = review['rating'] ?? 0.0;
    final username = review['userName'] ?? 'Anonymous';
    final reviewText = review['reviewText'] ?? '';
    final createdAt = review['createdAt'];
    String formattedDate = 'Unknown';
    
    if (createdAt != null) {
      try {
        final date = DateTime.parse(createdAt);
        formattedDate = DateFormat('MMM dd, yyyy • hh:mm a').format(date);
      } catch (e) {
        formattedDate = createdAt.toString();
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isBlocked
              ? Colors.red.withValues(alpha: 0.3)
              : isApproved
                  ? Colors.green.withValues(alpha: 0.2)
                  : Colors.orange.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isTablet ? 20 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppTheme.primaryBlue, AppTheme.primaryBlue.withValues(alpha: 0.7)],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      username[0].toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        username,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        formattedDate,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: isBlocked
                        ? LinearGradient(colors: [Colors.red.shade400, Colors.red.shade600])
                        : isApproved
                            ? LinearGradient(colors: [Colors.green.shade400, Colors.green.shade600])
                            : LinearGradient(colors: [Colors.orange.shade400, Colors.orange.shade600]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isBlocked
                            ? Icons.block_rounded
                            : isApproved
                                ? Icons.check_circle_rounded
                                : Icons.pending_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isBlocked
                            ? 'Blocked'
                            : isApproved
                                ? 'Approved'
                                : 'Pending',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: List.generate(5, (index) {
                return Icon(
                  index < rating ? Icons.star : Icons.star_border,
                  color: AppTheme.accentYellow,
                  size: 20,
                );
              }),
            ),
            const SizedBox(height: 12),
            Text(
              reviewText,
              style: const TextStyle(fontSize: 14),
            ),
            // Likes/Dislikes display
            Builder(
              builder: (context) {
                final likedBy = List<String>.from(review['likedBy'] ?? []);
                final dislikedBy = List<String>.from(review['dislikedBy'] ?? []);
                final likeCount = likedBy.length;
                final dislikeCount = dislikedBy.length;
                
                if (likeCount > 0 || dislikeCount > 0) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.thumb_up, size: 14, color: Colors.green),
                              const SizedBox(width: 4),
                              Text(
                                likeCount.toString(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.thumb_down, size: 14, color: Colors.red),
                              const SizedBox(width: 4),
                              Text(
                                dislikeCount.toString(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = constraints.maxWidth < 600;
                
                if (isMobile) {
                  // Mobile: Stack buttons vertically or use icon-only buttons
                  return Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (!isApproved && !isBlocked)
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextButton.icon(
                            onPressed: () => _approveReview(review['id']),
                            icon: const Icon(Icons.check_rounded, size: 16),
                            label: const Text('Approve', style: TextStyle(fontSize: 12)),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.green,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                          ),
                        ),
                      if (!isBlocked)
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextButton.icon(
                            onPressed: () => _blockReview(review['id']),
                            icon: const Icon(Icons.block_rounded, size: 16),
                            label: const Text('Block', style: TextStyle(fontSize: 12)),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.orange,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                          ),
                        ),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: TextButton.icon(
                          onPressed: () => _deleteReview(review['id']),
                          icon: const Icon(Icons.delete_rounded, size: 16),
                          label: const Text('Delete', style: TextStyle(fontSize: 12)),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.red,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                        ),
                      ),
                    ],
                  );
                } else {
                  // Desktop/Tablet: Horizontal layout with smaller buttons
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (!isApproved && !isBlocked)
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextButton.icon(
                            onPressed: () => _approveReview(review['id']),
                            icon: const Icon(Icons.check_rounded, size: 18),
                            label: const Text('Approve'),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.green,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                          ),
                        ),
                      if (!isApproved && !isBlocked) const SizedBox(width: 8),
                      if (!isBlocked)
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextButton.icon(
                            onPressed: () => _blockReview(review['id']),
                            icon: const Icon(Icons.block_rounded, size: 18),
                            label: const Text('Block'),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.orange,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                          ),
                        ),
                      if (!isBlocked) const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: TextButton.icon(
                          onPressed: () => _deleteReview(review['id']),
                          icon: const Icon(Icons.delete_rounded, size: 18),
                          label: const Text('Delete'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.red,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                        ),
                      ),
                    ],
                  );
                }
              },
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms, delay: (index * 50).ms)
        .slideY(begin: 0.2, end: 0, duration: 500.ms, delay: (index * 50).ms)
        .scale(begin: const Offset(0.95, 0.95), end: const Offset(1, 1), duration: 500.ms, delay: (index * 50).ms);
  }
}

