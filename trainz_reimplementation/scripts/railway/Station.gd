# Station.gd
#
# A station stop associated with a track and a stopping distance
# (distance along that track where trains should stop).

extends Spatial

var station_id = ""
var station_name = "Station"
var track = null
var stop_distance = 0.0      # distance along `track`
var dwell_time = 10.0        # seconds scheduled at this stop

func setup(id, sname, track_node, dist):
	station_id = id
	station_name = sname
	track = track_node
	stop_distance = dist

func get_track():
	return track

func get_stop_distance():
	return stop_distance

func get_stop_position():
	if track != null and track.has_method("get_point_at"):
		return track.get_point_at(stop_distance)
	return global_transform.origin

func set_name(sname):
	station_name = sname
