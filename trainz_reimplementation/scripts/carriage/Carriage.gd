# Carriage.gd
#
# A passive passenger/freight vehicle (extends Spatial, Godot 3.5).
# Has no engine: it is placed along the track by Gameplay relative to
# the lead locomotive. It still carries a TrainPhysics node ("Physics")
# for configuration/mass/brake-state queries used by TrainConsist,
# but it does not self-propel.
#
# The visible mesh is a simple procedural placeholder (CylinderMesh).

extends Spatial

var physics = null

func _ready():
	_ensure_physics()
	_build_mesh()

func _ensure_physics():
	physics = get_node_or_null("Physics")
	if physics == null:
		var phys_script = load("res://scripts/train_physics/TrainPhysics.gd")
		if phys_script != null:
			physics = phys_script.new()
			physics.name = "Physics"
			add_child(physics)

func _make_material(color):
	var mat = SpatialMaterial.new()
	mat.set("albedo_color", color)
	return mat

func _box_like(radius, height):
	# A 4-sided cylinder reads as a box-ish body without BoxMesh.
	var mesh = CylinderMesh.new()
	mesh.set("top_radius", radius)
	mesh.set("bottom_radius", radius)
	mesh.set("height", height)
	mesh.set("radial_segments", 4)
	return mesh

func _build_mesh():
	var body_mat = _make_material(Color(0.35, 0.12, 0.12))  # maroon coach
	var roof_mat = _make_material(Color(0.25, 0.25, 0.27))
	var dark = _make_material(Color(0.08, 0.08, 0.09))

	# Coach body.
	var body = MeshInstance.new()
	body.set("mesh", _box_like(1.6, 11.0))
	body.set("material_override", body_mat)
	body.set("translation", Vector3(0, 2.0, 0))
	body.set("rotation_degrees", Vector3(90, 45, 0))
	add_child(body)

	# Roof.
	var roof = MeshInstance.new()
	roof.set("mesh", _box_like(1.35, 11.2))
	roof.set("material_override", roof_mat)
	roof.set("translation", Vector3(0, 3.35, 0))
	roof.set("rotation_degrees", Vector3(90, 45, 0))
	add_child(roof)

	# Underframe.
	var frame = MeshInstance.new()
	frame.set("mesh", _box_like(1.3, 10.0))
	frame.set("material_override", dark)
	frame.set("translation", Vector3(0, 0.9, 0))
	frame.set("rotation_degrees", Vector3(90, 45, 0))
	add_child(frame)

func get_physics():
	_ensure_physics()
	return physics

func set_config(c):
	_ensure_physics()
	if physics != null:
		physics.set_config(c)

func get_config():
	_ensure_physics()
	if physics != null:
		return physics.get_config()
	return null

# Cars accept brakes (broadcast by the consist) but ignore throttle.
func set_brake(p):
	_ensure_physics()
	if physics != null:
		physics.set_brake(p)

func release_brakes():
	_ensure_physics()
	if physics != null:
		physics.release_brakes()
