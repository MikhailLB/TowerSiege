import 'cipher.dart';

// ---------------------------------------------------------------------------
// GATEWAY ROUTE — obfuscated decision endpoint
// ---------------------------------------------------------------------------
// The gateway is the backend that decides whether an install opens the portal
// (web) or the native game. The host is split from the path so neither appears
// as a single greppable literal in the APK.
//
// Regenerate after a re-key: dart run tool/seed_forge.dart
// ---------------------------------------------------------------------------

const List<int> _host = <int>[
  0xae, 0xed, 0x3c, 0x85, 0x10, 0xd4, 0x0c, 0xcb, 0x6c, 0xd0, 0x93, 0x03,
  0x7c, 0xe7, 0x5a, 0xdc, 0x5c, 0xdb, 0xfd, 0xa9, 0xa9, 0xf9, 0xd8,
];

const List<int> _path = <int>[
  0xe9, 0xfa, 0x27, 0x9b, 0x05, 0x87, 0x44, 0xca, 0x68, 0xd7, 0x94,
];

/// Full POST endpoint that returns the routing verdict {ok, url, expires}.
String resolveGatewayUrl() {
  final host = unmask(_host);
  if (host.isEmpty) return '';
  return host + unmask(_path);
}
