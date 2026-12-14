# Systems.gd
#
# Global game-state manager (autoload "Systems").
# Owns the high-level state machine (menu / route select / loading /
# playing / paused / settings) and emits signals other systems listen to.
#
# Accessed at runtime via get_node("/root/Systems") to avoid Godot 3.5
# class_name parse-order issues with autoloads.

extends Node

# Game states
const STATE_MENU = 0
const STATE_ROUTE_SELECT = 1
const STATE_LOADING = 2
const STATE_PLAYING = 3
const STATE_PAUSED = 4
const STATE_SETTINGS = 5

signal state_changed(new_state)
signal route_loaded(route_name)
signal train_spawned(consist)
signal route_unloaded

var current_state = STATE_MENU
var current_route = ""
var previous_state = STATE_MENU

# Currently active gameplay consist (set by Gameplay when a train spawns)
var active_consist = null

func _ready():
	current_state = STATE_MENU

# ---- State transitions ----

func _set_state(new_state):
	if new_state == current_state:
		return
	previous_state = current_state
	current_state = new_state
	emit_signal("state_changed", new_state)

func goto_menu():
	_set_state(STATE_MENU)

func goto_route_select():
	_set_state(STATE_ROUTE_SELECT)

func goto_loading(route_name):
	current_route = route_name
	_set_state(STATE_LOADING)
	emit_signal("route_loaded", route_name)

func goto_playing():
	_set_state(STATE_PLAYING)

func goto_paused():
	if current_state == STATE_PLAYING:
		_set_state(STATE_PAUSED)

func resume_from_pause():
	if current_state == STATE_PAUSED:
		_set_state(STATE_PLAYING)

func goto_settings():
	previous_state = current_state
	_set_state(STATE_SETTINGS)

func back_from_settings():
	_set_state(previous_state)

func unload_route():
	current_route = ""
	active_consist = null
	emit_signal("route_unloaded")

# ---- Queries ----

func is_playing():
	return current_state == STATE_PLAYING

func is_paused():
	return current_state == STATE_PAUSED

func is_menu():
	return current_state == STATE_MENU

func set_active_consist(consist):
	active_consist = consist
	emit_signal("train_spawned", consist)

func get_active_consist():
	return active_consist
