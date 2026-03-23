extends Interactable
class_name Wardrobe

@export var wardrobe_texture: Texture2D
@onready var body = $Body

func _ready():
	if wardrobe_texture and body:
		var mat = body.get_surface_override_material(0)
		if mat is StandardMaterial3D:
			mat.albedo_texture = wardrobe_texture
		else:
			var new_mat = StandardMaterial3D.new()
			new_mat.albedo_texture = wardrobe_texture
			new_mat.roughness = 0.8
			body.set_surface_override_material(0, new_mat)
