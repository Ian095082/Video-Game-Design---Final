extends CharacterBody3D

const CHASE_SPEED = 0.0

@export var max_health := 100.0
var health := 100.0
var health_label: Label3D

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var player: Node3D


func _ready():
	health = max_health
	player = get_tree().get_first_node_in_group("player")

	if player:
		print("PLAYER FOUND!")
	else:
		print("PLAYER NOT FOUND!")

	# Floating health text above the monster
	health_label = Label3D.new()
	health_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	health_label.no_depth_test = true
	health_label.font_size = 64
	health_label.pixel_size = 0.01
	health_label.position = Vector3(0, 2.5, 0)  # raise or lower to sit above the head
	add_child(health_label)
	_update_label()


func take_damage(amount: float) -> void:
	health -= amount
	print("Monster health: ", health)
	_update_label()
	if health <= 0.0:
		die()


func _update_label() -> void:
	health_label.text = "HP: %d" % max(health, 0)


func die() -> void:
	queue_free()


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

	# Move toward player
	if distance > 1.0:
		direction = direction.normalized()
		velocity.x = direction.x * CHASE_SPEED
		velocity.z = direction.z * CHASE_SPEED
	else:
		velocity.x = 0
		velocity.z = 0

	move_and_slide()
