extends Control

const FARM_SCENE := "res://scenes/farm/Farm.tscn"
const MAP_SCENE := "res://scenes/map/InvasionMap.tscn"
const SQUAD_SELECTION_SCENE := "res://scenes/raid/SquadSelection.tscn"
const RAID_ZOMBIE_SCENE := preload("res://scenes/RaidZombie.tscn")
const RAID_ENEMY_SCENE := preload("res://scenes/raid/RaidEnemy.tscn")
const DESTINATION_ID := "abandoned_market"
const DESTINATION_NAME := "Abandoned Market"
const ENEMY_COUNT := 3
const VICTORY_REWARD := 20
const MAXIMUM_SQUAD_SIZE := 5
const SCREEN_MARGIN := 24.0
const HUD_TOP := 20.0
const HUD_HEIGHT := 142.0
const ARENA_GAP := 16.0
const ARENA_BOTTOM_MARGIN := 28.0

var hud_panel: PanelContainer
var destination_label: Label
var enemies_label: Label
var zombies_active_label: Label
var survivors_label: Label
var casualties_label: Label
var reward_label: Label
var status_label: Label
var result_panel: PanelContainer
var result_title_label: Label
var result_reward_label: Label
var result_survivors_label: Label
var result_casualties_label: Label
var unit_root: Node2D
var zombie_container: Node2D
var enemy_container: Node2D
var arena_rect: Rect2 = Rect2()
var deployed_zombies_total: int = 0
var active_zombies_count: int = 0
var enemies_defeated_count: int = 0
var survivors_returned_count: int = 0
var casualties_count: int = 0
var reward_granted: bool = false
var combat_active: bool = false
var result_shown: bool = false
var outcome: String = ""
var processed_returned_zombies: Dictionary = {}
var processed_lost_zombies: Dictionary = {}
var processed_dead_enemies: Dictionary = {}
var zombie_slots: Dictionary = {}


func _ready() -> void:
	if not _is_valid_raid_state():
		call_deferred("_return_to_squad_selection")
		return

	_build_ui()
	_build_arena_nodes()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_update_arena_layout()
	_spawn_squad()
	_spawn_enemies()
	combat_active = true
	_set_status_message("The squad enters the market!")
	_update_hud()
	queue_redraw()


func _draw() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.045, 0.055, 0.065), true)
	draw_rect(arena_rect, Color(0.11, 0.08, 0.10), true)
	draw_rect(arena_rect, Color(0.38, 0.27, 0.46), false, 3.0)

	var stall_color: Color = Color(0.20, 0.12, 0.14)
	var awning_color: Color = Color(0.36, 0.18, 0.30)
	for index in range(3):
		var stall_position: Vector2 = arena_rect.position + Vector2(40.0 + index * 86.0, 28.0)
		draw_rect(Rect2(stall_position, Vector2(58.0, 36.0)), stall_color, true)
		draw_rect(Rect2(stall_position + Vector2(0.0, -10.0), Vector2(58.0, 12.0)), awning_color, true)


func _is_valid_raid_state() -> bool:
	if not GameState.raid_in_progress:
		return false

	if GameState.selected_destination_id != DESTINATION_ID:
		return false

	var total_squad_size: int = 0
	for zombie_id in GameState.ZOMBIE_ORDER:
		var count: int = int(GameState.active_raid_squad.get(zombie_id, 0))
		if count < 0:
			return false
		total_squad_size += count

	return total_squad_size > 0 and total_squad_size <= MAXIMUM_SQUAD_SIZE


func _build_ui() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0

	hud_panel = _make_panel("RaidHudPanel", Vector2(0.0, HUD_HEIGHT))
	hud_panel.anchor_right = 1.0
	hud_panel.offset_left = SCREEN_MARGIN
	hud_panel.offset_top = HUD_TOP
	hud_panel.offset_right = -SCREEN_MARGIN
	hud_panel.offset_bottom = HUD_TOP + HUD_HEIGHT
	add_child(hud_panel)

	var hud_column: VBoxContainer = _add_panel_column(hud_panel)
	destination_label = _make_label(DESTINATION_NAME, Vector2(0.0, 26.0))
	hud_column.add_child(destination_label)

	var hud_flow: HFlowContainer = HFlowContainer.new()
	hud_flow.name = "RaidHudFlow"
	hud_flow.add_theme_constant_override("h_separation", 12)
	hud_flow.add_theme_constant_override("v_separation", 8)
	hud_column.add_child(hud_flow)

	enemies_label = _add_hud_label(hud_flow, "Enemies Remaining: 3 / 3")
	zombies_active_label = _add_hud_label(hud_flow, "Zombies Active: 0")
	survivors_label = _add_hud_label(hud_flow, "Survivors Returned: 0")
	casualties_label = _add_hud_label(hud_flow, "Casualties: 0")
	reward_label = _add_hud_label(hud_flow, "Reward: 20 coins")

	status_label = _make_label("", Vector2(0.0, 28.0))
	hud_column.add_child(status_label)

	result_panel = _make_panel("RaidResultPanel", Vector2(360.0, 224.0))
	result_panel.anchor_left = 0.5
	result_panel.anchor_right = 0.5
	result_panel.anchor_top = 0.5
	result_panel.anchor_bottom = 0.5
	result_panel.offset_left = -180.0
	result_panel.offset_top = -112.0
	result_panel.offset_right = 180.0
	result_panel.offset_bottom = 112.0
	result_panel.visible = false
	add_child(result_panel)

	var result_column: VBoxContainer = _add_panel_column(result_panel)
	result_title_label = _make_label("Victory!", Vector2(0.0, 32.0))
	result_column.add_child(result_title_label)
	result_reward_label = _make_label("Reward: 20 coins", Vector2(0.0, 26.0))
	result_column.add_child(result_reward_label)
	result_survivors_label = _make_label("Survivors: 0", Vector2(0.0, 26.0))
	result_column.add_child(result_survivors_label)
	result_casualties_label = _make_label("Casualties: 0", Vector2(0.0, 26.0))
	result_column.add_child(result_casualties_label)

	var result_buttons: HFlowContainer = HFlowContainer.new()
	result_buttons.name = "ResultButtons"
	result_buttons.add_theme_constant_override("h_separation", 10)
	result_buttons.add_theme_constant_override("v_separation", 8)
	result_column.add_child(result_buttons)

	var return_farm_button: Button = _make_button("Return to Farm", Vector2(150.0, 44.0))
	return_farm_button.pressed.connect(_on_return_to_farm_pressed)
	var return_map_button: Button = _make_button("Return to World Map", Vector2(190.0, 44.0))
	return_map_button.pressed.connect(_on_return_to_map_pressed)
	result_buttons.add_child(return_farm_button)
	result_buttons.add_child(return_map_button)

	UIEffects.play_panel_entrance(hud_panel)


func _build_arena_nodes() -> void:
	unit_root = Node2D.new()
	unit_root.name = "RaidUnits"
	add_child(unit_root)

	enemy_container = Node2D.new()
	enemy_container.name = "RaidEnemies"
	unit_root.add_child(enemy_container)

	zombie_container = Node2D.new()
	zombie_container.name = "RaidZombies"
	unit_root.add_child(zombie_container)


func _spawn_squad() -> void:
	var spawn_index: int = 0
	deployed_zombies_total = _get_active_raid_squad_size()
	active_zombies_count = deployed_zombies_total

	for zombie_id in GameState.ZOMBIE_ORDER:
		var count: int = int(GameState.active_raid_squad.get(zombie_id, 0))
		for _index in range(count):
			var zombie_node: Node2D = RAID_ZOMBIE_SCENE.instantiate() as Node2D
			if zombie_node == null:
				continue

			var home_position: Vector2 = _get_zombie_spawn_position(spawn_index, deployed_zombies_total)
			zombie_node.global_position = home_position
			zombie_container.add_child(zombie_node)
			zombie_node.call(
				"configure",
				enemy_container,
				null,
				home_position,
				zombie_id,
				GameState.get_zombie_display_name(zombie_id),
				GameState.get_zombie_health(zombie_id),
				GameState.get_zombie_damage(zombie_id),
				GameState.get_zombie_move_speed(zombie_id),
				GameState.get_zombie_attack_cooldown(zombie_id)
			)
			zombie_node.connect("attack_landed", Callable(self, "_on_zombie_attack_landed"))
			zombie_node.connect("returning_to_nursery", Callable(self, "_on_zombie_returning"))
			zombie_node.connect("returned_to_nursery", Callable(self, "_on_zombie_returned").bind(zombie_node))
			zombie_node.connect("lost_in_raid", Callable(self, "_on_zombie_lost").bind(zombie_node))
			zombie_slots[zombie_node.get_instance_id()] = spawn_index
			spawn_index += 1


func _spawn_enemies() -> void:
	for index in range(ENEMY_COUNT):
		var enemy: RaidEnemy = RAID_ENEMY_SCENE.instantiate() as RaidEnemy
		if enemy == null:
			continue

		enemy.global_position = _get_enemy_spawn_position(index, ENEMY_COUNT)
		enemy_container.add_child(enemy)
		enemy.configure(zombie_container)
		enemy.died.connect(_on_enemy_died)


func _get_active_raid_squad_size() -> int:
	var total_size: int = 0
	for zombie_id in GameState.ZOMBIE_ORDER:
		total_size += int(GameState.active_raid_squad.get(zombie_id, 0))
	return total_size


func _get_zombie_spawn_position(index: int, total_count: int) -> Vector2:
	var safe_total: int = maxi(1, total_count)
	var y: float = arena_rect.position.y + arena_rect.size.y * (float(index + 1) / float(safe_total + 1))
	return Vector2(arena_rect.position.x + 58.0, y)


func _get_enemy_spawn_position(index: int, total_count: int) -> Vector2:
	var safe_total: int = maxi(1, total_count)
	var y: float = arena_rect.position.y + arena_rect.size.y * (float(index + 1) / float(safe_total + 1))
	return Vector2(arena_rect.position.x + arena_rect.size.x - 58.0, y)


func _update_arena_layout() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	var arena_top: float = HUD_TOP + HUD_HEIGHT + ARENA_GAP
	arena_rect = Rect2(
		Vector2(SCREEN_MARGIN, arena_top),
		Vector2(
			maxf(120.0, viewport_size.x - SCREEN_MARGIN * 2.0),
			maxf(120.0, viewport_size.y - arena_top - ARENA_BOTTOM_MARGIN)
		)
	)

	_update_zombie_home_positions()
	_clamp_units_to_arena()
	queue_redraw()


func _update_zombie_home_positions() -> void:
	for child in zombie_container.get_children():
		var zombie_node: Node2D = child as Node2D
		if zombie_node == null:
			continue

		var zombie_key: int = zombie_node.get_instance_id()
		if not zombie_slots.has(zombie_key):
			continue

		var slot_index: int = int(zombie_slots[zombie_key])
		zombie_node.set("home_position", _get_zombie_spawn_position(slot_index, deployed_zombies_total))


func _clamp_units_to_arena() -> void:
	var unit_containers: Array[Node2D] = [zombie_container, enemy_container]
	for container in unit_containers:
		for child in container.get_children():
			var unit: Node2D = child as Node2D
			if unit == null:
				continue

			unit.global_position = Vector2(
				clampf(unit.global_position.x, arena_rect.position.x + 18.0, arena_rect.position.x + arena_rect.size.x - 18.0),
				clampf(unit.global_position.y, arena_rect.position.y + 24.0, arena_rect.position.y + arena_rect.size.y - 24.0)
			)


func _on_enemy_died(enemy: RaidEnemy) -> void:
	if result_shown:
		return

	var enemy_key: int = enemy.get_instance_id()
	if processed_dead_enemies.has(enemy_key):
		return

	processed_dead_enemies[enemy_key] = true
	enemies_defeated_count += 1
	_set_status_message("A raider was defeated!")
	_update_hud()

	if enemies_defeated_count >= ENEMY_COUNT:
		_start_victory()


func _on_zombie_attack_landed() -> void:
	pass


func _on_zombie_returning() -> void:
	if outcome == "victory":
		_set_status_message("The surviving squad is returning!")


func _on_zombie_returned(zombie: Node2D) -> void:
	var zombie_key: int = zombie.get_instance_id()
	if processed_returned_zombies.has(zombie_key) or processed_lost_zombies.has(zombie_key):
		return

	processed_returned_zombies[zombie_key] = true
	var zombie_id: String = str(zombie.get("zombie_id"))
	if zombie_id != "":
		GameState.restore_zombie(zombie_id)
	survivors_returned_count += 1
	active_zombies_count = maxi(0, active_zombies_count - 1)
	_update_hud()

	if outcome == "victory" and active_zombies_count <= 0:
		_show_victory_result()


func _on_zombie_lost(zombie: Node2D) -> void:
	var zombie_key: int = zombie.get_instance_id()
	if processed_lost_zombies.has(zombie_key) or processed_returned_zombies.has(zombie_key):
		return

	processed_lost_zombies[zombie_key] = true
	casualties_count += 1
	active_zombies_count = maxi(0, active_zombies_count - 1)
	_set_status_message("A zombie was lost!")
	_update_hud()
	_check_defeat()


func _start_victory() -> void:
	if result_shown or outcome != "":
		return

	outcome = "victory"
	combat_active = false
	_set_status_message("The surviving squad is returning!")
	for child in zombie_container.get_children():
		var zombie_node: Node2D = child as Node2D
		if zombie_node != null and is_instance_valid(zombie_node) and not zombie_node.is_queued_for_deletion():
			zombie_node.call("recall_to_nursery")

	if active_zombies_count <= 0:
		_show_victory_result()
	else:
		_update_hud()


func _check_defeat() -> void:
	if result_shown or outcome != "":
		return

	if active_zombies_count <= 0 and _get_enemies_remaining() > 0:
		_start_defeat()


func _start_defeat() -> void:
	outcome = "defeat"
	combat_active = false
	for child in enemy_container.get_children():
		var enemy_node: Node2D = child as Node2D
		if enemy_node != null and is_instance_valid(enemy_node):
			enemy_node.queue_free()

	_show_defeat_result()


func _show_victory_result() -> void:
	if result_shown:
		return

	result_shown = true
	if not reward_granted:
		GameState.coins += VICTORY_REWARD
		reward_granted = true

	result_title_label.text = "Victory!"
	result_reward_label.text = "Reward: %d coins" % VICTORY_REWARD
	result_survivors_label.text = "Survivors: %d" % survivors_returned_count
	result_casualties_label.text = "Casualties: %d" % casualties_count
	result_panel.visible = true
	UIEffects.play_panel_entrance(result_panel)
	_update_hud()


func _show_defeat_result() -> void:
	if result_shown:
		return

	result_shown = true
	result_title_label.text = "Raid Failed"
	result_reward_label.text = "Reward: 0 coins"
	result_survivors_label.text = "Survivors: 0"
	result_casualties_label.text = "Casualties: %d" % casualties_count
	result_panel.visible = true
	UIEffects.play_panel_entrance(result_panel)
	_update_hud()


func _get_enemies_remaining() -> int:
	return maxi(0, ENEMY_COUNT - enemies_defeated_count)


func _set_status_message(message: String) -> void:
	if status_label != null:
		status_label.text = message


func _update_hud() -> void:
	if enemies_label != null:
		enemies_label.text = "Enemies Remaining: %d / %d" % [_get_enemies_remaining(), ENEMY_COUNT]
	if zombies_active_label != null:
		zombies_active_label.text = "Zombies Active: %d" % active_zombies_count
	if survivors_label != null:
		survivors_label.text = "Survivors Returned: %d" % survivors_returned_count
	if casualties_label != null:
		casualties_label.text = "Casualties: %d" % casualties_count
	if reward_label != null:
		reward_label.text = "Reward: %d coins" % VICTORY_REWARD


func _make_panel(panel_name: String, minimum_size: Vector2) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.name = panel_name
	panel.custom_minimum_size = minimum_size
	return panel


func _add_panel_column(panel: PanelContainer) -> VBoxContainer:
	var margin: MarginContainer = MarginContainer.new()
	margin.name = "ContentMargin"
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "PanelColumn"
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	return column


func _make_label(text: String, minimum_size: Vector2) -> Label:
	var label: Label = Label.new()
	label.custom_minimum_size = minimum_size
	label.text = text
	return label


func _add_hud_label(parent: Container, text: String) -> Label:
	var label: Label = _make_label(text, Vector2(170.0, 26.0))
	parent.add_child(label)
	return label


func _make_button(text: String, minimum_size: Vector2) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(minimum_size.x, maxf(minimum_size.y, 44.0))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UIEffects.bind_button(button)
	return button


func _on_viewport_size_changed() -> void:
	_update_arena_layout()


func _on_return_to_farm_pressed() -> void:
	if not result_shown:
		return

	GameState.finish_active_raid()
	SceneTransition.change_scene(FARM_SCENE)


func _on_return_to_map_pressed() -> void:
	if not result_shown:
		return

	GameState.finish_active_raid()
	SceneTransition.change_scene(MAP_SCENE)


func _return_to_squad_selection() -> void:
	SceneTransition.change_scene(SQUAD_SELECTION_SCENE)
