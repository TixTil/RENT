extends Control

@onready var startup_logo = $StartupLogo
@onready var desktop = $Desktop
@onready var clock_label = %ClockLabelOS
@onready var wallpaper = $Desktop/Wallpaper
@onready var settings_window = $Desktop/SettingsWindow
@onready var farming_window = $Desktop/FarmingSim
@onready var start_menu = $Desktop/StartMenu if $Desktop.has_node("StartMenu") else null

var is_os_running = false

\

func _input(event):
	if is_os_running:
		if event.is_action_pressed("interact_pc"): # Z key
			shut_down()

func open_os():
	visible = true
	is_os_running = true
	# Startup Sequence
	startup_logo.modulate.a = 0
	startup_logo.visible = true
	# Play startup sound if you have one
	
	var tween = create_tween()
	tween.tween_property(startup_logo, "modulate:a", 1.0, 0.8)
	tween.tween_interval(1.0)
	tween.tween_property(startup_logo, "modulate:a", 0.0, 0.8)
	tween.tween_callback(func(): 
		startup_logo.visible = false
		desktop.visible = true
	)

func close_os():
	is_os_running = false
	visible = false
	desktop.visible = false
	if start_menu:
		start_menu.visible = false
	settings_window.visible = false
	farming_window.visible = false

func open_settings():
	settings_window.visible = true
	toggle_start_menu()

func open_farming():
	farming_window.visible = true
	toggle_start_menu()

func _process(_delta):
	if is_os_running:
		_update_clock()

func _update_clock():
	var time = Time.get_time_dict_from_system()
	var date = Time.get_date_dict_from_system()
	
	# UTC+3 Calculation (Moscow)
	# Time.get_time_dict_from_system() returns local time.
	# If we want to force Moscow, we'd need UTC + offset.
	# For simplicity, using system time as requested but labeling or allowing localization.
	var time_str = "%02d:%02d:%02d" % [time.hour, time.minute, time.second]
	var date_str = "%02d.%02d.%02d" % [date.day, date.month, date.year]
	
	clock_label.text = "[right]%s\n%s[/right]" % [time_str, date_str]

func toggle_start_menu():
	if start_menu:
		start_menu.visible = !start_menu.visible

func change_wallpaper(texture_path):
	var tex = load(texture_path)
	if tex:
		wallpaper.texture = tex

func shut_down():
	var player = get_tree().get_first_node_in_group("player")
	if player:
		player.exit_pc_mode()
