# Main.gd
#
# Entry point for the game. Bootstraps input actions, loads the main
# menu, and coordinates scene transitions between menu, loading, and
# gameplay.
#
# Uses runtime node lookups for autoloads (Systems) to avoid Godot 3.5
# class_name parse-order issues.

extends Node

# Scenes (loaded dynamically)
var main_menu_scene = null
var gameplay_scene = null
var loading_scene = null
var pause_menu_scene = null
var settings_scene = null

# Current gameplay instance
var gameplay_instance = null

# Cache for the Systems autoload
var _systems = null

func get_systems():
	if _systems == null:
		_systems = get_node("/root/Systems")
	return _systems

func _ready():
	_setup_input()

	# Load scenes
	main_menu_scene = load("res://scenes/main_menu/MainMenu.tscn")
	gameplay_scene = load("res://scenes/gameplay/Gameplay.tscn")
	loading_scene = load("res://scenes/ui/LoadingScreen.tscn")
	pause_menu_scene = load("res://scenes/ui/PauseMenu.tscn")
	settings_scene = load("res://scenes/ui/Settings.tscn")

	# Connect to Systems state changes (runtime lookup)
	var sys = get_systems()
	if sys != null:
		sys.connect("state_changed", self, "_on_state_changed")
		sys.connect("route_loaded", self, "_on_route_loaded")
		sys.connect("train_spawned", self, "_on_train_spawned")
		# Start at main menu
		sys.goto_menu()

func _setup_input():
	var actions = {
		"throttle_up": [KEY_W],
		"throttle_down": [KEY_S],
		"reverser_forward": [KEY_D],
		"reverser_reverse": [KEY_A],
		"reverser_neutral": [KEY_SPACE],
		"brake_apply": [KEY_DOWN],
		"brake_release": [KEY_UP],
		"emergency_brake": [KEY_BACKSPACE],
		"horn": [KEY_H],
		"bell": [KEY_B],
		"headlight": [KEY_L],
		"camera_switch": [KEY_C],
		"ai_toggle": [KEY_T],
		"pause": [KEY_ESCAPE],
		"move_forward": [KEY_W],
		"move_backward": [KEY_S],
		"move_left": [KEY_A],
		"move_right": [KEY_D],
	}
	for action_name in actions.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		for key in actions[action_name]:
			var event = InputEventKey.new()
			event.set("key_code", key)
			event.set("pressed", true)
			InputMap.action_add_event(action_name, event)

func _on_state_changed(new_state):
	var sys = get_systems()
	match new_state:
		sys.STATE_MENU:
			_show_main_menu()
		sys.STATE_ROUTE_SELECT:
			_show_route_select()
		sys.STATE_LOADING:
			_show_loading()
		sys.STATE_PLAYING:
			_start_gameplay()
		sys.STATE_PAUSED:
			_show_pause_menu()
		sys.STATE_SETTINGS:
			_show_settings()

func _show_main_menu():
	_clear_gameplay()
	if main_menu_scene != null:
		var menu = main_menu_scene.instance()
		add_child(menu)

func _show_route_select():
	# Straight into loading the default route (no separate picker yet).
	get_systems().goto_loading("default_route")

func _show_loading():
	_clear_gameplay()
	if loading_scene != null:
		var loading = loading_scene.instance()
		add_child(loading)
	# After a short delay, transition to playing.
	yield(get_tree(), "idle_frame")
	yield(get_tree().create_timer(1.2), "timeout")
	get_systems().goto_playing()

func _start_gameplay():
	_clear_gameplay()
	if gameplay_scene != null:
		gameplay_instance = gameplay_scene.instance()
		add_child(gameplay_instance)

func _show_pause_menu():
	if pause_menu_scene != null:
		var pause = pause_menu_scene.instance()
		add_child(pause)

func _show_settings():
	if settings_scene != null:
		var settings = settings_scene.instance()
		add_child(settings)

func _clear_gameplay():
	if gameplay_instance != null:
		gameplay_instance.queue_free()
		gameplay_instance = null
	for child in get_children():
		if child.name in ["MainMenu", "PauseMenu", "Settings", "LoadingScreen"]:
			child.queue_free()

func _on_route_loaded(route_name):
	print("Route loaded: ", route_name)

func _on_train_spawned(consist):
	print("Train spawned: ", consist)

func _input(event):
	if event is InputEventKey and event.pressed:
		var sys = get_systems()
		if sys != null:
			if event.key_code == KEY_ESCAPE and sys.is_playing():
				sys.goto_paused()
			elif event.key_code == KEY_ESCAPE and sys.is_paused():
				sys.resume_from_pause()
