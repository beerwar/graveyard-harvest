extends Node2D

# Raised zombies are farm units first: cute undead helpers the player grows
# and manages. This night attack behavior is temporary beta combat scaffolding
# until the prototype has a proper raid/army system.
@export var beta_attack_range := 150.0
@export var beta_attack_damage := 1
@export var beta_attack_interval := 1.0

var enemy_container: Node
var beta_combat_enabled := false
var beta_attack_cooldown := 0.0
var blink_time := 0.0


func configure(target_enemy_container: Node) -> void:
	enemy_container = target_enemy_container


func set_beta_combat_enabled(enabled: bool) -> void:
	beta_combat_enabled = enabled
	if not beta_combat_enabled:
		beta_attack_cooldown = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if blink_time > 0.0:
		blink_time = max(0.0, blink_time - delta)
		queue_redraw()

	if not beta_combat_enabled:
		return

	beta_attack_cooldown = max(0.0, beta_attack_cooldown - delta)
	if beta_attack_cooldown > 0.0:
		return

	var target := _find_target()
	if target == null:
		return

	target.call("take_damage", beta_attack_damage)
	beta_attack_cooldown = beta_attack_interval
	blink_time = 0.12
	queue_redraw()


func _find_target() -> Node2D:
	if enemy_container == null:
		return null

	var closest_enemy: Node2D
	var closest_distance := beta_attack_range
	for enemy in enemy_container.get_children():
		var enemy_node := enemy as Node2D
		if enemy_node == null or enemy_node.is_queued_for_deletion() or not enemy_node.has_method("take_damage"):
			continue

		var distance := global_position.distance_to(enemy_node.global_position)
		if distance <= closest_distance:
			closest_enemy = enemy_node
			closest_distance = distance

	return closest_enemy


func _draw() -> void:
	var body_color := Color(0.35, 0.78, 0.38) if beta_combat_enabled else Color(0.30, 0.58, 0.33)
	var outline_color := Color(0.12, 0.28, 0.16)
	var body_rect := Rect2(Vector2(-17.0, -20.0), Vector2(34.0, 40.0))

	draw_rect(body_rect, body_color, true)
	draw_rect(body_rect, outline_color, false, 2.0)
	draw_circle(Vector2(-7.0, -7.0), 3.0, Color(0.09, 0.16, 0.10))
	draw_circle(Vector2(7.0, -7.0), 3.0, Color(0.09, 0.16, 0.10))
	draw_arc(Vector2(0.0, 3.0), 8.0, 0.25, 2.9, 12, Color(0.10, 0.20, 0.12), 2.0)
	draw_circle(Vector2(-11.0, -22.0), 5.0, Color(0.70, 0.90, 0.45))
	draw_circle(Vector2(11.0, -22.0), 5.0, Color(0.70, 0.90, 0.45))

	if beta_combat_enabled:
		draw_arc(Vector2.ZERO, beta_attack_range, 0.0, TAU, 64, Color(0.55, 0.88, 0.62, 0.12), 2.0)

	if blink_time > 0.0:
		draw_circle(Vector2(20.0, -12.0), 6.0, Color(0.90, 1.0, 0.50, 0.85))
