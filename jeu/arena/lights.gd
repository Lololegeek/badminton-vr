extends Node3D
# Éclairage de grande salle : terrain très clair, tribunes dans la pénombre.
func _ready() -> void:
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-74, 24, 0)
	key.light_color = Color("fff8ec")
	key.light_energy = 1.25
	key.shadow_enabled = true
	key.shadow_opacity = 0.62
	key.shadow_blur = 1.4
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 15.0
	add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-28, -140, 0)
	fill.light_color = Color("cfe0ff")
	fill.light_energy = 0.45
	fill.light_specular = 0.2
	add_child(fill)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("06080d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("aab8d2")
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("0a0e17")
	env.fog_depth_begin = 13.0
	env.fog_depth_end = 60.0
	env.fog_density = 0.75
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# Rampes de projecteurs au plafond, de chaque côté : jamais dans l'axe du regard.
	var m := MeshKit.new()
	var glow := MeshKit.new()
	for s in [-1, 1]:
		m.box(Vector3(0.3, 0.3, 24), Vector3(s * 6.2, 11.2, 0), Color("20242e"), 0.03)
		for i in 8:
			glow.box(Vector3(0.9, 0.08, 1.5), Vector3(s * 6.2, 10.98, -10.0 + i * 2.85), Color.WHITE, 0.02, Vector3(0, 0, s * 18))
	for i in 7:
		m.box(Vector3(26, 0.35, 0.25), Vector3(0, 12.4, -15 + i * 5), Color("151821"), 0.03)
	add_child(m.node(false))
	var g := glow.node(false)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(1.0, 0.98, 0.93)
	mt.disable_fog = true
	g.material_override = mt
	add_child(g)
