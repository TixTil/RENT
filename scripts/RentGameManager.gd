extends Node
# v1.0.3 - Dynamic Spawning & Spider Overhaul

enum Event { NONE, TV, WINDOW, FUSE, SPIDER }

@export var monster_scene: PackedScene
@export var spider_scene: PackedScene
@export var tv_monster_scene: PackedScene
@export var fuse_monster_scene: PackedScene
@export var secret_monster_scene: PackedScene = preload("res://scenes/ScarySecretMonster.tscn")
@export var jumpscare_sfx: AudioStream
@export var glass_hits_sfx: AudioStream = preload("res://sound/удары по стеклу.mp3")
@export var tv_static_sfx: AudioStream = preload("res://sound/помехи телевизора.mp3")
@export var tv_off_sfx: AudioStream = preload("res://sound/звук выкл телевизора.mp3")
@export var tv_button_sfx: AudioStream = preload("res://sound/кнопка выкл телевизора.mp3")
@export var fuse_off_sfx: AudioStream = preload("res://sound/щиток.mp3")
@export var bulb_on_sfx: AudioStream = preload("res://sound/звук вклчючение лампочки.mp3")

const MAX_TIME = 420.0 # 7 minutes real time = 6 AM game time
var event_chance = 0.7 # 70% chance
var event_interval = 20.0 # Check every 20 seconds

var game_time = 0.0
var active_hazards = [] # Array of Event enums
var event_timer = 0.0
var time_since_last_event = 0.0
var glass_hit_timer = 0.0
var idle_timer = 0.0
var is_note_taken = false
var current_hour = 0
var tv_was_active_in_wardrobe = false

@onready var clock_3d = get_tree().root.find_child("DigitalClockLabel", true, false)

@onready var clock_label = %ClockLabel
@onready var game_over_screen = $CanvasLayer/GameOver
@onready var note_ui = $CanvasLayer/NoteUI
@onready var win_screen = $CanvasLayer/WinScreen
@onready var blackout = $CanvasLayer/Blackout
@onready var tv = $Room/TV if has_node("Room/TV") else find_child("TV", true, false)
@onready var fusebox = $Room/Fusebox if has_node("Room/Fusebox") else find_child("Fusebox", true, false)
@onready var player = $Player if has_node("Player") else find_child("Player", true, false)
@onready var main_light = $RoomLight if has_node("RoomLight") else find_child("RoomLight", true, false)
@onready var note = $Room/Note if has_node("Room/Note") else find_child("Note", true, false)

@onready var ambience = $Ambience
@onready var sfx = $SFX

# Active monster instances
var active_monster: Node3D
var active_spider: Node3D

func _ready():
	print("DEBUG: RentGameManager READY. Version 1.0.3")
	process_mode = PROCESS_MODE_ALWAYS
	if clock_label:
		clock_label.visible = false
	
	if tv: tv.interacted.connect(_on_tv_interacted)
	if fusebox: fusebox.interacted.connect(_on_fusebox_interacted)
	if note: note.interacted.connect(_on_note_interacted)
	
	for child in find_children("*", "Interactable", true, false):
		if child.name.begins_with("Wardrobe"):
			child.interacted.connect(_on_wardrobe_interacted.bind(child))

func _process(delta):
	if (game_over_screen and game_over_screen.visible) or (win_screen and win_screen.visible):
		return
	
	if not is_note_taken:
		return
		
	game_time += delta
	update_clock()
	
	if game_time >= MAX_TIME:
		win_game()
		return
		
	# Monsters only start appearing after 1 minute of game time (note taken)
	if game_time < 60.0:
		return

	if active_hazards.is_empty():
		# Difficulty Scaling Logic (every hour = 70s)
		var hour_duration = MAX_TIME / 6.0
		var hour = int(game_time / hour_duration)
		if hour > current_hour:
			current_hour = hour
			increase_difficulty()

		time_since_last_event += delta
		if time_since_last_event >= event_interval:
			time_since_last_event = 0.0
			if randf() < event_chance:
				trigger_random_event()
				
		# Check for idle time
		if player and not player.is_hidden and not player.is_sitting and not player.is_waking_up:
			if player.velocity.length() < 0.1:
				idle_timer += delta
				if idle_timer >= 30.0:
					trigger_secret_attack()
					return # End normal process
			else:
				idle_timer = 0.0
		else:
			idle_timer = 0.0
	else:
		_handle_event_logic(delta)
		idle_timer = 0.0 # Reset idle if busy with event
		
		# TV + Wardrobe logic: track if player is in wardrobe while TV is on
		if Event.TV in active_hazards and player.is_hidden:
			tv_was_active_in_wardrobe = true
	
	# Random glass hits logic (not too frequent, but random)
	if randf() < 0.0001: # Reduced chance for purely random hits
		play_glass_hit(-20.0)

func increase_difficulty():
	event_chance = min(1.0, event_chance + 0.1) # Faster increase
	event_interval = max(3.0, event_interval - 3.0) # Faster decrease
	print("HOUR ", current_hour, " | Difficulty Increased! Chance: ", event_chance, " | Interval: ", event_interval)

func play_glass_hit(volume: float = -15.0):
	if sfx and glass_hits_sfx:
		sfx.stream = glass_hits_sfx
		sfx.volume_db = volume
		# Assuming 3 hits separated by silence in the track
		# Try to play random segments if we knew the duration. 
		# For now, let's play from random offsets (0.0, 5.0, 10.0)
		var offset = (randi() % 3) * 5.0
		sfx.play(offset)
		
		# Stop after a snippet to avoid playing the next hit in the same file
		var timer = get_tree().create_timer(3.0)
		timer.timeout.connect(func(): if sfx.stream == glass_hits_sfx: sfx.stop())

func trigger_random_event():
	var available = [Event.TV, Event.WINDOW, Event.FUSE, Event.SPIDER]
	var choice = available[randi() % available.size()]
	active_hazards.append(choice)
	
	# Combo Logic: 20% chance to trigger a second event
	if randf() < 0.2:
		var second_choice = available[randi() % available.size()]
		if second_choice != choice and not second_choice in active_hazards:
			active_hazards.append(second_choice)
			print("COMBO EVENT: ", choice, " + ", second_choice)
	
	# Window + Fuse special combo also 20%
	if choice == Event.WINDOW and randf() < 0.2:
		if not Event.FUSE in active_hazards:
			active_hazards.append(Event.FUSE)
			print("COMBO EVENT: Window + Blackout!")

	event_timer = 0.0
	print("EVENTS TRIGGERED: ", active_hazards)
	
	# Initialize hazards
	if Event.TV in active_hazards: _init_tv_hazard()
	if Event.FUSE in active_hazards: _init_fuse_hazard()
	if Event.WINDOW in active_hazards: _init_window_hazard()
	if Event.SPIDER in active_hazards: _init_spider_hazard()

func trigger_secret_attack():
	print("Player idled too long. Secret monster attack!")
	if secret_monster_scene and not active_monster:
		active_monster = secret_monster_scene.instantiate()
		add_child(active_monster)
		active_hazards = [Event.SPIDER] # Reusing state to prevent normal logic flow during scare
		trigger_jumpscare(active_monster, -3.0, -3.0) 
	else:
		game_over()

func _handle_event_logic(delta):
	event_timer += delta
	
	if Event.TV in active_hazards: _process_tv_hazard(delta)
	if Event.FUSE in active_hazards: _process_fuse_hazard(delta)
	if Event.WINDOW in active_hazards: _process_window_hazard(delta)
	if Event.SPIDER in active_hazards: _process_spider_hazard(delta)
	
	# If window event exceeds time, end it
	if Event.WINDOW in active_hazards and event_timer > 15.0:
		_end_specific_hazard(Event.WINDOW)
	
	# If spider event exceeds time, jumpscare if not looked at enough
	if Event.SPIDER in active_hazards and event_timer > 10.0:
		if active_spider: trigger_jumpscare(active_spider, -1.5, -1.5)
		else: _end_specific_hazard(Event.SPIDER)

	if active_hazards.is_empty():
		end_event()
func _init_tv_hazard():
	if tv:
		var light = tv.get_node_or_null("Light")
		if light: light.set("light_energy", 1.0)
		var mat = tv.get_node_or_null("Screen").get_surface_override_material(0)
		if mat: mat.set("emission_energy_multiplier", 1.0)
	
	if ambience and tv_static_sfx:
		ambience.stream = tv_static_sfx
		ambience.volume_db = -18.0
		ambience.play()
	player.set_meta("tv_hidden_time", 0.0)

func _process_tv_hazard(delta):
	if player.is_hidden:
		var hidden_time = player.get_meta("tv_hidden_time", 0.0) + delta
		player.set_meta("tv_hidden_time", hidden_time)
		if hidden_time >= 5.0:
			_on_tv_interacted(true)
			return
	
	if event_timer > 10.0:
		if not player.is_hidden:
			var scene_to_use = tv_monster_scene if tv_monster_scene else monster_scene
			if scene_to_use:
				active_monster = scene_to_use.instantiate()
				add_child(active_monster)
				trigger_jumpscare(active_monster, -3.2, -4.0)
			else:
				game_over()

func _init_fuse_hazard():
	if main_light: main_light.visible = false
	if fusebox:
		var sw = fusebox.get_node_or_null("Switch")
		if sw: sw.rotation.x = deg_to_rad(-45)
	
	if sfx and fuse_off_sfx:
		sfx.stream = fuse_off_sfx
		sfx.volume_db = -12.0
		sfx.play()

func _process_fuse_hazard(delta):
	if event_timer > 20.0:
		if fuse_monster_scene:
			active_monster = fuse_monster_scene.instantiate()
			add_child(active_monster)
			trigger_jumpscare(active_monster, -4.5)
		else:
			game_over()

func _init_window_hazard():
	if monster_scene and not active_monster:
		var offset_x = 20.0 if player.global_position.x > 10.0 else 0.0
		active_monster = monster_scene.instantiate()
		active_monster.global_position = Vector3(offset_x - 11.5, 3, 0)
		active_monster.rotation.y = deg_to_rad(90)
		add_child(active_monster)
	play_glass_hit(-15.0)
	player.set_meta("window_stared_time", 0.0)

func _process_window_hazard(delta):
	if active_monster:
		if not player.is_hidden:
			var forward = -player.camera.global_transform.basis.z
			var to_monster = (active_monster.global_position - player.global_position).normalized()
			var dot = forward.dot(to_monster)
			
			if dot > 0.8:
				var t = player.get_meta("window_stared_time", 0.0) + delta
				player.set_meta("window_stared_time", t)
				if t >= 1.0: trigger_jumpscare(active_monster, -2.2) 
			else:
				player.set_meta("window_stared_time", max(0.0, player.get_meta("window_stared_time", 0.0) - delta))
		else:
			player.set_meta("window_stared_time", 0.0)

func _init_spider_hazard():
	if spider_scene and not active_spider:
		active_spider = spider_scene.instantiate()
		var offset_x = 20.0 if player.global_position.x > 10.0 else 0.0
		var rx = randf_range(-6.0, 6.0)
		var rz = randf_range(-6.0, 6.0)
		active_spider.global_position = Vector3(offset_x + rx, 8.0, rz)
		add_child(active_spider)
	player.set_meta("spider_stared_time", 0.0)
	print("SFX: Spider Hiss")

func _process_spider_hazard(delta):
	if not player.is_hidden and active_spider:
		var forward = -player.camera.global_transform.basis.z
		var to_spider = (active_spider.global_position - player.global_position).normalized()
		var dot = forward.dot(to_spider)
		
		if dot > 0.8:
			var t = player.get_meta("spider_stared_time", 0.0) + delta
			player.set_meta("spider_stared_time", t)
			if t >= 3.0: _end_specific_hazard(Event.SPIDER)
		else:
			player.set_meta("spider_stared_time", 0.0)

func update_clock():
	# 6 hours (12AM to 6AM) in MAX_TIME (420s)
	# 1 hour = MAX_TIME / 6 = 70.0 seconds
	var hour_duration = MAX_TIME / 6.0
	var display_hour = int(game_time / hour_duration)
	var display_minutes = int(fmod(game_time, hour_duration) * (60.0 / hour_duration))
	
	if display_hour == 0: display_hour = 12
	var clock_text = "%02d:%02d AM" % [display_hour, display_minutes]
	
	if clock_label:
		clock_label.text = "[center][color=red]%s[/color][/center]" % clock_text
		clock_label.visible = false # Explicitly hide it as requested
	
	if clock_3d:
		clock_3d.text = clock_text
		# Clock only works if power is on
		var clock_node = clock_3d.get_parent()
		if main_light:
			clock_node.visible = main_light.visible

func _on_tv_interacted(automatic: bool = false):
	# If not automatic (i.e. player clicked it), only allow if event is NOT active
	# because the player MUST hide during the event.
	if Event.TV in active_hazards and not automatic:
		print("Player tried to turn off TV manually, but must hide!")
		return
		
	if Event.TV in active_hazards and tv:
		var light = tv.get_node_or_null("Light")
		if light: light.set("light_energy", 0.0)
		var mat = tv.get_node_or_null("Screen").get_surface_override_material(0)
		if mat: mat.set("emission_energy_multiplier", 0.0)
		
		# TV shutdown sounds
		if sfx and tv_button_sfx:
			sfx.stream = tv_button_sfx
			sfx.volume_db = -10.0
			sfx.play()
			await sfx.finished
			
		if sfx and tv_off_sfx:
			sfx.stream = tv_off_sfx
			sfx.volume_db = -10.0
			sfx.play()
			
		if ambience:
			ambience.stop()
			
		_end_specific_hazard(Event.TV)

func _on_fusebox_interacted():
	if Event.FUSE in active_hazards:
		if main_light: main_light.visible = true
		if fusebox:
			var sw = fusebox.get_node_or_null("Switch")
			if sw: sw.rotation.x = deg_to_rad(45)
		
		if sfx and bulb_on_sfx:
			sfx.stream = bulb_on_sfx
			sfx.volume_db = -12.0
			sfx.play()
			
		_end_specific_hazard(Event.FUSE)

func _on_wardrobe_interacted(wardrobe_node = null):
	if player.is_waking_up or player.is_sitting: return
	player.is_hidden = !player.is_hidden
	if player.is_hidden:
		player.get_node("CollisionShape3D").disabled = true
		if wardrobe_node:
			player.set_meta("saved_pos", player.global_position)
			player.set_meta("saved_rot", player.rotation.y)
			player.global_position = wardrobe_node.global_position
			player.rotation.y = wardrobe_node.global_rotation.y
		if blackout:
			blackout.visible = true
			blackout.color.a = 0.4
	else:
		if player.has_meta("saved_pos"):
			player.global_position = player.get_meta("saved_pos")
			player.rotation.y = player.get_meta("saved_rot")
		if blackout: blackout.visible = false
		player.get_node("CollisionShape3D").disabled = false
		
		# TV + Wardrobe consequence: if TV was active while in wardrobe, spike difficulty or spawn spider
		if tv_was_active_in_wardrobe:
			tv_was_active_in_wardrobe = false
			if not Event.SPIDER in active_hazards:
				print("Player exited wardrobe after TV event. SPIDER SPAWN!")
				active_hazards.append(Event.SPIDER)
				_init_spider_hazard()

func _on_note_interacted():
	note_ui.visible = !note_ui.visible
	if note_ui.visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		is_note_taken = true
		# Once the note is closed, remove it and its highlight
		if note:
			note.queue_free()
			note = null
		var highlight = get_tree().root.find_child("NoteHighlight", true, false)
		if not highlight: highlight = find_child("NoteHighlight", true, false)
		if highlight:
			highlight.queue_free()

func _input(event):
	if note_ui.visible and (event is InputEventMouseButton and event.pressed or event.is_action_pressed("interact")):
		_on_note_interacted()

func _end_specific_hazard(hazard_type: Event):
	active_hazards.erase(hazard_type)
	match hazard_type:
		Event.WINDOW:
			if active_monster: active_monster.queue_free(); active_monster = null
		Event.SPIDER:
			if active_spider: active_spider.queue_free(); active_spider = null

func end_event():
	active_hazards.clear()
	event_timer = 0.0
	if active_monster: active_monster.queue_free(); active_monster = null
	if active_spider: active_spider.queue_free(); active_spider = null

func trigger_jumpscare(monster_node: Node3D, offset_y: float = -2.2, distance: float = -2.0):
	if not monster_node:
		game_over()
		return
	
	print("JUMPSCARE TRIGGERED!")
	# Freeze player movement
	player.set_physics_process(false)
	
	# Reposition monster directly in front of camera
	if monster_node.get_parent():
		monster_node.get_parent().remove_child(monster_node)
	player.camera.add_child(monster_node)
	
	monster_node.position = Vector3(0, offset_y, distance) # Distance adjusted for model size
	
	# For the spider (which is crawling on surface), we need to ensure it faces player correctly
	if "Crawler" in monster_node.name:
		monster_node.rotation = Vector3(PI/2, PI, 0) # Adjust for upside-down model
	else:
		monster_node.rotation = Vector3(0, PI, 0) # Face player
		
	monster_node.scale = Vector3(2.5, 2.5, 2.5)   # Giant and scary
	monster_node.visible = true
	
	# Sudden zoom and shake
	player.camera.fov = 110.0
	var tween = create_tween()
	for i in range(15):
		var shake_offset = Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), 0)
		tween.tween_property(player.camera, "h_offset", shake_offset.x, 0.03)
		tween.parallel().tween_property(player.camera, "v_offset", shake_offset.y, 0.03)
	
	# Play actual scream sound
	if sfx and jumpscare_sfx:
		sfx.stream = jumpscare_sfx
		sfx.volume_db = -10.0 # Lowered volume
		sfx.play()
	
	await get_tree().create_timer(0.8).timeout
	game_over()

func _play_synth_scream():
	var generator = AudioStreamGenerator.new()
	generator.mix_rate = 44100
	generator.buffer_length = 0.5
	sfx.stream = generator
	sfx.play()
	
	var playback = sfx.get_stream_playback()
	var duration = 0.5
	var samples = int(44100 * duration)
	
	for i in range(samples):
		# Generate harsh, oscillating noise
		var t = float(i) / 44100.0
		var noise = randf_range(-1.0, 1.0)
		# Add some frequency modulation for a "screech"
		var screech = sin(t * 1500.0 * (1.0 + sin(t * 60.0))) 
		var sample = (noise * 0.4 + screech * 0.6) * (1.0 - t/duration)
		playback.push_frame(Vector2(sample, sample))

func win_game():
	win_screen.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func game_over():
	game_over_screen.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
