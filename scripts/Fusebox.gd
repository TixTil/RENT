extends Interactable
class_name Fusebox

@export var fusebox_texture: Texture2D
@onready var body = $Body

func _ready():
	# If the user assigned a texture via inspector, apply it at runtime
	if fusebox_texture and body:
		var mat = body.get_surface_override_material(0)
		if mat is StandardMaterial3D:
			mat.albedo_texture = fusebox_texture
		else:
			# If no override material yet, create one
			var new_mat = StandardMaterial3D.new()
			new_mat.albedo_texture = fusebox_texture
			new_mat.metallic = 0.8
			new_mat.roughness = 0.4
			body.set_surface_override_material(0, new_mat)
