
extends CharacterBody3D

const SPEED = 4.5
const MOUSE_SENSITIVITY = 0.002

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

var dialogue_active = true

var equipped_weapon: Node3D = null

@onready var interaction_ray = $CameraPivot/Camera3D/InteractionRay
@onready var weapon_holder = $CameraPivot/Camera3D/WeaponHolder
@onready var footstep_player = $FootstepPlayer
@onready var flashlight_player = $FlashlightPlayer
@onready var dialogue = $player_ui/DialogueLayer/DialogueContainer

var footstep_timer = 0.0
var footstep_interval = 1.0

var flashlight_timer = 0.0
var flashlight_interval = 1.0


func _ready():

	add_to_group("player")

	# Prevent player controls during opening dialogue
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	await get_tree().process_frame

	if dialogue == null:
		push_error("DialogueContainer could not be found!")
		dialogue_active = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return

	await dialogue.play_intro()

	# Restore player controls
	dialogue_active = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:

	if dialogue_active:
		return

	# Flashlight toggle
	if Input.is_action_just_pressed("Flashlight"):
		$Flashlight.visible = !$Flashlight.visible
		$FlashlightPlayer.play()

	# Door interaction
	if Input.is_action_just_pressed("Interact"):

		interaction_ray.force_raycast_update()

		if interaction_ray.is_colliding():
			var target = interaction_ray.get_collider()

			while target != null:

				if target.has_method("toggle_door"):
					target.toggle_door()
					break

				target = target.get_parent()

func equip_weapon(weapon_scene: PackedScene) -> void:

	if weapon_scene == null:
		return

	if equipped_weapon != null:
		equipped_weapon.queue_free()

	equipped_weapon = weapon_scene.instantiate()
	weapon_holder.add_child(equipped_weapon)

	equipped_weapon.position = Vector3.ZERO
	equipped_weapon.rotation_degrees = Vector3.ZERO
	equipped_weapon.scale = Vector3(0.25, 0.25, 0.25)

	print("SHOTGUN EQUIPPED!")

func _unhandled_input(event):

	if dialogue_active:
		return

	# Mouse camera movement
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)

	# ESC cursor
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _physics_process(delta):

	if dialogue_active:
		velocity = Vector3.ZERO
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	# WASD movement
	var input_dir = Vector2.ZERO

	if Input.is_key_pressed(KEY_W):
		input_dir.y += 1

	if Input.is_key_pressed(KEY_S):
		input_dir.y -= 1

	if Input.is_key_pressed(KEY_A):
		input_dir.x -= 1

	if Input.is_key_pressed(KEY_D):
		input_dir.x += 1

	input_dir = input_dir.normalized()

	# Flatten forward and right vectors
	var forward = -global_transform.basis.z
	forward.y = 0
	forward = forward.normalized()

	var right = global_transform.basis.x
	right.y = 0
	right = right.normalized()

	var direction = (right * input_dir.x + forward * -input_dir.y).normalized()

	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()

	# Footstep sounds
	var horizontal_speed = Vector2(velocity.x, velocity.z).length()

	if is_on_floor() and horizontal_speed > 0.1:

		footstep_timer -= delta

		if footstep_timer <= 0:

			if footstep_player.stream != null:
				footstep_player.play()

			footstep_timer = footstep_interval

	else:
		footstep_timer = 0.0
