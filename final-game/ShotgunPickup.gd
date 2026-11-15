
extends Area3D

@export var weapon_scene: PackedScene

var player_nearby: bool = false
var player: Node3D = null


func _ready() -> void:
	print("SHOTGUN PICKUP READY")

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(_delta: float) -> void:

	if player_nearby and Input.is_action_just_pressed("Interact"):

		print("E PRESSED - PICKING UP SHOTGUN")

		pickup_weapon()


func _on_body_entered(body: Node3D) -> void:

	if body.is_in_group("player"):
		player_nearby = true
		player = body

		print("PLAYER DETECTED - PRESS E")


func _on_body_exited(body: Node3D) -> void:

	if body == player:
		player_nearby = false
		player = null


func pickup_weapon() -> void:

	if player == null:
		return

	if weapon_scene == null:
		print("ERROR: WEAPON SCENE NOT ASSIGNED")
		return

	if player.has_method("equip_weapon"):

		player.equip_weapon(weapon_scene)

		print("SHOTGUN PICKED UP!")

		queue_free()

	else:
		print("ERROR: PLAYER HAS NO equip_weapon FUNCTION")
