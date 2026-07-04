extends PanelContainer
class_name ResourcePill

@onready var icon: ColorRect = %Icon
@onready var resource_label: Label = %ResourceLabel
@onready var amount_label: Label = %AmountLabel

var pending_resource_name: String = "Resource"
var pending_amount_text: String = "0"
var pending_accent_color: Color = Color(0.9, 0.55, 0.18, 1.0)


func _ready() -> void:
	_apply_resource()


func set_resource(resource_name: String, amount: int, accent_color: Color) -> void:
	set_resource_text(resource_name, str(amount), accent_color)


func set_resource_text(resource_name: String, amount_text: String, accent_color: Color) -> void:
	pending_resource_name = resource_name
	pending_amount_text = amount_text
	pending_accent_color = accent_color
	if is_node_ready():
		_apply_resource()


func _apply_resource() -> void:
	resource_label.text = pending_resource_name
	amount_label.text = pending_amount_text
	icon.color = pending_accent_color
