extends CharacterBody3D

const CHASE_SPEED = 3.5

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

@export var player: Node3D
@export var anim_player: AnimationPlayer

func _ready():
	if not anim_player:
		anim_player = find_child("AnimationPlayer", true, false)
	
	if anim_player and anim_player.has_animation("crawl"):
		anim_player.get_animation("crawl").loop_mode = Animation.LOOP_LINEAR
		anim_player.play("crawl")
	
	# Automatically find your Player scene via the "player" group
	if not player:
		player = get_tree().get_first_node_in_group("player")

func _physics_process(delta):
	if not is_on_floor():
		velocity.y -= gravity * delta

	if not player:
		return

	# Calculate flat ground direction toward the player
	var target_pos = Vector3(player.global_position.x, global_position.y, player.global_position.z)
	var direction = (target_pos - global_position).normalized()
	
	# Rotate the monster to face the player
	if global_position.distance_to(target_pos) > 0.1:
		look_at(target_pos, Vector3.UP)
	
	# Move toward the player
	velocity.x = direction.x * CHASE_SPEED
	velocity.z = direction.z * CHASE_SPEED
	
	if anim_player and anim_player.has_animation("walk_limp") and not anim_player.is_playing():
		anim_player.play("walk_limp")

	move_and_slide()
