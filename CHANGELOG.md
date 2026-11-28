# Changelog

Newest first. One entry per pull request or significant change.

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
