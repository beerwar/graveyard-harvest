extends Control

const FARM_SCENE := "res://scenes/farm/Farm.tscn"
const SQUAD_SELECTION_SCENE := "res://scenes/raid/SquadSelection.tscn"
const DESTINATION_ABANDONED_MARKET := "abandoned_market"
const INFO_CARD_SCENE := preload("res://scenes/ui/InfoCard.tscn")
const RESOURCE_PILL_SCENE := preload("res://scenes/ui/ResourcePill.tscn")
const PRIMARY_BUTTON_SCENE := preload("res://scenes/ui/PrimaryButton.tscn")
const TOAST_MESSAGE_SCENE := preload("res://scenes/ui/ToastMessage.tscn")
const COIN_ACCENT_COLOR := Color(0.93, 0.57, 0.18)
const ZOMBIE_ACCENT_COLOR := Color(0.42, 0.72, 0.34)
const DESTINATIONS: Array[Dictionary] = [
	{
		"id": DESTINATION_ABANDONED_MARKET,
		"name": "Abandoned Market",
		"difficulty": "Easy",
		"enemies": 3,
		"reward": 20,
		"status": "Available",
		"available": true,
	},
	{
		"id": "old_laboratory",
		"name": "Old Laboratory",
		"difficulty": "Medium",
		"enemies": 6,
		"reward": 50,
		"status": "Locked",
		"available": false,
	},
	{
		"id": "mayors_mansion",
		"name": "Mayor's Mansion",
		"difficulty": "Hard",
		"enemies": 10,
		"reward": 100,
		"status": "Locked",
		"available": false,
	},
]

var selected_destination_id: String = ""
var destination_cards: Dictionary = {}
var continue_button: Button
var status_toast: ToastMessage


func _ready() -> void:
	if GameState.selected_destination_id == DESTINATION_ABANDONED_MARKET:
		selected_destination_id = GameState.selected_destination_id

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
	margin.name = "MapMargin"
	margin.anchor_right = 1.0
	margin.anchor_bottom = 1.0
	margin.offset_left = 28.0
	margin.offset_top = 24.0
	margin.offset_right = -28.0
	margin.offset_bottom = -24.0
	add_child(margin)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "MapColumn"
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)

	var header_panel: PanelContainer = _make_panel("MapHeaderPanel", Vector2(0.0, 158.0))
	column.add_child(header_panel)
	var header_column: VBoxContainer = _add_panel_column(header_panel)
	header_column.add_child(_make_label("World Map", Vector2(0.0, 28.0)))

	var inventory_flow: HFlowContainer = HFlowContainer.new()
	inventory_flow.name = "InventoryFlow"
	inventory_flow.add_theme_constant_override("h_separation", 8)
	inventory_flow.add_theme_constant_override("v_separation", 8)
	header_column.add_child(inventory_flow)
	_add_resource_pill(inventory_flow, "Coins", GameState.coins, COIN_ACCENT_COLOR, Vector2(138.0, 44.0))
	_add_resource_pill(inventory_flow, "Farmhands", GameState.get_zombie_count(GameState.ZOMBIE_FARMHAND), ZOMBIE_ACCENT_COLOR, Vector2(138.0, 44.0))
	_add_resource_pill(inventory_flow, "Sprinters", GameState.get_zombie_count(GameState.ZOMBIE_SPRINTER), Color(0.62, 0.90, 0.48), Vector2(138.0, 44.0))
	_add_resource_pill(inventory_flow, "Brutes", GameState.get_zombie_count(GameState.ZOMBIE_BRUTE), Color(0.24, 0.52, 0.25), Vector2(138.0, 44.0))

	var card_scroll: ScrollContainer = ScrollContainer.new()
	card_scroll.name = "DestinationScroll"
	card_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	column.add_child(card_scroll)

	var card_column: VBoxContainer = VBoxContainer.new()
	card_column.name = "DestinationCards"
	card_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_column.add_theme_constant_override("separation", 10)
	card_scroll.add_child(card_column)

	for destination in DESTINATIONS:
		var card: InfoCard = INFO_CARD_SCENE.instantiate() as InfoCard
		if card == null:
			push_error("Unable to instantiate InfoCard.")
			continue

		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_column.add_child(card)
		var destination_id: String = str(destination["id"])
		destination_cards[destination_id] = card
		card.set_card_data(
			destination_id,
			str(destination["name"]),
			_get_destination_subtitle(destination),
			str(destination["status"]),
			bool(destination["available"])
		)
		card.action_pressed.connect(_on_destination_card_action_pressed)
		UIEffects.play_panel_entrance(card)

	var controls_panel: PanelContainer = _make_panel("MapControlsPanel", Vector2(0.0, 62.0))
	column.add_child(controls_panel)
	var controls_margin: MarginContainer = _add_margin_container(controls_panel, 10, 8, 10, 8)
	var controls_row: HBoxContainer = HBoxContainer.new()
	controls_row.name = "ControlsRow"
	controls_row.alignment = BoxContainer.ALIGNMENT_END
	controls_row.add_theme_constant_override("separation", 10)
	controls_margin.add_child(controls_row)

	var back_button: Button = _make_button("Back to Farm", Vector2(150.0, 44.0))
	back_button.pressed.connect(_on_back_to_farm_pressed)
	continue_button = _make_button("Continue", Vector2(130.0, 44.0))
	continue_button.pressed.connect(_on_continue_pressed)
	controls_row.add_child(back_button)
	controls_row.add_child(continue_button)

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


func _add_resource_pill(parent: Container, resource_name: String, amount: int, accent_color: Color, minimum_size: Vector2) -> ResourcePill:
	var pill: ResourcePill = RESOURCE_PILL_SCENE.instantiate() as ResourcePill
	if pill == null:
		push_error("Unable to instantiate ResourcePill.")
		return null

	pill.custom_minimum_size = minimum_size
	parent.add_child(pill)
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


func _get_destination_subtitle(destination: Dictionary) -> String:
	return "Difficulty: %s    Enemies: %d    Reward: %d coins" % [
		str(destination["difficulty"]),
		int(destination["enemies"]),
		int(destination["reward"]),
	]


func _on_back_to_farm_pressed() -> void:
	SceneTransition.change_scene(FARM_SCENE)


func _on_destination_card_action_pressed(destination_id: String) -> void:
	if destination_id == DESTINATION_ABANDONED_MARKET:
		_select_destination(destination_id)


func _select_destination(destination_id: String) -> void:
	selected_destination_id = destination_id
	GameState.selected_destination_id = destination_id
	if status_toast != null:
		status_toast.show_message("Abandoned Market selected.")
	_update_ui()


func _on_continue_pressed() -> void:
	if selected_destination_id == DESTINATION_ABANDONED_MARKET:
		SceneTransition.change_scene(SQUAD_SELECTION_SCENE)


func _update_ui() -> void:
	if continue_button != null:
		continue_button.disabled = selected_destination_id != DESTINATION_ABANDONED_MARKET

	for destination_key in destination_cards.keys():
		var destination_id: String = str(destination_key)
		var destination_card: InfoCard = destination_cards[destination_id] as InfoCard
		if destination_card != null:
			destination_card.set_selected(destination_id == selected_destination_id)
