extends CharacterBody3D

@export var max_health := 100.0
@export var chase_speed := 2.0
@export var stop_distance := 1.5
@export var flip_facing := false      
@export var attack_cooldown := 1.0
@export var model_y_offset := 0.0    
@export var bar_height := 2.2
@export var bar_size := Vector2(1.2, 0.12)
@export var respawn := true
@export var respawn_time := 60.0

var health := 100.0
var dead := false
var player: Node3D
var health_bar: MeshInstance3D
var spawn_position: Vector3
var _start_layer := 1
var _start_mask := 1
var _can_attack := true
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

const BAR_SHADER := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled;
uniform float fill : hint_range(0.0, 1.0) = 1.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	if (UV.x <= fill) {
		ALBEDO = vec3(0.9, 0.05, 0.05);
	} else {
		ALBEDO = vec3(0.12, 0.0, 0.0);
	}
}
"""


func _ready() -> void:
	# The zombie is a monster, never a player
	remove_from_group("player")
	add_to_group("monster")

	health = max_health
	spawn_position = global_position
	_start_layer = collision_layer
	_start_mask = collision_mask

	var model := get_node_or_null("Aberration_Armature")
	if model:
		model.position.y += model_y_offset

	_create_health_bar()


func _find_player() -> Node3D:
	for n in get_tree().get_nodes_in_group("player"):
		if n != self and not n.is_in_group("monster") and n is Node3D:
			return n
	return null


func _create_health_bar() -> void:
	var quad := QuadMesh.new()
	quad.size = bar_size

	var shader := Shader.new()
	shader.code = BAR_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("fill", 1.0)

	health_bar = MeshInstance3D.new()
	health_bar.mesh = quad
	health_bar.material_override = mat
	health_bar.position = Vector3(0, bar_height, 0)
	add_child(health_bar)


func take_damage(amount: float) -> void:
	if dead:
		return
	health -= amount
	print("Monster health: ", health)
	health_bar.material_override.set_shader_parameter("fill", clampf(health / max_health, 0.0, 1.0))
	if health <= 0.0:
		die()


func die() -> void:
	dead = true
	print("ZOMBIE DIED, reporting kill")
	get_tree().call_group("kill_counter", "on_monster_killed")   

	velocity = Vector3.ZERO
	remove_from_group("monster")
	health_bar.hide()
	hide()                  
	collision_layer = 0     
	collision_mask = 0

	if respawn:
		await get_tree().create_timer(respawn_time).timeout
		_respawn()
	else:
		var root: Node = owner if owner else get_parent()
		root.queue_free()


func _respawn() -> void:
	global_position = spawn_position
	velocity = Vector3.ZERO
	health = max_health
	health_bar.material_override.set_shader_parameter("fill", 1.0)
	collision_layer = _start_layer
	collision_mask = _start_mask
	add_to_group("monster")
	health_bar.show()
	show()
	_can_attack = true
	dead = false


func _physics_process(delta: float) -> void:
	if dead:
		return

	
	if player == null or not is_instance_valid(player):
		player = _find_player()
		if player == null:
			return

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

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
