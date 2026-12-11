extends Area3D

@export var weapon_scene: PackedScene
@export var pickup_radius := 2.5
@export var firing_script_path := "res://shotgun.gd"   
@export var gun_length := 0.8                           
@export var hold_position := Vector3(0.3, -0.3, -0.8)  
@export var flip_gun := false                           

var prompt: Label3D


func _ready() -> void:
	print("PICKUP SCRIPT V7 LOADED")

	monitoring = true
	collision_mask = 0xFFFFF

	for c in find_children("*", "CollisionShape3D", true, false):
		c.shape = c.shape.duplicate()
		if c.shape is SphereShape3D:
			c.shape.radius = pickup_radius
		elif c.shape is BoxShape3D:
			c.shape.size = Vector3(pickup_radius * 2.0, 3.0, pickup_radius * 2.0)

	if not InputMap.has_action("Interact"):
		InputMap.add_action("Interact")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_E
		InputMap.action_add_event("Interact", ev)

	prompt = Label3D.new()
	prompt.text = "Press E to pick up"
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.no_depth_test = true
	prompt.font_size = 48
	prompt.pixel_size = 0.005
	prompt.position = Vector3(0, 1.0, 0)
	prompt.visible = false
	add_child(prompt)

	if weapon_scene == null:
		var p := _find_weapon_scene()
		print("WEAPON SCENE EMPTY, auto-found: ", p)
		if p != "":
			weapon_scene = load(p)


func _find_player() -> Node3D:
	for b in get_overlapping_bodies():
		if b.is_in_group("monster"):
			continue
		var has_health := false
		for c in b.get_children():
			if c.has_method("take_hit"):
				has_health = true
				break
		if b.is_in_group("player") or has_health:
			return b
	return null


func _process(_delta: float) -> void:
	var p := _find_player()
	prompt.visible = p != null
	if p != null and Input.is_action_just_pressed("Interact"):
		print("E KEY DETECTED")
		pickup_weapon(p)


func pickup_weapon(_player: Node3D) -> void:
	if weapon_scene == null:
		print("ERROR: WEAPON SCENE NOT ASSIGNED")
		return

	var cam := get_viewport().get_camera_3d()
	if cam == null:
		print("ERROR: no active Camera3D")
		return

	
	for child in cam.get_children():
		if child.is_in_group("held_weapon"):
			child.queue_free()

	var gun: Node3D = weapon_scene.instantiate()
	gun.add_to_group("held_weapon")


	if gun.get_script() == null:
		var s: Script = load(firing_script_path)
		if s == null:
			print("ERROR: ", firing_script_path, " not found")
		else:
			gun.set_script(s)
			if not gun.has_method("_fire"):
				print("ERROR: ", firing_script_path, " has no _fire function. Paste the firing script into it.")

	
	_fit_model(gun)

	
	if "flash_offset" in gun:
		gun.set("flash_offset", Vector3(0, 0, -gun_length * 0.5))

	cam.add_child(gun)
	gun.position = hold_position
	gun.rotation = Vector3.ZERO
	gun.scale = Vector3.ONE
	AmmoManager.add_ammo(0) # NEW: Gives 4 starting shells and shows the HUD

	print("GUN EQUIPPED. script=", gun.get_script(), " cam=", cam.get_path())

	var pickup_root: Node = owner if owner else self
	pickup_root.queue_free()


func _collect_bounds(node: Node, xform: Transform3D, out: Array) -> void:
	for child in node.get_children():
		var t := xform
		if child is Node3D:
			t = xform * child.transform
		if child is MeshInstance3D and child.mesh:
			out.append(t * child.get_aabb())
		_collect_bounds(child, t, out)


func _fit_model(gun: Node3D) -> void:
	var boxes: Array = []
	_collect_bounds(gun, Transform3D.IDENTITY, boxes)
	if boxes.is_empty():
		print("FIT: no meshes found in the gun scene")
		return

	var b: AABB = boxes[0]
	for i in range(1, boxes.size()):
		b = b.merge(boxes[i])

	var size := b.size
	var longest := maxf(size.x, maxf(size.y, size.z))
	if longest <= 0.0:
		print("FIT: model has zero size")
		return
	var k := gun_length / longest
	print("FIT: model size=", size, " scale factor=", k)

	
	var pivot := Node3D.new()
	pivot.name = "ModelPivot"
	for child in gun.get_children():
		gun.remove_child(child)
		pivot.add_child(child)
	gun.add_child(pivot)

	# Turn the model so its longest side (the barrel) points forward (-Z)
	var rot := Basis.IDENTITY
	if size.x >= size.y and size.x >= size.z:
		rot = Basis(Vector3.UP, PI / 2.0)
	elif size.y >= size.x and size.y >= size.z:
		rot = Basis(Vector3.RIGHT, -PI / 2.0)
	if flip_gun:
		rot = Basis(Vector3.UP, PI) * rot

	pivot.basis = rot * Basis.from_scale(Vector3.ONE * k)
	pivot.position = -(pivot.basis * b.get_center())


func _find_weapon_scene(path: String = "res://") -> String:
	var dir := DirAccess.open(path)
	if dir == null:
		return ""
	var best := ""
	dir.list_dir_begin()
	var f := dir.get_next()
	while f != "":
		if dir.current_is_dir():
			if not f.begins_with("."):
				var found := _find_weapon_scene(path.path_join(f))
				if found != "" and (best == "" or found.to_lower().contains("held")):
					best = found
		else:
			var n := f.to_lower()
			if n.ends_with(".tscn") and n.contains("shotgun") and not n.contains("pickup"):
				if best == "" or n.contains("held"):
					best = path.path_join(f)
		f = dir.get_next()
	return best
