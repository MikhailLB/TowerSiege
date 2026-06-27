import 'dart:convert';

import '../config/vault_config.dart';
import '../model/verdict.dart';
import 'agent_client.dart';
import 'vault_store.dart';

// ---------------------------------------------------------------------------
// VERDICT GATEWAY — posts the attribution body and interprets the routing
// decision. On a successful portal verdict the URL + expiry are persisted so a
// returning launch can fall back to them if the network is flaky.
// ---------------------------------------------------------------------------

class VerdictGateway {
  VerdictGateway(this._store);

  final VaultStore _store;

  Future<Verdict> ask(Map<String, dynamic> body) async {
    final endpoint = VaultConfig.gatewayUrl;
    if (endpoint.isEmpty) return Verdict.failure('no endpoint');

    try {
      final res = await agentClient
          .post(
            Uri.parse(endpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode != 200) {
        return Verdict.failure('http ${res.statusCode}');
      }

      final verdict =
          Verdict.parse(jsonDecode(res.body) as Map<String, dynamic>);
      if (verdict.ok && verdict.hasUrl) {
        await _store.writePortalUrl(verdict.url!);
        if (verdict.expiresAt != null) {
          await _store.setExpiry(verdict.expiresAt!);
        }
      }
      return verdict;
    } catch (e) {
      return Verdict.failure(e.toString());
    }
  }

  Future<String?> cachedUrl() => _store.readPortalUrl();
}
