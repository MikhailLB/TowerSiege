# Tower Siege

A crane-stacking betting game built with Flutter (iOS-first, portrait). A crane
swings a building block left/right; tap **BUILD** to drop it. Land it inside the
difficulty's window and the floor counts, compounding your multiplier. **Cash
out** any time to bank `bet × multiplier`, or push higher and risk busting.

This repository contains the **white (game) layer** only — gameplay, screens,
audio, local progression. There is no gateway / attribution / remote layer.

## Core loop

- Choose a bet (ALL IN / stepper / x2) and a difficulty.
- BUILD drops the swinging block; a hit inside the window places a floor, a miss
  busts the round.
- Each floor compounds the multiplier; CASH OUT banks the current winnings.
- Higher difficulty = faster crane, narrower window, steeper multipliers.

## Meta systems

- **Daily bonus** — 7-day escalating login streak.
- **Daily missions** — rotating set of 3 (placements, climb, cashout streak,
  reach floor) with coin rewards.
- **Weekly leaderboard** — offline seasonal board (height / winnings / streak).
- **XP & levels** — earn XP per floor / cash out; levels grant coins and unlock
  skins.
- **Shop** — block skins and sky themes bought with `FUN` coins.

## Project layout (`lib/`)

```
app/      theme, asset paths, orientation
game/     game_config, difficulty, models, image_store, tower_engine, tower_painter
screens/  loading, main_menu, game, shop, settings, daily_bonus, missions,
          leaderboard, info_web
services/ storage_service, audio_service
state/    game_progress, leveling, daily_bonus, missions, leaderboard
widgets/  glossy_button, hazard_button, top_bar, bet_bar
```

The gameplay is rendered with a `Ticker`-driven `TowerEngine` (a `ChangeNotifier`
game loop) painted by `TowerPainter` (a `CustomPainter`) — no physics engine.

## Assets & audio

- Art lives in `assets/gameplay` and `assets/ui` (provided WebP) plus drawn
  effects rendered in code (dust, perfect sparks, coin burst, floating
  multipliers).
- Sound effects and the two looping music beds are generated procedurally by
  `tool/gen_sfx.py` (pure Python stdlib) into `assets/sfx`. Re-run with
  `python3 tool/gen_sfx.py`.

## Run

```
flutter pub get
flutter run            # device / simulator
flutter build ios --release
```

Legal pages required by the stores:
- Privacy Policy: https://towersiiege.com/privacy-policy.html
- Support: https://towersiiege.com/support.html
