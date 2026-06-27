import 'dart:io';

import 'package:flutter/material.dart';

import '../../screens/loading_screen.dart';
import '../core/net_probe.dart';
import '../core/pulse_service.dart';
import '../core/tracker_hub.dart';
import '../core/vault_store.dart';
import '../core/verdict_gateway.dart';
import '../model/launch_path.dart';
import 'offline_stage.dart';
import 'portal_stage.dart';
import 'pulse_optin_stage.dart';

// ---------------------------------------------------------------------------
// BOOT GATE — entry orchestrator. Decides between the web portal and the native
// tower game, then hands off. Doubles as the loading screen (the same artwork
// as the native loader, so the handoff into the game is seamless).
// ---------------------------------------------------------------------------

class BootGate extends StatefulWidget {
  const BootGate({
    super.key,
    required this.store,
    required this.probe,
    required this.tracker,
    required this.gateway,
    required this.pulse,
  });

  final VaultStore store;
  final NetProbe probe;
  final TrackerHub tracker;
  final VerdictGateway gateway;
  final PulseService pulse;

  @override
  State<BootGate> createState() => _BootGateState();
}

class _BootGateState extends State<BootGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bar;
  bool _moved = false;

  @override
  void initState() {
    super.initState();
    _bar = AnimationController(vsync: this, duration: const Duration(milliseconds: 500))
      ..value = 0.06; // видимый старт — никогда не будет нулевой ширины
    // Запускаем после первого фрейма — анимации гарантированно рисуются.
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  @override
  void dispose() {
    widget.pulse.onTokenRotated = null;
    _bar.dispose();
    super.dispose();
  }

  String get _locale => Platform.localeName.replaceAll('-', '_');

  /// Плавно анимирует бар до [target] за [ms] мс.
  /// Всегда проверяет [mounted] и пропускает вызов если контроллер уже задиспоузен.
  Future<void> _setBar(double target, {int ms = 350}) async {
    if (!mounted) return;
    await _bar.animateTo(
      target.clamp(0.06, 1.0),
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOut,
    );
  }

  Future<void> _run() async {
    widget.pulse.onTokenRotated = _onTokenRotated;

    // pulse.boot() (Firebase init) может занять 1–2с.
    // Запускаем параллельно с анимацией, чтобы бар двигался сразу.
    final bootFuture = widget.pulse.boot().catchError((_) {});

    // Первый скачок — сразу виден пользователю.
    await _setBar(0.18, ms: 300);

    final path = widget.store.path;

    if (path == LaunchPath.native) {
      // Уже решено — заполняем бар до конца и уходим в игру.
      await _setBar(1.0, ms: 650);
      await bootFuture;
      if (!mounted) return;
      await Future.delayed(const Duration(milliseconds: 300));
      await _toGame();
      return;
    }

    // Для unset / web — ждём готовности Firebase перед сетевыми вызовами.
    await _setBar(0.28, ms: 220);
    await bootFuture;

    switch (path) {
      case LaunchPath.unset:
        await _firstLaunch();
        break;
      case LaunchPath.web:
        await _returning();
        break;
      default:
        break;
    }
  }

  Future<void> _firstLaunch() async {
    // Проверка сети.
    await _setBar(0.40, ms: 300);
    if (!await widget.probe.isUp()) {
      _toOffline();
      return;
    }

    // Атрибуция AppsFlyer (до 30с, но с нашим ключом обычно <5с).
    await _setBar(0.52, ms: 250);
    await widget.tracker.start();
    await Future.wait([
      widget.tracker.awaitInstall(seconds: 30),
      widget.tracker.awaitDeepLink(seconds: 5),
    ]);

    // Запрос к gateway.
    await _setBar(0.76, ms: 300);
    final body = await widget.tracker
        .assembleBody(locale: _locale, pulseToken: widget.pulse.token);
    final verdict = await widget.gateway.ask(body);

    // Готово — заполняем до конца и навигируем.
    await _setBar(1.0, ms: 350);
    await Future.delayed(const Duration(milliseconds: 380));
    if (!mounted) return;

    if (verdict.ok && verdict.hasUrl) {
      await widget.store.setPath(LaunchPath.web);
      _toPortal(verdict.url!);
    } else {
      await widget.store.setPath(LaunchPath.native);
      await _toGame();
    }
  }

  Future<void> _returning() async {
    await _setBar(0.35, ms: 280);
    if (!await widget.probe.isUp()) {
      _toOffline();
      return;
    }

    final pulseUrl = await widget.store.takePulseUrl();
    if (pulseUrl != null) {
      await _setBar(1.0, ms: 400);
      await Future.delayed(const Duration(milliseconds: 300));
      _toPortal(pulseUrl);
      return;
    }

    await _setBar(0.50, ms: 250);
    final saved = await widget.store.readPortalUrl();

    await widget.tracker.start();
    await Future.wait([
      widget.tracker.awaitInstall(seconds: 10),
      widget.tracker.awaitDeepLink(seconds: 5),
    ]);

    await _setBar(0.76, ms: 300);
    final body = await widget.tracker
        .assembleBody(locale: _locale, pulseToken: widget.pulse.token);
    final verdict = await widget.gateway.ask(body);

    await _setBar(1.0, ms: 350);
    await Future.delayed(const Duration(milliseconds: 380));
    if (!mounted) return;

    if (verdict.ok && verdict.hasUrl) {
      _toPortal(verdict.url!);
    } else if (saved != null) {
      _toPortal(saved);
    } else {
      _toOffline();
    }
  }

  void _onTokenRotated(String token) async {
    final body =
        await widget.tracker.assembleBody(locale: _locale, pulseToken: token);
    widget.gateway.ask(body);
  }

  void _toPortal(String url) {
    if (_moved || !mounted) return;
    _moved = true;
    final next = widget.store.shouldPromptOptIn
        ? PulseOptInStage(
            store: widget.store,
            pulse: widget.pulse,
            probe: widget.probe,
            portalUrl: url,
          )
        : PortalStage(
            url: url,
            store: widget.store,
            pulse: widget.pulse,
            probe: widget.probe,
          );
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => next));
  }

  Future<void> _toGame() async {
    if (_moved || !mounted) return;
    _moved = true;
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => const LoadingScreen(),
    ));
  }

  void _toOffline() {
    if (_moved || !mounted) return;
    _moved = true;
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => OfflineStage(
        rebuild: (_) => BootGate(
          store: widget.store,
          probe: widget.probe,
          tracker: widget.tracker,
          gateway: widget.gateway,
          pulse: widget.pulse,
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final bg = landscape
        ? 'assets/ui/Horizontal_Loading_Screen.webp'
        : 'assets/ui/Vertical_Loading_Screen.webp';
    final barWidth =
        MediaQuery.of(context).size.width * (landscape ? 0.34 : 0.62);

    return Scaffold(
      backgroundColor: const Color(0xFF12243B),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(bg, fit: BoxFit.cover, gaplessPlayback: true,
              errorBuilder: (_, __, ___) {
            return const ColoredBox(color: Color(0xFF12243B));
          }),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.only(bottom: landscape ? 16 : 40),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Loading',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.6,
                        shadows: [
                          Shadow(
                            color: Colors.black,
                            offset: Offset(0, 1),
                            blurRadius: 6,
                          ),
                          Shadow(
                            color: Colors.black,
                            offset: Offset(0, 0),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 7),
                    SizedBox(
                      width: barWidth,
                      child: _BootBar(controller: _bar),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BootBar extends StatelessWidget {
  const _BootBar({required this.controller});
  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 20,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white38, width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: LayoutBuilder(
          builder: (_, constraints) {
            return AnimatedBuilder(
              animation: controller,
              builder: (_, __) {
                final w = constraints.maxWidth * controller.value;
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: w,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF36A0F0), Color(0xFFFFC23D)],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
