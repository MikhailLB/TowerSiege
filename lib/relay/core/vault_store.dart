import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../model/launch_path.dart';

// ---------------------------------------------------------------------------
// VAULT STORE — persistence for the gray flow.
// Lightweight, non-secret flags live in SharedPreferences; the actual content
// URLs live in encrypted secure storage so they never sit in plaintext prefs.
// ---------------------------------------------------------------------------

class VaultStore {
  VaultStore._(this._prefs);

  final SharedPreferences _prefs;
  final FlutterSecureStorage _vault = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  // Distinct key namespace ("rl_" = relay) — no overlap with the game's "ts_".
  static const _kPath = 'rl_path';
  static const _kExpiry = 'rl_expiry';
  static const _kOptInDeferUntil = 'rl_optin_defer';
  static const _kOptInGranted = 'rl_optin_granted';
  static const _kOptInBlocked = 'rl_optin_blocked'; // OS denied — never re-ask
  static const _vkPortalUrl = 'rl_portal_url';
  static const _vkPulseUrl = 'rl_pulse_url';

  static Future<VaultStore> open() async {
    return VaultStore._(await SharedPreferences.getInstance());
  }

  // -- launch path -----------------------------------------------------------
  LaunchPath get path => LaunchPath.decode(_prefs.getString(_kPath));
  Future<void> setPath(LaunchPath p) => _prefs.setString(_kPath, p.encode());

  // -- portal url (secure) ---------------------------------------------------
  Future<String?> readPortalUrl() => _vault.read(key: _vkPortalUrl);
  Future<void> writePortalUrl(String url) =>
      _vault.write(key: _vkPortalUrl, value: url);

  // -- url expiry ------------------------------------------------------------
  int? get expiry => _prefs.getInt(_kExpiry);
  Future<void> setExpiry(int v) => _prefs.setInt(_kExpiry, v);

  bool get isExpired {
    final e = expiry;
    if (e == null) return true;
    return _nowSec() >= e;
  }

  // -- one-shot push url (secure) --------------------------------------------
  Future<void> stashPulseUrl(String? url) => url == null
      ? _vault.delete(key: _vkPulseUrl)
      : _vault.write(key: _vkPulseUrl, value: url);

  Future<String?> takePulseUrl() async {
    final url = await _vault.read(key: _vkPulseUrl);
    if (url != null) await _vault.delete(key: _vkPulseUrl);
    return url;
  }

  // -- notification opt-in ---------------------------------------------------
  bool get optInGranted => _prefs.getBool(_kOptInGranted) ?? false;
  Future<void> setOptInGranted(bool v) => _prefs.setBool(_kOptInGranted, v);

  bool get optInBlocked => _prefs.getBool(_kOptInBlocked) ?? false;
  Future<void> markOptInBlocked() => _prefs.setBool(_kOptInBlocked, true);

  Future<void> deferOptIn(int seconds) =>
      _prefs.setInt(_kOptInDeferUntil, _nowSec() + seconds);

  /// True only when the opt-in promo should actually be shown.
  bool get shouldPromptOptIn {
    if (optInGranted) return false;
    if (optInBlocked) return false; // system dialog can't reappear — skip it
    final until = _prefs.getInt(_kOptInDeferUntil);
    if (until == null) return true;
    return _nowSec() >= until;
  }

  static int _nowSec() => DateTime.now().millisecondsSinceEpoch ~/ 1000;
}
