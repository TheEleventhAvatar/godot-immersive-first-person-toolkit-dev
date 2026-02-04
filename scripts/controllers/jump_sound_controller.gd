extends Node3D

# Array of jump sound effects
@export var jump_sounds: Array[AudioStream] = []

# Audio stream to player sound effects from
var player: AudioStreamPlayer3D

# Pitch randomization
var pitch_min: float = 0.95
var pitch_max: float = 1.05

func _ready() -> void:
	player = AudioStreamPlayer3D.new()
	add_child(player)
	player.unit_size = 1.0
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	player.bus = "Footsteps"

func play_jump_sound() -> void:
	var sound: AudioStream = jump_sounds[randi() % jump_sounds.size()]
	player.stream = sound
	player.pitch_scale = randf_range(pitch_min, pitch_max)
	player.volume_db = -8.0
	player.play()
