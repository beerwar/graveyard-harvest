extends Button
class_name PrimaryButton


func _ready() -> void:
	custom_minimum_size.y = maxf(custom_minimum_size.y, 44.0)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UIEffects.bind_button(self)
