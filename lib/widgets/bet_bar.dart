import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../game/game_config.dart';
import 'glossy_button.dart';

/// Bottom bet controls shown before a round: ALL IN, a +/- stepper showing the
/// current stake, and a x2 quick-double — exactly the layout from the
/// reference's first screen.
class BetBar extends StatelessWidget {
  const BetBar({
    super.key,
    required this.bet,
    required this.maxBet,
    required this.onChanged,
    required this.onTap,
  });

  final int bet;
  final int maxBet;
  final ValueChanged<int> onChanged;

  /// Generic click feedback hook.
  final VoidCallback onTap;

  int get _step {
    if (bet < 100) return 10;
    if (bet < 1000) return 50;
    if (bet < 10000) return 250;
    return 1000;
  }

  int _clamp(int v) => v.clamp(GameConfig.minBet, maxBet < GameConfig.minBet
      ? GameConfig.minBet
      : maxBet);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GlossyButton(
          label: 'ALL IN',
          fontSize: 16,
          height: 54,
          width: 92,
          onPressed: maxBet >= GameConfig.minBet
              ? () {
                  onTap();
                  onChanged(_clamp(maxBet));
                }
              : null,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 54,
            decoration: BoxDecoration(
              color: AppColors.panel,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
            ),
            child: Row(
              children: [
                _StepIcon(
                  icon: Icons.remove_rounded,
                  onTap: () {
                    onTap();
                    onChanged(_clamp(bet - _step));
                  },
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _fmt(bet),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.number(size: 22, color: Colors.white),
                      ),
                      Text('BET',
                          style:
                              AppText.body(size: 10, color: AppColors.textDim)),
                    ],
                  ),
                ),
                _StepIcon(
                  icon: Icons.add_rounded,
                  onTap: () {
                    onTap();
                    onChanged(_clamp(bet + _step));
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        GlossyButton(
          label: 'x2',
          fontSize: 18,
          height: 54,
          width: 70,
          onPressed: () {
            onTap();
            onChanged(_clamp(bet * 2));
          },
        ),
      ],
    );
  }

  static String _fmt(int v) {
    final s = v.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

class _StepIcon extends StatelessWidget {
  const _StepIcon({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.1),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 46,
          height: 46,
          child: Icon(icon, color: Colors.white, size: 26),
        ),
      ),
    );
  }
}
