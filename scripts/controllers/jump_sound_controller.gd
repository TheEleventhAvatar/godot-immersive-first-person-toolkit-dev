class_name JumpSoundController
extends Node3D

## Array of jump sound effects
@export var jump_sounds: Array[AudioStream] = []

## Base volume in decibels for jump sounds
@export_range(-30.0, -10.0) var jump_volume: float = -20.0

## Audio stream to player sound effects from
var audio_player: AudioStreamPlayer3D

## Pitch randomization
var pitch_min: float = 0.95
var pitch_max: float = 1.05

func _ready() -> void:
	# Create the audio player dynamically and attach it as a child
	audio_player = AudioStreamPlayer3D.new()
	add_child(audio_player)
	
	# Configure audio player for 3D sound attenuation
	audio_player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	
	# Assign audio to the footsteps bus
	audio_player.bus = "Footsteps"

func play_jump_sound() -> void:
	# Select a random jump sound from the array
	var sound_effect: AudioStream = jump_sounds[randi() % jump_sounds.size()]
	audio_player.stream = sound_effect
	
	# Randomize pitch slightly for variety
	audio_player.pitch_scale = randf_range(pitch_min, pitch_max)
	
	# Set the playback volume
	audio_player.volume_db = jump_volume
	
	# Play the sound effect
	audio_player.play()
