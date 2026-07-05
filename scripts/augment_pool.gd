class_name AugmentPool
extends RefCounted

## Static pool of run-defining augments. Offered at level 2 and every 10 levels
## after (12, 22, 32...), REPLACING that level's normal upgrade menu. Stacks
## are tracked on the player (player.augments: id -> stack count); combat
## systems (weapon, projectile, player shield) read stacks live.
## All tuning constants are a first pass and are expected to be retuned.

# --- Split Shot: bullets split into fragments on impact -----------------
const SPLIT_FRAGMENTS := 2 # fragments per split
const SPLIT_DAMAGE_MULT := 0.5 # fragment damage relative to parent bullet
const SPLIT_ANGLE_RAD := 0.6 # fragment spread from the parent's direction
# Stacks = split chain depth: fragments of a depth-2 bullet split once more.

# --- Reactive Shield: on-hit shield, blocks all damage while up ---------
const SHIELD_DURATION := 2.0 # seconds the shield stays up once triggered
const SHIELD_BASE_COOLDOWN := 8.0 # seconds before it can trigger again
const SHIELD_COOLDOWN_REDUCTION_PER_STACK := 2.0 # per stack beyond the first

# --- Heavy Rounds: slower but harder-hitting bullets (per stack) --------
const HEAVY_DAMAGE_MULT := 1.40
const HEAVY_SPEED_MULT := 0.70

# --- Burst Fire: several shots per trigger pull (per stack) -------------
const BURST_EXTRA_SHOTS_PER_STACK := 2
const BURST_SHOT_GAP := 0.07 # seconds between shots inside a burst
const BURST_INTERVAL_MULT := 1.30 # attack interval penalty per stack

# --- Glass Cannon: more damage, less health (per stack, applied once) ---
const GLASS_DAMAGE_MULT := 1.45
const GLASS_HP_MULT := 0.75

const AUGMENTS: Array[Dictionary] = [
	{"id": "split_shot", "name": "Split Shot", "max_stacks": 3},
	{"id": "reactive_shield", "name": "Reactive Shield", "max_stacks": 3},
	{"id": "heavy_rounds", "name": "Heavy Rounds", "max_stacks": 3},
	{"id": "burst_fire", "name": "Burst Fire", "max_stacks": 2},
	{"id": "glass_cannon", "name": "Glass Cannon", "max_stacks": 3},
]


static func describe(id: String) -> String:
	match id:
		"split_shot":
			return "Bullets split into %d fragments on impact (%d%% damage). Stacks deepen the chain." % [SPLIT_FRAGMENTS, int(SPLIT_DAMAGE_MULT * 100)]
		"reactive_shield":
			return "Taking a hit raises a %ds shield that blocks all damage. %ds cooldown; stacks shorten it." % [int(SHIELD_DURATION), int(SHIELD_BASE_COOLDOWN)]
		"heavy_rounds":
			return "Bullets deal +%d%% damage but travel %d%% slower." % [int((HEAVY_DAMAGE_MULT - 1.0) * 100), int((1.0 - HEAVY_SPEED_MULT) * 100)]
		"burst_fire":
			return "+%d shots per burst, but +%d%% time between bursts." % [BURST_EXTRA_SHOTS_PER_STACK, int((BURST_INTERVAL_MULT - 1.0) * 100)]
		"glass_cannon":
			return "+%d%% attack damage, -%d%% max HP." % [int((GLASS_DAMAGE_MULT - 1.0) * 100), int((1.0 - GLASS_HP_MULT) * 100)]
	return ""


## Rolls up to `count` distinct augments the player can still stack.
## Returns an empty array if everything is maxed (caller falls back to
## normal upgrades).
static func roll(count: int, player: Player) -> Array[Dictionary]:
	var available: Array[Dictionary] = []
	for augment in AUGMENTS:
		if player.augment_stacks(augment["id"]) < int(augment["max_stacks"]):
			available.append(augment)
	available.shuffle()
	var result: Array[Dictionary] = []
	for i in mini(count, available.size()):
		var augment: Dictionary = available[i]
		var stacks := player.augment_stacks(augment["id"])
		result.append({
			"kind": "augment",
			"id": augment["id"],
			"name": augment["name"],
			"tier": 0, # augments have stacks, not tiers
			"description": "%s\n(stack %d/%d)" % [describe(augment["id"]), stacks + 1, augment["max_stacks"]],
		})
	return result


static func apply(option: Dictionary, player: Player) -> void:
	var id: String = option["id"]
	player.augments[id] = player.augment_stacks(id) + 1
	match id:
		"glass_cannon":
			player.stats.attack_damage *= GLASS_DAMAGE_MULT
			player.stats.max_hp *= GLASS_HP_MULT
			player.clamp_hp_to_max()
		"split_shot", "reactive_shield", "heavy_rounds", "burst_fire":
			pass # read live from player.augments by weapon/projectile/player
		_:
			push_warning("Unknown augment id: %s" % id)


## Shield cooldown for a given stack count (stacks >= 1).
static func shield_cooldown(stacks: int) -> float:
	return maxf(SHIELD_BASE_COOLDOWN - SHIELD_COOLDOWN_REDUCTION_PER_STACK * (stacks - 1), 2.0)
