extends Node2D

# Temporary beta raid target. These walking raiders keep nighttime pressure
# testable for now, but the long-term direction is a farm-raised zombie
# raid/army system rather than lane defense.
signal reached_base(enemy)

@export var speed := 35.0
@export var max_health := 3

var base_x := 36.0
var health := max_health
var has_reached_base := false


func _ready() -> void:
	health = max_health


func configure(base_target_x: float) -> void:
	base_x = base_target_x


func _process(delta: float) -> void:
	position.x -= speed * delta

	if not has_reached_base and position.x <= base_x:
		has_reached_base = true
		reached_base.emit(self)
		queue_free()


func take_damage(amount: int) -> void:
	if has_reached_base:
		return

	health -= amount
	if health <= 0:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var body_rect := Rect2(Vector2(-14.0, -14.0), Vector2(28.0, 28.0))
	draw_rect(body_rect, Color(0.70, 0.08, 0.08), true)
	draw_rect(body_rect, Color(0.25, 0.02, 0.02), false, 2.0)
	draw_circle(Vector2(-5.0, -4.0), 3.0, Color(1.0, 0.85, 0.65))
	draw_circle(Vector2(6.0, -4.0), 3.0, Color(1.0, 0.85, 0.65))

	var health_width := 24.0 * float(health) / float(max_health)
	draw_rect(Rect2(Vector2(-12.0, -22.0), Vector2(24.0, 4.0)), Color(0.18, 0.04, 0.04), true)
	draw_rect(Rect2(Vector2(-12.0, -22.0), Vector2(health_width, 4.0)), Color(0.95, 0.36, 0.26), true)
