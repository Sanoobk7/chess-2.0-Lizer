# Mobile UX research

- Touch targets "at least 48x48dp", about 9 mm ([Google](https://support.google.com/accessibility/android/answer/7101858)). Buttons are 48dp or more on a 360dp-wide phone. A board square is 42dp there and 48dp on a 411dp phone: eight columns cannot be wider than the screen.
- Text contrast 4.5:1, graphics 3:1, and never colour alone ([Android accessibility guide](https://developer.android.com/guide/topics/ui/accessibility/apps), search excerpt).

## Decisions

| Question | Decision | Reason |
|---|---|---|
| Orientation | Portrait | The board can fill the width, one-handed reach, easy to pass. |
| Sitting opposite | "Pass phone" turns the board; "Across table" keeps it still and faces Luna's side to the other player | Both habits are real. |
| Pass screen | Optional, off by default | Chess 2.0 has no hidden information, so a cover each turn would only add a tap. |
| Input | Tap-tap and drag, first finger only | A second finger cannot move anything. |
| Confirmation | None for moves; both players for take-backs and draws | Fast play, fair corrections. |
| Errors | Always a sentence saying why, plus a shake and sound | "Why was my move rejected?" |
| Colour blindness | Dot = move, brackets = capture, diamond = borrowed, hatching = threat | Shape first, colour second. |
| Battery | Engine redraws only when something changes; ambient light steps at under 6 fps | A chess screen is mostly still. |
