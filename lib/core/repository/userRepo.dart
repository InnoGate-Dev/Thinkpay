import 'package:dio/dio.dart';
import '../../model/auth_responceModel.dart';
import '../../model/account_deletion_schedule.dart';
import '../../model/userModel.dart';
import '../../model/dashboardModel.dart';
import '../../services/auth_service.dart';
import '../../services/userService.dart';
import '../../services/leaderService.dart';
import '../../core/errors/exceptions.dart';
import '../../core/storage/token_storage.dart';
import '../../core/constant/app_config.dart';
import '../../core/constant/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../model/onboarding/onboarding_draft.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

/// Repository that orchestrates auth, user profile, and leader operations.
///
/// This is the single entry-point the UI / providers should call.
/// It wires together [AuthService], [UserService], [LeaderService],
/// and [TokenStorage] so callers never have to touch raw Maps.
class UserRepository {
  late final AuthService _authService;
  late final UserService _userService;
  late final LeaderService _leaderService;
  final TokenStorage _tokenStorage = TokenStorage();

  UserRepository() {
    final client = ApiClient(baseUrl: AppConfig.baseUrl);
    _authService = AuthService(client);
    _userService = UserService(client);
    _leaderService = LeaderService(client);
  }

  // ── Auth ──────────────────────────────────────────────────────────────────

  /// Registers a new user and returns the short-lived onboarding token without
  /// saving it as the user's signed-in session.
  Future<AuthResponse> register({
    required String name,
    required String email,
    required String password,
    required DateTime birthday,
    bool isLeader = false,
    String? socialMediaChannelName,
  }) async {
    final raw = await _authService.register(
      name: name,
      email: email,
      password: password,
      birthday: birthday.toUtc().toIso8601String(),
      timezone: (await FlutterTimezone.getLocalTimezone()).identifier,
      isLeader: isLeader,
      socialMediaChannelName: socialMediaChannelName,
    );
    return AuthResponse.fromJson(raw);
  }

  Future<void> submitOnboarding({required OnboardingDraft draft, required String name, required DateTime birthday, required String temporaryToken}) async {
    final timezone = draft.timezone?.trim().isNotEmpty == true
        ? draft.timezone!.trim()
        : (await FlutterTimezone.getLocalTimezone()).identifier;
    final categories = <Map<String, dynamic>>[
      ...draft.incomes.map((e) => {'name': e.label, 'type': 'INCOME', 'actual_amount': '0.00', 'expected_amount': e.amount.toStringAsFixed(2)}),
      ...draft.expenses.map((e) => {'name': e.label, 'type': 'EXPENSE', 'actual_amount': '0.00', 'expected_amount': e.amount.toStringAsFixed(2)}),
    ];
    final payload = {
      'profile': {'name': name, 'birthday': birthday.toUtc().toIso8601String()},
      'profile_config': {
        if (draft.countryName.trim().isNotEmpty)
          'country': draft.countryName.trim(),
        if (draft.currencyCode.trim().isNotEmpty)
          'currency': draft.currencyCode.trim().toUpperCase(),
        'timezone': timezone,
        if (draft.monthlyPayDay != null)
          'monthly_pay_day': draft.monthlyPayDay,
        if (draft.fcmToken?.trim().isNotEmpty == true)
          'fcm_token': draft.fcmToken!.trim(),
      },
      'categories': categories,
      'credit_cards': draft.cards.where((e) => e.isUsable).map((e) => {'name': e.name, 'credit_limit': e.creditLimit.toStringAsFixed(2), 'apr': e.apr.toStringAsFixed(2), 'statement_day': e.statementDay, 'grace_days': e.graceDays, 'minimum_payment_percentage': e.minimumPaymentPercentage.toStringAsFixed(2)}).toList(),
      'goals': draft.goals.where((e) => e.target > 0).map((e) => {'name': e.name, 'type': e.type.apiValue, 'target_amount': e.target.toStringAsFixed(2), 'actual_amount': e.saved.toStringAsFixed(2), 'expected_monthly_spend': e.monthlyPlan.toStringAsFixed(2), 'is_complete': e.progress >= 1}).toList(),
      'loans': draft.loans.where((e) => e.principal > 0).map((e) => {'purpose': e.purpose, 'amount': e.principal.toStringAsFixed(2), 'interest_rate': e.ratePct.toStringAsFixed(2), 'loan_duration': e.durationMonths, 'loan_month_payment': e.monthlyPayment.toStringAsFixed(2), 'start_date': e.startDate.toUtc().toIso8601String(), 'status': e.isSettled ? 'completed' : 'ongoing'}).toList(),
    };
    final client = ApiClient(baseUrl: AppConfig.baseUrl);
    await client.post(ApiEndpoints.onboarding, data: payload, options: Options(headers: {'Authorization': 'Bearer $temporaryToken'}));
  }

  /// Signs in an existing user and persists the returned JWT token.
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final raw = await _authService.login(email: email, password: password);
    return _parseAndPersistAuth(raw);
  }

  /// Authenticates via Google OAuth and persists the returned JWT token.
  Future<AuthResponse> googleSignIn({
    required String googleProviderId,
    required String email,
    required String name,
  }) async {
    final raw = await _authService.googleAuth(
      googleProviderId: googleProviderId,
      email: email,
      name: name,
    );
    return _parseAndPersistAuth(raw);
  }

  /// Logs the user out for real.
  ///
  /// The token is revoked on the backend first so it can no longer be used
  /// against the API; the local token is cleared regardless, so a failed or
  /// offline call (or an already-expired session) never traps the user in a
  /// signed-in state.
  Future<void> logout() async {
    try {
      await _authService.logout();
    } on ApiException {
      // Revocation failed (offline, expired or already revoked token).
      // Local cleanup below still ends the session.
    } finally {
      await _tokenStorage.deleteToken();
    }
  }

  // ── User ──────────────────────────────────────────────────────────────────

  Future<User> getProfile() async =>
      _parseUserResponse(await _userService.getProfile());

  Future<User> updateProfile({
    required String name,
    required DateTime? birthday,
  }) async => _parseUserResponse(await _userService.updateProfile(
        name: name,
        birthday: birthday?.toUtc().toIso8601String(),
      ));

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _userService.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }

  /// Saves the profile preferences and returns the refreshed profile.
  ///
  /// Only the values passed are written: leaving the currency out keeps the one
  /// already stored, so toggling the theme cannot reset it. Changing the
  /// currency never converts existing amounts; the backend only stores the code
  /// so the app can render the matching symbol.
  Future<User> updateProfileConfig({
    String country = '',
    String currency = '',
    String theme = '',
    String timezone = '',
  }) async {
    final effectiveTimezone = timezone.isNotEmpty
        ? timezone
        : (await FlutterTimezone.getLocalTimezone()).identifier;
    return _parseUserResponse(await _userService.updateProfileConfig(
          country: country,
          currency: currency,
          theme: theme,
          timezone: effectiveTimezone,
        ));
  }

  /// Schedules the deletion of the account on the backend, then drops the local
  /// session so the app can never keep talking to the API with the token of a
  /// deactivated profile.
  Future<AccountDeletionSchedule> deleteAccount() async {
    final raw = await _userService.deleteAccount();
    await _tokenStorage.deleteToken();
    return AccountDeletionSchedule.fromJson(raw);
  }

  User _parseUserResponse(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw FormatException('Profile response did not contain user data.');
    }
    return User.fromJson(data);
  }

  /// Upgrades the currently logged-in user to a leader role.
  Future<void> upgradeToLeader({
    required String socialMediaChannelName,
    required int roughFollowCount,
  }) async {
    await _userService.upgradeToLeader(
      socialMediaChannelName: socialMediaChannelName,
      roughFollowCount: roughFollowCount,
    );
  }

  // ── Leader ────────────────────────────────────────────────────────────────

  /// Returns the leader's dashboard statistics.
  Future<LeaderDashboard> getLeaderDashboard() async {
    final raw = await _leaderService.getDashboardStats();
    return LeaderDashboard.fromJson(raw);
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  /// Parses a raw auth response map, saves the token + expiry, and returns [AuthResponse].
  Future<AuthResponse> _parseAndPersistAuth(Map<String, dynamic> raw) async {
    final authResponse = AuthResponse.fromJson(raw);
    await _tokenStorage.saveToken(authResponse.token);
    if (authResponse.expiresAt != null) {
      await _tokenStorage.saveExpiresAt(authResponse.expiresAt!);
    }
    return authResponse;
  }

  /// Returns the currently stored [User] token, or null if not authenticated.
  Future<String?> getStoredToken() => _tokenStorage.getToken();

  /// Returns true if a valid, non-expired JWT is currently stored.
  Future<bool> get isLoggedIn async {
    final token = await _tokenStorage.getToken();
    if (token == null || token.isEmpty) return false;
    final expiresAt = await _tokenStorage.getExpiresAt();
    if (expiresAt != null && DateTime.now().isAfter(expiresAt)) {
      // Token has expired — clean up and redirect to login
      await _tokenStorage.deleteToken();
      return false;
    }
    return true;
  }
}
