class_name TestArm
extends Node
# Un bras de joueur moyen : lève la raquette, frappe quand le volant est à portée, avec de l'erreur.
var me: Human
var err := 0.06
var power := 1.0
var up := 0.35
var phase := 9.0
var start := Vector3.ZERO
var goal := Vector3.ZERO
var tries := 0
var touched := 0

func _ready() -> void:
	me = Game.human
	process_physics_priority = -20
	me.hit.connect(func(_v, _i): touched += 1)

func _frame(pos: Vector3, shaft: Vector3, face: Vector3) -> Transform3D:
	# inverse de RacketGrip.pose_of : retrouver la manette à partir de la raquette voulue
	var tilt := deg_to_rad(Settings.racket_tilt())
	var x := face.normalized()
	var s := (shaft - x * shaft.dot(x)).normalized()
	var up_ := s.cross(x)          # perpendiculaire au manche dans le plan
	var fwd := (s * cos(tilt) - up_ * sin(tilt) * -1.0).normalized()
	var z := -fwd
	var y := z.cross(x)
	var b := Basis(x, y, z)
	return Transform3D(b, pos)

func _physics_process(dt: float) -> void:
	var sh := Game.shuttle
	var h := me.main_hand()
	var f := me.free_hand()
	for q in [h, f]:
		q.scripted = true
		q.set_meta("essai", true)
		q.pose.valid = true
		q.pose.bare = false
		q.pose.grab = 1.0
	f.pose.frame = Transform3D(Basis.IDENTITY, me.eye() + Vector3(-0.15, -0.5, -0.42))
	SynthHand.fill(f.pose, f.side, 0.6, 1.0)
	var rest := me.eye() + Vector3(0.28, -0.1, -0.18)
	phase += dt
	if phase > 0.5:
		var hit_at := Vector3.ZERO
		var go := false
		if me.holding:
			hit_at = sh.pos
			go = phase > 1.4
		elif sh.state == Shuttle.FLYING and sh.last_hitter != me and Game.mode.is_for(me):
			# frappe quand le volant sera à portée dans 0,1 s
			var p := sh.pos
			var v := sh.vel
			for i in int(0.1 / (1.0 / 72.0)):
				var s := Flight.step(p, v, sh.pace / 72.0)
				p = s[0]
				v = s[1]
			var r := p - (me.eye() + Vector3(0.2, -0.2, 0))
			hit_at = p
			go = r.length() < 1.02 and p.z < me.eye().z + 0.05 and p.z > 0.1
		if go:
			phase = 0.0
			tries += 1
			goal = hit_at + Vector3(randfn(0, err), randfn(0, err), 0)
			start = goal
	var pos := rest
	var shaft := Vector3(0.1, 0.9, 0.2)
	var face := Vector3(0, 0.15, -1)
	if phase < 0.35:
		var low := goal.y < me.eye().y - 0.1
		shaft = Vector3(0.75, -0.35 if goal.y < 1.1 else 0.25, -0.3) if low else Vector3(0.2, 0.95, -0.1)
		shaft = shaft.normalized()
		face = Vector3(0, up if not me.holding and not low else 0.75, -1).normalized()
		if up < 0.0 and not low:
			face = Vector3(0, up, -1).normalized()
		shaft = (shaft - face * face.dot(shaft)).normalized()
		var hand := goal - shaft * Racket.HEAD
		pos = hand + face * (phase - 0.1) * 7.0 * power
	h.pose.frame = _frame(pos, shaft, face)
	SynthHand.fill(h.pose, h.side, 1.0, 1.0)
