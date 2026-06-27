/// Parsed response from the gateway endpoint.
///
/// Shape: `{ "ok": true, "url": "...", "expires": 1700000000 }`
/// or     `{ "ok": false, "message": "organic" }`.
class Verdict {
  const Verdict({
    required this.ok,
    this.url,
    this.note,
    this.expiresAt,
  });

  final bool ok;
  final String? url;
  final String? note;
  final int? expiresAt;

  bool get hasUrl => url != null && url!.isNotEmpty;

  factory Verdict.parse(Map<String, dynamic> json) {
    return Verdict(
      ok: json['ok'] == true,
      url: json['url'] as String?,
      note: json['message'] as String?,
      expiresAt: json['expires'] is int
          ? json['expires'] as int
          : int.tryParse('${json['expires']}'),
    );
  }

  factory Verdict.failure(String reason) => Verdict(ok: false, note: reason);
}
