# Core gameplay: concepts and selection

Each concept had to fit in one sentence, keep all six movements, add no randomness and add no resources.

## Concept A: Accord ("fight together")
**Rule.** An officer (N, B, R, Q) touching another friendly officer may always also move like it.

- **Why / decisions:** formations become weapons; keep pieces together or spread out?
- **Disrupts:** development, fixed piece values. **Counter:** capture a member of the group.
- **Exploits:** queen beside knight is a permanent super-piece. **First player:** 50.2% ±6.6.
- **Phases:** links exist before move 1; fades in endgames. **Learning:** hard to scan, since every contact matters at once.
- **Verdict:** deep but unreadable. Every adjacency on the board must be checked every turn.

## Concept B: Rest ("every piece must breathe")
**Rule.** The piece you just moved cannot move on your next turn. Kings are exempt.

- **Why / decisions:** every move is a commitment; is the landing square safe for a *whole* turn?
- **Disrupts:** forks, queen raids, perpetual check, counting defenders. **Counter:** attack what just moved.
- **Exploits:** none found. **First player:** 55.2% ±6.8.
- **Phases:** all, strongly. **Learning:** seconds.
- **Verdict:** excellent, but purely restrictive. It only takes options away.

## Concept C: Mutation ("you become what you take")
**Rule.** A capturing piece turns into the type it captured.

- **Why / decisions:** exchanges become transformations.
- **Disrupts:** exchange values. **Counter:** offer poor pieces as bait.
- **Exploits:** strong pieces avoid capturing, so play stalls. **First player:** 50.5% ±6.3.
- **Phases:** little effect until contact; long endgames. **Learning:** easy.
- **Verdict:** rejected. 18% draws and the longest games (146 plies). Related to the existing Frankfurt-style variants.

## Concept D: Afterglow (B refined with A's best idea) — SELECTED
**Rule.** The piece you just moved is spent: it rests next turn, and meanwhile officers touching it may also move like it.

The same move that exhausts a piece charges its neighbours. Restriction and opportunity are one
event, there is at most one light per side, and it lasts one turn.

## Scores (1-5, judged by the designer with the data in Balance_Analysis.md)

| | Depth | Readability | Fairness | Counterplay | Accessibility | Mobile | Mastery | Total |
|---|---|---|---|---|---|---|---|---|
| A Accord | 5 | 2 | 4 | 3 | 2 | 2 | 4 | 22 |
| B Rest | 4 | 5 | 4 | 4 | 5 | 5 | 4 | 31 |
| C Mutation | 3 | 4 | 4 | 3 | 4 | 5 | 2 | 25 |
| **D Afterglow** | 5 | 4 | 4 | 5 | 4 | 5 | 5 | **32** |

B and D are close. D wins because it gives players something new to *do*, not only something they cannot do.

## How it plays

- **Opening.** Nf3 then Ne5 is impossible. A knight that lands where a pawn can hit it is simply lost.
- **Middlegame.** "Where will my spent piece stand, and who stands beside it?" A move is judged by the piece it charges.
- **Attack.** A lone attacker cannot hunt a king. Two pieces must alternate.
- **Defence.** Strike the spent piece, take the light away by capturing it, or attack when the key defender is exhausted.
- **Endgame.** Kings are tireless, so king activity gains value. Known results change.
