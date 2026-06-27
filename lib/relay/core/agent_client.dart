import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;

import '../config/cipher.dart';

// ---------------------------------------------------------------------------
// AGENT CLIENT — wraps every outbound request with a real-device User-Agent.
//
// A raw Dart UA is an obvious fingerprint to attribution networks and the
// gateway, so we synthesise a Chrome/Safari UA from the actual device. The
// version fragments are obfuscated so they don't show up as plain strings.
//
// The SAME UA string must be handed to the WebView (see PortalStage) so portal
// traffic and gateway traffic look consistent.
// ---------------------------------------------------------------------------

// chrome version "139.0.0.0"
const List<int> _chromeFrag = <int>[
  0xf7, 0xaa, 0x71, 0xdb, 0x53, 0xc0, 0x13, 0xca, 0x28,
];
// webkit version "537.36"
const List<int> _webkitFrag = <int>[
  0xf3, 0xaa, 0x7f, 0xdb, 0x50, 0xd8,
];

class AgentClient extends http.BaseClient {
  final http.Client _inner = http.Client();
  String _ua = 'Mozilla/5.0';

  String get userAgent => _ua;

  Future<void> warmUp() async {
    final chrome = _safe(() => unmask(_chromeFrag), '139.0.0.0');
    final webkit = _safe(() => unmask(_webkitFrag), '537.36');
    try {
      final info = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await info.androidInfo;
        final build = a.display.isNotEmpty ? a.display : a.id;
        _ua = 'Mozilla/5.0 (Linux; Android ${a.version.sdkInt}; '
            '${a.brand} ${a.model} Build/$build) '
            'AppleWebKit/$webkit (KHTML, like Gecko) '
            'Chrome/$chrome Mobile Safari/$webkit';
      } else {
        final i = await info.iosInfo;
        final os = i.systemVersion.replaceAll('.', '_');
        _ua = 'Mozilla/5.0 (iPhone; CPU iPhone OS $os like Mac OS X) '
            'AppleWebKit/$webkit (KHTML, like Gecko) '
            'Version/${i.systemVersion} Mobile/15E148 Safari/$webkit';
      }
    } catch (_) {
      _ua = Platform.isAndroid
          ? 'Mozilla/5.0 (Linux; Android 14; Pixel 8) '
              'AppleWebKit/$webkit (KHTML, like Gecko) '
              'Chrome/$chrome Mobile Safari/$webkit'
          : 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) '
              'AppleWebKit/$webkit (KHTML, like Gecko) '
              'Version/17.0 Mobile/15E148 Safari/$webkit';
    }
  }

  static String _safe(String Function() fn, String fallback) {
    try {
      final v = fn();
      return v.isEmpty ? fallback : v;
    } catch (_) {
      return fallback;
    }
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.putIfAbsent('User-Agent', () => _ua);
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}

/// Process-wide singleton used by every gray-flow service.
final AgentClient agentClient = AgentClient();
