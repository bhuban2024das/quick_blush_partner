import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client_provider.dart';
import '../../core/utils/constants.dart';
import '../../main.dart'; // for sharedPreferencesProvider
import 'package:flutter_background_service/flutter_background_service.dart';

import 'dart:convert'; // To use jsonEncode/jsonDecode

final vendorProfileProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final prefs = ref.read(sharedPreferencesProvider);
  final apiClient = ref.watch(apiClientProvider);
  try {
    final response = await apiClient.getProfile();
    final dataToSave = response['vendor'] ?? response['data'] ?? response;
    await prefs.setString('VENDOR_DATA', jsonEncode(dataToSave));
    return response;
  } catch (e) {
    final localData = prefs.getString('VENDOR_DATA');
    if (localData != null) {
      return {'vendor': jsonDecode(localData)};
    }
    rethrow;
  }
});

final authLogoutProvider = Provider<Future<void> Function()>((ref) {
  return () async {
    // 0. Stop the background socket & location service for the previous user
    FlutterBackgroundService().invoke('stopService');
    
    // 1. Delete Secure Token explicitly
    await AppConstants.storage.delete(key: AppConstants.vendorTokenKey);
    // 2. Clear SharedPreferences
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.remove('VENDOR_DATA');
    // 3. Invalidate API Profile / States
    ref.invalidate(vendorProfileProvider);
  };
});
