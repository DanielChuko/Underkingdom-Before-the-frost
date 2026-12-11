# Known issues and limitations

Add an entry when a bug or limitation is found; move it to "Fixed" with the date and PR when it's solved.

## Open

### Workflow and tooling
- **Claude's Godot is a software renderer.** Since 2026-11-29 the cloud container can download Godot 4.3, so Claude imports the project and renders stills with `tools/preview/shots.tscn` (slow, about a minute a shot, no real GPU). It can show placement and materials, not frame rate or the feel of play: DanielC still playtests every visual and animation change.
- **Each new Claude thread signs in to Meshy again.** The Meshy CLI keeps its sign-in in the thread's own container, so a new thread shows DanielC a code to approve at meshy.ai. `docs.meshy.ai` is still blocked from the container (pricing is read in the browser).
- **Nothing is merged.** PRs #1 to #9 are stacked and open; `main` is still the initial commit. New work stacks on `claude/dark-castle`.

### Courtyard (2026-12-09)
- **The four new townsfolk are code-built stand-ins.** The smith, fletcher, quartermaster and Foreman use the old generated body (no Meshy model), so they look plainer than the king, guards and cook. Their work loops (hammering, whittling, leaning) are simple procedural arm motions.
- **No sound.** The hammer, the fire and the street are silent.
- **The hill and mine entrance are blocky.** Boxes and rounded mounds in earth and cobble textures, stand-ins for a modelled hillside and mine portal.
- **Sheathing the sword inside the mine mouth** puts the bar back behind you; you can still walk on down, but not back out until you draw it again. Rare, harmless.
- **The courtyard's keep is the cutscene keep.** Its doors stay shut ("Not yet."); going back into the castle comes later in the story.

### Opening cutscene
- **The town is empty and silent.** No townsfolk and no sound yet; the only people are the gate guard and two guards at the keep doors. Houses are built from boxes in code (plaster, timber and roof textures), fine at walking distance, plain up close.
- **The gate leaves open into the tower walls.** Each leaf swings about 84 degrees and its outer edge sits slightly inside the tower stone; it can't be seen from the camera's path.
- **The keep outside doesn't match the castle inside.** The cutscene keep is a small stand-in (since 2026-12-10 it has four walls, back towers and a great tower, but it is still boxes and cylinders, and nothing inside it is walkable); the castle interior is a separate level loaded behind the fade. Through its doors you see a flat picture of the corridor; re-render it with `tools/preview/castle_view.tscn` if the corridor changes.
- **The map's hands are simple shapes** (gloved thumbs over the sheet, palms behind it). Fine for a few seconds on screen; real first-person hands would need a model.

### Characters
- **The current NPCs are static models on a code skeleton.** Parts are rigid (no skin weights), so elbows, knees and the waist bend as hinged pieces, and long clothing is split into panels that swing. Good enough at a distance; visible up close. Meshy-rigged, skinned models fix this.
- **Face animation is text-timed, not audio lip-sync.** The face plays a looping talk clip for as long as the line is on screen (the emphatic clip for lines with "!"). There is no voice audio, so there's nothing to sync visemes to yet.
- **Heavy character models.** The king is about 200k triangles with a 4096x2048 texture, which is a lot for one NPC. Meshy remesh to 30k-50k triangles is planned for the new models.
- **The Regent's idle keeps his arms a little away from his body.** The A-pose model is animated by Meshy's generic idle, which holds the hands slightly out. Check in the playtest; a different idle clip costs 3 credits.
- **The Regent's hands are paler than his face** on the A-pose model (texture). Can be tinted later without a new model.
- ~~**The Regent's mouth doesn't open.**~~ Fixed 2026-11-29 (`tools/face_overlays.py`): the king, guards and cook have real eyelids and a mouth opening with teeth and tongue. Still not lip sync: the mouth follows the generic talk clips, not the words. The lids and mouth are painted overlay surfaces, so seen from far to the side (beyond about 60 degrees) they can look flat.
- **The Regent's fist is a blend shape, not finger bones.** Meshy's rig has no fingers, so `handClose_L` curls them all together (one pose, tuned for the goblet's stem). Individually posed fingers would need a finger rig in Blender. If he walks while holding the goblet, it hides until he stops.
- **The Regent's face is low-poly.** After the 51k remesh the face has few vertices, which is why the blend shapes are simple. A hero close-up could use a 60k-80k remesh.
- **Meshy's seated clips each sit somewhere else.** The build tool puts every seated clip's hips at the same place (0.62 m), so `sit_talk` (originally 0.74 m) sits lower than Meshy made it and his feet may dip into the floor in front of the throne. Check in the playtest.
- **Not tested in Godot yet.** `skinned_character.gd` parses and lints, and the model was checked with `inspect_glb.py` and rendered with `render_glb.py`, but nobody has run it in Godot. The head turn uses `SkeletonModifier3D` (Godot 4.3+).
- **Meshy guard: sword and shield offsets are calculated from the rig.** The shield rides on the left hand bone over the fist (2026-11-29, after DanielC saw it float beside the hand); tune with `"shield_grip"` and `"sword_belt"` in the look if it still looks off.
- **Meshy guard and cook idle is a held pose with breathing**, not a full idle animation (the library idle looked over the shoulder). A proper "stand at attention" clip would need a new Meshy action (3 credits each) if one fits.
- **All three Meshy guards share one face and body** (only the shield design differs). More guard variants would each cost about 49 credits plus clips.
- **The cook's work clip is a bend-and-pick-up**, because Meshy's animation catalog has no stirring or chopping motion.
- **Seated pose is hand-tuned to the throne.** The new Meshy throne was measured against the Regent's `sit_idle`/`sit_talk` clips (seat 0.72 m, king 0.04 m ahead of its centre). The old code-rig king was tuned for `royal_throne.glb`; on the new throne his forearms may not meet the (higher, wider) armrests.
- **The Regent's two seated clips put his feet at different heights.** `sit_idle` holds the feet about 12 cm higher than `sit_talk`, so the footstool (top 0.12 m) is a compromise: in `sit_talk` his boots dip a few centimetres into its cushion. Not tested in Godot yet.

### World
- **The study books are built from boxes** (about 70 books, each a few meshes). Fine for one room; if bookcases are wanted in many rooms, they should become one merged mesh or a Meshy model.
- **New hall architecture is untested in Godot.** Sizes and positions are worked out from the models' measured bounds; check that the pilasters sit flush on the walls, the beams meet in the middle, the door leaves clear the new arch, and the windows read well. Each piece is placed from `_hall_architecture()` in `castle_builder.gd`.
- **The new floor texture repeats visibly from high up** (one picture every 3-3.6 m). At eye level under torchlight it should be fine; if not, a second floor picture can be mixed in.
- **Meshy texture memory:** each architecture piece carries three 2048 textures (about 12 MB of files each). Fine for four pieces; if many more are added, shrink them to 1024.
- `wall_arch_4m.glb` is not used yet (meant for future outdoor walls).
- **Courtyard Meshy models (2026-12-10) are checked in cloud renders only.** No work loops: the smith stands at the anvil without hammering (no sparks), the fletcher sits without whittling, the quartermaster stands behind the counter instead of leaning on it. Collision boxes for the Meshy smithy, lean-to and shop are hand-placed from the models; walk round them in the editor. The Meshy portal's timber reads paler than the shale in daylight.

## Fixed
- 2026-11-28: Meshy access: threads now run in a cloud environment that allows `meshy.ai`, `api.meshy.ai`, `assets.meshy.ai`.
- 2026-11-28: the Crimson Regent was remeshed (1.14M to 41k triangles), rigged and animated in Meshy.
- 2026-11-28: the Regent's hands were welded to his robe and tore in gestures; rebuilt in an A-pose, now clean.
- 2026-11-28 (#10): ChatGPT's brief `MEDIEVAL_KINGDOM_PROJECT.md` and `CLAUDE.md` added to the project root.
- 2026-11-29: the king's hand stayed open round the goblet; it now closes into a fist round the stem.
- 2026-11-29: the king's goblet floated beside his hand; it is now gripped in his palm, reaches his lips when he sips and stays upright while he talks.
- 2026-11-28 (#9): the seated king's hands floated above the throne; his forearms now rest on the armrests.
