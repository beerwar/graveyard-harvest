extends Node2D

const GRID_COLUMNS := 10
const GRID_ROWS := 6
const TILE_SIZE := Vector2(64.0, 64.0)
const TILE_GAP := 4.0
const GRID_ORIGIN := Vector2(60.0, 96.0)
const STARTING_SEEDS := 10
const HARVEST_VALUE := 5
const SEED_COST := 3
const DAY_DURATION := 60.0
const NIGHT_DURATION := 30.0
const ENEMY_SPAWN_INTERVAL := 3.0
const BASE_STARTING_HEALTH := 10
const BASE_X := 36.0
const ZOMBIE_DEFENDER_COST := 20

enum Phase { DAY, NIGHT }

@export var farm_tile_scene: PackedScene
@export var enemy_scene: PackedScene
@export var zombie_defender_scene: PackedScene

@onready var farm_grid: Node2D = $FarmGrid
@onready var enemies: Node2D = $Enemies
@onready var defenders: Node2D = $Defenders

var current_phase := Phase.DAY
var seeds := STARTING_SEEDS
var coins := 0
var base_health := BASE_STARTING_HEALTH
var is_game_over := false
var is_placing_zombie_defender := false
var defender_tiles := {}
var coins_label: Label
var seeds_label: Label
var base_health_label: Label
var phase_label: Label
var phase_timer_label: Label
var status_label: Label
var game_over_panel: VBoxContainer
var game_over_label: Label
var shop_button: Button
var zombie_defender_button: Button
var restart_button: Button
var phase_timer: Timer
var enemy_spawn_timer: Timer


func _ready() -> void:
	randomize()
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
	margin.offset_bottom = 92.0
	ui_layer.add_child(margin)

	var ui_column := VBoxContainer.new()
	ui_column.name = "UIColumn"
	ui_column.add_theme_constant_override("separation", 4)
	margin.add_child(ui_column)

	var stats_row := HBoxContainer.new()
	stats_row.name = "StatsRow"
	stats_row.add_theme_constant_override("separation", 28)
	ui_column.add_child(stats_row)

	coins_label = _make_stat_label()
	seeds_label = _make_stat_label()
	base_health_label = _make_stat_label(Vector2(190.0, 32.0))
	stats_row.add_child(coins_label)
	stats_row.add_child(seeds_label)
	stats_row.add_child(base_health_label)

	var phase_row := HBoxContainer.new()
	phase_row.name = "PhaseRow"
	phase_row.add_theme_constant_override("separation", 12)
	ui_column.add_child(phase_row)

	phase_label = _make_stat_label(Vector2(150.0, 28.0), 20)
	phase_timer_label = _make_stat_label(Vector2(150.0, 28.0), 20)
	shop_button = _make_shop_button()
	zombie_defender_button = _make_zombie_defender_button()
	phase_row.add_child(phase_label)
	phase_row.add_child(phase_timer_label)
	phase_row.add_child(shop_button)
	phase_row.add_child(zombie_defender_button)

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


func _make_shop_button() -> Button:
	var button := Button.new()
	button.name = "ShopButton"
	button.text = "Shop: Buy Seed (3)"
	button.custom_minimum_size = Vector2(190.0, 36.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(_on_shop_button_pressed)
	return button


func _make_zombie_defender_button() -> Button:
	var button := Button.new()
	button.name = "ZombieDefenderButton"
	button.text = "Place Zombie (20)"
	button.toggle_mode = true
	button.custom_minimum_size = Vector2(190.0, 36.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 18)
	button.toggled.connect(_on_zombie_defender_button_toggled)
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
	label.offset_top = 88.0
	label.offset_right = -16.0
	label.offset_bottom = 120.0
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
	enemy_spawn_timer = Timer.new()
	enemy_spawn_timer.name = "EnemySpawnTimer"
	enemy_spawn_timer.wait_time = ENEMY_SPAWN_INTERVAL
	enemy_spawn_timer.one_shot = false
	enemy_spawn_timer.timeout.connect(_on_enemy_spawn_timer_timeout)
	add_child(enemy_spawn_timer)


func _start_phase(phase: int, show_retreat_message := false) -> void:
	if is_game_over:
		return

	current_phase = phase
	phase_timer.stop()
	phase_timer.wait_time = DAY_DURATION if current_phase == Phase.DAY else NIGHT_DURATION
	phase_timer.start()
	if current_phase == Phase.NIGHT:
		_set_status_message("")
		_start_enemy_waves()
	else:
		_stop_enemy_waves()
		if show_retreat_message:
			_retreat_all_enemies()
			_set_status_message("The raiders retreated!")
		else:
			_set_status_message("")
	_apply_phase_visuals()
	_update_phase_ui()


func _apply_phase_visuals() -> void:
	if current_phase == Phase.NIGHT:
		farm_grid.modulate = Color(0.62, 0.70, 1.0)
	else:
		farm_grid.modulate = Color.WHITE

	_set_defenders_active(current_phase == Phase.NIGHT)
	queue_redraw()


func _on_phase_timer_timeout() -> void:
	if is_game_over:
		return

	if current_phase == Phase.DAY:
		_start_phase(Phase.NIGHT)
	else:
		_start_phase(Phase.DAY, true)


func _start_enemy_waves() -> void:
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

	if is_placing_zombie_defender:
		_try_place_zombie_defender(tile)
		return

	if defender_tiles.has(tile.grid_position):
		return

	if tile.is_empty():
		if seeds <= 0:
			return

		if tile.plant():
			seeds -= 1
			_update_ui()
	elif tile.is_ready():
		if tile.harvest():
			coins += HARVEST_VALUE
			_update_ui()


func _on_shop_button_pressed() -> void:
	if is_game_over or coins < SEED_COST:
		return

	coins -= SEED_COST
	seeds += 1
	_update_ui()


func _on_zombie_defender_button_toggled(pressed: bool) -> void:
	if is_game_over:
		_set_zombie_defender_placement_mode(false)
		return

	if pressed and coins < ZOMBIE_DEFENDER_COST:
		_set_zombie_defender_placement_mode(false)
		return

	_set_zombie_defender_placement_mode(pressed)


func _try_place_zombie_defender(tile) -> void:
	if is_game_over or coins < ZOMBIE_DEFENDER_COST:
		_set_zombie_defender_placement_mode(false)
		_update_ui()
		return

	if not _is_valid_zombie_defender_tile(tile):
		return

	if zombie_defender_scene == null:
		push_error("Zombie defender scene is not assigned.")
		_set_zombie_defender_placement_mode(false)
		return

	var zombie_defender = zombie_defender_scene.instantiate()
	if not zombie_defender.has_method("configure") or not zombie_defender.has_method("set_attacks_enabled"):
		push_error("Zombie defender scene must use the expected defender script.")
		zombie_defender.queue_free()
		_set_zombie_defender_placement_mode(false)
		return

	coins -= ZOMBIE_DEFENDER_COST
	defender_tiles[tile.grid_position] = zombie_defender
	zombie_defender.position = tile.position + TILE_SIZE * 0.5
	zombie_defender.configure(enemies)
	zombie_defender.set_attacks_enabled(current_phase == Phase.NIGHT)
	defenders.add_child(zombie_defender)
	_set_zombie_defender_placement_mode(false)
	_update_ui()


func _is_valid_zombie_defender_tile(tile) -> bool:
	return tile.is_empty() and not defender_tiles.has(tile.grid_position)


func _set_zombie_defender_placement_mode(active: bool) -> void:
	is_placing_zombie_defender = active and not is_game_over
	if zombie_defender_button == null:
		return

	zombie_defender_button.set_pressed_no_signal(is_placing_zombie_defender)
	zombie_defender_button.text = "Pick Empty Tile" if is_placing_zombie_defender else "Place Zombie (20)"


func _set_defenders_active(active: bool) -> void:
	for defender in defenders.get_children():
		if defender.has_method("set_attacks_enabled"):
			defender.set_attacks_enabled(active)


func _enter_game_over() -> void:
	if is_game_over:
		return

	is_game_over = true
	_stop_enemy_waves()
	if phase_timer != null:
		phase_timer.stop()
	_set_zombie_defender_placement_mode(false)
	_set_defenders_active(false)
	_set_status_message("")
	game_over_panel.visible = true
	_update_ui()
	_update_phase_ui()


func _on_restart_button_pressed() -> void:
	_reset_game()


func _reset_game() -> void:
	is_game_over = false
	coins = 0
	seeds = STARTING_SEEDS
	base_health = BASE_STARTING_HEALTH
	defender_tiles.clear()
	_set_zombie_defender_placement_mode(false)
	_clear_all_enemies()
	_clear_all_defenders()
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


func _retreat_all_enemies() -> void:
	_clear_all_enemies()


func _clear_all_defenders() -> void:
	for defender in defenders.get_children():
		defenders.remove_child(defender)
		defender.queue_free()


func _reset_all_crops() -> void:
	for tile in farm_grid.get_children():
		if tile.has_method("reset_crop"):
			tile.reset_crop()


func _set_status_message(message: String) -> void:
	if status_label != null:
		status_label.text = message


func _update_ui() -> void:
	if is_placing_zombie_defender and coins < ZOMBIE_DEFENDER_COST:
		_set_zombie_defender_placement_mode(false)

	coins_label.text = "Coins: %d" % coins
	seeds_label.text = "Seeds: %d" % seeds
	base_health_label.text = "Base Health: %d" % base_health
	shop_button.disabled = is_game_over or coins < SEED_COST
	zombie_defender_button.disabled = is_game_over or (coins < ZOMBIE_DEFENDER_COST and not is_placing_zombie_defender)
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
