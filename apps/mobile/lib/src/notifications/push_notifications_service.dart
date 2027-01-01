import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'push_notifications_repository.dart';

class PushNotificationDestination {
  const PushNotificationDestination._(this.route);

  final String route;

  static PushNotificationDestination? fromData(Map<String, dynamic> data) {
    final type = data['type'];
    if (type == 'MESSAGE_RECEIVED') {
      final conversationId = data['conversationId'];
      if (conversationId is! String || conversationId.isEmpty) return null;
      return PushNotificationDestination._(
        '/messages/${Uri.encodeComponent(conversationId)}',
      );
    }

    final tripId = data['tripId'];
    final bookingId = data['bookingId'];
    if (type == 'BOOKING_REVIEW_REQUESTED') {
      if (bookingId is! String || bookingId.isEmpty) return null;
      return PushNotificationDestination._(
        '/profile/reviews/new/${Uri.encodeComponent(bookingId)}',
      );
    }
    if (type is! String ||
        !type.startsWith('BOOKING_') ||
        tripId is! String ||
        tripId.isEmpty ||
        bookingId is! String ||
        bookingId.isEmpty) {
      return null;
    }
    final uri = Uri(
      path: '/journeys/${Uri.encodeComponent(tripId)}',
      queryParameters: {'bookingId': bookingId},
    );
    return PushNotificationDestination._(uri.toString());
  }
}

class PushNotificationsService {
  PushNotificationsService._();

  static final instance = PushNotificationsService._();
  static const _registeredTokenKey = 'safarbag.push.registered-token';
  static const _channel = AndroidNotificationChannel(
    'safarbag_updates',
    'SafarBag updates',
    description: 'Private updates about messages and bookings.',
    importance: Importance.high,
  );

  static const _iosApiKey = String.fromEnvironment('FIREBASE_IOS_API_KEY');
  static const _androidApiKey = String.fromEnvironment(
    'FIREBASE_ANDROID_API_KEY',
  );
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _senderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const _iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const _androidAppId = String.fromEnvironment(
    'FIREBASE_ANDROID_APP_ID',
  );

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final StreamController<PushNotificationDestination> _taps =
      StreamController<PushNotificationDestination>.broadcast();
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  PushNotificationDestination? _initialDestination;
  PushNotificationDestination? _deferredDestination;
  bool _initialized = false;

  bool get isConfigured {
    if (_projectId.isEmpty || _senderId.isEmpty) return false;
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => _iosApiKey.isNotEmpty && _iosAppId.isNotEmpty,
      TargetPlatform.android =>
        _androidApiKey.isNotEmpty && _androidAppId.isNotEmpty,
      _ => false,
    };
  }

  Stream<PushNotificationDestination> get notificationTaps => _taps.stream;

  Stream<String> get tokenRefreshes => _initialized
      ? FirebaseMessaging.instance.onRegistered
      : const Stream.empty();

  Future<void> initialize() async {
    if (_initialized) return;
    if (!isConfigured || kIsWeb || !_isMobilePlatform) {
      debugPrint(
        'Push notifications are unavailable: Firebase mobile configuration is missing or unsupported.',
      );
      return;
    }

    final options = FirebaseOptions(
      apiKey: defaultTargetPlatform == TargetPlatform.iOS
          ? _iosApiKey
          : _androidApiKey,
      appId: defaultTargetPlatform == TargetPlatform.iOS
          ? _iosAppId
          : _androidAppId,
      messagingSenderId: _senderId,
      projectId: _projectId,
      iosBundleId: 'com.safarbag.safarbagMobile',
    );
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: options);
    }
    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: _onLocalNotificationResponse,
    );
    final androidNotifications = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidNotifications?.createNotificationChannel(_channel);

    final messaging = FirebaseMessaging.instance;
    await messaging.setForegroundNotificationPresentationOptions(
      alert: false,
      badge: true,
      sound: false,
    );
    _foregroundSubscription = FirebaseMessaging.onMessage.listen(
      _showForegroundNotification,
    );
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      _handleRemoteTap,
    );

    final remoteLaunchMessage = await messaging.getInitialMessage();
    if (remoteLaunchMessage != null) {
      _initialDestination = PushNotificationDestination.fromData(
        remoteLaunchMessage.data,
      );
    } else {
      final localLaunch = await _localNotifications
          .getNotificationAppLaunchDetails();
      final payload = localLaunch?.notificationResponse?.payload;
      if (localLaunch?.didNotificationLaunchApp == true && payload != null) {
        _initialDestination = _destinationFromPayload(payload);
      }
    }
    _initialized = true;
  }

  Future<PushNotificationDestination?> takeInitialDestination() async {
    final destination = _initialDestination;
    _initialDestination = null;
    return destination;
  }

  void deferDestination(PushNotificationDestination destination) {
    _deferredDestination = destination;
  }

  PushNotificationDestination? takeDeferredDestination() {
    final destination = _deferredDestination;
    _deferredDestination = null;
    return destination;
  }

  Future<bool> hasPermission() async {
    if (!_initialized) return false;
    final settings = await FirebaseMessaging.instance.getNotificationSettings();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  Future<bool> enable(
    PushNotificationsRepository repository, {
    required String locale,
  }) async {
    if (!_initialized) {
      throw StateError('Firebase push notifications are not configured.');
    }
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (settings.authorizationStatus != AuthorizationStatus.authorized &&
        settings.authorizationStatus != AuthorizationStatus.provisional) {
      return false;
    }
    final token = await _getRegistrationId();
    await _registerToken(repository, token, locale);
    return true;
  }

  Future<void> sync(
    PushNotificationsRepository repository, {
    required String locale,
    String? token,
  }) async {
    if (!await hasPermission()) return;
    final currentToken =
        token ??
        await _storage.read(key: _registeredTokenKey) ??
        await _getRegistrationId();
    await _registerToken(repository, currentToken, locale);
  }

  Future<void> disable(PushNotificationsRepository repository) async {
    if (!_initialized) return;
    final token = await _storage.read(key: _registeredTokenKey);
    if (token != null) {
      await repository.removeDevice(token);
    }
    await _storage.delete(key: _registeredTokenKey);
    if (token != null) await _unregisterFirebaseInstallation();
  }

  Future<void> forgetDeviceToken() async {
    if (!_initialized) return;
    final token = await _storage.read(key: _registeredTokenKey);
    await _storage.delete(key: _registeredTokenKey);
    if (token != null) await _unregisterFirebaseInstallation();
  }

  Future<void> dispose() async {
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _taps.close();
  }

  Future<void> _registerToken(
    PushNotificationsRepository repository,
    String token,
    String locale,
  ) async {
    final platform = switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'ios',
      TargetPlatform.android => 'android',
      _ => throw UnsupportedError('Push notifications require iOS or Android.'),
    };
    final previousToken = await _storage.read(key: _registeredTokenKey);
    await repository.registerDevice(
      token: token,
      platform: platform,
      locale: locale == 'ar' ? 'ar' : 'fr',
    );
    if (previousToken != null && previousToken != token) {
      await repository.removeDevice(previousToken);
    }
    await _storage.write(key: _registeredTokenKey, value: token);
  }

  Future<String> _getRegistrationId() async {
    final messaging = FirebaseMessaging.instance;
    final registrationId = Completer<String>();
    final subscription = messaging.onRegistered.listen((value) {
      if (!registrationId.isCompleted) registrationId.complete(value);
    });
    try {
      await messaging.register();
      return await registrationId.future.timeout(const Duration(seconds: 30));
    } finally {
      await subscription.cancel();
    }
  }

  Future<void> _unregisterFirebaseInstallation() async {
    try {
      await FirebaseMessaging.instance.unregister();
    } on FirebaseException catch (error) {
      debugPrint('Unable to unregister the Firebase installation: $error');
    } on PlatformException catch (error) {
      debugPrint('Unable to unregister the Firebase installation: $error');
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final destination = PushNotificationDestination.fromData(message.data);
    if (destination == null) {
      debugPrint('Ignoring a push notification with invalid navigation data.');
      return;
    }
    await _localNotifications.show(
      id: message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch,
      title: message.notification?.title ?? 'SafarBag',
      body: message.notification?.body ?? 'Une mise à jour est disponible.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'safarbag_updates',
          'SafarBag updates',
          channelDescription: 'Private updates about messages and bookings.',
          importance: Importance.high,
          priority: Priority.high,
          visibility: NotificationVisibility.private,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  void _handleRemoteTap(RemoteMessage message) {
    final destination = PushNotificationDestination.fromData(message.data);
    if (destination == null) {
      debugPrint('Ignoring a push tap with invalid navigation data.');
      return;
    }
    _taps.add(destination);
  }

  void _onLocalNotificationResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null) return;
    final destination = _destinationFromPayload(payload);
    if (destination != null) _taps.add(destination);
  }

  PushNotificationDestination? _destinationFromPayload(String payload) {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map<String, dynamic>) {
        return PushNotificationDestination.fromData(decoded);
      }
    } on FormatException {
      debugPrint('Ignoring a push notification with invalid local data.');
    }
    return null;
  }

  bool get _isMobilePlatform =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android;
}
