import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import '../../core/network/api_client_provider.dart';
import '../../core/utils/constants.dart';
import '../../main.dart';
import 'profile_provider.dart';

final authNotifierProvider = StateNotifierProvider<AuthNotifier, AsyncValue<void>>((ref) {
  return AuthNotifier(ref);
});

class AuthNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref ref;
  AuthNotifier(this.ref) : super(const AsyncData(null));

  Future<bool> login(String emailOrMobile, String password) async {
    state = const AsyncLoading();
    try {
      final apiClient = ref.read(apiClientProvider);
      
      // Basic check if it's an email or mobile
      final isEmail = emailOrMobile.contains('@');
      final body = {
        if (isEmail) 'email': emailOrMobile else 'mobile': emailOrMobile,
        'password': password,
      };

      final response = await apiClient.loginVendor(body);
      
      // Save token securely if present
      final token = response['accessToken'] ?? response['token'];
      if (token != null) {
        await AppConstants.storage.delete(key: AppConstants.vendorTokenKey); // enforce clean state
        await AppConstants.storage.write(key: AppConstants.vendorTokenKey, value: token.toString());
      }
      
      // Save vendor profile data locally for caching
      final vendorData = response['vendor'] ?? response['data'] ?? response;
      if (vendorData != null) {
        final prefs = ref.read(sharedPreferencesProvider);
        await prefs.setString('VENDOR_DATA', jsonEncode(vendorData));
      }
      
      ref.invalidate(vendorProfileProvider); // Force profile reload on login
      
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }

  Future<bool> register(Map<String, dynamic> data) async {
    state = const AsyncLoading();
    try {
      final apiClient = ref.read(apiClientProvider);
      await apiClient.registerVendor(data);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }

  Future<bool> verifyOtp(String mobile, String otp) async {
    state = const AsyncLoading();
    try {
      final apiClient = ref.read(apiClientProvider);
      final response = await apiClient.verifyOtp({'mobile': mobile, 'otp': otp});
      
      final token = response['accessToken'] ?? response['token'];
      if (token != null) {
        await AppConstants.storage.delete(key: AppConstants.vendorTokenKey); // enforce clean state
        await AppConstants.storage.write(key: AppConstants.vendorTokenKey, value: token.toString());
      }
      
      final vendorData = response['vendor'] ?? response['data'] ?? response;
      if (vendorData != null) {
        final prefs = ref.read(sharedPreferencesProvider);
        await prefs.setString('VENDOR_DATA', jsonEncode(vendorData));
      }
      
      ref.invalidate(vendorProfileProvider); // Force profile reload on OTP verify
      
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}
