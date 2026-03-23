extends StaticBody3D

signal toggled(is_on)

@export var target_light_path : NodePath
@onready var toggle_node = $Toggle
@onready var click_sfx = $ClickSFX

var is_on = false
var target_light : OmniLight3D

func _ready():
	add_to_group("interactable")
	if target_light_path:
		target_light = get_node(target_light_path)

func interact():
	is_on = !is_on
	
	if target_light:
		target_light.visible = is_on
		# Optional: set energy instead of visibility for smoother transition
		# target_light.light_energy = 2.0 if is_on else 0.0
	
	# Visual feedback
	var tween = create_tween()
	var target_rot = deg_to_rad(-20 if is_on else 20)
	tween.tween_property(toggle_node, "rotation:x", target_rot, 0.1)
	
	if click_sfx:
		click_sfx.play()
	
	toggled.emit(is_on)
	print("Light switch toggled: ", "ON" if is_on else "OFF")
