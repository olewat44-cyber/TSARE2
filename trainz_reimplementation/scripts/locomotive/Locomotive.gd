# Locomotive.gd
#
# A drivable locomotive (extends Spatial, Godot 3.5).
# Owns a child TrainPhysics node ("Physics") that integrates motion,
# forwards driving controls to it, and provides horn / bell / headlight.
# The visible mesh is a simple procedural placeholder built from
# CylinderMesh primitives (BoxMesh is avoided for headless robustness).
#
# NOTE: Godot 3.5 uses Spatial / MeshInstance / SpotLight (not the
# Godot 4 *3D suffixes), and mesh properties are set via .set().

extends Spatial

signal horn_pressed
signal bell_rung
signal headlight_toggled(on)

var physics = null

var horn_on = false
var bell_on = false
var headlight_on = false
var headlight_node = null

func _ready():
	_ensure_physics()
	_build_mesh()
	_build_lights()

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

func _cylinder(radius, height, segments):
	var mesh = CylinderMesh.new()
	mesh.set("top_radius", radius)
	mesh.set("bottom_radius", radius)
	mesh.set("height", height)
	mesh.set("radial_segments", segments)
	return mesh

func _add_part(mesh, material, pos, rot_deg):
	var mi = MeshInstance.new()
	mi.set("mesh", mesh)
	if material != null:
		mi.set("material_override", material)
	mi.set("translation", pos)
	mi.set("rotation_degrees", rot_deg)
	add_child(mi)
	return mi

func _build_mesh():
	var green = _make_material(Color(0.05, 0.25, 0.12))
	var black = _make_material(Color(0.05, 0.05, 0.06))
	var grey = _make_material(Color(0.35, 0.35, 0.38))

	# Front faces -Z (Godot look_at convention used by TrainPhysics track
	# following): smokebox/chimney at -Z, cab at the rear (+Z).
	# Boiler: long cylinder lying along Z (rotate X 90deg).
	_add_part(_cylinder(1.15, 9.0, 20), green, Vector3(0, 2.0, -1.0), Vector3(90, 0, 0))
	# Smokebox front (-Z).
	_add_part(_cylinder(1.2, 1.2, 20), black, Vector3(0, 2.0, -5.6), Vector3(90, 0, 0))
	# Chimney near the front.
	_add_part(_cylinder(0.35, 1.6, 12), black, Vector3(0, 3.6, -4.6), Vector3.ZERO)
	# Cab at the rear (+Z).
	_add_part(_cylinder(1.5, 3.2, 4), green, Vector3(0, 2.2, 3.6), Vector3(0, 45, 0))
	# Running board / chassis.
	_add_part(_cylinder(1.45, 12.0, 4), grey, Vector3(0, 0.85, 0), Vector3(90, 0, 45))

func _build_lights():
	headlight_node = SpotLight.new()
	headlight_node.set("name", "Headlight")
	headlight_node.set("translation", Vector3(0, 2.4, -6.4))
	# SpotLight shines along -Z; the locomotive front is -Z, so no turn.
	headlight_node.set("rotation_degrees", Vector3.ZERO)
	headlight_node.set("spot_range", 60.0)
	headlight_node.set("spot_angle", 25.0)
	headlight_node.set("light_energy", 2.0)
	headlight_node.set("visible", false)
	add_child(headlight_node)

# ---- Physics forwarding ----

func get_physics():
	_ensure_physics()
	return physics

func set_track(t):
	_ensure_physics()
	if physics != null:
		physics.set_track(t)

func set_config(c):
	_ensure_physics()
	if physics != null:
		physics.set_config(c)

func get_config():
	_ensure_physics()
	if physics != null:
		return physics.get_config()
	return null

func set_throttle(notch):
	_ensure_physics()
	if physics != null:
		physics.set_throttle(notch)

func throttle_up():
	_ensure_physics()
	if physics != null:
		physics.throttle_up()

func throttle_down():
	_ensure_physics()
	if physics != null:
		physics.throttle_down()

func set_reverser(r):
	_ensure_physics()
	if physics != null:
		physics.set_reverser(r)

func reverser_forward():
	set_reverser(1)

func reverser_reverse():
	set_reverser(-1)

func reverser_neutral():
	set_reverser(0)

func set_brake(p):
	_ensure_physics()
	if physics != null:
		physics.set_brake(p)

func apply_emergency_brake():
	_ensure_physics()
	if physics != null:
		physics.apply_emergency_brake()

func release_brakes():
	_ensure_physics()
	if physics != null:
		physics.release_brakes()

func get_speed_kmh():
	_ensure_physics()
	if physics != null:
		return physics.get_speed_kmh()
	return 0.0

func get_speed_ms():
	_ensure_physics()
	if physics != null:
		return physics.get_speed_ms()
	return 0.0

func get_throttle_notch():
	_ensure_physics()
	if physics != null:
		return physics.throttle_notch
	return 0

func get_reverser():
	_ensure_physics()
	if physics != null:
		return physics.reverser
	return 0

func get_brake_applied():
	_ensure_physics()
	if physics != null:
		return physics.brake_applied
	return 0.0

# ---- Horn / bell / headlight ----

func sound_horn():
	horn_on = not horn_on
	emit_signal("horn_pressed")

func ring_bell():
	bell_on = not bell_on
	emit_signal("bell_rung")

func toggle_headlight():
	headlight_on = not headlight_on
	if headlight_node != null:
		headlight_node.set("visible", headlight_on)
	emit_signal("headlight_toggled", headlight_on)

func is_headlight_on():
	return headlight_on
