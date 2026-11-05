import '../core/constant/api_endpoints.dart';
import '../core/constant/app_config.dart';
import '../core/network/api_client.dart';
import '../model/credit_card_model.dart';
import '../model/paged_result.dart';

/// Network service layer for the `/credit-cards` resource.
///
/// Follows the standard architecture pattern used across the app by
/// utilizing [ApiClient] and [ApiEndpoints].
class CreditCardService {
  final ApiClient _apiClient;

  CreditCardService([ApiClient? apiClient])
      : _apiClient = apiClient ?? ApiClient(baseUrl: AppConfig.baseUrl);

  /// Returns one page of credit cards with the server's pagination metadata.
  Future<PagedResult<CreditCardModel>> fetchCardsPage({
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      ApiEndpoints.creditCards,
      queryParameters: {'page': page, 'limit': limit},
    );
    return PagedResult<CreditCardModel>.fromResponse(
      response,
      CreditCardModel.fromJson,
      requestedPage: page,
      requestedLimit: limit,
    );
  }

  /// Returns all credit cards for the authenticated user.
  ///
  /// Pages are walked in bounded chunks so the card list never arrives as one
  /// oversized response.
  Future<List<CreditCardModel>> fetchCards({
    int pageSize = 100,
    int maxPages = 20,
  }) async {
    final all = <CreditCardModel>[];
    for (var page = 1; page <= maxPages; page++) {
      final result = await fetchCardsPage(page: page, limit: pageSize);
      all.addAll(result.items);
      if (!result.hasMore || result.items.isEmpty) break;
    }
    return all;
  }

  /// Creates a new credit card and returns the persisted record.
  Future<CreditCardModel> createCard(CreditCardModel draft) async {
    final response = await _apiClient.post(
      ApiEndpoints.creditCards,
      data: draft.toCreateJson(),
    );
    return _unwrapCard(response, 'creating');
  }

  /// Fully updates an existing credit card via `PUT /credit-cards/{id}`.
  Future<CreditCardModel> updateCard(CreditCardModel card) async {
    final response = await _apiClient.put(
      ApiEndpoints.creditCardById(card.id),
      data: card.toUpdateJson(),
    );
    return _unwrapCard(response, 'updating');
  }

  /// Deletes the card via `DELETE /credit-cards/{id}` (204 No Content).
  Future<void> deleteCard(int id) async {
    await _apiClient.delete(ApiEndpoints.creditCardById(id));
  }

  /// Unwraps the `{"data": {...}}` envelope of a single-card response.
  CreditCardModel _unwrapCard(dynamic response, String action) {
    if (response is Map<String, dynamic>) {
      final data = response['data'] ?? response;
      final json = data is List ? data.first : data;
      if (json is Map<String, dynamic>) return CreditCardModel.fromJson(json);
    }
    throw Exception('Unexpected response format when $action credit card');
  }
}
