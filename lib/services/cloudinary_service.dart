import 'dart:typed_data';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:crypto/crypto.dart';
import '../config/constants.dart';

class CloudinaryService {
  static final CloudinaryService _instance = CloudinaryService._internal();
  factory CloudinaryService() => _instance;
  CloudinaryService._internal();

  static const String _baseUrl = 'https://api.cloudinary.com/v1_1';

  Future<String?> uploadImage({
    required Uint8List imageBytes,
    required String folder,
    String? fileName,
  }) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final fileNameToUse = fileName ?? timestamp;
      
      // Create signature with all parameters that will be sent
      final signature = _generateSignature(
        timestamp: timestamp,
        folder: folder,
      );

      // Create multipart request
      final uri = Uri.parse('$_baseUrl/${AppConstants.cloudinaryCloudName}/image/upload');
      final request = http.MultipartRequest('POST', uri);
      
      // Add fields
      request.fields['api_key'] = AppConstants.cloudinaryApiKey;
      request.fields['timestamp'] = timestamp;
      request.fields['folder'] = folder;
      request.fields['signature'] = signature;
      
      // Add file
      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          imageBytes,
          filename: fileNameToUse,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        return jsonResponse['secure_url'] as String?;
      } else {
        final errorBody = response.body;
        print('Cloudinary upload error: ${response.statusCode} - $errorBody');
        // Try to parse error message
        try {
          final errorJson = json.decode(errorBody);
          final errorMessage = errorJson['error']?['message'] ?? errorBody;
          throw Exception('Cloudinary Error: $errorMessage');
        } catch (_) {
          throw Exception('Cloudinary upload failed: ${response.statusCode}');
        }
      }
    } catch (e) {
      print('Cloudinary upload error: $e');
      rethrow;
    }
  }

  Future<String?> uploadImageFromPath({
    required String imagePath,
    required String folder,
    String? fileName,
  }) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final fileNameToUse = fileName ?? timestamp;
      
      // Read file as bytes
      final imageBytes = await http.readBytes(Uri.file(imagePath));
      
      return await uploadImage(
        imageBytes: imageBytes,
        folder: folder,
        fileName: fileNameToUse,
      );
    } catch (e) {
      print('Cloudinary upload from path error: $e');
      return null;
    }
  }

  String _generateSignature({
    required String timestamp,
    required String folder,
  }) {
    // Cloudinary signature: All parameters (except file) sorted alphabetically + api_secret
    final params = {
      'folder': folder,
      'timestamp': timestamp,
    };
    
    // Sort parameters alphabetically
    final sortedParams = params.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    
    // Create string to sign: key1=value1&key2=value2
    final stringToSign = sortedParams
        .map((e) => '${e.key}=${e.value}')
        .join('&');
    
    // Append API secret
    final fullString = '$stringToSign${AppConstants.cloudinaryApiSecret}';
    
    // Generate SHA1 hash
    final bytes = utf8.encode(fullString);
    final hash = sha1.convert(bytes);
    
    return hash.toString();
  }

  // Upload any file (PDF, DOC, Video, etc.) to Cloudinary
  Future<String?> uploadFile({
    required Uint8List fileBytes,
    required String folder,
    required String fileName,
    String? resourceType, // 'raw' for files, 'image' for images, 'video' for videos
  }) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final resourceTypeToUse = resourceType ?? 'raw';
      
      // Create signature
      final signature = _generateFileSignature(
        timestamp: timestamp,
        folder: folder,
        resourceType: resourceTypeToUse,
      );

      // Create multipart request
      final uri = Uri.parse('$_baseUrl/${AppConstants.cloudinaryCloudName}/$resourceTypeToUse/upload');
      final request = http.MultipartRequest('POST', uri);
      
      // Add fields
      request.fields['api_key'] = AppConstants.cloudinaryApiKey;
      request.fields['timestamp'] = timestamp;
      request.fields['folder'] = folder;
      request.fields['resource_type'] = resourceTypeToUse;
      request.fields['signature'] = signature;
      
      // Add file
      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          fileBytes,
          filename: fileName,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        return jsonResponse['secure_url'] as String?;
      } else {
        final errorBody = response.body;
        print('Cloudinary file upload error: ${response.statusCode} - $errorBody');
        throw Exception('Cloudinary file upload failed: ${response.statusCode}');
      }
    } catch (e) {
      print('Cloudinary file upload error: $e');
      rethrow;
    }
  }

  String _generateFileSignature({
    required String timestamp,
    required String folder,
    required String resourceType,
  }) {
    final params = {
      'folder': folder,
      'resource_type': resourceType,
      'timestamp': timestamp,
    };
    
    final sortedParams = params.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    
    final stringToSign = sortedParams
        .map((e) => '${e.key}=${e.value}')
        .join('&');
    
    final fullString = '$stringToSign${AppConstants.cloudinaryApiSecret}';
    
    final bytes = utf8.encode(fullString);
    final hash = sha1.convert(bytes);
    
    return hash.toString();
  }

  Future<bool> deleteImage(String imageUrl) async {
    try {
      // Extract public_id from URL
      final uri = Uri.parse(imageUrl);
      final pathSegments = uri.pathSegments;
      if (pathSegments.isEmpty) return false;
      
      // Find the index of 'upload' to get the public_id
      final uploadIndex = pathSegments.indexOf('upload');
      if (uploadIndex == -1 || uploadIndex >= pathSegments.length - 1) {
        return false;
      }
      
      // Get public_id (everything after 'upload' and before version)
      final publicIdParts = pathSegments.sublist(uploadIndex + 1);
      String publicId = publicIdParts.join('/');
      
      // Remove file extension
      publicId = publicId.replaceAll(RegExp(r'\.(jpg|jpeg|png|gif|webp)$'), '');
      
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final signature = _generateDeleteSignature(publicId: publicId, timestamp: timestamp);
      
      final uri2 = Uri.parse('$_baseUrl/${AppConstants.cloudinaryCloudName}/image/destroy');
      final response = await http.post(
        uri2,
        body: {
          'public_id': publicId,
          'api_key': AppConstants.cloudinaryApiKey,
          'timestamp': timestamp,
          'signature': signature,
        },
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        return jsonResponse['result'] == 'ok';
      } else {
        print('Cloudinary delete error: ${response.statusCode} - ${response.body}');
        return false;
      }
    } catch (e) {
      print('Cloudinary delete error: $e');
      return false;
    }
  }

  String _generateDeleteSignature({
    required String publicId,
    required String timestamp,
  }) {
    // Cloudinary delete signature: public_id + timestamp + api_secret
    final params = {
      'public_id': publicId,
      'timestamp': timestamp,
    };
    
    final sortedParams = params.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    
    final stringToSign = sortedParams
        .map((e) => '${e.key}=${e.value}')
        .join('&');
    
    final fullString = '$stringToSign${AppConstants.cloudinaryApiSecret}';
    
    final bytes = utf8.encode(fullString);
    final hash = sha1.convert(bytes);
    
    return hash.toString();
  }
}
