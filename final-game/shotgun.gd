extends Node3D

@export var shot_sound: AudioStream
@export var empty_sound: AudioStream
@export var damage_per_pellet := 5.0
@export var pellets := 8
@export var spread_degrees := 10.0
@export var max_range := 40.0
@export var fire_delay := 0.9
@export var flash_offset := Vector3(0, 0, -0.7)
@export var flash_time := 0.06
@export var volume_db := 6.0

var _audio: AudioStreamPlayer
var _empty_audio: AudioStreamPlayer
var _flash_light: OmniLight3D
var _flash_mesh: MeshInstance3D
var _can_fire := true


func _ready() -> void:
	print("SHOTGUN SCRIPT READY. held = ", is_in_group("held_weapon"))

	if shot_sound == null and ResourceLoader.exists("res://shot_sound.wav"):
		shot_sound = load("res://shot_sound.wav")
	if shot_sound == null:
		shot_sound = _make_shot_sound()

	_audio = AudioStreamPlayer.new()
	_audio.stream = shot_sound
	_audio.volume_db = volume_db
	add_child(_audio)

	# Loads your custom file if named empty_sound.wav, otherwise uses _make_empty_sound()
	if empty_sound == null and ResourceLoader.exists("res://empty_sound.wav"):
		empty_sound = load("res://empty_sound.wav")
	if empty_sound == null:
		empty_sound = _make_empty_sound()

	_empty_audio = AudioStreamPlayer.new()
	_empty_audio.stream = empty_sound
	_empty_audio.volume_db = volume_db
	add_child(_empty_audio)

	if not InputMap.has_action("shoot"):
		InputMap.add_action("shoot")
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("shoot", ev)

	_setup_flash()


func _make_shot_sound() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.45)
	var data := PackedByteArray()
	data.resize(count * 2)
	var lp := 0.0
	for i in count:
		var t := float(i) / rate
		var env := exp(-t * 9.0)
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.35)
		var boom := sin(TAU * 70.0 * t) * exp(-t * 14.0)
		var s: float = clampf((lp * 0.9 + boom * 0.8) * env * 1.5, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


func _make_empty_sound() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.06)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / rate
		var env := exp(-t * 80.0)
		var click := sin(TAU * 1400.0 * t) * env
		data.encode_s16(i * 2, int(clampf(click, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


func _setup_flash() -> void:
	var holder := Node3D.new()
	holder.position = flash_offset
	add_child(holder)

	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(1.0, 0.7, 0.3)
	_flash_light.light_energy = 6.0
	_flash_light.omni_range = 8.0
	_flash_light.visible = false
	holder.add_child(_flash_light)

	_flash_mesh = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.08
	sphere.height = 0.16
	_flash_mesh.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.8, 0.4)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.7, 0.2)
	mat.emission_energy_multiplier = 4.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mesh.material_override = mat
	_flash_mesh.visible = false
	holder.add_child(_flash_mesh)


func _flash() -> void:
	_flash_light.visible = true
	_flash_mesh.visible = true
	await get_tree().create_timer(flash_time).timeout
	_flash_light.visible = false
	_flash_mesh.visible = false


func _input(event: InputEvent) -> void:
	if not is_in_group("held_weapon"):
		return
	if event.is_action_pressed("shoot") and _can_fire:
		_fire()


func _fire() -> void:
	if not AmmoManager.use_ammo(1):
		print("EMPTY CLICK")
		_empty_audio.play()
		return
	
	_can_fire = false
	print("FIRE")
	_flash()
	_audio.play()

	var cam := get_viewport().get_camera_3d()
	if cam == null:
		print("ERROR: no active Camera3D")
		_can_fire = true
		return
	var origin := cam.global_position
	var space := get_world_3d().direct_space_state
	var spread := deg_to_rad(spread_degrees)

	var exclude: Array[RID] = []
	var n: Node = get_parent()
	while n:
		if n is CollisionObject3D:
			exclude.append(n.get_rid())
		n = n.get_parent()

	for i in pellets:
		var dir := -cam.global_transform.basis.z
		dir = dir.rotated(cam.global_transform.basis.x, randf_range(-spread, spread))
		dir = dir.rotated(cam.global_transform.basis.y, randf_range(-spread, spread))

		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * max_range)
		query.exclude = exclude
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue

		var target: Node = hit.collider
		while target and not target.has_method("take_damage"):
			target = target.get_parent()
		if target:
			print("HIT: ", target.name)
			target.take_damage(damage_per_pellet)

	await get_tree().create_timer(fire_delay).timeout
	_can_fire = true
