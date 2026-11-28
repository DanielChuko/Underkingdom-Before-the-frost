# Known issues and limitations

Add an entry when a bug or limitation is found; move it to "Fixed" with the date and PR when it's solved.

## Open

### Workflow and tooling
- **Claude can't run Godot.** The cloud environment can't download the Godot binary, so Claude checks scripts with `gdparse` (gdtoolkit), data with `tools/validate_data.py`, and models with `tools/inspect_glb.py`. Everything visual and every animation must be playtested by DanielC in the Godot editor before it counts as done.
- **Each new Claude thread signs in to Meshy again.** The Meshy CLI keeps its sign-in in the thread's own container, so a new thread shows DanielC a code to approve at meshy.ai. `docs.meshy.ai` is still blocked from the container (pricing is read in the browser).
- **Nothing is merged.** PRs #1 to #9 are stacked and open; `main` is still the initial commit. New work stacks on `claude/dark-castle`.

### Characters
- **The current NPCs are static models on a code skeleton.** Parts are rigid (no skin weights), so elbows, knees and the waist bend as hinged pieces, and long clothing is split into panels that swing. Good enough at a distance; visible up close. Meshy-rigged, skinned models fix this.
- **Face animation is text-timed, not audio lip-sync.** The face plays a looping talk clip for as long as the line is on screen (the emphatic clip for lines with "!"). There is no voice audio, so there's nothing to sync visemes to yet.
- **Heavy character models.** The king is about 200k triangles with a 4096x2048 texture, which is a lot for one NPC. Meshy remesh to 30k-50k triangles is planned for the new models.
- **The Crimson Regent's hands are fused to his robe.** He was generated with his arms down and his hands against the robe, and the mesh is one welded surface (the 1.14M original too). Meshy skinned robe and cape to the arms, so in the talking clips they stretched out with the hands. `build_skinned_character.py` moves that cloth back onto the body and cuts the welds, which fixes the wings, but up close the hands look torn while he gestures. Fix: an A-pose Regent (arms clear of the body), proposed to DanielC (about 70 Meshy credits). Until then the walk, idle and seated clips are the ones to judge.
- **The Regent's mouth doesn't open.** `jawOpen` drops the chin and beard, but the lips are one surface with no mouth interior, so it reads as chewing rather than an open mouth. A real mouth needs a face rig made in Blender (see `docs/MESHY_WORKFLOW.md`, step 5). Blinking works.
- **The Regent's face is low-poly.** After the 41k remesh the face has few vertices, which is why the blend shapes are simple. A hero close-up could use a 60k-80k remesh.
- **Meshy's seated clips each sit somewhere else.** The build tool puts every seated clip's hips at the same place (0.62 m), so `sit_talk` (originally 0.74 m) sits lower than Meshy made it and his feet may dip into the floor in front of the throne. Check in the playtest.
- **Not tested in Godot yet.** `skinned_character.gd` parses and lints, and the model was checked with `inspect_glb.py` and rendered with `render_glb.py`, but nobody has run it in Godot. The head turn uses `SkeletonModifier3D` (Godot 4.3+).
- **Seated pose is hand-tuned to the throne.** The seat height (0.6 m) and the forearms resting on the armrests are tuned for the current king and `royal_throne.glb` at 80% scale. A new king needs the same tuning.

### World
- `wall_arch_4m.glb` is not used yet (meant for future outdoor walls).

## Fixed
- 2026-11-28: Meshy access: threads now run in a cloud environment that allows `meshy.ai`, `api.meshy.ai`, `assets.meshy.ai`.
- 2026-11-28: the Crimson Regent was remeshed (1.14M to 41k triangles), rigged and animated in Meshy.
- 2026-11-28 (#10): ChatGPT's brief `MEDIEVAL_KINGDOM_PROJECT.md` and `CLAUDE.md` added to the project root.
- 2026-11-28 (#9): the seated king's hands floated above the throne; his forearms now rest on the armrests.
