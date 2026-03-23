extends Control

@onready var grid = $GridContainer
@onready var income_label = %IncomeLabel

var plants = {} # Dictionary to store plant data: {index: {"planted_at": timestamp, "stage": 0, "is_watered": false}}
var income = 0

const GROWTH_TIME = 60 # Seconds per stage
const MAX_STAGES = 3

func _ready():
	_load_game()
	for i in range(grid.get_child_count()):
		var slot = grid.get_child(i)
		slot.get_node("Button").pressed.connect(_on_slot_pressed.bind(i))
	$Close.pressed.connect(func(): visible = false)
	_update_grid()

func _on_slot_pressed(idx):
	if plants.has(idx):
		if plants[idx].stage >= MAX_STAGES:
			collect_harvest(idx)
	else:
		plant_seed(idx)

func _process(_delta):
	_check_growth()

func _check_growth():
	var current_time = Time.get_unix_time_from_system()
	var changed = false
	
	for idx in plants.keys():
		var p = plants[idx]
		if p.stage < MAX_STAGES:
			var elapsed = current_time - p.planted_at
			var new_stage = min(int(elapsed / GROWTH_TIME), MAX_STAGES)
			if new_stage > p.stage:
				p.stage = new_stage
				changed = true
	
	if changed:
		_update_grid()
		_save_game()

func plant_seed(idx):
	if plants.has(idx): return
	plants[idx] = {
		"planted_at": Time.get_unix_time_from_system(),
		"stage": 0,
		"is_watered": true
	}
	_update_grid()
	_save_game()

func collect_harvest(idx):
	if plants.has(idx) and plants[idx].stage >= MAX_STAGES:
		income += 100
		plants.erase(idx)
		_update_grid()
		_save_game()

func _update_grid():
	income_label.text = "Доход: " + str(income) + " руб."
	for i in range(grid.get_child_count()):
		var slot = grid.get_child(i)
		var btn = slot.get_node("Button")
		var icon = slot.get_node("Icon")
		
		if plants.has(i):
			var p = plants[i]
			btn.text = "Собрать" if p.stage >= MAX_STAGES else "Растет..."
			icon.modulate = Color.GREEN if p.stage > 0 else Color.YELLOW
			icon.scale = Vector2.ONE * (0.5 + p.stage * 0.2)
		else:
			btn.text = "Посадить"
			icon.modulate = Color.WHITE
			icon.scale = Vector2.ZERO

func _save_game():
	var save_data = {
		"plants": plants,
		"income": income
	}
	var file = FileAccess.open("user://farming_sim.save", FileAccess.WRITE)
	file.store_var(save_data)

func _load_game():
	if FileAccess.file_exists("user://farming_sim.save"):
		var file = FileAccess.open("user://farming_sim.save", FileAccess.READ)
		var save_data = file.get_var()
		plants = save_data.get("plants", {})
		income = save_data.get("income", 0)
