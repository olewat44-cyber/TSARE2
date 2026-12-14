# Junction.gd
#
# A track junction / switch (points). Connects several tracks and has
# an active route index selecting which outgoing track is lined.
# Head-ends meet near the junction position.

extends Spatial

var junction_id = ""
var connected_tracks = []   # Array of Track nodes
var switch_index = 0        # index into connected_tracks[1..] (outgoing)

func setup(id):
	junction_id = id

func connect_track(track):
	if track != null and not connected_tracks.has(track):
		connected_tracks.append(track)

func get_connected_tracks():
	return connected_tracks

func set_route(index):
	if connected_tracks.size() > 0:
		switch_index = int(clamp(index, 0, connected_tracks.size() - 1))

func get_route_index():
	return switch_index

func get_active_track():
	if switch_index >= 0 and switch_index < connected_tracks.size():
		return connected_tracks[switch_index]
	if connected_tracks.size() > 0:
		return connected_tracks[0]
	return null

func toggle_route():
	if connected_tracks.size() > 1:
		switch_index = (switch_index + 1) % connected_tracks.size()
