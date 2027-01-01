# Project architecture

```
touch ─> BoardInput ─> MatchScreen ─> MatchState ─> RulesEngine
                          │   ▲            │            (only judge of legality)
                          │   └─ settled ──┤
                          ├─> BoardView (pieces, overlay, effects, badges)
                          ├─> MatchHud, Modals
                          └─> MatchStorage            Settings, Audio: autoloads
```

| Folder | Responsibility | May use |
|---|---|---|
| `scripts/rules` | `Chess` vocabulary, `BoardState` (data, FEN), `ChessMove`, `RulesEngine`, `Notation`, `RulesConfig` | itself only |
| `scripts/gameplay` | `MatchState` (history, undo, result), `MatchScreen` (turn flow), `BoardView` and its overlay, badges, geometry, piece resources | rules, animation, ui |
| `scripts/animation` | `PieceSprite`, `PieceAnimator` (movement identities), `BoardEffects` | piece resources |
| `scripts/input` | `BoardInput`: gestures to squares | view geometry |
| `scripts/ui` | Theme kit, HUD, menu, modals, demo boards | rules (read only) |
| `scripts/audio`, `core`, `systems` | sound, app root, settings, match storage | - |
| `resources/pieces` | One `PieceDefinition` per piece: sprites, travel style, timings, weight. Tunable in the Inspector. | |
| `resources` and `assets` | art, audio, fonts, one shader | |
| `data/strings.csv` | Translations. The English text is the key, so controls translate themselves; only formatted sentences call `tr()`. | |
| `tests` | Rules suites, interface tests, touch driver | |
| `tools` | `art/` and `audio/` and `fonts/` generators, `sim/` C++ ruleset laboratory | |

## Principles

- **One judge.** `RulesEngine` is pure and stateless: `apply()` returns a new `BoardState`. The view receives moves, never makes them. `MatchState.play()` re-checks every move it is given.
- **Snapshots.** `MatchState` keeps every position, so undo, repetition and saving share one record. Saves are move lists, replayed through the engine on load.
- **The view repairs itself.** After each animation `BoardView.sync()` compares sprites with the position.
- **Explanations come from the engine.** `refusal()`, `lender_for()`, `attackers_of()` and `exhausted_rescuer()` supply the facts; the UI supplies only words.
- **The manual is the game.** `DemoBoard` plays scripts on a real `BoardView` and `MatchState`.
- **Configurable rules.** `RulesConfig` can switch Afterglow off, which lets tests compare the generator with published orthodox perft numbers.

## Rendering

360-pixel-wide canvas, integer scaling, GL Compatibility renderer, nearest filtering, no 3D. `low_processor_mode`
skips unchanged frames; ambient light advances every 0.18 s. Pieces share one small shader.

## Regenerating assets

```
cd tools/art   && python3 pieces.py ../../assets/sprites/pieces && python3 board.py ../../assets/sprites
cd ../..       && python3 tools/icon.py && python3 tools/fonts/vietnamese.py && python3 tools/audio/synth.py assets/audio     # numpy, Pillow, ffmpeg
g++ -O3 -march=native -std=c++20 -pthread tools/sim/sim.cpp -o sim && ./sim play glow8 200 4 4
```

Ruleset names in the simulator: `classic`, `accord`, `accord8`, `rest`, `restnp`, `mutate`, `glow`, **`glow8`** (shipped), `glownp`, `glow8pb`.
