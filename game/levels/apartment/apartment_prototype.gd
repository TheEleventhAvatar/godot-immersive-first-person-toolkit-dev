extends Node3D

## Setup script for the apartment prototype greybox scene.
## Wires up the lever-to-spotlight connection and prints debug info.

func _ready() -> void:
	print("[ApartmentPrototype] === Greybox Apartment Loaded ===")
	print("[ApartmentPrototype] Rooms: Living Room, Kitchen, Hallway, Bedroom, Bathroom, Closet (NE corner of Bedroom)")
	print("[ApartmentPrototype] Front entrance: gap in south wall near Hallway (x=8-10)")
	print("[ApartmentPrototype] Use WASD to move, mouse to look, LMB/RMB to interact, E to lean right, Q to lean left")
	print("[ApartmentPrototype] Shift to sprint, Ctrl to crouch, Space to jump, Esc to quit")

	# Wire the lever component to the spotlight so pulling the lever controls light energy
	_setup_lever_spotlight()

	# Verify all required nodes are present
	_verify_setup()

## Finds the LeverComponent inside the DefaultLever instance and connects it to the Spotlight.
func _setup_lever_spotlight() -> void:
	var lever_handle: Node = get_node_or_null("Interactables/LeverGroup/DefaultLever/PivotPoint/LeverHandle")
	var lever_component: Node = null
	var spotlight_target: Node = get_node_or_null("Interactables/LeverGroup/Spotlight_Living")

	if lever_handle:
		# LeverComponent is a child of LeverHandle; search for it by type name
		for child in lever_handle.get_children():
			if child.get_class() == "Node" and child.has_method("notify_nodes"):
				lever_component = child
				break
		# Fallback: try to get it by name
		if not lever_component:
			lever_component = lever_handle.get_node_or_null("LeverComponent")

	if lever_component and spotlight_target:
		# Set the nodes_to_affect array so the lever calls execute(percentage) on the spotlight
		lever_component.set("nodes_to_affect", [spotlight_target])
		print("[ApartmentPrototype] Lever wired to Spotlight_Living successfully.")
	else:
		if not lever_component:
			printerr("[ApartmentPrototype] ERROR: Could not find LeverComponent under DefaultLever!")
		if not spotlight_target:
			printerr("[ApartmentPrototype] ERROR: Could not find Spotlight_Living!")

## Checks that all expected nodes exist and prints their status.
func _verify_setup() -> void:
	var checks: Dictionary = {
		"Player": $Player != null,
		"Door_LivingRoom": $Doors/Door_LivingRoom != null,
		"DefaultLever": $Interactables/LeverGroup/DefaultLever != null,
		"Spotlight_Living": $Interactables/LeverGroup/Spotlight_Living != null,
		"GrabbableCube": $Interactables/GrabbableCube != null,
		"Floor": $ApartmentGeometry/Floor != null,
		"DirectionalLight3D": $Lighting/DirectionalLight3D != null,
		"WorldEnvironment": $WorldEnvironment != null,
	}
	for check_name: String in checks:
		var status: String = "OK" if checks[check_name] else "MISSING"
		print("[ApartmentPrototype] %s: %s" % [check_name, status])