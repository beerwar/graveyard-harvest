extends PanelContainer
class_name ToastMessage

@onready var message_label: Label = %MessageLabel


func _ready() -> void:
	visible = false
	modulate.a = 0.0


func show_message(message: String, visible_duration: float = 1.4) -> void:
	if message == "":
		visible = false
		return

	message_label.text = message
	UIEffects.play_toast(self, visible_duration)
