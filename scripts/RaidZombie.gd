extends Node2D

signal attack_landed
signal returned_to_nursery

enum State { ADVANCING, ATTACKING, RETURNING }

@export var move_speed: float = 125.0
@export var attack_distance: float = 20.0
@export var attack_duration: float = 0.28

var enemy_container: Node
var target_enemy: Node2D
var home_position: Vector2
var attack_damage: int = 1
var state: int = State.ADVANCING
var attack_timer: float = 0.0
var has_dealt_damage: bool = false
var bob_time: float = 0.0


func configure(target_enemy_container: Node, initial_target: Node2D, return_position: Vector2, damage: int) -> void:
	enemy_container = target_enemy_container
	target_enemy = initial_target
	home_position = return_position
	attack_damage = damage
	state = State.ADVANCING
	attack_timer = 0.0
	has_dealt_damage = false
	queue_redraw()


func _process(delta: float) -> void:
	bob_time += delta * 8.0

	match state:
		State.ADVANCING:
			_process_advancing(delta)
		State.ATTACKING:
			_process_attacking(delta)
		State.RETURNING:
			_process_returning(delta)

	queue_redraw()


func _process_advancing(delta: float) -> void:
	if not _is_attackable_target(target_enemy):
		target_enemy = _find_attackable_target()

	if target_enemy == null:
		_start_return()
		return

	global_position = global_position.move_toward(target_enemy.global_position, move_speed * delta)
	if global_position.distance_to(target_enemy.global_position) <= attack_distance:
		_start_attack()


func _process_attacking(delta: float) -> void:
	attack_timer = maxf(0.0, attack_timer - delta)
	if not has_dealt_damage:
		has_dealt_damage = true
		if _is_attackable_target(target_enemy):
			target_enemy.call("take_damage", attack_damage)
			attack_landed.emit()

	if attack_timer <= 0.0:
		_start_return()


func _process_returning(delta: float) -> void:
	global_position = global_position.move_toward(home_position, move_speed * delta)
	if global_position.distance_to(home_position) <= 4.0:
		returned_to_nursery.emit()
		queue_free()


func _start_attack() -> void:
	state = State.ATTACKING
	attack_timer = attack_duration
	has_dealt_damage = false


func _start_return() -> void:
	state = State.RETURNING
	target_enemy = null
	attack_timer = 0.0


func _find_attackable_target() -> Node2D:
	if enemy_container == null:
		return null

	var closest_enemy: Node2D
	var closest_distance: float = INF
	for enemy in enemy_container.get_children():
		var enemy_node := enemy as Node2D
		if not _is_attackable_target(enemy_node):
			continue

		var distance: float = global_position.distance_to(enemy_node.global_position)
		if distance < closest_distance:
			closest_enemy = enemy_node
			closest_distance = distance

	return closest_enemy


func _is_attackable_target(candidate: Node2D) -> bool:
	return candidate != null and not candidate.is_queued_for_deletion() and candidate.has_method("take_damage")


func _draw() -> void:
	var bob_offset: float = sin(bob_time) * 2.0
	var body_color := Color(0.37, 0.78, 0.38)
	var shirt_color := Color(0.26, 0.40, 0.54)
	var outline_color := Color(0.10, 0.25, 0.13)
	var glow_color := Color(0.90, 1.0, 0.50, 0.75)
	var center := Vector2(0.0, bob_offset)

	draw_circle(center + Vector2(0.0, -11.0), 13.0, body_color)
	draw_rect(Rect2(center + Vector2(-12.0, -5.0), Vector2(24.0, 25.0)), body_color, true)
	draw_rect(Rect2(center + Vector2(-12.0, 4.0), Vector2(24.0, 16.0)), shirt_color, true)
	draw_rect(Rect2(center + Vector2(-12.0, -5.0), Vector2(24.0, 25.0)), outline_color, false, 2.0)
	draw_circle(center + Vector2(-5.0, -13.0), 2.5, Color(0.06, 0.12, 0.07))
	draw_circle(center + Vector2(5.0, -13.0), 2.5, Color(0.06, 0.12, 0.07))
	draw_arc(center + Vector2(0.0, -7.0), 6.0, 0.25, 2.9, 12, Color(0.08, 0.18, 0.10), 1.8)
	draw_circle(center + Vector2(-9.0, -24.0), 4.5, Color(0.74, 0.92, 0.47))
	draw_circle(center + Vector2(9.0, -24.0), 4.5, Color(0.74, 0.92, 0.47))

	if state == State.ATTACKING:
		var effect_radius: float = lerpf(7.0, 19.0, 1.0 - attack_timer / maxf(0.01, attack_duration))
		draw_circle(center + Vector2(20.0, -9.0), effect_radius, Color(glow_color.r, glow_color.g, glow_color.b, 0.25))
		draw_arc(center + Vector2(20.0, -9.0), effect_radius, 0.0, TAU, 24, glow_color, 2.0)
