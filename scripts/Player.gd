extends CharacterBody3D

const SPEED = 8.0
const MOUSE_SENSITIVITY = 0.002

@onready var camera = $Camera3D
@onready var raycast = $Camera3D/RayCast3D
@onready var interaction_label = %InteractionLabel

var is_hidden = false
var is_waking_up = true
var is_sitting = false
var current_chair = null
var is_pc_mode = false
@onready var game_os_ui = get_tree().root.find_child("GameOS", true, false)

# Audio
var footstep_sfx : AudioStreamPlayer3D
var creak_sfx : AudioStreamPlayer3D
var ringing_sfx : AudioStreamPlayer
var step_timer = 0.0
const STEP_INTERVAL = 0.6

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	add_to_group("player")
	
	# Initialize Audio
	footstep_sfx = AudioStreamPlayer3D.new()
	footstep_sfx.stream = load("res://sound/ходьбв.wav")
	footstep_sfx.bus = "SFX"
	footstep_sfx.volume_db = -12.0
	add_child(footstep_sfx)
	
	creak_sfx = AudioStreamPlayer3D.new()
	creak_sfx.stream = load("res://sound/скрип.mp3")
	creak_sfx.bus = "SFX"
	creak_sfx.volume_db = -15.0
	add_child(creak_sfx)
	
	ringing_sfx = AudioStreamPlayer.new()
	ringing_sfx.stream = load("res://sound/звонк в ушах.mp3")
	ringing_sfx.bus = "SFX"
	ringing_sfx.volume_db = -20.0
	add_child(ringing_sfx)
	
	# Start waking up animation
	_start_intro_animation()

func _start_intro_animation():
	var post_process = get_tree().root.find_child("PostProcess", true, false)
	if not post_process: post_process = find_child("PostProcess", true, false)
	
	var blackout = get_tree().root.find_child("Blackout", true, false)
	if not blackout: blackout = find_child("Blackout", true, false)
	
	var highlight = get_tree().root.find_child("NoteHighlight", true, false)
	if not highlight: highlight = find_child("NoteHighlight", true, false)
	
	var mat = null
	if post_process:
		mat = post_process.material
	
	# Initial state: On Bed, low camera, looking UP, high blur
	# Room 1 
	global_position = Vector3(0.0, 1.0, 0.0)
	camera.position.y = 0.5
	camera.rotation.x = deg_to_rad(60.0)
	
	if blackout:
		blackout.visible = true
		blackout.color.a = 1.0
		var label = blackout.get_node_or_null("Label")
		if label: label.visible = false
	
	if mat:
		mat.set_shader_parameter("blur_amount", 1.0)
	
	var tween = create_tween()
	
	# Stage 1: First slow blink - Start rising on bed
	tween.tween_property(blackout, "color:a", 0.0, 1.5).set_delay(1.0)
	tween.parallel().tween_property(camera, "position:y", 1.5, 1.5).set_trans(Tween.TRANS_SINE)
	tween.tween_property(blackout, "color:a", 1.0, 0.5)
	
	# Stage 2: Second blink - Transition to floor
	tween.tween_property(blackout, "color:a", 0.0, 1.0)
	tween.parallel().tween_property(self, "global_position", Vector3(0.0, 1.0, 0.0), 1.0).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(camera, "position:y", 3.0, 1.0).set_trans(Tween.TRANS_SINE)
	tween.tween_property(blackout, "color:a", 1.0, 0.4)
	
	# Stage 3: Final stand up
	tween.set_parallel(true)
	tween.tween_property(blackout, "color:a", 0.0, 2.0)
	tween.tween_property(camera, "position:y", 5.0, 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera, "rotation:x", 0.0, 5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	if mat:
		tween.tween_property(mat, "shader_parameter/blur_amount", 0.0, 8.0).set_trans(Tween.TRANS_SINE)
	
	# Play ringing sound for the duration of the stand up
	if ringing_sfx:
		ringing_sfx.play()
		tween.finished.connect(func(): ringing_sfx.stop())
	
	await tween.finished
	
	if blackout:
		var label = blackout.get_node_or_null("Label")
		if label: label.visible = true
		blackout.visible = false
	
	if highlight:
		highlight.visible = true
		var h_tween = create_tween()
		h_tween.tween_property(highlight, "light_energy", 6.0, 0.1)
		h_tween.tween_property(highlight, "light_energy", 4.0, 0.1)
	
	is_waking_up = false

func toggle_sit(chair_node):
	if is_sitting:
		stand_up()
	else:
		sit_down(chair_node)

func sit_down(chair_node):
	if is_waking_up or is_sitting: return
	
	is_sitting = true
	current_chair = chair_node
	var seat_node = chair_node.get_node("SeatPosition")
	var seat_global_pos = seat_node.global_position
	
	# Disable collisions while sitting
	$CollisionShape3D.disabled = true
	velocity = Vector3.ZERO
	
	var tween = create_tween().set_parallel(true)
	# Snap player global position to the chair's base (Y=0)
	# Room 2 might have a different global Y if it's not at 0, 
	# but seat_global_pos.y - seat_node.position.y is safer
	var room_y = seat_global_pos.y - seat_node.position.y
	tween.tween_property(self, "global_position", Vector3(seat_global_pos.x, room_y, seat_global_pos.z), 0.3).set_trans(Tween.TRANS_SINE)
	# Face the chair's direction
	tween.tween_property(self, "global_rotation:y", chair_node.global_rotation.y, 0.3).set_trans(Tween.TRANS_SINE)
	# Set eye level
	tween.tween_property(camera, "position:y", 2.8, 0.3).set_trans(Tween.TRANS_SINE)
	
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func stand_up():
	if not is_sitting: return
	
	var tween = create_tween().set_parallel(true)
	# Restore stand height
	tween.tween_property(camera, "position:y", 5.0, 0.3).set_trans(Tween.TRANS_SINE)
	# Move slightly back from the chair to avoid getting stuck
	var backward = (transform.basis * Vector3(0, 0, 1.5)).normalized()
	tween.tween_property(self, "global_position", global_position + backward, 0.3).set_trans(Tween.TRANS_SINE)
	
	# User wants ringing when standing up. Even if it's short animation, 
	# let's play it and stop when finished.
	if ringing_sfx:
		ringing_sfx.play()
		tween.finished.connect(func(): ringing_sfx.stop(), CONNECT_ONE_SHOT)
	
	await tween.finished
	$CollisionShape3D.disabled = false
	is_sitting = false
	current_chair = null

func _input(event):
	if is_waking_up: return
	
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-90), deg_to_rad(90))

	if event.is_action_pressed("pause"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			if not is_pc_mode:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func enter_pc_mode():
	if is_pc_mode or not is_sitting: return
	is_pc_mode = true
	
	# Zoom camera to monitor
	var tween = create_tween().set_parallel(true)
	tween.tween_property(camera, "fov", 40.0, 0.5).set_trans(Tween.TRANS_SINE)
	
	# Show GameOS
	if game_os_ui:
		game_os_ui.open_os()
	
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func exit_pc_mode():
	if not is_pc_mode: return
	
	# Restore camera
	var tween = create_tween().set_parallel(true)
	tween.tween_property(camera, "fov", 75.0, 0.5).set_trans(Tween.TRANS_SINE)
	
	# Hide GameOS
	if game_os_ui:
		game_os_ui.close_os()
	
	is_pc_mode = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _physics_process(delta):
	if is_waking_up or is_sitting:
		if is_pc_mode: return # Completely freeze while in OS
		velocity.x = 0
		velocity.z = 0
		move_and_slide()
		return

	# Add the gravity
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle movement
	if not is_hidden:
		var input_dir = Vector2.ZERO
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
		var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		
		if direction:
			velocity.x = direction.x * SPEED
			velocity.z = direction.z * SPEED
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)
			velocity.z = move_toward(velocity.z, 0, SPEED)
	else:
		velocity.x = 0
		velocity.z = 0

	move_and_slide()
	
	# Handle Footsteps
	if is_on_floor() and velocity.length() > 0.1:
		step_timer += delta * (velocity.length() / SPEED)
		if step_timer >= STEP_INTERVAL:
			step_timer = 0.0
			if footstep_sfx:
				footstep_sfx.pitch_scale = randf_range(0.8, 1.2)
				footstep_sfx.play()
			
			# 10% chance for floor creak
			if randf() < 0.1 and creak_sfx:
				creak_sfx.pitch_scale = randf_range(0.9, 1.1)
				creak_sfx.play()
	else:
		step_timer = 0.0
	
	_check_interaction()

func _check_interaction():
	if is_hidden:
		interaction_label.visible = true
		interaction_label.text = "ЛКМ - Выйти"
		if Input.is_action_just_pressed("interact"):
			var gm = get_tree().root.get_node_or_null("Main")
			if gm == null: gm = get_node_or_null("/root/Main")
			if gm == null: gm = get_parent()
			if gm and gm.has_method("_on_wardrobe_interacted"):
				gm._on_wardrobe_interacted()
		return

	if raycast.is_colliding():
		var collider = raycast.get_collider()
		if collider and collider.has_method("interact"):
			# If sitting, only show label if it has custom action text (like the PC)
			if is_sitting and not collider.has_method("get_interaction_text"):
				interaction_label.visible = false
			else:
				interaction_label.visible = true
				if collider.has_method("get_interaction_text"):
					interaction_label.text = collider.get_interaction_text()
				else:
					interaction_label.text = "ЛКМ - Взаимодействовать"
				
			if Input.is_action_just_pressed("interact"):
				collider.interact()
			
			# PC specific interaction on Z
			if is_sitting and collider.is_in_group("pc") and Input.is_action_just_pressed("interact_pc"):
				if collider.has_method("toggle_pc"):
					collider.toggle_pc()
		else:
			interaction_label.visible = false
	else:
		interaction_label.visible = false

func display_message(text: String):
	# Using the interaction label temporarily as a ghost message system
	# In a real game we'd have a separate UI element for hints
	interaction_label.text = text
	interaction_label.visible = true
	
	# Simple way to hide it after a delay without complex timers
	var tween = create_tween()
	tween.tween_interval(2.0)
	tween.tween_callback(func(): interaction_label.visible = false)
