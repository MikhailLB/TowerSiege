import 'package:flutter/services.dart';

/// The loading splash may rotate freely (separate portrait/landscape art).
Future<void> setOrientationsForLoadingScreens() {
  return SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
}

/// The game itself (menu, gameplay, sub-screens) is portrait-only — the
/// crane/tower compose vertically.
Future<void> lockPortrait() {
  return SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
}
