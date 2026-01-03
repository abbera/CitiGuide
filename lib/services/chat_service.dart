import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_service.dart';

class ChatService {
  // Get admin chats stream - returns all chats where admin can see messages
  static Stream<QuerySnapshot> getAdminChatsStream() {
    return FirebaseService.firestore
        .collection('admin_chats')
        .orderBy('lastMessageTime', descending: true)
        .snapshots();
  }

  // Get messages stream for a specific chat
  static Stream<QuerySnapshot> getMessagesStream(String chatId) {
    return FirebaseService.firestore
        .collection('admin_chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots();
  }

  // Mark messages as read
  static Future<void> markMessagesAsRead(String chatId, String adminId) async {
    try {
      final messagesSnapshot = await FirebaseService.firestore
          .collection('admin_chats')
          .doc(chatId)
          .collection('messages')
          .where('read', isEqualTo: false)
          .where('senderRole', isNotEqualTo: 'admin')
          .get();

      final batch = FirebaseService.firestore.batch();
      for (var doc in messagesSnapshot.docs) {
        batch.update(doc.reference, {'read': true});
      }
      await batch.commit();

      // Update unread count in chat document
      await FirebaseService.firestore
          .collection('admin_chats')
          .doc(chatId)
          .update({'unreadCount': 0});
    } catch (e) {
      print('Error marking messages as read: $e');
    }
  }

  // Send a message
  static Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String senderName,
    required String senderRole,
    String message = '',
    String? imageUrl,
    String? fileUrl,
    String? fileName,
    String? fileType,
  }) async {
    try {
      final timestamp = FieldValue.serverTimestamp();
      final messageData = {
        'senderId': senderId,
        'senderName': senderName,
        'senderRole': senderRole,
        'message': message,
        'timestamp': timestamp,
        'read': senderRole == 'admin', // Admin messages are auto-read
        'messageType': imageUrl != null
            ? 'image'
            : fileUrl != null
                ? (fileType == 'video' ? 'video' : 'file')
                : 'text',
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (fileUrl != null) 'fileUrl': fileUrl,
        if (fileName != null) 'fileName': fileName,
        if (fileType != null) 'fileType': fileType,
      };

      // Add message to messages subcollection
      await FirebaseService.firestore
          .collection('admin_chats')
          .doc(chatId)
          .collection('messages')
          .add(messageData);

      // Update chat document with last message info
      final lastMessage = message.isNotEmpty
          ? message
          : imageUrl != null
              ? 'Image'
              : fileUrl != null
                  ? 'File: ${fileName ?? "File"}'
                  : '';

      await FirebaseService.firestore.collection('admin_chats').doc(chatId).update({
        'lastMessage': lastMessage,
        'lastMessageTime': timestamp,
        if (senderRole != 'admin') 'unreadCount': FieldValue.increment(1),
      });
    } catch (e) {
      print('Error sending message: $e');
      rethrow;
    }
  }

  // Update user online status
  static Future<void> updateUserOnlineStatus(String userId, bool isOnline) async {
    try {
      await FirebaseService.firestore.collection('users').doc(userId).update({
        'isOnline': isOnline,
        'lastSeen': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating user online status: $e');
    }
  }

  // Get or create chat ID for a user
  static Future<String> getChatId(String userId) async {
    try {
      // Check if chat already exists
      final existingChats = await FirebaseService.firestore
          .collection('admin_chats')
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (existingChats.docs.isNotEmpty) {
        return existingChats.docs.first.id;
      }

      // Create new chat
      final userDoc = await FirebaseService.firestore.collection('users').doc(userId).get();
      final userName = userDoc.data()?['name'] ?? 'User';
      final userEmail = userDoc.data()?['email'] ?? '';

      final chatDoc = await FirebaseService.firestore.collection('admin_chats').add({
        'userId': userId,
        'userName': userName,
        'userEmail': userEmail,
        'lastMessage': '',
        'lastMessageTime': FieldValue.serverTimestamp(),
        'unreadCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return chatDoc.id;
    } catch (e) {
      print('Error getting chat ID: $e');
      rethrow;
    }
  }

  // Get typing indicator stream
  static Stream<DocumentSnapshot> getTypingIndicatorStream(String chatId) {
    return FirebaseService.firestore
        .collection('admin_chats')
        .doc(chatId)
        .snapshots();
  }

  // Get user status stream
  static Stream<DocumentSnapshot> getUserStatusStream(String userId) {
    return FirebaseService.firestore
        .collection('users')
        .doc(userId)
        .snapshots();
  }

  // Set typing indicator
  static Future<void> setTypingIndicator(String chatId, String userId, bool isTyping) async {
    try {
      await FirebaseService.firestore.collection('admin_chats').doc(chatId).update({
        'typing': isTyping,
        'typingUserId': isTyping ? userId : null,
      });
    } catch (e) {
      print('Error setting typing indicator: $e');
    }
  }
}
