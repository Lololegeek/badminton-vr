class_name Net
extends Node3D
# Filet réglementaire : 1,55 m aux poteaux, 1,524 m au centre, mailles et bande blanche. Il tremble quand on le touche.
var mat: ShaderMaterial

func _ready() -> void:
	var m := MeshKit.new()
	for s in [-1, 1]:
		m.cyl(0.02, 1.56, Vector3(s * 3.07, 0.78, 0), Color("d9dde3"), 0.004)
		m.box(Vector3(0.3, 0.1, 0.55), Vector3(s * 3.22, 0.05, 0), Color("2a3140"), 0.03)
	add_child(m.node())
	var n := MeshInstance3D.new()
	n.mesh = _sheet()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled;
uniform vec3 hit = vec3(0.0, 1.2, 0.0);
uniform float force = 0.0;
uniform float age = 9.0;
varying vec2 at;
void vertex() {
	at = VERTEX.xy;
	float d = distance(VERTEX.xy, hit.xy);
	float free = clamp((3.05 - abs(VERTEX.x)) * 2.0, 0.0, 1.0);
	VERTEX.z += force * free * exp(-d * 1.8) * exp(-age * 3.2) * cos(age * 21.0 - d * 5.0);
}
void fragment() {
	float top = mix(1.524, 1.55, abs(at.x) / 3.05);
	float tape = step(top - 0.075, at.y);
	vec2 g = at / 0.0195;
	vec2 w = fwidth(g);
	vec2 a = smoothstep(w * 0.5 + 0.055, w * 0.0 + 0.045, abs(fract(g - 0.5) - 0.5));
	float mesh = max(a.x, a.y);
	float far = clamp(max(w.x, w.y) * 1.3 - 0.25, 0.0, 1.0);
	ALBEDO = mix(vec3(0.10, 0.07, 0.06), vec3(0.93), tape);
	ALPHA = max(tape, mix(mesh * 0.95, 0.24, far));
}"""
	mat = ShaderMaterial.new()
	mat.shader = s
	n.material_override = mat
	add_child(n)

func _sheet() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 36
	var ny := 8
	for j in ny + 1:
		for i in nx + 1:
			var x := lerpf(-3.05, 3.05, float(i) / nx)
			var top := Court.net_height(x)
			st.set_normal(Vector3(0, 0.6, 0.8))
			st.add_vertex(Vector3(x, lerpf(top - 0.76, top, float(j) / ny), 0))
	for j in ny:
		for i in nx:
			var a := j * (nx + 1) + i
			for k in [a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1]:
				st.add_index(k)
	return st.commit()

func shake(p: Vector3, v: Vector3) -> void:
	mat.set_shader_parameter("hit", p)
	mat.set_shader_parameter("force", clampf(v.z * 0.012, -0.16, 0.16))
	create_tween().tween_method(func(a): mat.set_shader_parameter("age", a), 0.0, 3.0, 3.0)
