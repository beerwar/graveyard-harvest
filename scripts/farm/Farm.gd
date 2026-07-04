extends Node2D

const GRID_COLUMNS := 10
const GRID_ROWS := 6
const TILE_SIZE := Vector2(64.0, 64.0)
const TILE_GAP := 4.0
const GRID_TOP := 320.0
const SIDE_MARGIN := 16.0
const BOTTOM_NAV_HEIGHT := 68.0
const GRID_BACKGROUND_PADDING := 10.0
const WORLD_MAP_SCENE := "res://scenes/map/InvasionMap.tscn"
const RESOURCE_PILL_SCENE := preload("res://scenes/ui/ResourcePill.tscn")
const PRIMARY_BUTTON_SCENE := preload("res://scenes/ui/PrimaryButton.tscn")
const TOAST_MESSAGE_SCENE := preload("res://scenes/ui/ToastMessage.tscn")
const COIN_ACCENT_COLOR := Color(0.93, 0.57, 0.18)
const SEED_ACCENT_COLORS: Dictionary = {
	"rotroot": Color(0.58, 0.25, 0.53),
	"moon_melon": Color(0.43, 0.62, 0.96),
	"bone_berry": Color(0.88, 0.86, 0.68),
}
const STORAGE_ACCENT_COLORS: Dictionary = {
	"rotroot": Color(0.76, 0.36, 0.67),
	"moon_melon": Color(0.72, 0.82, 1.0),
	"bone_berry": Color(0.95, 0.89, 0.56),
}
const ZOMBIE_ACCENT_COLORS: Dictionary = {
	"farmhand": Color(0.42, 0.72, 0.34),
	"sprinter": Color(0.62, 0.90, 0.48),
	"brute": Color(0.24, 0.52, 0.25),
}

@export var farm_tile_scene: PackedScene

@onready var farm_grid: Node2D = $FarmGrid

var coins_pill: ResourcePill
var seed_pills: Dictionary = {}
var seed_shop_buttons: Dictionary = {}
var crop_storage_pills: Dictionary = {}
var zombie_count_pills: Dictionary = {}
var raise_zombie_buttons: Dictionary = {}
var seed_selection_buttons: Dictionary = {}
var seed_button_group: ButtonGroup = ButtonGroup.new()
var status_toast: ToastMessage
var selected_seed_label: Label
var zombie_select: OptionButton
var new_game_button: Button
var world_map_button: Button


func _ready() -> void:
	_build_ui()
	_build_grid()
	_update_farm_grid_layout()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_update_ui()
	queue_redraw()


func _draw() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	var farm_size: Vector2 = Vector2(
		GRID_COLUMNS * TILE_SIZE.x + (GRID_COLUMNS - 1) * TILE_GAP,
		GRID_ROWS * TILE_SIZE.y + (GRID_ROWS - 1) * TILE_GAP
	)
	var grid_scale: float = farm_grid.scale.x
	var farm_bounds: Rect2 = Rect2(
		farm_grid.position - Vector2.ONE * GRID_BACKGROUND_PADDING * grid_scale,
		farm_size * grid_scale + Vector2.ONE * GRID_BACKGROUND_PADDING * 2.0 * grid_scale
	)

	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.06, 0.08, 0.07), true)
	draw_rect(farm_bounds, Color(0.12, 0.15, 0.11), true)
	draw_rect(farm_bounds, Color(0.31, 0.28, 0.20), false, 3.0)


func _build_ui() -> void:
	var ui_layer: CanvasLayer = CanvasLayer.new()
	ui_layer.name = "UI"
	add_child(ui_layer)

	var main_margin: MarginContainer = MarginContainer.new()
	main_margin.name = "FarmScreenMargin"
	main_margin.anchor_right = 1.0
	main_margin.offset_left = 16.0
	main_margin.offset_top = 12.0
	main_margin.offset_right = -16.0
	main_margin.offset_bottom = 304.0
	ui_layer.add_child(main_margin)

	var screen_column: VBoxContainer = VBoxContainer.new()
	screen_column.name = "FarmScreenColumn"
	screen_column.add_theme_constant_override("separation", 8)
	main_margin.add_child(screen_column)

	var resource_panel: PanelContainer = _make_panel("TopResourceBar", Vector2(0.0, 112.0))
	screen_column.add_child(resource_panel)
	var resource_margin: MarginContainer = _add_margin_container(resource_panel, 10, 8, 10, 8)
	var resource_flow: HFlowContainer = HFlowContainer.new()
	resource_flow.name = "ResourceFlow"
	resource_flow.add_theme_constant_override("h_separation", 8)
	resource_flow.add_theme_constant_override("v_separation", 8)
	resource_margin.add_child(resource_flow)

	coins_pill = _add_resource_pill(resource_flow, "Coins", GameState.coins, COIN_ACCENT_COLOR, Vector2(138.0, 44.0))
	for crop_id in GameState.CROP_ORDER:
		seed_pills[crop_id] = _add_resource_pill(resource_flow, _get_seed_resource_name(crop_id), GameState.get_seed_count(crop_id), _get_seed_accent_color(crop_id), Vector2(138.0, 44.0))
	for crop_id in GameState.CROP_ORDER:
		crop_storage_pills[crop_id] = _add_resource_pill(resource_flow, GameState.get_crop_display_name(crop_id), GameState.get_harvested_crop_count(crop_id), _get_storage_accent_color(crop_id), Vector2(138.0, 44.0))

	var control_tabs: TabContainer = TabContainer.new()
	control_tabs.name = "FarmControlTabs"
	control_tabs.custom_minimum_size = Vector2(0.0, 180.0)
	screen_column.add_child(control_tabs)

	var crops_tab: MarginContainer = MarginContainer.new()
	crops_tab.name = "Crops"
	crops_tab.add_theme_constant_override("margin_left", 10)
	crops_tab.add_theme_constant_override("margin_top", 8)
	crops_tab.add_theme_constant_override("margin_right", 10)
	crops_tab.add_theme_constant_override("margin_bottom", 8)
	control_tabs.add_child(crops_tab)

	var crop_column: VBoxContainer = VBoxContainer.new()
	crop_column.name = "CropTabColumn"
	crop_column.add_theme_constant_override("separation", 8)
	crops_tab.add_child(crop_column)

	selected_seed_label = _make_section_label("")
	crop_column.add_child(selected_seed_label)

	var seed_button_flow: HFlowContainer = HFlowContainer.new()
	seed_button_flow.name = "SeedSelectionButtons"
	seed_button_flow.add_theme_constant_override("h_separation", 8)
	seed_button_flow.add_theme_constant_override("v_separation", 8)
	crop_column.add_child(seed_button_flow)
	for crop_id in GameState.CROP_ORDER:
		var seed_button: Button = _make_seed_selection_button(crop_id)
		seed_selection_buttons[crop_id] = seed_button
		seed_button_flow.add_child(seed_button)

	var seed_shop_flow: HFlowContainer = HFlowContainer.new()
	seed_shop_flow.name = "SeedShopButtons"
	seed_shop_flow.add_theme_constant_override("h_separation", 8)
	seed_shop_flow.add_theme_constant_override("v_separation", 8)
	crop_column.add_child(seed_shop_flow)
	for crop_id in GameState.CROP_ORDER:
		var seed_shop_button: Button = _make_seed_shop_button(crop_id)
		seed_shop_buttons[crop_id] = seed_shop_button
		seed_shop_flow.add_child(seed_shop_button)

	var nursery_tab: MarginContainer = MarginContainer.new()
	nursery_tab.name = "Zombie Nursery"
	nursery_tab.add_theme_constant_override("margin_left", 10)
	nursery_tab.add_theme_constant_override("margin_top", 8)
	nursery_tab.add_theme_constant_override("margin_right", 10)
	nursery_tab.add_theme_constant_override("margin_bottom", 8)
	control_tabs.add_child(nursery_tab)

	var nursery_column: VBoxContainer = VBoxContainer.new()
	nursery_column.name = "NurseryTabColumn"
	nursery_column.add_theme_constant_override("separation", 8)
	nursery_tab.add_child(nursery_column)
	zombie_select = _make_zombie_select()
	nursery_column.add_child(zombie_select)

	var zombie_count_flow: HFlowContainer = HFlowContainer.new()
	zombie_count_flow.name = "ZombieCountFlow"
	zombie_count_flow.add_theme_constant_override("h_separation", 8)
	zombie_count_flow.add_theme_constant_override("v_separation", 8)
	nursery_column.add_child(zombie_count_flow)
	for zombie_id in GameState.ZOMBIE_ORDER:
		zombie_count_pills[zombie_id] = _add_resource_pill(zombie_count_flow, GameState.get_zombie_count_name(zombie_id), GameState.get_zombie_count(zombie_id), _get_zombie_accent_color(zombie_id), Vector2(130.0, 44.0))

	var zombie_raise_flow: HFlowContainer = HFlowContainer.new()
	zombie_raise_flow.name = "ZombieRaiseFlow"
	zombie_raise_flow.add_theme_constant_override("h_separation", 8)
	zombie_raise_flow.add_theme_constant_override("v_separation", 8)
	nursery_column.add_child(zombie_raise_flow)
	for zombie_id in GameState.ZOMBIE_ORDER:
		var raise_button: Button = _make_raise_zombie_button(zombie_id)
		raise_zombie_buttons[zombie_id] = raise_button
		zombie_raise_flow.add_child(raise_button)

	var bottom_bar: PanelContainer = _make_panel("BottomNavigationBar", Vector2(0.0, 56.0))
	bottom_bar.anchor_left = 0.0
	bottom_bar.anchor_right = 1.0
	bottom_bar.anchor_top = 1.0
	bottom_bar.anchor_bottom = 1.0
	bottom_bar.offset_left = 16.0
	bottom_bar.offset_top = -68.0
	bottom_bar.offset_right = -16.0
	bottom_bar.offset_bottom = -12.0
	ui_layer.add_child(bottom_bar)

	var bottom_margin: MarginContainer = _add_margin_container(bottom_bar, 10, 6, 10, 6)
	var bottom_row: HBoxContainer = HBoxContainer.new()
	bottom_row.name = "BottomNavRow"
	bottom_row.alignment = BoxContainer.ALIGNMENT_END
	bottom_row.add_theme_constant_override("separation", 10)
	bottom_margin.add_child(bottom_row)
	new_game_button = _make_new_game_button()
	world_map_button = _make_world_map_button()
	bottom_row.add_child(new_game_button)
	bottom_row.add_child(world_map_button)

	status_toast = TOAST_MESSAGE_SCENE.instantiate() as ToastMessage
	if status_toast != null:
		status_toast.anchor_left = 0.5
		status_toast.anchor_right = 0.5
		status_toast.offset_left = -220.0
		status_toast.offset_top = 308.0
		status_toast.offset_right = 220.0
		status_toast.offset_bottom = 358.0
		ui_layer.add_child(status_toast)

	UIEffects.play_panel_entrance(resource_panel)
	UIEffects.play_panel_entrance(control_tabs)
	UIEffects.play_panel_entrance(bottom_bar)


func _make_panel(panel_name: String, minimum_size: Vector2) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.name = panel_name
	panel.custom_minimum_size = minimum_size
	return panel


func _add_margin_container(parent: Control, left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var margin: MarginContainer = MarginContainer.new()
	margin.name = "ContentMargin"
	margin.add_theme_constant_override("margin_left", left)
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_right", right)
	margin.add_theme_constant_override("margin_bottom", bottom)
	parent.add_child(margin)
	return margin


func _add_panel_column(panel: PanelContainer) -> VBoxContainer:
	var margin: MarginContainer = _add_margin_container(panel, 12, 10, 12, 10)
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "PanelColumn"
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	return column


func _make_section_label(text: String) -> Label:
	var label: Label = Label.new()
	label.custom_minimum_size = Vector2(0.0, 24.0)
	label.text = text
	return label


func _add_resource_pill(parent: Container, resource_name: String, amount: int, accent_color: Color, minimum_size: Vector2) -> ResourcePill:
	var pill: ResourcePill = RESOURCE_PILL_SCENE.instantiate() as ResourcePill
	if pill == null:
		push_error("Unable to instantiate ResourcePill.")
		return null

	pill.custom_minimum_size = minimum_size
	parent.add_child(pill)
	pill.set_resource(resource_name, amount, accent_color)
	return pill


func _make_seed_selection_button(crop_id: String) -> Button:
	var button: Button = _make_button("", Vector2(150.0, 44.0))
	button.name = "%sSeedSelectionButton" % GameState.get_crop_display_name(crop_id).replace(" ", "")
	button.toggle_mode = true
	button.button_group = seed_button_group
	button.tooltip_text = "Growth: %.0f seconds\nHarvest: %d coins" % [
		GameState.get_crop_growth_time(crop_id),
		GameState.get_crop_harvest_value(crop_id),
	]
	button.pressed.connect(_on_seed_selection_button_pressed.bind(crop_id))
	return button


func _make_zombie_select() -> OptionButton:
	var option_button: OptionButton = OptionButton.new()
	option_button.name = "ZombieSelect"
	option_button.custom_minimum_size = Vector2(260.0, 44.0)
	option_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UIEffects.bind_button(option_button)
	for zombie_id in GameState.ZOMBIE_ORDER:
		option_button.add_item(GameState.get_zombie_display_name(zombie_id))
	option_button.select(GameState.ZOMBIE_ORDER.find(GameState.selected_zombie_id))
	option_button.item_selected.connect(_on_zombie_selected)
	return option_button


func _make_seed_shop_button(crop_id: String) -> Button:
	var button: Button = _make_button("Buy %s (%d)" % [GameState.get_crop_display_name(crop_id), GameState.get_crop_seed_cost(crop_id)], Vector2(164.0, 44.0))
	button.name = "%sSeedButton" % GameState.get_crop_display_name(crop_id).replace(" ", "")
	button.pressed.connect(_on_seed_shop_button_pressed.bind(crop_id))
	return button


func _make_raise_zombie_button(zombie_id: String) -> Button:
	var button_text: String = "Raise %s" % GameState.get_zombie_short_name(zombie_id)
	var tooltip_text: String = "Costs %d coins and %d %s." % [
		GameState.get_zombie_coin_cost(zombie_id),
		GameState.get_zombie_crop_cost(zombie_id),
		GameState.get_crop_display_name(GameState.get_zombie_crop_cost_id(zombie_id)),
	]
	var button: Button = _make_button(button_text, Vector2(118.0, 44.0))
	button.name = "Raise%sButton" % GameState.get_zombie_short_name(zombie_id)
	button.tooltip_text = tooltip_text
	button.pressed.connect(_on_raise_zombie_button_pressed.bind(zombie_id))
	return button


func _make_new_game_button() -> Button:
	var button: Button = _make_button("New Game", Vector2(130.0, 44.0))
	button.name = "NewGameButton"
	button.pressed.connect(_on_new_game_button_pressed)
	return button


func _make_world_map_button() -> Button:
	var button: Button = _make_button("World Map", Vector2(140.0, 44.0))
	button.name = "WorldMapButton"
	button.pressed.connect(_on_world_map_button_pressed)
	return button


func _make_button(text: String, minimum_size: Vector2) -> Button:
	var button: Button = PRIMARY_BUTTON_SCENE.instantiate() as Button
	if button == null:
		button = Button.new()

	button.text = text
	button.custom_minimum_size = Vector2(minimum_size.x, maxf(minimum_size.y, 44.0))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UIEffects.bind_button(button)
	return button


func _get_seed_accent_color(crop_id: String) -> Color:
	var accent_color: Color = SEED_ACCENT_COLORS.get(crop_id, Color(0.58, 0.38, 0.88))
	return accent_color


func _get_storage_accent_color(crop_id: String) -> Color:
	var accent_color: Color = STORAGE_ACCENT_COLORS.get(crop_id, Color(0.87, 0.54, 0.17))
	return accent_color


func _get_zombie_accent_color(zombie_id: String) -> Color:
	var accent_color: Color = ZOMBIE_ACCENT_COLORS.get(zombie_id, Color(0.42, 0.72, 0.34))
	return accent_color


func _get_seed_resource_name(crop_id: String) -> String:
	match crop_id:
		GameState.CROP_MOON_MELON:
			return "Moon Seeds"
		GameState.CROP_BONE_BERRY:
			return "Bone Seeds"
		_:
			return "Rot Seeds"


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
			tile.position = Vector2(
				column * (TILE_SIZE.x + TILE_GAP),
				row * (TILE_SIZE.y + TILE_GAP)
			)
			tile.clicked.connect(_on_tile_clicked)
			farm_grid.add_child(tile)
			_restore_tile_from_state(tile)

	_update_farm_grid_layout()


func _get_grid_pixel_size() -> Vector2:
	return Vector2(
		GRID_COLUMNS * TILE_SIZE.x + (GRID_COLUMNS - 1) * TILE_GAP,
		GRID_ROWS * TILE_SIZE.y + (GRID_ROWS - 1) * TILE_GAP
	)


func _update_farm_grid_layout() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	var grid_size: Vector2 = _get_grid_pixel_size()
	var available_width: float = maxf(1.0, viewport_size.x - SIDE_MARGIN * 2.0)
	var bottom_bar_top: float = viewport_size.y - BOTTOM_NAV_HEIGHT
	var available_height: float = maxf(1.0, bottom_bar_top - GRID_TOP - GRID_BACKGROUND_PADDING * 2.0)
	var width_scale: float = minf(1.0, available_width / grid_size.x)
	var height_scale: float = minf(1.0, available_height / grid_size.y)
	var grid_scale: float = minf(width_scale, height_scale)
	var scaled_width: float = grid_size.x * grid_scale

	farm_grid.scale = Vector2.ONE * grid_scale
	farm_grid.position = Vector2((viewport_size.x - scaled_width) * 0.5, GRID_TOP)
	queue_redraw()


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


func _on_seed_selection_button_pressed(crop_id: String) -> void:
	GameState.selected_crop_id = crop_id
	_update_ui()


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
	SceneTransition.change_scene(WORLD_MAP_SCENE)


func _on_viewport_size_changed() -> void:
	_update_farm_grid_layout()


func _reset_all_crops() -> void:
	for tile in farm_grid.get_children():
		if tile.has_method("reset_crop"):
			tile.reset_crop()


func _set_status_message(message: String) -> void:
	if status_toast != null:
		status_toast.show_message(message)


func _update_ui() -> void:
	if coins_pill != null:
		coins_pill.set_resource("Coins", GameState.coins, COIN_ACCENT_COLOR)

	if selected_seed_label != null:
		selected_seed_label.text = "Selected Seed: %s" % GameState.get_crop_display_name(GameState.selected_crop_id)

	for crop_id in GameState.CROP_ORDER:
		var seed_pill: ResourcePill = seed_pills.get(crop_id) as ResourcePill
		if seed_pill != null:
			seed_pill.set_resource(_get_seed_resource_name(crop_id), GameState.get_seed_count(crop_id), _get_seed_accent_color(crop_id))

		var seed_selection_button: Button = seed_selection_buttons.get(crop_id) as Button
		if seed_selection_button != null:
			seed_selection_button.text = "%s (%d)" % [GameState.get_crop_display_name(crop_id), GameState.get_seed_count(crop_id)]
			seed_selection_button.set_pressed_no_signal(crop_id == GameState.selected_crop_id)
			seed_selection_button.disabled = false
			seed_selection_button.tooltip_text = "Growth: %.0f seconds\nHarvest: %d coins" % [
				GameState.get_crop_growth_time(crop_id),
				GameState.get_crop_harvest_value(crop_id),
			]

		var crop_storage_pill: ResourcePill = crop_storage_pills.get(crop_id) as ResourcePill
		if crop_storage_pill != null:
			crop_storage_pill.set_resource(GameState.get_crop_display_name(crop_id), GameState.get_harvested_crop_count(crop_id), _get_storage_accent_color(crop_id))

		var seed_shop_button: Button = seed_shop_buttons.get(crop_id) as Button
		if seed_shop_button != null:
			seed_shop_button.disabled = GameState.coins < GameState.get_crop_seed_cost(crop_id)

	for zombie_id in GameState.ZOMBIE_ORDER:
		var zombie_count_pill: ResourcePill = zombie_count_pills.get(zombie_id) as ResourcePill
		if zombie_count_pill != null:
			zombie_count_pill.set_resource(GameState.get_zombie_count_name(zombie_id), GameState.get_zombie_count(zombie_id), _get_zombie_accent_color(zombie_id))

		var raise_button: Button = raise_zombie_buttons.get(zombie_id) as Button
		if raise_button != null:
			raise_button.disabled = not GameState.can_raise_zombie(zombie_id)

	if zombie_select != null:
		zombie_select.select(GameState.ZOMBIE_ORDER.find(GameState.selected_zombie_id))
