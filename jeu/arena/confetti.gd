class_name Confetti
static func rain(parent: Node, pos: Vector3, amount := 160) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.5
	p.lifetime = 6.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(4, 0.3, 4)
	p.direction = Vector3.DOWN
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0, -1.1, 0)
	p.angular_velocity_min = -300
	p.angular_velocity_max = 300
	var q := BoxMesh.new()
	q.size = Vector3(0.05, 0.004, 0.08)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = m
	p.mesh = q
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	g.colors = PackedColorArray([Color("ffc21a"), Color("d3222f"), Color("ffffff"), Color("1f9c9a")])
	p.color_initial_ramp = g
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)
