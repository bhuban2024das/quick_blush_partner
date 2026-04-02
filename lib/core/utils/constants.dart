import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AppConstants {
  static const String baseUrl = 'https://www.quickblush.in';
  static const String vendorTokenKey = 'VENDOR_TOKEN';
  
  // Storage instance
  static const storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );
}
