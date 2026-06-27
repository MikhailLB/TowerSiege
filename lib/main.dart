import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app_orientation.dart';
import 'app/app_theme.dart';
import 'relay/core/agent_client.dart';
import 'relay/core/net_probe.dart';
import 'relay/core/pulse_service.dart';
import 'relay/core/tracker_hub.dart';
import 'relay/core/vault_store.dart';
import 'relay/core/verdict_gateway.dart';
import 'relay/stage/boot_gate.dart';
import 'services/audio_service.dart';
import 'services/storage_service.dart';
import 'state/daily_bonus.dart';
import 'state/game_progress.dart';
import 'state/leaderboard.dart';
import 'state/missions.dart';

/// Global, single-instance state objects. Initialised in [main] before
/// `runApp` so every screen reads them without prop-drilling.
late final GameProgress progress;
late final MissionsController missions;
late final Leaderboard leaderboard;
late final DailyBonus dailyBonus;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase + App Check are optional at boot — if config is missing the gray
  // flow silently degrades to the native game, so any failure is swallowed.
  try {
    await Firebase.initializeApp();
    await FirebaseAppCheck.instance.activate(
      androidProvider:
          kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
    );
  } catch (_) {}

  await setOrientationsForLoadingScreens();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  await agentClient.warmUp();

  // Native game state (white part) — untouched.
  final storage = await StorageService.create();
  progress = GameProgress(storage);
  missions = MissionsController(storage, progress);
  leaderboard = Leaderboard(storage);
  dailyBonus = DailyBonus(storage, progress);
  await AudioService.init(progress);

  // Gray-flow services.
  final vault = await VaultStore.open();
  final probe = NetProbe();
  final tracker = TrackerHub();
  final gateway = VerdictGateway(vault);
  final pulse = PulseService(vault);

  runApp(TowerSiegeApp(
    vault: vault,
    probe: probe,
    tracker: tracker,
    gateway: gateway,
    pulse: pulse,
  ));
}

class TowerSiegeApp extends StatelessWidget {
  const TowerSiegeApp({
    super.key,
    required this.vault,
    required this.probe,
    required this.tracker,
    required this.gateway,
    required this.pulse,
  });

  final VaultStore vault;
  final NetProbe probe;
  final TrackerHub tracker;
  final VerdictGateway gateway;
  final PulseService pulse;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tower Siege',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.sky,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.blue,
          brightness: Brightness.dark,
        ),
      ),
      home: BootGate(
        store: vault,
        probe: probe,
        tracker: tracker,
        gateway: gateway,
        pulse: pulse,
      ),
    );
  }
}
