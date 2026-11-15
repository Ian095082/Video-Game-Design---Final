
extends CharacterBody3D

const CHASE_SPEED = 0.0

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var player: Node3D


func _ready():
	player = get_tree().get_first_node_in_group("player")

	if player:
		print("PLAYER FOUND!")
	else:
		print("PLAYER NOT FOUND!")


func _physics_process(delta):

	if player == null:
		return

	# Apply gravity
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0

	# Calculate direction to player
	var direction = player.global_position - global_position
	direction.y = 0

	# Calculate distance
	var distance = direction.length()

	print("Distance to player: ", distance)

	# Move toward player
	if distance > 1.0:
		direction = direction.normalized()
		velocity.x = direction.x * CHASE_SPEED
		velocity.z = direction.z * CHASE_SPEED
	else:
		velocity.x = 0
		velocity.z = 0

	move_and_slide()
