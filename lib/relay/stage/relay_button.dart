import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// Buttons for the gray-flow stages. Deliberately a different visual language
// from sibling projects: a chunky beveled "rivet" plate with a top sheen and a
// pressed-in shadow, rather than a rounded gold pill.
// ---------------------------------------------------------------------------

const _plateTop = Color(0xFF36A0F0);
const _plateBottom = Color(0xFF1C5FB8);
const _plateEdge = Color(0xFF103E80);
const _accent = Color(0xFFFFC23D);

class RivetButton extends StatefulWidget {
  const RivetButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.dense = false,
    this.busy = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool dense;
  final bool busy;

  @override
  State<RivetButton> createState() => _RivetButtonState();
}

class _RivetButtonState extends State<RivetButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final vPad = widget.dense ? 12.0 : 17.0;
    return GestureDetector(
      onTapDown: widget.busy ? null : (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: widget.busy
          ? null
          : (_) {
              setState(() => _down = false);
              widget.onPressed();
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 70),
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: vPad),
        transform: Matrix4.translationValues(0, _down ? 2 : 0, 0),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_plateTop, _plateBottom],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _plateEdge, width: 2),
          boxShadow: _down
              ? const []
              : [
                  BoxShadow(
                    color: _plateEdge.withValues(alpha: 0.55),
                    offset: const Offset(0, 4),
                    blurRadius: 0,
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    offset: const Offset(0, 7),
                    blurRadius: 10,
                  ),
                ],
        ),
        child: Center(
          child: widget.busy
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.6,
                    valueColor: AlwaysStoppedAnimation<Color>(_accent),
                  ),
                )
              : Text(
                  widget.label,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: widget.dense ? 16 : 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    shadows: const [
                      Shadow(
                        color: Color(0xFF0C2A55),
                        offset: Offset(0, 2),
                        blurRadius: 1,
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class GhostButton extends StatefulWidget {
  const GhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.dense = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool dense;

  @override
  State<GhostButton> createState() => _GhostButtonState();
}

class _GhostButtonState extends State<GhostButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onPressed();
      },
      child: AnimatedOpacity(
        opacity: _down ? 0.55 : 0.92,
        duration: const Duration(milliseconds: 70),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: widget.dense ? 6 : 10),
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: widget.dense ? 15 : 17,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              decoration: TextDecoration.underline,
              decorationColor: _accent,
              decorationThickness: 2,
              shadows: const [
                Shadow(color: Colors.black54, offset: Offset(0, 2), blurRadius: 5),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
