class_name UpgradePool
extends RefCounted

## Static pool of in-run level-up upgrades. Each offered upgrade rolls a random
## tier (1..TIER_COUNT); the player's luck stat shifts the odds toward higher
## tiers. Upgrades can be taken any number of times. Add new upgrades by
## appending to UPGRADES and handling the id in apply().
##
## Tier odds: tier weight = TIER_WEIGHTS[i] + luck * LUCK_WEIGHT_PER_STEP * i,
## so luck adds nothing to tier 1 and the most to tier 5. At luck 0 the split
## is roughly 52/26/13/6/3 (%); at luck 5 it is roughly 15/16/25/20/24.
## All numbers are a first pass and are expected to be retuned.

const TIER_COUNT := 5
const TIER_NAMES: Array[String] = ["I", "II", "III", "IV", "V"]
const TIER_WEIGHTS: Array[float] = [52.0, 26.0, 13.0, 6.0, 3.0]
const LUCK_WEIGHT_PER_STEP := 6.0

## Per-upgrade values indexed by tier-1. "mult" entries are multipliers,
## "add" entries are flat additions.
const UPGRADES: Array[Dictionary] = [
	{"id": "attack_speed", "name": "Attack Speed", "kind": "mult",
		"tiers": [1.10, 1.16, 1.24, 1.34, 1.50], "template": "+%d%% attack speed"},
	{"id": "attack_damage", "name": "Attack Damage", "kind": "add",
		"tiers": [4.0, 7.0, 11.0, 16.0, 24.0], "template": "+%d attack damage"},
	{"id": "max_hp", "name": "Max HP", "kind": "add",
		"tiers": [15.0, 25.0, 40.0, 60.0, 90.0], "template": "+%d max HP (heals same)"},
	{"id": "hp_regen", "name": "HP Regen", "kind": "add",
		"tiers": [0.7, 1.2, 2.0, 3.0, 4.5], "template": "+%.1f HP per second"},
	{"id": "move_speed", "name": "Move Speed", "kind": "mult",
		"tiers": [1.07, 1.12, 1.18, 1.26, 1.38], "template": "+%d%% move speed"},
	{"id": "armor", "name": "Armor", "kind": "add",
		"tiers": [1.0, 2.0, 3.0, 5.0, 7.0], "template": "+%d armor"},
	{"id": "pickup_radius", "name": "Pickup Radius", "kind": "mult",
		"tiers": [1.15, 1.25, 1.40, 1.60, 1.90], "template": "+%d%% XP pickup radius"},
]


## Rolls a random tier weighted by `luck`. Returns 1..TIER_COUNT.
static func roll_tier(luck: float) -> int:
	var weights: Array[float] = []
	var total := 0.0
	for i in TIER_COUNT:
		var w: float = TIER_WEIGHTS[i] + maxf(luck, 0.0) * LUCK_WEIGHT_PER_STEP * i
		weights.append(w)
		total += w
	var pick := randf() * total
	for i in TIER_COUNT:
		pick -= weights[i]
		if pick <= 0.0:
			return i + 1
	return TIER_COUNT


## Rolls `count` distinct upgrades, each with its own tier roll.
## Returned option dicts carry everything the menu and apply() need.
static func roll(count: int, luck: float) -> Array[Dictionary]:
	var pool := UPGRADES.duplicate()
	pool.shuffle()
	var result: Array[Dictionary] = []
	for i in mini(count, pool.size()):
		var upgrade: Dictionary = pool[i]
		var tier := roll_tier(luck)
		result.append({
			"kind": "upgrade",
			"id": upgrade["id"],
			"name": upgrade["name"],
			"tier": tier,
			"description": _describe(upgrade, tier),
		})
	return result


static func _describe(upgrade: Dictionary, tier: int) -> String:
	var value: float = upgrade["tiers"][tier - 1]
	match upgrade["kind"]:
		"mult":
			return upgrade["template"] % int(round((value - 1.0) * 100.0))
		_:
			if upgrade["template"].contains("%.1f"):
				return upgrade["template"] % value
			return upgrade["template"] % int(value)


static func apply(option: Dictionary, player: Player) -> void:
	var stats := player.stats
	var id: String = option["id"]
	var tier: int = clampi(option.get("tier", 1), 1, TIER_COUNT)
	var upgrade := _find(id)
	if upgrade.is_empty():
		push_warning("Unknown upgrade id: %s" % id)
		return
	var value: float = upgrade["tiers"][tier - 1]
	match id:
		"attack_speed":
			stats.attack_speed *= value
		"attack_damage":
			stats.attack_damage += value
		"max_hp":
			stats.max_hp += value
			player.heal(value)
		"hp_regen":
			stats.hp_regen += value
		"move_speed":
			stats.move_speed *= value
		"armor":
			stats.armor += value
		"pickup_radius":
			stats.pickup_radius *= value
			player.update_pickup_radius()


static func _find(id: String) -> Dictionary:
	for upgrade in UPGRADES:
		if upgrade["id"] == id:
			return upgrade
	return {}
