class_name InteractionController
extends Node3D

#region Player References

@onready var interaction_raycast: RayCast3D = %InteractionRaycast
@onready var player_camera: Camera3D = %MainCamera
@onready var player_hand: Marker3D = %Hand

#endregion

#region Player Interaction Parameters

## Strength of the player when throwing an object
@export var throw_strength: float = 8.0

## Strength of the player when grabbing an object
@export var grab_strength: float = 5.0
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

func _process(_delta: float) -> void:
		# If the player is currently interacting with an object 
		if current_object != null:
			# Check distance from camera to interaction point; if too far, cancel interactione
			if player_camera.global_transform.origin.distance_to(interaction_raycast.get_collision_point()) > 3.0:
				current_component.post_interact()
				current_object = null
				return
			
			# Perform appropriate interaction based on player input
			if Input.is_action_just_pressed("secondary"):  # Secondary button triggers alternate interaction
				current_component.alt_interact()
				current_object = null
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
							current_component.set_interaction_parameters(player_hand, grab_strength, throw_strength)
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
