import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

final vendorJobsProvider = FutureProvider.autoDispose<List<dynamic>>((ref) async {
  final apiClient = ref.watch(apiClientProvider);
  try {
    // Run both API requests concurrently
    final pendingFuture = apiClient.getPendingJobs().catchError((e) => <dynamic>[]);
    final historyFuture = apiClient.getHistoryJobs().catchError((e) => <dynamic>[]);
    
    final List<dynamic> results = await Future.wait([pendingFuture, historyFuture]);
    final pendingResponse = results[0];
    final historyResponse = results[1];

    List<dynamic> rawPending = [];
    if (pendingResponse is List) {
      rawPending = pendingResponse;
    } else {
      rawPending = pendingResponse['jobs'] ?? pendingResponse['data'] ?? [];
    }

    List<dynamic> rawHistory = [];
    if (historyResponse is List) {
      rawHistory = historyResponse;
    } else {
      rawHistory = historyResponse['jobs'] ?? historyResponse['data'] ?? [];
    }

    // Combine both lists
    final allRawJobs = [...rawPending, ...rawHistory];

    // STRICTLY FILTER: Only show jobs legally assigned to THIS vendor.
    // Ensure we don't accidentally load Unassigned or Global CONFIRMED jobs on the Dashboard.
    final prefs = await SharedPreferences.getInstance();
    final dataStr = prefs.getString('VENDOR_DATA');
    if (dataStr != null) {
      final vendorData = jsonDecode(dataStr);
      final myVendorId = vendorData['_id'] ?? vendorData['id'];

      final filteredJobs = allRawJobs.where((job) {
        final assignedVendor = job['vendor'];
        if (assignedVendor == null) return false;
        final assignedId = assignedVendor['_id'] ?? assignedVendor['id'];
        return assignedId == myVendorId;
      }).toList();

      return filteredJobs;
    }

    return allRawJobs; // Fallback if no vendor data in prefs
  } catch (e) {
    print("Error parsing jobs in provider: $e");
    return [];
  }
});
