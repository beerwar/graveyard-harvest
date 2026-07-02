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

enum Phase { DAY, NIGHT }

@export var farm_tile_scene: PackedScene

@onready var farm_grid: Node2D = $FarmGrid

var current_phase := Phase.DAY
var seeds := STARTING_SEEDS
var coins := 0
var coins_label: Label
var seeds_label: Label
var phase_label: Label
var phase_timer_label: Label
var shop_button: Button
var phase_timer: Timer


func _ready() -> void:
	_build_ui()
	_build_grid()
	_build_phase_timer()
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
	shop_button = _make_shop_button()
	stats_row.add_child(coins_label)
	stats_row.add_child(seeds_label)
	stats_row.add_child(shop_button)

	var phase_row := HBoxContainer.new()
	phase_row.name = "PhaseRow"
	phase_row.add_theme_constant_override("separation", 28)
	ui_column.add_child(phase_row)

	phase_label = _make_stat_label(Vector2(150.0, 28.0), 20)
	phase_timer_label = _make_stat_label(Vector2(150.0, 28.0), 20)
	phase_row.add_child(phase_label)
	phase_row.add_child(phase_timer_label)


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


func _start_phase(phase: int) -> void:
	current_phase = phase
	phase_timer.stop()
	phase_timer.wait_time = DAY_DURATION if current_phase == Phase.DAY else NIGHT_DURATION
	phase_timer.start()
	_apply_phase_visuals()
	_update_phase_ui()


func _apply_phase_visuals() -> void:
	if current_phase == Phase.NIGHT:
		farm_grid.modulate = Color(0.62, 0.70, 1.0)
	else:
		farm_grid.modulate = Color.WHITE

	queue_redraw()


func _on_phase_timer_timeout() -> void:
	if current_phase == Phase.DAY:
		_start_phase(Phase.NIGHT)
	else:
		_start_phase(Phase.DAY)


func _on_tile_clicked(tile) -> void:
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
	if coins < SEED_COST:
		return

	coins -= SEED_COST
	seeds += 1
	_update_ui()


func _update_ui() -> void:
	coins_label.text = "Coins: %d" % coins
	seeds_label.text = "Seeds: %d" % seeds
	shop_button.disabled = coins < SEED_COST


func _update_phase_ui() -> void:
	phase_label.text = "Phase: %s" % _get_phase_name()
	phase_timer_label.text = "Time: %ds" % _get_phase_seconds_left()


func _get_phase_name() -> String:
	return "Day" if current_phase == Phase.DAY else "Night"


func _get_phase_seconds_left() -> int:
	if phase_timer == null:
		return int(DAY_DURATION if current_phase == Phase.DAY else NIGHT_DURATION)

	return max(0, int(ceil(phase_timer.time_left)))
