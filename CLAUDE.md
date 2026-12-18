# Survivor-like roguelike 3D — Godot 4.8 / GDScript

Solo indie project. Top-down 3D, fixed tilted camera, primitive-shape prototype, Vietnamese folklore theme (night watchman vs. ghosts). Runs last 10-15 min; difficulty scales by time and wave.

## Working with the user
- Always reply in Vietnamese. The user is new to Godot: explain briefly, no lectures.
- After a change, reply in 2-4 lines: what changed, how to test, what they should see. No code dumps; cite `path:line`.
- Before refactors or any change touching 3+ files: give a plan of at most 8 lines and wait for OK.
- The Godot editor is usually open: ask the user to save open scenes before you edit a `.tscn`. Prefer building nodes in code (existing project pattern).
- In-game text is Vietnamese. New tunables must be exposed in the F1 debug menu (`scripts/debug_menu.gd`).

## Token rules
- Locate with Grep/Glob first; Read only the line ranges you need in big files. Never read `.godot/`, `*.import`, binary assets.
- Do not re-read a file you just edited. Do not restate the user's request.
- Docs are not auto-loaded; read only when needed:
  - `docs/architecture.md`: systems, data flow, interfaces, conventions.
  - `docs/roadmap.md`: progress, next stages, design lessons.
  - `docs/design/*.md`: approved feature specs.
- Subagents only for noisy work:
  - `godot-tester`: after every code change, before saying a task is done.
  - `godot-reviewer`: once per finished feature, before committing.
  - `game-designer`: before a new system or roadmap stage.
  - `Explore`: only for searches across many files.
  - Never spawn a subagent for a 1-2 file task you can do directly.
- When a task is done: update progress in `docs/roadmap.md` (1-2 lines), then tell the user they can run `/clear`.

## Invariants (details in docs/architecture.md)
- Collision bits: 1 = bodies, 2 = water, 4 = solid terrain/obstacles. Player mask 1|2|4 (dash removes 1). Enemies mask 1|4, plus 2 when `floats = false`.
- All weapon damage goes through `player.deal_damage(enemy, base)`; `base` already includes `damage_mult`.
- Call `enemy.setup(...)` before `add_child`.
- UI is built in code (`hud.gd`). Pause via `get_tree().paused`; UI layers use `process_mode = ALWAYS`.

# Compact instructions
When compacting, keep: current goal, changed files, decisions, unresolved errors, next step. Drop file contents, logs and tool output.
