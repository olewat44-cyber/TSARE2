# Signal.gd
#
# A lineside colour-light signal (extends Spatial, Godot 3.5).
# Aspects: STOP (red), CAUTION (yellow), CLEAR (green).
# The aspect constants are also mirrored by RailwayManager/Gameplay
# (this project avoids class_name globals for parse robustness).

extends Spatial

const ASPECT_STOP = 0
const ASPECT_CAUTION = 1
const ASPECT_CLEAR = 2

signal aspect_changed(aspect)

var aspect = ASPECT_STOP
var signal_id = ""

var _lamp = null
var _mat_red = null
var _mat_yellow = null
var _mat_green = null

func _ready():
	_build()

func _make_material(color):
	var mat = SpatialMaterial.new()
	mat.set("albedo_color", color)
	return mat

func _cylinder(radius, height, segments):
	var mesh = CylinderMesh.new()
	mesh.set("top_radius", radius)
	mesh.set("bottom_radius", radius)
	mesh.set("height", height)
	mesh.set("radial_segments", segments)
	return mesh

func _build():
	_mat_red = _make_material(Color(0.8, 0.05, 0.05))
	_mat_yellow = _make_material(Color(0.9, 0.7, 0.05))
	_mat_green = _make_material(Color(0.05, 0.8, 0.1))
	var post_mat = _make_material(Color(0.1, 0.1, 0.11))

	# Post.
	var post = MeshInstance.new()
	post.set("mesh", _cylinder(0.09, 3.4, 10))
	post.set("material_override", post_mat)
	post.set("translation", Vector3(0, 1.7, 0))
	add_child(post)

	# Head box.
	var head = MeshInstance.new()
	head.set("mesh", _cylinder(0.42, 1.0, 4))
	head.set("material_override", post_mat)
	head.set("translation", Vector3(0, 3.3, 0))
	head.set("rotation_degrees", Vector3(0, 45, 0))
	add_child(head)

	# Lamp (front).
	_lamp = MeshInstance.new()
	_lamp.set("mesh", _cylinder(0.26, 0.25, 16))
	_lamp.set("translation", Vector3(0, 3.3, 0.45))
	_lamp.set("rotation_degrees", Vector3(90, 0, 0))
	add_child(_lamp)

	_apply_aspect_visual()

func setup(id):
	signal_id = id

func set_aspect(new_aspect):
	var clamped = int(clamp(new_aspect, ASPECT_STOP, ASPECT_CLEAR))
	if clamped == aspect:
		return
	aspect = clamped
	_apply_aspect_visual()
	emit_signal("aspect_changed", aspect)

func get_aspect():
	return aspect

func is_clear():
	return aspect == ASPECT_CLEAR

func is_stop():
	return aspect == ASPECT_STOP

func _apply_aspect_visual():
	if _lamp == null:
		return
	if aspect == ASPECT_CLEAR:
		_lamp.set("material_override", _mat_green)
	elif aspect == ASPECT_CAUTION:
		_lamp.set("material_override", _mat_yellow)
	else:
		_lamp.set("material_override", _mat_red)
