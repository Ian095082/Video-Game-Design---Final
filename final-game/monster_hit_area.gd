extends Area3D
# MONSTER HIT ZONE - put this on an "Area3D" that is a CHILD of the Monster.
# Whenever the player is inside this zone, the player gets hit.

func _physics_process(_delta):
	for body in get_overlapping_bodies():
		if body.is_in_group("player"):
			var health = body.get_node_or_null("Health")
			if health:
				health.take_hit()
