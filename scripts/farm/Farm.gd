extends Node2D

const GRID_COLUMNS := 10
const GRID_ROWS := 6
const TILE_SIZE := Vector2(64.0, 64.0)
const TILE_GAP := 4.0
const GRID_TOP := 92.0
const SIDE_MARGIN := 16.0
const TOP_BAR_HEIGHT := 68.0
const BOTTOM_PANEL_HEIGHT := 220.0
const BOTTOM_MARGIN := 12.0
const GRID_BACKGROUND_PADDING := 10.0
const WORLD_MAP_SCENE := "res://scenes/map/InvasionMap.tscn"
const RAID_SCENE := "res://scenes/raid/Raid.tscn"
const SIMPLE_DESTINATION_ID := "abandoned_market"
const SIMPLE_RAID_MAX_SQUAD := 5
const RESOURCE_PILL_SCENE := preload("res://scenes/ui/ResourcePill.tscn")
const PRIMARY_BUTTON_SCENE := preload("res://scenes/ui/PrimaryButton.tscn")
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
var selected_seed_label: Label
var farm_status_label: Label
var new_game_button: Button
var world_map_button: Button
var start_raid_button: Button
var advanced_toggle_button: Button
var advanced_panel: PanelContainer
var raid_modal_layer: CanvasLayer
var raid_modal_panel: PanelContainer
var raid_modal_squad_label: Label
var raid_modal_status_label: Label
var raid_modal_start_button: Button
var raid_modal_stored_labels: Dictionary = {}
var raid_modal_selected_labels: Dictionary = {}
var raid_modal_plus_buttons: Dictionary = {}
var raid_modal_minus_buttons: Dictionary = {}


func _ready() -> void:
	_build_ui()
	_build_grid()
	_update_farm_grid_layout()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_update_ui()
	queue_redraw()


func _draw() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	var farm_size: Vector2 = _get_grid_pixel_size()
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

	_build_top_bar(ui_layer)
	_build_bottom_panel(ui_layer)
	_build_raid_modal()


func _build_top_bar(ui_layer: CanvasLayer) -> void:
	var top_bar: PanelContainer = _make_panel("TopBar", Vector2(0.0, TOP_BAR_HEIGHT))
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = SIDE_MARGIN
	top_bar.offset_top = 12.0
	top_bar.offset_right = -SIDE_MARGIN
	top_bar.offset_bottom = 12.0 + TOP_BAR_HEIGHT
	ui_layer.add_child(top_bar)

	var top_margin: MarginContainer = _add_margin_container(top_bar, 10, 8, 10, 8)
	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.name = "TopBarRow"
	top_row.add_theme_constant_override("separation", 10)
	top_margin.add_child(top_row)

	var resource_flow: HFlowContainer = HFlowContainer.new()
	resource_flow.name = "MvpResourceFlow"
	resource_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resource_flow.add_theme_constant_override("h_separation", 8)
	resource_flow.add_theme_constant_override("v_separation", 6)
	top_row.add_child(resource_flow)

	coins_pill = _add_resource_pill(resource_flow, "Coins", GameState.coins, COIN_ACCENT_COLOR, Vector2(104.0, 44.0))
	crop_storage_pills[GameState.CROP_ROTROOT] = _add_resource_pill(
		resource_flow,
		"Rotroot",
		GameState.get_harvested_crop_count(GameState.CROP_ROTROOT),
		_get_storage_accent_color(GameState.CROP_ROTROOT),
		Vector2(120.0, 44.0)
	)
	zombie_count_pills[GameState.ZOMBIE_FARMHAND] = _add_resource_pill(
		resource_flow,
		"Farmhands",
		GameState.get_zombie_count(GameState.ZOMBIE_FARMHAND),
		_get_zombie_accent_color(GameState.ZOMBIE_FARMHAND),
		Vector2(128.0, 44.0)
	)

	start_raid_button = _make_button("Start Raid", Vector2(156.0, 52.0))
	start_raid_button.name = "StartRaidButton"
	start_raid_button.pressed.connect(_on_start_raid_button_pressed)
	top_row.add_child(start_raid_button)

	UIEffects.play_panel_entrance(top_bar)


func _build_bottom_panel(ui_layer: CanvasLayer) -> void:
	var bottom_panel: PanelContainer = _make_panel("MvpBottomPanel", Vector2(0.0, BOTTOM_PANEL_HEIGHT))
	bottom_panel.anchor_left = 0.0
	bottom_panel.anchor_right = 1.0
	bottom_panel.anchor_top = 1.0
	bottom_panel.anchor_bottom = 1.0
	bottom_panel.offset_left = SIDE_MARGIN
	bottom_panel.offset_top = -BOTTOM_PANEL_HEIGHT - BOTTOM_MARGIN
	bottom_panel.offset_right = -SIDE_MARGIN
	bottom_panel.offset_bottom = -BOTTOM_MARGIN
	ui_layer.add_child(bottom_panel)

	var bottom_margin: MarginContainer = _add_margin_container(bottom_panel, 10, 8, 10, 8)
	var bottom_column: VBoxContainer = VBoxContainer.new()
	bottom_column.name = "MvpBottomColumn"
	bottom_column.add_theme_constant_override("separation", 8)
	bottom_margin.add_child(bottom_column)

	farm_status_label = _make_label("Plant Rotroot, raise Farmhands, then raid.", Vector2(0.0, 24.0))
	bottom_column.add_child(farm_status_label)

	var seed_flow: HFlowContainer = HFlowContainer.new()
	seed_flow.name = "MvpSeedFlow"
	seed_flow.add_theme_constant_override("h_separation", 8)
	seed_flow.add_theme_constant_override("v_separation", 8)
	bottom_column.add_child(seed_flow)

	selected_seed_label = _make_label("", Vector2(150.0, 44.0))
	seed_flow.add_child(selected_seed_label)

	var rotroot_seed_button: Button = _make_seed_selection_button(GameState.CROP_ROTROOT)
	seed_selection_buttons[GameState.CROP_ROTROOT] = rotroot_seed_button
	seed_flow.add_child(rotroot_seed_button)

	var rotroot_shop_button: Button = _make_seed_shop_button(GameState.CROP_ROTROOT)
	seed_shop_buttons[GameState.CROP_ROTROOT] = rotroot_shop_button
	seed_flow.add_child(rotroot_shop_button)

	advanced_toggle_button = _make_button("Advanced", Vector2(118.0, 44.0))
	advanced_toggle_button.name = "AdvancedToggleButton"
	advanced_toggle_button.toggle_mode = true
	advanced_toggle_button.pressed.connect(_on_advanced_toggle_pressed)
	seed_flow.add_child(advanced_toggle_button)

	var zombie_flow: HFlowContainer = HFlowContainer.new()
	zombie_flow.name = "MvpZombieFlow"
	zombie_flow.add_theme_constant_override("h_separation", 8)
	zombie_flow.add_theme_constant_override("v_separation", 8)
	bottom_column.add_child(zombie_flow)

	var farmhand_raise_button: Button = _make_raise_zombie_button(GameState.ZOMBIE_FARMHAND)
	raise_zombie_buttons[GameState.ZOMBIE_FARMHAND] = farmhand_raise_button
	zombie_flow.add_child(farmhand_raise_button)

	new_game_button = _make_new_game_button()
	zombie_flow.add_child(new_game_button)

	_build_advanced_panel(bottom_column)
	UIEffects.play_panel_entrance(bottom_panel)


func _build_advanced_panel(parent: Container) -> void:
	advanced_panel = _make_panel("AdvancedFarmPanel", Vector2(0.0, 86.0))
	advanced_panel.visible = false
	parent.add_child(advanced_panel)

	var advanced_margin: MarginContainer = _add_margin_container(advanced_panel, 8, 6, 8, 6)
	var advanced_scroll: ScrollContainer = ScrollContainer.new()
	advanced_scroll.name = "AdvancedScroll"
	advanced_scroll.custom_minimum_size = Vector2(0.0, 74.0)
	advanced_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	advanced_margin.add_child(advanced_scroll)

	var advanced_column: VBoxContainer = VBoxContainer.new()
	advanced_column.name = "AdvancedFarmColumn"
	advanced_column.add_theme_constant_override("separation", 6)
	advanced_scroll.add_child(advanced_column)

	var advanced_resources: HFlowContainer = HFlowContainer.new()
	advanced_resources.name = "AdvancedResources"
	advanced_resources.add_theme_constant_override("h_separation", 8)
	advanced_resources.add_theme_constant_override("v_separation", 6)
	advanced_column.add_child(advanced_resources)

	var advanced_crop_ids: Array[String] = [GameState.CROP_MOON_MELON, GameState.CROP_BONE_BERRY]
	for crop_id in advanced_crop_ids:
		seed_pills[crop_id] = _add_resource_pill(advanced_resources, _get_seed_resource_name(crop_id), GameState.get_seed_count(crop_id), _get_seed_accent_color(crop_id), Vector2(116.0, 40.0))
		crop_storage_pills[crop_id] = _add_resource_pill(advanced_resources, GameState.get_crop_display_name(crop_id), GameState.get_harvested_crop_count(crop_id), _get_storage_accent_color(crop_id), Vector2(126.0, 40.0))

	var advanced_zombie_ids: Array[String] = [GameState.ZOMBIE_SPRINTER, GameState.ZOMBIE_BRUTE]
	for zombie_id in advanced_zombie_ids:
		zombie_count_pills[zombie_id] = _add_resource_pill(advanced_resources, GameState.get_zombie_count_name(zombie_id), GameState.get_zombie_count(zombie_id), _get_zombie_accent_color(zombie_id), Vector2(118.0, 40.0))

	var advanced_actions: HFlowContainer = HFlowContainer.new()
	advanced_actions.name = "AdvancedActions"
	advanced_actions.add_theme_constant_override("h_separation", 8)
	advanced_actions.add_theme_constant_override("v_separation", 6)
	advanced_column.add_child(advanced_actions)

	for crop_id in advanced_crop_ids:
		var seed_button: Button = _make_seed_selection_button(crop_id)
		seed_selection_buttons[crop_id] = seed_button
		advanced_actions.add_child(seed_button)

		var seed_shop_button: Button = _make_seed_shop_button(crop_id)
		seed_shop_buttons[crop_id] = seed_shop_button
		advanced_actions.add_child(seed_shop_button)

	for zombie_id in advanced_zombie_ids:
		var raise_button: Button = _make_raise_zombie_button(zombie_id)
		raise_zombie_buttons[zombie_id] = raise_button
		advanced_actions.add_child(raise_button)

	world_map_button = _make_world_map_button()
	advanced_actions.add_child(world_map_button)


func _build_raid_modal() -> void:
	raid_modal_layer = CanvasLayer.new()
	raid_modal_layer.name = "SimpleRaidModalLayer"
	raid_modal_layer.layer = 20
	raid_modal_layer.visible = false
	add_child(raid_modal_layer)

	var backdrop: ColorRect = ColorRect.new()
	backdrop.name = "ModalBackdrop"
	backdrop.anchor_right = 1.0
	backdrop.anchor_bottom = 1.0
	backdrop.color = Color(0.02, 0.015, 0.025, 0.62)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	raid_modal_layer.add_child(backdrop)

	raid_modal_panel = _make_panel("StartRaidModal", Vector2(520.0, 430.0))
	raid_modal_panel.anchor_left = 0.5
	raid_modal_panel.anchor_right = 0.5
	raid_modal_panel.anchor_top = 0.5
	raid_modal_panel.anchor_bottom = 0.5
	raid_modal_panel.offset_left = -260.0
	raid_modal_panel.offset_top = -215.0
	raid_modal_panel.offset_right = 260.0
	raid_modal_panel.offset_bottom = 215.0
	raid_modal_layer.add_child(raid_modal_panel)

	var modal_column: VBoxContainer = _add_panel_column(raid_modal_panel)
	modal_column.add_child(_make_label("Abandoned Market", Vector2(0.0, 30.0)))
	modal_column.add_child(_make_label("Reward: 20 coins    Enemies: 3", Vector2(0.0, 26.0)))

	raid_modal_squad_label = _make_label("Squad size: 0 / 5", Vector2(0.0, 26.0))
	modal_column.add_child(raid_modal_squad_label)

	for zombie_id in GameState.ZOMBIE_ORDER:
		_add_raid_modal_zombie_row(modal_column, zombie_id)

	raid_modal_status_label = _make_label("", Vector2(0.0, 28.0))
	modal_column.add_child(raid_modal_status_label)

	var modal_buttons: HBoxContainer = HBoxContainer.new()
	modal_buttons.name = "ModalButtons"
	modal_buttons.alignment = BoxContainer.ALIGNMENT_END
	modal_buttons.add_theme_constant_override("separation", 10)
	modal_column.add_child(modal_buttons)

	var cancel_button: Button = _make_button("Cancel", Vector2(110.0, 44.0))
	cancel_button.pressed.connect(_on_raid_modal_cancel_pressed)
	modal_buttons.add_child(cancel_button)

	raid_modal_start_button = _make_button("Start", Vector2(120.0, 44.0))
	raid_modal_start_button.pressed.connect(_on_simple_raid_start_pressed)
	modal_buttons.add_child(raid_modal_start_button)


func _add_raid_modal_zombie_row(parent: Container, zombie_id: String) -> void:
	var row_panel: PanelContainer = _make_panel("%sRaidRow" % GameState.get_zombie_short_name(zombie_id), Vector2(0.0, 54.0))
	parent.add_child(row_panel)

	var row_margin: MarginContainer = _add_margin_container(row_panel, 8, 5, 8, 5)
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "RaidZombieRow"
	row.add_theme_constant_override("separation", 8)
	row_margin.add_child(row)

	var name_label: Label = _make_label(GameState.get_zombie_display_name(zombie_id), Vector2(150.0, 44.0))
	row.add_child(name_label)

	var stored_label: Label = _make_label("Stored: 0", Vector2(86.0, 44.0))
	raid_modal_stored_labels[zombie_id] = stored_label
	row.add_child(stored_label)

	var minus_button: Button = _make_button("-", Vector2(44.0, 44.0))
	minus_button.pressed.connect(_on_raid_modal_minus_pressed.bind(zombie_id))
	raid_modal_minus_buttons[zombie_id] = minus_button
	row.add_child(minus_button)

	var selected_label: Label = _make_label("0", Vector2(48.0, 44.0))
	selected_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raid_modal_selected_labels[zombie_id] = selected_label
	row.add_child(selected_label)

	var plus_button: Button = _make_button("+", Vector2(44.0, 44.0))
	plus_button.pressed.connect(_on_raid_modal_plus_pressed.bind(zombie_id))
	raid_modal_plus_buttons[zombie_id] = plus_button
	row.add_child(plus_button)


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


func _make_label(text: String, minimum_size: Vector2) -> Label:
	var label: Label = Label.new()
	label.custom_minimum_size = minimum_size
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
	var button: Button = _make_button("", Vector2(152.0, 44.0))
	button.name = "%sSeedSelectionButton" % GameState.get_crop_display_name(crop_id).replace(" ", "")
	button.toggle_mode = true
	button.button_group = seed_button_group
	button.tooltip_text = "Growth: %.0f seconds\nHarvest: %d coins" % [
		GameState.get_crop_growth_time(crop_id),
		GameState.get_crop_harvest_value(crop_id),
	]
	button.pressed.connect(_on_seed_selection_button_pressed.bind(crop_id))
	return button


func _make_seed_shop_button(crop_id: String) -> Button:
	var button: Button = _make_button("", Vector2(154.0, 44.0))
	button.name = "%sSeedButton" % GameState.get_crop_display_name(crop_id).replace(" ", "")
	button.pressed.connect(_on_seed_shop_button_pressed.bind(crop_id))
	return button


func _make_raise_zombie_button(zombie_id: String) -> Button:
	var tooltip_text: String = "Costs %d coins and %d %s." % [
		GameState.get_zombie_coin_cost(zombie_id),
		GameState.get_zombie_crop_cost(zombie_id),
		GameState.get_crop_display_name(GameState.get_zombie_crop_cost_id(zombie_id)),
	]
	var button: Button = _make_button("", Vector2(174.0, 44.0))
	button.name = "Raise%sButton" % GameState.get_zombie_short_name(zombie_id)
	button.tooltip_text = tooltip_text
	button.pressed.connect(_on_raise_zombie_button_pressed.bind(zombie_id))
	return button


func _make_new_game_button() -> Button:
	var button: Button = _make_button("New Game", Vector2(120.0, 44.0))
	button.name = "NewGameButton"
	button.pressed.connect(_on_new_game_button_pressed)
	return button


func _make_world_map_button() -> Button:
	var button: Button = _make_button("World Map", Vector2(130.0, 44.0))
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
	var bottom_panel_top: float = viewport_size.y - BOTTOM_PANEL_HEIGHT - BOTTOM_MARGIN
	var available_height: float = maxf(1.0, bottom_panel_top - GRID_TOP - GRID_BACKGROUND_PADDING * 2.0)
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
			_set_status_message("No %s seeds." % GameState.get_crop_display_name(crop_id))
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

		_set_status_message("%s planted." % GameState.get_crop_display_name(crop_id))
		_update_ui()
	elif tile.is_ready():
		var harvested_crop_id: String = tile.harvest()
		if harvested_crop_id != "":
			var harvest_value: int = GameState.get_crop_harvest_value(harvested_crop_id)
			GameState.harvest_crop(harvested_crop_id)
			GameState.clear_farm_plot(tile.grid_position)
			_set_status_message("+1 %s, +%d coins" % [GameState.get_crop_display_name(harvested_crop_id), harvest_value])
			_update_ui()
	else:
		_set_status_message("Still growing...")


func _on_seed_selection_button_pressed(crop_id: String) -> void:
	GameState.selected_crop_id = crop_id
	_update_ui()


func _on_seed_shop_button_pressed(crop_id: String) -> void:
	if not GameState.buy_seed(crop_id):
		_set_status_message("Not enough coins.")
		return

	_set_status_message("%s seed bought." % GameState.get_crop_display_name(crop_id))
	_update_ui()


func _on_raise_zombie_button_pressed(zombie_id: String) -> void:
	if not GameState.raise_zombie(zombie_id):
		_set_status_message(
			"Need %d coins and %d %s." % [
				GameState.get_zombie_coin_cost(zombie_id),
				GameState.get_zombie_crop_cost(zombie_id),
				GameState.get_crop_display_name(GameState.get_zombie_crop_cost_id(zombie_id)),
			]
		)
		return

	_set_status_message("%s raised." % GameState.get_zombie_display_name(zombie_id))
	_update_ui()


func _on_new_game_button_pressed() -> void:
	GameState.reset_new_game()
	_reset_all_crops()
	if raid_modal_layer != null:
		raid_modal_layer.visible = false
	_set_status_message("New game started.")
	_update_ui()
	queue_redraw()


func _on_world_map_button_pressed() -> void:
	SceneTransition.change_scene(WORLD_MAP_SCENE)


func _on_start_raid_button_pressed() -> void:
	_open_raid_modal()


func _on_advanced_toggle_pressed() -> void:
	if advanced_panel == null:
		return

	advanced_panel.visible = not advanced_panel.visible
	_update_ui()


func _on_raid_modal_cancel_pressed() -> void:
	if raid_modal_layer != null:
		raid_modal_layer.visible = false
	GameState.reset_selected_squad()
	_update_ui()


func _on_raid_modal_plus_pressed(zombie_id: String) -> void:
	if GameState.add_to_squad(zombie_id, SIMPLE_RAID_MAX_SQUAD):
		_update_raid_modal()


func _on_raid_modal_minus_pressed(zombie_id: String) -> void:
	if GameState.remove_from_squad(zombie_id):
		_update_raid_modal()


func _on_simple_raid_start_pressed() -> void:
	if GameState.get_total_selected_squad_size() <= 0:
		_set_raid_modal_status("Raise at least 1 zombie first.")
		return

	if raid_modal_start_button != null:
		raid_modal_start_button.disabled = true

	GameState.selected_destination_id = SIMPLE_DESTINATION_ID
	if not GameState.begin_selected_raid():
		_set_raid_modal_status("The squad is not ready.")
		_update_raid_modal()
		return

	SceneTransition.change_scene(RAID_SCENE)


func _on_viewport_size_changed() -> void:
	_update_farm_grid_layout()


func _open_raid_modal() -> void:
	GameState.selected_destination_id = SIMPLE_DESTINATION_ID
	GameState.reset_selected_squad()
	_auto_select_simple_squad()

	if raid_modal_layer != null:
		raid_modal_layer.visible = true

	_update_raid_modal()
	UIEffects.play_panel_entrance(raid_modal_panel)

	if GameState.get_total_selected_squad_size() <= 0:
		_set_status_message("Raise at least 1 zombie first.")


func _auto_select_simple_squad() -> void:
	var available_types: Array[String] = []
	for zombie_id in GameState.ZOMBIE_ORDER:
		if GameState.get_zombie_count(zombie_id) > 0:
			available_types.append(zombie_id)

	if available_types.size() != 1:
		return

	var only_zombie_id: String = available_types[0]
	var select_count: int = mini(SIMPLE_RAID_MAX_SQUAD, GameState.get_zombie_count(only_zombie_id))
	for _index in range(select_count):
		GameState.add_to_squad(only_zombie_id, SIMPLE_RAID_MAX_SQUAD)


func _update_raid_modal() -> void:
	if raid_modal_squad_label == null:
		return

	var squad_size: int = GameState.get_total_selected_squad_size()
	raid_modal_squad_label.text = "Squad size: %d / %d" % [squad_size, SIMPLE_RAID_MAX_SQUAD]

	for zombie_id in GameState.ZOMBIE_ORDER:
		var stored_label: Label = raid_modal_stored_labels.get(zombie_id) as Label
		if stored_label != null:
			stored_label.text = "Stored: %d" % GameState.get_zombie_count(zombie_id)

		var selected_label: Label = raid_modal_selected_labels.get(zombie_id) as Label
		if selected_label != null:
			selected_label.text = str(GameState.get_selected_squad_count(zombie_id))

		var plus_button: Button = raid_modal_plus_buttons.get(zombie_id) as Button
		if plus_button != null:
			plus_button.disabled = not GameState.can_add_to_squad(zombie_id, SIMPLE_RAID_MAX_SQUAD)

		var minus_button: Button = raid_modal_minus_buttons.get(zombie_id) as Button
		if minus_button != null:
			minus_button.disabled = GameState.get_selected_squad_count(zombie_id) <= 0

	if raid_modal_start_button != null:
		raid_modal_start_button.disabled = squad_size <= 0

	if squad_size <= 0:
		_set_raid_modal_status("Raise at least 1 zombie first.")
	else:
		_set_raid_modal_status("Squad ready.")


func _set_raid_modal_status(message: String) -> void:
	if raid_modal_status_label != null:
		raid_modal_status_label.text = message


func _reset_all_crops() -> void:
	for child in farm_grid.get_children():
		var tile: FarmTile = child as FarmTile
		if tile != null:
			tile.reset_crop()


func _set_status_message(message: String) -> void:
	if farm_status_label != null:
		farm_status_label.text = message


func _update_ui() -> void:
	if coins_pill != null:
		coins_pill.set_resource("Coins", GameState.coins, COIN_ACCENT_COLOR)

	if selected_seed_label != null:
		selected_seed_label.text = "Selected Seed: %s" % GameState.get_crop_display_name(GameState.selected_crop_id)

	if advanced_toggle_button != null:
		advanced_toggle_button.text = "Hide Advanced" if advanced_panel != null and advanced_panel.visible else "Advanced"
		advanced_toggle_button.set_pressed_no_signal(advanced_panel != null and advanced_panel.visible)

	if start_raid_button != null:
		var total_zombies: int = 0
		for zombie_id in GameState.ZOMBIE_ORDER:
			total_zombies += GameState.get_zombie_count(zombie_id)
		start_raid_button.tooltip_text = "" if total_zombies > 0 else "Raise at least 1 zombie first."

	for crop_id in GameState.CROP_ORDER:
		var seed_pill: ResourcePill = seed_pills.get(crop_id) as ResourcePill
		if seed_pill != null:
			seed_pill.set_resource(_get_seed_resource_name(crop_id), GameState.get_seed_count(crop_id), _get_seed_accent_color(crop_id))

		var seed_selection_button: Button = seed_selection_buttons.get(crop_id) as Button
		if seed_selection_button != null:
			seed_selection_button.text = "Plant %s (%d)" % [GameState.get_crop_display_name(crop_id), GameState.get_seed_count(crop_id)]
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
			seed_shop_button.text = "Buy %s (%d)" % [GameState.get_crop_display_name(crop_id), GameState.get_crop_seed_cost(crop_id)]
			seed_shop_button.disabled = GameState.coins < GameState.get_crop_seed_cost(crop_id)

	for zombie_id in GameState.ZOMBIE_ORDER:
		var zombie_count_pill: ResourcePill = zombie_count_pills.get(zombie_id) as ResourcePill
		if zombie_count_pill != null:
			zombie_count_pill.set_resource(GameState.get_zombie_count_name(zombie_id), GameState.get_zombie_count(zombie_id), _get_zombie_accent_color(zombie_id))

		var raise_button: Button = raise_zombie_buttons.get(zombie_id) as Button
		if raise_button != null:
			raise_button.text = "Raise %s (%d)" % [GameState.get_zombie_short_name(zombie_id), GameState.get_zombie_coin_cost(zombie_id)]
			raise_button.disabled = not GameState.can_raise_zombie(zombie_id)

	if raid_modal_layer != null and raid_modal_layer.visible:
		_update_raid_modal()
