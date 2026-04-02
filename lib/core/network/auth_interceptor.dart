import 'package:dio/dio.dart';
import '../utils/constants.dart';

class AuthInterceptor extends Interceptor {
  @override
  Future<void> onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    // Skip adding token for auth routes to prevent circular logic
    if (options.path.contains('/api/auth/login') ||
        options.path.contains('/api/auth/send-otp') ||
        options.path.contains('/api/vendors/login') ||
        options.path.contains('/api/vendors/register') ||
        options.path.contains('/api/vendors/verify-otp')) {
      return handler.next(options);
    }

    // Retrieve vendor token from storage
    final token = await AppConstants.storage.read(key: AppConstants.vendorTokenKey);
    
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    
    return handler.next(options);
  }
}
