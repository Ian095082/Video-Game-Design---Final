extends Node

@export var warning_time := 60.0            
@export var warning_duration := 6.0        
@export var time_until_car := 240.0         
@export var car_scene: PackedScene          
@export var flip_car := false              
@export var drive_time := 6.0
@export var start_distance := 70.0          
@export var stop_distance := 10.0

var elapsed := 0.0
var warned := false
var triggered := false
var car_ready := false
var ended := false
var car: Node3D
var car_area: Area3D
var prompt: Label3D
var message_label: Label
var end_screen: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("CAR EVENT SCRIPT LOADED: warning at ", warning_time, "s, car at ", time_until_car, "s")

	if not InputMap.has_action("Interact"):
		InputMap.add_action("Interact")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_E
		InputMap.action_add_event("Interact", ev)

	_build_ui()


func _process(delta: float) -> void:
	# Count play time (not while paused)
	if not triggered and not get_tree().paused:
		elapsed += delta

		if not warned and elapsed >= warning_time:
			warned = true
			_show_message("A car is coming...", warning_duration)

		if elapsed >= time_until_car:
			_start_car_event()

	# Waiting for the player to reach the car
	if car_ready and not ended and is_instance_valid(car_area):
		var near := false
		for b in car_area.get_overlapping_bodies():
			if _is_player(b):
				near = true
				break
		prompt.visible = near
		if near and Input.is_action_just_pressed("Interact"):
			_end_game()


func _show_message(text: String, seconds: float) -> void:
	message_label.text = text
	message_label.visible = true
	if seconds > 0.0:
		await get_tree().create_timer(seconds).timeout
		if message_label.text == text:
			message_label.visible = false


func _start_car_event() -> void:
	triggered = true
	if not warned:
		_show_message("A car is coming...", warning_duration)
	print("CAR EVENT STARTED")

	var scene := get_tree().current_scene
	var start_marker := scene.find_child("CarStart", true, false) as Node3D
	var stop_marker := scene.find_child("CarStop", true, false) as Node3D
	var start_pos: Vector3
	var stop_pos: Vector3

	if start_marker and stop_marker:
		start_pos = start_marker.global_position
		stop_pos = stop_marker.global_position
	else:
		var base := Vector3.ZERO
		for n in get_tree().get_nodes_in_group("player"):
			if n is Node3D and not n.is_in_group("monster"):
				base = n.global_position
				break
		var cam := get_viewport().get_camera_3d()
		var fwd: Vector3 = -cam.global_transform.basis.z if cam else Vector3.FORWARD
		fwd.y = 0.0
		fwd = fwd.normalized()
		start_pos = _snap_to_ground(base + fwd * start_distance)
		stop_pos = _snap_to_ground(base + fwd * stop_distance)

	_spawn_car(start_pos, stop_pos)


func _snap_to_ground(pos: Vector3) -> Vector3:
	var space := get_viewport().world_3d.direct_space_state
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 4.0, pos + Vector3.DOWN * 40.0)
	var ex: Array[RID] = []
	for group_name in ["monster", "player"]:
		for n in get_tree().get_nodes_in_group(group_name):
			if n is CollisionObject3D:
				ex.append(n.get_rid())
	q.exclude = ex
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return pos
	return hit.position


func _spawn_car(start_pos: Vector3, stop_pos: Vector3) -> void:
	if car_scene:
		car = car_scene.instantiate() as Node3D
	else:
		car = _make_placeholder_car()

	get_tree().current_scene.add_child(car)
	car.global_position = start_pos
	car.look_at(Vector3(stop_pos.x, start_pos.y, stop_pos.z), Vector3.UP)
	if flip_car:
		car.rotate_y(PI)

	var tw := create_tween()
	tw.tween_property(car, "global_position", stop_pos, drive_time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.finished.connect(_on_car_arrived)


func _on_car_arrived() -> void:
	car_ready = true
	_show_message("The car is here! Get in!", 8.0)

	car_area = Area3D.new()
	car_area.monitoring = true
	car_area.collision_layer = 0
	car_area.collision_mask = 0xFFFFF
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 4.5
	shape.shape = sphere
	shape.position = Vector3(0, 1.0, 0)
	car_area.add_child(shape)
	car.add_child(car_area)

	prompt = Label3D.new()
	prompt.text = "Press E to get in the car"
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.no_depth_test = true
	prompt.font_size = 48
	prompt.pixel_size = 0.006
	prompt.position = Vector3(0, 2.6, 0)
	prompt.visible = false
	car.add_child(prompt)


func _is_player(b: Node) -> bool:
	if b.is_in_group("monster"):
		return false
	if b.is_in_group("player"):
		return true
	for c in b.get_children():
		if c.has_method("take_hit"):
			return true
	return false


func _end_game() -> void:
	ended = true
	prompt.visible = false
	message_label.visible = false

	# Fade to black, then show the end screen
	end_screen.modulate.a = 0.0
	end_screen.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var tw := create_tween()
	tw.tween_property(end_screen, "modulate:a", 1.0, 1.5)
	await tw.finished
	get_tree().paused = true


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _make_placeholder_car() -> Node3D:
	var root := Node3D.new()
	root.name = "EscapeCar"

	_add_box(root, Vector3(1.9, 0.7, 4.2), Vector3(0, 0.75, 0), Color(0.55, 0.05, 0.05))
	_add_box(root, Vector3(1.6, 0.6, 2.0), Vector3(0, 1.4, 0.3), Color(0.35, 0.04, 0.04))

	for x in [-0.95, 0.95]:
		for z in [-1.4, 1.4]:
			var wheel := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.4
			cyl.bottom_radius = 0.4
			cyl.height = 0.3
			wheel.mesh = cyl
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.05, 0.05, 0.05)
			wheel.material_override = m
			wheel.rotation_degrees = Vector3(0, 0, 90)
			wheel.position = Vector3(x, 0.4, z)
			root.add_child(wheel)

	# Headlights (the front of the car is -Z)
	for x in [-0.6, 0.6]:
		var bulb := _add_box(root, Vector3(0.3, 0.2, 0.1), Vector3(x, 0.8, -2.12), Color(1, 0.95, 0.7))
		var bm := bulb.material_override as StandardMaterial3D
		bm.emission_enabled = true
		bm.emission = Color(1, 0.95, 0.7)
		bm.emission_energy_multiplier = 3.0

		var light := SpotLight3D.new()
		light.position = Vector3(x, 0.8, -2.2)
		light.spot_range = 30.0
		light.spot_angle = 35.0
		light.light_energy = 4.0
		root.add_child(light)

	return root


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	message_label = Label.new()
	message_label.position = Vector2(20, 60)
	message_label.add_theme_font_size_override("font_size", 24)
	message_label.visible = false
	layer.add_child(message_label)

	end_screen = ColorRect.new()
	(end_screen as ColorRect).color = Color(0, 0, 0, 0.85)
	end_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_screen.visible = false
	layer.add_child(end_screen)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_screen.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 30)
	center.add_child(box)

	var title := Label.new()
	title.text = "YOU ESCAPED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	box.add_child(title)

	var button := Button.new()
	button.text = "Play Again"
	button.add_theme_font_size_override("font_size", 32)
	button.pressed.connect(_restart)
	box.add_child(button)
