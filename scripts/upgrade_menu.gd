class_name UpgradeMenu
extends CanvasLayer

## Level-up choice UI, used for both tiered stat upgrades and augment offers.
## Runs while the tree is paused (process_mode is Always on this layer).
## Main pauses/unpauses; this only reports the chosen option dictionary.

signal upgrade_chosen(option: Dictionary)

@onready var title_label: Label = %TitleLabel
@onready var options_box: HBoxContainer = %OptionsBox


func open(new_level: int, options: Array[Dictionary]) -> void:
	var is_augment: bool = not options.is_empty() and options[0].get("kind", "") == "augment"
	if is_augment:
		title_label.text = "Level %d — AUGMENT! Choose one:" % new_level
	else:
		title_label.text = "Level %d! Choose an upgrade:" % new_level
	for child in options_box.get_children():
		child.queue_free()
	for option in options:
		var button := Button.new()
		button.text = _option_text(option)
		button.custom_minimum_size = Vector2(200, 110)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_on_option_pressed.bind(option))
		options_box.add_child(button)
	visible = true


func _option_text(option: Dictionary) -> String:
	var tier: int = option.get("tier", 0)
	if tier > 0:
		var stars := "★".repeat(tier) + "☆".repeat(UpgradePool.TIER_COUNT - tier)
		return "%s  [Tier %s]\n%s\n%s" % [option["name"], UpgradePool.TIER_NAMES[tier - 1], stars, option["description"]]
	return "%s\n%s" % [option["name"], option["description"]]


func _on_option_pressed(option: Dictionary) -> void:
	visible = false
	upgrade_chosen.emit(option)
