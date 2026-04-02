import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'api_client.dart';
import 'dio_provider.dart';

part 'api_client_provider.g.dart';

@riverpod
ApiClient apiClient(ApiClientRef ref) {
  final dio = ref.watch(dioProvider);
  return ApiClient(dio);
}
