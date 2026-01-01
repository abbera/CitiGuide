import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/constants.dart';
import 'firebase_service.dart';

class ChatService {
  static FirebaseFirestore get firestore => FirebaseService.firestore;

  // Get or create chat ID between admin and user
  static Future<String> getChatId(String userId) async {
    try {
      // Check if chat already exists
      final chatQuery = await firestore
          .collection(AppConstants.chatsCollection)
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (chatQuery.docs.isNotEmpty) {
        return chatQuery.docs.first.id;
      }

      // Create new chat
      final chatDoc = await firestore.collection(AppConstants.chatsCollection).add({
        'userId': userId,
        'adminId': 'admin', // Admin ID
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastMessage': '',
        'lastMessageTime': FieldValue.serverTimestamp(),
      });

      return chatDoc.id;
    } catch (e) {
      print('Error getting chat ID: $e');
      rethrow;
    }
  }

  // Send message
  static Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String senderName,
    required String senderRole, // 'admin' or 'user'
    required String message,
    String? imageUrl,
    String? fileUrl,
    String? fileName,
    String? fileType,
  }) async {
    try {
      // Add message to messages collection
      final messageData = {
        'senderId': senderId,
        'senderName': senderName,
        'senderRole': senderRole,
        'message': message,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
      };
      
      // Add image if provided
      if (imageUrl != null && imageUrl.isNotEmpty) {
        messageData['imageUrl'] = imageUrl;
        messageData['messageType'] = 'image';
      }
      
      // Add file if provided
      if (fileUrl != null && fileUrl.isNotEmpty) {
        messageData['fileUrl'] = fileUrl;
        messageData['fileName'] = fileName ?? 'file';
        messageData['fileType'] = fileType ?? 'file';
        // Check if it's a video
        if (fileType != null && (fileType.contains('video') || fileType == 'video')) {
          messageData['messageType'] = 'video';
        } else {
          messageData['messageType'] = 'file';
        }
      }
      
      if (imageUrl == null && fileUrl == null) {
        messageData['messageType'] = 'text';
      }
      
      await firestore
          .collection(AppConstants.chatsCollection)
          .doc(chatId)
          .collection(AppConstants.messagesCollection)
          .add(messageData);

      // Update chat document
      final lastMessageText = imageUrl != null 
          ? '📷 Image' 
          : fileUrl != null 
              ? '📎 ${fileName ?? "File"}' 
              : message;
      
      await firestore.collection(AppConstants.chatsCollection).doc(chatId).update({
        'lastMessage': lastMessageText,
        'lastMessageTime': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error sending message: $e');
      rethrow;
    }
  }

  // Get messages stream for real-time updates
  static Stream<QuerySnapshot> getMessagesStream(String chatId) {
    return firestore
        .collection(AppConstants.chatsCollection)
        .doc(chatId)
        .collection(AppConstants.messagesCollection)
        .orderBy('timestamp', descending: false)
        .snapshots();
  }

  // Get all chats for admin
  static Stream<QuerySnapshot> getAdminChatsStream() {
    return firestore
        .collection(AppConstants.chatsCollection)
        .orderBy('updatedAt', descending: true)
        .snapshots();
  }

  // Get user chat
  static Future<DocumentSnapshot?> getUserChat(String userId) async {
    try {
      final chatQuery = await firestore
          .collection(AppConstants.chatsCollection)
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (chatQuery.docs.isNotEmpty) {
        return chatQuery.docs.first;
      }
      return null;
    } catch (e) {
      print('Error getting user chat: $e');
      return null;
    }
  }

  // Mark messages as read
  static Future<void> markMessagesAsRead(String chatId, String currentUserId) async {
    try {
      // First get all unread messages (without senderId filter to avoid index requirement)
      final messagesSnapshot = await firestore
          .collection(AppConstants.chatsCollection)
          .doc(chatId)
          .collection(AppConstants.messagesCollection)
          .where('read', isEqualTo: false)
          .get();

      // Filter client-side and update only messages from other users
      final batch = firestore.batch();
      int updateCount = 0;
      
      for (var doc in messagesSnapshot.docs) {
        final messageData = doc.data();
        final senderId = messageData['senderId'] ?? '';
        
        // Only mark as read if message is from someone else
        if (senderId != currentUserId) {
          batch.update(doc.reference, {'read': true});
          updateCount++;
        }
      }
      
      // Only commit if there are updates to make
      if (updateCount > 0) {
        await batch.commit();
      }
    } catch (e) {
      print('Error marking messages as read: $e');
      // Silently fail - this is not critical functionality
    }
  }

  // Update user online status
  static Future<void> updateUserOnlineStatus(String userId, bool isOnline) async {
    try {
      await firestore.collection('users').doc(userId).update({
        'isOnline': isOnline,
        'lastSeen': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating online status: $e');
    }
  }

  // Get user online status stream
  static Stream<DocumentSnapshot> getUserStatusStream(String userId) {
    return firestore.collection('users').doc(userId).snapshots();
  }

  // Set typing indicator
  static Future<void> setTypingIndicator(String chatId, String userId, bool isTyping) async {
    try {
      await firestore.collection(AppConstants.chatsCollection).doc(chatId).update({
        'typing': isTyping,
        'typingUserId': isTyping ? userId : null,
        'typingTimestamp': isTyping ? FieldValue.serverTimestamp() : null,
      });
    } catch (e) {
      print('Error setting typing indicator: $e');
    }
  }

  // Get typing indicator stream
  static Stream<DocumentSnapshot> getTypingIndicatorStream(String chatId) {
    return firestore.collection(AppConstants.chatsCollection).doc(chatId).snapshots();
  }
}

