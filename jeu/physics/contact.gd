class_name Contact
# Rencontre raquette / volant entre deux images, et rebond sur le tamis.
const RESTITUTION := 0.82
const GRIP := 0.22

# Renvoie {} ou {point, normal, velocity, off} ; grow agrandit le tamis pour aider.
static func sweep(ra: Transform3D, rb: Transform3D, sa: Vector3, sb: Vector3, dt: float, grow: float) -> Dictionary:
	var qa := ra.basis.get_rotation_quaternion()
	var qb := rb.basis.get_rotation_quaternion()
	var last := 0.0
	var n := 10
	for i in n + 1:
		var k := float(i) / n
		var r := Transform3D(Basis(qa.slerp(qb, k)), ra.origin.lerp(rb.origin, k))
		var l := r.affine_inverse() * sa.lerp(sb, k) - Vector3(0, Racket.HEAD, 0)
		var off := Vector2(l.x / (Racket.RX * grow), l.y / (Racket.RY * grow)).length()
		if off <= 1.0 and (absf(l.z) < 0.02 or (i > 0 and signf(l.z) != signf(last))):
			var c := r * Vector3(l.x, Racket.HEAD + l.y, 0)
			var pa := ra * Vector3(l.x, Racket.HEAD + l.y, 0)
			var pb := rb * Vector3(l.x, Racket.HEAD + l.y, 0)
			return {"point": c, "normal": r.basis.z, "velocity": (pb - pa) / dt, "off": minf(1.0, off * grow)}
		last = l.z
	return {}

# La raquette est lourde devant 5 g : le volant repart presque deux fois plus vite qu'elle.
static func bounce(shuttle_v: Vector3, racket_v: Vector3, normal: Vector3, off: float) -> Vector3:
	var rel := racket_v - shuttle_v
	if rel.dot(normal) < 0.0:
		normal = -normal
	var e := RESTITUTION * (1.0 - 0.3 * off * off)
	var push := rel.dot(normal)
	return shuttle_v + normal * push * (1.0 + e) + (rel - normal * push) * GRIP
