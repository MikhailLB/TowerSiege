import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../main.dart';
import '../services/audio_service.dart';
import '../state/leaderboard.dart';
import '../widgets/top_bar.dart';

/// Weekly (offline) leaderboard with three competitive metrics: tower height,
/// total winnings and best no-miss streak. Resets every Monday.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  LeaderboardMetric _metric = LeaderboardMetric.height;

  String _label(LeaderboardMetric m) {
    switch (m) {
      case LeaderboardMetric.height:
        return 'Height';
      case LeaderboardMetric.winnings:
        return 'Winnings';
      case LeaderboardMetric.streak:
        return 'Streak';
    }
  }

  String _value(LeaderboardMetric m, int v) {
    switch (m) {
      case LeaderboardMetric.height:
        return '$v fl';
      case LeaderboardMetric.winnings:
        return '$v';
      case LeaderboardMetric.streak:
        return '$v';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.skyBottom,
      body: AnimatedBuilder(
        animation: Listenable.merge([leaderboard, progress]),
        builder: (context, _) {
          final entries = leaderboard.ranking(_metric);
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
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
                child: Row(
                  children: [
                    Text('WEEKLY RANKS', style: AppText.display(size: 24)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.panel,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${leaderboard.daysLeftInSeason}d left',
                        style:
                            AppText.body(size: 12, color: AppColors.textDim),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: LeaderboardMetric.values.map((m) {
                    final sel = m == _metric;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: GestureDetector(
                          onTap: () {
                            AudioService.sfx(Sfx.click);
                            setState(() => _metric = m);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: sel ? AppColors.blue : AppColors.panel,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: sel ? Colors.white : Colors.white24,
                              ),
                            ),
                            child: Text(_label(m),
                                style: AppText.heading(
                                    size: 14, color: Colors.white)),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                  itemCount: entries.length,
                  itemBuilder: (context, i) {
                    final e = entries[i];
                    return _RankRow(
                      rank: i + 1,
                      entry: e,
                      valueText: _value(_metric, e.value),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.rank,
    required this.entry,
    required this.valueText,
  });

  final int rank;
  final LeaderboardEntry entry;
  final String valueText;

  Color get _medal {
    switch (rank) {
      case 1:
        return AppColors.gold;
      case 2:
        return const Color(0xFFC0C7D0);
      case 3:
        return const Color(0xFFCD7F32);
      default:
        return Colors.white24;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: entry.isPlayer
            ? AppColors.blue.withValues(alpha: 0.3)
            : AppColors.panel.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: entry.isPlayer ? AppColors.blueLight : Colors.white12,
          width: entry.isPlayer ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _medal.withValues(alpha: rank <= 3 ? 1 : 0.3),
              shape: BoxShape.circle,
            ),
            child: Text('$rank',
                style: AppText.heading(
                    size: 13,
                    color: rank <= 3 ? const Color(0xFF2A2233) : Colors.white)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              entry.name,
              style: AppText.heading(
                size: 15,
                color: entry.isPlayer ? AppColors.gold : Colors.white,
              ),
            ),
          ),
          Text(valueText, style: AppText.number(size: 15, color: Colors.white)),
        ],
      ),
    );
  }
}
