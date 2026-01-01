import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../config/constants.dart';

class NotificationService {
  static FirebaseFirestore get firestore => FirebaseFirestore.instance;
  static User? get currentUser => FirebaseAuth.instance.currentUser;

  // Get notifications stream for current user
  static Stream<QuerySnapshot> getUserNotificationsStream() {
    if (currentUser == null) {
      // Return empty stream if no user
      return Stream<QuerySnapshot>.empty();
    }

    return firestore
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: currentUser!.uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Get unread notifications count
  // Note: Counts only user-specific unread notifications for performance
  // General notifications are shown in the list but not included in badge count
  static Stream<int> getUnreadCountStream() {
    if (currentUser == null) {
      return Stream.value(0);
    }

    return firestore
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: currentUser!.uid)
        .where('read', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // Get all notifications for user (including admin general notifications and admin replies)
  static Future<List<Map<String, dynamic>>> getAllUserNotifications() async {
    if (currentUser == null) {
      return [];
    }

    try {
      List<Map<String, dynamic>> allNotifications = [];

      // Get user-specific notifications
      try {
        final userNotificationsSnapshot = await firestore
            .collection(AppConstants.notificationsCollection)
            .where('userId', isEqualTo: currentUser!.uid)
            .orderBy('createdAt', descending: true)
            .get();

        allNotifications.addAll(userNotificationsSnapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          data['type'] = data['type'] ?? 'general';
          return data;
        }).toList());
      } catch (e) {
        // Handle error
      }

      // Get general admin notifications (not user-specific)
      try {
        // Get all notifications and filter out user-specific ones
        final allNotificationsSnapshot = await firestore
            .collection(AppConstants.notificationsCollection)
            .orderBy('createdAt', descending: true)
            .limit(100)
            .get();

        final userSpecificIds = allNotifications.map((n) => n['id']).toSet();
        
        allNotifications.addAll(allNotificationsSnapshot.docs.map((doc) {
          final data = doc.data();
          // Only add if it's not user-specific (doesn't have userId or userId is null/empty)
          if (!userSpecificIds.contains(doc.id)) {
            final userId = data['userId'];
            if (userId == null || userId == '' || userId != currentUser!.uid) {
              data['id'] = doc.id;
              data['type'] = data['type'] ?? 'general';
              data['read'] = data['read'] ?? false;
              return data;
            }
          }
          return null;
        }).where((item) => item != null).cast<Map<String, dynamic>>().toList());
      } catch (e) {
        // Handle error
      }

      // Get admin replies to user messages
      try {
        final chatsSnapshot = await firestore
            .collection(AppConstants.chatsCollection)
            .where('userId', isEqualTo: currentUser!.uid)
            .limit(10)
            .get();

        for (var chatDoc in chatsSnapshot.docs) {
          final chatId = chatDoc.id;
          
          // Get all messages to determine conversation flow
          final allMessagesSnapshot = await firestore
              .collection(AppConstants.chatsCollection)
              .doc(chatId)
              .collection(AppConstants.messagesCollection)
              .orderBy('timestamp', descending: false)
              .get();

          if (allMessagesSnapshot.docs.isEmpty) continue;

          // Find the last admin message that came after a user message
          // (i.e., admin replied to user)
          List<Map<String, dynamic>> messages = allMessagesSnapshot.docs
              .map((doc) => {
                    'id': doc.id,
                    ...doc.data(),
                  })
              .toList();

          // Process messages in chronological order
          for (int i = messages.length - 1; i >= 0; i--) {
            final message = messages[i];
            final senderRole = message['senderRole'] as String?;
            final timestamp = message['timestamp'] as Timestamp?;

            if (senderRole == 'admin' && timestamp != null) {
              // Check if there's a user message before this admin message
              bool hasUserMessageBefore = false;
              DateTime? userMessageTime;
              
              for (int j = i - 1; j >= 0; j--) {
                if (messages[j]['senderRole'] == 'user') {
                  hasUserMessageBefore = true;
                  final userTimestamp = messages[j]['timestamp'] as Timestamp?;
                  if (userTimestamp != null) {
                    userMessageTime = userTimestamp.toDate();
                  }
                  break;
                }
              }

              // If admin message exists and there was a user message before it,
              // create a notification for the most recent admin reply
              if (hasUserMessageBefore && userMessageTime != null) {
                final adminMessageTime = timestamp.toDate();
                // Only create notification if admin replied after user's message
                if (adminMessageTime.isAfter(userMessageTime)) {
                  final notificationId = 'admin_reply_${chatId}_${message['id']}';
                  // Check if already added
                  if (!allNotifications.any((n) => n['id'] == notificationId)) {
                    allNotifications.add({
                      'id': notificationId,
                      'type': 'admin_reply',
                      'title': 'Admin Reply',
                      'message': message['message'] ?? 'Admin replied to your message',
                      'createdAt': adminMessageTime.toIso8601String(),
                      'chatId': chatId,
                      'read': false,
                    });
                    // Only add the most recent admin reply per chat
                    break;
                  }
                }
              }
            }
          }
        }
      } catch (e) {
        // Handle error - might need index for timestamp ordering
        // Fallback: Get latest admin messages without complex filtering
        try {
          final chatsSnapshot = await firestore
              .collection(AppConstants.chatsCollection)
              .where('userId', isEqualTo: currentUser!.uid)
              .limit(5)
              .get();

          for (var chatDoc in chatsSnapshot.docs) {
            final chatId = chatDoc.id;
            final lastAdminMessage = await firestore
                .collection(AppConstants.chatsCollection)
                .doc(chatId)
                .collection(AppConstants.messagesCollection)
                .where('senderRole', isEqualTo: 'admin')
                .orderBy('timestamp', descending: true)
                .limit(1)
                .get();

            if (lastAdminMessage.docs.isNotEmpty) {
              final messageDoc = lastAdminMessage.docs.first;
              final messageData = messageDoc.data();
              final timestamp = messageData['timestamp'] as Timestamp?;

              if (timestamp != null) {
                final notificationId = 'admin_reply_${chatId}_${messageDoc.id}';
                if (!allNotifications.any((n) => n['id'] == notificationId)) {
                  allNotifications.add({
                    'id': notificationId,
                    'type': 'admin_reply',
                    'title': 'Admin Reply',
                    'message': messageData['message'] ?? 'Admin replied to your message',
                    'createdAt': timestamp.toDate().toIso8601String(),
                    'chatId': chatId,
                    'read': false,
                  });
                }
              }
            }
          }
        } catch (e2) {
          // Handle fallback error
        }
      }

      // Sort all notifications by date
      allNotifications.sort((a, b) {
        final aDate = _getDateTime(a['createdAt']);
        final bDate = _getDateTime(b['createdAt']);
        if (aDate == null || bDate == null) return 0;
        return bDate.compareTo(aDate);
      });

      return allNotifications;
    } catch (e) {
      return [];
    }
  }

  // Get unread count
  static Future<int> getUnreadCount() async {
    if (currentUser == null) {
      return 0;
    }

    try {
      final notifications = await getAllUserNotifications();
      return notifications.where((n) => n['read'] != true).length;
    } catch (e) {
      return 0;
    }
  }

  // Mark notification as read
  static Future<void> markAsRead(String notificationId) async {
    if (currentUser == null) {
      return;
    }

    try {
      // Check if it's a user-specific notification
      await firestore
          .collection(AppConstants.notificationsCollection)
          .doc(notificationId)
          .update({'read': true});
    } catch (e) {
      // Handle error (might be an admin_reply notification which doesn't have a document)
    }
  }

  // Mark all notifications as read
  static Future<void> markAllAsRead() async {
    if (currentUser == null) {
      return;
    }

    try {
      final notifications = await getAllUserNotifications();
      for (var notification in notifications) {
        if (notification['read'] != true && notification['id'].toString().startsWith('admin_reply_') == false) {
          try {
            await firestore
                .collection(AppConstants.notificationsCollection)
                .doc(notification['id'])
                .update({'read': true});
          } catch (e) {
            // Skip if error (might be admin_reply which doesn't have a document)
          }
        }
      }
    } catch (e) {
      // Handle error
    }
  }

  // Helper to get DateTime from various formats
  static DateTime? _getDateTime(dynamic dateValue) {
    if (dateValue == null) return null;
    if (dateValue is DateTime) return dateValue;
    if (dateValue is Timestamp) return dateValue.toDate();
    if (dateValue is String) {
      try {
        return DateTime.parse(dateValue);
      } catch (e) {
        return null;
      }
    }
    return null;
  }
}

