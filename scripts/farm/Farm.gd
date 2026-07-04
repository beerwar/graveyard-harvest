extends Node2D

const GRID_COLUMNS := 10
const GRID_ROWS := 6
const TILE_SIZE := Vector2(64.0, 64.0)
const TILE_GAP := 4.0
const GRID_ORIGIN := Vector2(60.0, 350.0)
const WORLD_MAP_SCENE := "res://scenes/map/InvasionMap.tscn"

@export var farm_tile_scene: PackedScene

@onready var farm_grid: Node2D = $FarmGrid

var seed_labels: Dictionary = {}
var seed_shop_buttons: Dictionary = {}
var crop_storage_labels: Dictionary = {}
var zombie_count_labels: Dictionary = {}
var raise_zombie_buttons: Dictionary = {}
var coins_label: Label
var status_label: Label
var crop_select: OptionButton
var zombie_select: OptionButton
var new_game_button: Button
var world_map_button: Button


func _ready() -> void:
	_build_ui()
	_build_grid()
	_update_ui()
	queue_redraw()


func _draw() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	var farm_size := Vector2(
		GRID_COLUMNS * TILE_SIZE.x + (GRID_COLUMNS - 1) * TILE_GAP,
		GRID_ROWS * TILE_SIZE.y + (GRID_ROWS - 1) * TILE_GAP
	)
	var farm_bounds := Rect2(GRID_ORIGIN - Vector2(10.0, 10.0), farm_size + Vector2(20.0, 20.0))

	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.06, 0.08, 0.07), true)
	draw_rect(farm_bounds, Color(0.12, 0.15, 0.11), true)
	draw_rect(farm_bounds, Color(0.31, 0.28, 0.20), false, 3.0)


func _build_ui() -> void:
	var ui_layer := CanvasLayer.new()
	ui_layer.name = "UI"
	add_child(ui_layer)

	var margin := MarginContainer.new()
	margin.name = "MarginContainer"
	margin.anchor_right = 1.0
	margin.offset_left = 16.0
	margin.offset_top = 16.0
	margin.offset_right = -16.0
	margin.offset_bottom = 280.0
	ui_layer.add_child(margin)

	var ui_column := VBoxContainer.new()
	ui_column.name = "UIColumn"
	ui_column.add_theme_constant_override("separation", 4)
	margin.add_child(ui_column)

	var stats_row := HBoxContainer.new()
	stats_row.name = "StatsRow"
	stats_row.add_theme_constant_override("separation", 12)
	ui_column.add_child(stats_row)

	coins_label = _make_stat_label(Vector2(125.0, 28.0), 20)
	new_game_button = _make_new_game_button()
	world_map_button = _make_world_map_button()
	stats_row.add_child(coins_label)
	stats_row.add_child(new_game_button)
	stats_row.add_child(world_map_button)

	var seed_row := HBoxContainer.new()
	seed_row.name = "SeedRow"
	seed_row.add_theme_constant_override("separation", 14)
	ui_column.add_child(seed_row)

	for crop_id in GameState.CROP_ORDER:
		var seed_label := _make_stat_label(Vector2(230.0, 26.0), 18)
		seed_labels[crop_id] = seed_label
		seed_row.add_child(seed_label)

	var crop_storage_row := HBoxContainer.new()
	crop_storage_row.name = "CropStorageRow"
	crop_storage_row.add_theme_constant_override("separation", 14)
	ui_column.add_child(crop_storage_row)

	for crop_id in GameState.CROP_ORDER:
		var crop_storage_label := _make_stat_label(Vector2(180.0, 26.0), 18)
		crop_storage_labels[crop_id] = crop_storage_label
		crop_storage_row.add_child(crop_storage_label)

	var action_row := HBoxContainer.new()
	action_row.name = "ActionRow"
	action_row.add_theme_constant_override("separation", 8)
	ui_column.add_child(action_row)

	crop_select = _make_crop_select()
	action_row.add_child(crop_select)
	for crop_id in GameState.CROP_ORDER:
		var seed_shop_button := _make_seed_shop_button(crop_id)
		seed_shop_buttons[crop_id] = seed_shop_button
		action_row.add_child(seed_shop_button)

	var nursery_panel := PanelContainer.new()
	nursery_panel.name = "ZombieNurseryPanel"
	ui_column.add_child(nursery_panel)

	var nursery_column := VBoxContainer.new()
	nursery_column.name = "NurseryColumn"
	nursery_column.add_theme_constant_override("separation", 4)
	nursery_panel.add_child(nursery_column)

	var nursery_header_row := HBoxContainer.new()
	nursery_header_row.name = "NurseryHeaderRow"
	nursery_header_row.add_theme_constant_override("separation", 8)
	nursery_column.add_child(nursery_header_row)

	var nursery_label := _make_stat_label(Vector2(135.0, 30.0), 16)
	nursery_label.text = "Zombie Nursery"
	zombie_select = _make_zombie_select()
	nursery_header_row.add_child(nursery_label)
	nursery_header_row.add_child(zombie_select)

	var zombie_count_row := HBoxContainer.new()
	zombie_count_row.name = "ZombieCountRow"
	zombie_count_row.add_theme_constant_override("separation", 8)
	nursery_column.add_child(zombie_count_row)

	for zombie_id in GameState.ZOMBIE_ORDER:
		var zombie_count_label := _make_stat_label(Vector2(150.0, 26.0), 16)
		zombie_count_labels[zombie_id] = zombie_count_label
		zombie_count_row.add_child(zombie_count_label)

	var zombie_raise_row := HBoxContainer.new()
	zombie_raise_row.name = "ZombieRaiseRow"
	zombie_raise_row.add_theme_constant_override("separation", 8)
	nursery_column.add_child(zombie_raise_row)

	for zombie_id in GameState.ZOMBIE_ORDER:
		var raise_button := _make_raise_zombie_button(zombie_id)
		raise_zombie_buttons[zombie_id] = raise_button
		zombie_raise_row.add_child(raise_button)

	status_label = _make_status_label()
	ui_layer.add_child(status_label)


func _make_stat_label(minimum_size: Vector2 = Vector2(150.0, 32.0), font_size: int = 24) -> Label:
	var label := Label.new()
	label.custom_minimum_size = minimum_size
	label.add_theme_color_override("font_color", Color(0.93, 0.88, 0.72))
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _make_crop_select() -> OptionButton:
	var option_button := OptionButton.new()
	option_button.name = "CropSelect"
	option_button.custom_minimum_size = Vector2(135.0, 36.0)
	option_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	option_button.add_theme_font_size_override("font_size", 16)
	for crop_id in GameState.CROP_ORDER:
		option_button.add_item(GameState.get_crop_display_name(crop_id))
	option_button.select(GameState.CROP_ORDER.find(GameState.selected_crop_id))
	option_button.item_selected.connect(_on_crop_selected)
	return option_button


func _make_zombie_select() -> OptionButton:
	var option_button := OptionButton.new()
	option_button.name = "ZombieSelect"
	option_button.custom_minimum_size = Vector2(170.0, 34.0)
	option_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	option_button.add_theme_font_size_override("font_size", 15)
	for zombie_id in GameState.ZOMBIE_ORDER:
		option_button.add_item(GameState.get_zombie_display_name(zombie_id))
	option_button.select(GameState.ZOMBIE_ORDER.find(GameState.selected_zombie_id))
	option_button.item_selected.connect(_on_zombie_selected)
	return option_button


func _make_seed_shop_button(crop_id: String) -> Button:
	var button := Button.new()
	button.name = "%sSeedButton" % GameState.get_crop_display_name(crop_id).replace(" ", "")
	button.text = "Buy %s (%d)" % [GameState.get_crop_display_name(crop_id), GameState.get_crop_seed_cost(crop_id)]
	button.custom_minimum_size = Vector2(135.0, 36.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 13)
	button.pressed.connect(_on_seed_shop_button_pressed.bind(crop_id))
	return button


func _make_raise_zombie_button(zombie_id: String) -> Button:
	var button := Button.new()
	button.name = "Raise%sButton" % GameState.get_zombie_short_name(zombie_id)
	button.text = "Raise %s (%dc + %d %s)" % [
		GameState.get_zombie_short_name(zombie_id),
		GameState.get_zombie_coin_cost(zombie_id),
		GameState.get_zombie_crop_cost(zombie_id),
		GameState.get_crop_display_name(GameState.get_zombie_crop_cost_id(zombie_id)),
	]
	button.custom_minimum_size = Vector2(220.0, 34.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 13)
	button.pressed.connect(_on_raise_zombie_button_pressed.bind(zombie_id))
	return button


func _make_new_game_button() -> Button:
	var button := Button.new()
	button.name = "NewGameButton"
	button.text = "New Game"
	button.custom_minimum_size = Vector2(120.0, 34.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 16)
	button.pressed.connect(_on_new_game_button_pressed)
	return button


func _make_world_map_button() -> Button:
	var button := Button.new()
	button.name = "WorldMapButton"
	button.text = "World Map"
	button.custom_minimum_size = Vector2(135.0, 34.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 16)
	button.pressed.connect(_on_world_map_button_pressed)
	return button


func _make_status_label() -> Label:
	var label := _make_stat_label(Vector2(400.0, 28.0), 20)
	label.name = "StatusLabel"
	label.anchor_right = 1.0
	label.offset_left = 16.0
	label.offset_top = 292.0
	label.offset_right = -16.0
	label.offset_bottom = 324.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _build_grid() -> void:
	if farm_tile_scene == null:
		push_error("Farm tile scene is not assigned.")
		return

	for row in range(GRID_ROWS):
		for column in range(GRID_COLUMNS):
			var tile_node: Node = farm_tile_scene.instantiate()
			var tile: FarmTile = tile_node as FarmTile
			if tile == null:
				push_error("Farm tile scene must use the expected tile script.")
				tile_node.queue_free()
				continue

			tile.grid_position = Vector2i(column, row)
			tile.position = GRID_ORIGIN + Vector2(
				column * (TILE_SIZE.x + TILE_GAP),
				row * (TILE_SIZE.y + TILE_GAP)
			)
			tile.clicked.connect(_on_tile_clicked)
			farm_grid.add_child(tile)
			_restore_tile_from_state(tile)


func _restore_tile_from_state(tile: FarmTile) -> void:
	var plot_state: Dictionary = GameState.get_farm_plot_state(tile.grid_position)
	if plot_state.is_empty():
		return

	var restored_crop_id: String = str(plot_state.get("crop_id", ""))
	var restored_growth_time: float = float(plot_state.get("growth_time", 0.0))
	var planted_at_unix_time: float = float(plot_state.get("planted_at_unix_time", 0.0))
	if restored_crop_id == "" or restored_growth_time <= 0.0 or planted_at_unix_time <= 0.0:
		GameState.clear_farm_plot(tile.grid_position)
		return

	var current_unix_time: float = float(Time.get_unix_time_from_system())
	var restored_growth_elapsed: float = maxf(0.0, current_unix_time - planted_at_unix_time)
	tile.restore_crop(restored_crop_id, restored_growth_time, restored_growth_elapsed)


func _on_tile_clicked(tile: FarmTile) -> void:
	if tile.is_empty():
		var crop_id: String = GameState.selected_crop_id
		var growth_time: float = GameState.get_crop_growth_time(crop_id)
		if GameState.get_seed_count(crop_id) <= 0:
			return

		if not tile.plant(crop_id, growth_time):
			return

		if not GameState.plant_farm_plot(tile.grid_position, crop_id, growth_time):
			tile.reset_crop()
			return

		if not GameState.spend_seed(crop_id):
			GameState.clear_farm_plot(tile.grid_position)
			tile.reset_crop()
			return

		_update_ui()
	elif tile.is_ready():
		var harvested_crop_id: String = tile.harvest()
		if harvested_crop_id != "":
			GameState.harvest_crop(harvested_crop_id)
			GameState.clear_farm_plot(tile.grid_position)
			_update_ui()


func _on_crop_selected(index: int) -> void:
	if index < 0 or index >= GameState.CROP_ORDER.size():
		return

	GameState.selected_crop_id = GameState.CROP_ORDER[index]


func _on_zombie_selected(index: int) -> void:
	if index < 0 or index >= GameState.ZOMBIE_ORDER.size():
		return

	GameState.selected_zombie_id = GameState.ZOMBIE_ORDER[index]
	_update_ui()


func _on_seed_shop_button_pressed(crop_id: String) -> void:
	if not GameState.buy_seed(crop_id):
		return

	_update_ui()


func _on_raise_zombie_button_pressed(zombie_id: String) -> void:
	if not GameState.raise_zombie(zombie_id):
		return

	_set_status_message("%s joined the nursery." % GameState.get_zombie_display_name(zombie_id))
	_update_ui()


func _on_new_game_button_pressed() -> void:
	GameState.reset_new_game()
	_reset_all_crops()
	_set_status_message("")
	_update_ui()
	queue_redraw()


func _on_world_map_button_pressed() -> void:
	get_tree().change_scene_to_file(WORLD_MAP_SCENE)


func _reset_all_crops() -> void:
	for tile in farm_grid.get_children():
		if tile.has_method("reset_crop"):
			tile.reset_crop()


func _set_status_message(message: String) -> void:
	if status_label != null:
		status_label.text = message


func _update_ui() -> void:
	coins_label.text = "Coins: %d" % GameState.coins

	for crop_id in GameState.CROP_ORDER:
		var seed_label := seed_labels.get(crop_id) as Label
		if seed_label != null:
			seed_label.text = "%s Seeds: %d" % [GameState.get_crop_display_name(crop_id), GameState.get_seed_count(crop_id)]

		var crop_storage_label := crop_storage_labels.get(crop_id) as Label
		if crop_storage_label != null:
			crop_storage_label.text = "%s: %d" % [GameState.get_crop_display_name(crop_id), GameState.get_harvested_crop_count(crop_id)]

		var seed_shop_button := seed_shop_buttons.get(crop_id) as Button
		if seed_shop_button != null:
			seed_shop_button.disabled = GameState.coins < GameState.get_crop_seed_cost(crop_id)

	for zombie_id in GameState.ZOMBIE_ORDER:
		var zombie_count_label := zombie_count_labels.get(zombie_id) as Label
		if zombie_count_label != null:
			zombie_count_label.text = "%s: %d" % [GameState.get_zombie_count_name(zombie_id), GameState.get_zombie_count(zombie_id)]

		var raise_button := raise_zombie_buttons.get(zombie_id) as Button
		if raise_button != null:
			raise_button.disabled = not GameState.can_raise_zombie(zombie_id)

	if crop_select != null:
		crop_select.select(GameState.CROP_ORDER.find(GameState.selected_crop_id))

	if zombie_select != null:
		zombie_select.select(GameState.ZOMBIE_ORDER.find(GameState.selected_zombie_id))
