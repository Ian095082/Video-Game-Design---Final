extends Node3D

@export var spacing := 1.4                 
@export var height := 0.8                 
@export var forward := -2.0                
@export var face_backward := false        
@export var light_color := Color(1.0, 0.95, 0.78)
@export var energy := 4.0
@export var beam_range := 30.0
@export var beam_angle := 35.0
@export var shadows := false
@export var glowing_bulbs := true         
@export var always_on := true


func _ready() -> void:
	for side in [-1.0, 1.0]:
		var holder := Node3D.new()
		holder.position = Vector3(spacing * 0.5 * side, height, forward)
		if face_backward:
			holder.rotation.y = PI
		add_child(holder)

		var light := SpotLight3D.new()
		light.light_color = light_color
		light.light_energy = energy
		light.spot_range = beam_range
		light.spot_angle = beam_angle
		light.shadow_enabled = shadows
		light.visible = always_on
		holder.add_child(light)

		if glowing_bulbs:
			var bulb := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.1
			sphere.height = 0.2
			bulb.mesh = sphere
			var mat := StandardMaterial3D.new()
			mat.albedo_color = light_color
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.emission_enabled = true
			mat.emission = light_color
			mat.emission_energy_multiplier = 3.0
			bulb.material_override = mat
			holder.add_child(bulb)
