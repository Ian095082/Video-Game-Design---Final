@tool
extends Node3D
# GLOWING NOTE - put this on a "Node3D" inside a trailer.
# Walk up to it, press E to pick it up and read it, press E again to close.
# After that, press N any time to read it again.

# The words written on the note. Change them in the Inspector!
@export_multiline var note_text: String = "If you're reading this, I didn't make it.\n\nThe SHOTGUN is under the bed in the trailer with the broken window.\n\nThe CAR KEYS are in the mailbox by the front gate.\n\nDon't let it see your light."
# The color of the glow.
@export var glow_color: Color = Color(1.0, 0.9, 0.6)

var player_is_close := false
var picked_up := false
var reading := false

var paper: MeshInstance3D
var light: OmniLight3D
var prompt: Label
var note_screen: Control
var reread_hint: Label
var time := 0.0


func _ready():
	_build_paper()
	if Engine.is_editor_hint():
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_pickup_zone()
	_build_ui()


func _process(delta):
	if Engine.is_editor_hint() or picked_up:
		return
	time += delta
	light.light_energy = 2.0 if randf() > 0.15 else 0.0
		


func _input(event):
	if Engine.is_editor_hint():
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_E:
		if reading:
			close_note()
		elif player_is_close and not picked_up:
			pick_up()
	elif event.keycode == KEY_N and picked_up and not reading:
		open_note()


func pick_up():
	picked_up = true
	paper.visible = false
	light.visible = false
	prompt.visible = false
	open_note()


func open_note():
	reading = true
	note_screen.visible = true
	get_tree().paused = true


func close_note():
	reading = false
	note_screen.visible = false
	reread_hint.visible = true
	get_tree().paused = false


func _on_body_entered(body):
	if body.is_in_group("player"):
		player_is_close = true
		if not picked_up:
			prompt.visible = true


func _on_body_exited(body):
	if body.is_in_group("player"):
		player_is_close = false
		prompt.visible = false


func _build_paper():
	var old = get_node_or_null("Paper")
	if old:
		old.free()
	paper = MeshInstance3D.new()
	paper.name = "Paper"
	var box = BoxMesh.new()
	box.size = Vector3(0.22, 0.005, 0.3)
	paper.mesh = box
	var mat = StandardMaterial3D.new()
	mat.albedo_color = glow_color
	mat.emission_enabled = true
	mat.emission = glow_color
	mat.emission_energy_multiplier = 2.0
	paper.material_override = mat
	add_child(paper)

	light = OmniLight3D.new()
	light.light_color = glow_color
	light.omni_range = 2.0
	light.position = Vector3(0, 0.15, 0)
	paper.add_child(light)


func _build_pickup_zone():
	var area = Area3D.new()
	var shape = CollisionShape3D.new()
	var sphere = SphereShape3D.new()
	sphere.radius = 2.0
	shape.shape = sphere
	area.add_child(shape)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)


func _build_ui():
	var layer = CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	prompt = Label.new()
	prompt.text = "Press E to pick up the note"
	prompt.add_theme_font_size_override("font_size", 28)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.position.y -= 120
	prompt.visible = false
	layer.add_child(prompt)

	reread_hint = Label.new()
	reread_hint.text = "N - read note"
	reread_hint.add_theme_font_size_override("font_size", 18)
	reread_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	reread_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	reread_hint.position += Vector2(-20, 20)
	reread_hint.visible = false
	layer.add_child(reread_hint)

	note_screen = ColorRect.new()
	note_screen.color = Color(0, 0, 0, 0.75)
	note_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	note_screen.visible = false
	layer.add_child(note_screen)

	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	note_screen.add_child(center)

	var page = PanelContainer.new()
	var page_style = StyleBoxFlat.new()
	page_style.bg_color = Color(0.93, 0.89, 0.78)
	page_style.set_content_margin_all(40)
	page.add_theme_stylebox_override("panel", page_style)
	center.add_child(page)

	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 25)
	page.add_child(column)

	var words = Label.new()
	words.text = note_text
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(500, 0)
	words.add_theme_font_size_override("font_size", 24)
	words.add_theme_color_override("font_color", Color(0.15, 0.1, 0.05))
	column.add_child(words)

	var close_hint = Label.new()
	close_hint.text = "Press E to close"
	close_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_hint.add_theme_font_size_override("font_size", 18)
	close_hint.add_theme_color_override("font_color", Color(0.4, 0.3, 0.2))
	column.add_child(close_hint)
