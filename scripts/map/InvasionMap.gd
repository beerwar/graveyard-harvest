extends Control

const FARM_SCENE := "res://scenes/farm/Farm.tscn"
const DESTINATION_ABANDONED_MARKET := "abandoned_market"
const DESTINATIONS: Array[Dictionary] = [
	{
		"id": DESTINATION_ABANDONED_MARKET,
		"name": "Abandoned Market",
		"difficulty": "Easy",
		"enemies": 3,
		"reward": 20,
		"status": "Available",
		"available": true,
	},
	{
		"id": "old_laboratory",
		"name": "Old Laboratory",
		"difficulty": "Medium",
		"enemies": 6,
		"reward": 50,
		"status": "Locked",
		"available": false,
	},
	{
		"id": "mayors_mansion",
		"name": "Mayor's Mansion",
		"difficulty": "Hard",
		"enemies": 10,
		"reward": 100,
		"status": "Locked",
		"available": false,
	},
]

var selected_destination_id: String = ""
var destination_labels: Dictionary = {}
var select_abandoned_market_button: Button
var continue_button: Button
var status_label: Label


func _ready() -> void:
	_build_ui()
	_update_ui()


func _build_ui() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0

	var background := ColorRect.new()
	background.name = "Background"
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	background.color = Color(0.04, 0.06, 0.08)
	add_child(background)

	var margin := MarginContainer.new()
	margin.name = "MarginContainer"
	margin.anchor_right = 1.0
	margin.anchor_bottom = 1.0
	margin.offset_left = 28.0
	margin.offset_top = 24.0
	margin.offset_right = -28.0
	margin.offset_bottom = -24.0
	add_child(margin)

	var column := VBoxContainer.new()
	column.name = "MapColumn"
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)

	var title_label := _make_label(Vector2(560.0, 42.0), 30)
	title_label.text = "World Map"
	column.add_child(title_label)

	var inventory_label := _make_label(Vector2(700.0, 28.0), 17)
	inventory_label.text = "Coins: %d    Farmhands: %d    Sprinters: %d    Brutes: %d" % [
		GameState.coins,
		GameState.get_zombie_count(GameState.ZOMBIE_FARMHAND),
		GameState.get_zombie_count(GameState.ZOMBIE_SPRINTER),
		GameState.get_zombie_count(GameState.ZOMBIE_BRUTE),
	]
	column.add_child(inventory_label)

	for destination in DESTINATIONS:
		var destination_panel := PanelContainer.new()
		destination_panel.name = "%sPanel" % str(destination["id"]).capitalize().replace(" ", "")
		column.add_child(destination_panel)

		var destination_row := HBoxContainer.new()
		destination_row.name = "DestinationRow"
		destination_row.add_theme_constant_override("separation", 12)
		destination_panel.add_child(destination_row)

		var destination_label := _make_label(Vector2(500.0, 86.0), 18)
		destination_label.text = _get_destination_text(destination)
		destination_labels[str(destination["id"])] = destination_label
		destination_row.add_child(destination_label)

	var controls_row := HBoxContainer.new()
	controls_row.name = "ControlsRow"
	controls_row.add_theme_constant_override("separation", 10)
	column.add_child(controls_row)

	var back_button := _make_button("Back to Farm", Vector2(150.0, 38.0))
	back_button.pressed.connect(_on_back_to_farm_pressed)
	select_abandoned_market_button = _make_button("Select Abandoned Market", Vector2(230.0, 38.0))
	select_abandoned_market_button.pressed.connect(_on_select_abandoned_market_pressed)
	continue_button = _make_button("Continue", Vector2(130.0, 38.0))
	continue_button.pressed.connect(_on_continue_pressed)
	controls_row.add_child(back_button)
	controls_row.add_child(select_abandoned_market_button)
	controls_row.add_child(continue_button)

	status_label = _make_label(Vector2(700.0, 32.0), 20)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(status_label)


func _make_label(minimum_size: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.custom_minimum_size = minimum_size
	label.add_theme_color_override("font_color", Color(0.93, 0.88, 0.72))
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _make_button(text: String, minimum_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = minimum_size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 16)
	return button


func _get_destination_text(destination: Dictionary) -> String:
	return "%s\nDifficulty: %s    Enemies: %d    Reward: %d coins    Status: %s" % [
		str(destination["name"]),
		str(destination["difficulty"]),
		int(destination["enemies"]),
		int(destination["reward"]),
		str(destination["status"]),
	]


func _on_back_to_farm_pressed() -> void:
	get_tree().change_scene_to_file(FARM_SCENE)


func _on_select_abandoned_market_pressed() -> void:
	selected_destination_id = DESTINATION_ABANDONED_MARKET
	status_label.text = "Abandoned Market selected."
	_update_ui()


func _on_continue_pressed() -> void:
	if selected_destination_id == DESTINATION_ABANDONED_MARKET:
		status_label.text = "Squad selection coming next."


func _update_ui() -> void:
	if continue_button != null:
		continue_button.disabled = selected_destination_id != DESTINATION_ABANDONED_MARKET

	for destination_id in destination_labels.keys():
		var destination_label: Label = destination_labels[destination_id] as Label
		if destination_label == null:
			continue

		if str(destination_id) == selected_destination_id:
			destination_label.add_theme_color_override("font_color", Color(0.68, 0.96, 0.58))
		else:
			destination_label.add_theme_color_override("font_color", Color(0.93, 0.88, 0.72))
