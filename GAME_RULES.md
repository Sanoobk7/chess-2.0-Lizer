# Chess 2.0 rules (Afterglow)

Everything not mentioned here is standard chess: board, setup, movement, castling, en passant,
promotion, check and checkmate. **Sol** (ivory and gold) moves first against **Luna** (indigo and silver).

## The two new rules

1. **Spent.** The piece you moved last is *spent*. It may not move on your next turn. It recovers when you have moved something else.
2. **Afterglow.** While a knight, bishop, rook or queen (an *officer*) is spent, it lends its movement. Every friendly officer touching it, including diagonally, may move the way it moves *in addition* to its own way.

## Precise details

- **Kings never tire.** Moving the king, including castling, leaves no spent piece. The castled rook is not spent.
- **Pawns are spent after moving**, but pawns and kings never lend or borrow.
- **Contact is judged at the start of the move** from the squares both pieces stand on. Lending does not chain.
- **Check ignores exhaustion.** A spent piece still gives check and still guards squares against the enemy king.
- **Borrowed movement is real.** It captures, pins, gives check and stops castling like any attack.
- **Capturing the spent piece ends its light** at once.
- **A promoted piece is spent as its new type**, and lends as that type.
- **Checkmate:** the king is attacked and no legal move exists. A spent piece cannot block or capture to save it.
- **Stalemate (draw):** not in check, no legal move. This includes positions where only the spent piece could have moved.
- **Automatic draws:** the same position for the third time (who is spent is part of the position); 50 moves by each side without a capture or pawn move; material with which mate is impossible (king alone, king and one minor piece, or only bishops of one square colour). If a move gives mate, mate counts first.

## Differences from orthodox chess

| Topic | Orthodox | Chess 2.0 |
|---|---|---|
| Moving the same piece twice running | allowed | king only |
| Officer movement | fixed | extended while touching a spent officer |
| Repetition | pieces, turn, castling, en passant | the same, plus both spent pieces |
| 3-fold and 50-move draws | claimed by a player | automatic |
| Perpetual check by one piece | common | impossible |

## Notation

Standard algebraic. A borrowed move names the lender in brackets: `R(N)xc6+` is a rook capturing with a knight's leap.
Saved positions use FEN with two extra fields, the spent squares of Sol and Luna: `... w KQkq - 0 1 f3 -`.
