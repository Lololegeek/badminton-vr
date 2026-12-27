class_name SkeletonMap
extends RefCounted
# Lit le squelette importé : positions de repos, longueurs, et applique des rotations globales os par os.
var sk: Skeleton3D
var id := {}
var rest := {}                 # position de repos de chaque os, dans le repère du corps
var parent := {}
var rot := {}                  # rotation globale courante
var at := {}                   # position globale courante

func _init(s: Skeleton3D) -> void:
	sk = s
	for i in s.get_bone_count():
		var n := s.get_bone_name(i)
		id[n] = i
		rest[n] = s.get_bone_global_rest(i).origin
		var p := s.get_bone_parent(i)
		parent[n] = s.get_bone_name(p) if p >= 0 else ""
		rot[n] = Basis.IDENTITY
		at[n] = rest[n]

# Place l'os : sa position découle du parent, sa rotation est donnée.
func turn(n: String, b: Basis) -> void:
	var p: String = parent[n]
	if p != "":
		at[n] = at[p] + rot[p] * (rest[n] - rest[p])
	rot[n] = b
	var local: Basis = (rot[p].inverse() * b) if p != "" else b
	sk.set_bone_pose_rotation(id[n], local.get_rotation_quaternion())

func follow(n: String) -> void:
	turn(n, rot[parent[n]])

func move_root(n: String, p: Vector3, b: Basis) -> void:
	at[n] = p
	rot[n] = b
	var q: String = parent[n]
	sk.set_bone_pose_position(id[n], p - (rest[q] if q != "" else Vector3.ZERO))
	sk.set_bone_pose_rotation(id[n], b.get_rotation_quaternion())

func joint(n: String) -> Vector3:
	var p: String = parent[n]
	return at[p] + rot[p] * (rest[n] - rest[p])

static func frame(dir: Vector3, side: Vector3) -> Basis:
	var y := dir.normalized()
	var z := y.cross(side)
	if z.length() < 0.001:
		z = y.cross(Vector3(0.31, 0.2, 0.9))
	z = z.normalized()
	return Basis(y, z, y.cross(z))

# Bras ou jambe : deux os qui visent un point, coude ou genou orienté par "pole".
func limb(a: String, b: String, c: String, target: Vector3, pole: Vector3) -> void:
	var from := joint(a)
	var l1: float = (rest[b] - rest[a]).length()
	var l2: float = (rest[c] - rest[b]).length()
	var d := target - from
	var dist := clampf(d.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.998)
	d = d.normalized()
	var bend := (pole - d * pole.dot(d)).normalized()
	var k := (l1 * l1 + dist * dist - l2 * l2) / (2.0 * dist)
	var h := sqrt(maxf(0.0, l1 * l1 - k * k))
	var mid := from + d * k + bend * h
	var end := from + d * dist
	var n := d.cross(bend)
	var r1: Vector3 = rest[b] - rest[a]
	var r2: Vector3 = rest[c] - rest[b]
	var rest_pole := _rest_pole(a)
	var rn := (r1 + r2).normalized().cross(rest_pole)
	turn(a, frame(mid - from, n) * frame(r1, rn).inverse())
	turn(b, frame(end - mid, n) * frame(r2, rn).inverse())

static func _rest_pole(a: String) -> Vector3:
	return Vector3(0, 0, 1) if a.begins_with("thigh") else Vector3(0, 0, -1)
