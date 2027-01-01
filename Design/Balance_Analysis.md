# Balance analysis

**Method.** `tools/sim/sim.cpp` plays each ruleset against itself with a depth-limited alpha-beta
search (same evaluation for every ruleset). The first 10 plies choose randomly among moves within
0.30 pawns of the best, so games differ. 95% intervals are shown. These are small searches, not strong players.

## Comparing rulesets (200 games each, depth 4)

| Ruleset | First player | Draws | Mean plies | Borrowed moves/game | Fitted R / Q (minor = 3) |
|---|---|---|---|---|---|
| Classical | 53.0% ±6.5 | 13.0% | 109 | - | 5.2 / 10.6 |
| Accord, 4 neighbours | 50.2% ±6.6 | 8.5% | 97 | 8.6 | 3.3 / 5.5 |
| Accord, 8 neighbours | 55.8% ±6.7 | 5.5% | 99 | 11.7 | 2.9 / 6.0 |
| Rest only | 55.2% ±6.8 | 2.5% | 115 | - | 4.9 / 8.0 |
| Rest, pawns exempt | 57.5% ±6.7 | 4.0% | 98 | - | 4.0 / 7.5 |
| Mutation | 50.5% ±6.3 | 18.0% | 146 | - | 3.9 / 6.5 |
| Afterglow, 4 neighbours | 54.0% ±6.8 | 2.0% | 109 | 3.4 | 4.2 / 7.1 |
| **Afterglow, 8 neighbours** | 53.5% ±6.8 | 3.0% | 102 | 5.7 | 3.1 / 6.0 |
| Afterglow, pawns exempt from rest | 51.0% ±6.8 | 3.0% | 96 | 2.9 | 4.2 / 7.0 |
| Afterglow, pawns borrow | 58.8% ±6.8 | 0.5% | **57** | 15.1 | 5.6 / 5.4 |

Eight-way contact was chosen because lending then happens in 99% of games and matches the king's-move
idea of "touching" that players already know. Pawn borrowing was rejected: half-length games in which
the queen made 30% of all moves.

## The chosen rules in larger samples

| | First player | Draws | Mean plies |
|---|---|---|---|
| Classical, depth 4, 1000 games | 51.6% ±2.9 | 10.7% | 114 |
| **Afterglow, depth 4, 1000 games** | **49.1% ±3.0** | **3.7%** | 106 |
| Afterglow, depth 5, 300 games | 51.5% ±5.5 | 5.7% | 109 |

**Piece usage** (share of moves, classical then Afterglow): P 25/26, N 14/13, B 13/12, R 19/17, Q 12/12, K 17/19. No piece dominates or disappears.

## Does chess knowledge transfer?

A "classical thinker" searches with orthodox rules and may only choose moves that are legal in both.

| Match | Rule-aware score |
|---|---|
| Afterglow, both depth 4 (120 games) | 100% |
| Aware depth 3 v classical depth 5 (100 games) | 95% |
| Aware depth 2 v classical depth 4 (100 games) | 73.5% |

This is an engine experiment, not evidence about people. A human would adapt during the first game.

## Endgames (24 games each, depth 7)

| Ending | Classical | Afterglow |
|---|---|---|
| K+R v K | won 24 | won 24 (slower: 42 v 32 plies) |
| K+Q v K | won 24 | won 24 |
| K+B+N v K | won 7 | **won 24** (37 plies) |
| K+N+N v K | drawn 24 | drawn 24 |
| K+P v K, Ke3 Pe2 v Ke5 | won 3 | **won 19** |
| K+P v K, Ke6 Pe5 v Ke8 | won 24 | **drawn 24** |

Basic mates survive, the hardest one becomes practical, and king-and-pawn theory has to be relearned.

## What we can and cannot claim

- **Rule symmetry:** exact. Both sides have identical rules; only the first move differs.
- **Strategic symmetry:** likely. At 7 plies no first move gains more than 0.16 pawns, the same as classical.
- **Competitive balance between strong humans: unknown.** 1000 shallow games can hide an edge of about 3 points either way, and deeper play could reveal more. Draw rates will rise with strength, as they did for every variant in the AlphaZero study.
