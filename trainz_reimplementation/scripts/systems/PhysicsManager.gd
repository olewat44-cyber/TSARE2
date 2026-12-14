# PhysicsManager.gd
#
# Lightweight physics coordinator (autoload "PhysicsManager").
# Tracks registered physics bodies (trains, vehicles) and applies a
# shared fixed-step update. Kept deliberately simple for low-end
# hardware: bodies integrate their own motion in _physics_process and
# register here only for lookup / stepping coordination.

extends Node

# Registered bodies: Array of nodes exposing step_physics(delta)
var bodies = []

# Global physics tuning
var gravity = 9.8
var fixed_delta = 1.0 / 60.0

func _ready():
	set_physics_process(true)

func register_body(body):
	if body != null and not bodies.has(body):
		bodies.append(body)

func unregister_body(body):
	var idx = bodies.find(body)
	if idx >= 0:
		bodies.remove(idx)

func get_bodies():
	return bodies

func clear_bodies():
	bodies.clear()

func _physics_process(delta):
	# Bodies that implement step_physics() are driven here so Gameplay
	# (and tests) can step physics deterministically.
	for body in bodies:
		if is_instance_valid(body) and body.has_method("step_physics"):
			body.step_physics(delta)
