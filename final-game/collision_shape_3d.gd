extends Area3D

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("give_shotgun"):
		body.give_shotgun()
		get_parent().queue_free() if get_parent() != get_tree().current_scene else queue_free()

@export var health := 100.0

func take_damage(amount: float) -> void:
	health -= amount
	print("Monster health: ", health)
	if health <= 0.0:
		die()

func die() -> void:
	queue_free()
