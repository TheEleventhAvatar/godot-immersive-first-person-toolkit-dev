extends Node3D

@onready var spot_light_3d: SpotLight3D = $Node3D/Light/SpotLight3D

func execute(percentage: float) -> void:
	spot_light_3d.light_energy = (10.0*percentage)
