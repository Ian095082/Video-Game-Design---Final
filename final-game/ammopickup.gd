extends Area3D

@export var shells_to_add := 1
@export var pickup_radius := 1.5

func _ready() -> void:
	monitoring = true
	collision_mask = 0xFFFFF # Detects all physics layers automatically

	# Auto-size the CollisionShape3D if it's too small
	for c in find_children("*", "CollisionShape3D", true, false):
		c.shape = c.shape.duplicate()
		if c.shape is SphereShape3D and c.shape.radius < pickup_radius:
			c.shape.radius = pickup_radius
		elif c.shape is BoxShape3D:
			c.shape.size = Vector3(pickup_radius * 2.0, 2.0, pickup_radius * 2.0)

	# Automatically connect body_entered in code so you don't have to use the Node tab
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and not body.is_in_group("monster"):
		if AmmoManager.current_ammo < AmmoManager.max_ammo:
			AmmoManager.add_ammo(shells_to_add)
			var pickup_root: Node = owner if owner and owner != get_tree().current_scene else self
			pickup_root.queue_free()
