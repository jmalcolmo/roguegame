# Velocity — a dark speed roguelike

Built on the shared base engine (copied from `../jul3`, which stays untouched).
Godot 4.x, GDScript only. Core identity: movement speed starts slow and scales
hard through in-run upgrades and a persistent gold-funded meta shop; the camera
zooms out as you get faster.

## Run

Open this folder in Godot 4.x and press F5. Main scene is
`scenes/load_screen.tscn`. Flow: load screen → character select (cosmetic) →
run → game over (gold payout) → retry / shop / menu.

## Controls

- **WASD / arrow keys** — move
- **Mouse** — aim (weapon fires automatically)
- **Mouse wheel** — small manual zoom bias on top of the speed-driven zoom

## What's new on top of the base

- `scripts/meta_progression.gd` — autoload `Meta`: persistent gold, meta
  upgrade tiers, selected character. Saved to `user://speed_roguelike_save.cfg`.
- `scripts/meta_upgrades.gd` — 8 meta stats × 5 tiers (damage, xp gain,
  xp pickup range, max health, health regen, move speed, armor, luck) with
  cost/value tables in one place for retuning.
- `scripts/upgrade_pool.gd` — level-up upgrades now roll a tier (I–V); luck
  shifts tier odds upward (`TIER_WEIGHTS` + `LUCK_WEIGHT_PER_STEP`).
- `scripts/augment_pool.gd` — 5 stackable augments (Split Shot, Reactive
  Shield, Heavy Rounds, Burst Fire, Glass Cannon), offered at level 2 and
  every 10 levels after (12, 22, ...), replacing that level's normal menu.
- `scripts/camera_rig.gd` — zoom driven by current move speed (sqrt-eased
  lerp between `ZOOM_AT_LOW_SPEED`/`ZOOM_AT_HIGH_SPEED` across
  `SPEED_LOW`..`SPEED_HIGH`); placeholder curve, retune after playtesting.
- `scripts/enemy_spawner.gd` — no bosses; escalation via faster spawn ticks,
  bigger spawn counts, and per-minute enemy hp/damage/speed/xp growth. Spawn
  ring widens with player speed and is clamped inside the arena walls.
- New screens: `load_screen`, `character_select` (cosmetic only), `shop`
  (meta upgrades), all styled by `theme/ui_theme.tres` (dark pixel look).
- `PlayerStats` gains `xp_gain` and `luck`; `move_speed` starts at 120
  (deliberately slow).
- Gold: +1 per kill, +5 per level reached, paid out on death and persisted.

## Manual test checklist

1. **Load screen → run**: F5. You should see the dark "V E L O C I T Y"
   title. START RUN → character select → pick any runner → gameplay starts
   and your square matches the character's color.
2. **Slow start / camera**: at run start movement feels sluggish (speed 120,
   shown in the HUD) and the camera is close. Take a couple of Move Speed
   upgrades — the HUD speed number rises and the camera visibly zooms out.
   Mouse wheel still nudges zoom slightly.
3. **Tier rolls**: on a normal level-up (3, 4, 5...) the three choices each
   show `[Tier I..V]` with a star row. Most rolls are Tier I/II at zero luck.
4. **Augment at level 2**: the FIRST level-up (level 2) must be an
   "AUGMENT!" menu with augment choices instead of stat upgrades; the next
   one is at level 12. Each shows `(stack x/y)`.
5. **Augment behavior**: Split Shot → bullets burst into 2 smaller fragments
   on hit. Burst Fire → multi-shot volleys with a longer gap. Heavy Rounds →
   visibly slower bullets, bigger damage. Glass Cannon → max HP bar drops
   immediately. Reactive Shield → next hit shows a cyan ring for 2s during
   which you take no damage.
6. **Escalation**: by ~3–4 minutes spawns come noticeably faster and thicker
   and enemies take more shots to kill. No boss ever appears.
7. **Gold payout + persistence**: die. Game-over shows time/level/kills and
   "+N gold". Go to UPGRADE SHOP, buy a tier (button disables when you can't
   afford it), then CLOSE THE GAME COMPLETELY and relaunch: gold and bought
   tiers must still be there (save file: `user://speed_roguelike_save.cfg`).
8. **Meta effects in-run**: buy Move Speed tier 1 (+20) → next run starts at
   speed 140 in the HUD. Buy Luck tiers → tier IV/V rolls become common in
   level-up menus. Buy XP Pickup Range → gems fly to you from farther away.

## Retuning entry points

- Tier odds / luck: `UpgradePool.TIER_WEIGHTS`, `LUCK_WEIGHT_PER_STEP`
- Upgrade values: `UpgradePool.UPGRADES[*].tiers`
- Augment numbers & stack caps: constants at the top of `augment_pool.gd`
- Meta costs/values: tables at the top of `meta_upgrades.gd`
- Gold payout: `GOLD_PER_KILL` / `GOLD_PER_LEVEL` in `main.gd`
- Camera curve: constants at the top of `camera_rig.gd`
- Wave pressure: exports on `EnemySpawner`
