import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../config/vault_config.dart';
import 'agent_client.dart';
import 'vault_store.dart';

// ---------------------------------------------------------------------------
// PULSE SERVICE — Firebase Messaging + local notification presentation.
//
// Cold-start tap (app killed)      -> URL is stashed; BootGate consumes it.
// Warm tap (background/foreground) -> URL delivered live via [onPortalUrl];
//                                     never persisted (one-shot rule).
// ---------------------------------------------------------------------------

@pragma('vm:entry-point')
Future<void> _bgHandler(RemoteMessage message) async {
  // Display handled by the OS; tap routing happens on resume / cold start.
}

class PulseService {
  PulseService(this._store);

  final VaultStore _store;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  FirebaseMessaging? _fcm;
  String? _token;
  bool _ready = false;

  String? get token => _token;

  /// Fired when a warm push tap should redirect the live portal. Not persisted.
  void Function(String url)? onPortalUrl;

  /// Fired when FCM rotates the token, so the gateway can be re-notified.
  void Function(String token)? onTokenRotated;

  Future<void> boot() async {
    if (_ready) return;
    try {
      await Firebase.initializeApp();
      _fcm = FirebaseMessaging.instance;
      FirebaseMessaging.onBackgroundMessage(_bgHandler);

      await _initLocal();

      _token = await _fcm!.getToken();
      _fcm!.onTokenRefresh.listen((t) {
        _token = t;
        onTokenRotated?.call(t);
      });

      FirebaseMessaging.onMessage.listen(_onForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(_onWarmTap);

      final initial = await _fcm!.getInitialMessage();
      if (initial != null) _onColdTap(initial);

      _ready = true;
    } catch (_) {
      // Firebase not wired yet — push silently disabled, app keeps working.
    }
  }

  Future<void> _initLocal() async {
    const android = AndroidInitializationSettings('@drawable/ic_pulse');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _local.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (resp) {
        final raw = resp.payload;
        if (raw == null) return;
        try {
          final url = (jsonDecode(raw) as Map<String, dynamic>)['url'];
          if (url is String && url.isNotEmpty) onPortalUrl?.call(url);
        } catch (_) {}
      },
    );

    if (Platform.isAndroid) {
      final android = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          VaultConfig.pulseChannelId,
          VaultConfig.pulseChannelName,
          description: 'Tower Siege live alerts',
          importance: Importance.high,
        ),
      );
    }
  }

  /// Triggers the system permission dialog. Records an OS-level denial so the
  /// promo screen is never shown again pointlessly.
  Future<bool> requestOptIn() async {
    if (_fcm == null) return false;
    final settings = await _fcm!.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    final status = settings.authorizationStatus;
    final granted = status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;
    await _store.setOptInGranted(granted);
    if (status == AuthorizationStatus.denied) {
      await _store.markOptInBlocked();
    }
    return granted;
  }

  void _onForeground(RemoteMessage message) async {
    final note = message.notification;
    if (note == null || !Platform.isAndroid) return;

    AndroidNotificationDetails details;
    final image = note.android?.imageUrl;
    final bytes = (image != null && image.isNotEmpty)
        ? await _fetchImage(image)
        : null;

    if (bytes != null) {
      details = AndroidNotificationDetails(
        VaultConfig.pulseChannelId,
        VaultConfig.pulseChannelName,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@drawable/ic_pulse',
        styleInformation: BigPictureStyleInformation(
          ByteArrayAndroidBitmap(bytes),
          largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
        ),
      );
    } else {
      details = const AndroidNotificationDetails(
        VaultConfig.pulseChannelId,
        VaultConfig.pulseChannelName,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@drawable/ic_pulse',
      );
    }

    await _local.show(
      note.hashCode,
      note.title,
      note.body,
      NotificationDetails(android: details),
      payload: message.data.isNotEmpty ? jsonEncode(message.data) : null,
    );
  }

  void _onColdTap(RemoteMessage message) {
    final url = message.data['url'];
    if (url is String && url.isNotEmpty) _store.stashPulseUrl(url);
  }

  void _onWarmTap(RemoteMessage message) {
    final url = message.data['url'];
    if (url is String && url.isNotEmpty) onPortalUrl?.call(url);
  }

  Future<Uint8List?> _fetchImage(String url) async {
    try {
      final res = await agentClient
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) return res.bodyBytes;
    } catch (_) {}
    return null;
  }
}
