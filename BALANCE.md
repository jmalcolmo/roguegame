# Velocity — Balance & Scaling Reference

Every tunable number in the game, where it lives, and how it scales. This is the
single source of truth for balance analysis. All values are the current
first-pass tuning and are expected to change.

Legend: **mult** = multiplier applied to the stat (stacks multiplicatively);
**add** = flat amount added; **px** = pixels; **s** = seconds.

---

## 1. Player base stats

Source: [`scripts/player_stats.gd`](scripts/player_stats.gd). These are the
values a run *starts* with, before any meta-shop bonuses are applied.

| Stat | Variable | Start value | Unit | Notes |
|---|---|---|---|---|
| Move speed | `move_speed` | **120** | px/s | The star stat. Deliberately slow at start. |
| Max HP | `max_hp` | **100** | hp | |
| HP regen | `hp_regen` | **0** | hp/s | Off until upgraded. |
| Armor | `armor` | **0** | flat | Subtracted per hit, min 1 damage taken. |
| Attack damage | `attack_damage` | **10** | dmg/hit | |
| Attack speed | `attack_speed` | **1.25** | shots/s | Interval = `1 / attack_speed` = 0.80s. |
| Pickup radius | `pickup_radius` | **80** | px | XP homing range. |
| XP gain | `xp_gain` | **1.0** | mult | Multiplies all XP collected. |
| Luck | `luck` | **0** | points | Shifts level-up tier odds up (§7). |

Derived / combat rules (source: [`scripts/player.gd`](scripts/player.gd)):
- **Damage taken** = `max(incoming - armor, 1.0)` — armor never reduces a hit below 1.
- **XP collected** = `ceil(gem_value * xp_gain)`.
- **HP regen** applied every frame while `hp < max_hp`.

---

## 2. Leveling & XP curve

Source: [`scripts/player.gd`](scripts/player.gd) (`xp_required()` + constants).

```
XP to clear a level = XP_BASE + level*XP_PER_LEVEL + level² * XP_PER_LEVEL_SQUARED
                    = 8 + level*6 + level²*2
```

| Constant | Value |
|---|---|
| `XP_BASE` | 8 |
| `XP_PER_LEVEL` | 6 |
| `XP_PER_LEVEL_SQUARED` | 2 |

Quadratic (vs. the base engine's flat linear `10 + level*5`), so leveling slows
as you climb. `xp_required(L)` is the cost to go from level L → L+1.

| Level (L) | XP for L → L+1 | Cumulative XP to *reach* this level |
|---|---|---|
| 1 | 16 | 0 |
| 2 | 28 | 16 |
| 3 | 44 | 44 |
| 4 | 64 | 88 |
| 5 | 88 | 152 |
| 10 | 268 | 912 |
| 15 | 548 | 3,050 |
| 20 | 928 | 6,232 |
| 25 | 1,408 | 11,760 |
| 30 | 1,988 | 19,952 |
| 40 | 3,448 | 46,200 |
| 50 | 5,308 | 89,700 |

Reference: the old linear curve reached ~level 140 in a 6-minute run for the same
XP that now reaches ~level 40.

---

## 3. Weapon & projectiles

Sources: [`scripts/weapon.gd`](scripts/weapon.gd),
[`scripts/projectile.gd`](scripts/projectile.gd).

| Value | Variable | Default | Unit | Notes |
|---|---|---|---|---|
| Fire interval | `stats.attack_interval()` | 0.80 | s | = 1 / attack_speed. Modified by Burst augment. |
| Projectile speed | `Projectile.speed` | **500** | px/s | Modified by Heavy Rounds. |
| Projectile lifetime | `Projectile.lifetime` | **2.0** | s | Despawns after this. Max range ≈ 1000px. |
| Projectile damage | set at spawn | = attack_damage × Heavy mult | dmg | |
| Aim mode | `aim_mode` | `CURSOR` | enum | Toggle with **Space** → `NEAREST` (auto-aim closest enemy). |

---

## 4. Enemy base stats & scaling

Source base: [`scripts/enemy.gd`](scripts/enemy.gd). Scaling:
[`scripts/enemy_spawner.gd`](scripts/enemy_spawner.gd).

Base (minute 0) enemy:

| Stat | Variable | Base value | Unit |
|---|---|---|---|
| Max HP | `max_hp` | **20** | hp |
| Move speed | `move_speed` | **90** | px/s |
| Contact damage | `contact_damage` | **8** | dmg |
| Damage interval | `damage_interval` | **0.8** | s (between contact ticks) |
| XP value | `xp_value` | **4** | xp |

**Compounding growth** (applied at spawn time based on elapsed minutes `m`):

```
max_hp         = 20 × hp_scale_per_min^m       (1.55^m)
contact_damage = 8  × damage_scale_per_min^m   (1.22^m)
move_speed     = 90 × speed_scale_per_min^m    (1.07^m)
xp_value       = ceil(4 × xp_scale_per_min^m)  (1.10^m)
```

| Variable | Value |
|---|---|
| `hp_scale_per_min` | 1.55 |
| `damage_scale_per_min` | 1.22 |
| `speed_scale_per_min` | 1.07 |
| `xp_scale_per_min` | 1.10 |

Enemy stats over time (per single enemy):

| Minute | HP | Contact dmg | Move speed | XP value |
|---|---|---|---|---|
| 0 | 20 | 8.0 | 90 | 4 |
| 1 | 31 | 9.8 | 96 | 5 |
| 2 | 48 | 11.9 | 103 | 5 |
| 3 | 74 | 14.5 | 110 | 6 |
| 4 | 115 | 17.7 | 118 | 6 |
| 5 | 179 | 21.6 | 126 | 7 |
| 6 | 277 | 26.4 | 135 | 8 |
| 8 | 666 | 39.3 | 155 | 9 |
| 10 | 1,601 | 58.5 | 177 | 11 |

> Note: HP compounds fastest (×1.55/min) specifically to keep pace with the
> player's *multiplicative* damage scaling. Damage/speed grow gently so late
> enemies threaten without instantly one-shotting.

---

## 5. Spawner (wave pressure, no bosses)

Source: [`scripts/enemy_spawner.gd`](scripts/enemy_spawner.gd).

| Value | Variable | Default | Notes |
|---|---|---|---|
| Base spawn interval | `base_interval` | 2.0 s | Interval at t=0. |
| Min spawn interval | `min_interval` | 0.2 s | Floor; reached ~7.5 min. |
| Interval decay | `interval_decay_per_30s` | 0.85 | Interval ×0.85 every 30s elapsed. |
| Seconds per +1 enemy | `seconds_per_extra_enemy` | 25 s | +1 to per-tick count each interval. |
| Max spawn count | `max_spawn_count` | 14 | Cap on enemies per tick. |
| Spawn ring distance | `spawn_distance` | 600 px | Base radius around player. |
| Ring reference speed | `RING_REFERENCE_SPEED` | 220 | Ring widens above this speed. |
| Ring max scale | `RING_SCALE_MAX` | 2.5 | Ring caps at 1500px. |
| Arena clamp | `arena_half_extent` | 1900 px | Spawns clamped inside walls. |

Formulas:
```
count(t)    = min(1 + floor(t / 25), 14)
interval(t) = max(0.2, 2.0 × 0.85^(t/30))
ring(speed) = 600 × clamp(speed/220, 1.0, 2.5), then clamped to ±1900 of player
```

Spawn pressure over time (theoretical max, assumes enemies persist):

| Time | Count/tick | Interval (s) | Enemies/sec |
|---|---|---|---|
| 0:00 | 1 | 2.00 | 0.5 |
| 1:00 | 3 | 1.45 | 2.1 |
| 2:00 | 5 | 1.04 | 4.8 |
| 3:00 | 8 | 0.75 | 10.6 |
| 4:00 | 10 | 0.55 | 18.3 |
| 5:00 | 13 | 0.39 | 33.0 |
| 6:00 | 14 | 0.28 | 49.3 |
| 7:00 | 14 | 0.21 | 68.0 |
| 7:30+ | 14 | 0.20 | 70.0 |

> ⚠️ **Perf watch:** ~50–70 enemies/sec after minute 6, combined with higher HP
> (they live longer), means hundreds can be alive at once. If FPS drops, lower
> `max_spawn_count` or add a global alive-enemy cap.

---

## 6. In-run level-up upgrades (tiered)

Source: [`scripts/upgrade_pool.gd`](scripts/upgrade_pool.gd). On a normal
level-up you pick 1 of 3; each option independently rolls a tier I–V (§7).
Repeatable any number of times.

Per-tier effect values (I → V):

| Upgrade | Kind | Tier I | Tier II | Tier III | Tier IV | Tier V |
|---|---|---|---|---|---|---|
| Attack Speed | mult | ×1.10 | ×1.16 | ×1.24 | ×1.34 | ×1.50 |
| Attack Damage | add | +4 | +7 | +11 | +16 | +24 |
| Max HP | add | +15 | +25 | +40 | +60 | +90 |
| HP Regen | add | +0.7 | +1.2 | +2.0 | +3.0 | +4.5 |
| Move Speed | mult | ×1.07 | ×1.12 | ×1.18 | ×1.26 | ×1.38 |
| Armor | add | +1 | +2 | +3 | +5 | +7 |
| Pickup Radius | mult | ×1.15 | ×1.25 | ×1.40 | ×1.60 | ×1.90 |

(Max HP also heals the same amount when taken.)

---

## 7. Tier-roll odds & luck

Source: [`scripts/upgrade_pool.gd`](scripts/upgrade_pool.gd).

```
tier_weight[i] = TIER_WEIGHTS[i] + max(luck,0) × LUCK_WEIGHT_PER_STEP × i
                 (i = 0..4 for tiers I..V)
```

| Constant | Value |
|---|---|
| `TIER_WEIGHTS` | [52, 26, 13, 6, 3] |
| `LUCK_WEIGHT_PER_STEP` | 6 |

Luck adds nothing to Tier I and the most to Tier V. Resulting odds (%):

| Luck | Tier I | Tier II | Tier III | Tier IV | Tier V |
|---|---|---|---|---|---|
| 0 | 52.0 | 26.0 | 13.0 | 6.0 | 3.0 |
| 1 | 32.5 | 20.0 | 15.6 | 15.0 | 16.9 |
| 3 | 18.6 | 15.7 | 17.5 | 21.4 | 26.8 |
| 5 | 13.0 | 14.0 | 18.3 | 24.0 | 30.8 |

(Luck 5 = fully maxed via meta shop. Higher luck is possible if more sources are
added later.)

---

## 8. Augments

Source: [`scripts/augment_pool.gd`](scripts/augment_pool.gd). Offered at
**level 2, then every 10 levels** (2, 12, 22, 32…), *replacing* that level's
normal upgrade menu (source: `FIRST_AUGMENT_LEVEL` / `AUGMENT_LEVEL_STRIDE` in
[`scripts/main.gd`](scripts/main.gd)). Pick 1 of 3. If every augment is maxed,
it falls back to a normal tiered menu.

| Augment | Max stacks | Constants (per stack unless noted) |
|---|---|---|
| **Split Shot** | 3 | Fragments `SPLIT_FRAGMENTS`=2, dmg `SPLIT_DAMAGE_MULT`=0.5×, spread `SPLIT_ANGLE_RAD`=0.6 rad. Stacks = chain depth. |
| **Reactive Shield** | 3 | `SHIELD_DURATION`=2.0s, `SHIELD_BASE_COOLDOWN`=8.0s, `SHIELD_COOLDOWN_REDUCTION_PER_STACK`=2.0s. |
| **Heavy Rounds** | 3 | `HEAVY_DAMAGE_MULT`=1.40× dmg, `HEAVY_SPEED_MULT`=0.70× projectile speed. |
| **Burst Fire** | 2 | `BURST_EXTRA_SHOTS_PER_STACK`=+2 shots, `BURST_SHOT_GAP`=0.07s between shots, `BURST_INTERVAL_MULT`=1.30× interval penalty. |
| **Glass Cannon** | 3 | `GLASS_DAMAGE_MULT`=1.45× dmg, `GLASS_HP_MULT`=0.75× max HP. |

Stacked effects (multiplicative where noted):

| Augment | 1 stack | 2 stacks | 3 stacks |
|---|---|---|---|
| Heavy Rounds — damage | ×1.40 | ×1.96 | ×2.74 |
| Heavy Rounds — proj. speed | ×0.70 | ×0.49 | ×0.343 |
| Glass Cannon — damage | ×1.45 | ×2.10 | ×3.05 |
| Glass Cannon — max HP | ×0.75 | ×0.5625 | ×0.4219 |
| Burst Fire — shots/volley | 3 | 5 | (cap 2 stacks) |
| Burst Fire — interval | ×1.30 | ×1.69 | (cap 2 stacks) |
| Split Shot — fragments on 1st hit | 2 | 2 (then each splits again) | 3 levels of chaining |

Reactive Shield cooldown by stack: `max(8 - 2×(stacks-1), 2)` →
1 stack = 8.0s, 2 = 6.0s, 3 = 4.0s (plus the 2s uptime before recharge starts).

---

## 9. Meta shop (permanent upgrades)

Source: [`scripts/meta_upgrades.gd`](scripts/meta_upgrades.gd). Bought with gold
between runs; 5 tiers each. **Totals are cumulative** (the full bonus at that
tier, not an increment). Applied to fresh stats at run start.

Cost curves:

| Curve | Variable | Tier 1 | 2 | 3 | 4 | 5 | Total to max |
|---|---|---|---|---|---|---|---|
| Standard | `STANDARD_COSTS` | 25 | 60 | 120 | 220 | 400 | 825 |
| Speed | `SPEED_COSTS` | 35 | 80 | 160 | 300 | 520 | 1,095 |

Per-stat cumulative bonus at each tier:

| Upgrade | Cost curve | Tier 1 | Tier 2 | Tier 3 | Tier 4 | Tier 5 | Unit |
|---|---|---|---|---|---|---|---|
| Damage | Standard | +3 | +7 | +12 | +19 | +28 | attack damage |
| XP Gain | Standard | +10% | +22% | +36% | +55% | +80% | XP earned |
| XP Pickup Range | Standard | +20 | +45 | +80 | +125 | +180 | px |
| Max Health | Standard | +15 | +35 | +60 | +95 | +140 | max HP |
| Health Regen | Standard | +0.5 | +1.1 | +1.9 | +3.0 | +4.5 | HP/s |
| Move Speed | Speed | +20 | +45 | +80 | +125 | +180 | move speed |
| Armor | Standard | +1 | +2 | +4 | +6 | +9 | armor |
| Luck | Standard | +1 | +2 | +3 | +4 | +5 | luck points |

Total gold to fully max **everything**: 7 × 825 (standard) + 1,095 (speed) =
**6,870 gold**.

Effect of a maxed Move Speed purchase: run starts at 120 + 180 = **300 px/s**
instead of 120.

---

## 10. Gold economy

Source: [`scripts/main.gd`](scripts/main.gd). Gold is paid out on death and
persists. Formula: `gold = kills × GOLD_PER_KILL + (level-1) × GOLD_PER_LEVEL`.

| Value | Variable | Default |
|---|---|---|
| Gold per kill | `GOLD_PER_KILL` | 1 |
| Gold per level reached | `GOLD_PER_LEVEL` | 5 |

Rough payout: a 6-minute run reaching level ~40 with a few hundred kills earns
on the order of **300–600 gold** — enough for ~1 mid meta upgrade per couple of
runs at first-pass costs.

---

## 11. Camera zoom (speed-reactive)

Source: [`scripts/camera_rig.gd`](scripts/camera_rig.gd). Zoom < 1 = zoomed out
(wider view). Curve: normalize speed, ease with sqrt, lerp the zoom.

```
t    = clamp((speed - SPEED_LOW) / (SPEED_HIGH - SPEED_LOW), 0, 1)
t    = sqrt(t)
zoom = lerp(ZOOM_AT_LOW_SPEED, ZOOM_AT_HIGH_SPEED, t) × bias
```

| Constant | Value |
|---|---|
| `SPEED_LOW` | 120 (fully zoomed in at/below) |
| `SPEED_HIGH` | 900 (fully zoomed out at/above) |
| `ZOOM_AT_LOW_SPEED` | 1.15 |
| `ZOOM_AT_HIGH_SPEED` | 0.42 |
| `zoom_speed` (ease rate) | 6.0 |
| Mouse-wheel `bias_step` | 0.08 |
| `bias_min` / `bias_max` | 0.75 / 1.5 |

Zoom at bias 1.0:

| Move speed | Zoom |
|---|---|
| 120 | 1.15 |
| 200 | 0.92 |
| 300 | 0.80 |
| 500 | 0.64 |
| 700 | 0.52 |
| 900+ | 0.42 |

---

## 12. Arena & grid

Source: [`scripts/arena.gd`](scripts/arena.gd).

| Value | Variable | Default | Unit |
|---|---|---|---|
| Map size | `map_size` | 4000 × 4000 | px (walls at ±2000) |
| Wall thickness | `wall_thickness` | 80 | px |
| Border width | `border_width` | 6 | px |
| Grid spacing | `grid_spacing` | 120 | px between lines |
| Grid line width | `grid_width` | 2 | px |
| Floor color | `floor_color` | (0.11, 0.11, 0.14) | RGB |
| Grid color | `grid_color` | (0.17, 0.18, 0.24) | RGB |
| Border color | `border_color` | (0.35, 0.40, 0.55) | RGB |

---

## 13. Characters (cosmetic)

Source: [`scripts/meta_progression.gd`](scripts/meta_progression.gd). No stat
differences — color/flavor only.

| # | Name | Color (RGB) | Blurb |
|---|---|---|---|
| 0 | Dash | (0.30, 0.80, 1.00) | Runs on static electricity. |
| 1 | Wraith | (0.70, 0.40, 1.00) | Half here, half elsewhere. |
| 2 | Cinder | (1.00, 0.55, 0.25) | Leaves scorch marks standing still. |

---

## 14. Persistence

Source: [`scripts/meta_progression.gd`](scripts/meta_progression.gd) (autoload
`Meta`). Saved as a `ConfigFile` at **`user://speed_roguelike_save.cfg`**.

Saved keys: `gold` (int), `upgrade_tiers` (id → tier dict),
`selected_character` (int). Saved immediately on every gold change, purchase,
and character selection. `gold` starts at 0 on a fresh save.

---

## Quick tuning index (where to change what)

| Want to change… | File | Symbol |
|---|---|---|
| Starting player stats | `player_stats.gd` | `@export` defaults |
| How fast you level | `player.gd` | `XP_BASE`, `XP_PER_LEVEL`, `XP_PER_LEVEL_SQUARED` |
| Enemy toughness curve | `enemy_spawner.gd` | `*_scale_per_min` |
| How many enemies / how fast | `enemy_spawner.gd` | `max_spawn_count`, `seconds_per_extra_enemy`, `min_interval`, `interval_decay_per_30s` |
| Base enemy stats | `enemy.gd` | `@export` defaults |
| Upgrade tier values | `upgrade_pool.gd` | `UPGRADES[*].tiers` |
| Tier odds / luck strength | `upgrade_pool.gd` | `TIER_WEIGHTS`, `LUCK_WEIGHT_PER_STEP` |
| Augment power & stack caps | `augment_pool.gd` | constants at top |
| Augment offer cadence | `main.gd` | `FIRST_AUGMENT_LEVEL`, `AUGMENT_LEVEL_STRIDE` |
| Meta costs & bonuses | `meta_upgrades.gd` | `*_COSTS`, `UPGRADES[*].totals` |
| Gold earned | `main.gd` | `GOLD_PER_KILL`, `GOLD_PER_LEVEL` |
| Camera zoom feel | `camera_rig.gd` | `SPEED_LOW/HIGH`, `ZOOM_AT_*` |
| Arena / grid | `arena.gd` | `map_size`, `grid_spacing` |
