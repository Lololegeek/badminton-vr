class_name Racket
extends Node3D
# Raquette aux dimensions réelles. Origine = milieu du manche, +Y vers la tête, Z = face du tamis.
const HEAD := 0.485            # distance main -> centre du tamis
const RX := 0.092
const RY := 0.115
static var _mesh: ArrayMesh
var model: MeshInstance3D

func _init() -> void:
	if _mesh == null:
		_mesh = _build()
	model = MeshInstance3D.new()
	model.mesh = _mesh
	add_child(model)

static func _build() -> ArrayMesh:
	var m := MeshKit.new()
	var red := Color("d3222f")
	var ink := Color("16181f")
	m.cyl(0.0145, 0.17, Vector3(0, -0.005, 0), Color("f2f2ee"), 0.003, Vector3.ZERO, 0.0135, 8)
	for i in 9:
		m.torus(0.0142, 0.0011, Vector3(0, -0.08 + i * 0.019, 0), Color("d4d4cf"), Vector3(0, 0, 9), 8)
	m.cyl(0.0165, 0.012, Vector3(0, -0.094, 0), ink, 0.003, Vector3.ZERO, -1, 8)
	m.cyl(0.0125, 0.045, Vector3(0, 0.1, 0), ink, 0.002, Vector3.ZERO, 0.006, 10)
	m.cyl(0.0036, 0.25, Vector3(0, 0.245, 0), ink, 0.0, Vector3.ZERO, -1, 8)
	m.cyl(0.0042, 0.05, Vector3(0, 0.2, 0), red, 0.0, Vector3.ZERO, -1, 8)
	var c := Vector3(0, HEAD, 0)
	var n := 40
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var p := c + Vector3(sin(a) * RX, -cos(a) * RY, 0)
		var q := c + Vector3(sin(b) * RX, -cos(b) * RY, 0)
		var d := q - p
		m.box(Vector3(0.0062, d.length() * 1.06, 0.0105), (p + q) / 2, red if i % 20 < 5 or i % 20 > 15 else ink, 0.0025, Vector3(0, 0, rad_to_deg(atan2(-d.x, d.y))))
	for i in range(-10, 11):
		var x := i * 0.0083
		var h := RY * sqrt(maxf(0.0, 1.0 - pow(x / RX, 2)))
		_string(m, c + Vector3(x, -h, 0), c + Vector3(x, h, 0))
	for i in range(-12, 13):
		var y := i * 0.0088
		var w := RX * sqrt(maxf(0.0, 1.0 - pow(y / RY, 2)))
		_string(m, c + Vector3(-w, y, 0), c + Vector3(w, y, 0))
	return m.mesh()

static func _string(m: MeshKit, a: Vector3, b: Vector3) -> void:
	var side := (b - a).cross(Vector3.BACK).normalized() * 0.00042
	for z in [1.0, -1.0]:
		var i := m.verts.size()
		for p in [a - side, a + side, b + side, b - side]:
			m._push(p + Vector3(0, 0, z * 0.0002), Vector3(0, 0, z), Color("f4f4f4"), Transform3D.IDENTITY)
		m.idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3] if z < 0 else [i, i + 2, i + 1, i, i + 3, i + 2])
