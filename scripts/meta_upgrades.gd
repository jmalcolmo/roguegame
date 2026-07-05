class_name MetaUpgrades
extends RefCounted

## Static table of permanent meta-shop upgrades bought with gold between runs.
## Each stat has MAX_TIER tiers; `totals` is the CUMULATIVE bonus granted at
## that tier (not per-tier increments), so applying is a single lookup.
## All numbers here are a first pass and are expected to be retuned.

const MAX_TIER := 5

## Gold cost to buy tier N (index N-1). Shared curve for most stats.
const STANDARD_COSTS: Array[int] = [25, 60, 120, 220, 400]
## Movement speed is the star stat: same curve, priced slightly higher.
const SPEED_COSTS: Array[int] = [35, 80, 160, 300, 520]

## Display order matters: this is the order the shop lists them in.
const UPGRADES: Array[Dictionary] = [
	{"id": "damage", "name": "Damage", "unit": "+%s attack damage",
		"costs": STANDARD_COSTS, "totals": [3.0, 7.0, 12.0, 19.0, 28.0]},
	{"id": "xp_gain", "name": "XP Gain", "unit": "+%s%% XP earned",
		"costs": STANDARD_COSTS, "totals": [0.10, 0.22, 0.36, 0.55, 0.80]},
	{"id": "xp_range", "name": "XP Pickup Range", "unit": "+%s px pickup range",
		"costs": STANDARD_COSTS, "totals": [20.0, 45.0, 80.0, 125.0, 180.0]},
	{"id": "max_health", "name": "Max Health", "unit": "+%s max HP",
		"costs": STANDARD_COSTS, "totals": [15.0, 35.0, 60.0, 95.0, 140.0]},
	{"id": "health_regen", "name": "Health Regen", "unit": "+%s HP/sec",
		"costs": STANDARD_COSTS, "totals": [0.5, 1.1, 1.9, 3.0, 4.5]},
	{"id": "move_speed", "name": "Move Speed", "unit": "+%s move speed",
		"costs": SPEED_COSTS, "totals": [20.0, 45.0, 80.0, 125.0, 180.0]},
	{"id": "armor", "name": "Armor", "unit": "+%s armor",
		"costs": STANDARD_COSTS, "totals": [1.0, 2.0, 4.0, 6.0, 9.0]},
	{"id": "luck", "name": "Luck", "unit": "+%s luck",
		"costs": STANDARD_COSTS, "totals": [1.0, 2.0, 3.0, 4.0, 5.0]},
]


static func entry(id: String) -> Dictionary:
	for upgrade in UPGRADES:
		if upgrade["id"] == id:
			return upgrade
	return {}


## Gold cost of buying tier `next_tier` (1-based) of `id`; -1 if invalid.
static func cost_for(id: String, next_tier: int) -> int:
	var upgrade := entry(id)
	if upgrade.is_empty() or next_tier < 1 or next_tier > MAX_TIER:
		return -1
	return upgrade["costs"][next_tier - 1]


## Cumulative bonus value granted at `at_tier` (0 -> 0.0).
static func total_for(id: String, at_tier: int) -> float:
	var upgrade := entry(id)
	if upgrade.is_empty() or at_tier < 1:
		return 0.0
	return upgrade["totals"][mini(at_tier, MAX_TIER) - 1]


## Human-readable effect string for a given tier, e.g. "+45 move speed".
static func describe_tier(id: String, at_tier: int) -> String:
	var upgrade := entry(id)
	if upgrade.is_empty() or at_tier < 1:
		return "—"
	var value: float = upgrade["totals"][mini(at_tier, MAX_TIER) - 1]
	if id == "xp_gain":
		return upgrade["unit"] % str(int(round(value * 100)))
	if value == floorf(value):
		return upgrade["unit"] % str(int(value))
	return upgrade["unit"] % ("%.1f" % value)


## Applies all purchased tiers onto a fresh PlayerStats at run start.
## `tiers` is Meta.upgrade_tiers (id -> tier).
static func apply_to_stats(tiers: Dictionary, stats: PlayerStats) -> void:
	stats.attack_damage += total_for("damage", int(tiers.get("damage", 0)))
	stats.xp_gain += total_for("xp_gain", int(tiers.get("xp_gain", 0)))
	stats.pickup_radius += total_for("xp_range", int(tiers.get("xp_range", 0)))
	stats.max_hp += total_for("max_health", int(tiers.get("max_health", 0)))
	stats.hp_regen += total_for("health_regen", int(tiers.get("health_regen", 0)))
	stats.move_speed += total_for("move_speed", int(tiers.get("move_speed", 0)))
	stats.armor += total_for("armor", int(tiers.get("armor", 0)))
	stats.luck += total_for("luck", int(tiers.get("luck", 0)))
