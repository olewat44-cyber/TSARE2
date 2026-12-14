# TrainPhysics.gd
#
# Vehicle motion integrator (extends Spatial).
#
# Model (deliberately simple, low-end friendly):
#   - Throttle notches 0..8 set engine power fraction.
#   - Reverser (-1 reverse / 0 neutral / +1 forward) sets travel sense.
#   - Tractive effort accelerates the vehicle up to config.max_speed_ms.
#   - Quadratic aero drag + constant rolling resistance oppose motion.
#   - Brake pipe 0..1 applies service braking; emergency applies
#     maximum braking force.
#
# If a Track is assigned the vehicle follows it (distance_along s);
# otherwise it moves freely along its local -Z forward axis.
#
# NOTE: Godot 3.5 — extends Spatial (not Node3D), no := operator.

extends Spatial

const MAX_NOTCH = 8

signal speed_changed(speed_kmh)

# Configuration resource (TrainConfig). Created on demand if unset.
var config = null

# Motion state
var velocity = 0.0            # m/s, signed along travel direction
var throttle_notch = 0        # 0..8
var reverser = 0              # -1, 0, +1
var brake_applied = 0.0       # 0..1 (service brake)
var emergency = false

# Track following
var track = null
var distance_along = 0.0
var free_move = true

var _last_emitted_kmh = -1.0

func _ready():
	if config == null:
		var cfg_script = load("res://scripts/train_physics/TrainConfig.gd")
		if cfg_script != null:
			config = cfg_script.new()

# ---- Configuration ----

func set_config(c):
	config = c

func get_config():
	if config == null:
		var cfg_script = load("res://scripts/train_physics/TrainConfig.gd")
		if cfg_script != null:
			config = cfg_script.new()
	return config

# ---- Controls ----

func set_track(t):
	track = t
	free_move = (t == null)
	if track != null and track.has_method("get_start_distance"):
		distance_along = track.get_start_distance()

func set_throttle(notch):
	throttle_notch = int(clamp(notch, 0, MAX_NOTCH))

func throttle_up():
	set_throttle(throttle_notch + 1)

func throttle_down():
	set_throttle(throttle_notch - 1)

func set_reverser(r):
	reverser = int(clamp(r, -1, 1))

func reverser_forward():
	set_reverser(1)

func reverser_reverse():
	set_reverser(-1)

func reverser_neutral():
	set_reverser(0)

func set_brake(p):
	brake_applied = clamp(p, 0.0, 1.0)
	if brake_applied <= 0.0:
		emergency = false

func apply_emergency_brake():
	emergency = true
	brake_applied = 1.0

func release_brakes():
	brake_applied = 0.0
	emergency = false

func is_emergency():
	return emergency

# ---- Queries ----

func get_speed_ms():
	return velocity

func get_speed_kmh():
	return abs(velocity) * 3.6

func is_moving():
	return abs(velocity) > 0.01

func get_travel_sign():
	# +1 moving forward sense, -1 reverse sense, 0 stationary sense
	if velocity > 0.01:
		return 1
	if velocity < -0.01:
		return -1
	return 0

# ---- Integration ----

func _physics_process(delta):
	step_physics(delta)

func step_physics(delta):
	if delta <= 0.0:
		return
	var cfg = get_config()
	if cfg == null:
		return

	# --- Engine force ---
	var power_frac = float(throttle_notch) / float(MAX_NOTCH)
	var engine_force = 0.0
	if reverser != 0 and power_frac > 0.0:
		# Tractive effort, power-limited at speed (P = F * v).
		var cap_force = cfg.max_tractive_effort_n * power_frac
		var speed_abs = abs(velocity)
		if speed_abs > 0.5 and cfg.engine_power_kw > 0.0:
			# Allow full effort at low speed, taper with power above.
			var power_watts = cfg.engine_power_kw * 1000.0 * power_frac
			var power_force = power_watts / speed_abs
			if power_force < cap_force:
				cap_force = power_force
		engine_force = cap_force * float(reverser)
		# Do not let the engine drive past max speed in its sense.
		if reverser > 0 and velocity > cfg.max_speed_ms:
			engine_force = 0.0
		elif reverser < 0 and velocity < -cfg.max_speed_ms:
			engine_force = 0.0

	# --- Resistances ---
	var rolling = 0.0
	if abs(velocity) > 0.001:
		rolling = -cfg.rolling_resistance_n * sign(velocity)
	var drag = -cfg.drag_coefficient * velocity * abs(velocity) * cfg.mass_kg

	# --- Braking ---
	var brake_force = 0.0
	if emergency:
		brake_force = -cfg.emergency_brake_force_n * sign(velocity)
	else:
		brake_force = -cfg.max_brake_force_n * brake_applied * sign(velocity)

	var total_force = engine_force + rolling + drag + brake_force
	var accel = total_force / cfg.mass_kg
	velocity += accel * delta

	# Static friction: settle to rest when forces are too weak to move.
	if abs(velocity) < 0.02 and power_frac <= 0.0:
		velocity = 0.0
	# Never reverse from braking alone (brakes only oppose motion).
	if engine_force == 0.0 and brake_applied > 0.0:
		if abs(velocity) < 0.05:
			velocity = 0.0

	# --- Position update ---
	if track != null and track.has_method("get_point_at"):
		distance_along += velocity * delta
		# Clamp within the track (end stops act as buffers).
		var tlen = 0.0
		if track.has_method("get_length"):
			tlen = track.get_length()
		if distance_along < 0.0:
			distance_along = 0.0
			if velocity < 0.0:
				velocity = 0.0
		elif tlen > 0.0 and distance_along > tlen:
			distance_along = tlen
			if velocity > 0.0:
				velocity = 0.0
		var pos = track.get_point_at(distance_along)
		if pos != null:
			global_transform.origin = pos
		if track.has_method("get_direction_at"):
			var dir = track.get_direction_at(distance_along)
			if dir != null and dir.length() > 0.001:
				var target = global_transform.origin + dir
				# Godot 3.5 Transform.looking_at takes (target, up).
				global_transform = global_transform.looking_at(target, Vector3.UP)
	else:
		# Free movement along local -Z.
		var fwd = -global_transform.basis.z
		global_transform.origin += fwd * (velocity * delta)

	# --- Emit speed (throttled) ---
	var kmh = get_speed_kmh()
	if abs(kmh - _last_emitted_kmh) >= 0.1:
		_last_emitted_kmh = kmh
		emit_signal("speed_changed", kmh)

func reset_motion():
	velocity = 0.0
	throttle_notch = 0
	reverser = 0
	brake_applied = 0.0
	emergency = false
	distance_along = 0.0
