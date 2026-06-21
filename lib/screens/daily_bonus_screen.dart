import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../main.dart';
import '../state/daily_bonus.dart';
import '../widgets/glossy_button.dart';

/// Daily login reward dialog: a 7-day escalating streak with the next claimable
/// day highlighted.
class DailyBonusDialog extends StatefulWidget {
  const DailyBonusDialog({super.key});

  @override
  State<DailyBonusDialog> createState() => _DailyBonusDialogState();
}

class _DailyBonusDialogState extends State<DailyBonusDialog> {
  int? _claimed;

  Future<void> _claim() async {
    final reward = await dailyBonus.claim();
    if (reward > 0 && mounted) setState(() => _claimed = reward);
  }

  @override
  Widget build(BuildContext context) {
    final canClaim = dailyBonus.canClaim;
    final nextIndex = dailyBonus.nextDayIndex;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2A2E40), Color(0xFF1A1C28)],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.gold, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('DAILY BONUS', style: AppText.display(size: 26)),
            const SizedBox(height: 4),
            Text(
              'Day streak: ${dailyBonus.streak}',
              style: AppText.body(size: 13, color: AppColors.textDim),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: List.generate(DailyBonus.rewards.length, (i) {
                final reward = DailyBonus.rewards[i];
                final isNext = canClaim && i == nextIndex;
                return _DayChip(
                  day: i + 1,
                  reward: reward,
                  highlight: isNext,
                  claimed: i < nextIndex,
                );
              }),
            ),
            const SizedBox(height: 18),
            if (_claimed != null)
              Text('+$_claimed FUN collected!',
                  style: AppText.heading(size: 16, color: AppColors.gold))
            else if (canClaim)
              GlossyButton(
                label: 'CLAIM +${dailyBonus.nextReward}',
                color: GlossyColor.gold,
                height: 58,
                fontSize: 19,
                expand: true,
                onPressed: _claim,
              )
            else
              Text('Come back tomorrow!',
                  style: AppText.body(size: 14, color: AppColors.textDim)),
            const SizedBox(height: 10),
            GlossyButton(
              label: 'CLOSE',
              color: GlossyColor.dark,
              height: 48,
              fontSize: 16,
              expand: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.day,
    required this.reward,
    required this.highlight,
    required this.claimed,
  });

  final int day;
  final int reward;
  final bool highlight;
  final bool claimed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: highlight
            ? AppColors.gold.withValues(alpha: 0.22)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlight
              ? AppColors.gold
              : (claimed ? AppColors.green : Colors.white24),
          width: highlight ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          Text('Day $day',
              style: AppText.body(size: 11, color: AppColors.textDim)),
          const SizedBox(height: 4),
          Icon(
            claimed ? Icons.check_circle_rounded : Icons.monetization_on_rounded,
            color: claimed ? AppColors.green : AppColors.gold,
            size: 22,
          ),
          const SizedBox(height: 2),
          Text('$reward', style: AppText.heading(size: 14)),
        ],
      ),
    );
  }
}
