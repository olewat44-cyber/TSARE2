# PauseMenu.gd
#
# Pause menu overlay (extends Control, Godot 3.5). Semi-transparent
# dim with Resume / Settings / Quit-to-Menu buttons.

extends Control

func _ready():
	set("anchor_right", 1.0)
	set("anchor_bottom", 1.0)
	_build()

func _systems():
	return get_node("/root/Systems")

func _build():
	var dim = ColorRect.new()
	dim.set("color", Color(0, 0, 0, 0.55))
	dim.set("anchor_right", 1.0)
	dim.set("anchor_bottom", 1.0)
	add_child(dim)

	var center = CenterContainer.new()
	center.set("anchor_right", 1.0)
	center.set("anchor_bottom", 1.0)
	add_child(center)

	var vbox = VBoxContainer.new()
	center.add_child(vbox)

	var title = Label.new()
	title.set("text", "PAUSED")
	title.set("align", 1)
	vbox.add_child(title)

	var spacer = Control.new()
	spacer.set("custom_minimum_size", Vector2(0, 20))
	vbox.add_child(spacer)

	_add_button(vbox, "Resume", "_on_resume")
	_add_button(vbox, "Settings", "_on_settings")
	_add_button(vbox, "Quit to Menu", "_on_quit_menu")

func _add_button(parent, text, method):
	var btn = Button.new()
	btn.set("text", text)
	btn.set("custom_minimum_size", Vector2(240, 42))
	parent.add_child(btn)
	btn.connect("pressed", self, method)
	return btn

func _on_resume():
	var sys = _systems()
	if sys != null:
		sys.resume_from_pause()

func _on_settings():
	var sys = _systems()
	if sys != null:
		sys.goto_settings()

func _on_quit_menu():
	var sys = _systems()
	if sys != null:
		sys.unload_route()
		sys.goto_menu()
