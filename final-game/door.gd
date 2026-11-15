extends Node3D

var opened = false

func toggle_door():

	if $AnimationPlayer.current_animation != "Door Open":
		opened = !opened
		
	$AudioStreamPlayer3D.play()

	if !opened:
			$AnimationPlayer.play_backwards("Door Open")

	if opened:
			$AnimationPlayer.play("Door Open")
	
	
		
