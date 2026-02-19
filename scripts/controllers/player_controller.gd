extends CharacterBody3D

#region References
@onready var head: Node3D = %Head
@onready var eyes: Node3D = %Eyes
@onready var main_camera: Camera3D = %MainCamera
@onready var standing_collision_shape: CollisionShape3D = $StandingCollisionShape
@onready var crouching_collision_shape: CollisionShape3D = $CrouchingCollisionShape
@onready var standup_check: ShapeCast3D = $StandupCheck
@onready var footstep_sound_controller: Node3D = %FootstepSoundController
@onready var jump_sound_controller: Node3D = %JumpSoundController
@onready var interaction_controller: InteractionController = $InteractionController
#endregion

#region Headbobbing
# --- Headbob speeds which represent the frequency of the headbob (how fast it swings back and forth)
## Headbob speed when sprinting.
const HEAD_BOBBING_SPRINTING_SPEED: float = 22.0
## Headbob speed when walking.
const HEAD_BOBBING_WALKING_speed: float = 14.0
## Headbob speed when crouching.
const HEAD_BOBBING_CROUCHING_speed: float = 10.0

# --- Headbob insensity which represents the amplitude of the headbob (how far it swings away from the center/default camera position)
## Headbob intensity when sprinting.
const HEAD_BOBBING_SPRINTING_INTENSITY: float = 0.2
## Headbob intensity when walking.
const HEAD_BOBBING_WALKING_INTENSITY: float = 0.1
## Headbob intensity when crouching.
const HEAD_BOBBING_CROUCHING_INTENSITY: float = 0.05

## Current intensity of the headbob based on the current player state
var head_bobbing_current_intensity: float = 0.0
## Stores horizontal and vertical bob offsets
var head_bobbing_vector: Vector2 = Vector2.ZERO
##Index used for sine waves to generate smooth boobing
var head_bobbing_index: float = 0.0
## Tracks the headbob position on the previous frame
var last_bob_position_x: float = 0.0 
## Tracks the previous movement direction of the bob (-1 = left, +1 = right)
var last_bob_direction: int = 0
#endregion

#region Movement
## How far down the player camera should go when the player crouches.
const CROUCHING_DEPTH: float = -0.9
## How fast the player moves when walking
var walking_speed: float = 3.0
## How fast the player moves when sprinting
var sprinting_speed: float = 5.0
## How fast the player moves when crouching
var crouching_speed: float = 1.0
## Current speed of the player
var current_speed: float = walking_speed
## Defines how high the player can jump in meters
var jump_height: float = 1.0
## True if the player must land before jumping again. 
## Used to prevent jump spamming on grabbable objects
var jump_reset: bool = false
## Tracks the last object the player jumped off of
var last_jump_object: Object = null
## How fast the player falls down. Essentially increases gravity for snappier movement.
var fall_multiplier: float = 2.5
## Stores the 2D player input for movement (e.g. WASD for keyboard)
var input_dir: Vector2 = Vector2.ZERO
## Stores the 3D movement vector of the player in the game
var direction: Vector3 = Vector3.ZERO
## Smoothing variable for various animation (e.g. slowing down instead of instantly stopping from run to walk)
var lerp_speed: float = 10.0
## Stores the 2D input of the mouse for camera movement
var mouse_input: Vector2
## True if the player is moving, false otherwise
var is_moving: bool = false
## True if the player is in the air, false otherwise
var is_in_air: bool = false
#endregion

#region Camera Settings
## Default FOV of the player
var base_fov: float = 90.0

## Default sensitivty of the player
var normal_sensitivity: float = 0.2

## Current sensitivty of the player
var current_sensitivity: float = normal_sensitivity

## True if headbobbing is enabled, false otherwise
var is_headbob_enabled: bool = true
#endregion

#region Player State
## Defines the various states the player can be in at any given time.
enum PlayerState {
	IDLE_STAND,
	IDLE_CROUCH,
	CROUCHING,
	WALKING,
	SPRINTING,
	AIR
	}
var player_state: PlayerState = PlayerState.IDLE_STAND
#endregion

## Constructor. Runs when object is created. Cannot access child nodes. Useful for intializing variables.
func _init() -> void:
	return

## Runs after the player is added to the scene tree. Cannot access child nodes. Useful for connecting signals / groups to non child nodes.
func _enter_tree() -> void:
	return

## Runs after player AND all its child nodes are added to the scene tree. Allowed to access child nodes. Useful for setup with child nodes.
func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

## Handles all input events (mouse move/click, keyboard, joystick, etc...) and runs before process functionsso input is gotten as soon as it happens
func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("quit"):
		get_tree().quit()
		
	if event is InputEventMouseMotion:
		if current_sensitivity > 0.01:
			mouse_input = event.relative
			rotate_y(deg_to_rad(-mouse_input.x * current_sensitivity))
			head.rotate_x(deg_to_rad(-mouse_input.y * current_sensitivity))
			head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))

## Runs once per rendered frame. Framerate dependent, if fps is 144, this will run 144 times.
func _process(delta: float) -> void:
	_update_player_camera(delta)

## Runs 60 times per second. Not framerate dependent, if fps is 144, this will run 60 times.
func _physics_process(delta: float) -> void:
	_update_player_state()
	_handle_player_movement(delta)

## Updates the players current movement state
func _update_player_state() -> void:
	is_moving = (input_dir != Vector2.ZERO)
	if not is_on_floor():
		player_state = PlayerState.AIR
	else:
		if Input.is_action_pressed("crouch"):
			if not is_moving:
				player_state = PlayerState.IDLE_CROUCH
			else:
				player_state = PlayerState.CROUCHING
		elif !standup_check.is_colliding():
			if not is_moving:
				player_state = PlayerState.IDLE_STAND
			elif Input.is_action_pressed("sprint"):
				player_state = PlayerState.SPRINTING
			else:
				player_state = PlayerState.WALKING
			
	_update_player_collision_shape()
	_update_player_speed()

## Updates the players current collision shape (standing / crouching)
func _update_player_collision_shape() -> void:
	if player_state == PlayerState.CROUCHING or player_state == PlayerState.IDLE_CROUCH:
		standing_collision_shape.disabled = true
		crouching_collision_shape.disabled = false
	else:
		standing_collision_shape.disabled = false
		crouching_collision_shape.disabled = true

## Updates the players movement speed
func _update_player_speed() -> void:
	if player_state == PlayerState.CROUCHING or player_state == PlayerState.IDLE_CROUCH:
		current_speed = crouching_speed
	elif player_state == PlayerState.WALKING:
		current_speed = walking_speed
	elif player_state == PlayerState.SPRINTING:
		current_speed = sprinting_speed

## Updates the players camera position (crouching / headbobbing)
func _update_player_camera(delta: float) -> void:
	# Camera height and FOV adjustments
	if player_state == PlayerState.CROUCHING or player_state == PlayerState.IDLE_CROUCH:
		head.position.y = lerp(head.position.y, 1.8 + CROUCHING_DEPTH, delta * lerp_speed)
		main_camera.fov = lerp(main_camera.fov, base_fov * 0.95, delta * lerp_speed)
		head_bobbing_current_intensity = HEAD_BOBBING_CROUCHING_INTENSITY
		head_bobbing_index += HEAD_BOBBING_CROUCHING_speed * delta
	elif player_state == PlayerState.IDLE_STAND:
		head.position.y = lerp(head.position.y, 1.8, delta * lerp_speed)
		main_camera.fov = lerp(main_camera.fov, base_fov, delta * lerp_speed)
		head_bobbing_current_intensity = HEAD_BOBBING_WALKING_INTENSITY
		head_bobbing_index += HEAD_BOBBING_WALKING_speed * delta
	elif player_state == PlayerState.WALKING:
		head.position.y = lerp(head.position.y, 1.8, delta * lerp_speed)
		main_camera.fov = lerp(main_camera.fov, base_fov, delta * lerp_speed)
		head_bobbing_current_intensity = HEAD_BOBBING_WALKING_INTENSITY
		head_bobbing_index += HEAD_BOBBING_WALKING_speed * delta
	elif player_state == PlayerState.SPRINTING:
		head.position.y = lerp(head.position.y, 1.8, delta * lerp_speed)
		main_camera.fov = lerp(main_camera.fov, base_fov * 1.05, delta * lerp_speed)
		head_bobbing_current_intensity = HEAD_BOBBING_SPRINTING_INTENSITY
		head_bobbing_index += HEAD_BOBBING_SPRINTING_SPEED * delta

	head_bobbing_vector.y = sin(head_bobbing_index)
	head_bobbing_vector.x = sin(head_bobbing_index / 2.0)
		
	_handle_footsteps()
	# Apply headbob to eyes only if enabled
	if is_headbob_enabled:	
		if is_moving:
			eyes.position.y = lerp(eyes.position.y, head_bobbing_vector.y * (head_bobbing_current_intensity / 2.0), delta * lerp_speed)
			eyes.position.x = lerp(eyes.position.x, head_bobbing_vector.x * head_bobbing_current_intensity, delta * lerp_speed)
		else:
			eyes.position.y = lerp(eyes.position.y, 0.0, delta * lerp_speed)
			eyes.position.x = lerp(eyes.position.x, 0.0, delta * lerp_speed)

## Performs the player movement logic
func _handle_player_movement(delta: float) -> void:
	_handle_jump_movement(delta)
	
	# Movement Logic
	input_dir = Input.get_vector("left", "right", "forward", "backward")
	direction = lerp(direction, (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized(), delta * lerp_speed)
	if direction.length() > 0:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else: # player wants to stop moving
		velocity.x = move_toward(velocity.x, 0, current_speed * delta * lerp_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed * delta * lerp_speed)
		
	move_and_slide()
		
## Performs the player jump logic
func _handle_jump_movement(delta: float) -> void:
	# Falling
	if not is_on_floor():
		is_in_air = true
		if velocity.y >= 0: # jumping upwards
			velocity += get_gravity() * delta
		else: # falling down
			velocity += get_gravity() * delta * fall_multiplier
	else: 
		# Prevent the player from jump spamming on a grabbale object
		var collider: Object = footstep_sound_controller.surface_detection_cast.get_collider()
		if collider != null and collider is RigidBody3D:
			# The player is standing on a grabbale object. Check if they are interacting with it.
			if interaction_controller.current_object != null and interaction_controller.current_component.get_parent() == collider:
				last_jump_object = collider
				# If the player has already jumped once on this object, dont let them jump again
				if jump_reset:
					return
			elif jump_reset and last_jump_object == collider:
				return
			else:
				jump_reset = false
				last_jump_object = null
		else:
			jump_reset = false
			last_jump_object = null
		
		if is_in_air == true: # If true, this is the first frame since landing.
			is_in_air = false
			footstep_sound_controller.play_footstep(2.0)
			jump_reset = false
		if Input.is_action_just_pressed("jump") and player_state != PlayerState.CROUCHING:
			var jump_velocity = sqrt(2 * abs(get_gravity().y) * jump_height)
			velocity.y = jump_velocity
			jump_sound_controller.play_jump_sound()
			jump_reset = true

## Decides if the footstep should be played or not. If yes, triggers the sound effect.
func _handle_footsteps() -> void:
	
		# Footstep volume is controlled by how fast the player is moving
		# I.E. crouched steps are almost silent, sprinting steps are amplified
		var step_volume: float = 0.0
		match player_state:
			PlayerState.CROUCHING, PlayerState.IDLE_CROUCH:
				step_volume = 0.1
			PlayerState.WALKING:
				step_volume = 0.25
			PlayerState.SPRINTING:
				step_volume = 0.5

		# Ensure footsteps play on the max and min X of the headbob
		var current_direction: int = sign(head_bobbing_vector.x - last_bob_position_x)
		if current_direction != 0 and current_direction != last_bob_direction:
			# Head changed direction = peak X reached
			if is_moving:
				footstep_sound_controller.play_footstep(step_volume) 
			last_bob_direction = current_direction

		last_bob_position_x = head_bobbing_vector.x
		
