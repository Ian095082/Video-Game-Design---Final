extends Control


func _ready() -> void:
	$cutscene_ui/cutsceneui2/AnimationPlayer.play("fade")
	await get_tree().create_timer(1.0, false).timeout
	get_tree().change_scene_to_file("res://trailer_park.tscn")
