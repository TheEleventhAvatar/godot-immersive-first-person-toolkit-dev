class_name GrabbableComponent
extends AbstractInteractableComponent

"""
GrabbableComponent handles objects that the player can pick up, carry, and throw.
It extends AbstractInteractableComponent to reuse common interaction logic while adding
pickup-specific behavior such as following the player’s hand, applying physics-based
movement, and playing collision sound effects when the object hits other surfaces.

This class is suitable for any interactable object that should respond to grab-and-throw
mechanics in the game world.
"""

#region Audio Configuration

## Sound effects to play when a grabbable object collides with something
@export var collision_sound_effects: Array[AudioStream] = []

## Pool of AudioStreamPlayer3D nodes used to play collision sounds
var collision_audio_pool: Array[AudioStreamPlayer3D] = []

## Current index for round-robin playback from the pool
var collision_pool_index: int = 0

## Number of AudioStreamPlayer3D nodes to create in the pool
var collision_pool_size: int = 2

#endregion Audio Configuration

#region Player Interaction

## Represents where the players hand is in 3D space
var player_hand: Marker3D

## Strength of the player when throwing an object
var throw_strength: float = 0.0

## Strength of the player when grabbing an object
var grab_strength: float = 0.0

#endregion

#region Physics Tracking

## Cached velocity from previous physics step
var last_velocity: Vector3 = Vector3.ZERO

## Minimum velocity delta required to trigger collision audio
var contact_velocity_threshold: float = 0.15

## Reference to the Rigidbody object this component controls
var rigid_body_3d: RigidBody3D

#endregion

#region Collision / Impact State

## Tracks whether the object is currently considered settled
var is_settled: bool = false

## Linear velocity below which the object is considered “settled”
var settled_linear_threshold: float = 0.1

## Angular velocity below which the object is considered “settled”
var settled_angular_threshold: float = 0.2

## Time of the last collision 
var last_impact_time: float = 1.0

## Strength of the last collision
var last_impact_strength: float = 0.0

## Stores the last computed volume (prevents volume from increasing on repeated contacts)
var last_volume: float = 100.0

#endregion

func _ready() -> void:
	super()
	
	# Cache reference to parent (must be a RigidBody3D)
	rigid_body_3d = object_reference as RigidBody3D
	assert(rigid_body_3d, "GrabbableComponent parent must be a RigidBody3D")

	# The func _integrated_forces only runs on RigidBody3D nodes. Therefore we must use a proxy
	# script to forward that data here. The "rigid_body_physics_proxy.gd" scipr should sit on
	# the parent/RigidBody3D
	var physics_proxy: RigidBodyPhysicsProxy = rigid_body_3d as RigidBodyPhysicsProxy
	assert(physics_proxy,"GrabbableComponent parent must have a PhysicsProxy script attached to access integrated forces.")

	# Connect the integrated forces signal with our internal function to fire collision logic
	rigid_body_3d.physics_integrated.connect(_fire_collision)

	# Create a set of audio players to play sound effects from
	# Multiple are needed for sounds that happen in quick succession
	_create_collision_audio_pool()

## Runs once, when the player FIRST clicks on an object to interact with
func pre_interact() -> void:
	super()
	
	# Reset the volume cap for every interaction
	last_volume = 100.0

## Run every frame while the player is interacting with this object
func interact(delta: float) -> void:
	super(delta)

	# If something else has determined this object should be interacted with, return.
	if not can_interact:
		return

	# Ensure we have a reference to the rigidbody and the players hand
	# Move the object to the players hand
	if rigid_body_3d != null and player_hand != null:
		rigid_body_3d.linear_velocity = (_calculate_object_distance() * (grab_strength / rigid_body_3d.mass))

## Alternate interaction using secondary button (throw)
func alt_interact(delta: float) -> void:
	super(delta)

	# If something else has determined this object should be interacted with, return.
	if not can_interact:
		return

	# Ensure we have a reference to the rigidbody and the players hand
	if rigid_body_3d != null and player_hand != null:
		
		# Strength should be relative to the objects mass
		throw_strength = (throw_strength / rigid_body_3d.mass)
		
		# Throw the object in the direction the player is looking
		var throw_direction: Vector3 = -player_hand.global_transform.basis.z.normalized()
		rigid_body_3d.linear_velocity = throw_direction * throw_strength

		# Add a random spin to the object (applied to its angular velocity)
		var random_spin: Vector3 = Vector3(randf_range(-1.0, 1.0),randf_range(-1.0, 1.0),randf_range(-1.0, 1.0)).normalized()
		rigid_body_3d.angular_velocity = random_spin * randf_range(1.0, 5.0)
		
		# Prevent the player from instantly regrabbing the object out of the air
		can_interact = false
		await get_tree().create_timer(1.0).timeout
		can_interact = true

## Runs once, when the player LAST interacts with an object
func post_interact() -> void:
	super()
	
## Called once, defines where objects the player grabs should float towards
func set_interaction_parameters(_player_hand: Marker3D, _grab_strength: float, _throw_strength: float) -> void:
	player_hand = _player_hand
	grab_strength = _grab_strength
	throw_strength = _throw_strength

## Determines if a meaningful collision has been detected.
func _fire_collision(state: PhysicsDirectBodyState3D) -> void:
	# Current time in seconds, used for cooldowns
	var time: float = Time.get_ticks_msec() / 1000.0
	
	# Number of contact points this body has in this physics frame
	var contact_count: int = state.get_contact_count()
	
	# If no contact is happening, cache velocity and exit early
	if contact_count == 0:
		last_velocity = state.linear_velocity
		return

	# Determine if the object is "settled". 
	# An object is settled if has very little linear motion AND very little angular motion
	var settled: bool = (
		state.linear_velocity.length() < settled_linear_threshold and 
		state.angular_velocity.length() < settled_angular_threshold
	)

	# Impacts - Loop through all contact points to find any meaningful collisions
	for index: int in contact_count:
		# Impulse magnitude applied by the physics engine at this context point
		var impulse: float = state.get_contact_impulse(index).length()
		
		# Ignore small impulses (prevents scraping / resting collisions)
		if impulse < 1.0 * rigid_body_3d.mass:
			continue
			
		# Contact point's local normal
		var normal: Vector3 = state.get_contact_local_normal(index)
		
		# How much velocity is directed into the surface
		# (negative normal because velocity points *into* the surface)
		var dot: float = state.linear_velocity.normalized().dot(-normal)
		
		# Dot product is 0.0 when object is paralell to contact point, and negative if moving away
		# Maybe physics interpolation, but this can fire extra collision the frame after the hit
		# So set the dot product to 0.0, which will zero out impulse strength
		if dot <= 0.0:
			dot = 0.0
			
		# Final impact strength combines impulse (strength) and direction
		var impact_strength: float = impulse * dot
		
		# Cooldown to prevent multiple sounds per frame or dragging spam
		if time - last_impact_time > 0.05:
			_play_collision_sound_effect(impact_strength)
			last_impact_time = time
			
		# Only play one impact sound per physics frame
		break

	# Angular Settling - Plays a small sound when the object finishes tipping over
	# (only triggers once when Object enters into the settled state)
	if not is_settled and settled and time - last_impact_time > 0.05:
		_play_collision_sound_effect(rigid_body_3d.mass)  # small tip-over thud
		last_impact_time = time

	# Cache state for next physics step
	is_settled = settled
	last_velocity = state.linear_velocity

## Play a sound effect when this object collides with something
func _play_collision_sound_effect(impact_strength: float) -> void:
	# If no sound effects are set, log error and return
	if collision_sound_effects.is_empty():
		print("WARNING: No sound effects set for " , get_parent())
		return

	# Grab the next available audio stream from the pool and assign a random collision sound
	var audio_player: AudioStreamPlayer3D= _get_next_collision_player()
	audio_player.stream = collision_sound_effects.pick_random()
	
	# Normalize impact strength based on mass
	var min_impact: float = 0.5 * rigid_body_3d.mass
	var max_impact: float = 1.5 * rigid_body_3d.mass

	# Convert impact_strength into a 0-1 range
	# '0' = very small impact | '1' = very strong impact
	# impact_ratio = (impact_strength - min_impact) / (max_impact - min_impact)
	var impact_ratio: float = inverse_lerp(min_impact, max_impact, impact_strength)
	impact_ratio = clamp(impact_ratio, 0.0, 1.0)

	# Apply the 
	# small impacts are louder (audible feedback),
	# large impacts are quieter (prevent ear-blasting)
	# Squaring t makes the falloff more aggressive
	var volume: float = 1.0 - pow(impact_ratio, 2.0)
	
	# Prevent volume from increasing between consecutive hits
	# This avoids "machine-gun sounds" when an object jitters
	if volume > last_volume:
		volume = last_volume
	last_volume = volume

	# Apply volume
	audio_player.volume_db = lerp(-10.0, 0.0, volume)

	# Slight random pitch variation to prevent repetitive sound artifacts
	audio_player.pitch_scale = randf_range(0.95, 1.05)

	# Play the collision sound
	audio_player.play()

## Create and initialize a pool of AudioStreamPlayer3D nodes used for collision sounds.
## Pooling prevents audio cut-offs and allocation spikes when many impacts happen
## in quick succession (e.g. bouncing, rolling, or settling).
func _create_collision_audio_pool() -> void:
	collision_audio_pool.clear()

	# Create a fixed number of reusable AudioStreamPlayer3D instances
	for index: int in collision_pool_size:
		var audio_player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()

		# Route collision sounds through the SFX bus
		audio_player.bus = "SFX"

		# Ensure sounds are only played when explicitly triggered
		audio_player.autoplay = false

		# Maximum distance at which the collision sound can be heard
		audio_player.max_distance = 40.0

		# Use inverse-distance attenuation for natural volume falloff
		audio_player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE

		# Low-pass filtering for distance-based muffling
		audio_player.attenuation_filter_cutoff_hz = 8000
		audio_player.attenuation_filter_db = 0

		# Attach the audio player to this object so it follows the rigid body
		add_child(audio_player)

		# Store the player in the pool for round-robin reuse
		collision_audio_pool.append(audio_player)

## Retrieve the next available AudioStreamPlayer3D from the collision pool.
## Uses a simple round-robin approach to ensure multiple sounds can play simultaneously
## without cutting each other off, cycling back to the start when the end of the pool is reached.
##
## If all audio players are in use and another stream is needed, this will overwrite the next
## available player to play that sound effect.
func _get_next_collision_player() -> AudioStreamPlayer3D:
	# Grab the current audio player based on the pool index
	var player: AudioStreamPlayer3D = collision_audio_pool[collision_pool_index]

	# Advance the pool index, wrapping around to 0 if it exceeds the pool size
	collision_pool_index = (collision_pool_index + 1) % collision_audio_pool.size()

	# Return the selected AudioStreamPlayer3D for playback
	return player

## Calculate vector from object to player hand
func _calculate_object_distance() -> Vector3:
	return player_hand.global_transform.origin - rigid_body_3d.global_transform.origin
