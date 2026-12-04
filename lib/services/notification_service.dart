import '../core/constant/api_endpoints.dart';
import '../core/constant/app_config.dart';
import '../core/network/api_client.dart';
import '../core/storage/token_storage.dart';
import '../firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    print("Firebase background initialization error: $e");
  }
  print("Handling a background message: ${message.messageId}");

  RemoteNotification? notification = message.notification;
  if (notification != null) {
    final FlutterLocalNotificationsPlugin localNotifications = FlutterLocalNotificationsPlugin();
    const AndroidInitializationSettings androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosInit = DarwinInitializationSettings();
    const InitializationSettings initSettings = InitializationSettings(android: androidInit, iOS: iosInit);

    await localNotifications.initialize(settings: initSettings);

    await localNotifications.show(
      id: notification.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'high_importance_channel',
          'High Importance Notifications',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );

    // Store in database / backend
    try {
      final apiClient = ApiClient(baseUrl: AppConfig.baseUrl);
      await apiClient.post(
        ApiEndpoints.notifications,
        data: {
          'title': notification.title ?? 'New Notification',
          'message': notification.body ?? '',
          'type': message.data['type'] ?? 'alert',
        },
      );
    } catch (e) {
      print("Error storing background notification to database: $e");
    }
  }
}

class NotificationService {
  static const String _channelId = 'high_importance_channel';
  static const String _channelName = 'High Importance Notifications';
  static const int _dailyTransactionReminderId = 800;
  static const String _dailyTransactionReminderTitle = 'Daily transaction reminder';
  static const String _dailyTransactionReminderMessage =
      'Take a moment to update today’s transactions.';

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final ApiClient _apiClient;

  NotificationService([ApiClient? apiClient])
      : _apiClient = apiClient ?? ApiClient(baseUrl: AppConfig.baseUrl);

  /// Returns the current device token for inclusion in onboarding. A missing
  /// token is allowed (for example, when notification permission is denied).
  Future<String?> getFcmToken() async {
    try {
      final settings = await _messaging.getNotificationSettings();
      if (!_notificationsAllowed(settings.authorizationStatus)) return null;
      return await _messaging.getToken();
    } catch (e) {
      print("Error retrieving FCM token: $e");
      return null;
    }
  }

  Future<void> initNotifications() async {
    // This prompts on iOS and Android 13+. Android versions before 13 report
    // authorization based on the app's current notification setting.
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    final allowed = _notificationsAllowed(settings.authorizationStatus);
    if (!allowed) {
      print('Notification permission status: ${settings.authorizationStatus}');
    } else {
      print('Notification permission status: ${settings.authorizationStatus}');
      await getFcmToken();
    }

    // Initialize handlers even if permission is denied. This keeps the app
    // ready if the user enables notifications later in the system settings.
    const AndroidInitializationSettings androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosInit = DarwinInitializationSettings();
    const InitializationSettings initSettings = InitializationSettings(android: androidInit, iOS: iosInit);

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        print("Local notification tapped: ${response.payload}");
      },
    );

    final androidNotifications = _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidNotifications?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: 'Important account and finance alerts',
        importance: Importance.max,
      ),
    );

    // Foreground notifications are displayed by the local plugin below.
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: false,
      badge: false,
      sound: false,
    );

    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      final notification = message.notification;
      if (notification != null) {
        await _localNotifications.show(
          id: notification.hashCode,
          title: notification.title,
          body: notification.body,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              _channelName,
              importance: Importance.max,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
          ),
        );

        try {
          await createNotification(
            title: notification.title ?? 'New Notification',
            message: notification.body ?? '',
            type: message.data['type'] ?? 'alert',
          );
        } catch (e) {
          print("Error storing foreground notification to database: $e");
        }
      }
    });

    if (allowed) {
      await configureDailyTransactionReminder();
    }
  }

  /// Schedules the daily 8 PM transaction reminder and stores one reminder
  /// record for the signed-in user on the backend.
  ///
  /// The notification uses a stable local ID, so repeated calls replace the
  /// existing schedule instead of creating additional daily notifications.
  Future<void> configureDailyTransactionReminder() async {
    try {
      final token = await TokenStorage().getToken();
      if (token == null || token.isEmpty) return;

      tz_data.initializeTimeZones();
      final timezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezone.identifier));

      final now = tz.TZDateTime.now(tz.local);
      var scheduledDate = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        20,
      );
      if (!scheduledDate.isAfter(now)) {
        scheduledDate = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day + 1,
          20,
        );
      }

      await _localNotifications.zonedSchedule(
        id: _dailyTransactionReminderId,
        title: _dailyTransactionReminderTitle,
        body: _dailyTransactionReminderMessage,
        scheduledDate: scheduledDate,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: 'Daily reminder to update transactions',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );

      final existingNotifications = await fetchNotifications();
      final reminderAlreadyStored = existingNotifications.any((item) {
        if (item is! Map) return false;
        return item['title'] == _dailyTransactionReminderTitle &&
            item['type'] == 'reminder';
      });
      if (!reminderAlreadyStored) {
        await createNotification(
          title: _dailyTransactionReminderTitle,
          message: _dailyTransactionReminderMessage,
          type: 'reminder',
        );
      }
    } catch (e) {
      // Reminder setup must not prevent sign-in or app startup.
      print('Error configuring daily transaction reminder: $e');
    }
  }

  bool _notificationsAllowed(AuthorizationStatus status) =>
      status == AuthorizationStatus.authorized ||
      status == AuthorizationStatus.provisional;

  /// Retrieves one page of notifications for the authenticated user.
  Future<List<dynamic>> fetchNotifications({
    int page = 1,
    int limit = 100,
  }) async {
    final response = await _apiClient.get(
      ApiEndpoints.notifications,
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

  /// Retrieves the count of unread notifications.
  Future<int> fetchUnreadCount() async {
    final response = await _apiClient.get(ApiEndpoints.unreadNotificationCount);
    if (response is Map<String, dynamic>) {
      final data = response['data'];
      if (data is Map<String, dynamic>) {
        // Go's JSON encoder uses the struct field name (unreadCount) unless
        // explicitly tagged. Accept both spellings for API compatibility.
        final count = data['unread_count'] ?? data['unreadCount'];
        if (count is int) return count;
        if (count is num) return count.toInt();
        if (count is String) return int.tryParse(count) ?? 0;
      }
      if (data is num) return data.toInt();
    }
    return 0;
  }

  /// Fetches details for a single notification by [id].
  Future<Map<String, dynamic>> getNotificationById(int id) async {
    final response = await _apiClient.get(ApiEndpoints.notificationById(id));
    if (response is Map<String, dynamic> && response.containsKey('data')) {
      return response['data'] as Map<String, dynamic>;
    }
    return response as Map<String, dynamic>;
  }

  /// Creates a new notification for the authenticated user (stores on database).
  Future<Map<String, dynamic>> createNotification({
    required String title,
    required String message,
    required String type,
  }) async {
    final data = {
      'title': title,
      'message': message,
      'type': type,
    };
    final response = await _apiClient.post(
      ApiEndpoints.notifications,
      data: data,
    );
    if (response is Map<String, dynamic> && response.containsKey('data')) {
      return response['data'] as Map<String, dynamic>;
    }
    return response as Map<String, dynamic>;
  }

  /// Marks a specific notification as read.
  Future<Map<String, dynamic>> markAsRead(int id) async {
    final response = await _apiClient.put(
      ApiEndpoints.markNotificationAsRead(id),
    );
    if (response is Map<String, dynamic> && response.containsKey('data')) {
      return response['data'] as Map<String, dynamic>;
    }
    return response is Map<String, dynamic> ? response : <String, dynamic>{};
  }

  /// Marks all notifications as read for the authenticated user.
  Future<void> markAllAsRead() async {
    await _apiClient.put(ApiEndpoints.markAllNotificationsAsRead);
  }

  /// Deletes a specific notification by [id].
  Future<void> deleteNotification(int id) async {
    await _apiClient.delete(ApiEndpoints.deleteNotification(id));
  }
}
