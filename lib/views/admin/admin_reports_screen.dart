import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:sizer/sizer.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../services/firebase_service.dart';
import '../../config/constants.dart';
import '../../widgets/admin_bottom_app_bar.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen>
    with TickerProviderStateMixin {
  bool _isLoading = false;
  List<Map<String, dynamic>> _topAttractions = [];
  List<Map<String, dynamic>> _mostReviewed = [];
  int _totalUsers = 0;
  int _totalCities = 0;
  int _totalAttractions = 0;
  int _totalReviews = 0;
  int _activeUsers = 0;
  int _activeCities = 0;
  int _activeAttractions = 0;
  late AnimationController _ratingChartController;
  late AnimationController _reviewChartController;

  @override
  void initState() {
    super.initState();
    _ratingChartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _reviewChartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _loadReports();
  }

  @override
  void dispose() {
    _ratingChartController.dispose();
    _reviewChartController.dispose();
    super.dispose();
  }

  // Helper function to safely convert rating to double
  double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  Future<void> _loadReports() async {
    // Reset animations
    _ratingChartController.reset();
    _reviewChartController.reset();

    setState(() {
      _isLoading = true;
    });

    try {
      // Load statistics
      final usersSnapshot = await FirebaseService.firestore
          .collection(AppConstants.usersCollection)
          .where('role', isEqualTo: 'user')
          .get();

      final citiesSnapshot = await FirebaseService.firestore
          .collection(AppConstants.citiesCollection)
          .get();

      final attractionsSnapshot = await FirebaseService.firestore
          .collection(AppConstants.attractionsCollection)
          .get();

      final reviewsSnapshot = await FirebaseService.firestore
          .collection(AppConstants.reviewsCollection)
          .get();

      // Calculate active counts
      int activeUsers = 0;
      int activeCities = 0;
      int activeAttractions = 0;

      for (var doc in usersSnapshot.docs) {
        final data = doc.data();
        if (data['status'] != 'blocked') {
          activeUsers++;
        }
      }

      for (var doc in citiesSnapshot.docs) {
        final data = doc.data();
        if (data['status'] == 'active' || data['status'] == null) {
          activeCities++;
        }
      }

      // Process attractions for reports
      List<Map<String, dynamic>> allAttractions = [];
      for (var doc in attractionsSnapshot.docs) {
        final data = doc.data();
        data['id'] = doc.id;
        allAttractions.add(data);

        if (data['status'] == 'active' || data['status'] == null) {
          activeAttractions++;
        }
      }

      // Get review counts for each attraction
      Map<String, int> reviewCounts = {};
      for (var doc in reviewsSnapshot.docs) {
        final reviewData = doc.data();
        final attractionId = reviewData['attractionId'] as String?;
        if (attractionId != null) {
          reviewCounts[attractionId] = (reviewCounts[attractionId] ?? 0) + 1;
        }
      }

      // Add review counts to attractions
      for (var attraction in allAttractions) {
        attraction['reviewCount'] = reviewCounts[attraction['id']] ?? 0;
      }

      // Top Rated Attractions (rating > 0, sorted by rating)
      List<Map<String, dynamic>> topRated = allAttractions
          .where(
            (a) =>
                (a['status'] == 'active' || a['status'] == null) &&
                _toDouble(a['rating'] ?? 0.0) > 0,
          )
          .toList();
      topRated.sort((a, b) {
        final ratingA = _toDouble(a['rating'] ?? 0.0);
        final ratingB = _toDouble(b['rating'] ?? 0.0);
        return ratingB.compareTo(ratingA);
      });
      topRated = topRated.take(5).toList();

      // Most Reviewed Attractions
      List<Map<String, dynamic>> mostReviewed = allAttractions
          .where(
            (a) =>
                (a['status'] == 'active' || a['status'] == null) &&
                (a['reviewCount'] ?? 0) > 0,
          )
          .toList();
      mostReviewed.sort((a, b) {
        final countA = (a['reviewCount'] ?? 0) as int;
        final countB = (b['reviewCount'] ?? 0) as int;
        return countB.compareTo(countA);
      });
      mostReviewed = mostReviewed.take(5).toList();

      setState(() {
        _totalUsers = usersSnapshot.docs.length;
        _activeUsers = activeUsers;
        _totalCities = citiesSnapshot.docs.length;
        _activeCities = activeCities;
        _totalAttractions = attractionsSnapshot.docs.length;
        _activeAttractions = activeAttractions;
        _totalReviews = reviewsSnapshot.docs.length;

        _topAttractions = topRated;
        _mostReviewed = mostReviewed;

        _isLoading = false;
      });

      // Start chart animations after data loads
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          _ratingChartController.forward();
          _reviewChartController.forward();
        }
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading reports: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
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
            final titleText = isMobile ? 'Reports' : 'Reports & Analytics';

            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                      padding: EdgeInsets.all(iconPadding),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.analytics, size: iconSize),
                    )
                    .animate()
                    .fadeIn(duration: 600.ms)
                    .scale(
                      begin: const Offset(0.8, 0.8),
                      end: const Offset(1, 1),
                      duration: 700.ms,
                    ),
                SizedBox(width: spacing),
                Flexible(
                  child:
                      Text(
                            titleText,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontSize: isMobile ? 16 : 18,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          )
                          .animate()
                          .fadeIn(duration: 600.ms, delay: 100.ms)
                          .slideX(
                            begin: -0.2,
                            end: 0,
                            duration: 700.ms,
                            delay: 100.ms,
                          ),
                ),
              ],
            );
          },
        ),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadReports,
                tooltip: 'Refresh Reports',
              )
              .animate()
              .fadeIn(duration: 600.ms, delay: 200.ms)
              .scale(
                begin: const Offset(0.8, 0.8),
                end: const Offset(1, 1),
                duration: 700.ms,
                delay: 200.ms,
              ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryBlue),
            )
          : RefreshIndicator(
              onRefresh: _loadReports,
              color: AppTheme.primaryBlue,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.all(isTablet ? 24.0 : 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Summary Cards
                    _buildSummarySection(isTablet),
                    const SizedBox(height: 24),

                    // Top Rated Attractions Graph
                    _buildSectionHeader(
                      'Top Rated Attractions',
                      Icons.star_rounded,
                    ),
                    SizedBox(height: 2.h),
                    _topAttractions.isEmpty
                        ? _buildEmptyState('No rated attractions yet')
                        : _buildRatingChart(_topAttractions),
                    SizedBox(height: 3.h),

                    // Most Reviewed Attractions Graph
                    _buildSectionHeader(
                      'Most Reviewed Attractions',
                      Icons.reviews_rounded,
                    ),
                    SizedBox(height: 2.h),
                    _mostReviewed.isEmpty
                        ? _buildEmptyState('No reviews yet')
                        : _buildReviewChart(_mostReviewed),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: const AdminBottomAppBar(
        currentRoute: AppRoutes.adminReports,
      ),
    );
  }

  Widget _buildSummarySection(bool isTablet) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: isTablet ? 4 : 2,
      crossAxisSpacing: 2.w,
      mainAxisSpacing: 2.w,
      childAspectRatio: isTablet ? 2.2 : (100.w < 600 ? 1.8 : 2.0),
      children: [
        _buildSummaryCard(
              'Total Users',
              _totalUsers.toString(),
              'Active: $_activeUsers',
              Icons.people_rounded,
              AppTheme.primaryBlue,
            )
            .animate()
            .fadeIn(duration: 400.ms, delay: 0.ms)
            .scale(
              begin: const Offset(0.9, 0.9),
              end: const Offset(1, 1),
              duration: 500.ms,
              delay: 0.ms,
            ),
        _buildSummaryCard(
              'Total Cities',
              _totalCities.toString(),
              'Active: $_activeCities',
              Icons.location_city_rounded,
              Colors.blue,
            )
            .animate()
            .fadeIn(duration: 400.ms, delay: 100.ms)
            .scale(
              begin: const Offset(0.9, 0.9),
              end: const Offset(1, 1),
              duration: 500.ms,
              delay: 100.ms,
            ),
        _buildSummaryCard(
              'Attractions',
              _totalAttractions.toString(),
              'Active: $_activeAttractions',
              Icons.place_rounded,
              AppTheme.accentYellow,
            )
            .animate()
            .fadeIn(duration: 400.ms, delay: 200.ms)
            .scale(
              begin: const Offset(0.9, 0.9),
              end: const Offset(1, 1),
              duration: 500.ms,
              delay: 200.ms,
            ),
        _buildSummaryCard(
              'Reviews',
              _totalReviews.toString(),
              'Total Reviews',
              Icons.reviews_rounded,
              Colors.orange,
            )
            .animate()
            .fadeIn(duration: 400.ms, delay: 300.ms)
            .scale(
              begin: const Offset(0.9, 0.9),
              end: const Offset(1, 1),
              duration: 500.ms,
              delay: 300.ms,
            ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withOpacity(0.12), color.withOpacity(0.06)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.25), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon
          Container(
            padding: EdgeInsets.all(1.w),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.15),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(icon, color: color, size: 4.sp),
          ),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(height: 0.25.h),
                // Value
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 4.8.sp,
                    fontWeight: FontWeight.bold,
                    color: color,
                    height: 1.0,
                    letterSpacing: -0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 0.15.h),

                // Title
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 2.8.sp,
                    color: Colors.grey[800],
                    fontWeight: FontWeight.w600,
                    height: 1.0,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),

                // Subtitle
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 2.4.sp,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                    height: 1.0,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    return Row(
      children: [
        Container(
              padding: EdgeInsets.all(isMobile ? 6 : 8),
              decoration: BoxDecoration(
                color: AppTheme.primaryBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: AppTheme.primaryBlue,
                size: isMobile ? 20 : 24,
              ),
            )
            .animate()
            .fadeIn(duration: 600.ms)
            .scale(
              begin: const Offset(0.8, 0.8),
              end: const Offset(1, 1),
              duration: 700.ms,
            ),
        SizedBox(width: isMobile ? 8 : 12),
        Flexible(
          child:
              Text(
                    title,
                    style: TextStyle(
                      fontSize: isMobile ? 18 : 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )
                  .animate()
                  .fadeIn(duration: 600.ms, delay: 100.ms)
                  .slideX(begin: -0.2, end: 0, duration: 700.ms, delay: 100.ms),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String message) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    return Container(
      padding: EdgeInsets.all(isMobile ? 30 : 40),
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
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
                  Icons.inbox_outlined,
                  size: isMobile ? 56 : 64,
                  color: Colors.grey[400],
                )
                .animate()
                .fadeIn(duration: 600.ms)
                .scale(
                  begin: const Offset(0.8, 0.8),
                  end: const Offset(1, 1),
                  duration: 800.ms,
                ),
            SizedBox(height: isMobile ? 12 : 16),
            Text(
                  message,
                  style: TextStyle(
                    fontSize: isMobile ? 14 : 16,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                )
                .animate()
                .fadeIn(duration: 600.ms, delay: 200.ms)
                .slideY(begin: 0.2, end: 0, duration: 600.ms, delay: 200.ms),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingChart(List<Map<String, dynamic>> attractions) {
    final isTablet = 100.w > 600;
    final maxRating = attractions.isNotEmpty
        ? attractions
              .map((a) => _toDouble(a['rating'] ?? 0.0))
              .reduce((a, b) => a > b ? a : b)
        : 5.0;

    return Container(
          padding: EdgeInsets.all(5.w),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, AppTheme.veryLightBlue.withOpacity(0.3)],
            ),
            borderRadius: BorderRadius.circular(5.w),
            border: Border.all(
              color: AppTheme.primaryBlue.withOpacity(0.1),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryBlue.withOpacity(0.15),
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
          child: Column(
            children: [
              // Header with icon
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(2.w),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryBlue,
                          AppTheme.primaryBlue.withOpacity(0.8),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(2.w),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryBlue.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.trending_up_rounded,
                      color: Colors.white,
                      size: 5.sp,
                    ),
                  ),
                  SizedBox(width: 2.w),
                  Text(
                    'Rating Distribution',
                    style: TextStyle(
                      fontSize: 4.5.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 3.h),
              SizedBox(
                height: isTablet ? 45.h : 35.h,
                child: AnimatedBuilder(
                  animation: _ratingChartController,
                  builder: (context, child) {
                    return BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: maxRating + 1,
                        barTouchData: BarTouchData(
                          enabled: true,
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipColor: (touchedSpot) =>
                                AppTheme.primaryBlue,
                            tooltipRoundedRadius: 12,
                            tooltipPadding: EdgeInsets.all(12),
                            tooltipMargin: 8,
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              final attraction = attractions[groupIndex];
                              final name = attraction['name'] ?? 'Unknown';
                              final rating = _toDouble(attraction['rating'] ?? 0.0);
                              return BarTooltipItem(
                                '$name\n⭐ ${rating.toStringAsFixed(1)}',
                                TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 3.5.sp,
                                  letterSpacing: 0.5,
                                ),
                              );
                            },
                          ),
                          touchCallback:
                              (FlTouchEvent event, barTouchResponse) {
                                if (barTouchResponse != null) {
                                  // Add haptic feedback or animation
                                }
                              },
                        ),
                        titlesData: FlTitlesData(
                          show: true,
                          rightTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                if (value.toInt() >= 0 &&
                                    value.toInt() < attractions.length) {
                                  final name =
                                      attractions[value.toInt()]['name'] ?? '';
                                  return Padding(
                                    padding: EdgeInsets.only(top: 1.h),
                                    child: RotatedBox(
                                      quarterTurns: 0,
                                      child: Text(
                                        name.length > 15
                                            ? '${name.substring(0, 15)}...'
                                            : name,
                                        style: TextStyle(
                                          color: Colors.grey[700],
                                          fontWeight: FontWeight.w600,
                                          fontSize: 2.5.sp,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  );
                                }
                                return const Text('');
                              },
                              reservedSize: isTablet ? 60 : 50,
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 40,
                              getTitlesWidget: (value, meta) {
                                return Text(
                                  value.toStringAsFixed(1),
                                  style: TextStyle(
                                    color: Colors.grey[700],
                                    fontWeight: FontWeight.w600,
                                    fontSize: 2.5.sp,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        borderData: FlBorderData(
                          show: true,
                          border: Border.all(
                            color: Colors.grey[300]!,
                            width: 1,
                          ),
                        ),
                        barGroups: attractions.asMap().entries.map((entry) {
                          final index = entry.key;
                          final attraction = entry.value;
                          final rating = _toDouble(attraction['rating'] ?? 0.0);
                          final category = attraction['category'] ?? 'Unknown';
                          final color = _getCategoryColor(category);
                          final animatedValue = Curves.easeOutCubic.transform(
                            _ratingChartController.value,
                          );
                          final delay = (index * 0.1).clamp(0.0, 1.0);
                          final barAnimation =
                              ((animatedValue - delay) / (1 - delay)).clamp(
                                0.0,
                                1.0,
                              );

                          return BarChartGroupData(
                            x: index,
                            barRods: [
                              BarChartRodData(
                                toY: rating * barAnimation,
                                gradient: LinearGradient(
                                  colors: [
                                    color,
                                    color.withOpacity(0.8),
                                    color.withOpacity(0.6),
                                  ],
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  stops: const [0.0, 0.5, 1.0],
                                ),
                                width: isTablet ? 35 : 25,
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(3.w),
                                  topRight: Radius.circular(3.w),
                                ),
                                backDrawRodData: BackgroundBarChartRodData(
                                  show: true,
                                  toY: maxRating + 1,
                                  color: Colors.grey[50],
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: 1,
                          getDrawingHorizontalLine: (value) {
                            return FlLine(
                              color: Colors.grey[200]!,
                              strokeWidth: 1.5,
                              dashArray: [5, 5],
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 3.h),
              // Enhanced Legend
              Container(
                padding: EdgeInsets.all(3.w),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(3.w),
                  border: Border.all(color: Colors.grey[200]!, width: 1),
                ),
                child: Wrap(
                  spacing: 4.w,
                  runSpacing: 1.5.h,
                  alignment: WrapAlignment.center,
                  children: attractions.take(5).toList().asMap().entries.map((
                    entry,
                  ) {
                    final index = entry.key;
                    final attraction = entry.value;
                    final name = attraction['name'] ?? 'Unknown';
                    final category = attraction['category'] ?? 'Unknown';
                    final color = _getCategoryColor(category);
                    final rating = _toDouble(attraction['rating'] ?? 0.0);
                    return Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 3.w,
                            vertical: 1.h,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                color.withOpacity(0.1),
                                color.withOpacity(0.05),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(2.w),
                            border: Border.all(
                              color: color.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 4.w,
                                height: 4.w,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [color, color.withOpacity(0.7)],
                                  ),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: color.withOpacity(0.4),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 2.w),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    name.length > 18
                                        ? '${name.substring(0, 18)}...'
                                        : name,
                                    style: TextStyle(
                                      fontSize: 2.8.sp,
                                      color: Colors.black87,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '⭐ ${rating.toStringAsFixed(1)}',
                                    style: TextStyle(
                                      fontSize: 2.3.sp,
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        )
                        .animate()
                        .fadeIn(duration: 400.ms, delay: (index * 100).ms)
                        .scale(
                          begin: const Offset(0.9, 0.9),
                          end: const Offset(1, 1),
                          duration: 500.ms,
                          delay: (index * 100).ms,
                        );
                  }).toList(),
                ),
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(duration: 600.ms)
        .slideY(begin: 0.2, end: 0, duration: 700.ms)
        .scale(
          begin: const Offset(0.95, 0.95),
          end: const Offset(1, 1),
          duration: 800.ms,
        );
  }

  Widget _buildReviewChart(List<Map<String, dynamic>> attractions) {
    final isTablet = 100.w > 600;
    final maxReviews = attractions.isNotEmpty
        ? attractions
              .map((a) => (a['reviewCount'] ?? 0) as int)
              .reduce((a, b) => a > b ? a : b)
        : 10;

    return Container(
          padding: EdgeInsets.all(5.w),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, Colors.orange.withOpacity(0.05)],
            ),
            borderRadius: BorderRadius.circular(5.w),
            border: Border.all(
              color: Colors.orange.withOpacity(0.2),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.orange.withOpacity(0.2),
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
          child: Column(
            children: [
              // Header with icon
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(2.w),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.orange, Colors.orange.withOpacity(0.8)],
                      ),
                      borderRadius: BorderRadius.circular(2.w),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.orange.withOpacity(0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.insights_rounded,
                      color: Colors.white,
                      size: 5.sp,
                    ),
                  ),
                  SizedBox(width: 2.w),
                  Text(
                    'Review Analytics',
                    style: TextStyle(
                      fontSize: 4.5.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 3.h),
              SizedBox(
                height: isTablet ? 45.h : 35.h,
                child: AnimatedBuilder(
                  animation: _reviewChartController,
                  builder: (context, child) {
                    return BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: maxReviews + (maxReviews * 0.2),
                        barTouchData: BarTouchData(
                          enabled: true,
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipColor: (touchedSpot) => Colors.orange,
                            tooltipRoundedRadius: 12,
                            tooltipPadding: EdgeInsets.all(12),
                            tooltipMargin: 8,
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              final attraction = attractions[groupIndex];
                              final name = attraction['name'] ?? 'Unknown';
                              final count = attraction['reviewCount'] ?? 0;
                              return BarTooltipItem(
                                '$name\n📝 $count reviews',
                                TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 3.5.sp,
                                  letterSpacing: 0.5,
                                ),
                              );
                            },
                          ),
                          touchCallback:
                              (FlTouchEvent event, barTouchResponse) {
                                if (barTouchResponse != null) {
                                  // Add haptic feedback or animation
                                }
                              },
                        ),
                        titlesData: FlTitlesData(
                          show: true,
                          rightTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                if (value.toInt() >= 0 &&
                                    value.toInt() < attractions.length) {
                                  final name =
                                      attractions[value.toInt()]['name'] ?? '';
                                  return Padding(
                                    padding: EdgeInsets.only(top: 1.h),
                                    child: Text(
                                      name.length > 15
                                          ? '${name.substring(0, 15)}...'
                                          : name,
                                      style: TextStyle(
                                        color: Colors.grey[700],
                                        fontWeight: FontWeight.w600,
                                        fontSize: 2.5.sp,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                    ),
                                  );
                                }
                                return const Text('');
                              },
                              reservedSize: isTablet ? 60 : 50,
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 40,
                              getTitlesWidget: (value, meta) {
                                return Text(
                                  value.toInt().toString(),
                                  style: TextStyle(
                                    color: Colors.grey[700],
                                    fontWeight: FontWeight.w600,
                                    fontSize: 2.5.sp,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        borderData: FlBorderData(
                          show: true,
                          border: Border.all(
                            color: Colors.grey[300]!,
                            width: 1,
                          ),
                        ),
                        barGroups: attractions.asMap().entries.map((entry) {
                          final index = entry.key;
                          final attraction = entry.value;
                          final reviewCount =
                              (attraction['reviewCount'] ?? 0) as int;
                          final animatedValue = Curves.easeOutCubic.transform(
                            _reviewChartController.value,
                          );
                          final delay = (index * 0.1).clamp(0.0, 1.0);
                          final barAnimation =
                              ((animatedValue - delay) / (1 - delay)).clamp(
                                0.0,
                                1.0,
                              );

                          return BarChartGroupData(
                            x: index,
                            barRods: [
                              BarChartRodData(
                                toY: reviewCount.toDouble() * barAnimation,
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.orange,
                                    Colors.deepOrange,
                                    Colors.orange.withOpacity(0.7),
                                  ],
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  stops: const [0.0, 0.5, 1.0],
                                ),
                                width: isTablet ? 35 : 25,
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(3.w),
                                  topRight: Radius.circular(3.w),
                                ),
                                backDrawRodData: BackgroundBarChartRodData(
                                  show: true,
                                  toY: maxReviews + (maxReviews * 0.2),
                                  color: Colors.grey[50],
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: maxReviews > 10 ? 5 : 2,
                          getDrawingHorizontalLine: (value) {
                            return FlLine(
                              color: Colors.grey[200]!,
                              strokeWidth: 1.5,
                              dashArray: [5, 5],
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 3.h),
              // Enhanced Legend
              Container(
                padding: EdgeInsets.all(3.w),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(3.w),
                  border: Border.all(color: Colors.grey[200]!, width: 1),
                ),
                child: Wrap(
                  spacing: 4.w,
                  runSpacing: 1.5.h,
                  alignment: WrapAlignment.center,
                  children: attractions.take(5).toList().asMap().entries.map((
                    entry,
                  ) {
                    final index = entry.key;
                    final attraction = entry.value;
                    final name = attraction['name'] ?? 'Unknown';
                    final count = attraction['reviewCount'] ?? 0;
                    return Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 3.w,
                            vertical: 1.h,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.orange.withOpacity(0.15),
                                Colors.orange.withOpacity(0.08),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(2.w),
                            border: Border.all(
                              color: Colors.orange.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 4.w,
                                height: 4.w,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [Colors.orange, Colors.deepOrange],
                                  ),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.orange.withOpacity(0.5),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 2.w),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    name.length > 18
                                        ? '${name.substring(0, 18)}...'
                                        : name,
                                    style: TextStyle(
                                      fontSize: 2.8.sp,
                                      color: Colors.black87,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '📝 $count reviews',
                                    style: TextStyle(
                                      fontSize: 2.3.sp,
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        )
                        .animate()
                        .fadeIn(duration: 400.ms, delay: (index * 100 + 100).ms)
                        .scale(
                          begin: const Offset(0.9, 0.9),
                          end: const Offset(1, 1),
                          duration: 500.ms,
                          delay: (index * 100 + 100).ms,
                        );
                  }).toList(),
                ),
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(duration: 600.ms, delay: 100.ms)
        .slideY(begin: 0.2, end: 0, duration: 700.ms, delay: 100.ms)
        .scale(
          begin: const Offset(0.95, 0.95),
          end: const Offset(1, 1),
          duration: 800.ms,
          delay: 100.ms,
        );
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'restaurant':
        return Colors.red;
      case 'hotel':
        return Colors.blue;
      case 'event':
        return Colors.purple;
      case 'place':
        return Colors.green;
      default:
        return AppTheme.primaryBlue;
    }
  }
}
