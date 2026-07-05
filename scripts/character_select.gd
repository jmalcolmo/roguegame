extends Control

## Cosmetic character select: characters differ only in color/flavor (a real
## character-design pass is a separate project). Picking one stores the choice
## in Meta (persisted) and starts the run.

const MAIN_SCENE_PATH := "res://scenes/main.tscn"
const LOAD_SCREEN_PATH := "res://scenes/load_screen.tscn"

@onready var characters_box: HBoxContainer = %CharactersBox


func _ready() -> void:
	get_node("%BackButton").pressed.connect(_on_back_pressed)
	for i in Meta.CHARACTERS.size():
		characters_box.add_child(_build_character_panel(i))


func _build_character_panel(index: int) -> PanelContainer:
	var character: Dictionary = Meta.CHARACTERS[index]
	var panel := PanelContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	# Chunky pixel swatch standing in for a character sprite.
	var swatch_center := CenterContainer.new()
	var swatch := ColorRect.new()
	swatch.color = character["color"]
	swatch.custom_minimum_size = Vector2(64, 64)
	swatch_center.add_child(swatch)
	box.add_child(swatch_center)

	var name_label := Label.new()
	name_label.text = character["name"]
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 22)
	box.add_child(name_label)

	var blurb := Label.new()
	blurb.text = character["blurb"]
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.custom_minimum_size = Vector2(180, 0)
	blurb.add_theme_color_override("font_color", Color(0.6, 0.63, 0.72))
	box.add_child(blurb)

	var select := Button.new()
	select.text = "SELECT"
	if index == Meta.selected_character:
		select.text = "SELECT (last used)"
	select.pressed.connect(_on_character_selected.bind(index))
	box.add_child(select)
	return panel


func _on_character_selected(index: int) -> void:
	Meta.select_character(index)
	get_tree().change_scene_to_file(MAIN_SCENE_PATH)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(LOAD_SCREEN_PATH)
