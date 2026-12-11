extends Node

@export var max_health := 100.0
var health := 100.0
var health_label: Label


func _ready() -> void:
	health = max_health

	
	var layer := CanvasLayer.new()
	add_child(layer)
	health_label = Label.new()
	health_label.position = Vector2(20, 20)
	health_label.add_theme_font_size_override("font_size", 32)
	layer.add_child(health_label)
	_update_label()


func take_damage(amount: float) -> void:
	health -= amount
	print("Player health: ", health)
	_update_label()
	if health <= 0.0:
		die()


func _update_label() -> void:
	health_label.text = "Health: %d" % max(health, 0)


func die() -> void:
	print("PLAYER DIED")
	get_tree().reload_current_scene() 
