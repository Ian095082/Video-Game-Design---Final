
extends Area3D

@export var weapon_scene: PackedScene

var player_nearby = false
var player: Node3D = null


func _ready() -> void:
	print("SHOTGUN PICKUP SCRIPT STARTED")

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(_delta: float) -> void:

	if player_nearby and Input.is_action_just_pressed("Interact"):
		print("E KEY DETECTED")

		pickup_weapon()


func _on_body_entered(body: Node3D) -> void:

	print("BODY ENTERED: ", body.name)

	if body.is_in_group("player"):
		print("PLAYER DETECTED")

		player_nearby = true
		player = body


func _on_body_exited(body: Node3D) -> void:

	if body == player:
		print("PLAYER LEFT PICKUP")

		player_nearby = false
		player = null


func pickup_weapon() -> void:

	if player == null:
		print("ERROR: PLAYER IS NULL")
		return

	print("ATTEMPTING TO EQUIP WEAPON")

	if weapon_scene == null:
		print("ERROR: WEAPON SCENE NOT ASSIGNED")
		return

	if player.has_method("equip_weapon"):
		player.equip_weapon(weapon_scene)
		queue_free()
	else:
		print("ERROR: PLAYER DOES NOT HAVE equip_weapon()")
		
		
