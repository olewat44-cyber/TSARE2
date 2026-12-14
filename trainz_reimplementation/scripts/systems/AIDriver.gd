# AIDriver.gd
#
# Automatic driver for a consist. Regulates throttle notches and the
# service brake to hold a target speed, and can brake to a stop at a
# station. Call set_consist() then engage(); drive updates run every
# physics frame from the node's own _physics_process.

extends Node

signal arrived_at_station(station)
signal speed_reached

const MAX_NOTCH = 8

var consist = null
var engaged = false
var target_speed_kmh = 0.0
var target_station = null

# Control tuning
var speed_tolerance_kmh = 1.5
var brake_response = 0.35        # brake applied per km/h over target
var service_brake_max = 0.7

var _notch_timer = 0.0
var notch_change_interval = 0.4  # seconds between notch changes

func set_consist(c):
	consist = c

func engage():
	engaged = true

func disengage():
	engaged = false
	if consist != null:
		consist.set_throttle(0)
		consist.release_brakes()

func is_engaged():
	return engaged

func set_target_speed_kmh(v):
	target_speed_kmh = max(0.0, v)
	target_station = null

func set_target_station(station):
	target_station = station

func get_target_speed_kmh():
	return target_speed_kmh

func _physics_process(delta):
	if not engaged or consist == null:
		return
	update_driver(delta)

func update_driver(delta):
	if consist == null:
		return

	var speed_kmh = consist.get_speed_kmh()
	var desired = target_speed_kmh

	# Station approach: cap speed by braking distance to the stop point.
	if target_station != null:
		var dist = _distance_to_station()
		if dist != null:
			# Service-braking profile: allow speed proportional to distance.
			var profile = clamp(dist * 0.25, 0.0, 60.0)
			if profile < desired:
				desired = profile
			if dist < 1.5 and speed_kmh < 1.0:
				consist.set_throttle(0)
				consist.set_brake(1.0)
				emit_signal("arrived_at_station", target_station)
				return

	var diff = desired - speed_kmh

	_notch_timer -= delta
	if diff > speed_tolerance_kmh:
		# Too slow: release brake, notch up.
		consist.release_brakes()
		if _notch_timer <= 0.0:
			consist.throttle_up()
			_notch_timer = notch_change_interval
	elif diff < -speed_tolerance_kmh:
		# Too fast: notch down, then brake proportionally.
		if consist.get_lead_locomotive() != null:
			var lead_phys = _lead_physics()
			if lead_phys != null and lead_phys.throttle_notch > 0 and _notch_timer <= 0.0:
				consist.throttle_down()
				_notch_timer = notch_change_interval
		var over = -diff
		var brake = clamp(over * brake_response, 0.15, service_brake_max)
		consist.set_brake(brake)
	else:
		# On target: ease brake off; hold current notch.
		consist.release_brakes()
		emit_signal("speed_reached")

func _lead_physics():
	var lead = consist.get_lead_locomotive()
	if lead == null:
		lead = consist.get_lead_vehicle()
	if lead == null:
		return null
	var phys = lead.get_node_or_null("Physics")
	if phys != null:
		return phys
	if lead.has_method("get_physics"):
		return lead.get_physics()
	return null

func _distance_to_station():
	# Distance remaining along the lead vehicle's track to the stop point.
	var lead = consist.get_lead_vehicle()
	if lead == null or target_station == null:
		return null
	var phys = _lead_physics()
	if phys == null:
		return null
	var remaining = target_station.get_stop_distance() - phys.distance_along
	# Signed distance: negative if already past the stop point.
	return remaining
