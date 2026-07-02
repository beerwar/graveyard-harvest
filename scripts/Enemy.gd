extends Node2D

signal reached_base(enemy)

@export var speed := 35.0

var base_x := 36.0
var has_reached_base := false


func configure(base_target_x: float) -> void:
	base_x = base_target_x


func _process(delta: float) -> void:
	position.x -= speed * delta

	if not has_reached_base and position.x <= base_x:
		has_reached_base = true
		reached_base.emit(self)
		queue_free()


func _draw() -> void:
	var body_rect := Rect2(Vector2(-14.0, -14.0), Vector2(28.0, 28.0))
	draw_rect(body_rect, Color(0.70, 0.08, 0.08), true)
	draw_rect(body_rect, Color(0.25, 0.02, 0.02), false, 2.0)
	draw_circle(Vector2(-5.0, -4.0), 3.0, Color(1.0, 0.85, 0.65))
	draw_circle(Vector2(6.0, -4.0), 3.0, Color(1.0, 0.85, 0.65))
