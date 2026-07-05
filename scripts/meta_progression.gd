extends Node

## Autoload ("Meta"): persistent cross-run state — gold, purchased meta upgrade
## tiers, and the selected cosmetic character. Saved to a ConfigFile in
## user:// so it survives between sessions. Every mutation saves immediately;
## the amounts of data involved are tiny.

const SAVE_PATH := "user://speed_roguelike_save.cfg"

## Purely cosmetic characters: same stats, different colors. A dedicated
## character-design pass is deferred to a separate project.
const CHARACTERS: Array[Dictionary] = [
	{"name": "Dash", "color": Color(0.30, 0.80, 1.00), "blurb": "Runs on static electricity."},
	{"name": "Wraith", "color": Color(0.70, 0.40, 1.00), "blurb": "Half here, half elsewhere."},
	{"name": "Cinder", "color": Color(1.00, 0.55, 0.25), "blurb": "Leaves scorch marks standing still."},
]

var gold: int = 0
## Meta upgrade id -> purchased tier (0 = not purchased, up to MetaUpgrades.MAX_TIER).
var upgrade_tiers: Dictionary = {}
var selected_character: int = 0


func _ready() -> void:
	load_save()


func add_gold(amount: int) -> void:
	gold += amount
	save()


## Returns purchased tier for a meta upgrade id (0 if none).
func tier(id: String) -> int:
	return int(upgrade_tiers.get(id, 0))


## Attempts to buy the next tier of `id`. Returns true on success.
func buy(id: String) -> bool:
	var current := tier(id)
	if current >= MetaUpgrades.MAX_TIER:
		return false
	var cost := MetaUpgrades.cost_for(id, current + 1)
	if cost < 0 or gold < cost:
		return false
	gold -= cost
	upgrade_tiers[id] = current + 1
	save()
	return true


func select_character(index: int) -> void:
	selected_character = clampi(index, 0, CHARACTERS.size() - 1)
	save()


func character_color() -> Color:
	return CHARACTERS[clampi(selected_character, 0, CHARACTERS.size() - 1)]["color"]


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "gold", gold)
	cfg.set_value("meta", "upgrade_tiers", upgrade_tiers)
	cfg.set_value("meta", "selected_character", selected_character)
	cfg.save(SAVE_PATH)


func load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return # first launch: defaults stand
	gold = int(cfg.get_value("meta", "gold", 0))
	var tiers = cfg.get_value("meta", "upgrade_tiers", {})
	if tiers is Dictionary:
		upgrade_tiers = tiers
	selected_character = int(cfg.get_value("meta", "selected_character", 0))
