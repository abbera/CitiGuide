class AppConstants {
  // App Info
  static const String appName = 'City Guide';
  static const String appVersion = '1.0.0';

  // Firebase Collections
  static const String citiesCollection = 'cities';
  static const String attractionsCollection = 'attractions';
  static const String reviewsCollection = 'reviews';
  static const String usersCollection = 'users';
  static const String notificationsCollection = 'notifications';
  static const String chatsCollection = 'chats';
  static const String messagesCollection = 'messages';
  static const String favoritesCollection = 'favorites';
  static const String passwordResetLogsCollection = 'password_reset_logs';
  static const String activityLogsCollection = 'activity_logs';

  // Storage Paths
  static const String profileImagesPath = 'profile_images';
  static const String attractionImagesPath = 'attraction_images';
  static const String cityImagesPath = 'city_images';

  // Shared Preferences Keys
  static const String selectedCityKey = 'selected_city';
  static const String userLoggedInKey = 'user_logged_in';
  static const String userIdKey = 'user_id';

  // API Keys Google Map
  static const String googleMapsApiKey = 'AIzaSyDxq2t5bqD_WO73O2MyFu3yTUvcpRN5G0A';
  
  // Cloudinary Configuration
  static const String cloudinaryCloudName = 'dxul5b5fx';
  static const String cloudinaryApiKey = '858966458454256';
  static const String cloudinaryApiSecret = 'NDPDSAswaaaU3d_puBea4VTtGAc';
  
  // Default Values
  static const double defaultRating = 0.0;
  static const int defaultReviewCount = 0;
  
  // Pagination
  static const int itemsPerPage = 20;
}

