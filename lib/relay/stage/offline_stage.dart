import 'package:flutter/material.dart';

import 'relay_button.dart';

// ---------------------------------------------------------------------------
// OFFLINE STAGE — shown when there is no usable connection. Full-bleed custom
// artwork with a single Retry plate. [rebuild] returns the screen to retry
// into (BootGate or PortalStage), so this widget stays connection-agnostic.
// ---------------------------------------------------------------------------

class OfflineStage extends StatefulWidget {
  const OfflineStage({super.key, required this.rebuild});

  final WidgetBuilder rebuild;

  @override
  State<OfflineStage> createState() => _OfflineStageState();
}

class _OfflineStageState extends State<OfflineStage> {
  bool _retrying = false;

  Future<void> _retry() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    await Future.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: widget.rebuild),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final bg = landscape
        ? 'assets/ui/Horizontal_Nowifi_Screen.webp'
        : 'assets/ui/Vertical_Nowifi_Screen.webp';

    return Scaffold(
      backgroundColor: const Color(0xFF12243B),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(bg,
              fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, __, ___) {
            return const ColoredBox(color: Color(0xFF12243B));
          }),
          // left:0 / right:0 + Center + SizedBox — точный горизонтальный центр
          // без смещения от SafeArea в ландшафте.
          Positioned(
            left: 0,
            right: 0,
            bottom: size.height * (landscape ? 0.08 : 0.10),
            child: Center(
              child: SizedBox(
                width: landscape ? size.width * 0.42 : size.width * 0.76,
                child: RivetButton(
                  label: _retrying ? 'Reconnecting' : 'Retry',
                  busy: _retrying,
                  dense: landscape,
                  onPressed: _retry,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
