import '../core/constant/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../model/paged_result.dart';

/// Network service layer for the `/categories` resource.
///
/// Responsible only for making HTTP calls and returning raw decoded JSON.
/// All business logic and model mapping belongs to [CategoryRepository].
class CategoryService {
  final ApiClient _apiClient;

  const CategoryService(this._apiClient);

  // ── Create ─────────────────────────────────────────────────────────────────

  /// Creates a new category.
  ///
  /// [type] must be one of `"INCOME"`, `"EXPENSE"`, or `"TRANSFER"`.
  /// [actualAmount] and [expectedAmount] are optional decimal strings;
  /// the backend defaults them to `"0.00"` when omitted.
  Future<Map<String, dynamic>> createCategory({
    required String name,
    required String type,
    String? actualAmount,
    String? expectedAmount,
  }) async {
    final body = <String, dynamic>{
      'name': name,
      'type': type,
      'actual_amount': ?actualAmount,
      'expected_amount': ?expectedAmount,
    };
    final response =
        await _apiClient.post(ApiEndpoints.categories, data: body);
    // Backend wraps all success responses in {"data": ...}
    return (response as Map<String, dynamic>)['data'] as Map<String, dynamic>;
  }

  // ── Read ───────────────────────────────────────────────────────────────────

  /// Returns one page of categories with the server's pagination metadata.
  Future<PagedResult<Map<String, dynamic>>> getCategoriesPage({
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      ApiEndpoints.categories,
      queryParameters: {'page': page, 'limit': limit},
    );
    return PagedResult<Map<String, dynamic>>.fromResponse(
      response,
      (json) => json,
      requestedPage: page,
      requestedLimit: limit,
    );
  }

  /// Returns all categories belonging to the authenticated user.
  ///
  /// Pages are walked in bounded chunks so a heavily customised category set
  /// never arrives as one oversized response.
  Future<List<Map<String, dynamic>>> getCategories({
    int pageSize = 100,
    int maxPages = 20,
  }) async {
    final all = <Map<String, dynamic>>[];
    for (var page = 1; page <= maxPages; page++) {
      final result = await getCategoriesPage(page: page, limit: pageSize);
      all.addAll(result.items);
      if (!result.hasMore || result.items.isEmpty) break;
    }
    return all;
  }

  /// Returns a single category by its [id].
  Future<Map<String, dynamic>> getCategoryById(int id) async {
    final response = await _apiClient.get(ApiEndpoints.categoryById(id));
    return (response as Map<String, dynamic>)['data'] as Map<String, dynamic>;
  }

  // ── Update ─────────────────────────────────────────────────────────────────

  /// Updates an existing category identified by [id].
  ///
  /// Both [name] and [type] are required by the backend validator.
  /// Supply [actualAmount] / [expectedAmount] to override the stored values;
  /// omit them to let the backend keep the existing ones.
  Future<Map<String, dynamic>> updateCategory(
    int id, {
    required String name,
    required String type,
    String? actualAmount,
    String? expectedAmount,
  }) async {
    final body = <String, dynamic>{
      'name': name,
      'type': type,
      'actual_amount': ?actualAmount,
      'expected_amount': ?expectedAmount,
    };
    final response =
        await _apiClient.put(ApiEndpoints.categoryById(id), data: body);
    return (response as Map<String, dynamic>)['data'] as Map<String, dynamic>;
  }

  // ── Delete ─────────────────────────────────────────────────────────────────

  /// Deletes the category with the given [id].
  ///
  /// The backend returns 204 No Content on success.
  Future<void> deleteCategory(int id) async {
    await _apiClient.delete(ApiEndpoints.categoryById(id));
  }
}