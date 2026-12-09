# Medieval Kingdom — Claude Code project instructions

@MEDIEVAL_KINGDOM_PROJECT.md

- Read the imported project handoff and existing Godot project instructions first.
- Inspect actual game files, scenes and NPC interfaces before changes. Preserve working behavior and use reversible changes.
- Use Meshy for realistic 3D asset generation when an authorized integration is available. Ask before paid generation; never expose credentials.
- Prioritize the Crimson Regent king replacement, natural body/throne poses and facial dialogue, then guards and cook.
- Do not confuse concept images with actual GLBs. Verify delivered assets and report any unrun tests.
- Update docs/ASSET_MANIFEST.md and docs/CHANGELOG.md with real changes and QA evidence. Adapt paths to the existing project.
- If this repository already has CLAUDE.md, merge these rules instead of overwriting it.

## Repository rules (merged from the existing project setup)

- **Shared docs live in the project root**, as DanielC asked: `PROJECT_STATUS.md`, `CHANGELOG.md`, `ASSET_REGISTRY.md` (this is the asset manifest the handoff calls `docs/ASSET_MANIFEST.md`), `KNOWN_ISSUES.md`, `NEXT_TASKS.md`, `CHATGPT_HANDOFF.md`. The Meshy pipeline is `docs/MESHY_WORKFLOW.md`. Update them after every significant change.
- Engine is Godot 4.3+. Claude's cloud environment cannot run Godot; check scripts with `gdparse` (pip `gdtoolkit`), data with `python3 tools/validate_data.py`, models with `python3 tools/inspect_glb.py`. DanielC playtests every visual or animation change. Never report a Godot test as run unless DanielC ran it.
- Everything is original: no assets, emblems, layouts or textures from other games. DanielC's own models and artwork (and Meshy models DanielC generates) are used; anything else is generated in code.
- Story names are DanielC's: the game is "Underkingdom: Before the Frost", protagonist Envoy Casimir Vael of Hollowmere, the cult is "Akabir".
- Work goes on a new branch stacked on the latest PR; PRs are drafts; merge only when DanielC says "merge".
- After every update, write a project zip with `git archive` to the project's `downloads/` folder under a new, versioned file name (never reuse a name) and attach it to the reply.
- Content is data-driven: characters `data/characters.json`, dialogue `data/dialogue/*.json`, quests `data/quests.json`. NPC bodies implement the interface used by `scripts/world/npc.gd` (`build`, `pose`, `speed`, `speak`, `head`, `look_at_camera`); keep it when replacing a body.
- Originals and backups of supplied models go in `assets/models/source/` (not imported by Godot). DanielC's local model drop folder is `Models/` in their working copy; it is git-ignored.
- Dialogue and subtitle text is DanielC's scenario, word for word (latest: `/mnt/project-files/uploads/hearth/a4c237e6-024c-4e3b-a2fe-210a9610ff7c`, uploaded 2026-12-09, adds the courtyard; earlier version `f8e9283a-9798-4447-96bc-4d19a1d303fd`; both .docx). DanielC records voices by reading it, so never paraphrase or copy-edit a line; fix only clear spelling slips. New lines that the scenario doesn't have are fine, but ask DanielC for the wording first if they will be voiced.
