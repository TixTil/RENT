extends StaticBody3D

@onready var screen = get_node("../Monitor/Screen") if has_node("../Monitor/Screen") else null
var is_on = false

func _ready():
	add_to_group("interactable")
	add_to_group("pc")

func interact():
	var roomlight = get_tree().root.find_child("MainRoomLight", true, false)
	if roomlight and not roomlight.visible:
		var player = get_tree().root.find_child("Player", true, false)
		if player and player.has_method("display_message"):
			player.display_message("включите сначала свет")
		return
	
	var player = get_tree().root.find_child("Player", true, false)
	if player and player.is_sitting:
		player.enter_pc_mode()
	
	toggle_pc()

func toggle_pc():
	is_on = !is_on
	if screen and screen.material:
		if is_on:
			screen.material.emission_energy_multiplier = 4.0
		else:
			screen.material.emission_energy_multiplier = 0.0
	
	# Future: Add sounds or OS startup
	print("PC is now ", "ON" if is_on else "OFF")

func get_interaction_text():
	var roomlight = get_tree().root.find_child("MainRoomLight", true, false)
	if roomlight and not roomlight.visible:
		return "включите сначала свет"
	return "Нажми Z чтобы включить ПК" if not is_on else "Нажми Z чтобы выключить ПК"
