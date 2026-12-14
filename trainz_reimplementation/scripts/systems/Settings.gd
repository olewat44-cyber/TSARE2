# Settings.gd
#
# Settings screen (extends Control, Godot 3.5).
# Fullscreen + VSync toggles and a master-volume slider, all applied
# immediately via the OS / AudioServer singletons. Back returns to the
# previous state via Systems.back_from_settings().

extends Control

var _volume_slider = null

func _ready():
	set("anchor_right", 1.0)
	set("anchor_bottom", 1.0)
	_build()

func _systems():
	return get_node("/root/Systems")

func _build():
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
	title.set("text", "SETTINGS")
	title.set("align", 1)
	vbox.add_child(title)

	var spacer = Control.new()
	spacer.set("custom_minimum_size", Vector2(0, 16))
	vbox.add_child(spacer)

	# Fullscreen.
	var fs = CheckBox.new()
	fs.set("text", "Fullscreen")
	fs.set("pressed", false)
	fs.connect("toggled", self, "_on_fullscreen_toggled")
	vbox.add_child(fs)

	# VSync.
	var vs = CheckBox.new()
	vs.set("text", "VSync")
	vs.set("pressed", false)
	vs.connect("toggled", self, "_on_vsync_toggled")
	vbox.add_child(vs)

	# Volume label + slider.
	var vol_label = Label.new()
	vol_label.set("text", "Volume")
	vbox.add_child(vol_label)

	_volume_slider = HSlider.new()
	_volume_slider.set("min_value", 0.0)
	_volume_slider.set("max_value", 1.0)
	_volume_slider.set("step", 0.05)
	_volume_slider.set("value", 0.8)
	_volume_slider.set("custom_minimum_size", Vector2(260, 0))
	_volume_slider.connect("value_changed", self, "_on_volume_changed")
	vbox.add_child(_volume_slider)
	_apply_volume(0.8)

	var spacer2 = Control.new()
	spacer2.set("custom_minimum_size", Vector2(0, 16))
	vbox.add_child(spacer2)

	var back = Button.new()
	back.set("text", "Back")
	back.set("custom_minimum_size", Vector2(260, 42))
	back.connect("pressed", self, "_on_back")
	vbox.add_child(back)

func _on_fullscreen_toggled(pressed):
	OS.set_window_fullscreen(pressed)

func _on_vsync_toggled(pressed):
	OS.set_use_vsync(pressed)

func _on_volume_changed(value):
	_apply_volume(value)

func _apply_volume(v):
	if v <= 0.01:
		AudioServer.set_bus_mute(0, true)
	else:
		AudioServer.set_bus_mute(0, false)
		var db = 20.0 * (log(v) / log(10.0))
		AudioServer.set_bus_volume_db(0, db)

func _on_back():
	var sys = _systems()
	if sys != null:
		sys.back_from_settings()
