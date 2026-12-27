extends Node3D
# Tapis vert réglementaire, lignes de 4 cm, parquet sombre autour.
const LINE := 0.04
func _ready() -> void:
	_plane(Vector2(40, 48), -0.012, Color("1a2230"), 0.55, 9.0)
	_plane(Vector2(9.4, 17.0), -0.004, Color("1b7a5a"), 0.6, 0.8)
	var m := MeshKit.new()
	var w := Court.W_DOUBLE
	var h := Court.HALF
	var c := Color("f6f7f4")
	for s in [-1.0, 1.0]:
		_line(m, Vector3(s * (w - LINE / 2), 0, 0), Vector2(LINE, h * 2), c)
		_line(m, Vector3(s * (Court.W_SINGLE - LINE / 2), 0, 0), Vector2(LINE, h * 2), c)
		_line(m, Vector3(0, 0, s * (h - LINE / 2)), Vector2(w * 2, LINE), c)
		_line(m, Vector3(0, 0, s * (Court.LONG_D - LINE / 2)), Vector2(w * 2, LINE), c)
		_line(m, Vector3(0, 0, s * (Court.SHORT + LINE / 2)), Vector2(w * 2, LINE), c)
		_line(m, Vector3(0, 0, s * (Court.SHORT + h) / 2), Vector2(LINE, h - Court.SHORT), c)
	add_child(m.node(false))
	var l := Fonts.label("PLEIN VOLANT", 0.42, Color(1, 1, 1, 0.8), Fonts.TITLE)
	for s in [-1, 1]:
		var t := l.duplicate()
		t.position = Vector3(s * 3.9, 0.002, 0)
		t.rotation_degrees = Vector3(-90, s * 90, 0)
		t.shaded = true
		add_child(t)

func _line(m: MeshKit, p: Vector3, s: Vector2, c: Color) -> void:
	var i := m.verts.size()
	for q in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		m._push(p + Vector3(q.x * s.x / 2, 0.0015, q.z * s.y / 2), Vector3.UP, c, Transform3D.IDENTITY)
	m.idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])

func _plane(size: Vector2, y: float, c: Color, rough: float, grain: float) -> void:
	var n := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = size
	n.mesh = q
	n.position.y = y
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic_specular = 0.4
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var im := noise.get_seamless_image(256, 256)
	im.convert(Image.FORMAT_RGB8)
	im.adjust_bcs(1.6, 0.07, 1.0)
	im.generate_mipmaps()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.uv1_scale = Vector3(size.x / grain, size.y / grain, 1)
	n.material_override = m
	add_child(n)
