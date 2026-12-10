extends Node3D

@export var damage_per_pellet := 25.0
@export var pellets := 8
@export var spread_degrees := 10.0
@export var max_range := 40.0
@export var fire_delay := 0.9

var _can_fire := true

func _ready() -> void:
	print("SHOTGUN SCRIPT READY")
	if not InputMap.has_action("shoot"):
		InputMap.add_action("shoot")
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("shoot", ev)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		print("MOUSE CLICK RECEIVED")
	if event.is_action_pressed("shoot") and _can_fire:
		_fire()

func _fire() -> void:
	_can_fire = false
	print("1. FIRE called")

	var cam := get_viewport().get_camera_3d()
	if cam == null:
		print("ERROR: no active Camera3D")
		_can_fire = true
		return
	var origin := cam.global_position
	var space := get_world_3d().direct_space_state
	var player := get_tree().get_first_node_in_group("player")
	var spread := deg_to_rad(spread_degrees)

	for i in pellets:
		var dir := -cam.global_transform.basis.z
		dir = dir.rotated(cam.global_transform.basis.x, randf_range(-spread, spread))
		dir = dir.rotated(cam.global_transform.basis.y, randf_range(-spread, spread))

		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * max_range)
		if player is CollisionObject3D:
			query.exclude = [player.get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			print("2. pellet hit nothing")
			continue
		print("2. pellet hit: ", hit.collider.get_path())
		var target: Node = hit.collider
		while target and not target.has_method("take_damage"):
			target = target.get_parent()
		if target:
			print("3. calling take_damage on: ", target.name)
			target.take_damage(damage_per_pellet)
		else:
			print("ERROR: hit object has no take_damage() on it or its parents")

	await get_tree().create_timer(fire_delay).timeout
	_can_fire = true
