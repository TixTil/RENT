extends Interactable
class_name Door

@export var teleport_position: Vector3 = Vector3.ZERO
@export var teleport_rotation_y: float = 0.0
@export var is_locked: bool = false
@export var target_room_name: String = "Door"

func _ready():
	interacted.connect(_on_interacted)

func _on_interacted():
	if is_locked:
		print("Door is locked.")
		return
	
	if teleport_position != Vector3.ZERO:
		print("Teleporting to: ", target_room_name)
		# Find player globally
		var player = get_tree().get_first_node_in_group("player")
		if not player:
			# Fallback if group not set
			player = get_node("/root/Main/Player")
			
		if player:
			player.global_position = teleport_position
			player.rotation.y = deg_to_rad(teleport_rotation_y)
			# Reset camera look to be flat
			player.camera.rotation.x = 0
	else:
		print("Door has no teleport destination!")
