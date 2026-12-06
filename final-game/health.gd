extends Node
# HEALTH SCRIPT - put this on a plain "Node" that is a CHILD of the Player.

# How many hits the player can take before dying.
@export var max_health: int = 2
# Seconds of safety after a hit, so one touch can't take both hits at once.
@export var invincible_time: float = 1.5

var health: int
var is_dead := false
var invincible_until := 0.0

var player: Node3D
var spawn_position: Vector3
var old_mouse_mode
var health_bar: ProgressBar
var hurt_flash: ColorRect
var death_screen: Control


func _ready():
	player = get_parent()
	player.add_to_group("player")
	spawn_position = player.global_position
	health = max_health
	_build_ui()
	_update_bar()


# The monster calls this when it hits the player.
func take_hit():
	var now = Time.get_ticks_msec() / 1000.0
	if is_dead or now < invincible_until:
		return
	health -= 1
	invincible_until = now + invincible_time
	_update_bar()
	_flash_red()
	if health <= 0:
		die()


func die():
	is_dead = true
	_set_player_active(false)
	if player is CharacterBody3D:
		player.velocity = Vector3.ZERO
	old_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	death_screen.visible = true


func revive():
	is_dead = false
	health = max_health
	_update_bar()
	player.global_position = spawn_position
	invincible_until = Time.get_ticks_msec() / 1000.0 + invincible_time
	death_screen.visible = false
	Input.mouse_mode = old_mouse_mode
	_set_player_active(true)


# TESTING HELPER: press H to hurt yourself. Delete this when done testing.
func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_H:
		take_hit()


func _update_bar():
	health_bar.value = health


func _flash_red():
	hurt_flash.color.a = 0.5
	var tween = create_tween()
	tween.tween_property(hurt_flash, "color:a", 0.0, 0.4)


func _set_player_active(active: bool):
	player.set_process(active)
	player.set_physics_process(active)
	player.set_process_input(active)
	player.set_process_unhandled_input(active)
	for child in player.get_children():
		if child != self:
			child.propagate_call("set_process", [active])
			child.propagate_call("set_physics_process", [active])
			child.propagate_call("set_process_input", [active])
			child.propagate_call("set_process_unhandled_input", [active])


func _build_ui():
	var layer = CanvasLayer.new()
	add_child(layer)

	health_bar = ProgressBar.new()
	health_bar.max_value = max_health
	health_bar.show_percentage = false
	health_bar.position = Vector2(20, 20)
	health_bar.size = Vector2(250, 30)
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color(0.8, 0, 0)
	health_bar.add_theme_stylebox_override("fill", fill)
	var back = StyleBoxFlat.new()
	back.bg_color = Color(0.15, 0.15, 0.15)
	health_bar.add_theme_stylebox_override("background", back)
	layer.add_child(health_bar)

	hurt_flash = ColorRect.new()
	hurt_flash.color = Color(1, 0, 0, 0)
	hurt_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hurt_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hurt_flash)

	death_screen = ColorRect.new()
	death_screen.color = Color(0, 0, 0, 0.85)
	death_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	death_screen.visible = false
	layer.add_child(death_screen)

	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	death_screen.add_child(center)

	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 30)
	center.add_child(box)

	var label = Label.new()
	label.text = "YOU DIED"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 72)
	label.add_theme_color_override("font_color", Color(0.8, 0, 0))
	box.add_child(label)

	var button = Button.new()
	button.text = "Revive"
	button.add_theme_font_size_override("font_size", 32)
	button.pressed.connect(revive)
	box.add_child(button)
