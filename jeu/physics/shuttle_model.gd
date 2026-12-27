class_name ShuttleModel
# Seize plumes, deux liens, un bouchon.
static func build() -> MeshInstance3D:
	var m := MeshKit.new()
	m.sphere(0.0127, Vector3(0, -0.004, 0), Color("f7f4ea"), Vector3(1, 1, 1), 12)
	m.cyl(0.0127, 0.012, Vector3(0, 0.004, 0), Color("f7f4ea"), 0.001, Vector3.ZERO, -1, 12)
	m.lathe([Vector2(0.0131, 0.004), Vector2(0.0131, 0.0095)], Vector3.ZERO, Color("2f9e57"), 12)
	for i in 16:
		var a := TAU * i / 16.0
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var foot := out * 0.0105 + Vector3.UP * 0.01
		var tip := out * 0.033 + Vector3.UP * 0.076
		_blade(m, foot, foot.lerp(tip, 0.45), side * 0.0008, side * 0.0011, Color("e9e4d2"))
		_blade(m, foot.lerp(tip, 0.42), foot.lerp(tip, 0.72), side * 0.0035, side * 0.0075, Color("ffffff"))
		_blade(m, foot.lerp(tip, 0.72), tip, side * 0.0075, side * 0.0045, Color("ffffff"))
	for h in [0.3, 0.44]:
		m.torus(lerpf(0.0105, 0.033, h), 0.0006, Vector3(0, lerpf(0.01, 0.076, h), 0), Color("dcd6c4"), Vector3.ZERO, 16)
	var n := m.node(false)
	var mt: StandardMaterial3D = MeshKit.mat().duplicate()
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.emission_enabled = true
	mt.emission = Color(0.3, 0.3, 0.3)
	n.material_override = mt
	return n

static func _blade(m: MeshKit, a: Vector3, b: Vector3, wa: Vector3, wb: Vector3, c: Color) -> void:
	var i := m.verts.size()
	var n := (b - a).cross(wa).normalized()
	for p in [a - wa, a + wa, b + wb, b - wb]:
		m._push(p, n, c, Transform3D.IDENTITY)
	m.idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])

static func shadow() -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.12)
	q.orientation = PlaneMesh.FACE_Y
	n.mesh = q
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0, 0, 0, 0.55), Color(0, 0, 0, 0)])
	g.gradient = gr
	g.width = 32
	g.height = 32
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_texture = g
	n.material_override = mt
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.top_level = true
	return n
