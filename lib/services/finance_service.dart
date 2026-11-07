import '../core/constant/api_endpoints.dart';
import '../core/constant/app_config.dart';
import '../core/network/api_client.dart';
import '../model/financial_summary_model.dart';

/// Network service layer for the aggregated `/finance` endpoints.
class FinanceService {
  final ApiClient _apiClient;

  FinanceService([ApiClient? apiClient])
      : _apiClient = apiClient ?? ApiClient(baseUrl: AppConfig.baseUrl);

  /// Fetches the all-time ledger totals plus the goal portfolio roll-up.
  ///
  /// This is the authoritative source for any "balance" shown in the UI: the
  /// ledger list endpoint is paginated, so totalling the rows held in memory
  /// would only ever cover the first page.
  ///
  /// Returns `null` when the response carries no summary payload, so callers
  /// fall back to their loaded rows instead of reporting everything as zero.
  Future<FinancialSummary?> fetchSummary() async {
    final response = await _apiClient.get(ApiEndpoints.financeSummary);
    if (response is Map<String, dynamic>) {
      final data = response['data'];
      print(data);
      if (data is Map<String, dynamic>) return FinancialSummary.fromJson(data);
    }
    return null;
  }
}
