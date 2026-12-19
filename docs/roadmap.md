# Roadmap

## Progress
- Done: stage 1 (movement, camera, chasing enemies), 2 (auto-fire, HP, XP), 3 (level-up, 3 enemy types, waves + elites, UI, stats screen, 4 weapons, 4 active skills, passives, VFX, unlocks, F1 debug menu), 3.5a (procedural world: lakes, rock fields, obstacles, border), 4 (win at 12 min, boss "Ma Chúa" every 5 min with telegraphed charge, chests from elites 30% / bosses 100% giving 1-3 random upgrades; also rebalance + themed HUD), gold + meta shop (gold drops from enemies/breakables/chests, 12 permanent shop items incl. +weapon/+passive slots, start screen; 4 default slots each, max 8, actives share weapon slots; new weapons Trống đồng / Phi tiêu tre / Rắc vôi; new passives Túi gấm / Kiếm trừ tà / Da đồng).
5a (global stats area/cooldown/amount/duration/proj speed/luck read by every weapon & active; Bùa phóng-only upgrades became global passives; HUD inventory slots; hordes at random times; quadratic enemy scaling; less gold from enemies, more from fewer breakables).
- Current: —
- Also done: 5d (reroll/skip/banish, 2 each per run, more via shop; banished ids in `player.banished`).
- Also done: 5c (8 evolutions in `player.EVOLUTIONS`: max-level weapon + paired passive, next chest evolves one; Bùa phóng needs Bùa nhân bản max).
- Also done: 5e (rarity tiers on passive cards via `player.roll_rarity()`, 6 trade-off items + curse stat, weapon tags `WEAPON_TAGS` with set bonuses `recompute_set_bonuses()`), plus distinct visuals per weapon/skill (helpers `Fx.glow_mat`, `Fx.pop_mesh`).
- Also done: main menu rework (`main_menu.gd`: menu hides in-game HUD, Esc pause menu, character select, collection via `SaveData.mark_seen`, 14 achievements in `SaveData.ACHIEVEMENTS` with toast in hud, settings in `settings.gd`). Shop + character now apply in `main.start_run()`.
- Also done: 5f (weapons `weapon_hat.gd` boomerang, `weapon_mirror.gd` rotating beams, active `skill_seal.gd` [F] slow via `enemy.apply_slow`, passives thorns/dodge via `take_damage(amount, source)`, 2 new evolutions).
- Also done: stage 6 polish (difficulty `SaveData.DIFFICULTIES` scaling `main.diff_hp/diff_dmg` + gold, shop unlock items for hat/mirror/seal via `SaveData.SHOP_UNLOCKS`, achievement gold rewards + 4 new, Stats page, end screen damage table from `player.damage_by` via `deal_damage(enemy, base, src)`).
- Also done: emoji icons `player.ICONS` / `player.icon(id)` in HUD slots (no names, tooltip), skill bar, level-up cards, chest, collection.
- Stage 7 (part 1) done: `sound.gd` (`Sound.play/music`, synthesized SFX + pentatonic music built in a worker thread, overridable by `res://sounds/<name>.ogg|wav|mp3`), fade transitions (`main.fade_then`), low-HP heartbeat, spawn puffs, bigger crits, caps on damage/speed/max_hp/magnet (bot runs showed max_hp stacking to 2000+).
- Also done: dash rework (min cd 2s, lv3 hit dmg, lv5 fire trail), per-item max levels 3-7 with final-level spike, slots 5→10 (weapons and passives), new firecracker/whip/stamp weapons + holywater [C]/clone [V] actives with evolutions, DPS-measured balance (band: L1 20-110, max 330-780, evolved 1000-1850 vs 40 dummies).
- Perf + HUD pass: enemies no longer physics-collide with each other (spatial-grid separation, F1 tunable), gems merge past 250 (F1), lower FX/damage-number caps, vsync uses MAILBOX; headless bench 240 enemies + 8 weapons 12.5→5.75 ms/frame. HUD compacted (no panels, small cells, 💀/🪙 icons, debug line only with F1 open). Note: Windows throttles unfocused Godot windows to 40 FPS on Duy's laptop, so measure headless.
- Synergy pass (scripts/synergy.gd): TFT-style traits on weapons+actives (7 tags incl. new Thủy/Âm hồn, tiers 2/4/6) and Mayhem-style passive sets (6 sets, tiers 2/4, new passives Dép mo/Diều sáo); HUD line shows active ones, Tab shows details. Heal nerf (regen 0.3, lifesteal 0.5% cap 4%, potion 25, Âm khí -30% heal from min 8). Late game: from min 8 faster/denser spawns + extra HP, double hordes after min 10, max 300 enemies. 6 new weapons: crossbow, fan, lotus, windbell, candle, urn (+evolutions). All tunables in F1.
- Look & content pass: UiStyle (scripts/ui_style.gd, procedural lacquer/paper/ink textures, fonts in fonts/ = Be Vietnam Pro + Dancing Script, OFL), menu backdrop with moon + lanterns, Graphics (scripts/graphics.gd: night env, glow, fog, player lantern light, fireflies, ground noise; quality setting Thấp/Vừa/Cao). Enemies share one ShaderMaterial (instance uniforms + rim). Cooldown cap 30% total (player.MIN_CD_MULT). New: 3 characters, 4 weapons (brush, dragon, staff, sickle), 2 actives (dragonform [Z], trap [G]), trait Mộc, set Trấn thủ + 4 passives.
- Projectiles stop at walls (player.is_blocked point query, layer 4); breakables join group "enemy" with stub props so every weapon breaks them (auto-aim skips them). Assets batch 1: assets/blender/build_characters.py (run Blender 4.5 headless) exports 7 low-poly characters to assets/models/characters/<id>.glb; player.set_model() swaps the capsule, faces move dir, red flash via overlay shader. Next batches: enemies, scenery, SVG icons.
- Assets batch 2: assets/blender/build_enemies.py exports ghost/wisp/buffalo/boss .glb with vertex colors; enemy.model_mesh() caches mesh per type (MODEL_OF), shared shader multiplies tint*COLOR, floating bob in vertex(), faces move dir. No measurable perf cost (300 enemies).
- VS-style scaling: min_alive_base/per_min top-up, count +1 per 2 min, hp_growth .18/accel .02, elite_hp_mult 5, boss_hp 1600 (+60% per later boss). Elites: orange base glow + red ground ring (elite_glow F1). Lotus raised above water (z-fight). Defensive nerfs: armor 6% (cap total 50% via MIN_DMG_TAKEN), regen .2, lifesteal .3%/cap 1% (ngai raises cap), max_hp +20, dodge 4%, Thần linh/Huyết mạch lower.
- Main menu redo: scripts/menu_scene.gd (SubViewport own 3D world: hero model + lantern light, wisps, đình, bamboo, moon); main_layer left-aligned calligraphy title + flat ink menu items (_ink_item), red seal bottom-right (character, gold, difficulty). Sub pages/pause keep the old centered panel with dim.
- UI overhaul Part A: UiStyle design system (Button = ink underline, "Primary" type variation = red seal, "Quiet", tile(), sheet()). Menu sub pages are full-height ink sheets docked left (characters docked right, menu_scene.focus shifts camera + spins hero), calligraphy _page_title, _fit_page + slide-in. Characters = list + detail + preview. shop_ui rewritten: 4 tabs, icon tiles with pips/price, detail + buy. Next: Part B (in-run HUD, level-up, chest, pause, end), Part C (SVG icons).
- UI overhaul Part B: theme panel = UiStyle.ink_panel (no gold lacquer). HUD: level in red disc seal, brush-stroke HP/boss bars (brush_fill), timer in moon disc, round skill slots with radial TextureProgressBar cooldown + key seal, choice_dim. Level-up = horizontal paper talisman cards (_talisman_card, keys 1-4, trait chips parsed from desc). Chest rows with seal icons, primary Nhận. End screen: 4 big stats, brush bar damage chart, button row. Pause = left ink sheet with run info.
- UI overhaul Part C: assets/blender/build_icons.py (plain python) writes 82 ink-badge SVG icons to assets/icons/<id>.svg; Icons.tex/rect (scripts/icons.gd) with emoji fallback. Used in HUD inventory, skill slots, kills/gold, level-up cards, chest, shop tiles/detail, collection. New icon = add an @icon function and rerun the script.
- VFX pass: fx.gd soft additive glow particles + shaders (area runes, ring, slash arc, ink streak, bolt, trail, hit flash, pop_node). Zones (aura/lime/lotus/holywater/trap/shield/seal) use Fx.area; sword/staff slash arcs, sickle = procedural C-blade mesh + wood handle, whip/brush streaks, lightning/clone bolts, trails on talisman/crossbow/dart/candle/sickle/hat/dragon. Fx.trails/hit_flashes off on quality Thấp + F1. 300 enemies: +0.1 ms.
- Asset batch 3: assets/blender/build_props.py -> assets/models/props/*.glb (pine, bamboo, banyan, rock, grave, haystack, lantern, shrine, well; vertex colors, origin at ground). world_gen._make_prop picks by weight (PROPS table, collision radius), vertex_color_is_srgb, old primitives as fallback.
- World + juice pass: HALF 90, bamboo hedge border (wall colliders), outside village scatter (multimesh per kind, no collision), water shader + SSR + lotus/reeds, grass/flower patches, rock cells = stacked rock.glb cliffs. evo_*.glb models (Models.evo), _evolve_fx pillar. Enemy appear/squash, damage number pop, gem bob+halo, camera look-ahead. Combo counter (hud) + SkyLantern event (main.sky_lantern_gap); tunables in F1.
- Weapon models: assets/blender/build_weapons.py -> assets/models/weapons/*.glb (forward = Godot -Z). Models.make(kind, size, tint, glow) in scripts/models.gd (glow>0 = unshaded). Used by orbit, drum (pop above head), dart, crossbow, hat, mirror, firecracker, stamp, fan (swing), windbell (bell at side), urn, brush, staff, sword, lotus, dragon (look_at path). Fx.pop_model helper.
- Folk audio pass done: `sound.gd` FM/pluck synth (mõ, chiêng, trống, chuông gió, đàn tranh), per-weapon/skill SFX, voice cap (`Sound.max_voices`, `MAX_SAME`, `IMPORTANT` may steal), all SFX + music prebuilt in worker; music = structured pentatonic phrases with sáo/đàn bầu/đàn tranh/trống cơm/mõ/chiêng. F1 "Âm thanh" section.
- Demo plan (7 batches, approved 2026-12-18): 1 cleanup, 2 new enemies + 2 bosses, 3 two new maps, 4 gameplay/HUD/visual, 5 content, 6 auto balance, 7 tutorial + .exe.
- Batch 1 done: 0 GDScript warnings; world_gen fine field (water_f/rock_f, 0.5 m, blur + noise wobble) drives shader mask, collision (_fine_rects), is_walkable and reeds; foam plane back (F1).
- Batch 2 done: enemy `ai` key (ranged/diver/hopper/bomber/splitter via `splits`, boss_water/boss_fox) in enemy.gd, `enemy_shot.gd` (distance-checked bullets), main.BOSS_TYPES shuffled per run, MINION_TYPES + main.spawn_minion(); 7 new models in build_enemies.py.
- Batch 3-4 done: `maps.gd` (3 maps, unlock by winning), `radar.gd` minimap/arrows, `events.gd` (rain/eclipse/procession), level-up push.
- Batch 5 done: weapons rice/conch/top/spike, skills gong [X]/incense [B], 6 paired passives, chars ngu_phu/muc_dong, 12 achievements (enemy.STAT_OF kill stats), per-map music via map "music" key + `Maps.battle_track()`.
- Batch 6 done: `tools/balance_bot.gd` (16-dir danger kiting bot; env BOT_SAFE = invuln first 2 min, BOT_OLD, BOT_DEBUG; run headless with `--fixed-fps 60` + override.cfg custom user dir). Finding: bot dies early, but past min 2 snowballs; tuned late_start 6, late_hp_accel 0.6, XP `xp_accel` 2.5 from lvl 10 -> wins at lvl ~50-58. Maps even.
- Batch 7 done: `tutorial.gd` (STEPS by time/level, setting "tutorial_done"), `main_menu.VERSION`, export_presets.cfg + `tools/build_exe.ps1` (no export templates installed: ships Godot runtime exe renamed next to DemNguyen.pck). Demo 0.9.0 complete.

## Stages
- 3.5b Gentle hills (optional; skipped for now — needs gravity and terrain snapping everywhere).
- 4 Boss, win condition (survive X minutes), chests dropped by elites and bosses.
- 5 Deep upgrade system (lessons below):
  - 5a Global stats every weapon reads (damage, area, cooldown, amount, duration, projectile speed, luck…). Must come before 5f.
  - 5b Limited slots (weapons + passive items); passive items with levels 1-5.
  - 5c Weapon evolution: max-level weapon + paired passive → open chest → evolved weapon.
  - 5d Reroll / Skip / Banish with limited uses; Luck gives a chance of a 4th choice.
  - 5e Weapon tags with set bonuses, rarity, trade-off items.
  - 5f New weapons, skills, items.
- 6 Meta-progression: currency, unlock shop, characters, main menu, collection.
- 7 Audio, polish, balance.

## Lessons from Vampire Survivors and Brotato
| Now | Problem | Fix |
|---|---|---|
| Multishot / fire rate only affect starting weapon | Upgrades lose value with other weapons | Global stats all weapons read (VS) |
| Passives stack, simple caps | No "item" feel, no evolution pairs | Passive items with levels (VS) |
| Unlimited weapons | Late runs all look the same | Limited slots (VS) |
| No long-term goal inside a run | No peak moment | Evolutions via chests (VS) |
| Fully random choices | No control over bad rolls | Reroll/Skip/Banish, Luck (VS) |
| Every upgrade is strictly good | No real decisions | Trade-off items, rarity (Brotato) |
| Weapons unrelated | No reason to build a direction | Tags and set bonuses (Brotato) |
- Batch 3 done: scripts/maps.gd (Maps.LIST: water/rock/obstacles/props weights/lotus/ground/fog/ambient/enemy weights/first_boss), world_gen.apply_map(), Graphics reads world.map, main.set_map() regenerates, SaveData won_maps + stat maps_won, menu page _show_maps.
- Batch 4 done: scripts/radar.gd (minimap from world fine field + edge arrows for groups chest/sky_lantern/boss), scripts/events.gd (rain/eclipse/procession; Enemy.global_speed_mult/global_xp_mult, main.spawn_rate_mult, minion 'Ma rước đèn' ai march + gold_drop), player.level_up_burst() on resume.
- 2026-12-18: Triệu hồi có mô hình + icon; màn trùm xuất hiện (boss_intro.gd); đêm 5 canh (night_cycle.gd); Cây bùa theo nhân vật trong Cửa hàng; chế độ Vô tận + bảng điểm.
- 2026-12-18: Tối ưu khựng khi sinh quái (instance uniform lệch thứ tự ở OUTLINE_SHADER), hoạt ảnh thủ tục người chơi/quái, gió lay cây cỏ, menu có lá rơi + sương.
- 2026-12-18: Thêm Đàn bầu, Lưới cá, Chùy xích; đổi cơ chế 6 vũ khí trùng (windbell chuỗi, staff đâm, lotus cánh, rice mìn, brush dấu mực qua meta ink_mark, sickle xoắn ốc).
- 2026-12-19: Juice (Fx.hitstop, Fx.splat, Sound.chain, rương hoạt cảnh), Miếu thờ (shrine.gd), intro phim nhựa/sét/vàng mã, icon thay emoji (Icons.TRAIT, Shop.STAT_ICON_ID).
- 2026-12-19: Gánh hàng rong (merchant.gd, Brotato-style reroll/lock), sửa lambda rương.
- 2026-12-19: I18n (i18n.gd: Translation tự viết, khớp mẫu %d/%s, tách đoạn), en.json; RING/AREA shader mới, spark_texture; rương vàng, bùa hút (pickup "magnet"), STREAK.
- 2026-12-19: thêm zh/ja/ko/es/ru (I18n.LANGS), i18n hiểu tiền tố từ + số; màn nhân vật đều ô; ngọc pha lê 3 bậc màu, bụi chân, hồn bay lên.
- 2026-12-19: menu_scene.focus_frac canh nhân vật xem trước; _fit_page đo lại sau 1 khung; Cài đặt > Dữ liệu: xóa tiến trình (_confirm 2 bước).
- 2026-12-19: InkPost (viền mực theo depth + bảng 12 màu + giấy), glow giảm, _rect_line vẽ tay, tile/ink_button dạng texture.
- 2026-12-19: rương máy xèng (hud chest_reel, _chest_fx, _ui_burst, _coin_fountain); cân bằng rương/gánh hàng/hút máu/cuối trận (late_dmg_accel, late_alive_per_min).
- 2026-12-19: chuẩn bị demo itch.io (icon, template, ảnh bìa, docs/itch_page.md), món Ăn hồn, nhạc Vô tận. Đã quét 9 nhân vật × 3 bản đồ × 7 ngôn ngữ không lỗi.
