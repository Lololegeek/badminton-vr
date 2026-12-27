class_name Swing
extends RefCounted
# Gestes de frappe : attente, armé, impact, accompagnement. Le tamis arrive pile sur le volant à t = 0.
var me: Athlete
var kind := ""
var t := 9.0                   # temps par rapport à l'impact
var contact := Vector3.ZERO    # monde
var out := Vector3.FORWARD     # direction de sortie, monde
var guard := 0.0               # 0 = garde basse, 1 = raquette haute
const PREP := 0.5
const BACK := 0.2
const AFTER := 0.15
const END := 0.55

func _init(a: Athlete) -> void:
	me = a

func start(kind_: String, point: Vector3, dir: Vector3, lead: float) -> void:
	kind = kind_
	contact = point
	out = dir
	t = -lead

func active() -> bool:
	return t < END

func advance(dt: float) -> void:
	t += dt

static func _q(shaft: Vector3, face: Vector3) -> Quaternion:
	var y := shaft.normalized()
	var z := (face - y * face.dot(y)).normalized()
	return Basis(y.cross(z), y, z).get_rotation_quaternion()

func _ready_pose() -> Dictionary:
	var up := guard
	return {"hand": Vector3(-0.24, lerpf(1.0, 1.32, up), 0.4) * _scale(), "q": _q(Vector3(0.3, lerpf(0.5, 0.85, up), 0.72), Vector3(0.75, 0.1, 0.1)), "twist": -0.12, "bend": 0.06, "tilt": 0.0, "shrug": 0.0, "left": Vector3(0.36, 1.06, 0.32) * _scale(), "elbow": Vector3(-0.5, -0.8, -0.3), "flip": 1.0}

func _scale() -> float:
	return me.hip / 0.93

func _keys() -> Dictionary:
	var c := me.to_local(contact)
	var d := (me.global_basis.inverse() * out)
	d = Vector3(d.x, clampf(d.y, -0.6, 0.6), maxf(d.z, 0.2)).normalized()
	var k := _scale()
	match kind:
		"haut":
			var s := (Vector3(0.45, 0.88, 0.1)).normalized()
			return {"back": {"hand": Vector3(-0.36, 1.7, -0.12) * k, "q": _q(Vector3(0.12, -0.25, -0.95), Vector3(0.9, 0.1, 0.2)), "twist": -0.95, "bend": -0.18, "tilt": -0.1, "shrug": 0.35, "left": Vector3(0.22, 1.78, 0.42) * k, "elbow": Vector3(-0.8, -0.45, -0.3), "flip": 1.0},
				"hit": {"hand": c - s * Racket.HEAD, "q": _q(s, d), "twist": 0.22, "bend": 0.1, "tilt": 0.12, "shrug": 0.55, "left": Vector3(0.3, 1.2, 0.2) * k, "elbow": Vector3(-0.7, -0.1, -0.6), "flip": 1.0},
				"after": {"hand": Vector3(0.12, 1.02, 0.55) * k, "q": _q(Vector3(0.45, -0.62, 0.55), Vector3(0.1, 0.6, 0.8)), "twist": 0.6, "bend": 0.3, "tilt": 0.05, "shrug": 0.05, "left": Vector3(0.36, 1.0, -0.05) * k, "elbow": Vector3(-0.8, -0.5, -0.2), "flip": 1.0}}
		"revers":
			var s := (Vector3(0.78, -0.3 if c.y < 1.0 else 0.35, 0.42)).normalized()
			return {"back": {"hand": Vector3(0.12, 1.12, 0.3) * k, "q": _q(Vector3(0.72, 0.35, -0.55), Vector3(-0.3, 0.2, -0.8)), "twist": 0.65, "bend": 0.12, "tilt": 0.0, "shrug": 0.1, "left": Vector3(0.4, 1.0, -0.1) * k, "elbow": Vector3(-0.5, 0.2, 0.7), "flip": 1.0},
				"hit": {"hand": c - s * Racket.HEAD, "q": _q(s, -d), "twist": 0.2, "bend": 0.16, "tilt": 0.0, "shrug": 0.1, "left": Vector3(0.42, 1.0, -0.2) * k, "elbow": Vector3(-0.6, -0.2, 0.5), "flip": 1.0},
				"after": {"hand": Vector3(-0.4, 1.42, 0.5) * k, "q": _q(Vector3(-0.3, 0.9, 0.35), Vector3(0.1, 0.25, -0.9)), "twist": -0.2, "bend": 0.05, "tilt": 0.0, "shrug": 0.15, "left": Vector3(0.42, 1.0, -0.1) * k, "elbow": Vector3(-0.8, -0.5, 0.2), "flip": 1.0}}
		"service":
			var s := (Vector3(0.86, -0.32, 0.36)).normalized()
			return {"back": {"hand": Vector3(-0.36, 1.06, 0.22) * k, "q": _q(Vector3(0.88, -0.34, 0.05), Vector3(-0.1, -0.2, -1.0)), "twist": 0.12, "bend": 0.08, "tilt": 0.0, "shrug": 0.12, "left": to_left(c), "elbow": Vector3(-0.5, 0.9, 0.0), "flip": 1.0},
				"hit": {"hand": c - s * Racket.HEAD, "q": _q(s, -d), "twist": 0.1, "bend": 0.08, "tilt": 0.0, "shrug": 0.12, "left": to_left(c), "elbow": Vector3(-0.5, 0.9, 0.0), "flip": 1.0},
				"after": {"hand": Vector3(-0.12, 1.2, 0.5) * k, "q": _q(Vector3(0.35, 0.2, 0.9), Vector3(0, 0.9, -0.3)), "twist": 0.0, "bend": 0.08, "tilt": 0.0, "shrug": 0.1, "left": Vector3(0.36, 1.06, 0.3) * k, "elbow": Vector3(-0.8, -0.3, 0.0), "flip": 1.0}}
	# coup droit bas ou au filet
	var s := (Vector3(-0.72, -0.34 if c.y < 1.0 else 0.4, 0.5)).normalized()
	return {"back": {"hand": Vector3(-0.56, 1.05, -0.02) * k, "q": _q(Vector3(-0.55, 0.35, -0.7), Vector3(0.75, 0.1, -0.5)), "twist": -0.6, "bend": 0.1, "tilt": 0.0, "shrug": 0.05, "left": Vector3(0.4, 1.12, 0.25) * k, "elbow": Vector3(-0.4, -0.8, -0.5), "flip": 1.0},
		"hit": {"hand": c - s * Racket.HEAD, "q": _q(s, d), "twist": -0.05, "bend": 0.18, "tilt": 0.0, "shrug": 0.05, "left": Vector3(0.45, 1.1, -0.15) * k, "elbow": Vector3(-0.3, -0.9, -0.4), "flip": 1.0},
		"after": {"hand": Vector3(0.05, 1.5, 0.42) * k, "q": _q(Vector3(0.4, 0.85, 0.1), Vector3(0.6, -0.1, 0.8)), "twist": 0.35, "bend": 0.02, "tilt": 0.0, "shrug": 0.2, "left": Vector3(0.4, 1.0, 0.1) * k, "elbow": Vector3(-0.7, -0.4, 0.4), "flip": 1.0}}

func to_left(c: Vector3) -> Vector3:
	return c + Vector3(0.07, 0.06, -0.09)

static func _mix(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var o := {}
	for x in a:
		if x == "q":
			o.q = (a.q as Quaternion).slerp(b.q, k)
		else:
			o[x] = lerp(a[x], b[x], k)
	return o

func sample() -> Dictionary:
	var r := _ready_pose()
	var p := r
	if t < END and t > -PREP:
		var k := _keys()
		if t < -BACK:
			p = _mix(r, k.back, smoothstep(-PREP, -BACK, t))
		elif t < 0.0:
			var u := (t + BACK) / BACK
			p = _mix(k.back, k.hit, u * u * (1.6 - 0.6 * u))
		elif t < AFTER:
			p = _mix(k.hit, k.after, sin(t / AFTER * PI / 2))
		else:
			p = _mix(k.after, r, smoothstep(AFTER, END, t))
	var b := Basis(p.q as Quaternion)
	p["shaft"] = b.y
	p["face"] = b.z
	p["shrug_l"] = 0.3 if kind == "haut" and t < 0.0 and t > -PREP else 0.0
	p["left_point"] = Vector3(0, 0.5, 0.6)
	return p
