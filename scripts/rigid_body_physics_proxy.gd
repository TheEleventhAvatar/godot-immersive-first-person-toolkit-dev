class_name RigidBodyPhysicsProxy
extends RigidBody3D

## Emitted every physics step to allow other scripts/components to respond to physics integration.
## Passes the PhysicsDirectBodyState3D object so listeners can query velocity, contacts, etc.
signal physics_integrated(state: PhysicsDirectBodyState3D)

func _ready() -> void:
	# Enable contact monitoring so we can query collisions during physics
	contact_monitor = true
	
	# Limit how many simultaneous contacts are reported 
	max_contacts_reported = 4

# This function is called every physics frame (fixed timestep)
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	# Emit our custom signal so other components can react to physics state
	physics_integrated.emit(state)
