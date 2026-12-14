# Track.gd
#
# A straight track segment between start_pos and end_pos (local space).
# Trains follow it via get_point_at(distance) / get_direction_at(distance),
# which return GLOBAL positions/directions so the segment works wherever
# the Track node is placed. Gameplay places tracks at the origin.
#
# Reservation: a single vehicle may reserve a track at a time.

extends Spatial

var track_id = ""
var start_pos = Vector3.ZERO
var end_pos = Vector3(0, 0, -100)

var reserved_by = null

var _visual_built = false

func _ready():
	build_visual()

func setup(id, start_p, end_p):
	track_id = id
	start_pos = start_p
	end_pos = end_p
	build_visual()

func get_length():
	return start_pos.distance_to(end_pos)

func get_start_distance():
	return 0.0

func get_point_at(distance):
	var len = get_length()
	var t = 0.0
	if len > 0.001:
		t = clamp(distance / len, 0.0, 1.0)
	var local = start_pos.lerp(end_pos, t)
	return global_transform.xform(local)

func get_direction_at(distance):
	var dir = (end_pos - start_pos)
	if dir.length() < 0.001:
		return Vector3.FORWARD
	dir = dir.normalized()
	return global_transform.basis.xform(dir).normalized()

func get_start_point():
	return global_transform.xform(start_pos)

func get_end_point():
	return global_transform.xform(end_pos)

# ---- Reservation ----

func reserve(vehicle):
	if reserved_by == null or reserved_by == vehicle:
		reserved_by = vehicle
		return true
	return false

func release(vehicle):
	if reserved_by == vehicle:
		reserved_by = null

func is_reserved():
	return reserved_by != null

func is_reserved_by(vehicle):
	return reserved_by == vehicle

func clear_reservation():
	reserved_by = null

# ---- Visuals ----

func _make_material(color):
	var mat = SpatialMaterial.new()
	mat.set("albedo_color", color)
	return mat

func build_visual():
	#Rebuild from scratch so setup() can be called repeatedly.
	for child in get_children():
		if child.name.begins_with("TrackVisual"):
			child.queue_free()
	_visual_built = true

	var dir = (end_pos - start_pos)
	var length = dir.length()
	if length < 0.001:
		return
	dir = dir.normalized()

	var holder = Spatial.new()
	holder.name = "TrackVisual"
	add_child(holder)
	# Basis so -Z faces along the track direction; origin at start_pos.
	holder.transform = Transform(Basis.looking_at(dir, Vector3.UP), start_pos)

	var rail_mat = _make_material(Color(0.55, 0.55, 0.58))
	var sleeper_mat = _make_material(Color(0.16, 0.11, 0.07))

	# Rails: two long thin cylinders offset in X, length along Z.
	for side in [-0.75, 0.75]:
		var rail = MeshInstance.new()
		var cm = CylinderMesh.new()
		cm.set("top_radius", 0.06)
		cm.set("bottom_radius", 0.06)
		cm.set("height", length)
		cm.set("radial_segments", 8)
		rail.set("mesh", cm)
		rail.set("material_override", rail_mat)
		rail.set("translation", Vector3(side, 0.18, -length * 0.5))
		rail.set("rotation_degrees", Vector3(90, 0, 0))
		holder.add_child(rail)

	# Sleepers: boxes across the track at intervals.
	var spacing = 0.9
	var count = int(length / spacing)
	for i in range(count + 1):
		var sleeper = MeshInstance.new()
		var sm = CylinderMesh.new()
		sm.set("top_radius", 0.85)
		sm.set("bottom_radius", 0.85)
		sm.set("height", 0.22)
		sm.set("radial_segments", 4)
		sleeper.set("mesh", sm)
		sleeper.set("material_override", sleeper_mat)
		sleeper.set("translation", Vector3(0, 0.05, -float(i) * spacing))
		sleeper.set("rotation_degrees", Vector3(90, 45, 0))
		holder.add_child(sleeper)
