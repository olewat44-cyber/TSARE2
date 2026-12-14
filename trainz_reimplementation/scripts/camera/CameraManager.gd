# CameraManager.gd
#
# Camera director (extends Node, Godot 3.5).
# Drives a single Camera node through several modes relative to a
# target (the train):
#   CAB       - first-person at the locomotive cab
#   CHASE     - smooth follow behind the train
#   TRACKSIDE - fixed lineside camera watching the train pass
#   ORBIT     - slow orbit around the train
#   FREE      - manual flight (mouse drag look + WASD-style actions)
#
# Uses ONE Camera whose transform is updated per-frame per mode.
# Spatial/Camera (not the Godot 4 *3D suffixes).

extends Node

const MODE_CAB = 0
const MODE_CHASE = 1
const MODE_TRACKSIDE = 2
const MODE_ORBIT = 3
const MODE_FREE = 4
const MODE_COUNT = 5

const MODE_NAMES = ["Cab", "Chase", "Trackside", "Orbit", "Free"]

var mode = MODE_CHASE
var target = null               # Node3D/Spatial to follow (the train)

var camera = null

# Chase / orbit tuning
var chase_distance = 22.0
var chase_height = 7.0
var orbit_radius = 30.0
var orbit_height = 10.0
var orbit_angle = 0.0
var orbit_speed = 0.08          # rad/s
var follow_smoothing = 6.0

# Trackside fixed point
var trackside_pos = Vector3(12, 3, 20)
var trackside_set = false

# Free-fly state
var free_yaw = 0.0
var free_pitch = 0.0
var free_speed = 25.0
var _dragging = false

func _ready():
	camera = Camera.new()
	camera.name = "GameCamera"
	camera.set("current", true)
	camera.set("far", 4000.0)
	add_child(camera)

func _ensure_camera():
	if camera == null:
		camera = Camera.new()
		camera.name = "GameCamera"
		camera.set("current", true)
		camera.set("far", 4000.0)
		add_child(camera)

func set_target(t):
	target = t

func get_target():
	return target

func get_camera():
	_ensure_camera()
	return camera

func get_mode():
	return mode

func get_mode_name():
	return MODE_NAMES[mode]

func set_mode(m):
	mode = int(clamp(m, 0, MODE_COUNT - 1))
	_ensure_camera()
	if mode == MODE_TRACKSIDE and target != null:
		_trackside_anchor()
	if mode == MODE_FREE and camera != null:
		# Seed free look from the current camera orientation.
		var b = camera.global_transform.basis
		free_yaw = atan2(-b.z.x, -b.z.z)
		free_pitch = asin(clamp(b.z.y, -1.0, 1.0))

func switch_camera():
	set_mode((mode + 1) % MODE_COUNT)

func set_trackside_position(p):
	trackside_pos = p
	trackside_set = true

func _trackside_anchor():
	if target == null:
		return
	# Place the trackside camera beside the train's current position.
	var tp = target.global_transform.origin
	trackside_pos = tp + Vector3(14, 3.5, 10)

func _process(delta):
	_ensure_camera()
	if camera == null:
		return
	if target == null and mode != MODE_FREE:
		return

	match mode:
		MODE_CAB:
			_update_cab()
		MODE_CHASE:
			_update_chase(delta)
		MODE_TRACKSIDE:
			_update_trackside()
		MODE_ORBIT:
			_update_orbit(delta)
		MODE_FREE:
			_update_free(delta)

func _target_pos():
	if target != null:
		return target.global_transform.origin
	return Vector3.ZERO

func _target_forward():
	if target != null:
		return -target.global_transform.basis.z
	return Vector3.FORWARD

func _update_cab():
	var tp = _target_pos()
	var fwd = _target_forward()
	# Sit at cab height near the front of the train, look ahead.
	var eye = tp + fwd * 4.0 + Vector3(0, 3.4, 0)
	camera.global_transform.origin = eye
	camera.look_at(eye + fwd * 20.0, Vector3.UP)

func _update_chase(delta):
	var tp = _target_pos()
	var fwd = _target_forward()
	var desired = tp - fwd * chase_distance + Vector3(0, chase_height, 0)
	var t = clamp(follow_smoothing * delta, 0.0, 1.0)
	camera.global_transform.origin = camera.global_transform.origin.lerp(desired, t)
	camera.look_at(tp + Vector3(0, 1.5, 0), Vector3.UP)

func _update_trackside():
	if not trackside_set:
		_trackside_anchor()
	camera.global_transform.origin = trackside_pos
	var tp = _target_pos()
	if tp.distance_to(trackside_pos) > 0.1:
		camera.look_at(tp + Vector3(0, 1.5, 0), Vector3.UP)

func _update_orbit(delta):
	orbit_angle += orbit_speed * delta
	var tp = _target_pos()
	var off = Vector3(cos(orbit_angle) * orbit_radius, orbit_height,
		sin(orbit_angle) * orbit_radius)
	var desired = tp + off
	var t = clamp(follow_smoothing * delta, 0.0, 1.0)
	camera.global_transform.origin = camera.global_transform.origin.lerp(desired, t)
	camera.look_at(tp + Vector3(0, 1.5, 0), Vector3.UP)

func _update_free(delta):
	var move = Vector3.ZERO
	if InputMap.has_action("move_forward") and Input.is_action_pressed("move_forward"):
		move += -camera.global_transform.basis.z
	if InputMap.has_action("move_backward") and Input.is_action_pressed("move_backward"):
		move += camera.global_transform.basis.z
	if InputMap.has_action("move_left") and Input.is_action_pressed("move_left"):
		move += -camera.global_transform.basis.x
	if InputMap.has_action("move_right") and Input.is_action_pressed("move_right"):
		move += camera.global_transform.basis.x
	if move.length() > 0.001:
		camera.global_transform.origin += move.normalized() * free_speed * delta

	# Apply look
	var basis = Basis(Vector3.UP, free_yaw) * Basis(Vector3.RIGHT, free_pitch)
	camera.global_transform.basis = basis

func _input(event):
	if mode != MODE_FREE:
		return
	if event is InputEventMouseButton:
		if event.button_index == BUTTON_LEFT:
			_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		free_yaw -= event.relative.x * 0.005
		free_pitch = clamp(free_pitch - event.relative.y * 0.005, -1.4, 1.4)
