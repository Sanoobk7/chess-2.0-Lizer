# Research conclusions

1. **Change tempo, not geometry.** Classical tactics assume the piece that just moved can move again. Removing that touches everything while every piece still moves as people expect.
2. **Make the new state singular.** One marked piece per side can be read at a glance. Unrestricted lending cannot (Betza's "mess").
3. **Leave pawns out of lending.** AlphaZero's pawn-mobility variants distort values the most, and our own pawn-borrowing test collapsed into 57-ply queen brawls.
4. **Measure before choosing.** Ten rule variants were simulated. See `/Design/Balance_Analysis.md`.
5. **Show, then tell.** The manual plays moves on the real engine. Refusals and mates explain themselves.
6. **Separate the sides by value and form** before colour.
