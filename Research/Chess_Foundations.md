# Chess foundations

What makes classical principles *work*, so we know what a rule change will break.
Statements with a link were read for this project; the rest is general chess knowledge.

| Principle | Why it works in classical chess | What it rests on |
|---|---|---|
| **Piece values** (1/3/3/5/9) | A piece is worth roughly the squares it reaches. Values are averages over quiet positions and "a piece's true value can vary significantly depending on its position" ([Wikipedia](https://en.wikipedia.org/wiki/Chess_piece_relative_value)). | Mobility, which is fixed per type |
| **Tempo and initiative** | A threat forces a reply, so a piece that keeps threatening keeps moving for free. | The same piece may act every turn |
| **Development, opening theory** | Each move should activate a new piece; moving one piece twice only *loses time*. | It is a cost, not a rule |
| **Forks** | One piece makes two threats and executes one next turn. | The forking piece can move again |
| **Exchange evaluation** | Count attackers and defenders on a square. | Every defender can recapture |
| **King safety** | Few lines, many defenders. | Defenders are always available |
| **Positional sacrifice** | Material for lasting activity. | Activity lasts longer than one move |
| **Pawn structure** | Pawns cannot retreat, so weaknesses are permanent. | Pawn immobility |
| **Zugzwang** | The obligation to move can hurt ([Wikipedia](https://en.wikipedia.org/wiki/Zugzwang)). | Usually only bites in endgames |
| **Endgame theory** | Small material, exact known results. | Two-piece coordination (K+Q, K+R) |

**Shared hidden assumption:** *a piece you have just moved is immediately useful again.*
Forks, perpetual checks, king hunts, queen raids, tempo gains and "the defender recaptures"
all depend on it. That is the assumption Chess 2.0 removes.

## Evidence from rule-change experiments

[Tomašev, Paquet, Hassabis and Kramnik, *Assessing Game Balance with AlphaZero* (2020)](https://arxiv.org/abs/2009.04374)
trained AlphaZero on nine one-rule variants. Points we used, from the paper itself:

- Changing mobility changes values. Rook: 5.63 classical, 3.58 Torpedo, 2.99 Pawn-sideways. Queen: 9.5, 7.12 and 5.92 (Table 6).
- White's expected score at 1 second per move was 51.8% for classical and 56.8% for Torpedo: more dynamic rules can enlarge the first-move edge, so it must be measured.
- Some changes barely matter. Self-capture kept values almost classical.
- All variants drew more with longer thinking time. Draw rates depend on strength, so ours are only comparable with each other.
