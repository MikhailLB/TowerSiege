import 'package:flutter/material.dart';

import '../app/app_theme.dart';

enum GlossyColor { blue, green, red, gold, dark }

/// Glossy, candy-style action button used across menus and the HUD. Painted
/// with a vertical gradient, a dark border and a top sheen for a 3D pop. Matches
/// the blue ALL IN / x2 / CASHOUT buttons in the reference.
class GlossyButton extends StatefulWidget {
  const GlossyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.subLabel,
    this.color = GlossyColor.blue,
    this.width,
    this.height = 58,
    this.fontSize = 20,
    this.expand = false,
  });

  final String label;
  final String? subLabel;
  final IconData? icon;
  final VoidCallback? onPressed;
  final GlossyColor color;
  final double? width;
  final double height;
  final double fontSize;
  final bool expand;

  @override
  State<GlossyButton> createState() => _GlossyButtonState();
}

class _GlossyButtonState extends State<GlossyButton> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onPressed == null || _down == v) return;
    setState(() => _down = v);
  }

  _Palette get _palette {
    switch (widget.color) {
      case GlossyColor.blue:
        return const _Palette(Color(0xFF63A8F5), Color(0xFF1F66C9),
            Color(0xFF12407F));
      case GlossyColor.green:
        return const _Palette(Color(0xFF6BD089), Color(0xFF2E9A4F),
            Color(0xFF1C5E31));
      case GlossyColor.red:
        return const _Palette(Color(0xFFF08568), Color(0xFFD0432B),
            Color(0xFF822316));
      case GlossyColor.gold:
        return const _Palette(Color(0xFFFFD66B), Color(0xFFF1A81C),
            Color(0xFF9A6708));
      case GlossyColor.dark:
        return const _Palette(Color(0xFF4A4D5C), Color(0xFF2B2D38),
            Color(0xFF15161D));
    }
  }

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onPressed == null;
    final p = _palette;
    final radius = widget.height * 0.3;

    Widget child = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _down ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 80),
        child: Opacity(
          opacity: disabled ? 0.5 : 1,
          child: Container(
            width: widget.expand ? null : widget.width,
            height: widget.height,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [p.top, p.bottom],
              ),
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: p.border, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: _down ? 0.25 : 0.4),
                  blurRadius: _down ? 4 : 10,
                  offset: Offset(0, _down ? 2 : 5),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: 3,
                  left: 8,
                  right: 8,
                  height: widget.height * 0.4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(radius * 0.8),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.55),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, color: Colors.white, size: widget.fontSize + 4),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.heading(
                              size: widget.fontSize,
                              color: Colors.white,
                            ).copyWith(shadows: [
                              Shadow(color: p.border, offset: const Offset(0, 1.5)),
                            ]),
                          ),
                          if (widget.subLabel != null)
                            Text(
                              widget.subLabel!,
                              style: AppText.body(
                                size: widget.fontSize * 0.62,
                                color: Colors.white.withValues(alpha: 0.92),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return widget.expand ? SizedBox(width: double.infinity, child: child) : child;
  }
}

class _Palette {
  const _Palette(this.top, this.bottom, this.border);
  final Color top;
  final Color bottom;
  final Color border;
}
