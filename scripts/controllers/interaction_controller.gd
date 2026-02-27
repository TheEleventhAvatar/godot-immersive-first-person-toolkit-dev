class_name InteractionController
extends Node3D

#region Player References

@onready var interaction_raycast: RayCast3D = %InteractionRaycast
@onready var player_camera: Camera3D = %MainCamera
@onready var grabbable_object_hand: Marker3D = %GrabbableObjectHand
@onready var door_object_hand: Marker3D = %DoorObjectHand

#endregion

#region Player Interaction Parameters

## Strength of the player when throwing an object
@export var throw_strength: float = 8.0

## Strength of the player when grabbing an object
@export var grab_strength: float = 5.0

const DEFAULT_HAND_POSITION: float = -2.0
var hand_target_z: float = DEFAULT_HAND_POSITION
var initial_hand_distance: float = DEFAULT_HAND_POSITION
var hand_scroll_speed: float = 10.0
#endregion

#region Interaction State

## The object the player is actively interacting with
var current_object: Object

## Interaction component node for controlling interaction logic for the current object
var current_component: AbstractInteractableComponent

## Object currently under the interaction ray, candidate for interaction
var potential_object: Object

## Interaction component node  of the potential object
var potential_component: AbstractInteractableComponent

#endregion

func _physics_process(delta: float) -> void:
	# If the player is currently interacting with an object 
	if current_object != null:
		
		_handle_hand_scroll(delta)
		
		# Check distance from camera to interaction point; if too far, cancel interactione
		if player_camera.global_transform.origin.distance_to(interaction_raycast.get_collision_point()) > 6.0:
			current_component.post_interact()
			current_object = null
			return
		
		# Perform appropriate interaction based on player input
		if Input.is_action_pressed("secondary"):  # Secondary button triggers alternate interaction
			current_component.alt_interact()
			#current_object = null
		elif Input.is_action_pressed("primary"): # Primary button holds/interacts continuously
			current_component.interact()
		else:
			current_component.post_interact() # No input so we finish interaction
			current_object = null 
	else:
		# If not currently interacting, check for potential objects
		potential_object = interaction_raycast.get_collider()
		
		if potential_object != null:
			# Check if this object has an interaction component node. If yes, we can interact
			potential_component = _find_interaction_component(potential_object)
			if potential_component != null:
				
				# If the object cannot currently be interacted with, skip
				if potential_component.can_interact == false:
					return
					
				# Begin interaction when primary button is pressed
				if Input.is_action_just_pressed("primary"):
					current_component = potential_component
					current_object = potential_object
					
					current_component.pre_interact() # Called only once when interaction starts
					
					# Pass necessary parameters to the GrabbableComponent node
					if current_component is GrabbableComponent:
						_set_hand_position()
						current_component.set_interaction_parameters(grabbable_object_hand, grab_strength, throw_strength)
						
					if current_component is DoorComponent:
						current_component.set_interaction_parameters(door_object_hand)
				elif Input.is_action_just_pressed("secondary"):
					current_component = potential_component
					current_object = potential_object
					
					current_component.pre_interact() # Called only once when interaction starts
					
					if current_component is DoorComponent:
						current_component.set_interaction_parameters(door_object_hand)
						current_component.alt_interact()
					 
			else:
				# If the object has no interactable component, clear current object
				current_object = null

## Recursively searches a node to find its InteractionComponent node.
## Returns the first found component or null if none exists.
func _find_interaction_component(node: Node) -> AbstractInteractableComponent:
	for child in node.get_children():
		if child is AbstractInteractableComponent:
			return child
	return null
	

## Handles moving the selected object towards or away from the player
func _handle_hand_scroll(delta: float) -> void:
	# Scrolling the mouse wheel back brings the object closer to the player
	# Scrolling the mouse wheel forward pushes the object away from the player
	if Input.is_action_just_pressed("scroll_in"):
		hand_target_z -= 0.2
	elif Input.is_action_just_pressed("scroll_out"):
		hand_target_z += 0.2
		
	# Clamp target between 2 arbitrary values
	hand_target_z = clamp(hand_target_z, -3.0, -1.0)

	# Smoothly move the hand
	grabbable_object_hand.position.z = lerp(grabbable_object_hand.position.z, hand_target_z, delta * hand_scroll_speed)
	
## Sets the player hand position when interacting with a grabbable object
## If the object is further than the DEFAULT_HAND_POSITION, the object is
## is pulled in. If the object is closer, the current distance is used so
## it isnt slammed backwards
func _set_hand_position() -> void:
	if not potential_object:
		return
	
	# Get the distance between the object we are interacting with, and the player camera
	var distance_to_camera: float = current_object.global_transform.origin.distance_to(player_camera.global_transform.origin)
	
	if distance_to_camera > abs(DEFAULT_HAND_POSITION):
		# Object is farther than default, pull object to hand
		initial_hand_distance = DEFAULT_HAND_POSITION
		hand_target_z = initial_hand_distance
	else:
		# Object is closer than default, use the current distance
		initial_hand_distance = distance_to_camera
		hand_target_z = -initial_hand_distance
	
	# Set hand position
	grabbable_object_hand.position.z = hand_target_z
