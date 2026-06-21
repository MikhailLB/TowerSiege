import 'package:flutter/material.dart';

import '../app/app_assets.dart';
import '../app/app_theme.dart';

/// The gold/black hazard BUILD bar. Uses the *blank* plate artwork (no baked-in
/// lettering) stretched to fill any width, with the label drawn on top so the
/// text never distorts — even when the button spans the full screen width.
class HazardButton extends StatefulWidget {
  const HazardButton({
    super.key,
    required this.onPressed,
    this.label = 'BUILD',
    this.height = 64,
  });

  final VoidCallback? onPressed;
  final String label;
  final double height;

  @override
  State<HazardButton> createState() => _HazardButtonState();
}

class _HazardButtonState extends State<HazardButton> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onPressed == null || _down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onPressed == null;
    final fontSize = (widget.height * 0.42).clamp(18.0, 30.0);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _down ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 80),
        child: Opacity(
          opacity: disabled ? 0.55 : 1,
          child: Container(
            height: widget.height,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: _down ? 0.25 : 0.4),
                  blurRadius: _down ? 4 : 10,
                  offset: Offset(0, _down ? 2 : 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Blank plate fills the whole button (stretching the texture
                  // is fine — there is no text in the artwork to distort).
                  Image.asset(AppAssets.buttonBlank, fit: BoxFit.fill),
                  Center(
                    child: Text(
                      widget.label,
                      style: AppText.heading(size: fontSize, color: Colors.white)
                          .copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.5,
                        shadows: const [
                          Shadow(
                              color: Color(0xCC4A3300),
                              offset: Offset(0, 2),
                              blurRadius: 2),
                          Shadow(color: Color(0x66000000), blurRadius: 4),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
