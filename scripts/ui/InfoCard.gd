extends PanelContainer
class_name InfoCard

signal action_pressed(card_id: String)

@onready var selection_bar: ColorRect = %SelectionBar
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var state_label: Label = %StateLabel
@onready var action_button: Button = %ActionButton

var card_id: String = ""
var available: bool = false


func _ready() -> void:
	selection_bar.visible = false
	action_button.pressed.connect(_on_action_button_pressed)
	UIEffects.bind_button(action_button)


func set_card_data(new_card_id: String, title: String, subtitle: String, state_text: String, is_available: bool, action_text: String = "Select") -> void:
	card_id = new_card_id
	available = is_available
	title_label.text = title
	subtitle_label.text = subtitle
	state_label.text = state_text
	action_button.text = action_text
	action_button.disabled = not available
	modulate = Color(1.0, 1.0, 1.0, 1.0) if available else Color(0.56, 0.52, 0.62, 0.72)


func set_selected(is_selected: bool) -> void:
	selection_bar.visible = is_selected
	scale = Vector2(1.01, 1.01) if is_selected else Vector2.ONE


func _on_action_button_pressed() -> void:
	if available:
		action_pressed.emit(card_id)
