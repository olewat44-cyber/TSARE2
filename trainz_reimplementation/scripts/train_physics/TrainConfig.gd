# TrainConfig.gd
#
# Data resource describing a rail vehicle: mass, power, braking,
# dimensions. Pure data (no behaviour) so locomotive/carriage code can
# share it. Created via load("res://scripts/train_physics/TrainConfig.gd").new().

extends Resource

# Identity
var display_name = "Generic Diesel Locomotive"
var kind = "locomotive"            # locomotive / carriage / wagon
var kuid = ""

# Mass & dimensions
var mass_kg = 80000.0              # 80 tonnes
var vehicle_length = 15.0          # metres
var vehicle_width = 2.9
var vehicle_height = 4.0
var bogie_wheelbase = 2.6
var bogie_count = 2

# Performance
var max_tractive_effort_n = 250000.0   # Newtons at rail
var engine_power_kw = 2200.0
var max_speed_ms = 33.0                # ~119 km/h
var max_throttle_notch = 8

# Braking
var max_brake_force_n = 320000.0       # Newtons at full application
var emergency_brake_force_n = 520000.0

# Resistances (tuned for a plausible feel at low-end physics rates)
var drag_coefficient = 0.0011          # quadratic drag
var rolling_resistance_n = 9000.0      # constant rolling resistance

func setup_default():
	# Reset to the generic diesel defaults (used when no config supplied)
	display_name = "Generic Diesel Locomotive"
	kind = "locomotive"
	kuid = ""
	mass_kg = 80000.0
	vehicle_length = 15.0
	vehicle_width = 2.9
	vehicle_height = 4.0
	bogie_wheelbase = 2.6
	bogie_count = 2
	max_tractive_effort_n = 250000.0
	engine_power_kw = 2200.0
	max_speed_ms = 33.0
	max_throttle_notch = 8
	max_brake_force_n = 320000.0
	emergency_brake_force_n = 520000.0
	drag_coefficient = 0.0011
	rolling_resistance_n = 9000.0

func total_mass_kg():
	return mass_kg
