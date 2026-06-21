import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../app/app_assets.dart';
import '../app/app_orientation.dart';
import '../app/app_theme.dart';
import '../main.dart';
import '../services/audio_service.dart';
import '../widgets/glossy_button.dart';
import '../widgets/top_bar.dart';
import 'daily_bonus_screen.dart';
import 'game_screen.dart';
import 'info_web_screen.dart';
import 'leaderboard_screen.dart';
import 'missions_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';

/// Central hub: painted hero background, branding, level progress, the PLAY
/// button and colourful shortcuts to the shop, daily bonus, missions and the
/// weekly leaderboard.
class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  @override
  void initState() {
    super.initState();
    lockPortrait();
    missions.refresh();
    AudioService.music(Bgm.menu);
  }

  Future<void> _push(Widget screen) async {
    AudioService.sfx(Sfx.click);
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) {
      AudioService.music(Bgm.menu);
      setState(() {});
    }
  }

  Future<void> _openDaily() async {
    AudioService.sfx(Sfx.click);
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (_) => const DailyBonusDialog(),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([progress, dailyBonus, missions]),
        builder: (context, _) {
          return Stack(
            fit: StackFit.expand,
            children: [
              // Painted hero art.
              Image.asset(
                AppAssets.menuBg,
                fit: BoxFit.cover,
                alignment: const Alignment(0.28, -0.05),
              ),
              // Atmospheric scrims: soft dark at the very top (for the bar) and
              // a stronger fade into the bottom control panel.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x55000000),
                      Color(0x00000000),
                      Color(0x00000000),
                      Color(0xAA0E1018),
                    ],
                    stops: [0.0, 0.18, 0.5, 1.0],
                  ),
                ),
              ),
              Column(
                children: [
                  TopBar(
                    coins: progress.coins,
                    level: progress.level,
                    leadingIcon: Icons.settings_rounded,
                    onLeading: () => _push(const SettingsScreen()),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        const Spacer(flex: 3),
                        // Logo floats over the open sky.
                        Image.asset(AppAssets.logo, width: size.width * 0.72),
                        const Spacer(flex: 4),
                        _BottomPanel(
                          onPlay: () => _push(const GameScreen()),
                          onDaily: _openDaily,
                          onMissions: () => _push(const MissionsScreen()),
                          onShop: () => _push(const ShopScreen()),
                          onRanks: () => _push(const LeaderboardScreen()),
                          onPrivacy: () => _push(const InfoWebScreen(
                            title: 'Privacy Policy',
                            url: 'https://towersiiege.com/privacy-policy.html',
                          )),
                          onSupport: () => _push(const InfoWebScreen(
                            title: 'Support',
                            url: 'https://towersiiege.com/support.html',
                          )),
                          dailyBadge: dailyBonus.canClaim,
                          missionsBadge: missions.claimableCount,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BottomPanel extends StatelessWidget {
  const _BottomPanel({
    required this.onPlay,
    required this.onDaily,
    required this.onMissions,
    required this.onShop,
    required this.onRanks,
    required this.onPrivacy,
    required this.onSupport,
    required this.dailyBadge,
    required this.missionsBadge,
  });

  final VoidCallback onPlay;
  final VoidCallback onDaily;
  final VoidCallback onMissions;
  final VoidCallback onShop;
  final VoidCallback onRanks;
  final VoidCallback onPrivacy;
  final VoidCallback onSupport;
  final bool dailyBadge;
  final int missionsBadge;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: const BoxDecoration(
            // Lighter, see-through frosted panel so the painted art shows
            // through behind the controls.
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x73141622), Color(0xA60A0C14)],
            ),
            border: Border(
              top: BorderSide(color: Color(0x40FFFFFF), width: 1.5),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
            const _LevelStrip(),
            const SizedBox(height: 14),
            GlossyButton(
              label: 'PLAY',
              icon: Icons.play_arrow_rounded,
              color: GlossyColor.green,
              height: 72,
              fontSize: 28,
              expand: true,
              onPressed: onPlay,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Tile(
                    icon: Icons.redeem_rounded,
                    label: 'Daily',
                    c1: const Color(0xFFFFC94D),
                    c2: const Color(0xFFE8950E),
                    badge: dailyBadge,
                    onTap: onDaily,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Tile(
                    icon: Icons.flag_rounded,
                    label: 'Missions',
                    c1: const Color(0xFF63A8F5),
                    c2: const Color(0xFF1F66C9),
                    badgeCount: missionsBadge,
                    onTap: onMissions,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Tile(
                    icon: Icons.storefront_rounded,
                    label: 'Shop',
                    c1: const Color(0xFF6BD089),
                    c2: const Color(0xFF2E9A4F),
                    onTap: onShop,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Tile(
                    icon: Icons.leaderboard_rounded,
                    label: 'Ranks',
                    c1: const Color(0xFFB98CF0),
                    c2: const Color(0xFF7A41C9),
                    onTap: onRanks,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _Link(label: 'Privacy Policy', onTap: onPrivacy),
                const SizedBox(width: 10),
                _Link(label: 'Support', onTap: onSupport),
              ],
            ),
          ],
        ),
      ),
    ),
  ),
);
  }
}

class _LevelStrip extends StatelessWidget {
  const _LevelStrip();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.blueLight, AppColors.blue],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.star_rounded, color: AppColors.gold, size: 16),
              const SizedBox(width: 3),
              Text('Lv ${progress.level}',
                  style: AppText.heading(size: 14, color: Colors.white)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress.levelProgress,
              minHeight: 12,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation(AppColors.gold),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text('${progress.xpIntoLevel}/${progress.xpSpan}',
            style: AppText.body(size: 11, color: AppColors.textDim)),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.label,
    required this.c1,
    required this.c2,
    required this.onTap,
    this.badge = false,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final Color c1;
  final Color c2;
  final VoidCallback onTap;
  final bool badge;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final showBadge = badge || badgeCount > 0;
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 66,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [c1, c2],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: c2.withValues(alpha: 0.5),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                const SizedBox(width: 14),
                Icon(icon, color: Colors.white, size: 30),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: AppText.heading(size: 18, color: Colors.white).copyWith(
                    shadows: const [
                      Shadow(color: Colors.black45, offset: Offset(0, 1.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (showBadge)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                padding: const EdgeInsets.all(5),
                constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                alignment: Alignment.center,
                child: badgeCount > 0
                    ? Text('$badgeCount',
                        style: AppText.heading(size: 12, color: Colors.white))
                    : const SizedBox(width: 6, height: 6),
              ),
            ),
        ],
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white24),
        ),
        child: Text(label,
            style: AppText.body(size: 12, color: AppColors.textDim)),
      ),
    );
  }
}
