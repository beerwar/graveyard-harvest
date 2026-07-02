extends Node2D

const GRID_COLUMNS := 10
const GRID_ROWS := 6
const TILE_SIZE := Vector2(64.0, 64.0)
const TILE_GAP := 4.0
const GRID_ORIGIN := Vector2(60.0, 96.0)
const STARTING_SEEDS := 10
const HARVEST_VALUE := 5
const SEED_COST := 3

@export var farm_tile_scene: PackedScene

@onready var farm_grid: Node2D = $FarmGrid

var seeds := STARTING_SEEDS
var coins := 0
var coins_label: Label
var seeds_label: Label
var shop_button: Button


func _ready() -> void:
	_build_ui()
	_build_grid()
	_update_ui()
	queue_redraw()


func _draw() -> void:
	var viewport_size := get_viewport_rect().size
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
	margin.offset_bottom = 64.0
	ui_layer.add_child(margin)

	var stats_row := HBoxContainer.new()
	stats_row.name = "StatsRow"
	stats_row.add_theme_constant_override("separation", 28)
	margin.add_child(stats_row)

	coins_label = _make_stat_label()
	seeds_label = _make_stat_label()
	shop_button = _make_shop_button()
	stats_row.add_child(coins_label)
	stats_row.add_child(seeds_label)
	stats_row.add_child(shop_button)


func _make_stat_label() -> Label:
	var label := Label.new()
	label.custom_minimum_size = Vector2(150.0, 32.0)
	label.add_theme_color_override("font_color", Color(0.93, 0.88, 0.72))
	label.add_theme_font_size_override("font_size", 24)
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
