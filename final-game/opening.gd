extends Node3D


# Called when the node enters the scene tree for the first time
func _ready() -> void:
	$AnimationPlayer.play("intro")
	await get_tree().create_timer(0.50, false).timeout
	$cutscene_ui/AnimationPlayer.play("Fade")
	await get_tree().create_timer(1.0, false).timeout
	get_tree().change_scene_to_file("res://trailer_park.tscn")
