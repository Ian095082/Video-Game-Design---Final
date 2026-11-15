extends Node3D

var opened = false

func toggle_door():

	if $AnimationPlayer.current_animation != "door":
		opened = !opened
		
	$AudioStreamPlayer3D.play()

	if !opened:
			$AnimationPlayer.play_backwards("door")

	if opened:
			$AnimationPlayer.play("door")
