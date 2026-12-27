class_name Vignette
extends MeshInstance3D
# Bords assombris pendant les courses, contre le mal de cœur.
var mat: ShaderMaterial
var now := 0.0
var shut := 0.0

func _ready() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	mesh = q
	extra_cull_margin = 16384.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled, blend_mix;
uniform float power = 0.0;
uniform float shut = 0.0;
varying vec2 at;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); at = VERTEX.xy; }
void fragment() { ALBEDO = vec3(0.0); ALPHA = max(shut, smoothstep(1.05 - power * 0.45, 1.35 - power * 0.45, length(at)) * power * 0.85); }"""
	mat = ShaderMaterial.new()
	mat.shader = s
	mat.render_priority = 100
	material_override = mat
	visible = false

func power(p: float, dt: float) -> void:
	now = lerpf(now, p if Settings.pick.confort == 0 else 0.0, 1.0 - exp(-dt * 9.0))
	mat.set_shader_parameter("power", now)
	visible = now > 0.02 or shut > 0.0

func blink(a: float) -> void:
	shut = a
	mat.set_shader_parameter("shut", a)
	visible = a > 0.0 or now > 0.02
