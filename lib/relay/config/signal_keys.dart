import 'cipher.dart';

// ---------------------------------------------------------------------------
// SIGNAL KEYS — obfuscated attribution + messaging credentials
// ---------------------------------------------------------------------------
// Values are stored as integer arrays (see cipher.dart). The tracker key and
// messaging sender id are supplied later — until then they forge to empty
// arrays and the resolvers return '' (the app falls back to the native game).
//
// Regenerate after providing the real values:
//   dart run tool/seed_forge.dart
// ---------------------------------------------------------------------------

// AppsFlyer Dev Key (forged).
const List<int> _trackerKey = <int>[
  0xae, 0xce, 0x0e, 0xc6, 0x0b, 0xbc, 0x59, 0xa9, 0x20, 0x86, 0x86, 0x37,
  0x63, 0xc7, 0x66, 0xe1, 0x5d, 0x8f, 0xec, 0xcd, 0x93, 0xf4,
];

// Firebase project number / sender id (forged).
const List<int> _firebaseSender = <int>[
  0xf1, 0xa8, 0x7b, 0xc5, 0x5a, 0xd9, 0x12, 0xd4, 0x20, 0x8f, 0xd1, 0x52,
];

// gcdsdk base host+path (constant, safe to ship encoded).
const List<int> _gcdBase = <int>[
  0xae, 0xed, 0x3c, 0x85, 0x10, 0xd4, 0x0c, 0xcb, 0x7f, 0xdc, 0x80, 0x15,
  0x6a, 0xff, 0x1d, 0xd4, 0x49, 0xcc, 0xeb, 0xe1, 0xa6, 0xef, 0xd0, 0xe9,
  0x3d, 0xff, 0x72, 0x82, 0x85, 0xd4, 0x02, 0x62, 0xf3, 0xb3, 0x13, 0xf4,
  0x1b, 0xff, 0x61, 0xf6, 0x4b, 0x97, 0x29, 0xed, 0x3b, 0xa8, 0x53,
];

String resolveTrackerKey() => unmask(_trackerKey);

String resolveFirebaseSender() => unmask(_firebaseSender);

/// Builds the GCD (get-conversion-data) URL used to re-resolve attribution when
/// the first AppsFlyer callback reports a false "Organic" status.
String resolveGcdUrl(String appId, String deviceId) {
  final base = unmask(_gcdBase);
  if (base.isEmpty) return '';
  return '$base$appId?devkey=${resolveTrackerKey()}&device_id=$deviceId';
}
