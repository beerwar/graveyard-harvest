extends Node2D
class_name FarmTile

signal clicked(tile)

const TILE_SIZE := Vector2(64.0, 64.0)
const GROW_TIME := 10.0

enum CropState { EMPTY, GROWING, READY }

@onready var click_area: Area2D = $ClickArea

var grid_position := Vector2i.ZERO
var crop_state := CropState.EMPTY
var growth_elapsed := 0.0


func _ready() -> void:
	set_process(false)
	click_area.input_event.connect(_on_click_area_input_event)
	queue_redraw()


func is_empty() -> bool:
	return crop_state == CropState.EMPTY


func is_ready() -> bool:
	return crop_state == CropState.READY


func plant() -> bool:
	if crop_state != CropState.EMPTY:
		return false

	crop_state = CropState.GROWING
	growth_elapsed = 0.0
	set_process(true)
	queue_redraw()
	return true


func harvest() -> bool:
	if crop_state != CropState.READY:
		return false

	crop_state = CropState.EMPTY
	growth_elapsed = 0.0
	set_process(false)
	queue_redraw()
	return true


func reset_crop() -> void:
	crop_state = CropState.EMPTY
	growth_elapsed = 0.0
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	if crop_state != CropState.GROWING:
		return

	growth_elapsed += delta
	if growth_elapsed >= GROW_TIME:
		growth_elapsed = GROW_TIME
		crop_state = CropState.READY
		set_process(false)

	queue_redraw()


func _on_click_area_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		clicked.emit(self)
		get_viewport().set_input_as_handled()


func _draw() -> void:
	var tile_rect := Rect2(Vector2.ZERO, TILE_SIZE)
	draw_rect(tile_rect, Color(0.20, 0.13, 0.09), true)
	draw_rect(tile_rect, Color(0.34, 0.27, 0.19), false, 2.0)
	_draw_soil_lines()

	match crop_state:
		CropState.GROWING:
			_draw_growing_crop()
		CropState.READY:
			_draw_ready_crop()


func _draw_soil_lines() -> void:
	for y in [17.0, 32.0, 47.0]:
		draw_line(
			Vector2(8.0, y),
			Vector2(TILE_SIZE.x - 8.0, y + 3.0),
			Color(0.28, 0.19, 0.13),
			1.0
		)


func _draw_growing_crop() -> void:
	var progress := growth_elapsed / GROW_TIME
	var center := TILE_SIZE * 0.5
	var stem_height := 12.0 + 18.0 * progress
	var stem_base := center + Vector2(0.0, 14.0)
	var stem_tip := stem_base - Vector2(0.0, stem_height)

	draw_circle(stem_base, 8.0, Color(0.12, 0.09, 0.06))
	draw_line(stem_base, stem_tip, Color(0.33, 0.59, 0.28), 4.0)
	draw_circle(stem_tip + Vector2(-7.0, 4.0), 4.0 + 4.0 * progress, Color(0.40, 0.70, 0.33))
	draw_circle(stem_tip + Vector2(7.0, 3.0), 4.0 + 4.0 * progress, Color(0.47, 0.76, 0.36))


func _draw_ready_crop() -> void:
	var center := TILE_SIZE * 0.5

	draw_circle(center + Vector2(0.0, 12.0), 10.0, Color(0.12, 0.09, 0.06))
	draw_circle(center, 17.0, Color(0.55, 0.81, 0.38))
	draw_circle(center + Vector2(-6.0, -5.0), 8.0, Color(0.68, 0.91, 0.46))
	draw_circle(center + Vector2(8.0, -1.0), 7.0, Color(0.45, 0.70, 0.31))
	draw_rect(Rect2(center + Vector2(-3.0, -24.0), Vector2(6.0, 12.0)), Color(0.27, 0.40, 0.20), true)
