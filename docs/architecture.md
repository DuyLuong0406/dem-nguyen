# Architecture

## Scenes
- `scenes/main.tscn` — Main (Node3D, `main.gd`): DirectionalLight3D, Camera3D (`camera_follow.gd`), SpawnTimer (autostart, timeout → `Main._on_spawn_timer_timeout`), Player (instance), CanvasLayer (`hud.gd`). Old `Floor` node removed; ground comes from `world_gen.gd`.
- `scenes/player.tscn` — Player (CharacterBody3D, group `player`): MeshInstance3D (capsule), CollisionShape3D, ShootTimer (timeout → `Player._on_shoot_timer_timeout`).
- `scenes/enemy.tscn` — Enemy (CharacterBody3D): MeshInstance3D (box 1×1×1), CollisionShape3D. Node names must stay default.
- `scenes/projectile.tscn` — Area3D + sphere. `scenes/xp_gem.tscn` — Node3D + small box, no physics.

## Scripts
| File | Role |
|---|---|
| main.gd | World creation, waves, difficulty (`get_multipliers()`), spawning, `ENEMY_TYPES`, `debug_*` helpers |
| player.gd | Movement, HP, XP, upgrades, weapons/skills, `deal_damage`, `get_stats`, starting weapon "Bùa phóng" |
| enemy.gd | Chase, obstacle steering, take_damage, die, drop gem, knockback |
| hud.gd | All UI in code under a themed `root` Control: HP/XP bars, timer + wave, kills, boss bar (`show_boss`), announcements, level-up, chest (`open_chest`), game over / victory (`show_victory`), stats (Tab), skill bar, red damage vignette. Level-ups and chests queue via `_show_next_or_resume()` |
| chest.gd | Chest pickup built in code; on touch calls `hud.open_chest` |
| pickup.gd | Gold / heal pickups (group `gem`), `Pickup.drop(parent, pos, kind, amount)` via preload |
| breakable.gd | Jars/lanterns (group `breakable`, layer 1); break on player touch or projectile hit; spawned by `main._update_breakables()` |
| shop.gd | `class_name Shop`: permanent upgrades stored in `SaveData.data["shop"]`, wallet = stat `gold`; `Shop.apply_to(player)` in `main._ready` |
| shop_ui.gd | Shop panel; opened from start screen or end screen via `hud._open_shop(from_box)` |
| debug_menu.gd | F1 / backtick menu, debug builds only, created by main.gd |
| world_gen.gd | Procedural map, created by main.gd |
| camera_follow.gd | Follow + shake (group `camera`) |
| projectile.gd, xp_gem.gd | Bullet; XP gem (group `gem`, `pull = true` → fly to player) |
| fx.gd | `class_name Fx`: `burst`, `ring`, `shake` |
| damage_number.gd | `class_name DamageNumber`: floating Label3D numbers |
| save_data.gd | `class_name SaveData`: `user://save.json`, stats, unlock checks, `ACHIEVEMENTS` (+`pending_achievements` toast queue), `CHARACTERS`, `seen` (collection), `settings` |
| main_menu.gd | CanvasLayer layer 20: main menu (hides `hud.root`), Esc pause, pages: characters, shop (own `shop_ui`), collection, achievements, guide, settings. `main.start_run()` / `main.go_to_main_menu()` |
| settings.gd | Static `apply(tree)`: audio buses Master/Music/SFX, fullscreen, vsync, max fps, shadows, 3D scale, `Fx.enabled`, `Fx.shake_enabled` |
| active_base.gd | `class_name ActiveSkill`: base for active skills |
| weapon_orbit/aura/lightning/sword.gd | Đèn lồng ma / Lửa thiêng / Sấm sét / Gươm khí |
| skill_dash/nova/shield/soul.gd | Lướt (Space) / Chuông thiêng (Q) / Khiên thiêng (E) / Thu hồn (R) |

Global stats (5a): weapons read `player.area(v)`, `player.cd(v)` (cooldown floor 40%), `player.dur(v)`, `player.pspeed(v)`, `player.amount_bonus`, `player.luck`; never cache them. Groups: `player`, `enemy`, `gem`, `chest`, `camera`, `hud`. Boss = enemy with `type["boss"]` (charge state machine in `enemy.gd`), spawned by `main.spawn_boss()`. Tunables as statics on enemy.gd: `elite_hp_mult`, `chest_drop_chance`. Cross-system calls prefer `get_tree().call_group("hud", ...)` and `Fx.shake(...)`.

## Damage flow
weapon → `player.deal_damage(enemy, base)` (crit, lifesteal) → `enemy.take_damage(amount, crit)` → damage number, `player.record_damage_dealt`, white flash → on death `die()` → gem drop, `player.add_kill(is_elite)` → `SaveData` stats/unlocks.
Player hit: `player.take_damage(amount)` handles `invuln_time`, `shield_time`, `god_mode`, `damage_taken_mult`, `revives`; death = slow-mo then `died` signal.
Contact/orbit/aura hits use distance checks, not Area3D (cheap with many enemies).

## Spawning and difficulty
`_spawn_enemy()` → `_find_spawn_pos()` (uses `world.is_walkable`) → `enemy.setup(type, hp_mult, dmg_mult, xp_mult, elite)` → `add_child`.
Multipliers by minute: hp +40%, dmg +15%, xp +20%. Wave = 45 s. Every 3rd wave: 20% elites (hp ×4, dmg ×1.5, xp ×5, size ×1.7, red tint).
`ENEMY_TYPES` fields: name, hp, speed, damage, xp, scale, color, min_wave, weight, floats (default true).
Scale enemies by scaling MeshInstance3D and CollisionShape3D, never the body.

## Upgrades (to be redesigned in stage 5)
- `player.GENERIC_UPGRADES`: `{id, name, desc, max?, needs_active?}`; effects in `apply_upgrade(id)` match.
- `player.WEAPONS`: id → `{name, kind: "weapon"|"active", desc, script}`. Holds skills too; name kept because debug menu uses it.
- Weapon/skill node interface: `player`, `weapon_name`, `level`, `max_level`, `upgrade()`, `next_upgrade_desc()`, `get_stats() -> [[label, value]]`.
- Active skills extend `ActiveSkill`: set `weapon_name`, `action_name`, `key_code`, `key_label`, `base_cooldown` in `_init()`; override `_setup/_tick/_activate`. Input actions auto-registered. Cooldown = `base_cooldown * player.cooldown_mult`.
- `get_upgrade_pool()` returns entries with `tag` and `weight` (new 3, weapon upgrade 2, other 1); ids `new_<id>` / `upgrade_<id>`. `hud._pick_choices()` picks 3 weighted.
- `player.get_stats()` → `{section: [[label, value]]}`; stats screen renders any section.
- Locked items listed in `SaveData.UNLOCKS` (lightning: best_wave 5, sword: 300 kills, soul: 10 elite kills).

## World generation (world_gen.gd)
120×120 map, 2×2 cells, `FastNoiseLite` (high → water, low → rock), rock border, flood fill from center turns unreachable cells into rock, row-merged rects drawn with MultiMesh + box colliders. Obstacles (tree/rock/grave) are StaticBody3D with cylinder colliders, clustered by a second noise. Radius 12 around origin always clear. API: `generate(seed)`, `is_walkable(pos, margin)`, `world_seed`, tunables `water_threshold`, `rock_threshold`, `obstacle_count`.
Enemy steering: on a head-on hit with a StaticBody3D, follow the tangent for 0.4 s (no navigation).

## Limits
`max_enemies` 250, `DamageNumber.MAX_ACTIVE` 80, `Fx.MAX_ACTIVE` 40.

## Code style
Tabs, static typing where practical. Dynamic member access through `Node3D`-typed vars (e.g. `player.take_damage(...)`) is intentional.

## Known limitations
Projectiles pass through obstacles; square lake edges; simple steering (heavy enemies can stick in U-shaped lakes → consider NavigationRegion3D for heavy enemies only); quitting mid-run may lose unsaved stats.
