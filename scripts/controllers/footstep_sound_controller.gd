extends Node3D

## Raycast to detect surface
@onready var surface_detection_cast: RayCast3D = %SurfaceDetect

## Footstep sounds per surface type
@export var carpet_sounds: Array[AudioStream] = []
@export var concrete_sounds: Array[AudioStream] = []
@export var grass_sounds: Array[AudioStream] = []
@export var snow_sounds: Array[AudioStream] = []
@export var wood_sounds: Array[AudioStream] = []

## Create a pool of audio streams to play footsteps from. This ensures new footsteps dont overwrite old ones if they are still playing
var pool_size: int = 2
var audio_stream_pool: Array[AudioStreamPlayer3D] = []

## Pitch randomization
var pitch_min: float = 0.95
var pitch_max: float = 1.05

func _ready() -> void:
	# Dynamically create the audio pool
	for index: int in pool_size:
		var audio_player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		add_child(audio_player)
		
		# Configure 3D audio properties
		audio_player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		audio_player.bus = "Footsteps"
		
		audio_stream_pool.append(audio_player)

## Plays a footstep sound effect
## volume_multiplier: 0.0 = silent, 1.0 = normal, >1.0 = louder
func play_footstep(volume_multiplier: float = 1.0) -> void:
	# Skip if raycast is not hitting any surface
	if not surface_detection_cast.is_colliding():
		return

	# Get the object we're stepping on
	var collider: Object = surface_detection_cast.get_collider()
	var surface_sounds: Array[AudioStream] = []

	# Determine surface group
	if collider.is_in_group("Grass"):
		surface_sounds = grass_sounds
	elif collider.is_in_group("Snow"):
		surface_sounds = snow_sounds
	elif collider.is_in_group("Concrete"):
		surface_sounds = concrete_sounds
	elif collider.is_in_group("Carpet"):
		surface_sounds = carpet_sounds
	else:
		# wood sounds are our default sound effect
		surface_sounds = wood_sounds
	
	# Warn if no sound effects were provided
	if surface_sounds.is_empty():
		print("WARNING: footstep_controller.gd - no sound effects present")

	# Pick a random sound
	var sound_effect: AudioStream = surface_sounds[randi() % surface_sounds.size()]

	# Find first available audio player in the pool
	for audio_player: AudioStreamPlayer3D in audio_stream_pool:
		# Ensure this player isnt still playing a previous sound
		if not audio_player.playing:
			audio_player.stream = sound_effect
			audio_player.pitch_scale = randf_range(pitch_min, pitch_max)
			audio_player.volume_db = linear_to_db(clamp(volume_multiplier, 0.0, 10.0))
			audio_player.play()
			return
