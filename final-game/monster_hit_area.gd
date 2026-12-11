extends Area3D

func _physics_process(_delta):
	for body in get_overlapping_bodies():
		if body.is_in_group("player"):
			var health = body.get_node_or_null("Health")
			if health:
				health.take_hit()
