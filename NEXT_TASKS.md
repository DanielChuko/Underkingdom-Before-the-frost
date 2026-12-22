# Next tasks

Prioritised. Owner in brackets. Tick a task off (and note the PR) when it's done; add new ones where they belong.

## Now: the Crimson Regent replaces the king
1. ~~[DanielC] Add `MEDIEVAL_KINGDOM_PROJECT.md` and `CLAUDE.md`.~~ Done (#10).
1b. ~~[DanielC] Put the Regent export in `Models/characters/`.~~ Done.
2. ~~[DanielC] Allow Meshy in a cloud environment.~~ Done.
3. [ChatGPT + DanielC] Confirm the Crimson Regent model is final: realistic anatomy, A-pose or T-pose, textured, about 1.78 m tall, crown and robes that won't tangle the legs when he sits.
4. ~~[Claude, credits approved by DanielC] Meshy: check face count, remesh to about 40k triangles if needed, rig at 1.78 m, take the bundled walk clip, and animate the clips listed in `docs/MESHY_WORKFLOW.md` (standing idle, talking gestures, sit down, seated idle, seated talking). Cost estimate first.~~ Done, 31 credits.
4b. ~~Rebuild the Regent in an A-pose.~~ Done (70 credits).
5. ~~[Claude] Run `tools/inspect_glb.py` on every file; log them in ASSET_REGISTRY.md.~~ Done.
6. ~~[Claude] Add the face rig to the Regent's head: `jawOpen`, `mouthWide`, `eyeBlink` blend shapes, and talk/blink clips with the same names the game already uses (new tool `tools/add_face_rig.py`).~~ Done in `tools/build_skinned_character.py`. 2026-11-29: real eyelids and a mouth opening (`tools/face_overlays.py`) replace the skin-bending blink and the closed-lip jaw.
7. ~~[Claude] New `scripts/characters/skinned_character.gd` that plays a Meshy-rigged model with the same interface as the current rig (walk by speed, sit, talk, turn, head look-at, face). New look `king_regent` in `data/characters.json`. The old king stays as the default until the new one passes.~~ Done.
8. ~~[Claude] Seat the Regent on the throne.~~ Done (hips on the cushion; his feet rest on the floor in front of the footstool).
9. ~~[DanielC] Playtest both king scenes~~ Done; the Regent is the default. Follow-ups: the standing king drinks (done), throne model, banners, guards, cook and castle pieces are in other threads.
9c. [DanielC] Playtest the king's goblet: in his closed left hand while he stands, at his lips when he sips, upright at his chest while he talks.
9b. (old) [DanielC] Playtest both king scenes with the checklist in `docs/MESHY_WORKFLOW.md`, then say "switch" to make the Regent the default. The old king is kept as a backup.

## Next: guards and cook
10. ~~[ChatGPT] Design realistic replacements for the guards and the cook.~~ Used DanielC's existing guard and cook images (made in ChatGPT).
11. ~~[Claude] Same pipeline as the king: Meshy rig and clips, face shapes, `skinned_character.gd`.~~ Done, 125 credits (looks `guard_meshy`, `guard_patrol_meshy`, `gate_guard_meshy`, `cook_meshy`).
12. [DanielC] Playtest: set `GUARD_MESHY` (castle_builder.gd and gate_builder.gd) and `COOK_MESHY` to true. Check the sword on the left hip, the shield on the left forearm, the patrol walk, talking, the cook's work clip at each corner of his round. Then say "switch".

## King's hall dressing
- ~~[Claude] Meshy throne the Regent sits on without sinking (44 credits).~~ Done (branch `claude/project-thread-kw725g`).
- [DanielC] Playtest the throne in Act 1: hips on the seat, arms clear of the armrests while he talks, feet on the footstool. Report clipping; the fix is a few numbers in `_throne_regent()`.
- ~~[Claude] Banners instead of pole flags beside the throne; Meshy wall/floor textures; Meshy pilasters, beams, arch and windows (96 credits).~~ Done (branch `claude/project-thread-mwvyds`).
- [DanielC] Playtest the hall: banners, new stone, pilasters, beams, arch, windows. Report anything that floats, clips or looks wrong.
- [Claude, later] The same pieces could dress the corridors and the other rooms once the hall is approved.

## Casimir's room and feast tables (2026-11-29)
- ~~[Claude] Knives to the right of the plates; polish the study's bookcase, desk and chair; repaint the mountain-and-sun picture.~~ Done (branch `claude/project-thread-kol71s`).
- [DanielC] Playtest Act 1 in Casimir's room and the king's hall tables. `STUDY := "classic"` brings back the old furniture.

## Opening (2026-12-06)
- ~~[Claude] Opening screen and the clip of Casimir entering the gates and walking to the castle.~~ Done (branch `claude/project-thread-n5t034`).
- [DanielC] Playtest from the start: title drift, the gates opening, the walk, the keep doors, Space to skip. Say if any shot should be longer, shorter or framed differently.
- [Later] Sound for the cutscene (gate creak, footsteps in mud, town ambience) with the sound pass; townsfolk in the street once there are models for them.

## Courtyard (2026-12-09)
- ~~[Claude] Build the script's courtyard: road and split, smithy, fletcher, fire, quartermaster and cockroach, sword pickup and equip, dig site, Foreman dialogue and the sword check.~~ Done (branch `claude/project-thread-6fczf0`).
- [DanielC] Playtest from leaving the castle: walk both streets, take the sword, Q to sheathe and draw, talk to the Foreman with and without it, walk down into the mine. Confirm "friend" in the Foreman's line.
- [DanielC] Record the Foreman's and Casimir's courtyard lines if they should be voiced (voice keys get added in your game folder as before).
- [DanielC] Playtest the Meshy Foreman, smith, fletcher and quartermaster and the Meshy smithy, lean-to, shop and mine portal (switches `TOWNSFOLK` and `WORKSHOPS` in `courtyard_builder.gd`; set either to "code" to compare). Say "switch" or what to fix.
- ~~[ChatGPT] Work loops Meshy can't make: the smith hammering at an anvil, the fletcher whittling, the quartermaster leaning on the counter.~~ Done in code by Claude (branch `claude/project-thread-ybpzbv`).
- [DanielC] Playtest the three at work: watch a full round of each (about 10 s), walk up close, and say if the pace, tools or posture should change.
- [ChatGPT] Design the smith, fletcher and quartermaster (A-pose references for Meshy; Foreman and hillside done 2026-12-10), and the mine portal; see CHATGPT_HANDOFF.md, "Courtyard: what needs improving".
- [Claude, after DanielC approves the credits] Meshy models for those four (about 25-30 credits each at the guard/cook rates), work clips (hammering, sitting and whittling, leaning, sitting).
- [Later] Townsfolk, sound (hammer, fire, crowd), the goblin encampment inside the dig.

## Later
- Voice lines and audio-driven lip-sync (visemes) once there is dialogue audio.
- Sound pass (fire, footsteps, ambience).
- Use `wall_arch_4m.glb` for outdoor walls.
- Merge the PR stack into `main` when DanielC says "merge".
