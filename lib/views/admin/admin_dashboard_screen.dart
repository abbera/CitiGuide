import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../config/constants.dart';
import '../../services/firebase_service.dart';
import '../../services/chat_service.dart';
import '../../services/cloudinary_service.dart';
import '../../widgets/admin_bottom_app_bar.dart';
import 'package:cached_network_image/cached_network_image.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with TickerProviderStateMixin {
  String? _adminName;
  String? _adminProfileImageUrl;
  bool _isLoading = true;
  int _totalUsers = 0;
  int _activeUsers = 0;
  int _totalCities = 0;
  int _activeCities = 0;
  int _totalAttractions = 0;
  int _activeAttractions = 0;
  int _totalReviews = 0;
  int _pendingReviews = 0;
  final ImagePicker _imagePicker = ImagePicker();
  late AnimationController _backgroundController;
  late AnimationController _gradientController;

  @override
  void initState() {
    super.initState();
    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    _gradientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);

    _loadAdminData();
    _loadStatistics();
  }

  @override
  void dispose() {
    _backgroundController.dispose();
    _gradientController.dispose();
    super.dispose();
  }

  Future<void> _loadAdminData() async {
    try {
      final user = FirebaseService.currentUser;
      if (user != null) {
        final userDoc = await FirebaseService.firestore
            .collection(AppConstants.usersCollection)
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          setState(() {
            _adminName = userData['name'] ?? 'Admin';
            _adminProfileImageUrl = userData['profileImageUrl'];
            _isLoading = false;
          });
        } else {
          setState(() {
            _adminName = 'Admin';
            _adminProfileImageUrl = null;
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

  Future<void> _loadStatistics() async {
    try {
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

      final pendingReviewsSnapshot = await FirebaseService.firestore
          .collection(AppConstants.reviewsCollection)
          .where('approved', isEqualTo: false)
          .get();

      int activeCities = 0;
      for (var doc in citiesSnapshot.docs) {
        final data = doc.data();
        if (data['status'] == 'active' || data['status'] == null) {
          activeCities++;
        }
      }

      int activeAttractions = 0;
      for (var doc in attractionsSnapshot.docs) {
        final data = doc.data();
        if (data['status'] == 'active' || data['status'] == null) {
          activeAttractions++;
        }
      }

      int activeUsers = 0;
      for (var doc in usersSnapshot.docs) {
        final data = doc.data();
        if (data['status'] != 'blocked') {
          activeUsers++;
        }
      }

      setState(() {
        _totalUsers = usersSnapshot.docs.length;
        _activeUsers = activeUsers;
        _totalCities = citiesSnapshot.docs.length;
        _activeCities = activeCities;
        _totalAttractions = attractionsSnapshot.docs.length;
        _activeAttractions = activeAttractions;
        _totalReviews = reviewsSnapshot.docs.length;
        _pendingReviews = pendingReviewsSnapshot.docs.length;
      });
    } catch (e) {
      // Handle error silently
    }
  }

  void _showLiveChatDialog() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(isMobile ? 0 : 24),
        ),
        insetPadding: isMobile ? EdgeInsets.zero : const EdgeInsets.all(24),
        child: Container(
          width: isMobile ? screenWidth : 900,
          height: isMobile ? MediaQuery.of(context).size.height : 700,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(isMobile ? 0 : 24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, AppTheme.veryLightBlue.withOpacity(0.3)],
            ),
          ),
          child: Column(
            children: [
              // Enhanced Header
              Container(
                padding: EdgeInsets.all(isMobile ? 12 : 16),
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
                    Container(
                          padding: EdgeInsets.all(isMobile ? 8 : 10),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.chat_bubble_rounded,
                            color: Colors.white,
                            size: isMobile ? 20 : 24,
                          ),
                        )
                        .animate()
                        .scale(
                          begin: const Offset(0.8, 0.8),
                          end: const Offset(1, 1),
                          duration: 500.ms,
                        )
                        .rotate(begin: -0.1, end: 0, duration: 500.ms),
                    SizedBox(width: isMobile ? 10 : 12),
                    Expanded(
                      child: Text(
                        'Chat with Users',
                        style: TextStyle(
                          fontSize: isMobile ? 18 : 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        color: Colors.white,
                        size: isMobile ? 20 : 24,
                      ),
                      padding: EdgeInsets.all(isMobile ? 4 : 8),
                      constraints: BoxConstraints(
                        minWidth: isMobile ? 36 : 48,
                        minHeight: isMobile ? 36 : 48,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              SizedBox(height: isMobile ? 12 : 16),

              // Users List and Chat Area
              Expanded(
                child: isMobile
                    ? _buildUsersList(isMobile, screenWidth)
                    : Row(
                        children: [
                          // Users List
                          Flexible(
                            flex: 0,
                            child: Container(
                              width: 320,
                              margin: const EdgeInsets.only(left: 16, right: 8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: _buildUsersListContent(isMobile),
                            ),
                          ),
                          // Chat Instructions
                          Expanded(
                            child: Container(
                              margin: const EdgeInsets.only(right: 16, left: 8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                          padding: const EdgeInsets.all(24),
                                          decoration: BoxDecoration(
                                            color: AppTheme.primaryBlue
                                                .withOpacity(0.1),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            Icons.chat_bubble_outline_rounded,
                                            size: 80,
                                            color: AppTheme.primaryBlue
                                                .withOpacity(0.6),
                                          ),
                                        )
                                        .animate(
                                          onPlay: (controller) =>
                                              controller.repeat(reverse: true),
                                        )
                                        .scale(
                                          begin: const Offset(0.95, 0.95),
                                          end: const Offset(1.05, 1.05),
                                          duration: 2000.ms,
                                          curve: Curves.easeInOut,
                                        ),
                                    const SizedBox(height: 32),
                                    Text(
                                          'Select a user to start chatting',
                                          style: TextStyle(
                                            fontSize: 20,
                                            color: Colors.grey[800],
                                            fontWeight: FontWeight.bold,
                                          ),
                                        )
                                        .animate()
                                        .fadeIn(duration: 600.ms, delay: 200.ms)
                                        .slideY(
                                          begin: 0.2,
                                          end: 0,
                                          duration: 600.ms,
                                          delay: 200.ms,
                                        ),
                                    const SizedBox(height: 12),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 32,
                                      ),
                                      child: Text(
                                        'Choose a user from the list to view and send messages',
                                        style: TextStyle(
                                          fontSize: 15,
                                          color: Colors.grey[600],
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ).animate().fadeIn(
                                      duration: 600.ms,
                                      delay: 400.ms,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUsersList(bool isMobile, double screenWidth) {
    return Container(
      width: screenWidth,
      decoration: BoxDecoration(color: Colors.white),
      child: _buildUsersListContent(isMobile),
    );
  }

  Widget _buildUsersListContent(bool isMobile) {
    return Column(
      children: [
        // Search Bar
        Padding(
          padding: EdgeInsets.all(isMobile ? 12 : 14),
          child:
              Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.grey.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Search users...',
                        hintStyle: TextStyle(
                          color: Colors.grey[500],
                          fontSize: isMobile ? 14 : 15,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: Colors.grey[600],
                          size: isMobile ? 20 : 22,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 14 : 16,
                          vertical: isMobile ? 12 : 14,
                        ),
                      ),
                      style: TextStyle(fontSize: isMobile ? 14 : 15),
                    ),
                  )
                  .animate()
                  .fadeIn(duration: 400.ms)
                  .slideY(begin: -0.2, end: 0, duration: 500.ms),
        ),
        Divider(height: 1, thickness: 1, color: Colors.grey.withOpacity(0.1)),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: ChatService.getAdminChatsStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(color: AppTheme.primaryBlue),
                );
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryBlue.withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 56,
                                color: AppTheme.primaryBlue.withOpacity(0.6),
                              ),
                            )
                            .animate()
                            .scale(
                              begin: const Offset(0.8, 0.8),
                              end: const Offset(1, 1),
                              duration: 600.ms,
                            )
                            .fadeIn(duration: 400.ms),
                        const SizedBox(height: 20),
                        Text(
                              'No chats yet',
                              style: TextStyle(
                                color: Colors.grey[700],
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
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
                        const SizedBox(height: 8),
                        Text(
                          'Start chatting with users',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ).animate().fadeIn(duration: 400.ms, delay: 300.ms),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: EdgeInsets.symmetric(
                  vertical: isMobile ? 4 : 6,
                  horizontal: isMobile ? 8 : 10,
                ),
                itemCount: snapshot.data!.docs.length,
                itemBuilder: (context, index) {
                  final chatDoc = snapshot.data!.docs[index];
                  final chatData = chatDoc.data() as Map<String, dynamic>;
                  final userId = chatData['userId'] ?? '';

                  return StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseService.firestore
                        .collection('users')
                        .doc(userId)
                        .snapshots(),
                    builder: (context, userSnapshot) {
                      if (!userSnapshot.hasData) {
                        return const SizedBox.shrink();
                      }

                      final userData =
                          userSnapshot.data!.data() as Map<String, dynamic>?;
                      final userName = userData?['name'] ?? 'User';
                      final userEmail = userData?['email'] ?? '';
                      final isOnline = userData?['isOnline'] ?? false;
                      final lastSeen = userData?['lastSeen'] as Timestamp?;
                      final lastMessage = chatData['lastMessage'] ?? '';
                      final lastMessageTime =
                          chatData['lastMessageTime'] as Timestamp?;
                      final unreadCount = chatData['unreadCount'] ?? 0;

                      return _buildAnimatedChatListItem(
                        userName: userName,
                        userEmail: userEmail,
                        lastMessage: lastMessage,
                        lastMessageTime: lastMessageTime,
                        lastSeen: lastSeen,
                        isOnline: isOnline,
                        unreadCount: unreadCount,
                        index: index,
                        onTap: () {
                          _showUserChatDialog(userId, userName, chatDoc.id);
                        },
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAnimatedChatListItem({
    required String userName,
    required String userEmail,
    required String lastMessage,
    Timestamp? lastMessageTime,
    Timestamp? lastSeen,
    required bool isOnline,
    required int unreadCount,
    required int index,
    required VoidCallback onTap,
  }) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    String getLastSeenText() {
      if (isOnline) return 'Online';

      if (lastSeen == null) return 'Offline';

      final now = DateTime.now();
      final seen = lastSeen.toDate();
      final difference = now.difference(seen);

      if (difference.inMinutes < 1) return 'Just now';
      if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
      if (difference.inHours < 24) return '${difference.inHours}h ago';
      if (difference.inDays < 7) return '${difference.inDays}d ago';

      return DateFormat('MMM dd').format(seen);
    }

    String getLastMessageTimeText() {
      if (lastMessageTime == null) return '';

      final now = DateTime.now();
      final messageTime = lastMessageTime.toDate();
      final difference = now.difference(messageTime);

      if (difference.inDays == 0) {
        return DateFormat('h:mm a').format(messageTime);
      } else if (difference.inDays == 1) {
        return 'Yesterday';
      } else if (difference.inDays < 7) {
        return DateFormat('EEE').format(messageTime);
      } else {
        return DateFormat('MMM dd').format(messageTime);
      }
    }

    return Container(
          margin: EdgeInsets.symmetric(
            horizontal: isMobile ? 8 : 10,
            vertical: isMobile ? 5 : 6,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.withOpacity(0.15), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              splashColor: AppTheme.primaryBlue.withOpacity(0.1),
              highlightColor: AppTheme.primaryBlue.withOpacity(0.05),
              child: Padding(
                padding: EdgeInsets.all(isMobile ? 10 : 12),
                child: Row(
                  children: [
                    // Profile Avatar with Online Status
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: isMobile ? 50 : 56,
                          height: isMobile ? 50 : 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppTheme.primaryBlue,
                                AppTheme.primaryBlue.withOpacity(0.8),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primaryBlue.withOpacity(0.25),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              userName.isNotEmpty
                                  ? userName[0].toUpperCase()
                                  : 'U',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isMobile ? 21 : 24,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                        // Online Status Indicator
                        if (isOnline)
                          Positioned(
                            right: -1,
                            bottom: -1,
                            child:
                                Container(
                                      width: isMobile ? 14 : 16,
                                      height: isMobile ? 14 : 16,
                                      decoration: BoxDecoration(
                                        color: Colors.green,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: isMobile ? 2.5 : 3,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.green.withOpacity(
                                              0.5,
                                            ),
                                            blurRadius: 4,
                                            spreadRadius: 1,
                                          ),
                                        ],
                                      ),
                                    )
                                    .animate(
                                      onPlay: (controller) =>
                                          controller.repeat(reverse: true),
                                    )
                                    .scale(
                                      begin: const Offset(1, 1),
                                      end: const Offset(1.2, 1.2),
                                      duration: 1500.ms,
                                      curve: Curves.easeInOut,
                                    ),
                          ),
                      ],
                    ),
                    SizedBox(width: isMobile ? 10 : 12),
                    // User Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Name and Time Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  userName,
                                  style: TextStyle(
                                    fontSize: isMobile ? 15 : 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                    letterSpacing: 0.2,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (lastMessageTime != null) ...[
                                SizedBox(width: isMobile ? 6 : 8),
                                Text(
                                  getLastMessageTimeText(),
                                  style: TextStyle(
                                    fontSize: isMobile ? 11 : 12,
                                    color: Colors.grey[600],
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                          SizedBox(height: isMobile ? 6 : 8),
                          // Last Message and Unread Badge
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Flexible(
                                flex: 1,
                                child: Text(
                                  lastMessage.isNotEmpty
                                      ? lastMessage
                                      : 'No messages yet',
                                  style: TextStyle(
                                    fontSize: isMobile ? 13 : 14,
                                    color: Colors.grey[700],
                                    height: 1.3,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (unreadCount > 0) ...[
                                SizedBox(width: isMobile ? 6 : 8),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isMobile ? 6 : 7,
                                    vertical: isMobile ? 2 : 3,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppTheme.primaryBlue,
                                        AppTheme.primaryBlue.withOpacity(0.8),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppTheme.primaryBlue.withOpacity(
                                          0.4,
                                        ),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 20,
                                  ),
                                  child: Text(
                                    unreadCount > 99 ? '99+' : '$unreadCount',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: isMobile ? 10 : 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          SizedBox(height: isMobile ? 6 : 7),
                          // Online/Last Seen Status
                          Row(
                            children: [
                              Container(
                                width: isMobile ? 6 : 7,
                                height: isMobile ? 6 : 7,
                                decoration: BoxDecoration(
                                  color: isOnline
                                      ? Colors.green
                                      : Colors.grey[400],
                                  shape: BoxShape.circle,
                                  boxShadow: isOnline
                                      ? [
                                          BoxShadow(
                                            color: Colors.green.withOpacity(
                                              0.3,
                                            ),
                                            blurRadius: 3,
                                            spreadRadius: 0.5,
                                          ),
                                        ]
                                      : null,
                                ),
                              ),
                              SizedBox(width: isMobile ? 5 : 6),
                              Flexible(
                                child: Text(
                                  getLastSeenText(),
                                  style: TextStyle(
                                    fontSize: isMobile ? 11 : 12,
                                    color: isOnline
                                        ? Colors.green[700]
                                        : Colors.grey[600],
                                    fontWeight: isOnline
                                        ? FontWeight.w600
                                        : FontWeight.normal,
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
                  ],
                ),
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 300.ms, delay: (index * 50).ms)
        .slideX(begin: -0.1, end: 0, duration: 400.ms, delay: (index * 50).ms)
        .scale(
          begin: const Offset(0.95, 0.95),
          end: const Offset(1, 1),
          duration: 400.ms,
          delay: (index * 50).ms,
        );
  }

  void _showUserChatDialog(String userId, String userName, String chatId) {
    final messageController = TextEditingController();
    final scrollController = ScrollController();
    bool isSending = false;
    final adminId = FirebaseService.currentUser?.uid ?? 'admin';
    final adminName = _adminName ?? 'Admin';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final screenWidth = MediaQuery.of(context).size.width;
              final screenHeight = MediaQuery.of(context).size.height;
              final isMobile = screenWidth < 600;
              final isTablet = screenWidth >= 600 && screenWidth < 1024;

              final dialogWidth = isMobile
                  ? screenWidth * 0.95
                  : isTablet
                  ? 700.0
                  : 600.0;
              final dialogHeight = isMobile
                  ? screenHeight * 0.85
                  : isTablet
                  ? 750.0
                  : 700.0;

              return Container(
                width: dialogWidth,
                height: dialogHeight,
                constraints: BoxConstraints(
                  maxWidth: isMobile ? screenWidth * 0.95 : 800,
                  maxHeight: isMobile ? screenHeight * 0.9 : 800,
                ),
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                child: Column(
                  children: [
                    // Header
                    Container(
                      padding: EdgeInsets.all(isMobile ? 12 : 16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.primaryBlue,
                            AppTheme.primaryBlue.withOpacity(0.8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.person_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  userName,
                                  style: TextStyle(
                                    fontSize: isMobile ? 17 : 19,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: Colors.green[400],
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.green.withOpacity(
                                              0.5,
                                            ),
                                            blurRadius: 4,
                                            spreadRadius: 1,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Online',
                                      style: TextStyle(
                                        fontSize: isMobile ? 12 : 13,
                                        color: Colors.white.withOpacity(0.9),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                            ),
                            iconSize: isMobile ? 22 : 24,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 36,
                            ),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: isMobile ? 16 : 20),

                    // Messages Area
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.all(16),
                        child: StreamBuilder<QuerySnapshot>(
                          stream: ChatService.getMessagesStream(chatId),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }

                            // Mark messages as read when chat opens (only once)
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              ChatService.markMessagesAsRead(chatId, adminId);
                            });

                            if (!snapshot.hasData ||
                                snapshot.data!.docs.isEmpty) {
                              return Center(
                                child: Text(
                                  'No messages yet. Start the conversation!',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              );
                            }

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
                                final messageData =
                                    messageDoc.data() as Map<String, dynamic>;
                                final senderRole =
                                    messageData['senderRole'] ?? 'user';
                                final isAdmin = senderRole == 'admin';
                                final message = messageData['message'] ?? '';
                                final senderName =
                                    messageData['senderName'] ?? '';
                                final timestamp =
                                    messageData['timestamp'] as Timestamp?;
                                final isRead = messageData['read'] ?? false;
                                final messageType =
                                    messageData['messageType'] ?? 'text';
                                final imageUrl =
                                    messageData['imageUrl'] as String?;
                                final fileUrl =
                                    messageData['fileUrl'] as String?;
                                final fileName =
                                    messageData['fileName'] as String?;
                                final fileType =
                                    messageData['fileType'] as String?;

                                // Responsive message width
                                final screenWidth = MediaQuery.of(
                                  context,
                                ).size.width;
                                final isMobile = screenWidth < 600;
                                final maxMessageWidth = isMobile
                                    ? screenWidth * 0.7
                                    : 300.0;

                                return Align(
                                  alignment: isAdmin
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft,
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isAdmin
                                          ? AppTheme.primaryBlue
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.1,
                                          ),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    constraints: BoxConstraints(
                                      maxWidth: maxMessageWidth,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          senderName,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: isAdmin
                                                ? Colors.white70
                                                : Colors.grey[600],
                                          ),
                                        ),
                                        const SizedBox(height: 4),

                                        // Image Message
                                        if (messageType == 'image' &&
                                            imageUrl != null)
                                          _buildAdminImageMessage(
                                            imageUrl,
                                            isAdmin,
                                          )
                                        // Video Message
                                        else if (messageType == 'video' &&
                                            fileUrl != null)
                                          _buildAdminVideoMessage(
                                            fileUrl,
                                            fileName ?? 'Video',
                                            isAdmin,
                                          )
                                        // File Message
                                        else if (messageType == 'file' &&
                                            fileUrl != null)
                                          _buildAdminFileMessage(
                                            fileUrl,
                                            fileName ?? 'File',
                                            fileType ?? 'file',
                                            isAdmin,
                                          )
                                        // Text Message
                                        else if (message.isNotEmpty)
                                          Text(
                                            message,
                                            style: TextStyle(
                                              fontSize: 15,
                                              color: isAdmin
                                                  ? Colors.white
                                                  : Colors.black87,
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
                                                  color: isAdmin
                                                      ? Colors.white70
                                                      : Colors.grey[500],
                                                ),
                                              ),
                                            if (isAdmin) ...[
                                              const SizedBox(width: 4),
                                              Icon(
                                                Icons.done_all,
                                                size: 14,
                                                color: isRead
                                                    ? Colors.white
                                                    : Colors.white70,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ),
                    SizedBox(height: isMobile ? 12 : 16),

                    // Message Input
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Attachment Button
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: IconButton(
                            icon: Icon(
                              Icons.attach_file_rounded,
                              color: AppTheme.primaryBlue,
                              size: isMobile ? 20 : 22,
                            ),
                            onPressed: isSending
                                ? null
                                : () => _showAdminAttachmentOptions(
                                    context,
                                    chatId,
                                    adminId,
                                    adminName,
                                    messageController,
                                    setDialogState,
                                    isSending,
                                  ),
                            tooltip: 'Attach file or image',
                            padding: EdgeInsets.all(isMobile ? 8 : 10),
                            constraints: const BoxConstraints(
                              minWidth: 40,
                              minHeight: 40,
                            ),
                          ),
                        ),
                        SizedBox(width: isMobile ? 8 : 10),
                        Expanded(
                          child: TextField(
                            controller: messageController,
                            decoration: InputDecoration(
                              hintText: 'Type your message...',
                              hintStyle: TextStyle(
                                color: Colors.grey[500],
                                fontSize: isMobile ? 14 : 15,
                              ),
                              filled: true,
                              fillColor: Colors.grey[50],
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: Colors.grey[300]!,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: Colors.grey[300]!,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(
                                  color: AppTheme.primaryBlue,
                                  width: 2,
                                ),
                              ),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: isMobile ? 14 : 16,
                                vertical: isMobile ? 10 : 12,
                              ),
                            ),
                            style: TextStyle(fontSize: isMobile ? 14 : 15),
                            maxLines: null,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (value) async {
                              if (value.isNotEmpty && !isSending) {
                                setDialogState(() {
                                  isSending = true;
                                });
                                try {
                                  await ChatService.sendMessage(
                                    chatId: chatId,
                                    senderId: adminId,
                                    senderName: adminName,
                                    senderRole: 'admin',
                                    message: value,
                                  );
                                  messageController.clear();
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Error: ${e.toString()}'),
                                      ),
                                    );
                                  }
                                }
                                setDialogState(() {
                                  isSending = false;
                                });
                              }
                            },
                          ),
                        ),
                        SizedBox(width: isMobile ? 8 : 12),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppTheme.primaryBlue,
                                AppTheme.primaryBlue.withOpacity(0.8),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primaryBlue.withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: IconButton(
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
                                      size: isMobile ? 20 : 22,
                                    ),
                              padding: EdgeInsets.all(isMobile ? 8 : 10),
                              constraints: const BoxConstraints(
                                minWidth: 44,
                                minHeight: 44,
                              ),
                              onPressed: isSending
                                  ? null
                                  : () async {
                                      if (messageController.text.isNotEmpty) {
                                        setDialogState(() {
                                          isSending = true;
                                        });
                                        try {
                                          await ChatService.sendMessage(
                                            chatId: chatId,
                                            senderId: adminId,
                                            senderName: adminName,
                                            senderRole: 'admin',
                                            message: messageController.text,
                                          );
                                          messageController.clear();
                                        } catch (e) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Error: ${e.toString()}',
                                                ),
                                              ),
                                            );
                                          }
                                        }
                                        setDialogState(() {
                                          isSending = false;
                                        });
                                      }
                                    },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _showAdminAttachmentOptions(
    BuildContext context,
    String chatId,
    String adminId,
    String adminName,
    TextEditingController messageController,
    StateSetter setDialogState,
    bool isSending,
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildAdminAttachmentOption(
                  context,
                  icon: Icons.image_rounded,
                  label: 'Photo',
                  color: Colors.blue,
                  onTap: () {
                    Navigator.pop(context);
                    _pickAndSendImageAsAdmin(
                      context,
                      chatId,
                      adminId,
                      adminName,
                      messageController,
                      setDialogState,
                      isSending,
                    );
                  },
                ),
                _buildAdminAttachmentOption(
                  context,
                  icon: Icons.camera_alt_rounded,
                  label: 'Camera',
                  color: Colors.green,
                  onTap: () {
                    Navigator.pop(context);
                    _pickAndSendImageFromCameraAsAdmin(
                      context,
                      chatId,
                      adminId,
                      adminName,
                      messageController,
                      setDialogState,
                      isSending,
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

  Widget _buildAdminAttachmentOption(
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

  Future<void> _pickAndSendImageAsAdmin(
    BuildContext context,
    String chatId,
    String adminId,
    String adminName,
    TextEditingController messageController,
    StateSetter setDialogState,
    bool isSending,
  ) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (image == null) return;

      await _uploadAndSendImageAsAdmin(
        context,
        File(image.path),
        chatId,
        adminId,
        adminName,
        messageController,
        setDialogState,
        isSending,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _pickAndSendImageFromCameraAsAdmin(
    BuildContext context,
    String chatId,
    String adminId,
    String adminName,
    TextEditingController messageController,
    StateSetter setDialogState,
    bool isSending,
  ) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );

      if (image == null) return;

      await _uploadAndSendImageAsAdmin(
        context,
        File(image.path),
        chatId,
        adminId,
        adminName,
        messageController,
        setDialogState,
        isSending,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error taking photo: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _uploadAndSendImageAsAdmin(
    BuildContext context,
    File imageFile,
    String chatId,
    String adminId,
    String adminName,
    TextEditingController messageController,
    StateSetter setDialogState,
    bool isSending,
  ) async {
    setDialogState(() {
      isSending = true;
    });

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
        fileName: 'chat_${adminId}_${DateTime.now().millisecondsSinceEpoch}',
      );

      if (imageUrl == null) {
        throw Exception('Failed to upload image');
      }

      // Send message with image
      await ChatService.sendMessage(
        chatId: chatId,
        senderId: adminId,
        senderName: adminName,
        senderRole: 'admin',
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
      setDialogState(() {
        isSending = false;
      });
    }
  }

  Future<void> _pickAndSendFileAsAdmin(
    BuildContext context,
    String chatId,
    String adminId,
    String adminName,
    TextEditingController messageController,
    StateSetter setDialogState,
    bool isSending,
  ) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );

      if (result == null || result.files.single.path == null) return;

      final filePath = result.files.single.path!;
      final fileName = result.files.single.name;
      final fileExtension = result.files.single.extension ?? 'file';

      await _uploadAndSendFileAsAdmin(
        context,
        File(filePath),
        fileName,
        fileExtension,
        chatId,
        adminId,
        adminName,
        messageController,
        setDialogState,
        isSending,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking file: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _uploadAndSendFileAsAdmin(
    BuildContext context,
    File file,
    String fileName,
    String fileType,
    String chatId,
    String adminId,
    String adminName,
    TextEditingController messageController,
    StateSetter setDialogState,
    bool isSending,
  ) async {
    setDialogState(() {
      isSending = true;
    });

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
      final fileUrl = await _uploadFileToStorageAsAdmin(file, fileName);

      // Send message with file
      await ChatService.sendMessage(
        chatId: chatId,
        senderId: adminId,
        senderName: adminName,
        senderRole: 'admin',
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
      setDialogState(() {
        isSending = false;
      });
    }
  }

  Future<String> _uploadFileToStorageAsAdmin(File file, String fileName) async {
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

  Future<void> _pickAndSendVideoAsAdmin(
    BuildContext context,
    String chatId,
    String adminId,
    String adminName,
    TextEditingController messageController,
    StateSetter setDialogState,
    bool isSending,
  ) async {
    try {
      final XFile? video = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
      );

      if (video == null) return;

      await _uploadAndSendVideoAsAdmin(
        context,
        File(video.path),
        video.name,
        chatId,
        adminId,
        adminName,
        messageController,
        setDialogState,
        isSending,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking video: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _uploadAndSendVideoAsAdmin(
    BuildContext context,
    File videoFile,
    String fileName,
    String chatId,
    String adminId,
    String adminName,
    TextEditingController messageController,
    StateSetter setDialogState,
    bool isSending,
  ) async {
    setDialogState(() {
      isSending = true;
    });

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
                Expanded(child: Text('Uploading video...')),
              ],
            ),
            duration: Duration(seconds: 10),
          ),
        );
      }

      // Upload video to Cloudinary
      final videoBytes = await videoFile.readAsBytes();
      final videoUrl = await CloudinaryService().uploadFile(
        fileBytes: videoBytes,
        folder: 'chat_videos',
        fileName: 'chat_${adminId}_${DateTime.now().millisecondsSinceEpoch}',
        resourceType: 'video',
      );

      if (videoUrl == null) {
        throw Exception('Failed to upload video');
      }

      // Send message with video
      await ChatService.sendMessage(
        chatId: chatId,
        senderId: adminId,
        senderName: adminName,
        senderRole: 'admin',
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
      setDialogState(() {
        isSending = false;
      });
    }
  }

  Widget _buildAdminImageMessage(String imageUrl, bool isAdmin) {
    // Responsive image size - need context
    return Builder(
      builder: (context) {
        final screenWidth = MediaQuery.of(context).size.width;
        final isMobile = screenWidth < 600;
        final imageSize = isMobile ? screenWidth * 0.6 : 250.0;

        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: GestureDetector(
            onTap: () {
              _showAdminFullScreenImage(context, imageUrl);
            },
            child: Image.network(
              imageUrl,
              width: imageSize,
              height: imageSize,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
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
      },
    );
  }

  void _showAdminFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => _AdminFullScreenImageScreen(imageUrl: imageUrl),
        fullscreenDialog: true,
      ),
    );
  }

  Widget _buildAdminVideoMessage(
    String videoUrl,
    String fileName,
    bool isAdmin,
  ) {
    // Responsive video size - need context
    return Builder(
      builder: (context) {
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
              // Video thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: videoWidth,
                  height: 200,
                  color: Colors.black,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.play_circle_filled,
                        color: isAdmin ? Colors.white : Colors.white,
                        size: 60,
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          fileName,
                          style: TextStyle(color: Colors.white, fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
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
                    onTap: () async {
                      // Open video URL - can use url_launcher or video_player
                      try {
                        if (await canLaunchUrl(Uri.parse(videoUrl))) {
                          await launchUrl(
                            Uri.parse(videoUrl),
                            mode: LaunchMode.externalApplication,
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Error opening video: ${e.toString()}',
                              ),
                            ),
                          );
                        }
                      }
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
      },
    );
  }

  Widget _buildAdminFileMessage(
    String fileUrl,
    String fileName,
    String fileType,
    bool isAdmin,
  ) {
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
          color: isAdmin ? Colors.white.withOpacity(0.2) : Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isAdmin ? Colors.white.withOpacity(0.3) : Colors.grey[300]!,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(fileIcon, color: isAdmin ? Colors.white : fileColor, size: 24),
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
                      color: isAdmin ? Colors.white : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    fileType.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      color: isAdmin ? Colors.white70 : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.download_rounded,
              color: isAdmin ? Colors.white70 : Colors.grey[600],
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  void _handleLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.logout, color: Colors.red, size: 28),
            const SizedBox(width: 12),
            const Text('Logout'),
          ],
        ),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true && mounted) {
      await FirebaseService.auth.signOut();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.login,
          (route) => false,
        );
      }
    }
  }

  // Responsive helper methods
  bool _isMobile(double width) => width < 600;
  bool _isTablet(double width) => width >= 600 && width < 1024;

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

  double _getIconSize(
    double width, {
    required double mobile,
    required double tablet,
    required double desktop,
  }) {
    if (_isMobile(width)) return mobile;
    if (_isTablet(width)) return tablet;
    return desktop;
  }

  double _getPadding(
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
    final isMobile = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1024;
    final isDesktop = screenWidth >= 1024;

    return Scaffold(
      backgroundColor: AppTheme.veryLightBlue,
      drawer: _buildDrawer(),
      bottomNavigationBar: const AdminBottomAppBar(
        currentRoute: AppRoutes.adminDashboard,
      ),
      body: _isLoading
          ? Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppTheme.primaryBlue,
                    ),
                  ),
                )
                .animate()
                .fadeIn(duration: 300.ms)
                .scale(
                  begin: const Offset(0.8, 0.8),
                  end: const Offset(1, 1),
                  duration: 500.ms,
                )
          : Stack(
              children: [
                // Animated Background
                _buildAnimatedBackground(screenWidth),
                // Dashboard Content
                _buildDashboard(isTablet, screenWidth, isMobile, isDesktop),
              ],
            ),
    );
  }

  // Animated Background with floating particles
  Widget _buildAnimatedBackground(double screenWidth) {
    final screenHeight = MediaQuery.of(context).size.height;

    return AnimatedBuilder(
      animation: _backgroundController,
      builder: (context, child) {
        return Stack(
          children: [
            // Animated gradient background
            AnimatedBuilder(
              animation: _gradientController,
              builder: (context, child) {
                return Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppTheme.veryLightBlue,
                        AppTheme.veryLightBlue.withValues(alpha: 0.95),
                        AppTheme.lightBlue.withValues(alpha: 0.3),
                        AppTheme.veryLightBlue,
                      ],
                      stops: [
                        0.0,
                        _gradientController.value * 0.5,
                        _gradientController.value,
                        1.0,
                      ],
                    ),
                  ),
                );
              },
            ),
            // Floating animated circles
            ...List.generate(6, (index) {
              final offset = _backgroundController.value * 2 * 3.14159;
              final animationValue = (offset + (index * 0.5)) % (2 * 3.14159);
              final xOffset = (screenWidth * 0.2 * index) % screenWidth;
              final yOffset =
                  100 + (index * 80) + (30 * (animationValue / (2 * 3.14159)));

              return Positioned(
                left:
                    xOffset +
                    (20 * (0.5 - (animationValue / (2 * 3.14159))).abs()),
                top: yOffset % (screenHeight + 200),
                child:
                    Container(
                          width: 120 + (index * 20),
                          height: 120 + (index * 20),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppTheme.primaryBlue.withValues(
                                  alpha: 0.08 - (index * 0.01),
                                ),
                                AppTheme.primaryBlue.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        )
                        .animate(onPlay: (controller) => controller.repeat())
                        .scale(
                          begin: const Offset(0.8, 0.8),
                          end: const Offset(1.2, 1.2),
                          duration: (3000 + index * 300).ms,
                          curve: Curves.easeInOut,
                        )
                        .then()
                        .scale(
                          begin: const Offset(1.2, 1.2),
                          end: const Offset(0.8, 0.8),
                          duration: (3000 + index * 300).ms,
                          curve: Curves.easeInOut,
                        ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildDashboard(
    bool isTablet,
    double screenWidth,
    bool isMobile,
    bool isDesktop,
  ) {
    return CustomScrollView(
      slivers: [
        // Enhanced App Bar
        SliverAppBar(
          expandedHeight: isMobile
              ? 180.0
              : isTablet
              ? 220.0
              : 240.0,
          floating: false,
          pinned: true,
          elevation: 0,
          backgroundColor: AppTheme.primaryBlue,
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(
                Icons.menu_rounded,
                color: Colors.white,
                size: 28,
              ),
              onPressed: () {
                Scaffold.of(context).openDrawer();
              },
              tooltip: 'Open menu',
            ),
          ),
          flexibleSpace: FlexibleSpaceBar(
            background: AnimatedBuilder(
              animation: _gradientController,
              builder: (context, child) {
                return Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppTheme.primaryBlue,
                        AppTheme.lightBlue,
                        AppTheme.primaryBlue.withValues(
                          alpha: 0.9 - (_gradientController.value * 0.1),
                        ),
                        AppTheme.lightBlue.withValues(alpha: 0.8),
                      ],
                      stops: [
                        0.0,
                        0.4 + (_gradientController.value * 0.2),
                        0.7 + (_gradientController.value * 0.1),
                        1.0,
                      ],
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Animated decorative circles
                      Positioned(
                        top: -50 + (20 * _gradientController.value),
                        right: -50 + (15 * (1 - _gradientController.value)),
                        child:
                            Container(
                                  width: 200,
                                  height: 200,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        Colors.white.withValues(
                                          alpha:
                                              0.15 -
                                              (_gradientController.value *
                                                  0.05),
                                        ),
                                        Colors.white.withValues(alpha: 0.0),
                                      ],
                                    ),
                                  ),
                                )
                                .animate(
                                  onPlay: (controller) => controller.repeat(),
                                )
                                .scale(
                                  begin: const Offset(0.9, 0.9),
                                  end: const Offset(1.1, 1.1),
                                  duration: 4000.ms,
                                  curve: Curves.easeInOut,
                                )
                                .then()
                                .scale(
                                  begin: const Offset(1.1, 1.1),
                                  end: const Offset(0.9, 0.9),
                                  duration: 4000.ms,
                                  curve: Curves.easeInOut,
                                ),
                      ),
                      Positioned(
                        bottom: -30 - (10 * _gradientController.value),
                        left: -30 + (10 * (1 - _gradientController.value)),
                        child:
                            Container(
                                  width: 150,
                                  height: 150,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        Colors.white.withValues(
                                          alpha:
                                              0.12 -
                                              (_gradientController.value *
                                                  0.04),
                                        ),
                                        Colors.white.withValues(alpha: 0.0),
                                      ],
                                    ),
                                  ),
                                )
                                .animate(
                                  onPlay: (controller) => controller.repeat(),
                                )
                                .scale(
                                  begin: const Offset(1.0, 1.0),
                                  end: const Offset(1.15, 1.15),
                                  duration: 3500.ms,
                                  curve: Curves.easeInOut,
                                )
                                .then()
                                .scale(
                                  begin: const Offset(1.15, 1.15),
                                  end: const Offset(1.0, 1.0),
                                  duration: 3500.ms,
                                  curve: Curves.easeInOut,
                                ),
                      ),
                      // Content
                      Padding(
                        padding: const EdgeInsets.only(
                          left: 20,
                          bottom: 20,
                          right: 20,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Builder(
                                      builder: (context) {
                                        final screenWidth = MediaQuery.of(
                                          context,
                                        ).size.width;
                                        final iconSize = _getIconSize(
                                          screenWidth,
                                          mobile: 24,
                                          tablet: 26,
                                          desktop: 28,
                                        );
                                        final iconPadding = _getPadding(
                                          screenWidth,
                                          mobile: 10,
                                          tablet: 11,
                                          desktop: 12,
                                        );

                                        return Container(
                                          padding: EdgeInsets.all(iconPadding),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.2,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.admin_panel_settings,
                                            color: Colors.white,
                                            size: iconSize,
                                          ),
                                        );
                                      },
                                    )
                                    .animate()
                                    .fadeIn(duration: 600.ms)
                                    .scale(
                                      begin: const Offset(0.8, 0.8),
                                      end: const Offset(1, 1),
                                      duration: 700.ms,
                                    ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Builder(
                                    builder: (context) {
                                      final screenWidth = MediaQuery.of(
                                        context,
                                      ).size.width;
                                      final welcomeFontSize = _getFontSize(
                                        screenWidth,
                                        mobile: 13,
                                        tablet: 15,
                                        desktop: 16,
                                      );
                                      final nameFontSize = _getFontSize(
                                        screenWidth,
                                        mobile: 22,
                                        tablet: 25,
                                        desktop: 28,
                                      );

                                      return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                                'Welcome back,',
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.9),
                                                  fontSize: welcomeFontSize,
                                                  fontWeight: FontWeight.w400,
                                                ),
                                              )
                                              .animate()
                                              .fadeIn(
                                                duration: 600.ms,
                                                delay: 100.ms,
                                              )
                                              .slideX(
                                                begin: -0.2,
                                                end: 0,
                                                duration: 700.ms,
                                                delay: 100.ms,
                                              ),
                                          const SizedBox(height: 4),
                                          Text(
                                                _adminName ?? 'Admin',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: nameFontSize,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              )
                                              .animate()
                                              .fadeIn(
                                                duration: 600.ms,
                                                delay: 200.ms,
                                              )
                                              .slideX(
                                                begin: -0.2,
                                                end: 0,
                                                duration: 700.ms,
                                                delay: 200.ms,
                                              ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            titlePadding: EdgeInsets.zero,
          ),
          actions: [
            Container(
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.notifications_outlined),
                color: Colors.white,
                onPressed: () {
                  Navigator.pushNamed(
                    context,
                    AppRoutes.adminNotificationManagement,
                  );
                },
              ),
            ),
            Container(
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.logout),
                color: Colors.white,
                onPressed: _handleLogout,
              ),
            ),
          ],
        ),

        // Statistics Cards with better design
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(isTablet ? 24.0 : 16.0),
            child: Column(
              children: [
                // Section Title
                Builder(
                  builder: (context) {
                    final screenWidth = MediaQuery.of(context).size.width;
                    final titleFontSize = _getFontSize(
                      screenWidth,
                      mobile: 20,
                      tablet: 22,
                      desktop: 24,
                    );
                    final barHeight = _getPadding(
                      screenWidth,
                      mobile: 20,
                      tablet: 22,
                      desktop: 24,
                    );

                    return Row(
                      children: [
                        Container(
                              width: 4,
                              height: barHeight,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryBlue,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms)
                            .scaleY(begin: 0, end: 1, duration: 500.ms),
                        const SizedBox(width: 12),
                        Text(
                              'Overview',
                              style: TextStyle(
                                fontSize: titleFontSize,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 100.ms)
                            .slideX(
                              begin: -0.1,
                              end: 0,
                              duration: 500.ms,
                              delay: 100.ms,
                            ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                // Stats Grid
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cardWidth = constraints.maxWidth;
                    final isWide = cardWidth > 600;

                    if (isWide) {
                      return Row(
                        children: [
                          Expanded(
                            child:
                                _buildEnhancedStatCard(
                                      icon: Icons.people_rounded,
                                      title: 'Total Users',
                                      count: _totalUsers,
                                      subtitle: '$_activeUsers Active',
                                      color: Colors.blue,
                                      gradient: [
                                        Colors.blue.shade400,
                                        Colors.blue.shade600,
                                      ],
                                    )
                                    .animate()
                                    .fadeIn(duration: 400.ms, delay: 100.ms)
                                    .slideX(
                                      begin: -0.2,
                                      end: 0,
                                      duration: 500.ms,
                                      delay: 100.ms,
                                    )
                                    .scale(
                                      begin: const Offset(0.9, 0.9),
                                      end: const Offset(1, 1),
                                      duration: 500.ms,
                                      delay: 100.ms,
                                    ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child:
                                _buildEnhancedStatCard(
                                      icon: Icons.location_city_rounded,
                                      title: 'Total Cities',
                                      count: _totalCities,
                                      subtitle: '$_activeCities Active',
                                      color: AppTheme.primaryBlue,
                                      gradient: [
                                        AppTheme.primaryBlue,
                                        const Color(0xFF1E5FCC),
                                      ],
                                    )
                                    .animate()
                                    .fadeIn(duration: 400.ms, delay: 200.ms)
                                    .slideX(
                                      begin: -0.2,
                                      end: 0,
                                      duration: 500.ms,
                                      delay: 200.ms,
                                    )
                                    .scale(
                                      begin: const Offset(0.9, 0.9),
                                      end: const Offset(1, 1),
                                      duration: 500.ms,
                                      delay: 200.ms,
                                    ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child:
                                _buildEnhancedStatCard(
                                      icon: Icons.place_rounded,
                                      title: 'Attractions',
                                      count: _totalAttractions,
                                      subtitle: '$_activeAttractions Active',
                                      color: AppTheme.accentYellow,
                                      gradient: [
                                        AppTheme.accentYellow,
                                        Colors.orange.shade600,
                                      ],
                                    )
                                    .animate()
                                    .fadeIn(duration: 400.ms, delay: 300.ms)
                                    .slideX(
                                      begin: -0.2,
                                      end: 0,
                                      duration: 500.ms,
                                      delay: 300.ms,
                                    )
                                    .scale(
                                      begin: const Offset(0.9, 0.9),
                                      end: const Offset(1, 1),
                                      duration: 500.ms,
                                      delay: 300.ms,
                                    ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child:
                                _buildEnhancedStatCard(
                                      icon: Icons.reviews_rounded,
                                      title: 'Reviews',
                                      count: _totalReviews,
                                      subtitle: '$_pendingReviews Pending',
                                      color: Colors.orange,
                                      gradient: [
                                        Colors.orange.shade400,
                                        Colors.orange.shade600,
                                      ],
                                    )
                                    .animate()
                                    .fadeIn(duration: 400.ms, delay: 400.ms)
                                    .slideX(
                                      begin: -0.2,
                                      end: 0,
                                      duration: 500.ms,
                                      delay: 400.ms,
                                    )
                                    .scale(
                                      begin: const Offset(0.9, 0.9),
                                      end: const Offset(1, 1),
                                      duration: 500.ms,
                                      delay: 400.ms,
                                    ),
                          ),
                        ],
                      );
                    } else {
                      return Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child:
                                    _buildEnhancedStatCard(
                                          icon: Icons.people_rounded,
                                          title: 'Users',
                                          count: _totalUsers,
                                          subtitle: '$_activeUsers Active',
                                          color: Colors.blue,
                                          gradient: [
                                            Colors.blue.shade400,
                                            Colors.blue.shade600,
                                          ],
                                        )
                                        .animate()
                                        .fadeIn(duration: 400.ms, delay: 100.ms)
                                        .slideY(
                                          begin: 0.2,
                                          end: 0,
                                          duration: 500.ms,
                                          delay: 100.ms,
                                        )
                                        .scale(
                                          begin: const Offset(0.9, 0.9),
                                          end: const Offset(1, 1),
                                          duration: 500.ms,
                                          delay: 100.ms,
                                        ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child:
                                    _buildEnhancedStatCard(
                                          icon: Icons.location_city_rounded,
                                          title: 'Cities',
                                          count: _totalCities,
                                          subtitle: '$_activeCities Active',
                                          color: AppTheme.primaryBlue,
                                          gradient: [
                                            AppTheme.primaryBlue,
                                            const Color(0xFF1E5FCC),
                                          ],
                                        )
                                        .animate()
                                        .fadeIn(duration: 400.ms, delay: 200.ms)
                                        .slideY(
                                          begin: 0.2,
                                          end: 0,
                                          duration: 500.ms,
                                          delay: 200.ms,
                                        )
                                        .scale(
                                          begin: const Offset(0.9, 0.9),
                                          end: const Offset(1, 1),
                                          duration: 500.ms,
                                          delay: 200.ms,
                                        ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child:
                                    _buildEnhancedStatCard(
                                          icon: Icons.place_rounded,
                                          title: 'Attractions',
                                          count: _totalAttractions,
                                          subtitle:
                                              '$_activeAttractions Active',
                                          color: AppTheme.accentYellow,
                                          gradient: [
                                            AppTheme.accentYellow,
                                            Colors.orange.shade600,
                                          ],
                                        )
                                        .animate()
                                        .fadeIn(duration: 400.ms, delay: 300.ms)
                                        .slideY(
                                          begin: 0.2,
                                          end: 0,
                                          duration: 500.ms,
                                          delay: 300.ms,
                                        )
                                        .scale(
                                          begin: const Offset(0.9, 0.9),
                                          end: const Offset(1, 1),
                                          duration: 500.ms,
                                          delay: 300.ms,
                                        ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child:
                                    _buildEnhancedStatCard(
                                          icon: Icons.reviews_rounded,
                                          title: 'Reviews',
                                          count: _totalReviews,
                                          subtitle: '$_pendingReviews Pending',
                                          color: Colors.orange,
                                          gradient: [
                                            Colors.orange.shade400,
                                            Colors.orange.shade600,
                                          ],
                                        )
                                        .animate()
                                        .fadeIn(duration: 400.ms, delay: 400.ms)
                                        .slideY(
                                          begin: 0.2,
                                          end: 0,
                                          duration: 500.ms,
                                          delay: 400.ms,
                                        )
                                        .scale(
                                          begin: const Offset(0.9, 0.9),
                                          end: const Offset(1, 1),
                                          duration: 500.ms,
                                          delay: 400.ms,
                                        ),
                              ),
                            ],
                          ),
                        ],
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),

        // Quick Actions with better design
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: isTablet ? 24.0 : 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Builder(
                  builder: (context) {
                    final screenWidth = MediaQuery.of(context).size.width;
                    final titleFontSize = _getFontSize(
                      screenWidth,
                      mobile: 20,
                      tablet: 22,
                      desktop: 24,
                    );
                    final barHeight = _getPadding(
                      screenWidth,
                      mobile: 20,
                      tablet: 22,
                      desktop: 24,
                    );

                    return Row(
                      children: [
                        Container(
                              width: 4,
                              height: barHeight,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryBlue,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms)
                            .scaleY(begin: 0, end: 1, duration: 500.ms),
                        const SizedBox(width: 12),
                        Text(
                              'Quick Actions',
                              style: TextStyle(
                                fontSize: titleFontSize,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 100.ms)
                            .slideX(
                              begin: -0.1,
                              end: 0,
                              duration: 500.ms,
                              delay: 100.ms,
                            ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final screenWidth = MediaQuery.of(context).size.width;
                    final isMobile = screenWidth < 600;
                    final isTablet = screenWidth >= 600 && screenWidth < 1024;

                    // Responsive grid columns
                    int crossAxisCount;
                    if (isMobile) {
                      crossAxisCount = 2;
                    } else if (isTablet) {
                      crossAxisCount = 3;
                    } else {
                      crossAxisCount = 4;
                    }

                    // Calculate responsive aspect ratio - adjusted to prevent overflow
                    double aspectRatio;
                    if (isMobile) {
                      aspectRatio =
                          1.8; // More horizontal space for mobile to prevent overflow
                    } else if (isTablet) {
                      aspectRatio = 1.75; // More horizontal space for tablet
                    } else {
                      aspectRatio = 1.7; // More horizontal space for desktop
                    }

                    final spacing = _getPadding(
                      screenWidth,
                      mobile: 4,
                      tablet: 6,
                      desktop: 8,
                    );

                    return GridView.count(
                      crossAxisCount: crossAxisCount,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: spacing,
                      crossAxisSpacing: spacing,
                      childAspectRatio: aspectRatio,
                      children: [
                        _buildEnhancedActionCard(
                              icon: Icons.add_location_alt_rounded,
                              title: 'Add City',
                              subtitle: 'Create new city',
                              color: AppTheme.primaryBlue,
                              gradient: [
                                AppTheme.primaryBlue,
                                const Color(0xFF1E5FCC),
                              ],
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.adminCityManagement,
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 500.ms)
                            .slideY(
                              begin: 0.2,
                              end: 0,
                              duration: 500.ms,
                              delay: 500.ms,
                            )
                            .scale(
                              begin: const Offset(0.9, 0.9),
                              end: const Offset(1, 1),
                              duration: 500.ms,
                              delay: 500.ms,
                            ),
                        _buildEnhancedActionCard(
                              icon: Icons.add_business_rounded,
                              title: 'Add Attraction',
                              subtitle: 'Create new attraction',
                              color: AppTheme.accentYellow,
                              gradient: [
                                AppTheme.accentYellow,
                                Colors.orange.shade600,
                              ],
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.adminAttractionManagement,
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 600.ms)
                            .slideY(
                              begin: 0.2,
                              end: 0,
                              duration: 500.ms,
                              delay: 600.ms,
                            )
                            .scale(
                              begin: const Offset(0.9, 0.9),
                              end: const Offset(1, 1),
                              duration: 500.ms,
                              delay: 600.ms,
                            ),
                        _buildEnhancedActionCard(
                              icon: Icons.location_city_rounded,
                              title: 'Manage Cities',
                              subtitle: 'View and edit cities',
                              color: Colors.green,
                              gradient: [
                                Colors.green.shade400,
                                Colors.green.shade600,
                              ],
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.adminCityManagement,
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 700.ms)
                            .slideY(
                              begin: 0.2,
                              end: 0,
                              duration: 500.ms,
                              delay: 700.ms,
                            )
                            .scale(
                              begin: const Offset(0.9, 0.9),
                              end: const Offset(1, 1),
                              duration: 500.ms,
                              delay: 700.ms,
                            ),
                        _buildEnhancedActionCard(
                              icon: Icons.place_rounded,
                              title: 'Manage Attractions',
                              subtitle: 'View and edit attractions',
                              color: Colors.purple,
                              gradient: [
                                Colors.purple.shade400,
                                Colors.purple.shade600,
                              ],
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.adminAttractionManagement,
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 800.ms)
                            .slideY(
                              begin: 0.2,
                              end: 0,
                              duration: 500.ms,
                              delay: 800.ms,
                            )
                            .scale(
                              begin: const Offset(0.9, 0.9),
                              end: const Offset(1, 1),
                              duration: 500.ms,
                              delay: 800.ms,
                            ),
                        _buildEnhancedActionCard(
                              icon: Icons.reviews_rounded,
                              title: 'Review Moderation',
                              subtitle: 'Approve or remove reviews',
                              color: Colors.orange,
                              gradient: [
                                Colors.orange.shade400,
                                Colors.orange.shade600,
                              ],
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.adminReviewManagement,
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 900.ms)
                            .slideY(
                              begin: 0.2,
                              end: 0,
                              duration: 500.ms,
                              delay: 900.ms,
                            )
                            .scale(
                              begin: const Offset(0.9, 0.9),
                              end: const Offset(1, 1),
                              duration: 500.ms,
                              delay: 900.ms,
                            ),
                        _buildEnhancedActionCard(
                              icon: Icons.notifications_active_rounded,
                              title: 'Notifications',
                              subtitle: 'Send notifications',
                              color: Colors.pink,
                              gradient: [
                                Colors.pink.shade400,
                                Colors.pink.shade600,
                              ],
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.adminNotificationManagement,
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 1000.ms)
                            .slideY(
                              begin: 0.2,
                              end: 0,
                              duration: 500.ms,
                              delay: 1000.ms,
                            )
                            .scale(
                              begin: const Offset(0.9, 0.9),
                              end: const Offset(1, 1),
                              duration: 500.ms,
                              delay: 1000.ms,
                            ),
                        _buildEnhancedActionCard(
                              icon: Icons.people_outline_rounded,
                              title: 'User Management',
                              subtitle: 'Manage users',
                              color: Colors.indigo,
                              gradient: [
                                Colors.indigo.shade400,
                                Colors.indigo.shade600,
                              ],
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.adminUserManagement,
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 1100.ms)
                            .slideY(
                              begin: 0.2,
                              end: 0,
                              duration: 500.ms,
                              delay: 1100.ms,
                            )
                            .scale(
                              begin: const Offset(0.9, 0.9),
                              end: const Offset(1, 1),
                              duration: 500.ms,
                              delay: 1100.ms,
                            ),
                        _buildEnhancedActionCard(
                              icon: Icons.analytics_rounded,
                              title: 'Reports',
                              subtitle: 'View analytics',
                              color: Colors.teal,
                              gradient: [
                                Colors.teal.shade400,
                                Colors.teal.shade600,
                              ],
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.adminReports,
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 1200.ms)
                            .slideY(
                              begin: 0.2,
                              end: 0,
                              duration: 500.ms,
                              delay: 1200.ms,
                            )
                            .scale(
                              begin: const Offset(0.9, 0.9),
                              end: const Offset(1, 1),
                              duration: 500.ms,
                              delay: 1200.ms,
                            ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 24)),

        // Recent Activity with better design
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: isTablet ? 24.0 : 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Builder(
                  builder: (context) {
                    final screenWidth = MediaQuery.of(context).size.width;
                    final titleFontSize = _getFontSize(
                      screenWidth,
                      mobile: 20,
                      tablet: 22,
                      desktop: 24,
                    );
                    final barHeight = _getPadding(
                      screenWidth,
                      mobile: 20,
                      tablet: 22,
                      desktop: 24,
                    );

                    return Row(
                      children: [
                        Container(
                              width: 4,
                              height: barHeight,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryBlue,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms)
                            .scaleY(begin: 0, end: 1, duration: 500.ms),
                        const SizedBox(width: 12),
                        Text(
                              'Recent Activity',
                              style: TextStyle(
                                fontSize: titleFontSize,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 100.ms)
                            .slideX(
                              begin: -0.1,
                              end: 0,
                              duration: 500.ms,
                              delay: 100.ms,
                            ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                _buildEnhancedActivityCard(
                      icon: Icons.add_circle_rounded,
                      title: 'New City Added',
                      subtitle: '2 hours ago',
                      color: Colors.green,
                    )
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 1300.ms)
                    .slideX(
                      begin: -0.2,
                      end: 0,
                      duration: 500.ms,
                      delay: 1300.ms,
                    ),
                const SizedBox(height: 12),
                _buildEnhancedActivityCard(
                      icon: Icons.edit_rounded,
                      title: 'Attraction Updated',
                      subtitle: '5 hours ago',
                      color: AppTheme.primaryBlue,
                    )
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 1400.ms)
                    .slideX(
                      begin: -0.2,
                      end: 0,
                      duration: 500.ms,
                      delay: 1400.ms,
                    ),
                const SizedBox(height: 12),
                _buildEnhancedActivityCard(
                      icon: Icons.reviews_rounded,
                      title: 'Review Approved',
                      subtitle: '1 day ago',
                      color: AppTheme.accentYellow,
                    )
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 1500.ms)
                    .slideX(
                      begin: -0.2,
                      end: 0,
                      duration: 500.ms,
                      delay: 1500.ms,
                    ),
              ],
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }

  Widget _buildEnhancedStatCard({
    required IconData icon,
    required String title,
    required int count,
    required String subtitle,
    required Color color,
    required List<Color> gradient,
  }) {
    return Builder(
      builder: (context) {
        final screenWidth = MediaQuery.of(context).size.width;
        final iconSize = _getIconSize(
          screenWidth,
          mobile: 20,
          tablet: 24,
          desktop: 28,
        );
        final iconPadding = _getPadding(
          screenWidth,
          mobile: 8,
          tablet: 10,
          desktop: 12,
        );
        final cardPadding = _getPadding(
          screenWidth,
          mobile: 14,
          tablet: 16,
          desktop: 18,
        );
        final countFontSize = _getFontSize(
          screenWidth,
          mobile: 24,
          tablet: 28,
          desktop: 32,
        );
        final titleFontSize = _getFontSize(
          screenWidth,
          mobile: 11,
          tablet: 12,
          desktop: 13,
        );
        final subtitleFontSize = _getFontSize(
          screenWidth,
          mobile: 10,
          tablet: 10.5,
          desktop: 11,
        );
        final spacing = _getPadding(
          screenWidth,
          mobile: 10,
          tablet: 12,
          desktop: 14,
        );

        return StatefulBuilder(
          builder: (context, setState) {
            final isHovered = ValueNotifier<bool>(false);

            return ValueListenableBuilder<bool>(
              valueListenable: isHovered,
              builder: (context, hovered, child) {
                return MouseRegion(
                  onEnter: (_) => isHovered.value = true,
                  onExit: (_) => isHovered.value = false,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    padding: EdgeInsets.all(cardPadding),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: hovered
                              ? color.withValues(alpha: 0.25)
                              : color.withValues(alpha: 0.15),
                          blurRadius: hovered ? 20 : 15,
                          offset: Offset(0, hovered ? 8 : 5),
                          spreadRadius: hovered ? 1 : 0,
                        ),
                      ],
                    ),
                    transform: Matrix4.identity()
                      ..scale(hovered ? 1.03 : 1.0)
                      ..translate(0.0, hovered ? -3.0 : 0.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                          padding: EdgeInsets.all(iconPadding),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: gradient),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          transform: Matrix4.identity()
                            ..scale(hovered ? 1.1 : 1.0)
                            ..rotateZ(hovered ? 0.05 : 0.0),
                          child: Icon(icon, color: Colors.white, size: iconSize)
                              .animate(
                                onPlay: (controller) => controller.repeat(),
                              )
                              .shimmer(
                                duration: 2000.ms,
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                        ),
                        SizedBox(height: spacing),
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 300),
                          style: TextStyle(
                            fontSize: countFontSize,
                            fontWeight: FontWeight.bold,
                            color: color,
                            height: 1.1,
                          ),
                          child: Text(
                            count.toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: titleFontSize,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: subtitleFontSize,
                            color: Colors.grey[600],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildEnhancedActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return Builder(
      builder: (context) {
        final screenWidth = MediaQuery.of(context).size.width;
        final cardPadding = _getPadding(
          screenWidth,
          mobile: 3,
          tablet: 5,
          desktop: 7,
        );
        final iconSize = _getIconSize(
          screenWidth,
          mobile: 11,
          tablet: 15,
          desktop: 19,
        );
        final iconPadding = _getPadding(
          screenWidth,
          mobile: 2.5,
          tablet: 4.5,
          desktop: 6.5,
        );
        final titleFontSize = _getFontSize(
          screenWidth,
          mobile: 8,
          tablet: 9,
          desktop: 10,
        );
        final subtitleFontSize = _getFontSize(
          screenWidth,
          mobile: 6,
          tablet: 7,
          desktop: 8,
        );
        final iconSpacing = _getPadding(
          screenWidth,
          mobile: 1.5,
          tablet: 2.5,
          desktop: 3.5,
        );
        final textSpacing = _getPadding(
          screenWidth,
          mobile: 0,
          tablet: 0.5,
          desktop: 0.5,
        );

        return StatefulBuilder(
          builder: (context, setState) {
            final isHovered = ValueNotifier<bool>(false);

            return ValueListenableBuilder<bool>(
              valueListenable: isHovered,
              builder: (context, hovered, child) {
                return MouseRegion(
                  onEnter: (_) => isHovered.value = true,
                  onExit: (_) => isHovered.value = false,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onTap,
                      borderRadius: BorderRadius.circular(14),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        padding: EdgeInsets.all(cardPadding),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: hovered
                                  ? color.withValues(alpha: 0.25)
                                  : Colors.black.withValues(alpha: 0.05),
                              blurRadius: hovered ? 12 : 6,
                              offset: Offset(0, hovered ? 4 : 2),
                              spreadRadius: 0,
                            ),
                          ],
                        ),
                        transform: Matrix4.identity()
                          ..scale(hovered ? 1.01 : 1.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Icon Container with proper sizing and hover animation
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                              width: iconSize + (iconPadding * 2),
                              height: iconSize + (iconPadding * 2),
                              padding: EdgeInsets.all(iconPadding),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: gradient),
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: hovered
                                        ? color.withValues(alpha: 0.4)
                                        : Colors.black.withValues(alpha: 0.1),
                                    blurRadius: hovered ? 5 : 2,
                                    offset: Offset(0, hovered ? 1 : 0.5),
                                    spreadRadius: 0,
                                  ),
                                ],
                              ),
                              transform: Matrix4.identity()
                                ..scale(hovered ? 1.02 : 1.0),
                              child:
                                  Icon(
                                        icon,
                                        color: Colors.white,
                                        size: iconSize,
                                      )
                                      .animate(
                                        onPlay: hovered
                                            ? (controller) =>
                                                  controller.repeat()
                                            : null,
                                      )
                                      .shimmer(
                                        duration: 1500.ms,
                                        color: Colors.white.withValues(
                                          alpha: 0.3,
                                        ),
                                      ),
                            ),
                            SizedBox(height: iconSpacing),
                            // Title Text with hover color
                            Flexible(
                              fit: FlexFit.loose,
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 300),
                                style: TextStyle(
                                  fontSize: titleFontSize,
                                  fontWeight: FontWeight.bold,
                                  color: hovered ? color : Colors.black87,
                                  height: 0.95,
                                ),
                                child: Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            SizedBox(height: textSpacing),
                            // Subtitle Text
                            Flexible(
                              fit: FlexFit.loose,
                              child: Text(
                                subtitle,
                                style: TextStyle(
                                  fontSize: subtitleFontSize,
                                  color: Colors.grey[600],
                                  height: 0.95,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildEnhancedActivityCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Builder(
      builder: (context) {
        final screenWidth = MediaQuery.of(context).size.width;
        final cardPadding = _getPadding(
          screenWidth,
          mobile: 14,
          tablet: 16,
          desktop: 18,
        );
        final iconSize = _getIconSize(
          screenWidth,
          mobile: 22,
          tablet: 24,
          desktop: 26,
        );
        final iconPadding = _getPadding(
          screenWidth,
          mobile: 10,
          tablet: 12,
          desktop: 14,
        );
        final titleFontSize = _getFontSize(
          screenWidth,
          mobile: 14,
          tablet: 15,
          desktop: 16,
        );
        final subtitleFontSize = _getFontSize(
          screenWidth,
          mobile: 12,
          tablet: 12.5,
          desktop: 13,
        );
        final spacing = _getPadding(
          screenWidth,
          mobile: 12,
          tablet: 14,
          desktop: 16,
        );

        return StatefulBuilder(
          builder: (context, setState) {
            final isHovered = ValueNotifier<bool>(false);

            return ValueListenableBuilder<bool>(
              valueListenable: isHovered,
              builder: (context, hovered, child) {
                return MouseRegion(
                  onEnter: (_) => isHovered.value = true,
                  onExit: (_) => isHovered.value = false,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    padding: EdgeInsets.all(cardPadding),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: hovered
                              ? color.withValues(alpha: 0.2)
                              : Colors.black.withValues(alpha: 0.05),
                          blurRadius: hovered ? 15 : 10,
                          offset: Offset(0, hovered ? 6 : 4),
                          spreadRadius: hovered ? 1 : 0,
                        ),
                      ],
                    ),
                    transform: Matrix4.identity()
                      ..scale(hovered ? 1.02 : 1.0)
                      ..translate(hovered ? 5.0 : 0.0, 0.0),
                    child: Row(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                          padding: EdgeInsets.all(iconPadding),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                color.withValues(alpha: hovered ? 0.3 : 0.2),
                                color.withValues(alpha: hovered ? 0.2 : 0.1),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          transform: Matrix4.identity()
                            ..scale(hovered ? 1.1 : 1.0),
                          child: Icon(icon, color: color, size: iconSize),
                        ),
                        SizedBox(width: spacing),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 300),
                                style: TextStyle(
                                  fontSize: titleFontSize,
                                  fontWeight: FontWeight.w600,
                                  color: hovered ? color : Colors.black87,
                                ),
                                child: Text(title),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                subtitle,
                                style: TextStyle(
                                  fontSize: subtitleFontSize,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          transform: Matrix4.identity()
                            ..translate(hovered ? 5.0 : 0.0, 0.0),
                          child: Icon(
                            Icons.chevron_right_rounded,
                            color: hovered ? color : Colors.grey[400],
                            size: iconSize * 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: Colors.white,
      elevation: 8,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          // Enhanced Drawer Header with Gradient and Animation
          Container(
            height: 220,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.primaryBlue,
                  AppTheme.primaryBlue.withOpacity(0.8),
                  AppTheme.lightBlue,
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryBlue.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: SafeArea(
              child: Builder(
                builder: (context) {
                  final screenWidth = MediaQuery.of(context).size.width;
                  final headerPadding = _getPadding(
                    screenWidth,
                    mobile: 16,
                    tablet: 18,
                    desktop: 20,
                  );
                  final iconSize = _getIconSize(
                    screenWidth,
                    mobile: 32,
                    tablet: 36,
                    desktop: 40,
                  );
                  final iconPadding = _getPadding(
                    screenWidth,
                    mobile: 12,
                    tablet: 14,
                    desktop: 16,
                  );
                  final labelFontSize = _getFontSize(
                    screenWidth,
                    mobile: 13,
                    tablet: 14,
                    desktop: 15,
                  );
                  final nameFontSize = _getFontSize(
                    screenWidth,
                    mobile: 20,
                    tablet: 22,
                    desktop: 24,
                  );

                  return Padding(
                    padding: EdgeInsets.all(headerPadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                                  width: iconSize + (iconPadding * 2),
                                  height: iconSize + (iconPadding * 2),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.25),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.1),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ClipOval(
                                    child:
                                        _adminProfileImageUrl != null &&
                                            _adminProfileImageUrl!.isNotEmpty
                                        ? CachedNetworkImage(
                                            imageUrl: _adminProfileImageUrl!,
                                            fit: BoxFit.cover,
                                            placeholder: (context, url) =>
                                                Container(
                                                  color: Colors.white
                                                      .withOpacity(0.2),
                                                  child: Center(
                                                    child:
                                                        CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: Colors.white,
                                                        ),
                                                  ),
                                                ),
                                            errorWidget:
                                                (
                                                  context,
                                                  url,
                                                  error,
                                                ) => Container(
                                                  color: Colors.white
                                                      .withOpacity(0.2),
                                                  child: Icon(
                                                    Icons
                                                        .admin_panel_settings_rounded,
                                                    color: Colors.white,
                                                    size: iconSize,
                                                  ),
                                                ),
                                          )
                                        : Container(
                                            color: Colors.white.withOpacity(
                                              0.2,
                                            ),
                                            child: Icon(
                                              Icons
                                                  .admin_panel_settings_rounded,
                                              color: Colors.white,
                                              size: iconSize,
                                            ),
                                          ),
                                  ),
                                )
                                .animate()
                                .scale(
                                  begin: const Offset(0.8, 0.8),
                                  end: const Offset(1, 1),
                                  duration: 500.ms,
                                  curve: Curves.easeOutBack,
                                )
                                .fadeIn(duration: 400.ms),
                            SizedBox(width: headerPadding * 0.8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                        'Admin Panel',
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.95),
                                          fontSize: labelFontSize,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: 0.5,
                                        ),
                                      )
                                      .animate()
                                      .fadeIn(duration: 400.ms, delay: 100.ms)
                                      .slideX(
                                        begin: -0.2,
                                        end: 0,
                                        duration: 500.ms,
                                        delay: 100.ms,
                                      ),
                                  const SizedBox(height: 6),
                                  Text(
                                        _adminName ?? 'Admin',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: nameFontSize,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.3,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      )
                                      .animate()
                                      .fadeIn(duration: 400.ms, delay: 200.ms)
                                      .slideX(
                                        begin: -0.2,
                                        end: 0,
                                        duration: 500.ms,
                                        delay: 200.ms,
                                      ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.3),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Administrator',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 300.ms)
                            .scale(
                              begin: const Offset(0.9, 0.9),
                              end: const Offset(1, 1),
                              duration: 400.ms,
                              delay: 300.ms,
                            ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),

          // Drawer Menu Items - 5 Sections
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // Section 1: Dashboard
                _buildDrawerSection(
                  title: 'Main',
                  children: [
                    _buildDrawerItem(
                      icon: Icons.dashboard_rounded,
                      title: 'Dashboard',
                      onTap: () {
                        Navigator.pop(context);
                      },
                      isSelected: true,
                      delay: 0,
                    ),
                  ],
                ),

                // Section 2: Content Management
                _buildDrawerSection(
                  title: 'Content Management',
                  children: [
                    _buildDrawerItem(
                      icon: Icons.add_location_alt_rounded,
                      title: 'City Management',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(
                          context,
                          AppRoutes.adminCityManagement,
                        );
                      },
                      delay: 50,
                    ),
                    _buildDrawerItem(
                      icon: Icons.add_business_rounded,
                      title: 'Attraction Management',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(
                          context,
                          AppRoutes.adminAttractionManagement,
                        );
                      },
                      delay: 100,
                    ),
                  ],
                ),

                // Section 3: User & Reviews
                _buildDrawerSection(
                  title: 'User & Reviews',
                  children: [
                    _buildDrawerItem(
                      icon: Icons.people_outline_rounded,
                      title: 'User Management',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(
                          context,
                          AppRoutes.adminUserManagement,
                        );
                      },
                      delay: 150,
                    ),
                    _buildDrawerItem(
                      icon: Icons.reviews_rounded,
                      title: 'Review Management',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(
                          context,
                          AppRoutes.adminReviewManagement,
                        );
                      },
                      delay: 200,
                    ),
                  ],
                ),

                // Section 4: Communication & Analytics
                _buildDrawerSection(
                  title: 'Communication & Analytics',
                  children: [
                    _buildDrawerItem(
                      icon: Icons.notifications_active_rounded,
                      title: 'Notifications',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(
                          context,
                          AppRoutes.adminNotificationManagement,
                        );
                      },
                      delay: 250,
                    ),
                    _buildDrawerItem(
                      icon: Icons.analytics_rounded,
                      title: 'Reports',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, AppRoutes.adminReports);
                      },
                      delay: 300,
                    ),
                  ],
                ),

                // Section 5: Support
                _buildDrawerSection(
                  title: 'Support',
                  children: [
                    _buildDrawerItem(
                      icon: Icons.person_rounded,
                      title: 'Profile',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, AppRoutes.adminProfile);
                      },
                      delay: 350,
                    ),
                    Tooltip(
                      message: 'Chat with users',
                      child: _buildDrawerItem(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: 'Live Chat',
                        onTap: () {
                          Navigator.pop(context);
                          _showLiveChatDialog();
                        },
                        delay: 450,
                      ),
                    ),
                    _buildDrawerItem(
                      icon: Icons.logout_rounded,
                      title: 'Logout',
                      onTap: _handleLogout,
                      isDestructive: true,
                      delay: 500,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Enhanced Drawer Footer
          Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.grey[50]!, Colors.grey[100]!],
                  ),
                  border: Border(
                    top: BorderSide(color: Colors.grey[300]!, width: 1.5),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: AppTheme.primaryBlue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'City Guide Admin',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[800],
                            ),
                          ),
                          Text(
                            'Version 1.0.0',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
              .animate()
              .fadeIn(duration: 400.ms, delay: 600.ms)
              .slideY(begin: 0.2, end: 0, duration: 500.ms, delay: 600.ms),
        ],
      ),
    );
  }

  Widget _buildDrawerSection({
    required String title,
    required List<Widget> children,
  }) {
    return Builder(
      builder: (context) {
        final screenWidth = MediaQuery.of(context).size.width;
        final sectionPadding = _getPadding(
          screenWidth,
          mobile: 16,
          tablet: 18,
          desktop: 20,
        );
        final sectionFontSize = _getFontSize(
          screenWidth,
          mobile: 11,
          tablet: 11.5,
          desktop: 12,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                sectionPadding,
                sectionPadding,
                sectionPadding,
                12,
              ),
              child: Row(
                children: [
                  Container(
                    width: 3,
                    height: 16,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppTheme.primaryBlue,
                          AppTheme.primaryBlue.withOpacity(0.5),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    title.toUpperCase(),
                    style: TextStyle(
                      fontSize: sectionFontSize,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryBlue,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            ...children,
            const SizedBox(height: 4),
          ],
        );
      },
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isSelected = false,
    bool isDestructive = false,
    int delay = 0,
  }) {
    return Builder(
      builder: (context) {
        final screenWidth = MediaQuery.of(context).size.width;
        final iconSize = _getIconSize(
          screenWidth,
          mobile: 22,
          tablet: 24,
          desktop: 26,
        );
        final iconPadding = _getPadding(
          screenWidth,
          mobile: 8,
          tablet: 9,
          desktop: 10,
        );
        final titleFontSize = _getFontSize(
          screenWidth,
          mobile: 15,
          tablet: 15.5,
          desktop: 16,
        );
        final itemMargin = _getPadding(
          screenWidth,
          mobile: 8,
          tablet: 10,
          desktop: 12,
        );
        final trailingSize = _getIconSize(
          screenWidth,
          mobile: 20,
          tablet: 22,
          desktop: 24,
        );

        return Container(
              margin: EdgeInsets.symmetric(horizontal: itemMargin, vertical: 6),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          AppTheme.primaryBlue.withOpacity(0.15),
                          AppTheme.primaryBlue.withOpacity(0.08),
                        ],
                      )
                    : null,
                color: isSelected ? null : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                border: isSelected
                    ? Border.all(
                        color: AppTheme.primaryBlue.withOpacity(0.3),
                        width: 1.5,
                      )
                    : null,
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppTheme.primaryBlue.withOpacity(0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 4,
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(iconPadding),
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      AppTheme.primaryBlue,
                                      AppTheme.primaryBlue.withOpacity(0.8),
                                    ],
                                  )
                                : null,
                            color: isSelected
                                ? null
                                : (isDestructive
                                      ? Colors.red.withOpacity(0.1)
                                      : Colors.grey[100]),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppTheme.primaryBlue.withOpacity(
                                        0.3,
                                      ),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Icon(
                            icon,
                            color: isSelected
                                ? Colors.white
                                : (isDestructive
                                      ? Colors.red
                                      : Colors.grey[700]),
                            size: iconSize,
                          ),
                        ),
                        SizedBox(width: itemMargin * 0.8),
                        Expanded(
                          child: Text(
                            title,
                            style: TextStyle(
                              fontSize: titleFontSize,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w600,
                              color: isSelected
                                  ? AppTheme.primaryBlue
                                  : (isDestructive
                                        ? Colors.red
                                        : Colors.black87),
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                        if (isSelected)
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryBlue,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.primaryBlue.withOpacity(0.4),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: trailingSize * 0.7,
                            ),
                          )
                        else
                          Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.grey[400],
                            size: trailingSize,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            )
            .animate()
            .fadeIn(duration: 300.ms, delay: delay.ms)
            .slideX(
              begin: -0.1,
              end: 0,
              duration: 400.ms,
              delay: delay.ms,
              curve: Curves.easeOut,
            );
      },
    );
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
}

// Full Screen Image Viewer Widget for Admin
class _AdminFullScreenImageScreen extends StatelessWidget {
  final String imageUrl;

  const _AdminFullScreenImageScreen({required this.imageUrl});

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
