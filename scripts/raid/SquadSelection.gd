extends Control

const MAP_SCENE := "res://scenes/map/InvasionMap.tscn"
const RAID_SCENE := "res://scenes/raid/Raid.tscn"
const RESOURCE_PILL_SCENE := preload("res://scenes/ui/ResourcePill.tscn")
const PRIMARY_BUTTON_SCENE := preload("res://scenes/ui/PrimaryButton.tscn")
const TOAST_MESSAGE_SCENE := preload("res://scenes/ui/ToastMessage.tscn")
const SQUAD_CAPACITY := 5
const DESTINATION_ID := "abandoned_market"
const DESTINATION_NAME := "Abandoned Market"
const DESTINATION_DIFFICULTY := "Easy"
const DESTINATION_ENEMIES := 3
const DESTINATION_REWARD := 20
const ZOMBIE_ROLES: Dictionary = {
	"farmhand": "Balanced",
	"sprinter": "Fast attacker",
	"brute": "Tough heavy attacker",
}
const ZOMBIE_ACCENT_COLORS: Dictionary = {
	"farmhand": Color(0.42, 0.72, 0.34),
	"sprinter": Color(0.62, 0.90, 0.48),
	"brute": Color(0.24, 0.52, 0.25),
}

var squad_capacity_label: Label
var squad_size_label: Label
var total_health_label: Label
var total_damage_label: Label
var estimated_power_label: Label
var start_raid_button: Button
var status_toast: ToastMessage
var selected_count_labels: Dictionary = {}
var stored_count_labels: Dictionary = {}
var plus_buttons: Dictionary = {}
var minus_buttons: Dictionary = {}


func _ready() -> void:
	if GameState.selected_destination_id == "":
		GameState.selected_destination_id = DESTINATION_ID

	_build_ui()
	_update_ui()


func _build_ui() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0

	var background: ColorRect = ColorRect.new()
	background.name = "Background"
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	background.color = Color(0.045, 0.055, 0.065)
	add_child(background)

	var margin: MarginContainer = MarginContainer.new()
	margin.name = "SquadMargin"
	margin.anchor_right = 1.0
	margin.anchor_bottom = 1.0
	margin.offset_left = 28.0
	margin.offset_top = 24.0
	margin.offset_right = -28.0
	margin.offset_bottom = -24.0
	add_child(margin)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "SquadColumn"
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)

	var header_panel: PanelContainer = _make_panel("SquadHeaderPanel", Vector2(0.0, 206.0))
	column.add_child(header_panel)
	var header_column: VBoxContainer = _add_panel_column(header_panel)
	header_column.add_child(_make_label(DESTINATION_NAME, Vector2(0.0, 28.0)))

	var destination_flow: HFlowContainer = HFlowContainer.new()
	destination_flow.name = "DestinationFlow"
	destination_flow.add_theme_constant_override("h_separation", 8)
	destination_flow.add_theme_constant_override("v_separation", 8)
	header_column.add_child(destination_flow)
	_add_resource_pill(destination_flow, "Difficulty", 0, Color(0.58, 0.38, 0.88), Vector2(138.0, 44.0), DESTINATION_DIFFICULTY)
	_add_resource_pill(destination_flow, "Enemies", DESTINATION_ENEMIES, Color(0.76, 0.27, 0.25), Vector2(138.0, 44.0))
	_add_resource_pill(destination_flow, "Possible Reward", DESTINATION_REWARD, Color(0.93, 0.57, 0.18), Vector2(158.0, 44.0), "%d coins" % DESTINATION_REWARD)

	squad_capacity_label = _make_label("Squad Capacity: 0 / %d" % SQUAD_CAPACITY, Vector2(0.0, 24.0))
	header_column.add_child(squad_capacity_label)

	var summary_flow: HFlowContainer = HFlowContainer.new()
	summary_flow.name = "SummaryFlow"
	summary_flow.add_theme_constant_override("h_separation", 8)
	summary_flow.add_theme_constant_override("v_separation", 8)
	header_column.add_child(summary_flow)
	squad_size_label = _add_summary_label(summary_flow, "Squad Size: 0 / %d" % SQUAD_CAPACITY)
	total_health_label = _add_summary_label(summary_flow, "Total Health: 0")
	total_damage_label = _add_summary_label(summary_flow, "Total Damage: 0")
	estimated_power_label = _add_summary_label(summary_flow, "Estimated Power: 0")

	var card_scroll: ScrollContainer = ScrollContainer.new()
	card_scroll.name = "SquadCardScroll"
	card_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	column.add_child(card_scroll)

	var card_flow: HFlowContainer = HFlowContainer.new()
	card_flow.name = "ZombieCardFlow"
	card_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_flow.add_theme_constant_override("h_separation", 10)
	card_flow.add_theme_constant_override("v_separation", 10)
	card_scroll.add_child(card_flow)

	for zombie_id in GameState.ZOMBIE_ORDER:
		var zombie_card: PanelContainer = _make_zombie_card(zombie_id)
		card_flow.add_child(zombie_card)
		UIEffects.play_panel_entrance(zombie_card)

	var controls_panel: PanelContainer = _make_panel("SquadControlsPanel", Vector2(0.0, 62.0))
	column.add_child(controls_panel)
	var controls_margin: MarginContainer = _add_margin_container(controls_panel, 10, 8, 10, 8)
	var controls_row: HBoxContainer = HBoxContainer.new()
	controls_row.name = "ControlsRow"
	controls_row.alignment = BoxContainer.ALIGNMENT_END
	controls_row.add_theme_constant_override("separation", 10)
	controls_margin.add_child(controls_row)

	var back_button: Button = _make_button("Back to Map", Vector2(140.0, 44.0))
	back_button.pressed.connect(_on_back_to_map_pressed)
	var clear_button: Button = _make_button("Clear Squad", Vector2(140.0, 44.0))
	clear_button.pressed.connect(_on_clear_squad_pressed)
	start_raid_button = _make_button("Start Raid", Vector2(130.0, 44.0))
	start_raid_button.pressed.connect(_on_start_raid_pressed)
	controls_row.add_child(back_button)
	controls_row.add_child(clear_button)
	controls_row.add_child(start_raid_button)

	status_toast = TOAST_MESSAGE_SCENE.instantiate() as ToastMessage
	if status_toast != null:
		status_toast.anchor_left = 0.5
		status_toast.anchor_right = 0.5
		status_toast.anchor_top = 1.0
		status_toast.anchor_bottom = 1.0
		status_toast.offset_left = -220.0
		status_toast.offset_top = -148.0
		status_toast.offset_right = 220.0
		status_toast.offset_bottom = -98.0
		add_child(status_toast)

	UIEffects.play_panel_entrance(header_panel)
	UIEffects.play_panel_entrance(controls_panel)


func _make_zombie_card(zombie_id: String) -> PanelContainer:
	var card: PanelContainer = _make_panel("%sSquadCard" % GameState.get_zombie_short_name(zombie_id), Vector2(264.0, 184.0))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column: VBoxContainer = _add_panel_column(card)

	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.name = "TitleRow"
	title_row.add_theme_constant_override("separation", 8)
	column.add_child(title_row)

	var color_chip: ColorRect = ColorRect.new()
	color_chip.name = "ColorChip"
	color_chip.custom_minimum_size = Vector2(18.0, 18.0)
	color_chip.color = _get_zombie_accent_color(zombie_id)
	title_row.add_child(color_chip)

	var title_label: Label = _make_label(GameState.get_zombie_display_name(zombie_id), Vector2(0.0, 24.0))
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title_label)

	var detail_label: Label = _make_label(
		"Health: %d    Damage: %d\nRole: %s" % [
			GameState.get_zombie_health(zombie_id),
			GameState.get_zombie_damage(zombie_id),
			_get_zombie_role(zombie_id),
		],
		Vector2(0.0, 46.0)
	)
	column.add_child(detail_label)

	var stored_label: Label = _make_label("", Vector2(0.0, 22.0))
	stored_count_labels[zombie_id] = stored_label
	column.add_child(stored_label)

	var controls_row: HBoxContainer = HBoxContainer.new()
	controls_row.name = "SelectionControls"
	controls_row.add_theme_constant_override("separation", 8)
	column.add_child(controls_row)

	var minus_button: Button = _make_button("-", Vector2(44.0, 44.0))
	minus_button.name = "%sMinusButton" % GameState.get_zombie_short_name(zombie_id)
	minus_button.pressed.connect(_on_minus_pressed.bind(zombie_id))
	var selected_label: Label = _make_label("Selected: 0", Vector2(120.0, 44.0))
	selected_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var plus_button: Button = _make_button("+", Vector2(44.0, 44.0))
	plus_button.name = "%sPlusButton" % GameState.get_zombie_short_name(zombie_id)
	plus_button.pressed.connect(_on_plus_pressed.bind(zombie_id))
	minus_buttons[zombie_id] = minus_button
	selected_count_labels[zombie_id] = selected_label
	plus_buttons[zombie_id] = plus_button
	controls_row.add_child(minus_button)
	controls_row.add_child(selected_label)
	controls_row.add_child(plus_button)

	return card


func _make_panel(panel_name: String, minimum_size: Vector2) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.name = panel_name
	panel.custom_minimum_size = minimum_size
	return panel


func _add_margin_container(parent: Control, left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var margin: MarginContainer = MarginContainer.new()
	margin.name = "ContentMargin"
	margin.add_theme_constant_override("margin_left", left)
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_right", right)
	margin.add_theme_constant_override("margin_bottom", bottom)
	parent.add_child(margin)
	return margin


func _add_panel_column(panel: PanelContainer) -> VBoxContainer:
	var margin: MarginContainer = _add_margin_container(panel, 12, 10, 12, 10)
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


func _add_summary_label(parent: Container, text: String) -> Label:
	var label: Label = _make_label(text, Vector2(164.0, 26.0))
	parent.add_child(label)
	return label


func _add_resource_pill(parent: Container, resource_name: String, amount: int, accent_color: Color, minimum_size: Vector2, amount_text: String = "") -> ResourcePill:
	var pill: ResourcePill = RESOURCE_PILL_SCENE.instantiate() as ResourcePill
	if pill == null:
		push_error("Unable to instantiate ResourcePill.")
		return null

	pill.custom_minimum_size = minimum_size
	parent.add_child(pill)
	if amount_text != "":
		pill.set_resource_text(resource_name, amount_text, accent_color)
	else:
		pill.set_resource(resource_name, amount, accent_color)
	return pill


func _make_button(text: String, minimum_size: Vector2) -> Button:
	var button: Button = PRIMARY_BUTTON_SCENE.instantiate() as Button
	if button == null:
		button = Button.new()

	button.text = text
	button.custom_minimum_size = Vector2(minimum_size.x, maxf(minimum_size.y, 44.0))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UIEffects.bind_button(button)
	return button


func _get_zombie_role(zombie_id: String) -> String:
	return str(ZOMBIE_ROLES.get(zombie_id, "Raider"))


func _get_zombie_accent_color(zombie_id: String) -> Color:
	var accent_color: Color = ZOMBIE_ACCENT_COLORS.get(zombie_id, Color(0.42, 0.72, 0.34))
	return accent_color


func _get_total_health() -> int:
	var total_health: int = 0
	for zombie_id in GameState.ZOMBIE_ORDER:
		total_health += GameState.get_selected_squad_count(zombie_id) * GameState.get_zombie_health(zombie_id)
	return total_health


func _get_total_damage() -> int:
	var total_damage: int = 0
	for zombie_id in GameState.ZOMBIE_ORDER:
		total_damage += GameState.get_selected_squad_count(zombie_id) * GameState.get_zombie_damage(zombie_id)
	return total_damage


func _on_plus_pressed(zombie_id: String) -> void:
	if GameState.add_to_squad(zombie_id, SQUAD_CAPACITY):
		_update_ui()


func _on_minus_pressed(zombie_id: String) -> void:
	if GameState.remove_from_squad(zombie_id):
		_update_ui()


func _on_back_to_map_pressed() -> void:
	SceneTransition.change_scene(MAP_SCENE)


func _on_clear_squad_pressed() -> void:
	GameState.reset_selected_squad()
	_update_ui()


func _on_start_raid_pressed() -> void:
	if start_raid_button == null or start_raid_button.disabled:
		return

	start_raid_button.disabled = true
	if not GameState.begin_selected_raid():
		if status_toast != null:
			status_toast.show_message("The squad is not ready.")
		_update_ui()
		return

	SceneTransition.change_scene(RAID_SCENE)


func _update_ui() -> void:
	var squad_size: int = GameState.get_total_selected_squad_size()
	var total_health: int = _get_total_health()
	var total_damage: int = _get_total_damage()
	var estimated_power: int = total_health + total_damage * 3

	if squad_capacity_label != null:
		squad_capacity_label.text = "Squad Capacity: %d / %d" % [squad_size, SQUAD_CAPACITY]

	if squad_size_label != null:
		squad_size_label.text = "Squad Size: %d / %d" % [squad_size, SQUAD_CAPACITY]

	if total_health_label != null:
		total_health_label.text = "Total Health: %d" % total_health

	if total_damage_label != null:
		total_damage_label.text = "Total Damage: %d" % total_damage

	if estimated_power_label != null:
		estimated_power_label.text = "Estimated Power: %d" % estimated_power

	if start_raid_button != null:
		start_raid_button.disabled = squad_size == 0

	for zombie_id in GameState.ZOMBIE_ORDER:
		var stored_label: Label = stored_count_labels.get(zombie_id) as Label
		if stored_label != null:
			stored_label.text = "Stored: %d" % GameState.get_zombie_count(zombie_id)

		var selected_label: Label = selected_count_labels.get(zombie_id) as Label
		if selected_label != null:
			selected_label.text = "Selected: %d" % GameState.get_selected_squad_count(zombie_id)

		var plus_button: Button = plus_buttons.get(zombie_id) as Button
		if plus_button != null:
			plus_button.disabled = not GameState.can_add_to_squad(zombie_id, SQUAD_CAPACITY)

		var minus_button: Button = minus_buttons.get(zombie_id) as Button
		if minus_button != null:
			minus_button.disabled = GameState.get_selected_squad_count(zombie_id) <= 0
