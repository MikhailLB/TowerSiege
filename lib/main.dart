import 'package:flutter/material.dart';

import 'app/app_orientation.dart';
import 'app/app_theme.dart';
import 'screens/loading_screen.dart';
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
  await setOrientationsForLoadingScreens();

  final storage = await StorageService.create();
  progress = GameProgress(storage);
  missions = MissionsController(storage, progress);
  leaderboard = Leaderboard(storage);
  dailyBonus = DailyBonus(storage, progress);
  await AudioService.init(progress);

  runApp(const TowerSiegeApp());
}

class TowerSiegeApp extends StatelessWidget {
  const TowerSiegeApp({super.key});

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
      home: const LoadingScreen(),
    );
  }
}
