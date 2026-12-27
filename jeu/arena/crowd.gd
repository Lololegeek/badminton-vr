class_name Crowd
extends Node3D
# Le public : assis, il murmure, s'agite pendant les longs échanges et se lève sur les beaux points.
var mat: ShaderMaterial
var excite := 0.0
var calm := 0.05
var murmur: AudioStreamPlayer

func _ready() -> void:
	var seats: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for s in [-1, 1]:
		for r in 5:
			for i in 34:
				if rng.randf() < 0.55:
					seats.append(Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * (8.7 + r * 0.95), 0.5 + r * 0.45, -11.5 + i * 0.7)))
			for i in 30:
				if rng.randf() < 0.42:
					seats.append(Transform3D(Basis(Vector3.UP, 0.0 if s < 0 else PI), Vector3(-10.2 + i * 0.7, 0.5 + r * 0.45, s * (12.7 + r * 0.95))))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = _person()
	mm.instance_count = seats.size()
	for i in seats.size():
		var t := seats[i]
		t.origin += Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.08, 0.08))
		t.basis = t.basis.rotated(Vector3.UP, rng.randf_range(-0.25, 0.25)).scaled(Vector3.ONE * rng.randf_range(0.92, 1.06))
		mm.set_instance_transform(i, t)
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat = ShaderMaterial.new()
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode specular_disabled;
uniform float excite = 0.0;
varying vec3 tone;
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	vec3 shirt = mix(vec3(0.62), hue(c.x), 0.3) * mix(0.12, 0.75, c.y);
	vec3 skin = mix(vec3(0.30, 0.17, 0.10), vec3(0.86, 0.62, 0.48), c.z);
	vec3 dark = mix(vec3(0.04, 0.035, 0.03), vec3(0.30, 0.19, 0.09), c.w * c.w);
	tone = COLOR.r * shirt + COLOR.g * skin + COLOR.b * dark;
	float go = smoothstep(c.w * 0.75, c.w * 0.75 + 0.25, excite);
	float b = sin(TIME * (7.0 + c.x * 5.0) + c.y * 20.0);
	float upper = smoothstep(0.25, 0.6, VERTEX.y);
	VERTEX.y += go * (0.10 + 0.10 * b) * upper;
	VERTEX.z += go * 0.05 * upper;
	float arm = COLOR.a < 0.5 ? 1.0 : 0.0;
	VERTEX.y += arm * go * (0.35 + 0.08 * b);
	VERTEX.x += upper * sin(TIME * 0.7 + c.z * 30.0) * 0.012;
}
void fragment() { ALBEDO = tone; ROUGHNESS = 0.95; }"""
	mat.shader = s
	n.material_override = mat
	add_child(n)
	murmur = AudioStreamPlayer.new()
	var st := Sfx.stream("public")
	if st is AudioStreamOggVorbis:
		st.loop = true
	murmur.stream = st
	murmur.volume_db = -22.0
	add_child(murmur)
	murmur.play()

func _person() -> ArrayMesh:
	var m := MeshKit.new()
	var shirt := Color(1, 0, 0, 1)
	var skin := Color(0, 1, 0, 1)
	var dark := Color(0, 0, 1, 1)
	m.lathe([Vector2(0.0, 0.0), Vector2(0.15, 0.02), Vector2(0.18, 0.34), Vector2(0.15, 0.47), Vector2(0.05, 0.53)], Vector3(0, 0.02, 0), shirt, 7, Vector3.ZERO, true)
	m.lathe([Vector2(0.045, 0.5), Vector2(0.095, 0.58), Vector2(0.1, 0.68), Vector2(0.06, 0.78), Vector2(0, 0.79)], Vector3.ZERO, skin, 7, Vector3.ZERO, true)
	m.lathe([Vector2(0.108, 0.67), Vector2(0.1, 0.76), Vector2(0.05, 0.815), Vector2(0, 0.82)], Vector3(0, 0, -0.018), dark, 7, Vector3.ZERO, true)
	for s in [-1, 1]:
		m.lathe([Vector2(0.06, 0.0), Vector2(0.05, 0.42)], Vector3(s * 0.09, 0.06, 0.02), dark, 5, Vector3(90, 0, 0))
		m.lathe([Vector2(0.05, 0.0), Vector2(0.045, 0.42)], Vector3(s * 0.09, -0.36, 0.42), dark, 5)
		m.lathe([Vector2(0.045, 0.0), Vector2(0.03, 0.36), Vector2(0.0, 0.42)], Vector3(s * 0.2, 0.4, 0.02), Color(0.75, 0.25, 0, 0.0), 5, Vector3(125, 0, 0))
	return m.mesh()

func react(power: float) -> void:
	excite = maxf(excite, power)
	if power > 0.75:
		Sfx.flat("ovation", 0.75)
	elif power > 0.3:
		Sfx.flat("applaudissements", 0.35 + power * 0.4)

func gasp() -> void:
	Sfx.flat("oh", 0.55)

func tension(rally: int) -> void:
	calm = clampf(0.04 + rally * 0.018, 0.04, 0.32)

func _process(dt: float) -> void:
	excite = move_toward(excite, calm, dt * 0.3)
	mat.set_shader_parameter("excite", excite)
	murmur.volume_db = lerpf(-24.0, -12.0, clampf(excite * 1.2, 0.0, 1.0))
