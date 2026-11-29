# Changelog

Newest first. One entry per pull request or significant change.

## 2026-11-29: Guards no longer jump aside when they start talking (`claude/project-thread-q47oqu`)
- Cause: the guard's third Meshy talk clip (`talk_3`, "stand and chat") was recorded with the hips 0.57 m off to one side. Talking picks one of three talk clips at random, so a guard sometimes slid sideways out of place for the length of the line and back. Nothing in the voice or dialogue code moved the NPC.
- New `"centre_hips"` step in `build_skinned_character.py`: listed clips are shifted (seen from above, height untouched) so their average hip position matches the idle. Used for the guard's and cook's talk clips; it moved the guard's `talk_3` by 0.57 m, the others by 1 cm or less.
- Checked the clip data of the cook and the king: their talk clips stay within 2 cm of the idle, so they did not have the jump. No credits, no code changes.

## 2026-11-29: Guard fixes from DanielC's playtest (`claude/project-thread-q47oqu`)
- Guards stood looking back over their shoulder: Meshy's library idle looks round. The idle is now held on its first, front-facing frame with slow breathing (new `"hold_still"` step in `build_skinned_character.py`, used for the guard and the cook). No credits.
- The shield floated beside the hand. It now rides on the left hand bone, centred over the fist and pushed out in front of it, so the hand is hidden behind it as if gripping (`"shield_grip"` in the look tunes it).
- Fixed a load error after the merge with the king's goblet code (two variables named `_props`).
- Checked in a real Godot 4.3 run in the cloud (xvfb, OpenGL): riding on the hand bone turned the shield flat, because the hand's own twist differs between rest and the idle. It rides on the forearm again, centred past the wrist over the closed fist; the render shows it upright with the fist behind it. The body no longer needs the Dialogue autoload to compile (looked up at run time).
- Closed hands: Meshy's rig has no finger bones, so the build tool now adds `handClose_L` and `handClose_R` blend shapes that curl the fingers into a fist (new `"hands"` step, used for the guard and cook). A guard's shield hand closes on its own; any look can list `"closed_hands"` (for example `["handClose_R"]` for a drawn sword, or the king's goblet hand once his model is rebuilt with the step).

## 2026-11-28: Meshy guard and cook, on trial (`claude/project-thread-q47oqu`)
- Meshy, 125 credits approved by DanielC: for each of the guard (from `weathered_medieval_guard_in_chainmail.png`) and the cook (from `Cook.png`) an A-pose reference made from DanielC's image (image-to-image, 9; the guard without weapons), a textured model (image-to-3D, 4K, 30), remesh to about 51k triangles (5), rig (5; guard 1.82 m with helmet, cook 1.76 m with cap; walk and run included) and clips at 3 each. Guard: `idle`, `talk_1` (right hand open), `talk_2` (hands open), `talk_3` (stand and chat). Cook: `idle`, `talk_1` (hands open), `talk_2` (right hand open), `talk_3` (hand on hip), `work` (bends over and picks something up; Meshy has no stirring or chopping clip).
- Built with `tools/build_skinned_character.py` (configs `tools/characters/guard.json`, `cook.json`) into `assets/models/meshy/guard/guard.glb` and `assets/models/meshy/cook/cook.glb`, with face shapes; blinking checked in renders. The build tool's eyelid shape now has an `eye_depth` limit so the guard's helmet brim doesn't blink with his eyes, and it prints where each face shape moved vertices.
- `skinned_character.gd`: looks can carry `"sword"` and `"shield"` like the old guards. The same sword and kingdom shield `humanoid.gd` builds now ride on the hips and left forearm bones of the skinned model. Optional `"work_clip"` plays when the character has stood still outside dialogue.
- New looks `guard_meshy`, `guard_patrol_meshy`, `gate_guard_meshy` (same shields as before) and `cook_meshy`. Switches, all off by default: `GUARD_MESHY` and `COOK_MESHY` in `castle_builder.gd`, `GUARD_MESHY` in `gate_builder.gd`. With the Meshy cook on, he stands 7 s at each corner of his round (`patrol_pause`, new in `npc.gd`, default unchanged at 1.5 s) so his work clip plays.
- No gameplay changes while the switches are off.

## 2026-11-29: The king closes his hand round the goblet (`claude/project-thread-qrg67o`)
- New `grips` step in `build_skinned_character.py`: a hand-tuned blend shape (`handClose_L`, the same name the guards' `hands` step uses) that curls the fingers round a held item and turns the thumb in over them. Meshy's rig has no finger bones, so this is how a Meshy hand closes.
- The goblet now sits in his fist: the stem runs through it, the base rests on his ring finger, the bowl sits above his forefinger. The `hold` step was re-run with the new grip, so the rim still meets his lips.
- `hand_props` entries take a `"grip"` blend shape that `skinned_character.gd` sets while the prop shows (his hand opens again when the goblet hides, e.g. while he walks).
- Checked in Godot 4.3 itself (cloud, software renderer): holding, sipping, talking and walking.

## 2026-11-29: The king's goblet is held in his hand (`claude/project-thread-qrg67o`)
- Fixed: the goblet floated beside the king's hand. It was pinned near his wrist, because Meshy's "Stand and Drink" raises an empty, palm-down hand under his chin, and a cup gripped in the palm couldn't reach his mouth. Now the stem lies across his palm with the bowl above his forefinger, at full size (`hand_props` in `data/characters.json`).
- New `hold` step in `build_skinned_character.py` (replaces `reach` for the king): while he sips, it turns his hand so the cup tips toward his face and bends shoulder and elbow (two-bone IK) so the rim rests on his lips. It uses the same grip numbers as the game.
- New `keep_arm` step: `talk_1_cup`, `talk_2_cup` and `talk_3_cup` are copies of the talk gestures with the left arm held at his chest, so the cup stays upright while he talks and he gestures with his right hand. `skinned_character.gd` reads them from the look's new `talk_clips` key.
- No new Meshy credits; no gameplay changes.

## 2026-11-28: The king drinks; sprint only while Shift is held (`claude/project-thread-qrg67o`)
- The Crimson Regent is now the default king (`KING_LOOK := "king_regent"`), after DanielC's playtest.
- Standing, he drinks from a goblet when you first meet him: Meshy's "Stand and Drink" clip (3 credits), with the arm bent by the new `reach` step in `build_skinned_character.py` so the cup reaches his lips (the library clip lifted it to his forehead). The goblet (`goblet_royal.glb`) sits in his left hand while he drinks and talks (`hand_props` in `data/characters.json`).
- Fixed: the player kept sprinting after Shift was released. Sprint now follows the Shift key itself (and every key and mouse event's Shift state), so a lost key-up (Alt+Shift language switch, Shift+Tab, alt-tab) can't leave it stuck; it also needs a movement key.

## 2026-11-28: The Crimson Regent rebuilt in an A-pose (`claude/project-thread-qrg67o`)
- The first Regent's hands were welded to his robe, so his gestures tore the hands. DanielC approved a rebuild (70 credits): an A-pose reference from his current look (image-to-image, 9), a new textured model (image-to-3D, 4K textures, 30), remesh to 51k triangles (5), rig at 1.85 m (5) and the same seven clips (21).
- `assets/models/meshy/king_regent/king_regent.glb` is now the A-pose Regent: clean hands and cape in every gesture, no cloth repair needed. Face shapes re-placed for the new head. The first version is kept as `assets/models/source/king_regent_v1.glb` (config `tools/characters/king_regent_v1.json`).
- `build_skinned_character.py`: the cloth repair and tear removal are now optional steps in the config.

## 2026-11-28: The Crimson Regent rigged and animated in Meshy (`claude/project-thread-qrg67o`)
- Meshy (31 credits, approved by DanielC): remeshed the Regent from 1.14M to 41k triangles, rigged at 1.85 m (with the bundled walk and run), and animated `idle`, `talk_1` (hands open), `talk_2` (right hand open), `talk_3` (left hand raised), `sit_down`, `sit_idle` (chair sit, male), `sit_talk` (sitting, answering questions).
- New `tools/build_skinned_character.py` (config `tools/characters/king_regent.json`) turns the Meshy downloads into one game file, `assets/models/meshy/king_regent/king_regent.glb`: it moves robe and cape weights off the arms (Meshy had skinned them to the arms, so they flew out like wings), removes the triangles that welded the hands to the robe, adds the `jawOpen`, `mouthWide` and `eyeBlink` blend shapes, puts the seated clips' hips in one place, and merges all nine clips.
- New `tools/render_glb.py` renders any GLB (posed at a clip time, with blend shapes) to a PNG for checking without Godot.
- New `scripts/characters/skinned_character.gd`: a drop-in body for skinned models (same interface as `humanoid.gd`): idle/walk by real speed, talking gestures while a line is on screen, seated idle and talk, head turns toward the player, face clips from `king_regent.face.json`.
- New look `king_regent` in `data/characters.json`; `greybox.npc()` builds a skinned body for looks with `"skinned"`. The king still uses the old look: `KING_LOOK` in `castle_builder.gd` switches him.
- No gameplay changes.

## 2026-11-28: Shared workflow with ChatGPT and Meshy (`claude/project-thread-uhbbc9`)
- Added the shared docs: PROJECT_STATUS.md, CHANGELOG.md, ASSET_REGISTRY.md, KNOWN_ISSUES.md, NEXT_TASKS.md, CHATGPT_HANDOFF.md, and `docs/MESHY_WORKFLOW.md` (Meshy to Godot pipeline and the Crimson Regent plan).
- Added `tools/inspect_glb.py`, which reports a model's meshes, blend shapes, skeleton, animations, textures and height, and warns about anything the game needs that is missing. Every new model is checked with it before it replaces a working one.
- Added ChatGPT's brief `MEDIEVAL_KINGDOM_PROJECT.md` and `CLAUDE.md` (with this repository's rules merged in); `Models/` (DanielC's local drop folder) is git-ignored.
- No gameplay changes.

## Earlier work (PRs #1 to #9, all open, stacked)
- **#9 `claude/dark-castle`:** darker fire-lit castle, the kingdom's own heraldry (DanielC's artwork), new torches, the cook, player movement, DanielC's polished King, Cook and unarmed Guard models with face animation, the second prop pack inside the castle and outside the gate, finished imported materials, the seated king's forearms resting on the throne.
- **#8 `claude/guard-model`:** DanielC's guard and king models on the animated rig.
- **#7 `claude/reference-look`:** painted faces, padded coifs, painted livery, wide belts.
- **#6 `claude/realistic-furniture`:** joiner-built furniture, guards in 13th-14th c. kit.
- **#5 `claude/grim-npcs`:** grim, realistic generated NPCs.
- **#4 `claude/detail-pass`:** rounded props; the castle exit moved to the entrance doors.
- **#3 `claude/npc-models`:** generated humanoids with walk, sit and talk animation.
- **#2 `claude/materials-lighting`:** generated textures, architecture, fire lighting.
- **#1 `claude/prelude-vertical-slice`:** the prelude vertical slice in Godot 4.
