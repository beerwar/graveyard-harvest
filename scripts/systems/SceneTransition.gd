extends CanvasLayer

const FADE_DURATION := 0.20

var is_transitioning: bool = false
var fade_overlay: ColorRect


func _ready() -> void:
	layer = 1000

	fade_overlay = ColorRect.new()
	fade_overlay.name = "FadeOverlay"
	fade_overlay.anchor_right = 1.0
	fade_overlay.anchor_bottom = 1.0
	fade_overlay.color = Color(0.025, 0.018, 0.035, 1.0)
	fade_overlay.modulate.a = 0.0
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	fade_overlay.visible = false
	add_child(fade_overlay)


func change_scene(scene_path: String) -> void:
	if is_transitioning:
		return

	is_transitioning = true
	fade_overlay.visible = true
	fade_overlay.modulate.a = 0.0

	var fade_out_tween: Tween = create_tween()
	fade_out_tween.tween_property(fade_overlay, "modulate:a", 1.0, FADE_DURATION)
	await fade_out_tween.finished

	var error: Error = get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("Unable to change scene to %s" % scene_path)
		fade_overlay.visible = false
		is_transitioning = false
		return

	var fade_in_tween: Tween = create_tween()
	fade_in_tween.tween_property(fade_overlay, "modulate:a", 0.0, FADE_DURATION)
	await fade_in_tween.finished

	fade_overlay.visible = false
	is_transitioning = false
