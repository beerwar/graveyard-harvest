extends Node2D

const GRID_COLUMNS := 10
const GRID_ROWS := 6
const TILE_SIZE := Vector2(64.0, 64.0)
const TILE_GAP := 4.0
const GRID_ORIGIN := Vector2(60.0, 280.0)
const DAY_DURATION := 60.0
const NIGHT_DURATION := 30.0
const ENEMY_SPAWN_INTERVAL := 3.0
const BASE_STARTING_HEALTH := 10
const BASE_X := 36.0
const RAISED_ZOMBIE_COST := 20
const BASIC_ZOMBIE_ATTACK_DAMAGE := 1
const RAID_ZOMBIE_START_X := 54.0
const CROP_ROTROOT := "rotroot"
const CROP_MOON_MELON := "moon_melon"
const CROP_BONE_BERRY := "bone_berry"
const CROP_ORDER := [CROP_ROTROOT, CROP_MOON_MELON, CROP_BONE_BERRY]
const CROP_DATA := {
	"rotroot": {
		"display_name": "Rotroot",
		"growth_time": 8.0,
		"harvest_value": 3,
		"seed_cost": 2,
		"starting_seeds": 10,
	},
	"moon_melon": {
		"display_name": "Moon Melon",
		"growth_time": 15.0,
		"harvest_value": 8,
		"seed_cost": 5,
		"starting_seeds": 3,
	},
	"bone_berry": {
		"display_name": "Bone Berry",
		"growth_time": 25.0,
		"harvest_value": 15,
		"seed_cost": 10,
		"starting_seeds": 1,
	},
}

enum Phase { DAY, NIGHT }

@export var farm_tile_scene: PackedScene
@export var enemy_scene: PackedScene
@export var raid_zombie_scene: PackedScene

@onready var farm_grid: Node2D = $FarmGrid
@onready var enemies: Node2D = $Enemies
@onready var raid_zombies: Node2D = $RaidZombies

var current_phase: Phase = Phase.DAY
var coins := 0
var base_health := BASE_STARTING_HEALTH
var basic_zombies := 0
var is_game_over := false
var auto_cycle_enabled := true
var selected_crop_id := CROP_ROTROOT
var seed_counts := {}
var seed_labels := {}
var seed_shop_buttons := {}
var raid_zombie_restore_pending: Dictionary = {}
var coins_label: Label
var base_health_label: Label
var basic_zombies_label: Label
var phase_label: Label
var phase_timer_label: Label
var status_label: Label
var game_over_panel: VBoxContainer
var game_over_label: Label
var crop_select: OptionButton
var raise_zombie_button: Button
var send_zombie_button: Button
var toggle_phase_button: Button
var auto_cycle_button: Button
var restart_button: Button
var phase_timer: Timer
var enemy_spawn_timer: Timer


func _ready() -> void:
	randomize()
	_reset_seed_counts()
	_build_ui()
	_build_grid()
	_build_phase_timer()
	_build_enemy_spawn_timer()
	_start_phase(Phase.DAY)
	_update_ui()
	set_process(true)
	queue_redraw()


func _process(_delta: float) -> void:
	_update_phase_ui()


func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	var farm_size := Vector2(
		GRID_COLUMNS * TILE_SIZE.x + (GRID_COLUMNS - 1) * TILE_GAP,
		GRID_ROWS * TILE_SIZE.y + (GRID_ROWS - 1) * TILE_GAP
	)
	var farm_bounds := Rect2(GRID_ORIGIN - Vector2(10.0, 10.0), farm_size + Vector2(20.0, 20.0))
	var is_night := current_phase == Phase.NIGHT
	var background_color := Color(0.02, 0.03, 0.09) if is_night else Color(0.06, 0.08, 0.07)
	var farm_background_color := Color(0.07, 0.09, 0.16) if is_night else Color(0.12, 0.15, 0.11)
	var farm_border_color := Color(0.25, 0.31, 0.52) if is_night else Color(0.31, 0.28, 0.20)

	draw_rect(Rect2(Vector2.ZERO, viewport_size), background_color, true)
	draw_rect(farm_bounds, farm_background_color, true)
	draw_rect(farm_bounds, farm_border_color, false, 3.0)
	_draw_farm_base(farm_size, is_night)
	if is_game_over:
		draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.02, 0.01, 0.03, 0.55), true)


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
	margin.offset_bottom = 232.0
	ui_layer.add_child(margin)

	var ui_column := VBoxContainer.new()
	ui_column.name = "UIColumn"
	ui_column.add_theme_constant_override("separation", 4)
	margin.add_child(ui_column)

	var stats_row := HBoxContainer.new()
	stats_row.name = "StatsRow"
	stats_row.add_theme_constant_override("separation", 20)
	ui_column.add_child(stats_row)

	coins_label = _make_stat_label(Vector2(125.0, 28.0), 20)
	base_health_label = _make_stat_label(Vector2(170.0, 28.0), 20)
	phase_label = _make_stat_label(Vector2(125.0, 28.0), 20)
	phase_timer_label = _make_stat_label(Vector2(110.0, 28.0), 20)
	stats_row.add_child(coins_label)
	stats_row.add_child(base_health_label)
	stats_row.add_child(phase_label)
	stats_row.add_child(phase_timer_label)

	var seed_row := HBoxContainer.new()
	seed_row.name = "SeedRow"
	seed_row.add_theme_constant_override("separation", 14)
	ui_column.add_child(seed_row)

	for crop_id in CROP_ORDER:
		var seed_label := _make_stat_label(Vector2(230.0, 26.0), 18)
		seed_labels[crop_id] = seed_label
		seed_row.add_child(seed_label)

	var action_row := HBoxContainer.new()
	action_row.name = "ActionRow"
	action_row.add_theme_constant_override("separation", 8)
	ui_column.add_child(action_row)

	crop_select = _make_crop_select()
	action_row.add_child(crop_select)
	for crop_id in CROP_ORDER:
		var seed_shop_button := _make_seed_shop_button(crop_id)
		seed_shop_buttons[crop_id] = seed_shop_button
		action_row.add_child(seed_shop_button)

	var nursery_panel := PanelContainer.new()
	nursery_panel.name = "ZombieNurseryPanel"
	ui_column.add_child(nursery_panel)

	var nursery_row := HBoxContainer.new()
	nursery_row.name = "NurseryRow"
	nursery_row.add_theme_constant_override("separation", 8)
	nursery_panel.add_child(nursery_row)

	var nursery_label := _make_stat_label(Vector2(125.0, 30.0), 16)
	nursery_label.text = "Zombie Nursery"
	basic_zombies_label = _make_stat_label(Vector2(165.0, 30.0), 16)
	raise_zombie_button = _make_raise_zombie_button()
	send_zombie_button = _make_send_zombie_button()
	nursery_row.add_child(nursery_label)
	nursery_row.add_child(basic_zombies_label)
	nursery_row.add_child(raise_zombie_button)
	nursery_row.add_child(send_zombie_button)

	var debug_panel := PanelContainer.new()
	debug_panel.name = "DebugBetaPanel"
	ui_column.add_child(debug_panel)

	var debug_row := HBoxContainer.new()
	debug_row.name = "DebugRow"
	debug_row.add_theme_constant_override("separation", 8)
	debug_panel.add_child(debug_row)

	var debug_label := _make_stat_label(Vector2(105.0, 30.0), 16)
	debug_label.text = "Debug/Beta"
	toggle_phase_button = _make_toggle_phase_button()
	auto_cycle_button = _make_auto_cycle_button()
	debug_row.add_child(debug_label)
	debug_row.add_child(toggle_phase_button)
	debug_row.add_child(auto_cycle_button)

	status_label = _make_status_label()
	ui_layer.add_child(status_label)

	game_over_panel = _make_game_over_panel()
	ui_layer.add_child(game_over_panel)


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
	for crop_id in CROP_ORDER:
		option_button.add_item(_get_crop_display_name(crop_id))
	option_button.select(CROP_ORDER.find(selected_crop_id))
	option_button.item_selected.connect(_on_crop_selected)
	return option_button


func _make_seed_shop_button(crop_id: String) -> Button:
	var button := Button.new()
	button.name = "%sSeedButton" % _get_crop_display_name(crop_id).replace(" ", "")
	button.text = "Buy %s (%d)" % [_get_crop_display_name(crop_id), _get_crop_seed_cost(crop_id)]
	button.custom_minimum_size = Vector2(135.0, 36.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 13)
	button.pressed.connect(_on_seed_shop_button_pressed.bind(crop_id))
	return button


func _make_raise_zombie_button() -> Button:
	var button := Button.new()
	button.name = "RaiseZombieButton"
	button.text = "Raise Zombie (20)"
	button.custom_minimum_size = Vector2(180.0, 36.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(_on_raise_zombie_button_pressed)
	return button


func _make_send_zombie_button() -> Button:
	var button := Button.new()
	button.name = "SendZombieButton"
	button.text = "Send Zombie"
	button.custom_minimum_size = Vector2(150.0, 36.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(_on_send_zombie_button_pressed)
	return button


func _make_toggle_phase_button() -> Button:
	var button := Button.new()
	button.name = "TogglePhaseButton"
	button.text = "Toggle Day/Night"
	button.custom_minimum_size = Vector2(165.0, 32.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 15)
	button.pressed.connect(_on_toggle_phase_button_pressed)
	return button


func _make_auto_cycle_button() -> Button:
	var button := Button.new()
	button.name = "AutoCycleButton"
	button.toggle_mode = true
	button.button_pressed = auto_cycle_enabled
	button.custom_minimum_size = Vector2(165.0, 32.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 15)
	button.toggled.connect(_on_auto_cycle_button_toggled)
	return button


func _make_restart_button() -> Button:
	var button := Button.new()
	button.name = "RestartButton"
	button.text = "Restart"
	button.custom_minimum_size = Vector2(150.0, 40.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(_on_restart_button_pressed)
	return button


func _make_status_label() -> Label:
	var label := _make_stat_label(Vector2(400.0, 28.0), 20)
	label.name = "StatusLabel"
	label.anchor_right = 1.0
	label.offset_left = 16.0
	label.offset_top = 232.0
	label.offset_right = -16.0
	label.offset_bottom = 264.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _make_game_over_panel() -> VBoxContainer:
	var panel := VBoxContainer.new()
	panel.name = "GameOverPanel"
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -190.0
	panel.offset_top = -70.0
	panel.offset_right = 190.0
	panel.offset_bottom = 70.0
	panel.add_theme_constant_override("separation", 12)
	panel.visible = false

	game_over_label = _make_stat_label(Vector2(380.0, 44.0), 30)
	game_over_label.name = "GameOverLabel"
	game_over_label.text = "Game Over"
	game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(game_over_label)

	restart_button = _make_restart_button()
	panel.add_child(restart_button)
	return panel


func _reset_seed_counts() -> void:
	seed_counts.clear()
	for crop_id in CROP_ORDER:
		seed_counts[crop_id] = _get_crop_starting_seeds(crop_id)


func _get_seed_count(crop_id: String) -> int:
	return int(seed_counts.get(crop_id, 0))


func _get_crop_display_name(crop_id: String) -> String:
	return str(CROP_DATA[crop_id]["display_name"])


func _get_crop_growth_time(crop_id: String) -> float:
	return float(CROP_DATA[crop_id]["growth_time"])


func _get_crop_harvest_value(crop_id: String) -> int:
	return int(CROP_DATA[crop_id]["harvest_value"])


func _get_crop_seed_cost(crop_id: String) -> int:
	return int(CROP_DATA[crop_id]["seed_cost"])


func _get_crop_starting_seeds(crop_id: String) -> int:
	return int(CROP_DATA[crop_id]["starting_seeds"])


func _build_grid() -> void:
	if farm_tile_scene == null:
		push_error("Farm tile scene is not assigned.")
		return

	for row in range(GRID_ROWS):
		for column in range(GRID_COLUMNS):
			var tile = farm_tile_scene.instantiate()
			if not tile.has_signal("clicked") or not tile.has_method("plant") or not tile.has_method("harvest"):
				push_error("Farm tile scene must use the expected tile script.")
				continue

			tile.grid_position = Vector2i(column, row)
			tile.position = GRID_ORIGIN + Vector2(
				column * (TILE_SIZE.x + TILE_GAP),
				row * (TILE_SIZE.y + TILE_GAP)
			)
			tile.clicked.connect(_on_tile_clicked)
			farm_grid.add_child(tile)


func _build_phase_timer() -> void:
	phase_timer = Timer.new()
	phase_timer.name = "PhaseTimer"
	phase_timer.one_shot = true
	phase_timer.timeout.connect(_on_phase_timer_timeout)
	add_child(phase_timer)


func _build_enemy_spawn_timer() -> void:
	# TEMP BETA RAID TEST: these raiders are a placeholder pressure loop.
	# Later this should become an original raid/army system built around raised zombies.
	enemy_spawn_timer = Timer.new()
	enemy_spawn_timer.name = "EnemySpawnTimer"
	enemy_spawn_timer.wait_time = ENEMY_SPAWN_INTERVAL
	enemy_spawn_timer.one_shot = false
	enemy_spawn_timer.timeout.connect(_on_enemy_spawn_timer_timeout)
	add_child(enemy_spawn_timer)


func _start_phase(phase: Phase, show_retreat_message: bool = false) -> void:
	if is_game_over:
		return

	current_phase = phase
	phase_timer.stop()
	phase_timer.wait_time = DAY_DURATION if current_phase == Phase.DAY else NIGHT_DURATION
	phase_timer.start()
	_sync_phase_timer_pause()
	if current_phase == Phase.NIGHT:
		_set_status_message("")
		_start_enemy_waves()
	else:
		_stop_enemy_waves()
		var recalled_zombies: int = _recall_all_raid_zombies()
		if show_retreat_message:
			_retreat_all_enemies()
			if recalled_zombies > 0:
				_set_status_message("The zombie is returning to the nursery.")
			else:
				_set_status_message("The raiders retreated!")
		else:
			if recalled_zombies > 0:
				_set_status_message("The zombie is returning to the nursery.")
			else:
				_set_status_message("")
	_apply_phase_visuals()
	_update_phase_ui()
	_update_ui()


func _apply_phase_visuals() -> void:
	if current_phase == Phase.NIGHT:
		farm_grid.modulate = Color(0.62, 0.70, 1.0)
	else:
		farm_grid.modulate = Color.WHITE

	queue_redraw()


func _on_phase_timer_timeout() -> void:
	if is_game_over or not auto_cycle_enabled:
		return

	if current_phase == Phase.DAY:
		_start_phase(Phase.NIGHT)
	else:
		_start_phase(Phase.DAY, true)


func _start_enemy_waves() -> void:
	# Temporary beta combat hook; keep isolated from farming/economy systems.
	if enemy_spawn_timer == null or is_game_over:
		return

	enemy_spawn_timer.start()


func _stop_enemy_waves() -> void:
	if enemy_spawn_timer == null:
		return

	enemy_spawn_timer.stop()


func _on_enemy_spawn_timer_timeout() -> void:
	if is_game_over or current_phase != Phase.NIGHT:
		return

	_spawn_enemy()


func _spawn_enemy() -> void:
	# Temporary beta raid target spawn. Avoid building long-term lane-defense logic here.
	if is_game_over:
		return

	if enemy_scene == null:
		push_error("Enemy scene is not assigned.")
		return

	var enemy = enemy_scene.instantiate()
	if not enemy.has_signal("reached_base") or not enemy.has_method("configure"):
		push_error("Enemy scene must use the expected enemy script.")
		enemy.queue_free()
		return

	var viewport_size := get_viewport_rect().size
	var spawn_x := viewport_size.x + 32.0
	var farm_top := GRID_ORIGIN.y + TILE_SIZE.y * 0.5
	var farm_bottom := GRID_ORIGIN.y + (GRID_ROWS - 1) * (TILE_SIZE.y + TILE_GAP) + TILE_SIZE.y * 0.5
	enemy.position = Vector2(spawn_x, randf_range(farm_top, farm_bottom))
	enemy.configure(BASE_X)
	enemy.reached_base.connect(_on_enemy_reached_base)
	enemy.add_to_group("enemies")
	enemies.add_child(enemy)
	_update_ui()


func _on_enemy_reached_base(_enemy) -> void:
	if is_game_over:
		return

	base_health = max(0, base_health - 1)
	if base_health <= 0:
		_enter_game_over()
	else:
		_update_ui()
	queue_redraw()


func _on_tile_clicked(tile) -> void:
	if is_game_over:
		return

	if tile.is_empty():
		if _get_seed_count(selected_crop_id) <= 0:
			return

		if tile.plant(selected_crop_id, _get_crop_growth_time(selected_crop_id)):
			seed_counts[selected_crop_id] = _get_seed_count(selected_crop_id) - 1
			_update_ui()
	elif tile.is_ready():
		var harvested_crop_id = tile.harvest()
		if harvested_crop_id != "":
			coins += _get_crop_harvest_value(harvested_crop_id)
			_update_ui()


func _on_crop_selected(index: int) -> void:
	if index < 0 or index >= CROP_ORDER.size():
		return

	selected_crop_id = CROP_ORDER[index]


func _on_seed_shop_button_pressed(crop_id: String) -> void:
	var seed_cost := _get_crop_seed_cost(crop_id)
	if is_game_over or coins < seed_cost:
		return

	coins -= seed_cost
	seed_counts[crop_id] = _get_seed_count(crop_id) + 1
	_update_ui()


func _on_toggle_phase_button_pressed() -> void:
	if is_game_over:
		return

	if current_phase == Phase.DAY:
		_start_phase(Phase.NIGHT)
	else:
		_start_phase(Phase.DAY, true)
	_update_ui()


func _on_auto_cycle_button_toggled(pressed: bool) -> void:
	if is_game_over:
		_update_ui()
		return

	auto_cycle_enabled = pressed
	_sync_phase_timer_pause()
	_update_ui()


func _on_raise_zombie_button_pressed() -> void:
	if is_game_over or coins < RAISED_ZOMBIE_COST:
		return

	coins -= RAISED_ZOMBIE_COST
	basic_zombies += 1
	_set_status_message("A Basic Zombie joined the nursery.")
	_update_ui()


func _on_send_zombie_button_pressed() -> void:
	if is_game_over or current_phase != Phase.NIGHT or basic_zombies <= 0:
		return

	var target: Node2D = _get_random_attackable_enemy()
	if target == null:
		return

	if not _spawn_raid_zombie(target):
		return

	basic_zombies -= 1
	_set_status_message("A Basic Zombie joined the raid!")
	_update_ui()


func _spawn_raid_zombie(target: Node2D) -> bool:
	if raid_zombie_scene == null:
		push_error("Raid zombie scene is not assigned.")
		return false

	var raid_zombie := raid_zombie_scene.instantiate() as Node2D
	if raid_zombie == null or not raid_zombie.has_method("configure"):
		push_error("Raid zombie scene must use the expected raid zombie script.")
		if raid_zombie != null:
			raid_zombie.queue_free()
		return false

	if not raid_zombie.has_signal("attack_landed") or not raid_zombie.has_signal("returning_to_nursery") or not raid_zombie.has_signal("returned_to_nursery"):
		push_error("Raid zombie scene must provide the expected raid zombie signals.")
		raid_zombie.queue_free()
		return false

	var start_position: Vector2 = _get_raid_zombie_start_position(target.global_position.y)
	raid_zombies.add_child(raid_zombie)
	raid_zombie.global_position = start_position
	raid_zombie.add_to_group("raid_zombies")
	var raid_zombie_id: int = raid_zombie.get_instance_id()
	raid_zombie_restore_pending[raid_zombie_id] = true
	raid_zombie.connect("attack_landed", Callable(self, "_on_raid_zombie_attack_landed"))
	raid_zombie.connect("returning_to_nursery", Callable(self, "_on_raid_zombie_returning"))
	raid_zombie.connect("returned_to_nursery", Callable(self, "_on_raid_zombie_returned").bind(raid_zombie_id))
	raid_zombie.call("configure", enemies, target, start_position, BASIC_ZOMBIE_ATTACK_DAMAGE)
	return true


func _get_raid_zombie_start_position(target_y: float) -> Vector2:
	var farm_top: float = GRID_ORIGIN.y + TILE_SIZE.y * 0.5
	var farm_bottom: float = GRID_ORIGIN.y + (GRID_ROWS - 1) * (TILE_SIZE.y + TILE_GAP) + TILE_SIZE.y * 0.5
	return Vector2(RAID_ZOMBIE_START_X, clampf(target_y, farm_top, farm_bottom))


func _on_raid_zombie_attack_landed() -> void:
	_set_status_message("The zombie struck a raider!")
	_update_ui()


func _on_raid_zombie_returning() -> void:
	_set_status_message("The zombie is returning to the nursery.")
	_update_ui()


func _on_raid_zombie_returned(raid_zombie_id: int) -> void:
	if raid_zombie_restore_pending.has(raid_zombie_id):
		raid_zombie_restore_pending.erase(raid_zombie_id)
		basic_zombies += 1
		_set_status_message("The zombie returned safely.")
	_update_ui()


func _get_random_attackable_enemy() -> Node2D:
	var attackable_enemies: Array[Node2D] = []
	for enemy in enemies.get_children():
		var enemy_node := enemy as Node2D
		if enemy_node != null and is_instance_valid(enemy_node) and not enemy_node.is_queued_for_deletion() and enemy_node.has_method("take_damage"):
			attackable_enemies.append(enemy_node)

	if attackable_enemies.is_empty():
		return null

	var random_index: int = randi() % attackable_enemies.size()
	return attackable_enemies[random_index]


func _has_attackable_enemy() -> bool:
	for enemy in enemies.get_children():
		var enemy_node := enemy as Node2D
		if enemy_node != null and is_instance_valid(enemy_node) and not enemy_node.is_queued_for_deletion() and enemy_node.has_method("take_damage"):
			return true

	return false


func _sync_phase_timer_pause() -> void:
	if phase_timer == null:
		return

	phase_timer.paused = is_game_over or not auto_cycle_enabled


func _enter_game_over() -> void:
	if is_game_over:
		return

	is_game_over = true
	_stop_enemy_waves()
	_clear_all_raid_zombies()
	if phase_timer != null:
		phase_timer.stop()
	_sync_phase_timer_pause()
	_set_status_message("")
	game_over_panel.visible = true
	_update_ui()
	_update_phase_ui()


func _on_restart_button_pressed() -> void:
	_reset_game()


func _reset_game() -> void:
	is_game_over = false
	auto_cycle_enabled = true
	coins = 0
	basic_zombies = 0
	selected_crop_id = CROP_ROTROOT
	_reset_seed_counts()
	base_health = BASE_STARTING_HEALTH
	_clear_all_enemies()
	_clear_all_raid_zombies()
	_reset_all_crops()
	_set_status_message("")
	game_over_panel.visible = false
	_start_phase(Phase.DAY)
	_update_ui()
	queue_redraw()


func _clear_all_enemies() -> void:
	for enemy in enemies.get_children():
		enemies.remove_child(enemy)
		enemy.queue_free()
	_update_ui()


func _retreat_all_enemies() -> void:
	_clear_all_enemies()


func _clear_all_raid_zombies() -> void:
	raid_zombie_restore_pending.clear()
	for raid_zombie in raid_zombies.get_children():
		raid_zombies.remove_child(raid_zombie)
		raid_zombie.queue_free()
	_update_ui()


func _recall_all_raid_zombies() -> int:
	var recalled_count: int = 0
	for raid_zombie in raid_zombies.get_children():
		var raid_zombie_node := raid_zombie as Node
		if raid_zombie_node != null and raid_zombie_node.has_method("recall_to_nursery"):
			raid_zombie_node.call("recall_to_nursery")
			recalled_count += 1

	return recalled_count


func _reset_all_crops() -> void:
	for tile in farm_grid.get_children():
		if tile.has_method("reset_crop"):
			tile.reset_crop()


func _set_status_message(message: String) -> void:
	if status_label != null:
		status_label.text = message


func _update_ui() -> void:
	coins_label.text = "Coins: %d" % coins
	base_health_label.text = "Base Health: %d" % base_health
	if basic_zombies_label != null:
		basic_zombies_label.text = "Basic Zombies: %d" % basic_zombies

	for crop_id in CROP_ORDER:
		var seed_label := seed_labels.get(crop_id) as Label
		if seed_label != null:
			seed_label.text = "%s Seeds: %d" % [_get_crop_display_name(crop_id), _get_seed_count(crop_id)]

		var seed_shop_button := seed_shop_buttons.get(crop_id) as Button
		if seed_shop_button != null:
			seed_shop_button.disabled = is_game_over or coins < _get_crop_seed_cost(crop_id)

	if crop_select != null:
		crop_select.disabled = is_game_over
		crop_select.select(CROP_ORDER.find(selected_crop_id))

	if raise_zombie_button != null:
		raise_zombie_button.disabled = is_game_over or coins < RAISED_ZOMBIE_COST
	if send_zombie_button != null:
		send_zombie_button.visible = current_phase == Phase.NIGHT and not is_game_over
		send_zombie_button.disabled = is_game_over or current_phase != Phase.NIGHT or basic_zombies <= 0 or not _has_attackable_enemy()
	if toggle_phase_button != null:
		toggle_phase_button.disabled = is_game_over
	if auto_cycle_button != null:
		auto_cycle_button.disabled = is_game_over
		auto_cycle_button.set_pressed_no_signal(auto_cycle_enabled)
		auto_cycle_button.text = "Auto Cycle: ON" if auto_cycle_enabled else "Auto Cycle: OFF"
	if restart_button != null:
		restart_button.disabled = false


func _update_phase_ui() -> void:
	phase_label.text = "Phase: %s" % _get_phase_name()
	phase_timer_label.text = "Time: %ds" % _get_phase_seconds_left()


func _get_phase_name() -> String:
	if is_game_over:
		return "Game Over"

	return "Day" if current_phase == Phase.DAY else "Night"


func _get_phase_seconds_left() -> int:
	if is_game_over:
		return 0

	if phase_timer == null:
		return int(DAY_DURATION if current_phase == Phase.DAY else NIGHT_DURATION)

	return max(0, int(ceil(phase_timer.time_left)))


func _draw_farm_base(farm_size: Vector2, is_night: bool) -> void:
	var base_rect := Rect2(Vector2(BASE_X - 10.0, GRID_ORIGIN.y - 8.0), Vector2(20.0, farm_size.y + 16.0))
	var base_color := Color(0.46, 0.18, 0.18) if is_night else Color(0.50, 0.24, 0.18)
	var base_border_color := Color(0.88, 0.42, 0.32) if base_health > 0 else Color(0.25, 0.25, 0.25)

	draw_rect(base_rect, base_color, true)
	draw_rect(base_rect, base_border_color, false, 2.0)
