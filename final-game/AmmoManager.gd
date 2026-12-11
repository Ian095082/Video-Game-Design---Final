extends CanvasLayer

var current_ammo: int = 0
var max_ammo: int = 5
var ammo_label: Label

func _ready() -> void:
	# Creates a bottom-right HUD counter automatically
	ammo_label = Label.new()
	ammo_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ammo_label.offset_left = -260.0
	ammo_label.offset_right = -30.0
	ammo_label.offset_top = -70.0
	ammo_label.offset_bottom = -20.0
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ammo_label.add_theme_font_size_override("font_size", 28)
	ammo_label.add_theme_color_override("font_color", Color.WHITE)
	ammo_label.add_theme_color_override("font_outline_color", Color.BLACK)
	ammo_label.add_theme_constant_override("outline_size", 6)
	ammo_label.hide() # Stays hidden until you pick up the shotgun or ammo
	add_child(ammo_label)
	_update_ui()

func add_ammo(amount: int) -> void:
	current_ammo = clampi(current_ammo + amount, 0, max_ammo)
	ammo_label.show()
	_update_ui()

func use_ammo(amount: int = 1) -> bool:
	if current_ammo >= amount:
		current_ammo -= amount
		_update_ui()
		return true
	return false # Not enough ammo to shoot

func _update_ui() -> void:
	ammo_label.text = "SHELLS: %d / %d" % [current_ammo, max_ammo]
	# Turns text red when empty
	if current_ammo == 0:
		ammo_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	else:
		ammo_label.add_theme_color_override("font_color", Color.WHITE)
