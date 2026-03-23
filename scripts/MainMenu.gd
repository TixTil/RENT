extends Node3D

@onready var play_btn = %PlayBtn
@onready var exit_btn = %ExitBtn
@onready var camera = $Camera3D
@onready var flicker_light = $FlickerLight
@onready var monsters = [$Monster1, $Monster2, $Monster3]

var time = 0.0
var monster_index = 0
var switch_timer = 5.0

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	play_btn.pressed.connect(_on_play_pressed)
	exit_btn.pressed.connect(_on_exit_pressed)
	
	# Initial button hover scale effects
	_setup_button(play_btn)
	_setup_button(exit_btn)

func _setup_button(btn: Button):
	btn.mouse_entered.connect(func(): 
		var tween = create_tween()
		tween.tween_property(btn, "scale", Vector2(1.1, 1.1), 0.1)
	)
	btn.mouse_exited.connect(func(): 
		var tween = create_tween()
		tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.1)
	)
	btn.pivot_offset = btn.size / 2

func _process(delta):
	time += delta
	# Subtle camera breathing
	camera.position.x = 0.05 * sin(time * 0.5)
	camera.position.y = 1.5 + 0.03 * cos(time * 0.7)
	camera.rotation.z = 0.01 * sin(time * 0.3)
	
	# Flicker light effect
	if randf() > 0.95:
		flicker_light.visible = !flicker_light.visible
	elif randf() > 0.9:
		flicker_light.light_energy = randf_range(0.5, 3.0)
		
	# Monster switching logic
	switch_timer -= delta
	if switch_timer <= 0:
		_switch_monster()
		switch_timer = 5.0

func _switch_monster():
	monsters[monster_index].visible = false
	monster_index = (monster_index + 1) % monsters.size()
	monsters[monster_index].visible = true
	# Give a spooky flicker during switch
	flicker_light.visible = false
	await get_tree().create_timer(0.1).timeout
	flicker_light.visible = true

func _on_play_pressed():
	get_tree().change_scene_to_file("res://scenes/Main.tscn")
	# Ensure the player spawns in Room 2 by updating coordinates in Main.tscn or handling it post-load.
	# The easiest way is to modify the Player node in Main.tscn.

func _on_exit_pressed():
	get_tree().quit()
