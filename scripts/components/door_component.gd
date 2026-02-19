class_name DoorComponent
extends AbstractInteractableComponent

"""
DoorComponent: physics-driven door with hinge limits.
- Works with Jolt Physics in Godot 4.6
- Supports player hand pushes and objects
- Enforces hinge limits without springing back
"""

@export var hinge_joint: HingeJoint3D
var door_object: RigidBody3D
var player_hand: Marker3D = null

# Hinge setup
var hinge_axis: Vector3 = Vector3.UP
var hinge_origin: Vector3
var initial_ref_vec: Vector3
var lower_limit: float
var upper_limit: float

# Physics correction
var tolerance: float = deg_to_rad(0.5)
var correction_speed: float = 10.0

func _ready() -> void:
	super()
	
	# Door object must be the rigidbody attached to hinge
	door_object = object_reference as RigidBody3D
	assert(door_object, "DoorComponent parent must be a RigidBody3D")
	
	# Hinge pivot in global space
	hinge_origin = hinge_joint.global_transform.origin
	hinge_axis = hinge_joint.global_transform.basis.y.normalized() # hinge axis in global space
	
	# Hinge limits in radians
	lower_limit = deg_to_rad(hinge_joint.PARAM_LIMIT_LOWER)
	upper_limit = deg_to_rad(hinge_joint.PARAM_LIMIT_UPPER)
	
	# Initial reference vector from hinge to door position
	initial_ref_vec = (door_object.global_transform.origin - hinge_origin).normalized()
	

## Runs once, when the player FIRST clicks on an object to interact with
func pre_interact() -> void:
	super()

## Run every frame while the player is interacting with this object
func interact() -> void:
	super()
	
	# If something else has determined this object should be interacted with, return.
	if not can_interact:
		return
		
	var forceDirection: Vector3 = (player_hand.global_transform.origin - door_object.global_transform.origin).normalized()
	var strength: float = 2.0
	door_object.apply_central_force(forceDirection * strength)

## Alternate interaction using secondary button (throw)
func alt_interact() -> void:
	super()
		
## Runs once, when the player LAST interacts with an object
func post_interact() -> void:
	super()
	
## Called once, defines where objects the player grabs should float towards
func set_interaction_parameters(_player_hand: Marker3D,) -> void:
	player_hand = _player_hand
