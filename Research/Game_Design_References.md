# Game design references

Principles taken, not features copied. **Read** = article read for this project;
**Excerpt** = search excerpts only; **General** = general familiarity, no source claimed.

| Game | Principle | Source | Used as |
|---|---|---|---|
| Into the Breach | "We would sacrifice cool ideas for the sake of clarity every time." The requirement that players understand any situation "restricted our game design options considerably". Animated tooltips mattered more than text. | [Game Developer](https://www.gamedeveloper.com/design/-i-into-the-breach-i-dev-on-ui-design-sacrifice-cool-ideas-for-the-sake-of-clarity-every-time-) (Read) | At most one light per side. The manual is animated boards. |
| Slay the Spire | "There's no way we can intuitively do it all correctly", so they logged every decision and balanced from data. | [Game Developer](https://gamedeveloper.com/design/how-i-slay-the-spire-i-s-devs-use-data-to-balance-their-roguelike-deck-builder) (Read) | We simulated every candidate ruleset before choosing. |
| Teamfight Tactics | "Set complexity makes balance tough." | [Riot dev article](https://teamfighttactics.leagueoflegends.com/en-us/news/dev/dev-teamfight-tactics-remix-rumble-learnings/) (Read) | One mechanic with two faces, not a set of mechanics. |
| Balatro | Signposting as an "extended low-calorie tutorial"; familiar cards as the way in. | [Game Developer](https://gamedeveloper.com/design/balatro-creator-unveils-a-few-slick-signposting-strategies) (Read) | Badges, refusal messages and mate explanations teach during play. |
| Advance Wars | A "basic rock paper scissors formula", with terrain and health as the main factors. | [Game Developer](https://www.gamedeveloper.com/design/remembering-advance-wars) (Read) | Position modifies a unit's worth. |
| Fire Emblem | Units support each other. | [Wikipedia](https://en.wikipedia.org/wiki/Fire_Emblem) (Read) | Touching allies matter. |
| Mini Metro | A game should "quickly communicate exactly what it is"; no hidden statistics. | [Game Developer](https://www.gamedeveloper.com/audio/postmortem-dinosaur-polo-club-s-i-mini-metro-i-) (Read) | All rule state is visible on the board. |
| Dead Cells | Pose-to-pose animation with the fewest convincing frames; effects carry impact. 3D models rendered small, without anti-aliasing. | [Game Developer](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-) (Read) | Piece pipeline and move animation. |
| Monument Valley | Study dollhouses and models "where you could see ... a composition all at once". | [Game Developer](https://gamedeveloper.com/design/designing-the-surprise-mobile-game-hit-i-monument-valley-i-) (Read) | One object, the board, owns the screen. |
| Celeste | Widen windows quietly in the player's favour. | [Maddy Thorson](https://maddymakesgames.com/articles/celeste_and_forgiveness/) (Read) | Illegal drops return the piece and keep it selected. |
| Lichess, Chess.com | Tap or drag, dots for moves, last-move highlight, algebraic notation. | General | Interaction conventions. |

## Prior art on lending movement

Mannis Charosh's **Relay Chess** (1957) gives a piece's move to pieces it guards;
Knight-Relay (1972) restricts this to knights. Ralph Betza warns that the plain version
"would be a mess": 1.Rh1-h7 by the h2 pawn is possible at once, and the power fades as
pieces leave the board ([Chess Variant Pages](https://www.chessvariants.com/d.betza/chessvar/cvda/relay.html), Read).
We kept the idea and removed the mess by tying it to tempo. Charosh is credited in the game.
