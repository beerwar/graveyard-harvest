extends RefCounted
class_name UIEffects

const HOVER_SCALE := Vector2(1.04, 1.04)
const PRESS_SCALE := Vector2(0.97, 0.97)
const REST_SCALE := Vector2.ONE
const HOVER_DURATION := 0.10
const PRESS_DURATION := 0.08
const PANEL_DURATION := 0.20
const TOAST_FADE_DURATION := 0.16


static func bind_button(button: BaseButton) -> void:
	if bool(button.get_meta("graveyard_button_effects_bound", false)):
		return

	button.set_meta("graveyard_button_effects_bound", true)
	button.resized.connect(_update_pivot.bind(button))
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			_scale_control(button, HOVER_SCALE, HOVER_DURATION)
	)
	button.mouse_exited.connect(func() -> void:
		_scale_control(button, REST_SCALE, HOVER_DURATION)
	)
	button.button_down.connect(func() -> void:
		if not button.disabled:
			_play_button_press(button)
	)
	_update_pivot(button)


static func play_panel_entrance(panel: Control) -> void:
	if not is_instance_valid(panel):
		return

	var target_position: Vector2 = panel.position
	panel.position = target_position + Vector2(0.0, 12.0)
	panel.modulate.a = 0.0

	var tween: Tween = panel.create_tween()
	tween.set_parallel(true)
	tween.tween_property(panel, "position", target_position, PANEL_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "modulate:a", 1.0, PANEL_DURATION)


static func play_toast(toast: Control, visible_duration: float = 1.4) -> void:
	if not is_instance_valid(toast):
		return

	var active_tween: Variant = toast.get_meta("graveyard_toast_tween", null)
	if active_tween is Tween:
		var previous_tween: Tween = active_tween as Tween
		if previous_tween.is_valid():
			previous_tween.kill()

	toast.visible = true
	toast.modulate.a = 0.0
	var tween: Tween = toast.create_tween()
	toast.set_meta("graveyard_toast_tween", tween)
	tween.tween_property(toast, "modulate:a", 1.0, TOAST_FADE_DURATION)
	tween.tween_interval(visible_duration)
	tween.tween_property(toast, "modulate:a", 0.0, TOAST_FADE_DURATION)
	tween.finished.connect(func() -> void:
		if is_instance_valid(toast):
			toast.visible = false
	)


static func _update_pivot(control: Control) -> void:
	if is_instance_valid(control):
		control.pivot_offset = control.size * 0.5


static func _scale_control(control: Control, target_scale: Vector2, duration: float) -> void:
	if not is_instance_valid(control):
		return

	_update_pivot(control)
	var active_tween: Variant = control.get_meta("graveyard_scale_tween", null)
	if active_tween is Tween:
		var previous_tween: Tween = active_tween as Tween
		if previous_tween.is_valid():
			previous_tween.kill()

	var tween: Tween = control.create_tween()
	control.set_meta("graveyard_scale_tween", tween)
	tween.tween_property(control, "scale", target_scale, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


static func _play_button_press(button: BaseButton) -> void:
	_update_pivot(button)
	var active_tween: Variant = button.get_meta("graveyard_scale_tween", null)
	if active_tween is Tween:
		var previous_tween: Tween = active_tween as Tween
		if previous_tween.is_valid():
			previous_tween.kill()

	button.scale = HOVER_SCALE
	var tween: Tween = button.create_tween()
	button.set_meta("graveyard_scale_tween", tween)
	tween.tween_property(button, "scale", PRESS_SCALE, PRESS_DURATION * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", HOVER_SCALE, PRESS_DURATION * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
