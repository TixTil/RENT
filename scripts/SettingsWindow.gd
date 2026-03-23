extends Control

signal wallpaper_changed(texture_path)

func _ready():
	pass

func _on_wallpaper_selected(path):
	wallpaper_changed.emit(path)

func _on_close_pressed():
	visible = false

# Wallpaper paths (assuming these exist or will be created)
# Using standard paths for now
func _on_wp1_pressed(): _on_wallpaper_selected("res://texture/realistic/space.jpg")
func _on_wp2_pressed(): _on_wallpaper_selected("res://texture/realistic/forest.jpg")
func _on_wp3_pressed(): _on_wallpaper_selected("res://texture/realistic/pixel_art.jpg")
func _on_wp4_pressed(): _on_wallpaper_selected("res://texture/realistic/room_view.jpg")
func _on_wp5_pressed(): _on_wallpaper_selected("res://texture/realistic/minion_cake.jpg")
