class_name DoorComponent
extends AbstractInteractableComponent

"""
DoorComponent: physics-driven door with hinge limits.
- Works with Jolt Physics in Godot 4.6
- Supports player hand pushes and objects
- Enforces hinge limits without springing back
"""

@export var hinge_joint: HingeJoint3D
var door_object: RigidBody3D = null
var player_hand: Marker3D = null
var closed_basis: Basis
var hinge_axis: Vector3

func _ready() -> void:
	super()
	
	# Door object must be the rigidbody attached to hinge
	door_object = object_reference as RigidBody3D
	assert(door_object, "DoorComponent parent must be a RigidBody3D")
	
	assert(hinge_joint, "HingeJoint must be set on door.")
	
	hinge_axis = hinge_joint.global_transform.basis.z.normalized()
		

## Runs once, when the player FIRST clicks on an object to interact with
func pre_interact() -> void:
	super()
	door_object.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC

## Run every frame while the player is interacting with this object
func interact() -> void:
	super()
	
	# If something else has determined this object should be interacted with, return.
	if not can_interact:
		return
		
		# --- detect front vs back of door ---
	var door_normal = door_object.global_transform.basis.z.normalized()
	var hand_to_door = player_hand.global_transform.origin - door_object.global_transform.origin
	var offset: Vector3 = Vector3(0.0,0.0,0.0)
	# If grabbing back face, push the player hand forward
	if hand_to_door.dot(door_normal) < 0:
		offset = Vector3(0.0,0.0,1.0)
		
	var forceDirection: Vector3 = ((player_hand.global_transform.origin+offset) - door_object.global_transform.origin).normalized()
	door_object.apply_central_force(forceDirection)
	
func _physics_process(_delta: float) -> void:
	var angle = get_hinge_angle()
	# If at limits → stop pushing
	if angle <= rad_to_deg(hinge_joint.get_param(HingeJoint3D.PARAM_LIMIT_LOWER)) or angle >= rad_to_deg(hinge_joint.get_param(HingeJoint3D.PARAM_LIMIT_UPPER)):
		if is_interacting:
			print("Current Angle: " + str(angle) + 
			" LOWER LIMIT: " + str(rad_to_deg(hinge_joint.get_param(HingeJoint3D.PARAM_LIMIT_LOWER))) + 
			" UPPER LIMIT: " + str(rad_to_deg(hinge_joint.get_param(HingeJoint3D.PARAM_LIMIT_UPPER))))
		return
	

## Alternate interaction using secondary button (throw door open/shut)
func alt_interact() -> void:
	super()
	
	# If something else has determined this object should be interacted with, return.
	if not can_interact:
		return
		
		# --- detect front vs back of door ---
	var door_normal = door_object.global_transform.basis.z.normalized()
	var hand_to_door = player_hand.global_transform.origin - door_object.global_transform.origin
	var offset: Vector3 = Vector3(0.0,0.0,0.0)
	# If grabbing back face, push the player hand forward
	if hand_to_door.dot(door_normal) < 0:
		offset = Vector3(0.0,0.0,1.0)
		
	var forceDirection: Vector3 = ((player_hand.global_transform.origin+offset) - door_object.global_transform.origin).normalized()
	door_object.apply_central_force(forceDirection*200.0)
	
	# Prevent the player from instantly regrabbing the object out of the air
	can_interact = false
	await get_tree().create_timer(.25).timeout
	can_interact = true
		
## Runs once, when the player LAST interacts with an object
func post_interact() -> void:
	super()
	
## Called once, defines where objects the player grabs should float towards
func set_interaction_parameters(_player_hand: Marker3D) -> void:
	player_hand = _player_hand

func get_hinge_angle() -> float:
	# forward vectors of door
	var closed_forward = closed_basis.z
	var current_forward = door_object.global_transform.basis.z

	# project onto hinge plane (remove axis component)
	closed_forward -= hinge_axis * closed_forward.dot(hinge_axis)
	current_forward -= hinge_axis * current_forward.dot(hinge_axis)

	closed_forward = closed_forward.normalized()
	current_forward = current_forward.normalized()

	# signed angle
	var angle = atan2(
		hinge_axis.dot(closed_forward.cross(current_forward)),
		closed_forward.dot(current_forward)
	)

	return rad_to_deg(angle)
