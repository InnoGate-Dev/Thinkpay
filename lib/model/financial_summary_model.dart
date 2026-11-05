/// Goal portfolio roll-up returned by `GET /finance/summary`.
class GoalPortfolioSummary {
  const GoalPortfolioSummary({
    this.total = 0,
    this.completed = 0,
    this.totalSaved = 0,
    this.totalTarget = 0,
    this.progressRate = 0,
  });

  /// How many goals the user owns in total.
  final int total;

  /// How many of those are marked complete.
  final int completed;

  /// Sum of `actual_amount` across every goal.
  final double totalSaved;

  /// Sum of `target_amount` across every goal.
  final double totalTarget;

  /// `totalSaved / totalTarget` clamped to 0..1, computed by the server.
  final double progressRate;

  static const GoalPortfolioSummary empty = GoalPortfolioSummary();

  factory GoalPortfolioSummary.fromJson(Map<String, dynamic>? json) {
    if (json == null) return GoalPortfolioSummary.empty;
    return GoalPortfolioSummary(
      total: _asInt(json['total']),
      completed: _asInt(json['completed']),
      totalSaved: _asDouble(json['total_saved']),
      totalTarget: _asDouble(json['total_target']),
      progressRate: _asDouble(json['progress_rate']).clamp(0.0, 1.0).toDouble(),
    );
  }
}

/// All-time financial snapshot behind the Home and Finance balance cards.
///
/// Every figure is aggregated in SQL over the whole ledger, so the balance stays
/// correct no matter how many transactions the user has — unlike summing the
/// single page held in memory.
class FinancialSummary {
  const FinancialSummary({
    this.totalIncome = 0,
    this.totalExpense = 0,
    this.balance = 0,
    this.totalTransferIn = 0,
    this.totalTransferOut = 0,
    this.totalOtherIn = 0,
    this.totalOtherOut = 0,
    this.transactionCount = 0,
    this.goals = GoalPortfolioSummary.empty,
  });

  final double totalIncome;
  final double totalExpense;

  /// Money in minus money out — `(income + other in) - (expense + other out)`,
  /// computed server-side in exact decimals. Transfers are excluded because they
  /// only move money between the user's own accounts.
  final double balance;

  final double totalTransferIn;
  final double totalTransferOut;
  final double totalOtherIn;
  final double totalOtherOut;

  /// Number of ledger rows the user owns.
  final int transactionCount;

  final GoalPortfolioSummary goals;

  static const FinancialSummary empty = FinancialSummary();

  factory FinancialSummary.fromJson(Map<String, dynamic> json) {
    final goals = json['goals'];
    return FinancialSummary(
      totalIncome: _asDouble(json['total_income']),
      totalExpense: _asDouble(json['total_expense']),
      balance: _asDouble(json['balance']),
      totalTransferIn: _asDouble(json['total_transfer_in']),
      totalTransferOut: _asDouble(json['total_transfer_out']),
      totalOtherIn: _asDouble(json['total_other_in']),
      totalOtherOut: _asDouble(json['total_other_out']),
      transactionCount: _asInt(json['transaction_count']),
      goals: GoalPortfolioSummary.fromJson(
        goals is Map<String, dynamic> ? goals : null,
      ),
    );
  }

  /// Used for optimistic updates after a local create/delete so the balance
  /// card reacts immediately instead of waiting for the next summary fetch.
  FinancialSummary copyWith({
    double? totalIncome,
    double? totalExpense,
    double? balance,
    double? totalTransferIn,
    double? totalTransferOut,
    double? totalOtherIn,
    double? totalOtherOut,
    int? transactionCount,
    GoalPortfolioSummary? goals,
  }) {
    return FinancialSummary(
      totalIncome: totalIncome ?? this.totalIncome,
      totalExpense: totalExpense ?? this.totalExpense,
      balance: balance ?? this.balance,
      totalTransferIn: totalTransferIn ?? this.totalTransferIn,
      totalTransferOut: totalTransferOut ?? this.totalTransferOut,
      totalOtherIn: totalOtherIn ?? this.totalOtherIn,
      totalOtherOut: totalOtherOut ?? this.totalOtherOut,
      transactionCount: transactionCount ?? this.transactionCount,
      goals: goals ?? this.goals,
    );
  }
}

double _asDouble(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

int _asInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
