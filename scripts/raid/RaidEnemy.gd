extends Node2D
class_name RaidEnemy

signal died(enemy: RaidEnemy)

@export var max_health: int = 3
@export var move_speed: float = 45.0
@export var contact_distance: float = 26.0

var health: int = 3
var zombie_container: Node
var target_zombie: Node2D
var has_died: bool = false
var bob_time: float = 0.0


func _ready() -> void:
	health = max_health
	queue_redraw()


func configure(target_zombie_container: Node) -> void:
	zombie_container = target_zombie_container
	target_zombie = _find_nearest_zombie()
	health = max_health
	has_died = false
	queue_redraw()


func take_damage(amount: int) -> void:
	if has_died:
		return

	health = maxi(0, health - amount)
	if health <= 0:
		_die()
	else:
		queue_redraw()


func _process(delta: float) -> void:
	if has_died:
		return

	bob_time += delta * 7.0
	if not _is_living_zombie(target_zombie):
		target_zombie = _find_nearest_zombie()

	if target_zombie != null:
		var distance: float = global_position.distance_to(target_zombie.global_position)
		if distance > contact_distance:
			global_position = global_position.move_toward(target_zombie.global_position, move_speed * delta)

	queue_redraw()


func _find_nearest_zombie() -> Node2D:
	if zombie_container == null:
		return null

	var nearest_zombie: Node2D = null
	var nearest_distance: float = INF
	for child in zombie_container.get_children():
		var zombie_node: Node2D = child as Node2D
		if not _is_living_zombie(zombie_node):
			continue

		var distance: float = global_position.distance_to(zombie_node.global_position)
		if distance < nearest_distance:
			nearest_zombie = zombie_node
			nearest_distance = distance

	return nearest_zombie


func _is_living_zombie(candidate: Variant) -> bool:
	if not is_instance_valid(candidate):
		return false

	if not candidate is Node2D:
		return false

	var candidate_node: Node2D = candidate as Node2D
	return not candidate_node.is_queued_for_deletion()


func _die() -> void:
	if has_died:
		return

	has_died = true
	died.emit(self)
	queue_free()


func _draw() -> void:
	var bob_offset: float = sin(bob_time) * 1.5
	var center: Vector2 = Vector2(0.0, bob_offset)
	var body_color: Color = Color(0.55, 0.16, 0.32)
	var shell_color: Color = Color(0.38, 0.12, 0.46)
	var outline_color: Color = Color(0.12, 0.05, 0.13)

	draw_circle(center + Vector2(0.0, -8.0), 15.0, body_color)
	draw_rect(Rect2(center + Vector2(-14.0, -4.0), Vector2(28.0, 24.0)), shell_color, true)
	draw_rect(Rect2(center + Vector2(-14.0, -4.0), Vector2(28.0, 24.0)), outline_color, false, 2.0)
	draw_circle(center + Vector2(-5.0, -11.0), 2.5, Color(1.0, 0.72, 0.36))
	draw_circle(center + Vector2(5.0, -11.0), 2.5, Color(1.0, 0.72, 0.36))
	draw_arc(center + Vector2(0.0, -5.0), 6.0, 0.2, 2.9, 12, Color(0.10, 0.03, 0.08), 1.6)
	_draw_health_bar(center)


func _draw_health_bar(center: Vector2) -> void:
	var bar_width: float = 34.0
	var bar_height: float = 4.0
	var health_ratio: float = clampf(float(health) / maxf(1.0, float(max_health)), 0.0, 1.0)
	var bar_position: Vector2 = center + Vector2(-bar_width * 0.5, -34.0)

	draw_rect(Rect2(bar_position, Vector2(bar_width, bar_height)), Color(0.12, 0.05, 0.07), true)
	draw_rect(Rect2(bar_position, Vector2(bar_width * health_ratio, bar_height)), Color(0.95, 0.42, 0.30), true)
