import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client_provider.dart';

final categoryProvider = FutureProvider.autoDispose<List<dynamic>>((ref) async {
  final apiClient = ref.watch(apiClientProvider);
  try {
    final response = await apiClient.getCategories();
    if (response is List) return response;
    if (response is Map && response['data'] != null) return response['data'];
    if (response is Map && response['categories'] != null) return response['categories'];
    return [];
  } catch (e) {
    // If API fails or endpoint doesn't exist, return dummy data as requested
    return [
      {"id": "hair-care", "name": "Hair Care"},
      {"id": "nails", "name": "Nails"},
      {"id": "massage", "name": "Massage"},
      {"id": "facial", "name": "Facial"},
      {"id": "makeup", "name": "Makeup"}
    ];
  }
});
