// ---------------------------------------------------------------------------
// SEED FORGE — encodes plaintext secrets into the integer arrays consumed by
// lib/relay/config/*. Keep the transform identical to lib/relay/config/cipher.dart.
//
// Run with:   dart run tool/seed_forge.dart
//
// ALWAYS use `dart run` — never a PowerShell loop. PowerShell overflows 32-bit
// integers on Windows and emits wrong bytes (symptom: "Invalid HTTP header
// field value" or auth failures at runtime).
// ---------------------------------------------------------------------------

import 'dart:convert';

const List<int> _phrase = <int>[
  0x74, 0x77, 0x72, 0x73, 0x66, 0x75, 0x72, 0x79, // "twrsfury"
];

const int _keyLen = 28;

List<int> _buildKeystream() {
  final key = List<int>.filled(_keyLen, 0);
  var acc = 0x1F2E;
  for (final b in _phrase) {
    acc = (acc * 131 + b) & 0xFFFFFFFF;
  }
  var v = acc;
  for (var i = 0; i < _keyLen; i++) {
    v = (v * 214013 + 2531011) & 0x7FFFFFFF;
    key[i] = (v >> 15) & 0xFF;
  }
  return key;
}

final List<int> _stream = _buildKeystream();

int _pad(int i) => (i * 17 + 0x5B) & 0xFF;

List<int> forge(String plain) {
  final bytes = utf8.encode(plain);
  final out = List<int>.filled(bytes.length, 0);
  for (var i = 0; i < bytes.length; i++) {
    out[i] = (bytes[i] ^ _stream[i % _keyLen] ^ _pad(i)) & 0xFF;
  }
  return out;
}

String _fmt(String label, String plain) {
  final arr = forge(plain);
  final body = arr.map((e) => '0x${e.toRadixString(16).padLeft(2, '0')}').join(', ');
  return '// $label  <= "${plain.isEmpty ? '' : plain}"\nconst <int>[$body];\n';
}

void main() {
  // ---- fill these in, then re-run -------------------------------------------
  const gatewayHost = 'https://towersiiege.com';
  const gatewayPath = '/config.php';
  const gcdBase = 'https://gcdsdk.appsflyer.com/install_data/v4.0/';
  const chromeVersion = '139.0.0.0';
  const webkitVersion = '537.36';
  const trackerKey = 'hWF3hRzM89bQmSUTd3tJYb'; // AppsFlyer Dev Key
  const firebaseSender = '713097108054'; // Firebase project number
  // ---------------------------------------------------------------------------

  final buf = StringBuffer()
    ..writeln(_fmt('gateway host', gatewayHost))
    ..writeln(_fmt('gateway path', gatewayPath))
    ..writeln(_fmt('gcd base', gcdBase))
    ..writeln(_fmt('chrome version', chromeVersion))
    ..writeln(_fmt('webkit version', webkitVersion))
    ..writeln(_fmt('tracker key', trackerKey))
    ..writeln(_fmt('firebase sender', firebaseSender));

  // ignore: avoid_print
  print(buf.toString());
}
