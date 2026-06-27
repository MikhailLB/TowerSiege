import 'gateway_route.dart';
import 'legal_links.dart';
import 'signal_keys.dart';

// ---------------------------------------------------------------------------
// VAULT CONFIG — single facade over every gray-flow constant.
// Credentials resolve lazily through the obfuscated resolvers so plaintext
// never lands in this file.
// ---------------------------------------------------------------------------

class VaultConfig {
  VaultConfig._();

  static const String bundleId = 'com.furyvault.towersiegefury';
  static const String storeId = 'com.furyvault.towersiegefury';
  static const String appName = 'Tower Siege';

  // iOS App Store numeric id — empty on Android.
  static const String trackerAppId = '';

  static String get gatewayUrl => resolveGatewayUrl();
  static String get trackerKey => resolveTrackerKey();
  static String get firebaseSender => resolveFirebaseSender();

  static String get privacyUrl => LegalLinks.privacy;
  static String get supportUrl => LegalLinks.support;

  // Notification opt-in re-prompt window after a "Skip" (3 days).
  static const int optInCooldownSeconds = 3 * 24 * 60 * 60;

  // Delay before re-resolving a false-Organic attribution via GCD.
  static const int organicReprobeSeconds = 5;

  // Push channel id — must match AndroidManifest meta-data + PulseService.
  static const String pulseChannelId = 'siege_pulse_channel';
  static const String pulseChannelName = 'Siege Alerts';
}
