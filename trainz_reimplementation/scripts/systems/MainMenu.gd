# MainMenu.gd
#
# Main menu (extends Control, Godot 3.5). Builds its UI in code:
# title, Play / Import Add-ons / Settings / Quit buttons.
# "Import Add-ons..." opens the Trainz Addon Importer window.

extends Control

var _importer_window = null

func _ready():
	set("anchor_right", 1.0)
	set("anchor_bottom", 1.0)
	_build()

func _systems():
	return get_node("/root/Systems")

func _build():
	# Background.
	var bg = ColorRect.new()
	bg.set("color", Color(0.08, 0.10, 0.16))
	bg.set("anchor_right", 1.0)
	bg.set("anchor_bottom", 1.0)
	add_child(bg)

	var center = CenterContainer.new()
	center.set("anchor_right", 1.0)
	center.set("anchor_bottom", 1.0)
	add_child(center)

	var vbox = VBoxContainer.new()
	center.add_child(vbox)

	var title = Label.new()
	title.set("text", "TRAINZ REIMPLEMENTATION")
	title.set("align", 1)
	vbox.add_child(title)

	var subtitle = Label.new()
	subtitle.set("text", "Railway Simulator  -  Godot 3.5")
	subtitle.set("align", 1)
	vbox.add_child(subtitle)

	var spacer = Control.new()
	spacer.set("custom_minimum_size", Vector2(0, 24))
	vbox.add_child(spacer)

	_add_button(vbox, "Play Game", "_on_play")
	_add_button(vbox, "Import Add-ons...", "_on_import")
	_add_button(vbox, "Settings", "_on_settings")
	_add_button(vbox, "Quit", "_on_quit")

func _add_button(parent, text, method):
	var btn = Button.new()
	btn.set("text", text)
	btn.set("custom_minimum_size", Vector2(260, 44))
	parent.add_child(btn)
	btn.connect("pressed", self, method)
	return btn

func _on_play():
	var sys = _systems()
	if sys != null:
		sys.goto_route_select()

func _on_import():
	if _importer_window != null and is_instance_valid(_importer_window):
		return
	var scene = load("res://addons/trainz_content_importer/AddonImporterWindow.tscn")
	if scene != null:
		_importer_window = scene.instance()
		add_child(_importer_window)

func _on_settings():
	var sys = _systems()
	if sys != null:
		sys.goto_settings()

func _on_quit():
	get_tree().quit()
