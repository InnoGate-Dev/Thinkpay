import '../core/constant/app_config.dart';
import '../core/constant/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../model/loan_model.dart';
import '../model/loan_payment_model.dart';
import '../model/paged_result.dart';

/// Network service layer for the `/loans` resource.
///
/// Follows the standard architecture pattern used across the app by
/// utilizing [ApiClient] and [ApiEndpoints].
class LoanService {
  final ApiClient _apiClient;

  LoanService([ApiClient? apiClient])
      : _apiClient = apiClient ?? ApiClient(baseUrl: AppConfig.baseUrl);

  /// Returns one page of loans with the server's pagination metadata.
  Future<PagedResult<LoanModel>> fetchLoansPage({
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      ApiEndpoints.loans,
      queryParameters: {'page': page, 'limit': limit},
    );
    return PagedResult<LoanModel>.fromResponse(
      response,
      LoanModel.fromJson,
      requestedPage: page,
      requestedLimit: limit,
    );
  }

  /// Returns all loans for the authenticated user as a list of [LoanModel].
  ///
  /// Pages are walked in bounded chunks so a user with many loans never pulls
  /// one oversized response.
  Future<List<LoanModel>> fetchLoans({
    int pageSize = 100,
    int maxPages = 20,
  }) async {
    final all = <LoanModel>[];
    for (var page = 1; page <= maxPages; page++) {
      final result = await fetchLoansPage(page: page, limit: pageSize);
      all.addAll(result.items);
      if (!result.hasMore || result.items.isEmpty) break;
    }
    return all;
  }

  /// Fetches each loan's recorded repayments and attaches them.
  ///
  /// Everything derived from money repaid ([LoanModel.amountPaid], `progress`,
  /// `remainingBalance`, `remainingMonths`) is driven by those repayment rows,
  /// and `/loans` returns none — so any screen showing them must enrich its
  /// list here first instead of relying on schedule estimates.
  ///
  /// Requests go out in small batches so a portfolio with many loans keeps the
  /// screen responsive, and a failed request leaves that one loan without
  /// repayments rather than sinking the whole list.
  Future<List<LoanModel>> withPayments(
    List<LoanModel> loans, {
    int batchSize = 5,
  }) async {
    final enriched = <LoanModel>[];
    for (var start = 0; start < loans.length; start += batchSize) {
      var end = start + batchSize;
      if (end > loans.length) end = loans.length;
      final batch = loans.sublist(start, end);
      final payments = await Future.wait(
        batch.map((loan) async {
          try {
            return await fetchPayments(loan.id);
          } catch (_) {
            return const <LoanPaymentModel>[];
          }
        }),
      );
      for (var i = 0; i < batch.length; i++) {
        enriched.add(batch[i].copyWith(payments: payments[i]));
      }
    }
    return enriched;
  }

  /// Creates a new loan.
  Future<LoanModel> createLoan(LoanModel draft) async {
    final response = await _apiClient.post(
      ApiEndpoints.loans,
      data: draft.toCreateJson(),
    );
    if (response is Map<String, dynamic>) {
      final data = response['data'] ?? response;
      final loanJson = data is List ? data.first : data;
      return LoanModel.fromJson(loanJson as Map<String, dynamic>);
    }
    throw Exception('Unexpected response format when creating loan');
  }


  /// Fully updates a loan via PUT /loans/{id}.
  Future<LoanModel> updateLoan(LoanModel loan) async {
    final response = await _apiClient.put(
      ApiEndpoints.loanById(loan.id),
      data: loan.toUpdateJson(),
    );
    if (response is Map<String, dynamic>) {
      final data = response['data'] ?? response;
      final loanJson = data is List ? data.first : data;
      return LoanModel.fromJson(loanJson as Map<String, dynamic>);
    }
    throw Exception('Unexpected response format when updating loan');
  }

  /// Deletes a loan via DELETE /loans/{id}.
  Future<void> deleteLoan(int loanId) async {
    await _apiClient.delete(ApiEndpoints.loanById(loanId));
  }
  /// Updates status of a loan.
  Future<void> updateLoanStatus(int loanId, LoanStatus status) async {
    await _apiClient.patch(
      ApiEndpoints.loanById(loanId),
      data: {'loanstatus': status.apiValue},
    );
  }

  /// Fetches repayment records for a given [loanId].
  Future<List<LoanPaymentModel>> fetchPayments(int loanId) async {
    final response = await _apiClient.get(ApiEndpoints.loanPayments(loanId));
    if (response is Map<String, dynamic>) {
      final list = (response['data'] as List<dynamic>? ?? const []);
      return list
          .map((e) => LoanPaymentModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } else if (response is List) {
      return response
          .map((e) => LoanPaymentModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return <LoanPaymentModel>[];
  }

  /// Records a new payment against a loan.
  Future<LoanPaymentModel> addPayment(LoanPaymentModel draft) async {
    final response = await _apiClient.post(
      ApiEndpoints.loanPayments(draft.loanId),
      data: draft.toCreateJson(),
    );
    if (response is Map<String, dynamic>) {
      final data = response['data'] ?? response;
      final json = data is List ? data.first : data;
      return LoanPaymentModel.fromJson(json as Map<String, dynamic>);
    }
    throw Exception('Unexpected response format when adding payment');
  }

  /// Updates an existing repayment record via
  /// `PUT /loans/{loanId}/payments/{paymentId}`.
  Future<LoanPaymentModel> updatePayment(
    int loanId,
    int paymentId, {
    required double amount,
    required DateTime paidAt,
  }) async {
    final draft = LoanPaymentModel(
      id: paymentId,
      loanId: loanId,
      amount: amount,
      paidAt: paidAt,
    );
    final response = await _apiClient.put(
      ApiEndpoints.loanPaymentById(loanId, paymentId),
      data: draft.toCreateJson(),
    );
    if (response is Map<String, dynamic>) {
      final data = response['data'] ?? response;
      final json = data is List ? data.first : data;
      return LoanPaymentModel.fromJson(json as Map<String, dynamic>);
    }
    throw Exception('Unexpected response format when updating payment');
  }

  /// Deletes a repayment record via
  /// `DELETE /loans/{loanId}/payments/{paymentId}`.
  Future<void> deletePayment(int loanId, int paymentId) async {
    await _apiClient.delete(ApiEndpoints.loanPaymentById(loanId, paymentId));
  }
}

