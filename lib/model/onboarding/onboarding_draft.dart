import 'package:currency_country_picker/currency_country_picker.dart' as ccp;

import '../goal_model.dart';

/// UI-only draft captured while the user moves through onboarding.
///
/// The mutable holders are serialized to local preferences while onboarding
/// is in progress, then mapped to the onboarding API after registration.
class OnboardingDraft {
  /// Picked from the `currency_country_picker` catalogue.
  ccp.Country? country;
  String countryName = '';
  String countryEmoji = '';

  /// ISO 4217 code used for every amount entered during onboarding.
  /// Empty until selected or set via country selection.
  String currencyCode = '';

  /// Day of the month the user normally receives pay (1–31).
  int? monthlyPayDay;

  /// Optional Firebase Cloud Messaging token for this device.
  String? fcmToken;

  /// IANA timezone identifier, e.g. `Asia/Colombo`.
  String? timezone;

  /// True when country, currency, and monthly pay day have been selected.
  bool get isProfileSetupComplete =>
      (country != null || countryName.isNotEmpty) &&
      currencyCode.trim().isNotEmpty &&
      monthlyPayDay != null;

  final List<MoneyItem> incomes = <MoneyItem>[];
  final List<MoneyItem> expenses = <MoneyItem>[];
  final List<CardDraft> cards = <CardDraft>[];
  final List<LoanDraft> loans = <LoanDraft>[];
  final List<GoalDraft> goals = <GoalDraft>[];

  /// Explicit "No cards" / "No loans" answers from the gate questions.
  bool noCards = false;
  bool noLoans = false;

  double get monthlyIncome => incomes.fold(0.0, (sum, i) => sum + i.amount);
  double get monthlyExpense => expenses.fold(0.0, (sum, e) => sum + e.amount);
  double get monthlyKeep => monthlyIncome - monthlyExpense;

  /// Portion of income retained, 0..1. Null until an income exists.
  double? get keepRatio {
    if (monthlyIncome <= 0) return null;
    return (monthlyKeep / monthlyIncome).clamp(0.0, 1.0).toDouble();
  }

  double get totalRemainingDebt =>
      loans.fold(0.0, (sum, l) => sum + l.remaining);

  bool get hasAnything =>
      country != null || countryName.isNotEmpty ||
      incomes.isNotEmpty ||
      expenses.isNotEmpty ||
      cards.isNotEmpty ||
      loans.isNotEmpty ||
      goals.isNotEmpty;

  /// Applies a picked country and adopts its currency as the default.
  void applyCountry(ccp.Country picked) {
    country = picked;
    countryName = picked.name;
    countryEmoji = picked.emoji;
    final code = picked.currencyCode.toUpperCase();
    if (code.isNotEmpty) currencyCode = code;
  }

  Map<String, dynamic> toJson() => {
    'country_name': countryName,
    'country_emoji': countryEmoji,
    'currency_code': currencyCode,
    'monthly_pay_day': monthlyPayDay,
    'fcm_token': fcmToken,
    'timezone': timezone,
    'incomes': incomes.map((e) => {'label': e.label, 'amount': e.amount}).toList(),
    'expenses': expenses.map((e) => {'label': e.label, 'amount': e.amount}).toList(),
    'cards': cards.map((e) => {'name': e.name, 'credit_limit': e.creditLimit, 'apr': e.apr, 'statement_day': e.statementDay, 'grace_days': e.graceDays, 'minimum_payment_percentage': e.minimumPaymentPercentage}).toList(),
    'loans': loans.map((e) => {'purpose': e.purpose, 'principal': e.principal, 'already_paid': e.alreadyPaid, 'payments_made': e.paymentsMade, 'rate_pct': e.ratePct, 'duration_months': e.durationMonths, 'monthly_payment': e.monthlyPayment, 'start_date': e.startDate.toIso8601String()}).toList(),
    'goals': goals.map((e) => {'name': e.name, 'target': e.target, 'saved': e.saved, 'monthly_plan': e.monthlyPlan, 'type': e.type.apiValue}).toList(),
  };

  void restore(Map<String, dynamic> json) {
    countryName = json['country_name']?.toString() ?? '';
    countryEmoji = json['country_emoji']?.toString() ?? '';
    currencyCode = json['currency_code']?.toString() ?? '';
    monthlyPayDay = (json['monthly_pay_day'] as num?)?.toInt();
    fcmToken = json['fcm_token']?.toString();
    timezone = json['timezone']?.toString();
    List<Map<String, dynamic>> rows(String key) => (json[key] as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    incomes..clear()..addAll(rows('incomes').map((e) => MoneyItem(label: e['label']?.toString() ?? '', amount: (e['amount'] as num?)?.toDouble() ?? 0)));
    expenses..clear()..addAll(rows('expenses').map((e) => MoneyItem(label: e['label']?.toString() ?? '', amount: (e['amount'] as num?)?.toDouble() ?? 0)));
    cards..clear()..addAll(rows('cards').map((e) => CardDraft(name: e['name']?.toString() ?? '', creditLimit: (e['credit_limit'] as num?)?.toDouble() ?? 0, apr: (e['apr'] as num?)?.toDouble() ?? 0, statementDay: (e['statement_day'] as num?)?.toInt() ?? 1, graceDays: (e['grace_days'] as num?)?.toInt() ?? 21, minimumPaymentPercentage: (e['minimum_payment_percentage'] as num?)?.toDouble() ?? 0)));
    loans..clear()..addAll(rows('loans').map((e) => LoanDraft(purpose: e['purpose']?.toString() ?? '', principal: (e['principal'] as num?)?.toDouble() ?? 0, alreadyPaid: (e['already_paid'] as num?)?.toDouble() ?? 0, paymentsMade: (e['payments_made'] as num?)?.toInt() ?? 0, ratePct: (e['rate_pct'] as num?)?.toDouble() ?? 0, durationMonths: (e['duration_months'] as num?)?.toInt() ?? 24, monthlyPayment: (e['monthly_payment'] as num?)?.toDouble() ?? 0, startDate: DateTime.tryParse(e['start_date']?.toString() ?? ''))));
    goals..clear()..addAll(rows('goals').map((e) => GoalDraft(name: e['name']?.toString() ?? '', target: (e['target'] as num?)?.toDouble() ?? 0, saved: (e['saved'] as num?)?.toDouble() ?? 0, monthlyPlan: (e['monthly_plan'] as num?)?.toDouble() ?? 0, type: GoalType.fromApi(e['type']?.toString() ?? 'S'))));
  }
}

// ── Money rows (income / expenses) ────────────────────────────────────────────
class MoneyItem {
  MoneyItem({required this.label, this.amount = 0});

  String label;
  double amount;
}

// ── Credit card ───────────────────────────────────────────────────────────────
/// Mirrors [CreditCardModel] minus the fields the app cannot store yet.
class CardDraft {
  CardDraft({
    this.name = '',
    this.creditLimit = 0,
    this.apr = 0,
    this.statementDay = 1,
    this.graceDays = 21,
    this.minimumPaymentPercentage = 0,
  });

  String name;
  double creditLimit;
  double apr;
  int statementDay;
  int graceDays;
  double minimumPaymentPercentage;

  bool get isUsable => name.trim().isNotEmpty && creditLimit > 0;
}

// ── Loan ──────────────────────────────────────────────────────────────────────
class LoanDraft {
  LoanDraft({
    required this.purpose,
    this.principal = 0,
    this.alreadyPaid = 0,
    this.paymentsMade = 0,
    this.ratePct = 0,
    this.durationMonths = 24,
    this.monthlyPayment = 0,
    DateTime? startDate,
  }) : startDate =
           startDate ?? DateTime(DateTime.now().year, DateTime.now().month, 1);

  String purpose;
  double principal;
  double alreadyPaid;
  int paymentsMade;
  double ratePct;
  int durationMonths;
  double monthlyPayment;
  DateTime startDate;

  double get remaining =>
      (principal - alreadyPaid).clamp(0.0, principal).toDouble();
  double get totalPayable => monthlyPayment * durationMonths;
  bool get isSettled => principal > 0 && alreadyPaid >= principal;

  /// Flat-interest estimate, matching the maths used by `AddLoanPage`.
  double get suggestedMonthly {
    if (principal <= 0 || durationMonths <= 0) return 0;
    return (principal + principal * ratePct / 100) / durationMonths;
  }

  /// How many instalments the "already paid" figure represents.
  int get suggestedPaymentsMade {
    if (monthlyPayment <= 0) return 0;
    return (alreadyPaid / monthlyPayment)
        .floor()
        .clamp(0, durationMonths)
        .toInt();
  }
}

// ── Goal ──────────────────────────────────────────────────────────────────────
class GoalDraft {
  GoalDraft({
    required this.name,
    this.target = 0,
    this.saved = 0,
    this.monthlyPlan = 0,
    this.type = GoalType.savings,
  });

  String name;
  double target;
  double saved;
  double monthlyPlan;
  GoalType type;

  double get progress =>
      target <= 0 ? 0 : (saved / target).clamp(0.0, 1.0).toDouble();
}
