import '../../model/financial_summary_model.dart';
import '../../services/finance_service.dart';

/// Repository that exposes whole-portfolio financial aggregates.
class FinanceRepository {
  late final FinanceService _financeService;

  FinanceRepository() {
    _financeService = FinanceService();
  }

  /// Returns the all-time ledger totals and goal portfolio roll-up.
  ///
  /// `null` means the aggregate could not be fetched (an older backend build
  /// without `/finance/summary`, an offline device, …). Callers must keep their
  /// existing totals in that case — writing a zeroed summary would wipe out the
  /// figures the loaded rows already provide.
  Future<FinancialSummary?> getSummary() async {
    try {
      return await _financeService.fetchSummary();
    } catch (_) {
      return null;
    }
  }
}
