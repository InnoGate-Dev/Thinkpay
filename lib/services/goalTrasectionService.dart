import 'package:Thinkpay/core/constant/api_endpoints.dart';
import '../core/network/api_client.dart';

class Goaltrasectionservice {
  final ApiClient _apiClient;

  Goaltrasectionservice(this._apiClient);

  /// Returns one page of goal transactions (the endpoint is paginated).
  Future<List<dynamic>> getGoalTransactions({
    int page = 1,
    int limit = 100,
  }) async {
    final response = await _apiClient.get(
      ApiEndpoints.getgoalTrasection(),
      queryParameters: {'page': page, 'limit': limit},
    );
    if (response is Map<String, dynamic>) {
      final data = response['data'];
      if (data is List) return data;
    } else if (response is List) {
      return response;
    }
    return <dynamic>[];
  }

  Future<Map<String, dynamic>> createGoalTrasection({
    required int goalId,
    required String amount,
    required DateTime transactionDateTime,
  }) async {
    final data = {
      'goal_id': goalId,
      'amount': amount.toString(),
      'transaction_date': transactionDateTime.toUtc().toIso8601String(),
    };
    final response = await _apiClient.post(
      ApiEndpoints.goalTrasections,
      data: data,
    );
    if (response is Map<String, dynamic> && response.containsKey('data')) {
      return response['data'] as Map<String, dynamic>;
    }
    return response as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateGoalTrasection(
    int id, {
    required String amount,
    required DateTime transactionDateTime,
  }) async {
    final data = {
      'amount': amount,
      'transaction_date': transactionDateTime.toUtc().toIso8601String(),
    };
    final response = await _apiClient.put(
      ApiEndpoints.goalTrasectionById(id),
      data: data,
    );
    if (response is Map<String, dynamic> && response.containsKey('data')) {
      return response['data'] as Map<String, dynamic>;
    }
    return response as Map<String, dynamic>;
  }

  Future<void> deleteGoalTrasection(int id) async {
    await _apiClient.delete(ApiEndpoints.goalTrasectionById(id));
  }
}
