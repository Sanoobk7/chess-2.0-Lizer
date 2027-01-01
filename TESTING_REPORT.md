# Testing report

Version 1.0.0, Godot 4.7.2, tested 1 January 2027. Commands are in the README.

## Automated

| Suite | Result | Covers |
|---|---|---|
| Rules (`tests/run_tests.gd`) | **13,917 checks, 0 failures** | Movement, rest, lending, check, mate, stalemate, castling, en passant, promotion, all draws, undo, saves, 12 random games |
| Interface (`tests/ui_tests.tscn`) | **477 checks, 0 failures** | Real screens with synthetic touches: tap, drag, hammering, refusals, borrowed moves, promotion, take-back, result, resume, pass screen, tabletop, both languages, random game comparing sprites with the position after each move |

Move generation is verified two ways:

- **Classical mode** matches published perft numbers on four positions (the C++ engine deeper: 4,865,609 at depth 5 from the start).
- **Afterglow mode** matches the separately written C++ engine on 400 random positions at depths 1 and 2, and on the starting position to depth 3 (8,256). Both engines had the same author, so a shared misreading of the rules is possible; the hand-written rule tests guard against that.

The language test fails if any screen shows leftover English, a placeholder differs, a letter is missing from the fonts, or a panel exceeds 360x640.

## On Android

Android 11 emulator, x86_64, 720x1560, software CPU and GPU, debug build of the same project.

| Check | Result |
|---|---|
| Install, launch, menu | pass |
| Language switch by touch | pass |
| Tap moves, board turn, refused spent piece, drag move | pass |
| Back gesture opens the pause menu | pass |
| Script or engine errors in the log | none (with the ANGLE driver, see Known issues) |
| Force-stop and update mid-game, then resume | pass |

The **release APK (arm64 and armv7)** was built and its signature verified. It has **not** been run: no ARM device was available.

## Performance

| Measure | Value | Where |
|---|---|---|
| Playing a move, all rule checks | 0.21 ms average, 1.0 ms worst | Linux desktop CPU |
| Threat map | 0.27 ms | Linux desktop CPU |
| Draw calls | 41 to 109 per frame | 1080x2340 |
| Engine static memory / textures | 41 MB / 27 MB | 1080x2340 |

These are small for a phone, but **60 FPS on a physical phone is not measured**. The emulator has no hardware acceleration, so its speed says nothing.

## Visual review

Captures checked at 720x1280, 720x1560, 1080x1920, 1080x2340 and 1536x2048.

## Audio

Checked numerically: no clipping, landing and impact sounds start within a millisecond, music loops join without a step. **Nobody has listened to it yet.**

## Quality gates

| Gate | Status |
|---|---|
| Gameplay: all items | met |
| Visuals: all items | met (taste is for the players to judge) |
| Game feel | implemented; feel on a real phone not confirmed |
| UX: all items | met |
| Engineering: modular, no broken scenes, no missing assets | met |
| Performance tested on Android | **not met**: needs a physical phone |
| Build verified | built, signed, run on an emulator; ARM build not run |
