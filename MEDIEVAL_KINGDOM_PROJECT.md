# Medieval Kingdom — Godot RPG

**Project handoff / shared art and engineering brief**  
Version 1.0 — 28 November 2026  
Working title only; final game name, lore, gameplay scope and target hardware remain undecided.

## 1. Purpose and current position

Continue the medieval game developed in the previous ChatGPT conversation without restarting asset design. The user uses Claude to create and modify actual Godot game files. ChatGPT has been used for art direction, reference images, 3D asset prototypes, animation scripts and ZIP deliveries. Meshy is now the preferred tool for producing realistic 3D geometry. The user will test assets in the actual game and provide feedback/screenshots.

The game already has a castle interior with stone walls, a red carpet, royal throne, heraldic banners, torches, guards, king and cook, and NPC conversation interactions. Screenshots show a throne room and a kitchen. Exact game code, scene tree, Godot minor version, repository and local paths have not been provided; inspect them before changing anything. The game is a Godot 4 3D project. Do not assume the working title is the game’s actual name.

### Critical decision

Stop iterating on the old procedural human geometry as the main route to realism. The user generated a much better-looking king in Meshy (The Crimson Regent), which should become the new baseline after optimization, rigging and in-engine validation. Keep the old working characters until replacements pass tests. Concept images are not finished assets. Never deliver a concept image alone when asked for a 3D model, nor claim a ZIP, mesh, animation or Godot test exists unless actually produced or verified.

## 2. Art direction — agreed requirements

- Grounded dark medieval realism, slightly grim and historically inspired; visual inspiration: Kingdom Come: Deliverance and The Witcher 3, not copies of their assets.
- Natural adult human proportions, lean to average builds, realistic faces, fingers and limbs. Avoid bulky, toy-like, tubular or stiff anatomy.
- Muted, weathered colors; believable cloth, wood, iron, leather, stone, wax and pottery. Royal materials can be richer while still fitting the world.
- Real geometry for silhouettes and fabric volume; PBR surface detail for weave, chainmail, scratches, pores and grain. Avoid projecting an illustration over crude shapes as a substitute for anatomy.
- Keep historical period flexible (roughly late-medieval inspired). Do not invent the kingdom name or story without approval.
- Avoid changing the approved style when optimizing models. Maintain a consistent human scale and material response under both neutral and warm torch lighting.

### Kingdom heraldry (approved)

A shield-shaped emblem with a diagonal red/orange field: upper-right deep red, lower-left burnt orange, separated by a diagonal descending from upper-left to lower-right in the viewer’s front view. A rugged light-colored mountain and golden sun at/behind its peak, with stylized rays. The original physical shield has a weathered dark metal border and rivets. The same design should appear on guards’ shields and badges, royal clothing, flags, hanging banners, carpets and throne details. Use the approved source artwork instead of regenerating inconsistent seals. On fabric, omit the physical metal border unless intentionally depicting a shield-shaped patch.

## 3. Principal characters

### King — highest priority

- Mature, stern, bearded male; realistic face and connected neck; gold crown with red/green gemstones.
- Burgundy robe with restrained gold embroidery, dark red cloak with golden trim and kingdom heraldry; cream or fur-like shoulder mantle, leather belt, dark trousers and realistic brown leather boots.
- Natural standing posture and seated throne pose: pelvis on seat, feet supported, knees and ankles bent naturally, forearms resting on armrests when appropriate; cloth should drape over legs and not intersect throne or boots.
- Prior in-game defects: floating/pasted-on face, mismatched skin colors, stiff hands and fingers, rigid arms and legs, tube-like boots, flat/drawn clothing, floating arms when seated. Do not repeat these.
- Meshy baseline: **The Crimson Regent**, https://www.meshy.ai/s/nRZiqu . User exported `Meshy_AI_The_Crimson_Regent_20261128_texture.glb`. Previous inspection reported about 1,143,984 triangles, 650,530 vertices, 42.9 MB and 1.90 m in assumed meter units; color, normal and metallic/roughness textures; no skeleton, facial blend shapes or animations. Recheck the binary before relying on these figures. User-approved direction, not yet approved for production use. Share page listed CC BY 4.0; verify attribution and rights for the exact export and its inputs before distribution.
- First try auto-rigging a remeshed version; if limbs or cloak fuse or deform, generate a clean full-body A-pose reference (arms 30–45 degrees away from torso, feet apart, relaxed separated fingers, cloak behind arms, no throne, plain background). Preserve the face and royal design.
- Target initial remesh around 30k–60k exported triangles (or ~15k–30k quads if triangulated); higher detail is acceptable for hero closeups if profiling supports it. Keep original high-poly source unchanged.

### Royal guards

- Lean/average realistic male soldiers; close-fitting chainmail, linen coif and iron helmet, red/burgundy quilted tunic/gambeson, belt, dark leather gloves and boots. Exposed weathered face. Small kingdom badge.
- Equipped and unarmed versions. Shield must actually be held: left hand grasps grip; forearm rests against strap; shield follows hand/forearm bone or attachment socket. Avoid duplicate loose shields, clipping and bare floating hands.
- Gloves must match clothing and connect cleanly to sleeves. Prefer separate detachable equipment instead of permanently fused shield. Test idle and movement with shield equipped.
- Future variants: different faces/guards, equipment as needed; not yet requested as a fixed scope.

### Castle cook

- Mature, rugged working man with linen cap, rolled sleeves, brown vest/tunic, leather belt, worn trousers and boots, dirty cream apron with food grime and blood stains from kitchen work.
- Natural face/neck/hand skin tones; continuous wrists and forearms, natural fingers. Knife sheath and towel can be separate props.
- Preserve blood-stained apron; no unnecessary gore. Prior defects were disconnected hands, pasted-on face and incompatible skin tones.
- Optional future working animations (stirring, chopping) are suggestions, not completed features.

## 4. Animation and Godot technical contract

- Actual game assets: GLB/glTF 2.0 preferred, embedded PBR textures, real mesh and normals, predictable pivot/origin and scale. Godot uses Y-up; confirm forward orientation, import transforms and character height against existing game. A roughly 1.75–1.85 m human height is a starting target, not a universal hard limit.
- Character textures: 2K–4K when justified, albedo, normal and roughness/metallic; color textures sRGB, data maps linear. Avoid excessive mesh density and baked lighting in albedo. Verify textures, normals, topology, skin weights and material paths on export.
- Humanoid skeleton: inspect bone names and rest poses; use Godot humanoid retargeting where compatible. Check shoulders/elbows, hips/knees/ankles and wrists/fingers; use separate cloth/cape deformation or corrective shapes as necessary. Auto-rigging is not a guarantee of quality.
- Existing prototype speech clip names to preserve or map explicitly: `Talk_Calm`, `Talk_Normal`, `Talk_Emphatic`, `Idle_Blink`, `Mouth_Reset`, `SpeechMorphDemo`. These were simulated speech motions, NOT phoneme-synchronized lip sync. Prior prototype face controls: jaw open, smile, lip pucker, blink, mouth widen. Do not assume new Meshy exports have them.
- Required new-character animation goals: standing idle, walking, conversational gestures, seated idle (king), seated talk (king), sit down, stand up. Angry/emphatic gesture useful. Optional clips are not confirmed available from Meshy; use closest suitable motion and inspect. Old king prototype also had `Body_Idle_Relaxed`, `Body_Seated`, `Body_Speech_Gesture`, `Body_Reset`.
- Facial animation: separate real jaw/viseme blend shapes (or facial bones) with modeled mouth interior, teeth/tongue as needed, plus blinking; ensure no holes or distorted beard. Meshy body rigging does not automatically deliver dialogue lip sync. Use Blender or another appropriate facial rigging tool; drive facial shapes independently of body state, then test with actual dialogue. True audio/phoneme lip sync is a separate feature from generic talking loops.
- Use AnimationPlayer/AnimationTree as appropriate and preserve existing NPC interfaces. Body and facial animations must be able to play simultaneously (e.g. independent blend-shape driver or filtered tracks). Do not overwrite imported scene internals blindly; use wrapper/inherited scenes where appropriate. Remove old manual limb posing only after replacement is verified.
- Props: origin on floor or sensible attachment point; doors pivot at hinge; separate gate leaves; collision appropriate to object; dynamic interactions must not rely solely on decorative mesh. Do not claim collisions or scripts are already implemented without checking.
- Wind: gentle breeze, changing wind/irregular ripples, strong gust. Randomize transitions about every 5–12 s with ~1 s smooth blending, independent speeds/phases; fixed attachment edge and moving cloth. Procedural shader alternative for many instances. Check animation looping, seams and silhouette. No need for expensive cloth simulation unless gameplay requires it.

## 5. Existing asset inventory / historical deliveries

The filenames below identify artifacts from the original conversation. They are not embedded in this document and may need to be downloaded again or uploaded from the user's local backups. Historical pack contents are based on conversation records; verify ZIP contents and actual GLB structure before use. Most old models were procedural prototypes and not tested inside Godot by the assistant. The user has imported some earlier assets and supplied screenshots; that does not validate every asset.

| Asset group | Previous filenames / packages | Current status |
|---|---|---|
| King Meshy source | `Meshy_AI_The_Crimson_Regent_20261128_texture.glb`, `crimson_regent_actual_preview.jpg` | Preferred new source; optimize, rig, facial work and test |
| King prototypes | `medieval_king.glb`, `medieval_king_polished.glb`, `king_max_polish_godot.zip`, `king_rigged_godot.zip` | Superseded visual direction; backup or animation-interface reference only |
| Guard prototypes | `medieval_guard.glb`, `medieval_guard_realism.glb`, `medieval_guard_v3.glb`, `medieval_guard_v4.glb`, `medieval_guard_v5.glb` | Replace with realistic Meshy workflow after king |
| King, guard, cook | `kingdom_cook_guard_king_talking.zip`, `kingdom_character_polish_godot.zip` | Historical facial clips, equipped/unarmed guard, cook; reported fixes still insufficient visually |
| Flags and banners | `kingdom_flag_collection.zip`, `kingdom_complete_asset_pack.zip` | Clean, worn, wind variants, horizontal flags and hanging banners; random wind controller/shader historically included |
| Castle environment | `castle_update_godot.zip` | Straight walls, battlements, arch, three barrels, three carpets and throne, plus older characters; preserve environment while replacing characters |
| Doors, furniture, kitchen and plants | `castle_provisions_godot.zip`, `castle_provisions_v2_godot.zip` | V2 latest historical prop pack, 41 models; use as baseline, not guaranteed production-ready |
| Torch | `weathered_medieval_castle_torch.png` | Approved visual concept: weathered wooden torch, dark iron wall sconce, flame; actual game already shows torches, source mesh not verified |

### Prop inventory to retain

Single wooden door, left/right big gate leaves and assembled double gate; kitchen and banquet tables; wooden chair, noble chair, stool, bench; red/green apple, pear, plum, grapes; carrot, onion, garlic, potato, cabbage; raw steak, roasted meat, chicken drumstick, sausage, fish; kitchen/table knives; wooden/ceramic plates and clay bowl; clay cup, wooden tankard, royal goblet; unlit, burning and partially melted burning candle; potted flower stages 1 blooming, 2 fading, 3 drooping, 4 withering, 5 withered. All five plant variants must share pot, origin and scale so game can swap them progressively. Existing interaction, flame animation and collision implementation is not confirmed.

### Reference art to upload if available

- `weathered_crimson_and_orange_sun_mountain_shield.png` — approved diagonal shield design.
- `medieval_king_character_asset_sheet.png`, `the_king_medieval_character_turnaround_sheet.png`, `medieval_king_character_reference_sheet.png` — king direction; crop a single consistent view for Meshy.
- `weathered_medieval_guard_in_chainmail.png`, `kingdom_guard_character_reference_sheet.png` — guard direction.
- `weathered_medieval_castle_cook.png`, `castle_cook_character_reference_sheet.png` — cook direction.
- `three_medieval_sun_banners.png`, `castle_walls_modular_asset_sheet.png`, `medieval_barrel_asset_collection.png`, `castle_carpet_asset_sheet.png`, `kingdom_throne_game_asset_turnaround.png` — environmental style.
- User's Godot screenshots showing face/hand/pose defects; latest screenshots take precedence over claims in old deliveries.

## 6. New production pipeline with Meshy

1. Approve a clean character reference (single full-body image; matching extra views if available). For props use clear isolated object views. No labels, throne or distracting scenery in a character input.
2. Generate textured 3D in Meshy (Image-to-3D or multi-view). Inspect front, side and back, silhouette, details, connected anatomy and material quality. Save original high-poly export.
3. Remesh to an appropriate polygon budget, preserve textures and visual detail. Check again; remeshing may lose fine details.
4. Run rigging check / auto-rig for characters. If it fails, revise input pose or repair topology. Check skeleton, weights, cloak and hands before adding motions. Props generally need no humanoid rig.
5. Generate or retarget appropriate body animations. Facial rig and visemes require a separate workflow. Preserve all source files and license information.
6. Export GLB, inspect structure and actual rendered mesh, and test in Godot under neutral and existing torch lighting. Verify actual animations, collision and attachment behavior. Do not present an AI concept render as a mesh render or in-game screenshot.
7. Package only completed/verified assets with version, manifest, exact install paths, integration notes and explicit unresolved limitations. Include actual preview when possible. Ask before costly repeated generations; never silently spend credits or expose API keys.

### Suggested initial Meshy prompt for a fresh A-pose king

Realistic late-medieval royal male character, mature stern bearded face, natural human proportions, ornate but restrained jeweled gold crown, burgundy embroidered wool robe, dark red cape behind arms, cream shoulder mantle, leather belt and brown worn leather boots. Full-body A-pose with arms angled outward 35–45 degrees, slightly separated fingers, feet shoulder-width apart, neutral expression. Natural fabric drape, realistic leather creases and detailed anatomy, grounded dark medieval game aesthetic, plain neutral background, no throne or extra objects. Use the approved mountain-and-sun heraldry reference. Not cartoon, stylized or bulky.

## 7. ChatGPT + Claude + Meshy collaboration

Recommended: the actual Godot directory (preferably a private Git repository) is the single source of truth for code and accepted assets. ChatGPT and Claude have separate conversations and project memories; creating similarly named projects does not merge them. No direct ChatGPT-to-Claude account connection or automatic synchronization has been established. Use shared files/repository and explicit handoffs instead.

### ChatGPT setup

- Create a project named `Medieval Kingdom – Godot RPG` and move the original conversation into it (chat menu > Move to project). Upload this Markdown file as a project source and the important approved references and Meshy GLB as needed, subject to plan/file limits.
- In project instructions: “Read MEDIEVAL_KINGDOM_PROJECT.md first. Follow the art direction and technical contract. Use actual Meshy/GLB assets where available; don't invent generation or testing. Keep the project handoff and asset manifest up to date.”
- Check Meshy availability in the Plugins directory. The official Meshy Codex plugin documentation says its plugin runs in ChatGPT Work and Codex, not ordinary Chat. Use a supported mode and authorize it if available. Meshy was not connected or confirmed usable in the original chat. If unavailable, use Meshy web exports manually or Claude Code integration instead. Do not assume the same integration is enabled in every mode or plan.

### Claude Code setup (preferred since Claude makes the game files)

- Put this file in the root of the existing Godot project, next to `project.godot`. Add a `CLAUDE.md` in that root containing `@MEDIEVAL_KINGDOM_PROJECT.md` and any existing repo-specific rules (merge, do not overwrite existing instructions). Open Claude Code in that folder. If using Claude web rather than Code, upload this document to a Claude Project as knowledge and separately provide access to the game files.
- Official Meshy plugin for Claude: https://claude.com/marketplace/plugins/meshy . Follow its installation/authorization steps. Alternative official Meshy MCP instructions: https://help.meshy.ai/en/articles/16102957-meshy-mcp-server-and-ai-coding-agent-setup . Node.js/API credentials may be needed for that alternative. Use provider instructions, verify credit costs, and keep secrets outside the repository and chat. Never put a real key into this handoff file.
- Claude should inspect existing scenes, paths, scripts and NPC behavior before replacing models. ChatGPT can provide art references, asset specs, generated models where an actual connected tool supports it, QA and integration advice. Claude Code can perform local integration and run Godot tests where installed. The user approves aesthetics and runs gameplay checks.

### Shared files and version control

Suggested layout only; adapt to existing paths instead of reorganizing the live project unnecessarily:

```
project.godot
CLAUDE.md
MEDIEVAL_KINGDOM_PROJECT.md
docs/ASSET_MANIFEST.md
docs/CHANGELOG.md
docs/QA.md
assets/characters/{king,guard,cook}/
assets/environment/{walls,doors,throne}/
assets/props/{furniture,kitchen,plants}/
assets/heraldry/
assets/reference/
scenes/
scripts/
```

For large binaries consider Git LFS and storage limits. Ignore `.godot/` import cache and secrets, not source textures/models. Never commit API keys. Keep raw high-poly sources in separate storage if appropriate. Use branches for replacement experiments; do not remove the last functioning character until approved. After each task update the manifest with asset ID, filename/path, version, triangle count, texture size, rig/animation names, license/source, status and test evidence. Update CHANGELOG with modifications and next task. If the two assistants cannot access the same repo, manually upload the current handoff and latest manifest to both; no implicit sync. Resolve differences before edits.

### First message to Claude Code

“Read MEDIEVAL_KINGDOM_PROJECT.md and existing project instructions. Inspect the Godot project without changing files first. Identify the king scene, its current model, dialogue and sitting animation code, and how the throne is positioned. Report paths, engine version and existing interfaces. Then propose a reversible integration of the remeshed/rigged Meshy Crimson Regent. Preserve existing gameplay and keep the old king as fallback. Do not substitute concept art for GLB or claim unrun tests passed. Ask before spending paid Meshy credits.”

## 8. Prioritized backlog and acceptance criteria

| Priority | Task | Definition of done |
|---|---|---|
| P0 | Establish project/repo workflow | Both tools use same brief; game tree and existing interfaces inspected; Meshy access confirmed or manual export workflow chosen |
| P0 | King production mesh | Remeshed or regenerated if necessary; full-body anatomy intact; believable materials; actual GLB loaded in Godot; user approves appearance |
| P0 | King body rig and throne pose | Standing/walking/seated clips behave naturally; hands rest correctly; no severe clipping or floating feet; existing dialogue works |
| P1 | King talking face | Jaw/viseme and blink controls independently animate without obvious seams; generic speech clearly distinguished from synchronized speech |
| P1 | Guard and cook Meshy replacements | Consistent look; natural connected wrists/skin, shield genuinely held, blood-stained apron retained; rig and dialogue tested |
| P2 | Improve other environment assets as needed | Preserve heraldry, scale, pivots and interactions; texture/geometry improve without harming performance |
| P2 | Expand NPCs/props and animations | Only after requested and agreed; avoid unapproved scope creep |

### QA checks for every delivery

- Confirm ZIP opens, all promised files exist, GLB structure and external dependencies are valid. Record exact tested filenames.
- Render actual mesh from front/three-quarter/back, plus close-up where needed; distinguish concept art, offline render and genuine in-game capture.
- In Godot verify scale, orientation, normals, textures, node paths, skin weights, animation playback, collision and current gameplay functionality as relevant.
- Check face/neck/wrist seams, fingers, shoulders, knees, feet, clothing, cloak and equipped shield from multiple angles and in animation.
- Compare under neutral light and actual game lighting; avoid overly dark materials. Verify performance on user's target hardware before declaring production readiness.
- Delivery includes README, changed GLBs and scripts/scenes only as appropriate, actual previews, manifest, known limitations and install/rollback steps. Do not claim a test was run if unavailable.

## 9. Current open questions and next action

The immediate next step is to obtain the user's actual Godot project folder/repository context through Claude Code, and remesh/rig the original Meshy king. Keep the unmodified Meshy source and old functioning scene. Inspect the new model in Godot before rebuilding guard and cook. Unknowns: game name/lore, current Godot minor version, target PC performance, actual project paths, exact current NPC animation code, Meshy plan/credits and whether the new model can auto-rig successfully. The user has not authorized any specific paid spend or external account connection in this handoff.

## 10. Official setup references (checked 28 November 2026)

- ChatGPT Projects: https://help.openai.com/en/articles/10169521-projects-in-chatgpt
- Claude Projects: https://support.claude.com/en/articles/9517075-what-are-projects
- Claude Code project instructions: https://code.claude.com/docs/en/settings
- Meshy Codex plugin (Work/Codex): https://docs.meshy.ai/en/webapp/plugins/codex/introduction
- Meshy Claude plugin: https://claude.com/marketplace/plugins/meshy
- Meshy MCP setup: https://help.meshy.ai/en/articles/16102957-meshy-mcp-server-and-ai-coding-agent-setup
- Meshy image-to-3D: https://docs.meshy.ai/en/webapp/image-to-3d
- Meshy animation and facial limitations: https://docs.meshy.ai/en/webapp/guides/animate
- Meshy API/AI integration: https://docs.meshy.ai/en/api/ai
- Meshy API pricing: https://docs.meshy.ai/en/api/pricing

End of handoff. Keep this document updated when major design or implementation decisions change.
