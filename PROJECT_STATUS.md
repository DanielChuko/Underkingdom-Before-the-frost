# Project status

_Last updated: 2026-12-09 by Claude (developer)._

## Team and roles

| Who | Role |
| --- | --- |
| DanielC | Storyteller and QA tester. Writes the story, playtests in the Godot editor, approves Meshy spending and merges. |
| ChatGPT | Designer. Art direction, character and environment design, reference images, asset planning and QA, prompts for Meshy. |
| Meshy | Generates, textures, rigs and animates 3D models. |
| Claude Code | Developer. Godot code, gameplay, NPC behaviour, dialogue, animation, importing and testing assets, these docs. |

## Where the game stands

- **Engine:** Godot 4.3+ (GDScript, Forward+). Run `project.godot`, press F5.
- **Playable:** the prelude (gate, castle corridor, king's hall, title) and Act 1 up to the dig (Casimir's room, kitchen with the cook, toilet room, the king's briefing on his throne, the courtyard with the market, the quartermaster, the sword and the Foreman). See README.md for the full walkthrough and controls.
- **Branches:** all work is in a stack of open pull requests, #1 to #9, none merged into `main` yet (`main` holds only the initial commit). The newest game code is on `claude/dark-castle` (PR #9). This shared-workflow work is on `claude/project-thread-uhbbc9`, stacked on top of it.
- **Characters today:** the king, the guards and the cook are DanielC's own static models (made of separate parts, with face blend shapes) carried on a skeleton built in code (`scripts/characters/humanoid.gd`). Their walking, sitting, turning, gestures and head turns are procedural; their faces talk and blink from the blend-shape clips in the models.


## Four-walled keep (2026-12-10)
The castle keep seen from the opening title now has back corner towers, battlements on all four sides, roofed ranges inside the walls and a tall square great tower in the middle, so it reads as an enclosed castle rather than one wall. Branch `claude/project-thread-2pu25r` (stacked on `claude/project-thread-1typjy`). Awaiting DanielC's look.

## Courtyard outside the castle (2026-12-09)
Leaving the castle in Act 1 now opens onto the courtyard from DanielC's updated script: the road and its split, the market (smithy, fletcher, fire in the street), the quartermaster's shop with its cockroach, the envoy's sword to pick up and draw, and the dig site where the Foreman only lets you in with your sword drawn. Walking down into the mine ends the slice. The four new townsfolk are built in code until ChatGPT designs them for Meshy. Branch `claude/project-thread-6fczf0` (stacked on `claude/project-thread-80ff60`). Awaiting DanielC's playtest. On 2026-12-10 ChatGPT's cut shale hillside replaced the box hill at the dig, and the Foreman, smith, fletcher, quartermaster, smithy, fletcher's lean-to, shop and mine portal became Meshy models from ChatGPT's references (branch `claude/project-thread-1typjy`, stacked on it; switches `TOWNSFOLK`, `WORKSHOPS`). Since 2026-12-22 the smith hammers, the fletcher sharpens an arrow and the quartermaster leans on his counter (branch `claude/project-thread-ybpzbv`, stacked on `claude/project-thread-q2i6qx`).

## Opening cutscene (2026-12-06)
The game opens on a title screen over the walled town, and after the gate guard's "Open the gate!" a short cutscene shows the gates opening and Casimir walking the muddy street between the houses up to the castle's great doors (Space skips). After DanielC's first look: the castle doors open onto the corridor, and the opening map card is now an animated map shot. Branch `claude/project-thread-n5t034` (stacked on `claude/project-thread-r8wr0v`). Awaiting DanielC's playtest.

## More natural movement (2026-12-05)
The Meshy king, guards and cook breathe and shift their weight from foot to foot while standing (feet planted), step round when they turn on the spot, and look at you with a natural, moving gaze. Code only (`skinned_character.gd`), same branch. Awaiting DanielC's playtest.

## Eyes and mouths (2026-11-29)
The Meshy king, guards and cook now blink with real eyelids that slide down over their eyes, and their mouths open dark with teeth and tongue when they talk, instead of patches of face skin moving. Branch `claude/project-thread-r8wr0v` (stacked on PR 16, with PR 14's latest merged in). Awaiting DanielC's playtest.

## Subtitles (2026-11-29)
Every dialogue subtitle now uses DanielC's scenario word for word, so DanielC's voice recordings and the subtitles match.

## Current focus

Replace the king with the **Crimson Regent**, a realistic model generated in Meshy, with natural standing, walking, sitting, talking and blinking, and keep every bit of the king's dialogue and behaviour. Then do the guards and the cook the same way. The plan is in `docs/MESHY_WORKFLOW.md`; the ordered task list is in `NEXT_TASKS.md`.

## Casimir's room and the feast tables (2026-11-29)
Knives sit to the right of each plate; Casimir's study has a new bookcase, writing desk and chair, and the painting above the bed is now a painted sun-over-peak landscape in a proper frame. Branch `claude/project-thread-kol71s` (stacked on PR 14 with PR 13 merged in). Switch back with `STUDY := "classic"`. Awaiting DanielC's playtest.

## Throne (2026-11-28)
The king sits on a new Meshy oak throne sized to the Regent's sitting clips (seat 0.72 m, wide arms, his legs in front). Old throne one line away (`THRONE` in `castle_builder.gd`). Awaiting DanielC's playtest.

## King's hall dressing (2026-11-28)

- Banners hang either side of the throne instead of the pole flags; new Meshy-made wall and floor stone throughout the castle; Meshy pilasters, ceiling beams on corbels, an arched entrance and lancet windows in the king's hall. Branch `claude/project-thread-mwvyds`, stacked on #11. Waiting for DanielC's playtest. Each part has a one-line switch at the top of `castle_builder.gd` (`THRONE_FLAGS`, `CASTLE_SURFACES`, `HALL_ARCHITECTURE`).

## Crimson Regent: where it stands

- Rebuilt in an A-pose so his hands and cape stay clean in every gesture (101 Meshy credits in all, approved by DanielC; 1,059 left).
- Remeshed, rigged and animated in Meshy, built into `assets/models/meshy/king_regent/king_regent.glb` with face shapes and nine clips, and wired into the game as look `king_regent` with `scripts/characters/skinned_character.gd`. Branch `claude/project-thread-qrg67o`, stacked on #10.
- He drinks from a goblet gripped in his left hand when you meet him, and keeps it at his chest while he talks (2026-11-29 fix).
- DanielC playtested him and he is now the default king. The old king stays available: set `KING_LOOK := "king"` in `scripts/world/castle_builder.gd`.

## Guards and cook: where they stand

- Made in Meshy from DanielC's own guard and cook images, both in an A-pose (125 credits, approved by DanielC), rigged, animated and built into `assets/models/meshy/guard/guard.glb` and `assets/models/meshy/cook/cook.glb`. Branch `claude/project-thread-q47oqu`, stacked on the Regent's branch.
- The guards keep their sword and kingdom shield, built in code as before and carried on the new skeleton.
- Off by default. To playtest, set `GUARD_MESHY := true` in `scripts/world/castle_builder.gd` and `scripts/world/gate_builder.gd`, and `COOK_MESHY := true` in `castle_builder.gd`.

ChatGPT's brief is `MEDIEVAL_KINGDOM_PROJECT.md`; Claude's rules are `CLAUDE.md`. Both are in the project root.
