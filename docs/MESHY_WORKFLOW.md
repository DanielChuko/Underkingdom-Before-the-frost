# Meshy to Godot workflow

How a model goes from ChatGPT's design to a character in the game. Written for the king (the Crimson Regent) first; the guards and the cook follow the same steps.

## 0. Rules
- Concept images are never used in place of a 3D model.
- A working model is never replaced until its replacement has been inspected, integrated behind a switch and playtested by DanielC. The old files stay in the repo as backups (ASSET_REGISTRY.md, "Retired / backup").
- Claude estimates Meshy credits before any paid step and DanielC approves them.
- No API keys or credentials in the docs or in Git. Meshy sign-in happens in the browser; the credential stays in the Meshy CLI's own config outside the repo.

## 1. Design (ChatGPT, approved by DanielC)
Front and side reference images plus a short written spec: name, age, build, height, clothing layers, colours, materials, period. For anything that must animate:
- full body, standing in **A-pose or T-pose**, arms clear of the body, legs apart;
- hands open, fingers apart; face neutral, mouth closed, eyes open;
- long robes and capes that stop above the ankles, or split, so the legs can walk and sit;
- crown and jewellery sitting tight to the head (loose parts get skinned to the wrong bone).

## 2. Generate and texture (Meshy)
Image-to-3D from the front reference (multi-view if available), PBR textures on. Pick the most anatomically believable result. Remesh to about **30k-50k triangles** for an NPC (rigging accepts up to 300k faces, but the game doesn't need more). Texture size 2048 is plenty.

## 3. Rig (Meshy)
Rigging with `--height-meters 1.78` for the king (guards about 1.75, cook about 1.70). Download:
- `rigged.glb` (skinned mesh + skeleton),
- the bundled `walking.glb` (and `running.glb` if wanted).

## 4. Animate (Meshy animation catalog)
One animate task per clip, all on the same rig. For the king:

| Clip name in game | What it is | Notes |
| --- | --- | --- |
| `idle` | standing, breathing, slight weight shift | regal, calm |
| `walk` | from the rigging bundle | used for the walk to the crest |
| `talk_1`, `talk_2`, `talk_3` | standing talk with hand gestures | the game rotates between them |
| `sit_down` | stand to sit | optional; otherwise he starts seated |
| `sit_idle` | seated, breathing | forearms on the armrests are fixed in code |
| `sit_talk` | seated talk, small gestures | |
| `turn_l`, `turn_r` | turning on the spot | optional; code can rotate while playing `walk` slowly |

Rename each downloaded clip to the game name (filename `king_regent_<clip>.glb`). Guards will need `idle_guard`, `walk`, `talk_*`; the cook `idle`, `talk_*`, a working/chopping loop.

## 5. Face rig (Claude)
Meshy rigs the body only: no jaw bone and no blend shapes. The game's face system already expects blend shapes named `jawOpen`, `mouthWide`, `eyeBlink` and clips `Talk_Calm`, `Talk_Normal`, `Talk_Emphatic`, `Idle_Blink`, `Mouth_Reset` (see `humanoid.gd` and the `.face.json` files). Plan:
1. `tools/add_face_rig.py` finds the mouth, jaw and eyelid areas on the head from the skeleton's `Head` bone and the geometry, and adds the three blend shapes to the skinned mesh: the jaw and chin rotate down around the jaw hinge, the lip corners spread for `mouthWide`, the upper eyelids slide down over the eyes for `eyeBlink` (if the eyes are only painted on with no lid geometry, a thin skin-coloured eyelid is added and skinned to the head).
2. It writes the five clips as blend-shape tracks and a `.face.json`, exactly like the current models, so the dialogue code doesn't change.
3. If that isn't believable enough up close, the fallback is a manual face rig in Blender (for example ARKit-style shapes), exported with the same shape names.
Lip movement stays text-timed until the game has voice audio; then visemes can be driven from the audio.

## 6. Check (Claude)
Save the files under `assets/models/meshy/<character>/` and run:

```
python3 tools/inspect_glb.py assets/models/meshy/king_regent/*.glb
```

It must show: height about 1.78 m, a humanoid skeleton (hips, spine, neck, head, arms, legs), the expected clips, the face blend shapes (after step 5), sensible triangle and texture counts. Log the result in ASSET_REGISTRY.md.

## 7. Integrate (Claude)
- New `scripts/characters/skinned_character.gd`, a drop-in for `humanoid.gd` with the same interface the NPC code uses: `build(look_id)`, `pose` ("stand"/"sit"), `speed`, `speak(duration, text)`, `head`, `look_at_camera`. Inside: the model's `Skeleton3D` and an `AnimationTree` that blends idle and walk by real ground speed, switches to the seated states, layers the talking gestures on the upper body while a line is on screen, turns the head toward the player with a bone override, and plays the face clips.
- `data/characters.json` gets a new look `king_regent` with `"skinned": "res://assets/models/meshy/king_regent/king_regent.glb"` and the clip names. `scripts/world/greybox.gd` `npc()` builds a `skinned_character` for skinned looks and the current rig otherwise.
- `castle_builder.gd` picks the king's look from one setting, so switching back is one line. The old `king` look stays untouched.
- Seated: the hips go to the throne's cushion (0.6 m), forearms onto the armrests, feet onto the footstool, with small per-look offsets.
- Everything else about the king (dialogue files, the walk to the crest, turning to face the player, barks, quest flags) is unchanged, because it only talks to the NPC script.

## 8. Playtest (DanielC)
Checklist for each character:
- [ ] Prelude: the king stands in the hall, breathes, looks at you as you approach.
- [ ] Talking: the whole conversation plays; his mouth moves on his lines and is still on Casimir's; he blinks; gestures don't clip through the robe or crown.
- [ ] The walk to the crest and the turn back look natural (no foot sliding, no snapping).
- [ ] Act 1: he sits on the throne without sinking into it or floating; hands rest on the armrests; feet on the footstool.
- [ ] The Act 1 briefing plays seated; after it, talking to him gives his bark lines.
- [ ] Lit by the torches, the face reads and the materials look right (no shiny plastic, no black face).
- [ ] No errors in Godot's Output or Debugger panels.
Report what fails with a screenshot; Claude fixes it; then DanielC says "switch" and the new look becomes the default.

## 9. Godot version note
Godot 4.3 works for all of this. The head turn is a small `SkeletonModifier3D` (4.3+) in `skinned_character.gd`, so it works during any clip.

## 10. Architecture and textures (king's hall, 2026-11-28)
- **Static pieces:** a text-to-image reference (nano-banana-2, 6 credits, isolated object on a plain background, three-quarter view), then `image-to-3d --input-task-id <image task> --model-type smart-topology --target-polycount 8000 --should-texture true --enable-pbr true --texture-resolution 2k` (15 credits). `--remove-lighting` is not allowed with smart topology. Results come out about 1 unit tall and centred; `scripts/world/architecture.gd` records each piece's back face and scales it in the game.
- **Wall and floor textures:** a text-to-image "seamless tileable texture, flat orthographic, even lighting" picture, then `python3 tools/make_tileable.py <picture> <name>` writes `<name>_albedo/normal/rough.png` for `surfaces.gd`. Meshy's "seamless" pictures do not actually tile; the tool fixes that.

## 11. What we learned on the Crimson Regent (2026-11-28)
- **Doing it:** the Meshy CLI (`npm exec --yes --package=meshy-cli@0.4.0 -- meshy`), signed in with the device code DanielC approves in the browser. Prices (read 2026-11-28): remesh 5, rigging 5 (walk and run included), animation 3 per clip, image-to-3D with textures 30.
- **Pose matters most.** A model with its arms down and hands touching the robe comes out of the remesh as one welded surface. Meshy then skins the robe and cape to the arms, and every gesture drags cloth with it. `tools/build_skinned_character.py` repairs most of it (cloth weights back to the body, welds cut), but the hands still tear up close. Always generate characters in an A-pose with clear space between arms and body (step 1).
- **One build step.** `python3 tools/build_skinned_character.py tools/characters/<name>.json` turns the Meshy downloads (kept in `Models/characters/<name>_meshy/`, git-ignored) into the game file, adds the face shapes from landmarks in the config, merges the clips and seats the sitting clips' hips at one height. Check the result with `python3 tools/render_glb.py <glb> out.png --clip N --times 1.0` (add `--focus x,y,z,h` for a close-up, `--morph jawOpen=1`).
- **Closing a hand.** No finger bones either: a fist is a blend shape. `hands` (automatic, both hands, `handClose_L/_R`) or `grips` (hand-tuned in the hand bone's frame, with the thumb, for a held item); a `hand_props` entry's `"grip"` closes it while the prop shows, and `"closed_hands"` in a look keeps it closed.
- **Props in a hand.** Meshy's rig has no finger bones, and library clips are made for an empty hand. Pick the grip in the hand bone's frame (`tools/render_glb.py` close-ups), then use the same numbers in the builder's `hold` step (brings a cup to the lips: two-bone IK plus a hand turn) and in the look's `hand_props`. Gestures that swing the hand get a `keep_arm` copy that holds the arm still (e.g. `talk_1_cup`).
- **In the game:** a look with `"skinned"` gets `scripts/characters/skinned_character.gd`. Clip names it uses: `idle`, `walk`, `talk_1..3`, `sit_down`, `sit_idle`, `sit_talk`.

## 11. Guard and cook (2026-11-28)
- **Reference straight from DanielC's art.** Meshy image-to-image (`nano-banana-pro`, 3:4) turned the existing guard and cook images into clean A-pose references, the guard without weapons. Then image-to-3D with `--pose-mode a-pose`, remesh to 50k, rig (guard 1.82 m with the helmet, cook 1.76 m with the cap). No cloth repair was needed.
- **Weapons stay in code.** Generating the guard without his sword and shield keeps the rig clean; `skinned_character.gd` attaches humanoid.gd's own sword (hips bone) and shield (left forearm bone) from the look's `"sword"` and `"shield"` keys.
- **Eyelids and mouth:** add `"lids": true, "mouth_overlay": true, "jaw_fix": true` to the face config. The build adds real eyelids and a mouth opening (`tools/face_overlays.py`) instead of bending the painted face. Check them with `tools/preview/faces.tscn` (see the header of `faces.gd`).
- **Face landmarks** come from a front and side close-up render (`render_glb.py --focus`); for a helmet, set `"eye_depth"` (about 0.03 m) so the brim isn't pulled into the blink.
- **Closed hands:** add `"hands": {}` to a character's build config to get `handClose_L` / `handClose_R` fist shapes (fingers curl about three hinges toward the palm). In the look, `"closed_hands": ["handClose_R"]` closes a hand; a `"shield"` closes the left one.
- **Catalog gaps:** Meshy has no stirring or chopping clip; the cook's `work` clip is "Male Bend Over Pick Up" (action 276). Action ids used: idle 0, talk 313/314/309/56.
