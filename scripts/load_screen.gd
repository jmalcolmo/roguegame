extends Control

## Entry screen: dark pixel-styled title leading into character select, the
## meta upgrade shop, or quit. This is the project's main scene.

const CHARACTER_SELECT_PATH := "res://scenes/character_select.tscn"
const SHOP_PATH := "res://scenes/shop.tscn"

@onready var gold_label: Label = %GoldLabel


func _ready() -> void:
	gold_label.text = "Gold: %d" % Meta.gold
	get_node("%StartButton").pressed.connect(_on_start_pressed)
	get_node("%ShopButton").pressed.connect(_on_shop_pressed)
	get_node("%QuitButton").pressed.connect(_on_quit_pressed)


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(CHARACTER_SELECT_PATH)


func _on_shop_pressed() -> void:
	get_tree().change_scene_to_file(SHOP_PATH)


func _on_quit_pressed() -> void:
	get_tree().quit()
