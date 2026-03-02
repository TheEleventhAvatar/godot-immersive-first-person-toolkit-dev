class_name DoorComponent
extends AbstractInteractableComponent

"""
DoorComponent: physics-driven door with hinge limits.
- The door in genreal will follow to where the player is looking.
-- Use primary to pull the door towards you, secondary to push it away from you.
- Min/max rotation is defined the accompanying HingeJoint3D.
- Will respond to physics object, such as a box being used to push it open.
"""

#region Variables

## Reference. Node A is the door RigidBody3D. Node B is the frame StaticBody3D 
@export var hinge_joint: HingeJoint3D

## How fast the door moves. Used relative to the door's mass. Higher number moves the door faster.
var movement_strength: float = 10.0

## Reference to the door node RigidBody3D
var door_object: RigidBody3D = null

## Reference to the player's DoorObjectHand
var player_hand: Marker3D = null

## Defines where the door is being pulled/pushed to
var global_offset: Vector3 = Vector3(0.0,0.0,0.0)
#endregion

func _ready() -> void:
	super()
	
	# Door object must be the rigidbody attached to hinge
	door_object = object_reference as RigidBody3D
	assert(door_object, "DoorComponent parent must be a RigidBody3D")
	
	# Hinge joint must be set properly
	assert(hinge_joint, "HingeJoint must be set on door.")
	
## Runs once, when the player FIRST clicks on an object to interact with
func pre_interact() -> void:
	super()

## Run every frame while the player is interacting with this object
func interact(delta: float) -> void:
	super(delta)
	
	# If something else has determined this object should be interacted with, return.
	if not can_interact:
		return
		
	_handle_door_movement(false)
	
## Alternate interaction using secondary button (push door away)
func alt_interact(delta: float) -> void:
	super(delta)
	
	# If something else has determined this object should be interacted with, return.
	if not can_interact:
		return
		
	_handle_door_movement(true) 
		
## Runs once, when the player LAST interacts with an object
func post_interact() -> void:
	super()
	
## Called once, defines where objects the player grabs should float towards
func set_interaction_parameters(_player_hand: Marker3D) -> void:
	player_hand = _player_hand

## Moves the door toward or away from the player's hand. Handles Pushing/Pulling the door toward/away from the player. 
## As well as detecting which side of the door the player is on
func _handle_door_movement(push: bool) -> void:
	# Scale force by door mass so heavier doors feel heavier
	var power: float = movement_strength / door_object.mass

	# Door forward vector
	var door_normal: Vector3 = door_object.global_transform.basis.z.normalized()

	# Vector from door to player hand
	var hand_to_door: Vector3 = player_hand.global_transform.origin - door_object.global_transform.origin

	# Base local offset (player-relative)
	var local_offset: Vector3 = Vector3.ZERO

	# Determine if we grabbing the back or front of the door, and if we are pushing or pulling
	var grabbing_back: bool = hand_to_door.dot(door_normal) < 0
	if grabbing_back:
		if push:
			local_offset = Vector3(0, 0, -2.0)
		else:
			local_offset = Vector3(0, 0, 2.0)
	else: # grabbing front
		if push:
			local_offset = Vector3(0, 0, -2.0)
		else:
			local_offset = Vector3(0, 0, 2.0)

	# Convert to world space
	global_offset = player_hand.global_transform.basis * local_offset

	# Target position for door force
	var target_pos: Vector3 = player_hand.global_transform.origin + global_offset
	
	# Force toward target
	var forceDirection: Vector3 = (target_pos - door_object.global_transform.origin).normalized()

	# Apply force at door's center or optionally at offset for torque
	door_object.apply_central_force(forceDirection * power)
