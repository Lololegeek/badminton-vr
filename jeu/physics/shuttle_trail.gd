class_name ShuttleTrail
extends MeshInstance3D
# Fine traînée quand ça va vite, pour garder le volant à l'œil.
const N := 14
var pts: Array[Vector3] = []
var im := ImmediateMesh.new()

func _ready() -> void:
	mesh = im
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = m
	custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 24, 40))

func wipe() -> void:
	pts.clear()
	im.clear_surfaces()

func follow(p: Vector3, speed: float) -> void:
	pts.push_front(p)
	if pts.size() > N:
		pts.pop_back()
	im.clear_surfaces()
	var power := clampf((speed - 5.0) / 22.0, 0.0, 1.0)
	if pts.size() < 3 or power <= 0.0:
		return
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in pts.size():
		var d := pts[maxi(0, i - 1)] - pts[mini(pts.size() - 1, i + 1)]
		var side := d.cross(eye.global_position - pts[i]).normalized() * 0.018 * (1.0 - float(i) / N)
		im.surface_set_color(Color(1, 1, 1, 0.5 * power * (1.0 - float(i) / N)))
		im.surface_add_vertex(pts[i] + side)
		im.surface_set_color(Color(1, 1, 1, 0.5 * power * (1.0 - float(i) / N)))
		im.surface_add_vertex(pts[i] - side)
	im.surface_end()
