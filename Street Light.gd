
extends SpotLight3D

@export var min_energy: float = 0.15
@export var max_energy: float = 2.5

@export var flicker_speed: float = 0.08

var timer: float = 0.0
var target_energy: float = 2.0

func _ready():
	light_energy = max_energy
	randomize()

func _process(delta):
	timer -= delta

	if timer <= 0.0:
		timer = randf_range(0.03, flicker_speed)
		
		if randf() < 0.15:
			target_energy = min_energy
		else:
			target_energy = randf_range(1.3, max_energy)

	light_energy = lerpf(
		light_energy,
		target_energy,
		delta * 15.0
	)
