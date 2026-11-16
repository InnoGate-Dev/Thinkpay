import '../core/constant/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../model/paged_result.dart';

class GoalService {
  final ApiClient _apiClient;

  GoalService(this._apiClient);

  /// Unwraps the standard `{"data": {...}}` success envelope.
  ///
  /// The backend wraps every single-goal payload in a `data` key, so parsing
  /// the raw body directly would yield an empty goal (0 target / 0 saved,
  /// which reads as "completed").
  Map<String, dynamic> _unwrap(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is Map<String, dynamic>) return data;
    return response;
  }

  /// Creates a new goal.
  /// [type] must be "S" (savings), "I" (investing), or "L" (loan/debt).
  Future<Map<String, dynamic>> createGoal({
    required String name,
    required String type,
    required String targetAmount,
    String actualAmount = '0.00',
    String expectedMonthlySpend = '0.00',
    bool isComplete = false,
  }) async {
    final data = {
      'name': name,
      'type': type,
      'target_amount': targetAmount,
      'actual_amount': actualAmount,
      'expected_monthly_spend': expectedMonthlySpend,
      'is_complete': isComplete,
    };
    final response =
        await _apiClient.post(ApiEndpoints.goals, data: data)
            as Map<String, dynamic>;
    return _unwrap(response);
  }

  /// Returns one page of goals with the server's pagination metadata.
  ///
  /// `GET /goals` is paginated (default 20, hard cap 100 per page), so screens
  /// that only render a preview should request a small page instead of pulling
  /// the whole portfolio.
  Future<PagedResult<Map<String, dynamic>>> getGoalsPage({
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      ApiEndpoints.goals,
      queryParameters: {'page': page, 'limit': limit},
    );
    return PagedResult<Map<String, dynamic>>.fromResponse(
      response,
      (json) => json,
      requestedPage: page,
      requestedLimit: limit,
    );
  }

  /// Returns all goals for the authenticated user as a raw list.
  ///
  /// Pages are walked in bounded chunks (the server caps a page at 100 rows) so
  /// a large portfolio never arrives as one oversized response. Prefer
  /// [getGoalsPage] when only a preview or a single page is needed.
  Future<List<dynamic>> getGoals({int pageSize = 100, int maxPages = 20}) async {
    final all = <dynamic>[];
    for (var page = 1; page <= maxPages; page++) {
      final result = await getGoalsPage(page: page, limit: pageSize);
      all.addAll(result.items);
      if (!result.hasMore || result.items.isEmpty) break;
    }
    return all;
  }

  /// Fetches a single goal by its composite string ID (e.g. "42_S").
  Future<Map<String, dynamic>> getGoalById(String id) async {
    final response = await _apiClient.get(ApiEndpoints.goalById(id))
        as Map<String, dynamic>;
    return _unwrap(response);
  }

  /// Updates an existing goal.
  /// [id] is the composite goal ID (e.g. "42_S").
  Future<Map<String, dynamic>> updateGoal(
    String id, {
    required String name,
    required String type,
    required String targetAmount,
    required String actualAmount,
    String expectedMonthlySpend = '0.00',
    required bool isComplete,
  }) async {
    final data = {
      'name': name,
      'type': type,
      'target_amount': targetAmount,
      'actual_amount': actualAmount,
      'expected_monthly_spend': expectedMonthlySpend,
      'is_complete': isComplete,
    };
    final response =
        await _apiClient.put(ApiEndpoints.goalById(id), data: data)
            as Map<String, dynamic>;
    return _unwrap(response);
  }

  /// Adds a contribution as a delta to both independently maintained balances.
  Future<Map<String, dynamic>> addContribution(String id, String amount) async {
    final response = await _apiClient.post(
      ApiEndpoints.goalContributions(id),
      data: {'amount': amount},
    ) as Map<String, dynamic>;
    return _unwrap(response);
  }

  /// Deletes a goal by its composite string ID (e.g. "42_S").
  Future<void> deleteGoal(String id) async {
    await _apiClient.delete(ApiEndpoints.goalById(id));
  }
}
