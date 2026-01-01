import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../services/firebase_service.dart';
import '../../config/constants.dart';
import '../../widgets/admin_bottom_app_bar.dart';

class AdminNotificationManagementScreen extends StatefulWidget {
  const AdminNotificationManagementScreen({super.key});

  @override
  State<AdminNotificationManagementScreen> createState() => _AdminNotificationManagementScreenState();
}

class _AdminNotificationManagementScreenState extends State<AdminNotificationManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  final _searchController = TextEditingController();
  bool _isLoading = false;
  List<Map<String, dynamic>> _notifications = [];
  List<Map<String, dynamic>> _filteredNotifications = [];
  List<Map<String, dynamic>> _cities = [];
  bool _isAdding = false;
  String? _selectedCityId;
  String _notificationType = 'general';
  String _filterType = 'all'; // all, manual, user_registration, password_reset, message, email

  @override
  void initState() {
    super.initState();
    _loadAllNotifications();
    _loadCities();
    _searchController.addListener(() {
      setState(() {
        _filterNotifications();
      });
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _filterNotifications() {
    final query = _searchController.text.toLowerCase();
    _filteredNotifications = _notifications.where((notification) {
      final matchesSearch = query.isEmpty || 
          (notification['title'] ?? '').toString().toLowerCase().contains(query) ||
          (notification['message'] ?? '').toString().toLowerCase().contains(query) ||
          (notification['userName'] ?? '').toString().toLowerCase().contains(query);
      
      final matchesFilter = _filterType == 'all' || 
          (notification['type'] ?? 'manual') == _filterType;
      
      return matchesSearch && matchesFilter;
    }).toList();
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

  Future<void> _loadAllNotifications() async {
    setState(() {
      _isLoading = true;
    });

    try {
      List<Map<String, dynamic>> allNotifications = [];

      // Load manual notifications
      try {
        final manualSnapshot = await FirebaseService.firestore
            .collection(AppConstants.notificationsCollection)
            .orderBy('createdAt', descending: true)
            .get();

        allNotifications.addAll(manualSnapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          data['type'] = 'manual';
          data['source'] = 'admin';
          return data;
        }).toList());
      } catch (e) {
        // Handle error
      }

      // Load new user registrations
      try {
        final usersSnapshot = await FirebaseService.firestore
            .collection(AppConstants.usersCollection)
            .orderBy('createdAt', descending: true)
            .limit(100)
            .get();

        allNotifications.addAll(usersSnapshot.docs.map((doc) {
          final data = doc.data();
          final createdAt = data['createdAt'];
          DateTime? userDate;
          try {
            if (createdAt is String) {
              userDate = DateTime.parse(createdAt);
            } else if (createdAt is Timestamp) {
              userDate = createdAt.toDate();
            }
          } catch (e) {
            userDate = DateTime.now();
          }

          return {
            'id': doc.id,
            'type': 'user_registration',
            'title': 'New User Registered',
            'message': '${data['name'] ?? data['email'] ?? 'User'} has registered',
            'userName': data['name'] ?? data['email'] ?? 'Unknown',
            'userEmail': data['email'] ?? '',
            'createdAt': userDate?.toIso8601String() ?? DateTime.now().toIso8601String(),
            'source': 'system',
          };
        }).toList());
      } catch (e) {
        // Handle error
      }

      // Load messages from users
      try {
        final messagesSnapshot = await FirebaseService.firestore
            .collection(AppConstants.messagesCollection)
            .orderBy('createdAt', descending: true)
            .limit(100)
            .get();

        allNotifications.addAll(messagesSnapshot.docs.map((doc) {
          final data = doc.data();
          final createdAt = data['createdAt'];
          DateTime? messageDate;
          try {
            if (createdAt is String) {
              messageDate = DateTime.parse(createdAt);
            } else if (createdAt is Timestamp) {
              messageDate = createdAt.toDate();
            }
          } catch (e) {
            messageDate = DateTime.now();
          }

          return {
            'id': doc.id,
            'type': 'message',
            'title': 'New Message from User',
            'message': data['message'] ?? 'New message received',
            'userName': data['userName'] ?? data['senderName'] ?? 'Unknown',
            'userEmail': data['userEmail'] ?? data['senderEmail'] ?? '',
            'createdAt': messageDate?.toIso8601String() ?? DateTime.now().toIso8601String(),
            'source': 'user',
          };
        }).toList());
      } catch (e) {
        // Handle error
      }

      // Load password reset activities from password reset logs collection
      try {
        final passwordResetLogs = await FirebaseService.firestore
            .collection(AppConstants.passwordResetLogsCollection)
            .orderBy('requestedAt', descending: true)
            .limit(100)
            .get();

        allNotifications.addAll(passwordResetLogs.docs.map((doc) {
          final data = doc.data();
          final requestedAt = data['requestedAt'];
          DateTime? resetDate;
          try {
            if (requestedAt is String) {
              resetDate = DateTime.parse(requestedAt);
            } else if (requestedAt is Timestamp) {
              resetDate = requestedAt.toDate();
            }
          } catch (e) {
            resetDate = DateTime.now();
          }

          final userName = data['userName'] ?? data['userEmail'] ?? 'Unknown';
          final userEmail = data['userEmail'] ?? '';

          return {
            'id': doc.id,
            'type': 'password_reset',
            'title': 'Password Reset Requested',
            'message': '$userName requested password reset via email',
            'userName': userName,
            'userEmail': userEmail,
            'userId': data['userId'] ?? '',
            'status': data['status'] ?? 'email_sent',
            'createdAt': resetDate?.toIso8601String() ?? DateTime.now().toIso8601String(),
            'source': 'system',
          };
        }).toList());
      } catch (e) {
        // If password reset logs collection doesn't exist, try loading from users collection
        try {
          final passwordResetUsers = await FirebaseService.firestore
              .collection(AppConstants.usersCollection)
              .where('lastPasswordReset', isNotEqualTo: null)
              .orderBy('lastPasswordReset', descending: true)
              .limit(50)
              .get();

          allNotifications.addAll(passwordResetUsers.docs.map((doc) {
            final data = doc.data();
            final lastPasswordReset = data['lastPasswordReset'];
            DateTime? resetDate;
            try {
              if (lastPasswordReset is String) {
                resetDate = DateTime.parse(lastPasswordReset);
              } else if (lastPasswordReset is Timestamp) {
                resetDate = lastPasswordReset.toDate();
              }
            } catch (e) {
              resetDate = DateTime.now();
            }

            return {
              'id': '${doc.id}_password_reset',
              'type': 'password_reset',
              'title': 'Password Reset Requested',
              'message': '${data['name'] ?? data['email'] ?? 'User'} requested password reset',
              'userName': data['name'] ?? data['email'] ?? 'Unknown',
              'userEmail': data['email'] ?? '',
              'createdAt': resetDate?.toIso8601String() ?? DateTime.now().toIso8601String(),
              'source': 'system',
            };
          }).toList());
        } catch (e2) {
          // Handle error
        }
      }

      // Sort all notifications by date
      allNotifications.sort((a, b) {
        final aDate = DateTime.tryParse(a['createdAt'] ?? '');
        final bDate = DateTime.tryParse(b['createdAt'] ?? '');
        if (aDate == null || bDate == null) return 0;
        return bDate.compareTo(aDate);
      });

      setState(() {
        _notifications = allNotifications;
        _isLoading = false;
        _filterNotifications();
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _sendNotification() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        await FirebaseService.firestore
            .collection(AppConstants.notificationsCollection)
            .add({
          'title': _titleController.text.trim(),
          'message': _messageController.text.trim(),
          'type': _notificationType,
          'cityId': _selectedCityId,
          'sentAt': DateTime.now().toIso8601String(),
          'createdAt': DateTime.now().toIso8601String(),
        });

        _titleController.clear();
        _messageController.clear();
        _selectedCityId = null;
        setState(() {
          _isAdding = false;
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notification sent successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        _loadAllNotifications();
      } catch (e) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteNotification(String notificationId) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Notification'),
        content: const Text('Are you sure you want to delete this notification?'),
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
                    .collection(AppConstants.notificationsCollection)
                    .doc(notificationId)
                    .delete();

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notification deleted successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );

                _loadAllNotifications();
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
            final titleText = isMobile ? 'Notifications' : 'Notification Management';
            return Text(
              titleText,
              style: TextStyle(fontSize: isMobile ? 16 : 18),
            )
                .animate()
                .fadeIn(duration: 600.ms)
                .slideX(begin: -0.2, end: 0, duration: 700.ms);
          },
        ),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading && !_isAdding
          ? const Center(child: CircularProgressIndicator())
              .animate()
              .fadeIn(duration: 300.ms)
              .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 500.ms)
          : Column(
              children: [
                // Add Notification Form
                if (_isAdding)
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: AppTheme.veryLightBlue,
                    child: Form(
                      key: _formKey,
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Send Notification',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              value: _notificationType,
                              decoration: const InputDecoration(
                                labelText: 'Notification Type *',
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: 'general',
                                  child: Text('General Update'),
                                ),
                                DropdownMenuItem(
                                  value: 'attraction',
                                  child: Text('New Attraction'),
                                ),
                                DropdownMenuItem(
                                  value: 'event',
                                  child: Text('New Event'),
                                ),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  _notificationType = value!;
                                });
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _titleController,
                              decoration: const InputDecoration(
                                labelText: 'Title *',
                                hintText: 'Enter notification title',
                                border: OutlineInputBorder(),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter title';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _messageController,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                labelText: 'Message *',
                                hintText: 'Enter notification message',
                                border: OutlineInputBorder(),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter message';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              value: _selectedCityId,
                              decoration: const InputDecoration(
                                labelText: 'City (Optional)',
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: null,
                                  child: Text('All Cities'),
                                ),
                                ..._cities.map((city) => DropdownMenuItem(
                                      value: city['id'],
                                      child: Text(city['name'] ?? 'Unknown'),
                                    )),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  _selectedCityId = value;
                                });
                              },
                            ),
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: _isLoading ? null : _sendNotification,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.primaryBlue,
                                      padding: const EdgeInsets.symmetric(vertical: 16),
                                    ),
                                    child: _isLoading
                                        ? const SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                          )
                                        : const Text('Send Notification'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _isAdding = false;
                                      _titleController.clear();
                                      _messageController.clear();
                                      _selectedCityId = null;
                                    });
                                  },
                                  child: const Text('Cancel'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Search and Filter Section
                if (!_isAdding)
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
                        // Search Bar
                        StatefulBuilder(
                          builder: (context, setStateSB) {
                            return TextField(
                              controller: _searchController,
                              onChanged: (_) {
                                setState(() {
                                  _filterNotifications();
                                });
                                setStateSB(() {});
                              },
                              decoration: InputDecoration(
                                hintText: 'Search notifications...',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _searchController.text.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.clear),
                                        onPressed: () {
                                          setState(() {
                                            _searchController.clear();
                                            _filterNotifications();
                                          });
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
                        )
                            .animate()
                            .fadeIn(duration: 500.ms)
                            .slideY(begin: -0.3, end: 0, duration: 600.ms),
                        const SizedBox(height: 16),
                        // Filter Chips
                        Text(
                          'Filter:',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[700],
                          ),
                        )
                            .animate()
                            .fadeIn(duration: 500.ms, delay: 100.ms),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 50,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            child: Row(
                              children: [
                                _buildFilterChip('All', 'all', Icons.list_rounded, 0),
                                const SizedBox(width: 8),
                                _buildFilterChip('Manual', 'manual', Icons.notifications, 100),
                                const SizedBox(width: 8),
                                _buildFilterChip('User Registration', 'user_registration', Icons.person_add, 200),
                                const SizedBox(width: 8),
                                _buildFilterChip('Password Reset', 'password_reset', Icons.lock_reset, 300),
                                const SizedBox(width: 8),
                                _buildFilterChip('Messages', 'message', Icons.message, 400),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 500.ms, delay: 100.ms)
                      .slideY(begin: -0.2, end: 0, duration: 600.ms, delay: 100.ms),
                
                // Notifications List
                if (!_isAdding)
                  Expanded(
                    child: _filteredNotifications.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.notifications,
                                  size: 80,
                                  color: Colors.grey[400],
                                )
                                    .animate()
                                    .fadeIn(duration: 600.ms)
                                    .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 800.ms),
                                const SizedBox(height: 16),
                                Text(
                                  _notifications.isEmpty ? 'No notifications yet' : 'No matching notifications',
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.grey[600],
                                  ),
                                )
                                    .animate()
                                    .fadeIn(duration: 600.ms, delay: 200.ms)
                                    .slideY(begin: 0.2, end: 0, duration: 600.ms, delay: 200.ms),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: EdgeInsets.all(isTablet ? 24.0 : 16.0),
                            itemCount: _filteredNotifications.length,
                            itemBuilder: (context, index) {
                              final notification = _filteredNotifications[index];
                              return _buildNotificationCard(notification, index);
                            },
                          ),
                  ),
              ],
            ),
      floatingActionButton: !_isAdding
          ? FloatingActionButton.extended(
              onPressed: () {
                setState(() {
                  _isAdding = true;
                });
              },
              backgroundColor: AppTheme.primaryBlue,
              icon: const Icon(Icons.add),
              label: const Text('Send Notification'),
            )
              .animate()
              .fadeIn(duration: 600.ms, delay: 300.ms)
              .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 700.ms, delay: 300.ms)
          : null,
      bottomNavigationBar: const AdminBottomAppBar(
        currentRoute: AppRoutes.adminNotificationManagement,
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, IconData icon, int delay) {
    final isSelected = _filterType == value;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _filterType = value;
            _filterNotifications();
          });
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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

  Widget _buildNotificationCard(Map<String, dynamic> notification, int index) {
    final type = notification['type'] ?? 'manual';
    final source = notification['source'] ?? 'admin';
    final createdAt = notification['createdAt'];
    String formattedDate = 'Unknown';
    
    if (createdAt != null) {
      try {
        final date = DateTime.parse(createdAt);
        formattedDate = DateFormat('MMM dd, yyyy • hh:mm a').format(date);
      } catch (e) {
        formattedDate = createdAt.toString();
      }
    }

    // Get icon and color based on type
    IconData iconData;
    Color iconColor;
    Color bgColor;
    String typeLabel;

    switch (type) {
      case 'user_registration':
        iconData = Icons.person_add_rounded;
        iconColor = Colors.green;
        bgColor = Colors.green.withValues(alpha: 0.1);
        typeLabel = 'New User';
        break;
      case 'password_reset':
        iconData = Icons.lock_reset_rounded;
        iconColor = Colors.orange;
        bgColor = Colors.orange.withValues(alpha: 0.1);
        typeLabel = 'Password Reset';
        break;
      case 'message':
        iconData = Icons.message_rounded;
        iconColor = Colors.blue;
        bgColor = Colors.blue.withValues(alpha: 0.1);
        typeLabel = 'Message';
        break;
      case 'email':
        iconData = Icons.email_rounded;
        iconColor = Colors.purple;
        bgColor = Colors.purple.withValues(alpha: 0.1);
        typeLabel = 'Email Sent';
        break;
      case 'manual':
      default:
        iconData = Icons.notifications_rounded;
        iconColor = AppTheme.primaryBlue;
        bgColor = AppTheme.primaryBlue.withValues(alpha: 0.1);
        typeLabel = 'Manual';
        break;
    }

    final cityId = notification['cityId'];
    String cityName = '';
    if (cityId != null && type == 'manual') {
      final city = _cities.firstWhere(
        (c) => c['id'] == cityId,
        orElse: () => {},
      );
      cityName = city['name'] ?? 'Unknown';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: iconColor.withValues(alpha: 0.2),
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
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(iconData, color: iconColor, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification['title'] ?? 'Unknown',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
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
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    typeLabel,
                    style: TextStyle(
                      color: iconColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              notification['message'] ?? '',
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            if (notification['userName'] != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.person, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 6),
                  Text(
                    notification['userName'] ?? '',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
            if (cityName.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.location_city, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 6),
                  Text(
                    cityName,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ],
            if (source != 'system' && notification['id'] != null && !notification['id'].toString().contains('_'))
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  icon: const Icon(Icons.delete_rounded, color: Colors.red, size: 20),
                  onPressed: () => _deleteNotification(notification['id']),
                  tooltip: 'Delete',
                ),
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

