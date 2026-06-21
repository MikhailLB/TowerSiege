import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../app/app_orientation.dart';
import '../app/app_theme.dart';
import '../game/difficulty.dart';
import '../game/game_config.dart';
import '../game/image_store.dart';
import '../game/tower_engine.dart';
import '../game/tower_models.dart';
import '../game/tower_painter.dart';
import '../main.dart';
import '../services/audio_service.dart';
import '../state/game_progress.dart';
import '../widgets/bet_bar.dart';
import '../widgets/glossy_button.dart';
import '../widgets/hazard_button.dart';
import '../widgets/top_bar.dart';

/// The playable round screen: a custom-painted crane/tower playfield with the
/// betting HUD, BUILD / CASH OUT controls, live multiplier results and the
/// win / bust overlays.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  TowerEngine? _engine;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  bool _ready = false;

  int _bet = 100;
  int _rotIndex = 0;

  String? _toast;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    lockPortrait();
    _bet = progress.lastBet.clamp(GameConfig.minBet, GameConfig.maxBet);
    // Don't carry a stake larger than the current balance into the bet bar.
    if (progress.coins >= GameConfig.minBet && _bet > progress.coins) {
      _bet = progress.coins;
    }
    _ticker = createTicker(_onTick);
    _boot();
    AudioService.music(Bgm.game);
  }

  Future<void> _boot() async {
    await ImageStore.instance.load();
    if (!mounted) return;
    final engine = TowerEngine(
      images: ImageStore.instance,
      skinPicker: _pickSkin,
      spec: DifficultySpec.of(progress.difficulty),
    );
    engine.onFloorPlaced = _onFloorPlaced;
    engine.onBust = _onBust;
    engine.onCashout = _onCashout;
    _engine = engine;
    _ready = true;
    _ticker.start();
    setState(() {});
  }

  void _onTick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 0.0
        : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    _engine?.tick(dt);
  }

  int _pickSkin() {
    final owned = progress.ownedSkins;
    final sel = progress.selectedSkin;
    if (owned.isEmpty) return 1;
    if (sel != 0 && owned.contains(sel)) return sel;
    final s = owned[_rotIndex % owned.length];
    _rotIndex++;
    return s;
  }

  // --- engine callbacks -----------------------------------------------------
  Future<void> _onFloorPlaced(int floor) async {
    missions.onFloorPlaced();
    missions.onRoundReachedFloor(floor);
    final res = await progress.addXp(GameConfig.xpPerFloor);
    if (res.leveledUp) _showLevelUp(res);
  }

  Future<void> _onBust(int floor) async {
    missions.onRoundLost();
    await progress.recordRound(payout: 0, height: floor, streak: floor);
    await leaderboard.recordRound(height: floor, winnings: 0, streak: floor);
  }

  Future<void> _onCashout(int floor, int payout) async {
    missions.onCashout();
    await progress.addCoins(payout);
    final res = await progress.addXp(GameConfig.xpPerCashout);
    await progress.recordRound(payout: payout, height: floor, streak: floor);
    await leaderboard.recordRound(
        height: floor, winnings: payout, streak: floor);
    if (res.leveledUp) _showLevelUp(res);
  }

  void _showLevelUp(LevelUpResult res) {
    AudioService.sfx(Sfx.levelUp);
    final skins = res.unlockedSkins.isEmpty
        ? ''
        : '  •  New skin unlocked!';
    _showToast('LEVEL ${res.newLevel}!  +${res.coinReward} FUN$skins');
  }

  void _showToast(String text) {
    _toastTimer?.cancel();
    setState(() => _toast = text);
    _toastTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  // --- actions --------------------------------------------------------------
  void _onBuild() {
    final engine = _engine;
    if (engine == null) return;
    final status = engine.hud.value.status;
    if (status == RoundStatus.idle) {
      if (progress.coins < _bet) {
        _showToast('Not enough FUN — claim your daily bonus!');
        AudioService.sfx(Sfx.fail);
        return;
      }
      AudioService.sfx(Sfx.click);
      progress.spendCoins(_bet);
      progress.setLastBet(_bet);
      engine.startRound(_bet);
    } else if (status == RoundStatus.swinging) {
      engine.build();
    }
  }

  void _onCashOut() {
    _engine?.cashOut();
  }

  void _playAgain() {
    AudioService.sfx(Sfx.click);
    _engine?.reset();
  }

  void _setDifficulty(Difficulty d) {
    AudioService.sfx(Sfx.click);
    progress.setDifficulty(d);
    _engine?.setSpec(DifficultySpec.of(d));
  }

  Future<void> _exit() async {
    AudioService.sfx(Sfx.click);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _ticker.dispose();
    _engine?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final engine = _engine;
    return Scaffold(
      backgroundColor: AppColors.sky,
      body: DecoratedBox(
        // Guarantees a sky background everywhere — never a bare grey/dark
        // canvas, even before textures load or during transitions.
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.skyTop, AppColors.skyBottom],
          ),
        ),
        child: !_ready || engine == null
          ? const _Booting()
          : _GameBody(
              engine: engine,
              bet: _bet,
              onBetChanged: (v) => setState(() => _bet = v),
              onBuild: _onBuild,
              onCashOut: _onCashOut,
              onPlayAgain: _playAgain,
              onSetDifficulty: _setDifficulty,
              onExit: _exit,
              toast: _toast,
            ),
      ),
    );
  }
}

class _Booting extends StatelessWidget {
  const _Booting();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.sky,
      alignment: Alignment.center,
      child: const CircularProgressIndicator(color: Colors.white),
    );
  }
}

class _GameBody extends StatelessWidget {
  const _GameBody({
    required this.engine,
    required this.bet,
    required this.onBetChanged,
    required this.onBuild,
    required this.onCashOut,
    required this.onPlayAgain,
    required this.onSetDifficulty,
    required this.onExit,
    required this.toast,
  });

  final TowerEngine engine;
  final int bet;
  final ValueChanged<int> onBetChanged;
  final VoidCallback onBuild;
  final VoidCallback onCashOut;
  final VoidCallback onPlayAgain;
  final ValueChanged<Difficulty> onSetDifficulty;
  final VoidCallback onExit;
  final String? toast;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) {
        final theme = _themeColors();
        return Stack(
          fit: StackFit.expand,
          children: [
            // Playfield. The sky gradient lives on a DecoratedBox so the
            // background is correct even on the first frame before the painter
            // has drawn (or if textures are still warming up).
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (engine.hud.value.status == RoundStatus.swinging) {
                    onBuild();
                  }
                },
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [theme.$1, theme.$2],
                    ),
                  ),
                  child: SizedBox.expand(
                    child: CustomPaint(
                      painter: TowerPainter(
                        engine: engine,
                        skyTop: theme.$1,
                        skyBottom: theme.$2,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Top chrome
            Align(
              alignment: Alignment.topCenter,
              child: TopBar(
                coins: progress.coins,
                level: progress.level,
                leadingIcon: Icons.arrow_back_rounded,
                onLeading: onExit,
              ),
            ),

            // Big headline multiplier — pops in when a floor lands (or x0 on a
            // bust) and fades away on its own.
            Align(
              alignment: const Alignment(0, -0.46),
              child: _Headline(hud: engine.hud),
            ),

            // Results panel (right side)
            ValueListenableBuilder<HudData>(
              valueListenable: engine.hud,
              builder: (context, hud, _) {
                if (hud.history.isEmpty) return const SizedBox.shrink();
                return Align(
                  alignment: const Alignment(0.96, -0.05),
                  child: _ResultsPanel(history: hud.history),
                );
              },
            ),

            // Bottom controls
            ValueListenableBuilder<HudData>(
              valueListenable: engine.hud,
              builder: (context, hud, _) => Align(
                alignment: Alignment.bottomCenter,
                child: _BottomControls(
                  hud: hud,
                  bet: bet,
                  coins: progress.coins,
                  difficulty: progress.difficulty,
                  onBetChanged: onBetChanged,
                  onBuild: onBuild,
                  onCashOut: onCashOut,
                  onSetDifficulty: onSetDifficulty,
                ),
              ),
            ),

            // Round-over overlay (after a short delay so the headline shows).
            ValueListenableBuilder<HudData>(
              valueListenable: engine.hud,
              builder: (context, hud, _) {
                if (!hud.resultReady) return const SizedBox.shrink();
                if (hud.status == RoundStatus.cashedOut) {
                  return _RoundOverlay(
                    won: true,
                    floor: hud.floor,
                    multiplier: hud.multiplier,
                    amount: hud.potentialWin,
                    onPlayAgain: onPlayAgain,
                    onExit: onExit,
                  );
                }
                if (hud.status == RoundStatus.busted) {
                  return _RoundOverlay(
                    won: false,
                    floor: hud.floor,
                    multiplier: hud.multiplier,
                    amount: hud.bet,
                    onPlayAgain: onPlayAgain,
                    onExit: onExit,
                  );
                }
                return const SizedBox.shrink();
              },
            ),

            // Toast
            if (toast != null)
              Align(
                alignment: const Alignment(0, -0.55),
                child: _Toast(text: toast!),
              ),
          ],
        );
      },
    );
  }

  (Color, Color) _themeColors() {
    final t = TowerTheme.byId(progress.selectedTheme);
    return (t.skyTop, t.skyBottom);
  }
}

class _BottomControls extends StatelessWidget {
  const _BottomControls({
    required this.hud,
    required this.bet,
    required this.coins,
    required this.difficulty,
    required this.onBetChanged,
    required this.onBuild,
    required this.onCashOut,
    required this.onSetDifficulty,
  });

  final HudData hud;
  final int bet;
  final int coins;
  final Difficulty difficulty;
  final ValueChanged<int> onBetChanged;
  final VoidCallback onBuild;
  final VoidCallback onCashOut;
  final ValueChanged<Difficulty> onSetDifficulty;

  @override
  Widget build(BuildContext context) {
    final idle = hud.status == RoundStatus.idle;
    final dropping = hud.status == RoundStatus.dropping;
    final over = hud.status == RoundStatus.busted ||
        hud.status == RoundStatus.cashedOut;
    if (over) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const HazardStripe(),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.barDark, AppColors.barDark2],
            ),
            boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 10)],
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (idle) ...[
                  _DifficultyRow(
                    selected: difficulty,
                    onSelect: onSetDifficulty,
                  ),
                  const SizedBox(height: 10),
                  BetBar(
                    bet: bet,
                    maxBet: coins,
                    onChanged: onBetChanged,
                    onTap: () => AudioService.sfx(Sfx.click),
                  ),
                  const SizedBox(height: 10),
                  HazardButton(
                    height: 70,
                    onPressed: dropping ? null : onBuild,
                  ),
                ] else ...[
              // In-round: floor/multiplier strip + CASH OUT + BUILD.
              _FloorStrip(hud: hud),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: GlossyButton(
                      label: 'CASH OUT',
                      subLabel: '${_fmt(hud.potentialWin)} FUN',
                      color: GlossyColor.green,
                      height: 62,
                      fontSize: 20,
                      onPressed: hud.canCashout ? onCashOut : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: HazardButton(
                      height: 62,
                      onPressed: dropping ? null : onBuild,
                    ),
                  ),
                ],
              ),
                ],
                const SizedBox(height: 4),
              ],
            ),
          ),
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

class _DifficultyRow extends StatelessWidget {
  const _DifficultyRow({required this.selected, required this.onSelect});
  final Difficulty selected;
  final ValueChanged<Difficulty> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: Difficulty.values.map((d) {
        final spec = DifficultySpec.of(d);
        final sel = d == selected;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: GestureDetector(
            onTap: () => onSelect(d),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: sel ? spec.color : AppColors.panel,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: sel ? Colors.white : Colors.white24,
                  width: sel ? 2 : 1,
                ),
              ),
              child: Text(
                spec.label,
                style: AppText.heading(
                  size: 13,
                  color: sel ? Colors.white : AppColors.textDim,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _FloorStrip extends StatelessWidget {
  const _FloorStrip({required this.hud});
  final HudData hud;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.apartment_rounded, color: AppColors.gold, size: 18),
          const SizedBox(width: 6),
          Text('Floor ${hud.floor}',
              style: AppText.heading(size: 15, color: Colors.white)),
          const SizedBox(width: 14),
          Text('x${hud.multiplier.toStringAsFixed(2)}',
              style: AppText.number(size: 18, color: AppColors.gold)),
        ],
      ),
    );
  }
}

class _ResultsPanel extends StatelessWidget {
  const _ResultsPanel({required this.history});
  final List<double> history;

  @override
  Widget build(BuildContext context) {
    final shown = history.take(6).toList();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.panel.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Results',
              style: AppText.body(size: 11, color: AppColors.textDim)),
          const SizedBox(height: 5),
          ...shown.map((m) {
            final good = m >= 1.0;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: (good ? AppColors.green : AppColors.danger)
                      .withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: (good ? AppColors.green : AppColors.danger)
                        .withValues(alpha: 0.5),
                  ),
                ),
                child: Text('x${m.toStringAsFixed(2)}',
                    style: AppText.number(size: 13, color: Colors.white)),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _RoundOverlay extends StatelessWidget {
  const _RoundOverlay({
    required this.won,
    required this.floor,
    required this.multiplier,
    required this.amount,
    required this.onPlayAgain,
    required this.onExit,
  });

  final bool won;
  final int floor;
  final double multiplier;
  final int amount;
  final VoidCallback onPlayAgain;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.6),
      alignment: Alignment.center,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 36),
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 26),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2A2E40), Color(0xFF1A1C28)],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
              color: won ? AppColors.green : AppColors.danger, width: 2.5),
          boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 30)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              won ? Icons.emoji_events_rounded : Icons.heart_broken_rounded,
              color: won ? AppColors.gold : AppColors.danger,
              size: 56,
            ),
            const SizedBox(height: 8),
            Text(won ? 'CASHED OUT!' : 'BUSTED',
                style: AppText.display(size: 30)),
            const SizedBox(height: 6),
            Text(
              won
                  ? 'Floor $floor  •  x${multiplier.toStringAsFixed(2)}'
                  : 'You reached floor $floor',
              style: AppText.body(size: 15, color: AppColors.textDim),
            ),
            const SizedBox(height: 14),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: (won ? AppColors.green : AppColors.danger)
                    .withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                won ? '+${_fmt(amount)} FUN' : '-${_fmt(amount)} FUN',
                style: AppText.number(
                    size: 26, color: won ? AppColors.gold : Colors.white),
              ),
            ),
            const SizedBox(height: 18),
            GlossyButton(
              label: 'PLAY AGAIN',
              color: GlossyColor.blue,
              height: 60,
              fontSize: 20,
              expand: true,
              onPressed: onPlayAgain,
            ),
            const SizedBox(height: 10),
            GlossyButton(
              label: 'HOME',
              color: GlossyColor.dark,
              height: 52,
              fontSize: 17,
              expand: true,
              onPressed: onExit,
            ),
          ],
        ),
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

/// Transient big multiplier headline. Pops in with an elastic scale when a
/// floor is placed (gold `x1.29`) or on a bust (red `x0`), then fades out.
class _Headline extends StatefulWidget {
  const _Headline({required this.hud});

  final ValueListenable<HudData> hud;

  @override
  State<_Headline> createState() => _HeadlineState();
}

class _HeadlineState extends State<_Headline>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  int _lastFloor = 0;
  RoundStatus _lastStatus = RoundStatus.idle;
  String _text = '';
  Color _color = AppColors.gold;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1300));
    widget.hud.addListener(_onHud);
  }

  void _onHud() {
    final h = widget.hud.value;
    if (h.status == RoundStatus.idle) {
      _lastFloor = 0;
    } else if (h.status == RoundStatus.busted &&
        _lastStatus != RoundStatus.busted) {
      _trigger('x0', AppColors.danger);
    } else if ((h.status == RoundStatus.swinging ||
            h.status == RoundStatus.dropping) &&
        h.floor != _lastFloor &&
        h.floor >= 1) {
      _lastFloor = h.floor;
      _trigger('x${h.lastFloorMult.toStringAsFixed(2)}', AppColors.gold);
    }
    _lastStatus = h.status;
  }

  void _trigger(String text, Color color) {
    _text = text;
    _color = color;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    widget.hud.removeListener(_onHud);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        if (t == 0 || t >= 1) return const SizedBox.shrink();
        // Scale: elastic pop over the first third.
        final inT = (t / 0.32).clamp(0.0, 1.0);
        final scale = Curves.elasticOut.transform(inT) * 0.5 + 0.5;
        // Opacity: hold, then fade over the last third.
        final opacity = t < 0.68 ? 1.0 : (1 - (t - 0.68) / 0.32).clamp(0.0, 1.0);
        return Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: scale,
            child: Text(
              _text,
              style: AppText.display(size: 76, color: _color).copyWith(
                shadows: const [
                  Shadow(color: Colors.black, offset: Offset(0, 3), blurRadius: 2),
                  Shadow(color: Colors.black54, offset: Offset(0, 5), blurRadius: 12),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Toast extends StatelessWidget {
  const _Toast({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 30),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.gold, Color(0xFFE0A11A)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 16)],
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppText.heading(size: 15, color: const Color(0xFF5A3E00)),
      ),
    );
  }
}
