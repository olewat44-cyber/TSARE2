# RailwayManager.gd
#
# Registry for railway infrastructure (tracks, junctions, stations,
# signals) and track reservation bookkeeping. Gameplay creates the
# infrastructure and registers it here.
#
# Signal aspect constants mirror Signal.gd (ASPECT_STOP=0,
# ASPECT_CAUTION=1, ASPECT_CLEAR=2); this project avoids class_name
# globals for Godot 3.5 parse robustness.

extends Node

const ASPECT_STOP = 0
const ASPECT_CAUTION = 1
const ASPECT_CLEAR = 2

var tracks = []
var junctions = []
var stations = []
var signals_list = []

# ---- Registration ----

func register_track(track):
	if track != null and not tracks.has(track):
		tracks.append(track)

func register_junction(junction):
	if junction != null and not junctions.has(junction):
		junctions.append(junction)

func register_station(station):
	if station != null and not stations.has(station):
		stations.append(station)

func register_signal(sig):
	if sig != null and not signals_list.has(sig):
		signals_list.append(sig)

func unregister_track(track):
	var idx = tracks.find(track)
	if idx >= 0:
		tracks.remove(idx)

func clear_all():
	tracks.clear()
	junctions.clear()
	stations.clear()
	signals_list.clear()

# ---- Queries ----

func get_tracks():
	return tracks

func get_junctions():
	return junctions

func get_stations():
	return stations

func get_signals():
	return signals_list

func get_track_count():
	return tracks.size()

func get_station_count():
	return stations.size()

func find_track_by_id(track_id):
	for t in tracks:
		if t.track_id == track_id:
			return t
	return null

func find_station_by_id(station_id):
	for s in stations:
		if s.station_id == station_id:
			return s
	return null

func find_signal_by_id(signal_id):
	for s in signals_list:
		if s.signal_id == signal_id:
			return s
	return null

func get_station_by_name(station_name):
	for s in stations:
		if s.station_name == station_name:
			return s
	return null

func get_nearest_station(from_pos):
	var best = null
	var best_dist = -1.0
	for s in stations:
		var p = s.get_stop_position()
		var d = from_pos.distance_to(p)
		if best == null or d < best_dist:
			best = s
			best_dist = d
	return best

# ---- Reservation ----

func reserve_track(track, vehicle):
	if track != null and track.has_method("reserve"):
		return track.reserve(vehicle)
	return false

func release_track(track, vehicle):
	if track != null and track.has_method("release"):
		track.release(vehicle)

func release_all_for(vehicle):
	for t in tracks:
		if t.has_method("is_reserved_by") and t.is_reserved_by(vehicle):
			t.release(vehicle)

func total_track_length():
	var total = 0.0
	for t in tracks:
		if t.has_method("get_length"):
			total += t.get_length()
	return total
