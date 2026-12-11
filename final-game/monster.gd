extends CharacterBody3D

@export var spawn_delay := 10.0
@export var spawn_sound: AudioStream
@export var spawn_sound_3d := false
@export var player_dialogue := "What was that noise?!" # NEW: Player's reaction text
@export var dialogue_delay := 0.8 # NEW: Slight pause so the screech hits before the player speaks
@export var dialogue_duration := 3.5 # NEW: How long the subtitle stays on screen
@export var player_voice: AudioStream # NEW: Optional voice-over audio file
@export var chase_speed := 2.5
@export var stop_distance := 1.5
@export var flip_facing := false      
@export var attack_cooldown := 1.0
@export var stun_duration := 5.0
@export var model_y_offset := 0.0     
@export var label_height := 2.2

var stun_timer := 0.0
var is_spawned := false
var player: Node3D
var stun_label: Label3D
var dialogue_label: Label # NEW: Bottom-screen subtitle label
var _can_attack := true
var _start_layer := 1
var _start_mask := 1
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	remove_from_group("player")
	
	_start_layer = collision_layer
	_start_mask = collision_mask

	var model := get_node_or_null("Aberration_Armature")
	if model:
		model.position.y += model_y_offset

	_create_stun_label()
	_create_dialogue_ui() # NEW: Build the bottom-screen subtitle box

	if spawn_delay > 0.0:
		hide()
		collision_layer = 0
		collision_mask = 0
		set_physics_process(false)
		await get_tree().create_timer(spawn_delay).timeout
		if not is_instance_valid(self):
			return

	_spawn_in()


func _spawn_in() -> void:
	is_spawned = true
	add_to_group("monster")
	collision_layer = _start_layer
	collision_mask = _start_mask
	show()
	set_physics_process(true)
	_play_spawn_sound()
	_trigger_player_dialogue() # NEW: Trigger the player's reaction


func _play_spawn_sound() -> void:
	if spawn_sound == null:
		return

	if spawn_sound_3d:
		var audio_3d := AudioStreamPlayer3D.new()
		audio_3d.stream = spawn_sound
		add_child(audio_3d)
		audio_3d.play()
		audio_3d.finished.connect(audio_3d.queue_free)
	else:
		var audio := AudioStreamPlayer.new()
		audio.stream = spawn_sound
		add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)


# NEW: Creates a clean subtitle label pinned to the bottom of the screen
func _create_dialogue_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	dialogue_label = Label.new()
	dialogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dialogue_label.offset_left = 100.0
	dialogue_label.offset_right = -100.0
	dialogue_label.offset_top = -120.0
	dialogue_label.offset_bottom = -40.0
	dialogue_label.add_theme_font_size_override("font_size", 24)
	dialogue_label.add_theme_color_override("font_color", Color.WHITE)
	dialogue_label.add_theme_color_override("font_outline_color", Color.BLACK)
	dialogue_label.add_theme_constant_override("outline_size", 6)
	dialogue_label.hide()
	canvas.add_child(dialogue_label)


# NEW: Shows the subtitle and plays optional voice audio after a short reaction delay
func _trigger_player_dialogue() -> void:
	if player_dialogue.is_empty() and player_voice == null:
		return

	if dialogue_delay > 0.0:
		await get_tree().create_timer(dialogue_delay).timeout
		if not is_instance_valid(self):
			return

	if not player_dialogue.is_empty():
		dialogue_label.text = player_dialogue
		dialogue_label.show()

	if player_voice != null:
		var voice_audio := AudioStreamPlayer.new()
		voice_audio.stream = player_voice
		add_child(voice_audio)
		voice_audio.play()
		voice_audio.finished.connect(voice_audio.queue_free)

	await get_tree().create_timer(dialogue_duration).timeout
	if is_instance_valid(dialogue_label):
		dialogue_label.hide()


func _find_player() -> Node3D:
	for n in get_tree().get_nodes_in_group("player"):
		if n != self and not n.is_in_group("monster") and n is Node3D:
			return n
	return null


func _create_stun_label() -> void:
	stun_label = Label3D.new()
	stun_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	stun_label.no_depth_test = true
	stun_label.font_size = 48
	stun_label.outline_size = 12
	stun_label.modulate = Color(1.0, 0.9, 0.2)
	stun_label.position = Vector3(0, label_height, 0)
	stun_label.hide()
	add_child(stun_label)


func take_damage(_amount: float = 0.0) -> void:
	if not is_spawned:
		return
	stun(stun_duration)


func stun(duration: float = 5.0) -> void:
	if not is_spawned:
		return
	stun_timer = duration
	velocity.x = 0.0
	velocity.z = 0.0
	stun_label.text = "STUNNED (%.1fs)" % stun_timer
	stun_label.show()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	if stun_timer > 0.0:
		stun_timer -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		
		if stun_timer > 0.0:
			stun_label.text = "STUNNED (%.1fs)" % stun_timer
		else:
			stun_label.hide()
			
		move_and_slide()
		return

	if player == null or not is_instance_valid(player):
		player = _find_player()
		if player == null:
			return

	var to_player: Vector3 = player.global_position - global_position
	to_player.y = 0.0
	var distance := to_player.length()

	if distance > stop_distance:
		var dir := to_player.normalized()
		velocity.x = dir.x * chase_speed
		velocity.z = dir.z * chase_speed
		rotation.y = atan2(-to_player.x, -to_player.z) + (PI if flip_facing else 0.0)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		if _can_attack:
			_attack()

	move_and_slide()


func _attack() -> void:
	_can_attack = false
	var hit_done := false
	for child in player.get_children():
		if child.has_method("take_hit"):
			child.take_hit()
			hit_done = true
			break
	if not hit_done:
		print("Zombie attacks, but no child of the player has take_hit()")
	await get_tree().create_timer(attack_cooldown).timeout
	_can_attack = true
