# TrainConsist.gd
#
# A coupled rake of vehicles (locomotives + cars).
# Broadcasts driving controls to every locomotive in the consist and
# aggregates mass / speed queries. Vehicles are attached in file order;
# vehicles[0] is treated as the lead vehicle for speed reporting.
#
# Vehicles are expected to expose the TrainPhysics control API
# (set_throttle / set_reverser / set_brake / get_speed_kmh and a
# `physics` node or the methods directly).

extends Node

var vehicles = []
var locomotives = []

func _physics_of(vehicle):
	# Prefer a child "Physics" node; fall back to the vehicle itself.
	if vehicle == null:
		return null
	var phys = vehicle.get_node_or_null("Physics")
	if phys != null:
		return phys
	if vehicle.has_method("set_throttle"):
		return vehicle
	return null

func add_vehicle(vehicle, is_locomotive):
	if vehicle == null:
		return
	if not vehicles.has(vehicle):
		vehicles.append(vehicle)
	if is_locomotive and not locomotives.has(vehicle):
		locomotives.append(vehicle)

func remove_vehicle(vehicle):
	var idx = vehicles.find(vehicle)
	if idx >= 0:
		vehicles.remove(idx)
	var lidx = locomotives.find(vehicle)
	if lidx >= 0:
		locomotives.remove(lidx)

func clear():
	vehicles.clear()
	locomotives.clear()

func get_vehicles():
	return vehicles

func get_locomotives():
	return locomotives

func vehicle_count():
	return vehicles.size()

func get_lead_vehicle():
	if vehicles.size() > 0:
		return vehicles[0]
	return null

func get_lead_locomotive():
	if locomotives.size() > 0:
		return locomotives[0]
	return null

func get_total_mass_kg():
	var total = 0.0
	for v in vehicles:
		var phys = _physics_of(v)
		if phys != null and phys.has_method("get_config"):
			var cfg = phys.get_config()
			if cfg != null:
				total += cfg.mass_kg
	return total

func get_speed_kmh():
	var lead = get_lead_vehicle()
	if lead != null:
		var phys = _physics_of(lead)
		if phys != null and phys.has_method("get_speed_kmh"):
			return phys.get_speed_kmh()
	return 0.0

func get_speed_ms():
	var lead = get_lead_vehicle()
	if lead != null:
		var phys = _physics_of(lead)
		if phys != null and phys.has_method("get_speed_ms"):
			return phys.get_speed_ms()
	return 0.0

func is_moving():
	return abs(get_speed_ms()) > 0.01

# ---- Broadcast controls ----

func set_throttle(notch):
	for loco in locomotives:
		var phys = _physics_of(loco)
		if phys != null and phys.has_method("set_throttle"):
			phys.set_throttle(notch)

func throttle_up():
	for loco in locomotives:
		var phys = _physics_of(loco)
		if phys != null and phys.has_method("throttle_up"):
			phys.throttle_up()

func throttle_down():
	for loco in locomotives:
		var phys = _physics_of(loco)
		if phys != null and phys.has_method("throttle_down"):
			phys.throttle_down()

func set_reverser(r):
	for loco in locomotives:
		var phys = _physics_of(loco)
		if phys != null and phys.has_method("set_reverser"):
			phys.set_reverser(r)

func set_brake(p):
	for v in vehicles:
		var phys = _physics_of(v)
		if phys != null and phys.has_method("set_brake"):
			phys.set_brake(p)

func apply_emergency_brake():
	for v in vehicles:
		var phys = _physics_of(v)
		if phys != null and phys.has_method("apply_emergency_brake"):
			phys.apply_emergency_brake()

func release_brakes():
	for v in vehicles:
		var phys = _physics_of(v)
		if phys != null and phys.has_method("release_brakes"):
			phys.release_brakes()
