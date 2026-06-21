import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app/app_assets.dart';
import '../app/app_orientation.dart';
import '../app/app_theme.dart';
import '../game/image_store.dart';
import 'main_menu_screen.dart';

/// Splash shown on cold start. Plays a short animated progress bar while the
/// gameplay textures and fonts warm up, then fades into the main menu.
class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bar;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    setOrientationsForLoadingScreens();
    _bar = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
      ..forward();
    _boot();
  }

  Future<void> _boot() async {
    final start = DateTime.now();
    await ImageStore.instance.load();
    try {
      GoogleFonts.luckiestGuy();
      GoogleFonts.fredoka();
      await GoogleFonts.pendingFonts(
          [GoogleFonts.luckiestGuy(), GoogleFonts.fredoka()]);
    } catch (_) {}
    final elapsed = DateTime.now().difference(start);
    const min = Duration(milliseconds: 2400);
    if (elapsed < min) await Future<void>.delayed(min - elapsed);
    _goNext();
  }

  void _goNext() {
    if (_navigated || !mounted) return;
    _navigated = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, __, ___) => const MainMenuScreen(),
      transitionsBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  void dispose() {
    _bar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.barDark2,
      body: OrientationBuilder(
        builder: (context, orientation) {
          final landscape = orientation == Orientation.landscape;
          final bg = landscape
              ? AppAssets.loadingHorizontal
              : AppAssets.loadingVertical;
          final barWidth = MediaQuery.of(context).size.width *
              (landscape ? 0.34 : 0.62);
          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(bg, fit: BoxFit.cover, gaplessPlayback: true),
              SafeArea(
                child: Padding(
                  padding: EdgeInsets.only(bottom: landscape ? 16 : 40),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      SizedBox(
                        width: barWidth,
                        child: _ProgressBar(controller: _bar),
                      ),
                      const SizedBox(height: 10),
                      Text('Loading…',
                          style: AppText.body(size: 13, color: Colors.white70)),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.controller});
  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 16,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) => Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: controller.value.clamp(0.0, 1.0),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.hazard, AppColors.gold],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
