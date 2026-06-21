import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../main.dart';
import '../services/audio_service.dart';
import '../state/missions.dart';
import '../widgets/glossy_button.dart';
import '../widgets/top_bar.dart';

/// Daily missions hub. Each completed mission can be claimed for coins; the set
/// rotates every day.
class MissionsScreen extends StatefulWidget {
  const MissionsScreen({super.key});

  @override
  State<MissionsScreen> createState() => _MissionsScreenState();
}

class _MissionsScreenState extends State<MissionsScreen> {
  @override
  void initState() {
    super.initState();
    missions.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.skyBottom,
      body: AnimatedBuilder(
        animation: Listenable.merge([missions, progress]),
        builder: (context, _) {
          return Column(
            children: [
              TopBar(
                coins: progress.coins,
                level: progress.level,
                leadingIcon: Icons.arrow_back_rounded,
                onLeading: () {
                  AudioService.sfx(Sfx.click);
                  Navigator.of(context).pop();
                },
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                  children: [
                    Text('DAILY MISSIONS', style: AppText.display(size: 26)),
                    const SizedBox(height: 4),
                    Text('Reset every day — complete them for FUN coins.',
                        style:
                            AppText.body(size: 13, color: AppColors.textDark)),
                    const SizedBox(height: 16),
                    ...missions.missions.map((m) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _MissionCard(mission: m),
                        )),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MissionCard extends StatelessWidget {
  const _MissionCard({required this.mission});
  final Mission mission;

  @override
  Widget build(BuildContext context) {
    final pct = (mission.progress / mission.target).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF333A4D), Color(0xFF222736)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(mission.title,
                    style: AppText.heading(size: 16, color: Colors.white)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('+${mission.reward}',
                    style: AppText.heading(size: 13, color: AppColors.gold)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 12,
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation(
                      mission.completed ? AppColors.green : AppColors.blueLight,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('${mission.progress}/${mission.target}',
                  style: AppText.body(size: 12, color: AppColors.textDim)),
            ],
          ),
          if (mission.completed) ...[
            const SizedBox(height: 12),
            GlossyButton(
              label: mission.claimed ? 'CLAIMED' : 'CLAIM',
              color: mission.claimed ? GlossyColor.dark : GlossyColor.green,
              height: 46,
              fontSize: 16,
              expand: true,
              onPressed: mission.claimed
                  ? null
                  : () => missions.claim(mission),
            ),
          ],
        ],
      ),
    );
  }
}
