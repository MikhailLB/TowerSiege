import 'package:flutter/material.dart';

import '../config/vault_config.dart';
import '../core/net_probe.dart';
import '../core/pulse_service.dart';
import '../core/vault_store.dart';
import 'portal_stage.dart';
import 'relay_button.dart';

// ---------------------------------------------------------------------------
// PULSE OPT-IN STAGE — one-time push promo shown before the portal opens.
// Accept -> system dialog; Skip -> defer for the cooldown window. Either way
// the user continues into the portal.
// ---------------------------------------------------------------------------

class PulseOptInStage extends StatelessWidget {
  const PulseOptInStage({
    super.key,
    required this.store,
    required this.pulse,
    required this.probe,
    required this.portalUrl,
  });

  final VaultStore store;
  final PulseService pulse;
  final NetProbe probe;
  final String portalUrl;

  Future<void> _accept(BuildContext context) async {
    final granted = await pulse.requestOptIn();
    if (!granted) {
      await store.deferOptIn(VaultConfig.optInCooldownSeconds);
    }
    if (!context.mounted) return;
    _forward(context);
  }

  Future<void> _skip(BuildContext context) async {
    await store.deferOptIn(VaultConfig.optInCooldownSeconds);
    if (!context.mounted) return;
    _forward(context);
  }

  void _forward(BuildContext context) {
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => PortalStage(
        url: portalUrl,
        store: store,
        pulse: pulse,
        probe: probe,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final bg = landscape
        ? 'assets/ui/Horizontal_Notifications_Screen.webp'
        : 'assets/ui/Vertical_Notifications_Screen.webp';

    final block = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RivetButton(
          label: 'Accept',
          dense: landscape,
          onPressed: () => _accept(context),
        ),
        SizedBox(height: landscape ? 6 : 14),
        GhostButton(
          label: 'Skip',
          dense: landscape,
          onPressed: () => _skip(context),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(bg, fit: BoxFit.cover, gaplessPlayback: true,
              errorBuilder: (_, __, ___) {
            return const ColoredBox(color: Color(0xFF12243B));
          }),
          // left:0 / right:0 + Center + SizedBox — гарантирует точный центр
          // без смещения от SafeArea в ландшафте (notch-padding асимметричен).
          Positioned(
            left: 0,
            right: 0,
            bottom: size.height * (landscape ? 0.07 : 0.08),
            child: Center(
              child: SizedBox(
                width: landscape ? size.width * 0.34 : size.width * 0.80,
                child: block,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
