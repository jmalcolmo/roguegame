extends Control

## Meta upgrade shop: spends persistent gold on permanent tiered upgrades
## (see MetaUpgrades for the table). Rebuilds the whole grid after every
## purchase; the list is tiny so that stays simple and correct.

const LOAD_SCREEN_PATH := "res://scenes/load_screen.tscn"

@onready var grid: GridContainer = %Grid
@onready var gold_label: Label = %GoldLabel


func _ready() -> void:
	get_node("%BackButton").pressed.connect(_on_back_pressed)
	_rebuild()


func _rebuild() -> void:
	gold_label.text = "Gold: %d" % Meta.gold
	for child in grid.get_children():
		child.queue_free()
	for upgrade in MetaUpgrades.UPGRADES:
		grid.add_child(_build_entry(upgrade))


func _build_entry(upgrade: Dictionary) -> PanelContainer:
	var id: String = upgrade["id"]
	var tier := Meta.tier(id)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(340, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	var header := Label.new()
	header.text = "%s  %s%s" % [upgrade["name"], "▰".repeat(tier), "▱".repeat(MetaUpgrades.MAX_TIER - tier)]
	header.add_theme_font_size_override("font_size", 18)
	box.add_child(header)

	var effect := Label.new()
	effect.add_theme_color_override("font_color", Color(0.6, 0.63, 0.72))
	if tier > 0:
		effect.text = "Now: %s" % MetaUpgrades.describe_tier(id, tier)
	else:
		effect.text = "Not purchased"
	box.add_child(effect)

	var buy := Button.new()
	if tier >= MetaUpgrades.MAX_TIER:
		buy.text = "MAXED"
		buy.disabled = true
	else:
		var cost := MetaUpgrades.cost_for(id, tier + 1)
		buy.text = "Next: %s — %d gold" % [MetaUpgrades.describe_tier(id, tier + 1), cost]
		buy.disabled = Meta.gold < cost
		buy.pressed.connect(_on_buy_pressed.bind(id))
	box.add_child(buy)
	return panel


func _on_buy_pressed(id: String) -> void:
	if Meta.buy(id):
		_rebuild()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(LOAD_SCREEN_PATH)
