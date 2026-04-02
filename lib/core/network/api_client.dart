import 'package:dio/dio.dart';

class ApiClient {
  final Dio _dio;

  ApiClient(this._dio);

  // ------------------------------------------------------------
  // AUTHENTICATION
  // ------------------------------------------------------------
  Future<Map<String, dynamic>> registerVendor(Map<String, dynamic> body) async {
    final response = await _dio.post('/api/vendors/register', data: body);
    return response.data;
  }

  Future<Map<String, dynamic>> verifyOtp(Map<String, dynamic> body) async {
    final response = await _dio.post('/api/vendors/verify-otp', data: body);
    return response.data;
  }

  Future<Map<String, dynamic>> loginVendor(Map<String, dynamic> body) async {
    final response = await _dio.post('/api/vendors/login', data: body);
    return response.data;
  }

  Future<Map<String, dynamic>> uploadDocument(Map<String, dynamic> body) async {
    final response = await _dio.post('/api/vendors/document', data: body);
    return response.data;
  }

  Future<dynamic> getCategories() async {
    final response = await _dio.get('/api/categories');
    return response.data;
  }

  // ------------------------------------------------------------
  // PROFILE & SUBSCRIPTION
  // ------------------------------------------------------------
  Future<Map<String, dynamic>> getProfile() async {
    final response = await _dio.get('/api/vendors/profile');
    return response.data;
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> body) async {
    final response = await _dio.put('/api/vendors/profile', data: body);
    return response.data;
  }

  Future<Map<String, dynamic>> getSubscription() async {
    final response = await _dio.get('/api/vendors/subscription');
    return response.data;
  }

  Future<Map<String, dynamic>> purchaseSubscription(Map<String, dynamic> body) async {
    final response = await _dio.post('/api/vendors/subscription/purchase', data: body);
    return response.data;
  }

  // ------------------------------------------------------------
  // JOB MANAGEMENT
  // ------------------------------------------------------------
  Future<dynamic> getPendingJobs() async {
    final response = await _dio.get('/api/vendors/jobs/pending');
    return response.data;
  }

  Future<dynamic> getHistoryJobs() async {
    final response = await _dio.get('/api/vendors/jobs/history');
    return response.data;
  }

  Future<Map<String, dynamic>> acceptJob(String bookingId) async {
    final response = await _dio.post('/api/vendors/jobs/$bookingId/accept');
    return response.data;
  }

  Future<Map<String, dynamic>> rejectJob(String bookingId) async {
    final response = await _dio.post('/api/vendors/jobs/$bookingId/reject');
    return response.data;
  }

  Future<Map<String, dynamic>> updateJobStatus(String bookingId, Map<String, dynamic> body) async {
    final response = await _dio.put('/api/vendors/jobs/$bookingId/status', data: body);
    return response.data;
  }

  Future<Map<String, dynamic>> getRouteAndETA(String bookingId) async {
    final response = await _dio.get('/api/bookings/$bookingId/route-eta');
    return response.data;
  }

  Future<Map<String, dynamic>> confirmVendorPayment(String bookingId, Map<String, dynamic> body) async {
    final response = await _dio.post('/api/vendors/jobs/$bookingId/confirm-payment', data: body);
    return response.data;
  }

  // ------------------------------------------------------------
  // EARNINGS
  // ------------------------------------------------------------
  Future<Map<String, dynamic>> getEarnings() async {
    final response = await _dio.get('/api/vendors/earnings');
    return response.data;
  }

  Future<Map<String, dynamic>> requestPayout(Map<String, dynamic> body) async {
    final response = await _dio.post('/api/vendors/earnings/payout', data: body);
    return response.data;
  }

  // ------------------------------------------------------------
  // BOOKING EXECUTION
  // ------------------------------------------------------------
  Future<Map<String, dynamic>> markEnRoute(Map<String, dynamic> body) async {
    final response = await _dio.post('/api/bookings/en-route', data: body);
    return response.data;
  }
  
  Future<Map<String, dynamic>> markArrived(Map<String, dynamic> body) async {
    final response = await _dio.post('/api/bookings/arrived', data: body);
    return response.data;
  }
  
  Future<Map<String, dynamic>> startService(Map<String, dynamic> body) async {
    final response = await _dio.post('/api/bookings/start', data: body);
    return response.data;
  }
  
  Future<Map<String, dynamic>> endService(Map<String, dynamic> body) async {
    final response = await _dio.post('/api/bookings/end', data: body);
    return response.data;
  }

  Future<Map<String, dynamic>> addAddon(Map<String, dynamic> body) async {
    final response = await _dio.post('/api/bookings/add-addon', data: body);
    return response.data;
  }
  
  Future<Map<String, dynamic>> removeAddon(Map<String, dynamic> body) async {
    final response = await _dio.post('/api/bookings/remove-addon', data: body);
    return response.data;
  }
}
