# Gameplay.gd
#
# Builds and runs the demo route: a straight main line with a station
# and a signal, a locomotive + two carriages, chase/cab/etc cameras,
# an optional AI driver, and a simple HUD. Manual driving is via the
# input actions defined in Main.gd (W/S throttle, A/D reverser,
# arrows brakes, H horn, B bell, L headlight, C camera, T AI driver).
#
# Godot 3.5: extends Node, Spatial/Camera/SpotLight naming, no :=.

extends Node

const TRACK_START = Vector3(0, 0, 40)
const TRACK_END = Vector3(0, 0, -600)
const LOCO_START_DIST = 60.0
const STATION_DIST = 400.0
const SIGNAL_DIST = 30.0
const CAR_SPACING = 13.5

var systems = null
var railway_manager = null
var track = null
var station = null
var signal_node = null

var locomotive = null
var carriages = []
var consist = null

var camera_manager = null
var ai_driver = null

var speed_label = null
var throttle_label = null
var reverser_label = null
var brake_label = null
var camera_label = null
var mode_label = null

func _ready():
	systems = get_node("/root/Systems")
	_ensure_actions()
	_build_environment()
	_build_route()
	_build_train()
	_build_camera()
	_build_ai()
	_build_hud()

	if systems != null:
		systems.set_active_consist(consist)

# Defensive: ensure the actions Gameplay polls exist even if this scene
# is run standalone (F6) without Main.gd having run first.
func _ensure_actions():
	var defs = {
		"throttle_up": KEY_W,
		"throttle_down": KEY_S,
		"reverser_forward": KEY_D,
		"reverser_reverse": KEY_A,
		"reverser_neutral": KEY_SPACE,
		"brake_apply": KEY_DOWN,
		"brake_release": KEY_UP,
		"emergency_brake": KEY_BACKSPACE,
		"horn": KEY_H,
		"bell": KEY_B,
		"headlight": KEY_L,
		"camera_switch": KEY_C,
		"ai_toggle": KEY_T,
	}
	for action_name in defs.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
			var ev = InputEventKey.new()
			ev.set("key_code", defs[action_name])
			ev.set("pressed", true)
			InputMap.action_add_event(action_name, ev)

# ---- World building ----

func _build_environment():
	# World environment: blue sky colour + colour ambient (low-end safe).
	var we = WorldEnvironment.new()
	we.name = "WorldEnv"
	var env = Environment.new()
	env.set("background_mode", Environment.BG_COLOR)
	env.set("background_color", Color(0.35, 0.55, 0.85))
	env.set("ambient_light_source", Environment.AMBIENT_SOURCE_COLOR)
	env.set("ambient_light_color", Color(0.6, 0.65, 0.75))
	env.set("ambient_light_energy", 0.7)
	we.set("environment", env)
	add_child(we)

	# Sun (no shadows for performance on low-end devices).
	var sun = DirectionalLight.new()
	sun.name = "Sun"
	sun.set("rotation_degrees", Vector3(-50, -35, 0))
	sun.set("light_energy", 1.1)
	sun.set("shadow_enabled", false)
	add_child(sun)

	# Ground plane.
	var ground = MeshInstance.new()
	ground.name = "Ground"
	var pm = PlaneMesh.new()
	pm.set("size", Vector2(900, 900))
	ground.set("mesh", pm)
	var gmat = SpatialMaterial.new()
	gmat.set("albedo_color", Color(0.25, 0.4, 0.18))
	ground.set("material_override", gmat)
	ground.set("translation", Vector3(0, -0.05, -280))
	add_child(ground)

func _make_track():
	var script = load("res://scripts/railway/Track.gd")
	var t = script.new()
	t.name = "MainTrack"
	t.setup("main", TRACK_START, TRACK_END)
	return t

func _make_signal():
	var script = load("res://scripts/signaling/Signal.gd")
	var s = script.new()
	s.name = "Signal1"
	s.setup("sig1")
	return s

func _make_station():
	var script = load("res://scripts/railway/Station.gd")
	var st = script.new()
	st.name = "CentralStation"
	return st

func _build_route():
	# Railway manager (created in code; registered here).
	var rm_script = load("res://scripts/railway/RailwayManager.gd")
	railway_manager = rm_script.new()
	railway_manager.name = "RailwayManager"
	add_child(railway_manager)

	track = _make_track()
	add_child(track)
	railway_manager.register_track(track)

	station = _make_station()
	station.setup("central", "Central", track, STATION_DIST)
	add_child(station)
	railway_manager.register_station(station)

	signal_node = _make_signal()
	var sig_pos = track.get_point_at(SIGNAL_DIST) + Vector3(3.2, 0, 0)
	signal_node.set("translation", sig_pos)
	add_child(signal_node)
	railway_manager.register_signal(signal_node)
	signal_node.set_aspect(2)  # CLEAR

	# A lineside hut at the station for visual interest.
	_add_station_building(track.get_point_at(STATION_DIST) + Vector3(-6, 0, 0))

func _add_station_building(pos):
	var mat = SpatialMaterial.new()
	mat.set("albedo_color", Color(0.55, 0.45, 0.35))
	var b = MeshInstance.new()
	var cm = CylinderMesh.new()
	cm.set("top_radius", 3.2)
	cm.set("bottom_radius", 3.2)
	cm.set("height", 5.0)
	cm.set("radial_segments", 4)
	b.set("mesh", cm)
	b.set("material_override", mat)
	b.set("translation", pos + Vector3(0, 2.5, 0))
	b.set("rotation_degrees", Vector3(0, 45, 0))
	add_child(b)

func _build_train():
	# Locomotive.
	var loco_script = load("res://scripts/locomotive/Locomotive.gd")
	locomotive = loco_script.new()
	locomotive.name = "Locomotive"
	add_child(locomotive)
	locomotive.set_track(track)
	# Start a little way in so the carriages have track behind them.
	var phys = locomotive.get_physics()
	if phys != null:
		phys.distance_along = LOCO_START_DIST
	locomotive.set("global_transform", Transform(
		Basis.looking_at(track.get_direction_at(LOCO_START_DIST), Vector3.UP),
		track.get_point_at(LOCO_START_DIST)))
	locomotive.reverser_forward()

	# Carriages (passive; placed along the track each frame).
	carriages = []
	var car_script = load("res://scripts/carriage/Carriage.gd")
	for i in range(2):
		var car = car_script.new()
		car.name = "Carriage" + str(i + 1)
		add_child(car)
		carriages.append(car)
	_place_carriages()

	# Consist.
	var consist_script = load("res://scripts/train_physics/TrainConsist.gd")
	consist = consist_script.new()
	consist.name = "Consist"
	add_child(consist)
	consist.add_vehicle(locomotive, true)
	for car in carriages:
		consist.add_vehicle(car, false)

func _build_camera():
	var cam_script = load("res://scripts/camera/CameraManager.gd")
	camera_manager = cam_script.new()
	camera_manager.name = "CameraManager"
	add_child(camera_manager)
	camera_manager.set_target(locomotive)
	camera_manager.set_mode(camera_manager.MODE_CHASE)

func _build_ai():
	var ai_script = load("res://scripts/systems/AIDriver.gd")
	ai_driver = ai_script.new()
	ai_driver.name = "AIDriver"
	add_child(ai_driver)
	ai_driver.set_consist(consist)
	ai_driver.set_target_speed_kmh(55.0)
	# Manual driving by default; press T to hand over to the AI.

func _make_label(parent, text, pos, _size_px):
	# NOTE: Godot 3.5 Labels use the default theme font; per-label font
	# sizing via code needs a DynamicFont resource, so _size_px is kept
	# for API compatibility but not applied (avoids Godot 4-only APIs).
	var label = Label.new()
	label.set("text", text)
	label.set("position", pos)
	parent.add_child(label)
	return label

func _build_hud():
	var layer = CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)

	speed_label = _make_label(layer, "Speed: 0 km/h", Vector2(16, 12), 22)
	throttle_label = _make_label(layer, "Throttle: 0", Vector2(16, 42), 18)
	reverser_label = _make_label(layer, "Reverser: F", Vector2(16, 66), 18)
	brake_label = _make_label(layer, "Brake: 0%", Vector2(16, 90), 18)
	camera_label = _make_label(layer, "Camera: Chase (C)", Vector2(16, 114), 18)
	mode_label = _make_label(layer, "Manual (T = AI driver)", Vector2(16, 138), 18)

	var help = _make_label(layer,
		"W/S throttle  A/D/Space reverser  Up/Down brake  Bksp emergency\nH horn  B bell  L headlight  C camera  Esc pause",
		Vector2(16, 600), 14)
	help.set("modulate", Color(1, 1, 1, 0.75))

# ---- Per-frame ----

func _physics_process(delta):
	_handle_input(delta)
	_place_carriages()

func _process(_delta):
	_refresh_hud()

func _handle_input(delta):
	if systems != null and not systems.is_playing():
		return
	if consist == null or locomotive == null:
		return

	# Camera + AI toggles work in both manual and AI modes.
	if Input.is_action_just_pressed("camera_switch"):
		camera_manager.switch_camera()
	if Input.is_action_just_pressed("ai_toggle"):
		if ai_driver.is_engaged():
			ai_driver.disengage()
		else:
			ai_driver.set_target_station(station)
			ai_driver.engage()
		return

	# Manual driving (skipped while the AI is engaged).
	if ai_driver != null and ai_driver.is_engaged():
		return

	if Input.is_action_just_pressed("throttle_up"):
		consist.throttle_up()
	if Input.is_action_just_pressed("throttle_down"):
		consist.throttle_down()
	if Input.is_action_just_pressed("reverser_forward"):
		consist.set_reverser(1)
	if Input.is_action_just_pressed("reverser_reverse"):
		consist.set_reverser(-1)
	if Input.is_action_just_pressed("reverser_neutral"):
		consist.set_reverser(0)

	# Ramp service brake while held.
	var brake = locomotive.get_brake_applied()
	if Input.is_action_pressed("brake_apply"):
		brake = clamp(brake + delta * 0.6, 0.0, 1.0)
		consist.set_brake(brake)
	elif Input.is_action_pressed("brake_release"):
		brake = clamp(brake - delta * 0.8, 0.0, 1.0)
		consist.set_brake(brake)

	if Input.is_action_just_pressed("emergency_brake"):
		consist.apply_emergency_brake()
	if Input.is_action_just_pressed("horn"):
		locomotive.sound_horn()
	if Input.is_action_just_pressed("bell"):
		locomotive.ring_bell()
	if Input.is_action_just_pressed("headlight"):
		locomotive.toggle_headlight()

func _place_carriages():
	if track == null or locomotive == null:
		return
	var phys = locomotive.get_physics()
	if phys == null:
		return
	var lead_dist = phys.distance_along
	for i in range(carriages.size()):
		var car = carriages[i]
		var dist = lead_dist - CAR_SPACING * float(i + 1)
		var pos = track.get_point_at(dist)
		var dirn = track.get_direction_at(dist)
		car.set("global_transform", Transform(
			Basis.looking_at(dirn, Vector3.UP), pos))

func _refresh_hud():
	if locomotive == null or consist == null:
		return
	speed_label.set("text", "Speed: %d km/h" % int(round(consist.get_speed_kmh())))
	throttle_label.set("text", "Throttle: %d / 8" % locomotive.get_throttle_notch())
	var rev = locomotive.get_reverser()
	var rev_txt = "N"
	if rev > 0:
		rev_txt = "F"
	elif rev < 0:
		rev_txt = "R"
	reverser_label.set("text", "Reverser: " + rev_txt)
	brake_label.set("text", "Brake: %d%%" % int(round(locomotive.get_brake_applied() * 100.0)))
	camera_label.set("text", "Camera: " + camera_manager.get_mode_name() + " (C)")
	if ai_driver != null and ai_driver.is_engaged():
		mode_label.set("text", "AI DRIVER (T = manual)")
	else:
		mode_label.set("text", "Manual (T = AI driver)")
