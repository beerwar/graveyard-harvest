extends Node2D
class_name FarmTile

signal clicked(tile)

const TILE_SIZE := Vector2(64.0, 64.0)
const DEFAULT_GROW_TIME := 10.0
const CROP_ROTROOT := "rotroot"
const CROP_MOON_MELON := "moon_melon"
const CROP_BONE_BERRY := "bone_berry"

enum CropState { EMPTY, GROWING, READY }

@onready var click_area: Area2D = $ClickArea

var grid_position: Vector2i = Vector2i.ZERO
var crop_state: CropState = CropState.EMPTY
var crop_id: String = ""
var growth_time: float = DEFAULT_GROW_TIME
var growth_elapsed: float = 0.0


func _ready() -> void:
	set_process(false)
	click_area.input_event.connect(_on_click_area_input_event)
	queue_redraw()


func is_empty() -> bool:
	return crop_state == CropState.EMPTY


func is_ready() -> bool:
	return crop_state == CropState.READY


func plant(new_crop_id: String, new_growth_time: float) -> bool:
	if crop_state != CropState.EMPTY:
		return false

	crop_id = new_crop_id
	growth_time = new_growth_time
	crop_state = CropState.GROWING
	growth_elapsed = 0.0
	set_process(true)
	queue_redraw()
	return true


func harvest() -> String:
	if crop_state != CropState.READY:
		return ""

	var harvested_crop_id := crop_id
	reset_crop()
	return harvested_crop_id


func reset_crop() -> void:
	crop_state = CropState.EMPTY
	crop_id = ""
	growth_time = DEFAULT_GROW_TIME
	growth_elapsed = 0.0
	set_process(false)
	queue_redraw()


func restore_crop(restored_crop_id: String, restored_growth_time: float, restored_growth_elapsed: float) -> void:
	crop_id = restored_crop_id
	growth_time = maxf(0.1, restored_growth_time)
	growth_elapsed = clampf(restored_growth_elapsed, 0.0, growth_time)

	if growth_elapsed >= growth_time:
		growth_elapsed = growth_time
		crop_state = CropState.READY
		set_process(false)
	else:
		crop_state = CropState.GROWING
		set_process(true)

	queue_redraw()


func _process(delta: float) -> void:
	if crop_state != CropState.GROWING:
		return

	growth_elapsed += delta
	if growth_elapsed >= growth_time:
		growth_elapsed = growth_time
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
			_draw_crop(false)
		CropState.READY:
			_draw_crop(true)


func _draw_soil_lines() -> void:
	for y in [17.0, 32.0, 47.0]:
		draw_line(
			Vector2(8.0, y),
			Vector2(TILE_SIZE.x - 8.0, y + 3.0),
			Color(0.28, 0.19, 0.13),
			1.0
		)


func _draw_crop(is_ready_crop: bool) -> void:
	var progress: float = 1.0 if is_ready_crop else clampf(growth_elapsed / maxf(0.1, growth_time), 0.0, 1.0)
	match crop_id:
		CROP_MOON_MELON:
			_draw_moon_melon(progress)
		CROP_BONE_BERRY:
			_draw_bone_berry(progress)
		_:
			_draw_rotroot(progress)


func _draw_rotroot(progress: float) -> void:
	var center := TILE_SIZE * 0.5
	var root_radius := 7.0 + 9.0 * progress
	var root_center := center + Vector2(0.0, 11.0 - 4.0 * progress)
	var leaf_tip := center + Vector2(0.0, 2.0 - 16.0 * progress)

	draw_circle(root_center, root_radius, Color(0.58, 0.24, 0.52))
	draw_circle(root_center + Vector2(-5.0, -3.0), root_radius * 0.45, Color(0.72, 0.38, 0.65))
	draw_line(root_center + Vector2(0.0, -root_radius), leaf_tip, Color(0.34, 0.70, 0.34), 4.0)
	draw_circle(leaf_tip + Vector2(-7.0, 4.0), 3.0 + 4.0 * progress, Color(0.43, 0.82, 0.36))
	draw_circle(leaf_tip + Vector2(7.0, 3.0), 3.0 + 4.0 * progress, Color(0.53, 0.90, 0.42))


func _draw_moon_melon(progress: float) -> void:
	var center := TILE_SIZE * 0.5
	var melon_radius := 8.0 + 12.0 * progress
	var melon_center := center + Vector2(0.0, 8.0 - 6.0 * progress)

	draw_circle(melon_center + Vector2(0.0, 8.0), 8.0, Color(0.11, 0.08, 0.12))
	draw_circle(melon_center, melon_radius, Color(0.42, 0.61, 0.96))
	draw_circle(melon_center + Vector2(7.0, -2.0), melon_radius * 0.82, Color(0.20, 0.20, 0.48))
	draw_arc(melon_center, melon_radius + 2.0, -1.2, 1.2, 16, Color(0.82, 0.88, 1.0), 2.0)
	draw_circle(melon_center + Vector2(-8.0, -8.0), 2.0 + 2.0 * progress, Color(0.95, 0.92, 0.54))


func _draw_bone_berry(progress: float) -> void:
	var center := TILE_SIZE * 0.5
	var stem_base := center + Vector2(0.0, 17.0)
	var stem_tip := center + Vector2(0.0, 16.0 - 32.0 * progress)
	var berry_radius := 3.0 + 4.0 * progress

	draw_line(stem_base, stem_tip, Color(0.82, 0.78, 0.62), 4.0)
	draw_circle(stem_tip + Vector2(-9.0, 5.0), berry_radius, Color(0.86, 0.88, 0.73))
	draw_circle(stem_tip + Vector2(8.0, 2.0), berry_radius, Color(0.93, 0.92, 0.80))
	draw_circle(stem_tip + Vector2(0.0, -7.0), berry_radius, Color(0.78, 0.75, 0.62))
	draw_circle(stem_tip + Vector2(-2.0, 6.0), maxf(2.0, berry_radius * 0.45), Color(0.63, 0.28, 0.70))
	draw_line(stem_tip + Vector2(-5.0, -12.0), stem_tip + Vector2(5.0, -12.0), Color(0.96, 0.92, 0.78), 3.0)
