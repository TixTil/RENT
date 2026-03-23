extends StaticBody3D

@onready var seat_marker = $SeatPosition

func _ready():
	add_to_group("interactable")

func interact():
	var roomlight = get_tree().root.find_child("MainRoomLight", true, false)
	if roomlight and not roomlight.visible:
		var player = get_tree().root.find_child("Player", true, false)
		if player and player.has_method("display_message"):
			player.display_message("включите сначала свет")
		return

	var player = get_tree().root.find_child("Player", true, false)
	if player and player.has_method("toggle_sit"):
		player.toggle_sit(self)
