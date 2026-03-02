extends AbstractInteractableComponent
class_name LeverComponent

"""
LeverComponent: interactive lever with smooth motion and configurable rotation range.
- Uses a StaticBody3D lever handle.
- Supports primary (LMB) and secondary (RMB) interaction with inversion.
- Pull speed is adjustable and frame-rate independent.
- Lever movement is smoothed using a pluggable speed curve (ease-in-out by default, linear optional).
- Automatically clamps starting lever rotation to min/max to prevent jerks on first interaction.
- Notifies listening nodes of current lever percentage (0.0–1.0) for activation logic.
- Fully editable rotation range via Vector2 for min/max degrees.
"""

#region Variables
## Stores the full range of motion of the lever handle
@export var rotation_range: Vector2 = Vector2(0.0,120.0)

## Speed at which the lever gets pulled
@export var pull_speed: float = 100.0   # degrees per second

## True if you wish to switch which way the primary and secondary buttons are pulling this switch
@export var invert_pull_control: bool = false
var pull_direction: float = -1.0       # multiplier for LMB/RMB

## Reference to the lever handle StaticBody3D
var lever_handle: StaticBody3D
#endregion

func _ready() -> void:
	super()
	# Lever handle is parent static body
	lever_handle = object_reference as Node3D
	assert(lever_handle, "LeverComponent must be a child of a Node3D/StaticBody3D")
	
	# Ensure the starting position of the lever handle exists within the specified rotations
	if (lever_handle.rotation_degrees.x < min(rotation_range.x, rotation_range.y) or lever_handle.rotation_degrees.x > max(rotation_range.x, rotation_range.y)):
		lever_handle.rotation_degrees.x = clamp(lever_handle.rotation_degrees.x, rotation_range.x, rotation_range.y)
		print("WARNING: Lever rotation was outside min/max rotation. Clamped to nearest one.")
		
	# Reverse LMB/RMB buttons
	if invert_pull_control == true:
		pull_direction = 1.0

func pre_interact() -> void:
	super()

# Called each frame while holding primary (LMB)
func interact(delta: float) -> void:
	super(delta)
	
	# If something else has determined this object should be interacted with, return.
	if not can_interact:
		return
		
	_rotate(delta, pull_direction)

# Called each frame while holding secondary (RMB)
func alt_interact(delta: float) -> void:
	super(delta)
	# If something else has determined this object should be interacted with, return.
	if not can_interact:
		return
		
	_rotate(delta, -pull_direction)
	
func post_interact() -> void:
	super()

## Rotates the lever handle in the provided dirction. Uses delta for smooth rotation.
func _rotate(delta: float, direction: float) -> void:
	## The current angle of the lever on this frame
	var current_angle: float = lever_handle.rotation_degrees.x

	# Compute what percentage of switched this lever is so far
	var min_rotation: float = rotation_range.x
	var max_rotation: float = rotation_range.y
	var percentage: float = (current_angle - min_rotation) / (max_rotation - min_rotation)
	percentage = clamp(percentage, 0.0, 1.0)  # prevents negative or >1 values

	# Speed multiplier using a smooth curve (parabola where speed is faster in the middle of pulling and slower at the ends)
	# If you want simple linear movement, just set the speed to 1
	# var speed_multiplier: float = 1.0
	var speed_multiplier: float = 0.001 + 0.999 * (0.1 + 4 * percentage * (1 - percentage))

	# Compute the angle that the lever should be on the next frame
	var new_angle: float = current_angle + pull_speed * speed_multiplier * direction * delta
	var low: float = min(min_rotation, max_rotation)
	var high: float = max(min_rotation, max_rotation)
	lever_handle.rotation_degrees.x = (clamp(new_angle, low, high))
	
	# Inform any listening nodes of how far the lever has been switched.
	# Activation is the responsibilty of listening nodes 
	# (e.g. a light decides if the lever is switched enough to turn on)
	notify_nodes(percentage)
