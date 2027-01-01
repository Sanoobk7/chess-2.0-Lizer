# Development log

**Phase 1, environment.** Linux cloud container, not a phone. The repository held only a licence; no Godot or Android SDK was installed. Installed Godot 4.7.2 and export templates from godotengine.org, and the Android SDK from dl.google.com. Chose 4.7.2, a patch release, over the three-week-old 4.8. Godot's published checksum file was not reachable from here, so downloads rest on HTTPS from the official hosts.

**Phase 2, research.** Read the sources listed in `/Research`. Most useful: the AlphaZero rule-variant paper and Betza's note on Relay Chess.

**Phase 3, design.** Wrote a C++ laboratory, checked its move generator on four published perft positions, and simulated ten rule variants. Selected Afterglow; rejected pawn borrowing on evidence.

**Phase 4, rules.** GDScript engine, verified against published perft numbers and 500 random positions from the C++ engine. Match state, undo, saves.

**Phase 5, art.** Pieces modelled as signed distance fields and rendered to six-step ramps. Board, effects, glyphs, emblems, logo and icon generated.

**Phase 6, feel.** Per-piece travel, landing squash, impact frames, check alarm, falling king with a wave of light. All sound synthesised.

**Phase 7, interface.** Menu, match HUD, animated manual, settings, pass screen, tabletop seating, agreement dialogs.

**Phase 8, testing.** Interface tests with synthetic touches, captures at five resolutions, and the APK on an Android 11 emulator.

**Phase 9, delivery.** Vietnamese and English added at the player's request, with 134 Vietnamese letters drawn on the fonts' own pixel grid. Release APK built and signed.

## Problems found and fixed

- Bit shifts on negative integers fail in GDScript; the seen-squares mask became a byte array.
- Landing sounds began with a slide, so the thud came about 85 ms late. Split into travel and landing sounds.
- The capture ring looked like a wheel; redrawn as outward rays.
- Spent pieces lost their faction's hue; each side now cools towards its own tint.
- Interface tests overwrote the real settings file; they now use separate storage.
- The interface test runner passed tests that had crashed; a test without checks now fails.
- The emulator's splash screen revealed that piece sprites were clipped at the bottom; canvas extended by 4 pixels.
- A borrower's badge stayed on its old square while it moved.
- On the legacy SwiftShader driver nothing was drawn; traced to that driver by running the same APK on ANGLE.
- Buttons were 44dp on narrow phones; raised to 48dp.
