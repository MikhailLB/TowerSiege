import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

// ---------------------------------------------------------------------------
// NET PROBE — connectivity sensing tuned for VPN / captive-portal edge cases.
//
// Pitfalls handled here:
//   * VPN counts as a real interface (otherwise the offline screen sticks).
//   * DNS probe uses a 7s budget — a genuine "no route" throws instantly, so
//     the longer timeout only helps slow tunnels and costs nothing otherwise.
// ---------------------------------------------------------------------------

class NetProbe {
  final Connectivity _conn = Connectivity();

  static const Set<ConnectivityResult> _live = {
    ConnectivityResult.wifi,
    ConnectivityResult.mobile,
    ConnectivityResult.ethernet,
    ConnectivityResult.vpn,
    ConnectivityResult.bluetooth,
    ConnectivityResult.other,
  };

  // Rotated probe hosts — avoids leaning on a single resolver.
  static const List<String> _probeHosts = ['cloudflare.com', 'apple.com'];

  Future<bool> isUp() async {
    final results = await _conn.checkConnectivity();
    if (!results.any(_live.contains)) return false;

    for (final host in _probeHosts) {
      try {
        final res = await InternetAddress.lookup(host)
            .timeout(const Duration(seconds: 7));
        if (res.isNotEmpty && res.first.rawAddress.isNotEmpty) return true;
      } on SocketException {
        return false;
      } catch (_) {
        // try the next host
      }
    }
    return false;
  }

  Stream<List<ConnectivityResult>> get changes => _conn.onConnectivityChanged;

  static bool isAllDown(List<ConnectivityResult> r) =>
      r.every((e) => e == ConnectivityResult.none);
}
