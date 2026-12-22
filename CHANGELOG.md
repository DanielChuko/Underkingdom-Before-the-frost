# Changelog

Newest first. One entry per pull request or significant change.

## 2026-12-22: The smith, fletcher and quartermaster at work (`claude/project-thread-ybpzbv`)
- DanielC asked to improve the three. They stood or sat idle: Meshy has no clip for their work. No Meshy credits spent; the models are unchanged.
- **Work posed in code** (new `scripts/characters/work_motion.gd`, on for looks with a `task` in `data/characters.json`): the back bends and the arms and legs are solved to reach real points, on top of the Meshy clips.
  - **Smith** (`hammer`): five blows on a glowing bar he holds in tongs, then a pause to turn it. Sparks fly from the bar on every blow (`work_struck` signal, `smithy_sparks.gd`).
  - **Fletcher** (`whittle`): knife strokes along an arrow, then he lifts it and looks down the shaft. He now sits on top of the stool with his boots on the ground (he was sunk 16 cm into it, with the seat through his lap). The round gap in the workshop model's floor under the stool is covered.
  - **Quartermaster** (`lean`): leans on the counter on his arms and now and then wipes it with a rag. The counter goods moved aside to make room; he stands on the shop's floor instead of 6 cm in it.
- Their eyes stay on the work; the smith and fletcher look up when you come near, then only now and then.
- **Fixed for every Meshy character**: looking up and down was reversed (`HeadLook` in `skinned_character.gd`), so a face tipped up when it should look down at something and the other way round.
- Sparks are smaller (they were 2 cm squares up close).
- New `tools/preview/courtyard_work.tscn`: stills or film frames of the three at work, building only their workplaces (seconds instead of minutes); `print=1` lists joint positions headless.
- Checked in Godot 4.3 (cloud): stills from the front, side and close up, a film of each, the whole courtyard, and the headless courtyard flow test.

## 2026-12-10: The keep reads as a four-walled castle (`claude/project-thread-2pu25r`)
- DanielC: from the opening title the castle looked like one long wall. The keep had a front with two towers and a plain block behind it.
- **Added behind the front** (`_keep_enclosure` in `scripts/world/town_builder.gd`): round towers with slate cones at the two back corners (arrow slits facing out), battlements along both side walls and the back wall, lancet windows in those walls, a wall walk inside the parapets, two roofed ranges along the side walls and one along the back under steep slate roofs, and a square great tower in the middle rising above the corner towers, with its own battlements, windows, a slate pyramid roof and the kingdom's banner facing the town.
- Same keep in the Act 1 courtyard; the courtyard gets collision for the two new back towers (`_keep_collision`). The cutscene path, doors and gameplay are unchanged.
- `tools/preview/town_shots.gd` takes `orbit=20,-60,...` to film the opening title's orbit at given angles. Checked in Godot 4.3 (cloud): before/after from the title view, from the side and from behind; headless courtyard flow test re-run.

## 2026-12-10: Meshy Foreman, smith, fletcher, quartermaster, workshops and mine portal (`claude/project-thread-1typjy`)
- From ChatGPT's references (`assets/models/source/foreman_meshy/`, `assets/models/source/courtyard_meshy/`), with DanielC's go-ahead: image-to-3D, remesh (50k tris for people, 60k for buildings, 20k for the portal), rig and clips in Meshy. 330 credits (871 to 541).
- **Four townsfolk** (`assets/models/meshy/<name>/`, configs `tools/characters/<name>.json`, looks `foreman_meshy`, `smith_meshy`, `fletcher_meshy`, `quartermaster_meshy`): eyelids, mouth opening and fist shapes added by the build tool as for the guards and cook. The Foreman and the fletcher sit upright (the first frame of Meshy's "Sitting Answering Questions" held with breathing; Meshy's seated idle hunches over with a hand at the chin), and the Foreman gestures on the table while he talks. The smith and the quartermaster stand and breathe: Meshy has no anvil-hammering, whittling or counter-leaning clip (its "Heavy Hammer Swing" is a full-body sledge swing; kept in the smith's model as `work` but not used).
- **Workshops and portal** (`assets/models/props/smithy_meshy.glb`, `fletcher_workshop_meshy.glb`, `quartermaster_shop_meshy.glb`, `mine_portal_meshy.glb`; textures shrunk to 2048): fitted to the existing recesses and the tunnel from measured positions on the models. The game still adds the forge fire and light, the counter goods, the cockroach, the shop light and all collision. The smith stands behind the Meshy anvil, the fletcher sits on the Meshy stool, the quartermaster behind the Meshy counter (0.965 m).
- Switches in `scripts/world/courtyard_builder.gd`: `TOWNSFOLK := "meshy"` (or `"code"`) and `WORKSHOPS := "meshy"` (or `"code"`). Both default to the Meshy versions; the code-built ones are unchanged.
- `smithy_sparks.gd` only fires for the code-built smith's hammer cycle (it errored on a Meshy body).
- Checked in Godot 4.3 (cloud, software renderer): stills of the smithy, fletcher, shop, dig, Foreman and tunnel; the headless courtyard flow test passes (talk, sword check, into the dig).

## 2026-12-10: ChatGPT's cut hillside at the dig, Foreman reference (`claude/project-thread-1typjy`)
- **Hillside at the dig (by ChatGPT, edited in DanielC's game folder)**: the box-and-mound hill around the mine entrance is replaced by a continuous cut face of tilted shale beds (`_cut_hillside` in `scripts/world/courtyard_builder.gd`), with broken shale plates along the beds and loose pieces on the spoil heap, a rock lining either side of the tunnel, a full-height tunnel end wall, and knee braces with pegs on the portal timbers. Reviewed and taken unchanged.
- **Aligned by Claude**: the spoil-heap mound now sits just under ChatGPT's shale pieces (they were half buried) and uses the hill's rock material. Render checked in Godot (dig, desk, spoil heap, tunnel) and the headless courtyard flow test still walks the player into the dig.
- **Foreman reference (by ChatGPT)**: `assets/models/source/foreman_meshy/foreman_reference.png` (A-pose) and `meshy_prompt.md`. No 3D model yet; the Foreman is still the generated body.
- New preview cameras `dig_wide`, `hill_north`, `spoil` in `tools/preview/courtyard_shots.gd`.

## 2026-12-09: The courtyard outside the castle (`claude/project-thread-6fczf0`)
- DanielC added a "Courtyard" section to the script (new version of the script docx, uploaded 2026-12-09). Until now leaving the castle in Act 1 ended the slice; now it opens onto the courtyard, which the player walks.
- **Layout** (new `scripts/world/courtyard_builder.gd`, reusing the town builder's houses and keep): from the castle doors a dirt road runs straight between houses and splits right and left at a crossing street. Right: the market district, a dead end closed by houses. Left: the quartermaster's shop and the dig site. Invisible walls along the house fronts keep the player in the streets.
- **Smithy**: a plank canopy on posts, a stone forge with glowing coals, flames, a hood and chimney, bellows, a quench tub, the anvil on a stump with a glowing bar, and a rack of swords and kingdom shields. The smith hammers at the anvil; sparks fly on each blow (`smithy_sparks.gd`).
- **Fletcher**: a lean-to workshop; the fletcher sits on a stool sharpening an arrow, with a table of arrows (and a bucket of finished ones) beside him and a rack of bows behind.
- **Fire in the middle of the market street**: a stone ring, logs, flames, smoke, firelight, logs to sit on.
- **Quartermaster's shop**: a small building with a wide window, a propped-up shutter and a counter of fruit, vegetables and mugs; inside, shelves of sacks, crocks, cheese, bread, apples and onions, sausages and a ham, barrels and crates. The quartermaster rests on his elbows at the window. A cockroach runs along the counter once every two to three minutes (the first about half a minute after you arrive) (`cockroach.gd`).
- **The sword**: leaning on a barrel by the shop. E takes it ("You take your sword. Q sheathes or draws it."); it shows in first person, Q or 1 sheathes and draws it (`scripts/player/sword_view.gd`, new input action `weapon`).
- **The dig site**: an earth-and-rock hill with a timbered mine entrance and a tunnel going down, lit by a torch inside; picks, a spoil heap, a crate and a barrel; on the entrance's left a table with a big open ledger, a quill and inkwell and a candle, and the Foreman on his chair behind it.
- **The Foreman's dialogue** (new `data/dialogue/foreman.json`), word for word from the script. If the sword isn't drawn he adds "But I cannot let you pass with only your bare fists, now could I? Return with a sword and I shall let you in." and the entrance stays barred; talking again repeats that line until it is drawn. With the sword drawn he lets you through, and walking down into the mine ends the slice ("Casimir descends into the dig, towards the goblins..."), as the goblin encampment isn't written yet.
- The smith, fletcher and quartermaster have no lines in the script, so they have no talk prompt (`silent_npc.gd`).
- New looks `smith`, `fletcher`, `quartermaster`, `foreman` in `data/characters.json`, built in code (no Meshy model yet), with simple work loops in `humanoid.gd` (`task`: `hammer`, `whittle`, `lean`; `hand_prop`: `hammer`, `arrow`).
- Quest "Trouble at the Dig" has a new step after the sword: "Show the Foreman you are armed and go down into the dig".
- Script spelling: the Foreman's "You speak truth fiend" is written "friend" in the subtitle (taken as a slip; say if "fiend" was meant).
- Checked in Godot 4.3 (cloud, software OpenGL): 15 stills of the courtyard (`tools/preview/courtyard_shots.tscn`) and a headless run of the whole flow (`tools/preview/courtyard_flow.tscn`: Foreman without the sword, the pickup, Foreman with it, the bar opening, walking into the mine). No script errors. Not yet playtested by DanielC.
- No Meshy credits used.

## 2026-12-06: Opening title and the walk through the gates (`claude/project-thread-n5t034`)
- DanielC asked for a small cutscene for the opening screen and Casimir entering the gates. The scenario says: "A clip showing Casimir entering the gates and going straight for the small castle through a muddy path surrounded by medieval houses. The player gains control over Casimir when he is already in the castle." Until now that clip was a caption on a black screen.
- **Opening screen** (`main.gd` `_opening_title`): the game starts on a slow, endless drift of the camera around the walled town and its keep, with "UNDERKINGDOM / Before the Frost" and "Press any key to begin". A key or click fades to black and the prelude starts as before (map, "Looks like I've arrived!", the gate guard).
- **Through the gates** (`_through_the_gates`), after the guard's "Open the gate!": the guard turns to the gate, the two gate leaves swing open, and Casimir's view walks through the gateway and up the muddy street between timber-framed houses (head bob and sway, glances at the houses), dips to black, then climbs the steps to the keep between two door guards, looks up at the towers and banners, and the great doors open. Fade to black, and the player is in the castle as before. Cinema bars while it runs; Space skips it. About 35 seconds.
- **The town** (new `scripts/world/town_builder.gd`, built behind the gate in `gate_builder.gd`): a muddy street with wheel ruts, about 25 timber-framed houses (plaster, dark beams, jetties, shutters, slate or shingle roofs, chimneys, some smoking), barrels, crates, sacks, handcarts, fences, a well in the square, side and back town walls with the supplied wall pieces, and a small keep (round corner towers with slate cones, battlements, the Meshy archway and lancet windows from the hall, the kingdom's banners and shield, torches, oak double doors). No collision: only the camera goes there.
- The gate leaves now hang on hinge pivots (same models, same closed look). Trees outside the gate have rounded crowns instead of cones, the ground is larger, and the sky's lower half matches the haze, all because the opening shot looks down on them.
- New `scripts/cutscene/cinematic.gd` (smooth camera moves through points, walking bob, door swings, orbit, skip) and `scripts/cutscene/cutscene_overlay.gd` (title, cinema bars, skip hint, its own fade, drawn above the HUD; the HUD is hidden during the cutscenes). `hud.gd` is untouched.
- No new dialogue or subtitles; no voiced lines added. No Meshy credits. Gameplay unchanged once in the castle.
- **Update (DanielC's playtest, same day):**
  - The keep's doors open onto the castle's torch-lit corridor instead of the wall behind them: a picture of the real corridor (`assets/textures/cutscene/castle_corridor.png`, rendered from the prelude castle without NPCs by new `tools/preview/castle_view.tscn`) fills the passage, unshaded so the daylight doesn't touch it. The camera stops just short of the doors.
  - The "checks his map one last time" card is gone. Instead Casimir looks down at his travel map, held in gloved hands, with the gate out of focus beyond it. The route from Hollowmere inks itself in, dash by dash, up to the walled town with the kingdom's shield, a red ring pulses round it, then he lowers the map and lifts his head to the gate, says "Looks like I've arrived!", and the guard dialogue begins. New `scripts/cutscene/travel_map.gd` (map sheet with a bowing shader, route reveal, marker, breathing sway) and `tools/gen_map.py` (draws `map_albedo.png` and `map_route.png`: parchment, mountains, forests, river, lake, compass, folds; only Hollowmere is named, since the kingdom has no name yet).
- New `tools/preview/opening.tscn` plays the real game start with keys pressed automatically and saves every frame. Checked in Godot 4.3 (cloud, OpenGL, software): runs from the title to player control without script errors.

## 2026-12-05: The king, guards and cook move more naturally (`claude/project-thread-r8wr0v`)
- DanielC asked for more natural, realistic movement. Filmed in Godot first: standing guards and the cook stood dead still (their idle is held on one frame, because Meshy's idle clip swings the whole body round), and turning on the spot spun them on frozen feet.
- `scripts/characters/skinned_character.gd`, on top of every clip, no new models or credits:
  - **Life** (a skeleton modifier): slow breathing (chest and shoulders), irregular weight shifts from foot to foot with the pelvis dropping on the free side and the chest leaning back over the feet, and a little arm sway. The feet stay planted: a two-bone leg IK bends the knees to keep each foot where the clip put it. Full strength standing, about a third while talking, faded out while walking; seated he only breathes. Each character gets his own breathing pace, rhythm and a slightly different clip tempo, and starts his loops at a random point, so two guards never move in step.
  - **Stepping round:** turning quickly on the spot plays short walking steps at the pace of the turn instead of pivoting. Not while the king holds his goblet (it belongs to his standing clip and would vanish), so he turns as before.
  - **Gaze:** the head (with neck and a touch of upper spine) turns and now also tilts toward you when you're within 4 m, or 6 m in conversation, and moves on a smooth spring instead of a fixed-rate slide. Now and then he glances aside (often when alone, briefly in conversation), keeps his head mostly ahead while walking, and always has a slight drift.
  - Smoother cross-fades: into walking 0.3 s, back to standing 0.5 s, between talk gestures 0.45 s.
  - Sword and shield now follow the bones after these adjustments.
- New `tools/preview/motion.tscn`: films a look through stand, turn, walk and talk (`view=feet` for a close-up to check the feet stay planted). Checked for the guard, cook and king in Godot 4.3 (cloud, OpenGL).
- No dialogue, voice or gameplay changes.

## 2026-11-29: Real eyelids and an open mouth for the king, guards and cook (`claude/project-thread-r8wr0v`)
- DanielC saw patches of the face open and close when the Meshy characters blinked. Cause: Meshy heads are one textured surface with the eyes painted on and only about ten vertices round each eye, so the old `eyeBlink` shape dragged whole triangles of face texture (brows and cheeks) down over the eye. The talk shape had a second fault: `jawOpen` swung the chin the wrong way, pushing the lower lip up into the upper lip, and with no mouth inside nothing dark ever showed.
- New `tools/face_overlays.py`, used by `build_skinned_character.py` when the face config has `"lids": true` / `"mouth_overlay": true`. It adds a small second surface to each character, skinned to the Head bone:
  - **Eyelids:** a fine curved lid (24 x 12 vertices) per eye that follows the face just in front of the painted eye. Open, it is folded flat along the upper lash line and can't be seen; `eyeBlink` unfolds it down to the lower lash line like a real upper lid. Its colour is taken from that character's own skin round the eye, with a soft crease, darker toward the edge, and a lash line with lashes; the top and sides fade into the face. The skin itself no longer moves when blinking.
  - **Mouth:** a mouth opening (dark inside, upper teeth, tongue) lying on the band the jaw stretches. Shut, it is a flat line; `jawOpen` opens it exactly as far as the jaw drops the lower lip.
- `jawOpen` now drops the chin (`"jaw_fix": true`; older configs keep the old direction so they still rebuild byte for byte) at 6.5 degrees instead of 11/9, about 1 cm at full weight.
- Rebuilt `king_regent.glb`, `guard.glb` and `cook.glb` from the same Meshy downloads (the previous builds rebuilt byte for byte before the change, so nothing else in them changed: clips, cup grip, closed hands, centred hips are as before). The game's face player, clips and blend shape names are unchanged; no game code or gameplay changes. No Meshy credits.
- Checked in Godot 4.3 (cloud, OpenGL): new `tools/preview/faces.tscn` renders face close-ups at any blend shape weights, and `tools/preview/talk.tscn` films a character talking with the game's own face player.

## 2026-11-29: Subtitles match DanielC's scenario word for word (`claude/project-thread-widb68`)
- Why they differed: when the prelude was first built (PR 1), the scenario's lines were copy-edited for grammar and flow (for example "I have been noted about your arrival from the guards. I fear that you're enjoying your stay?" became "The guards told me of your arrival. I trust you're enjoying your stay?"). DanielC then recorded the voices by reading the scenario itself, so the voiced king lines no longer matched the subtitles.
- Every scripted line in `data/dialogue/gate_guard.json`, `king_prelude.json` and `king_act1.json` now uses the scenario's own words. Only spelling slips were fixed: fare -> fear (the recording says "fear"), baring -> bearing, starts -> stars, front -> frost, though -> thought, rid up -> rid us, Eye -> Aye, derestriction -> disposal (DanielC confirmed, as was parole -> peril), parole -> peril, plus apostrophes. Grammar is kept as written.
- The gate guard's shout stays "Open the gate!" (singular), as it is heard in the recording.
- Checked by transcribing all 18 voice clips with Whisper (small.en) and comparing them with the new subtitles. Lines the scenario doesn't have (the second gate choice with the University's seal, the king's directions to the dig site, his after-briefing remark) are unchanged.
- No gameplay changes; only the `text` fields changed (voice paths, choices and flow untouched).

## 2026-11-29: Table knives, Casimir's study and the sigil painting (`claude/project-thread-kol71s`)
- Built on the guard/cook branch (PR 14) with the throne and hall branch (PR 13) merged in, so it carries everything in DanielC's game folder.
- **Feast tables:** each table knife now lies to the right of its plate as the diner sees it, handle toward the diner and tip toward the middle of the table (DanielC asked; before, they lay across the bottom of the plate). The tankards moved a little further right so they don't touch the knives. Checked in a Godot render.
- **Casimir's study:** new `scripts/world/study.gd` with a hanging oak bookcase (boarded back, curved brackets, shelf lips, a cornice, leather-bound books with raised bands and gilt labels, a lying pile, a scroll, a leaning last book, an hourglass and a rolled map on top), a joined writing desk (breadboard ends, a drawer with an iron ring pull, turned legs on square blocks, H stretcher), loose written pages, and a carved back-stool with a studded leather seat, arched crest rail and finials.
- New seamless oak texture (`tools/gen_oak.py`, `assets/textures/oak_*` and `oak_v_*` for upright pieces) so desk, chair and shelves read as solid timber, not as the plank-floor texture.
- **The painting:** the blocky 48x36 pixel picture is now a painted landscape of the kingdom's sigil, the sun with wavy rays rising over the snowy peak, at 1024x768 with brushwork and a canvas normal map (`tools/gen_painting.py`, `assets/textures/painting_sun_peak_*`), in a moulded oak frame with a gilt slip, hung on a cord.
- `STUDY := "classic"` in `castle_builder.gd` brings back the old table, chair, shelf and picture.
- New `tools/preview/shots.tscn`: builds the castle in Godot and saves screenshots from fixed cameras (Godot now runs in Claude's cloud container with a software renderer).
- No gameplay changes.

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

## 2026-11-28: A new throne the Regent sits on properly (`claude/project-thread-kw725g`)
- The Regent sank into the old throne: its puffy cushion rose over his thighs and its arms were narrower than his elbows when he gestures. New Meshy throne (`assets/models/props/throne_regent.glb`): dark carved oak, flat crimson seat, wide flat armrests, the sun over the snowy peak carved and gilded on the crest. Reference by Meshy text-to-image (shown to DanielC first), then image-to-3D with 2k PBR textures and a remesh to 20k triangles.
- Sized to his clips, measured with `tools/render_glb.py`: scaled 1.15 wide, 0.72 deep so the seat is 0.72 m high, 0.86 m between the arms and 0.58 m deep. His legs now hang in front of the seat instead of inside it; a wider, lower footstool sits under his feet. The king's origin sits 0.6 m below the seat (the bodies' `SEAT_HEIGHT`), so the old king rig works on it too. Regent `sit_offset` 0.09 -> 0.12 so his hips rest on the seat, not 3 cm into it.
- New `tools/normalize_prop.py` puts a Meshy prop on the floor, centred and scaled, without touching its mesh.
- `THRONE := "royal"` in `castle_builder.gd` brings back the old throne. Meshy: 44 credits (reference 9, model 30, remesh 5), approved by DanielC.

## 2026-11-28: The king's hall dressed in stone and timber (`claude/project-thread-mwvyds`)
- The two pole flags beside the throne are now long banners hanging from iron rods on the far wall, either side of the great shield (DanielC asked). `THRONE_FLAGS` in `castle_builder.gd` brings the pole flags back.
- New castle stone: Meshy text-to-image made a wall and a floor texture; new `tools/make_tileable.py` evens their lighting, makes them repeat seamlessly and derives normal and roughness maps (`assets/textures/castle_wall_*`, `castle_floor_*`). Every castle wall and floor uses them; `CASTLE_SURFACES := "classic"` goes back to the old generated stone.
- New Meshy architecture (image-to-3D, smart topology, about 8k triangles and 2k PBR textures each) in `assets/models/architecture/`, placed by new `scripts/world/architecture.gd`: stone pilasters on the hall walls, three oak ceiling beams resting on carved corbels, a pointed stone arch around the hall doors and two lancet windows either side of it. `HALL_ARCHITECTURE := false` removes them.
- Meshy: 96 credits (6 reference images at 6, 4 models at 15), approved by DanielC.
- No gameplay changes.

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
