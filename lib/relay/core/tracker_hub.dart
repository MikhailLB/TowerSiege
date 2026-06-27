import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/foundation.dart';

import '../config/signal_keys.dart';
import '../config/vault_config.dart';
import 'agent_client.dart';

// ---------------------------------------------------------------------------
// TRACKER HUB — AppsFlyer attribution + deep-link collection.
//
// Produces the POST body the gateway uses to route the install. Attribution
// fields are forwarded verbatim — the backend depends on the full set, so we
// never rename or drop keys.
//
// False-Organic guard: AppsFlyer occasionally reports `af_status == Organic`
// on the very first callback for a paid install. When that happens we wait a
// few seconds and re-resolve through the GCD endpoint, then keep whichever
// payload is more trustworthy.
// ---------------------------------------------------------------------------

class TrackerHub {
  AppsflyerSdk? _sdk;

  Map<String, dynamic>? _install;
  Map<String, dynamic>? _deepLink;
  Map<String, dynamic>? _appOpen;

  final Completer<Map<String, dynamic>> _installReady = Completer();
  final Completer<void> _deepLinkReady = Completer();
  bool _started = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;

    final key = VaultConfig.trackerKey;
    if (key.isEmpty) {
      // No dev key yet — resolve the waiters immediately so the boot flow does
      // not stall for the full attribution timeout before degrading to game.
      _completeInstall(<String, dynamic>{});
      if (!_deepLinkReady.isCompleted) _deepLinkReady.complete();
      return;
    }

    try {
      _sdk = AppsflyerSdk(AppsFlyerOptions(
        afDevKey: key,
        appId: VaultConfig.trackerAppId,
        showDebug: kDebugMode,
        timeToWaitForATTUserAuthorization: 10,
      ));

      _sdk!.onInstallConversionData((data) async {
        final payload = _extract(data);
        if (payload == null) {
          _completeInstall(<String, dynamic>{});
          return;
        }
        if ('${payload['af_status']}'.toLowerCase() == 'organic') {
          await Future<void>.delayed(
              const Duration(seconds: VaultConfig.organicReprobeSeconds));
          final fresh = await _reprobe();
          _completeInstall(fresh ?? payload);
        } else {
          _completeInstall(payload);
        }
      });

      _sdk!.onAppOpenAttribution((data) {
        _appOpen = _extract(data);
      });

      _sdk!.onDeepLinking((DeepLinkResult result) {
        final ev = result.deepLink?.clickEvent;
        if (ev != null) _deepLink = Map<String, dynamic>.from(ev);
        if (!_deepLinkReady.isCompleted) _deepLinkReady.complete();
      });

      await _sdk!.initSdk(
        registerConversionDataCallback: true,
        registerOnAppOpenAttributionCallback: true,
        registerOnDeepLinkingCallback: true,
      );
    } catch (_) {
      // SDK unavailable — waiters fall through on timeout.
    }
  }

  Map<String, dynamic>? _extract(dynamic data) {
    if (data is Map) {
      final inner = data['payload'] ?? data['data'] ?? data;
      if (inner is Map) return Map<String, dynamic>.from(inner);
    }
    return null;
  }

  void _completeInstall(Map<String, dynamic> payload) {
    _install = payload;
    if (!_installReady.isCompleted) _installReady.complete(payload);
  }

  Future<Map<String, dynamic>?> _reprobe() async {
    try {
      final uid = await deviceUid();
      if (uid == null) return null;
      final appId = Platform.isIOS ? VaultConfig.trackerAppId : VaultConfig.bundleId;
      final url = resolveGcdUrl(appId, uid);
      if (url.isEmpty) return null;
      final res = await agentClient
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>> awaitInstall({int seconds = 30}) {
    return _installReady.future.timeout(
      Duration(seconds: seconds),
      onTimeout: () => _install ?? <String, dynamic>{},
    );
  }

  Future<void> awaitDeepLink({int seconds = 5}) {
    return _deepLinkReady.future
        .timeout(Duration(seconds: seconds), onTimeout: () {});
  }

  Future<String?> deviceUid() async {
    if (_sdk == null) return null;
    try {
      return await _sdk!.getAppsFlyerUID();
    } catch (_) {
      return null;
    }
  }

  /// Merges attribution + deep-link + app-open data with device-side fields.
  /// Attribution wins on key collisions; device fields are always set last.
  Future<Map<String, dynamic>> assembleBody({
    required String locale,
    String? pulseToken,
  }) async {
    final body = <String, dynamic>{};
    body.addAll(_install ?? const {});
    _deepLink?.forEach((k, v) => body.putIfAbsent(k, () => v));
    _appOpen?.forEach((k, v) => body.putIfAbsent(k, () => v));

    body['af_id'] = await deviceUid() ?? '';
    body['bundle_id'] = VaultConfig.bundleId;
    body['os'] = Platform.isAndroid ? 'Android' : 'iOS';
    body['store_id'] = VaultConfig.storeId;
    body['locale'] = locale;

    if (pulseToken != null && pulseToken.isNotEmpty) {
      body['push_token'] = pulseToken;
    }
    final sender = VaultConfig.firebaseSender;
    if (sender.isNotEmpty) body['firebase_project_id'] = sender;

    if (kDebugMode) {
      debugPrint('[TrackerHub] body => ${jsonEncode(body)}');
    }
    return body;
  }
}
