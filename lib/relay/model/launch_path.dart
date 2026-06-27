/// Which experience an install has been routed into. Persisted by [VaultStore].
///
/// * [web]    — backend returned a portal URL; always show the WebView portal.
/// * [native] — backend declined; show the native tower game forever.
/// * [unset]  — first launch, not decided yet.
enum LaunchPath {
  web,
  native,
  unset;

  static LaunchPath decode(String? raw) {
    switch (raw) {
      case 'web':
        return LaunchPath.web;
      case 'native':
        return LaunchPath.native;
      default:
        return LaunchPath.unset;
    }
  }

  String encode() => name;
}
