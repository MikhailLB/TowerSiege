import 'package:flutter/material.dart';

import '../app/app_theme.dart';

/// Dark, hazard-trimmed status bar pinned to the top of every screen. Shows a
/// leading icon button, the player's level badge and the coin balance in the
/// game's "FUN" currency — mirroring the reference chrome.
class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    required this.coins,
    this.level,
    this.leadingIcon = Icons.menu_rounded,
    this.onLeading,
    this.trailing,
  });

  final int coins;
  final int? level;
  final IconData leadingIcon;
  final VoidCallback? onLeading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.barDark, AppColors.barDark2],
        ),
        boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 8)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Row(
                children: [
                  _RoundIcon(icon: leadingIcon, onTap: onLeading),
                  if (level != null) ...[
                    const SizedBox(width: 10),
                    _LevelBadge(level: level!),
                  ],
                  const Spacer(),
                  _CoinPill(coins: coins),
                  if (trailing != null) ...[
                    const SizedBox(width: 10),
                    trailing!,
                  ],
                ],
              ),
            ),
          ),
          const HazardStripe(),
        ],
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.08),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, color: AppColors.text, size: 24),
        ),
      ),
    );
  }
}

class _LevelBadge extends StatelessWidget {
  const _LevelBadge({required this.level});
  final int level;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.blue,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.blueDark, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: AppColors.gold, size: 16),
          const SizedBox(width: 3),
          Text('Lv $level',
              style: AppText.heading(size: 14, color: Colors.white)),
        ],
      ),
    );
  }
}

class _CoinPill extends StatelessWidget {
  const _CoinPill({required this.coins});
  final int coins;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [AppColors.gold, Color(0xFFE0A11A)],
              ),
            ),
            alignment: Alignment.center,
            child: const Text('F',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF7A5300))),
          ),
          const SizedBox(width: 7),
          Text(
            _fmt(coins),
            style: AppText.number(size: 17, color: Colors.white),
          ),
          const SizedBox(width: 4),
          Text('FUN',
              style: AppText.body(size: 11, color: AppColors.textDim)),
        ],
      ),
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

/// The yellow/black diagonal hazard stripe used to trim the top bar and the
/// bottom control panel.
class HazardStripe extends StatelessWidget {
  const HazardStripe({super.key, this.height = 6});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: CustomPaint(painter: _StripePainter(), size: Size.infinite),
    );
  }
}

class _StripePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.hazard);
    final stripe = Paint()..color = const Color(0xFF222226);
    const w = 14.0;
    for (double x = -size.height; x < size.width + size.height; x += w * 2) {
      final path = Path()
        ..moveTo(x, 0)
        ..lineTo(x + w, 0)
        ..lineTo(x + w - size.height, size.height)
        ..lineTo(x - size.height, size.height)
        ..close();
      canvas.drawPath(path, stripe);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
