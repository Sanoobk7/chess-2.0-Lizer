# Visual research

- **Clusters, not pixels.** "Most of the defeats and possible triumphs of pixel art occur in that exact moment where the artist makes a cluster" ([Pixel Joint tutorial](https://pixeljoint.com/forum/forum_posts.asp?TID=11299)). Our renderer ends with a pass that merges orphan pixels into neighbouring clusters.
- **Render small from simple 3D** ([Dead Cells deep dive](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-)). One light, one camera and one scale for twelve sprites, and cheap retakes.
- **Hue shifting.** Ramps should move in hue as well as brightness ([GameDev.net](https://gamedev.net/articles/visual-arts/color-palettes-r4964/), search excerpt).

## Decisions

| Topic | Decision |
|---|---|
| Value hierarchy | Sol pale, Luna dark, stone in between. Sides separate in greyscale. |
| Temperature | Warm side: ivory, gold. Cool side: indigo, silver. Board neutral with a faint warm-to-cool drift. |
| Saturation | Lowest on stone, medium on pieces, highest on gems, lights and warnings. |
| Ramps | Six steps. Sol's shadows fall to violet-brown; Luna's to violet, with cyan-white lights. |
| Light | One key from the upper left, faint rim from behind, modelled occlusion and self-shadow. |
| Form | Sol is turned and round. Luna is cut and faceted. Shape separates the sides without colour. |
| Emission | Only gems, the floor light of a spent officer, and warnings. No general bloom. |
| Scale | One pixel size everywhere, integer-scaled. |
