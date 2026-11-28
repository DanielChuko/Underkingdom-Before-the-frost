# Known issues and limitations

Add an entry when a bug or limitation is found; move it to "Fixed" with the date and PR when it's solved.

## Open

### Workflow and tooling
- **Claude can't run Godot.** The cloud environment can't download the Godot binary, so Claude checks scripts with `gdparse` (gdtoolkit), data with `tools/validate_data.py`, and models with `tools/inspect_glb.py`. Everything visual and every animation must be playtested by DanielC in the Godot editor before it counts as done.
- **Meshy is blocked from Claude's environment.** The network policy denies `meshy.ai`, `api.meshy.ai` and `assets.meshy.ai`, so the Meshy CLI can't sign in. Fix: in the project's settings, add a cloud environment that allows those domains (keep "Allow package managers" on). Workaround: DanielC exports models from Meshy and uploads them.
- **Nothing is merged.** PRs #1 to #9 are stacked and open; `main` is still the initial commit. New work stacks on `claude/dark-castle`.

### Characters
- **The current NPCs are static models on a code skeleton.** Parts are rigid (no skin weights), so elbows, knees and the waist bend as hinged pieces, and long clothing is split into panels that swing. Good enough at a distance; visible up close. Meshy-rigged, skinned models fix this.
- **Face animation is text-timed, not audio lip-sync.** The face plays a looping talk clip for as long as the line is on screen (the emphatic clip for lines with "!"). There is no voice audio, so there's nothing to sync visemes to yet.
- **Heavy character models.** The king is about 200k triangles with a 4096x2048 texture, which is a lot for one NPC. Meshy remesh to 30k-50k triangles is planned for the new models.
- **The Crimson Regent export is far too dense to rig.** About 1.14M triangles, 42.9 MB (per the brief; to recheck). Meshy rigging accepts at most 300k faces, so it must be remeshed (target 30k-60k) first.
- **Meshy rigs have no face rig.** Meshy's auto-rigging gives a body skeleton only (no jaw bone, no blend shapes). Talking and blinking need a face rig added after rigging (see `docs/MESHY_WORKFLOW.md`, step 5).
- **Seated pose is hand-tuned to the throne.** The seat height (0.6 m) and the forearms resting on the armrests are tuned for the current king and `royal_throne.glb` at 80% scale. A new king needs the same tuning.

### World
- `wall_arch_4m.glb` is not used yet (meant for future outdoor walls).

## Fixed
- 2026-11-28 (#10): ChatGPT's brief `MEDIEVAL_KINGDOM_PROJECT.md` and `CLAUDE.md` added to the project root.
- 2026-11-28 (#9): the seated king's hands floated above the throne; his forearms now rest on the armrests.
