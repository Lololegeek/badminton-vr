class_name Bot
extends Node3D
# Le cerveau d'un adversaire (ou de ton partenaire) : lire le volant, courir, choisir un coup, se replacer.
var team := 1
var side := -1                 # -1 : de l'autre côté du filet
var index := 0
var skill := {}
var look := {}
var body: Athlete
var rival: Callable            # donne la position de l'adversaire à éviter
var mine: Callable             # est-ce à moi de jouer ce volant ?
var home := Vector3(0, 0, -3.4)
var target := Vector3.ZERO
var plan := {}
var due := 0.0                 # temps avant la frappe
var think := -1.0
var planned_shot := {}
var leaving := false
var serving := false
var doubles := false
var frozen := false
var emotion := 0.0

static func make(parent: Node3D, look_: Dictionary, skill_: Dictionary, team_: int, index_ := 0) -> Bot:
	var b := Bot.new()
	b.look = look_
	b.skill = skill_
	b.team = team_
	b.side = 1 if team_ == 0 else -1
	b.index = index_
	parent.add_child(b)
	b.body = Athlete.make(b, look_)
	Outfit.name_tag(b.body, look_.court, look_.get("bande", Color.WHITE))
	b.body.rotation.y = PI if b.side == 1 else 0.0
	b.home = Vector3(0, 0, 3.4 * b.side)
	return b

func feet() -> Vector3:
	return body.global_position

func warp(p: Vector3) -> void:
	body.warp(p, PI if side == 1 else 0.0)
	target = p
	plan = {}
	think = -1.0
	leaving = false
	serving = false
	body.lunge = 0.0
	body.jump = 0.0
	body.swing.t = 9.0

# Quelqu'un vient de frapper.
func on_struck(by_team: int) -> void:
	if frozen:
		return
	if by_team == team:
		plan = {}
		_recover()
		return
	think = float(skill.reflexe) * randf_range(0.85, 1.2)
	body.crouch = 0.13             # petit saut d'allègement
	leaving = false

func _recover() -> void:
	body.legs.lunge_at = null
	target = home

func _physics_process(dt: float) -> void:
	var sh := Game.shuttle
	var d := dt * sh.pace
	body.look = sh.pos if sh.visible and sh.state != Shuttle.REST else Game.human.eye()
	if think > 0.0:
		think -= d
		if think <= 0.0:
			_decide()
	if not plan.is_empty():
		due -= d
		_swing_if_needed()
		if due <= 0.0:
			_hit()
	_run(d, dt)

func _decide() -> void:
	var sh := Game.shuttle
	if sh.state != Shuttle.FLYING:
		return
	if not mine.call(self):
		target = home
		plan = {}
		return
	# Va-t-il sortir ? Plus le bot est fort, mieux il juge.
	var land := Flight.path(sh.pos, sh.vel, 1.0 / 60.0)
	var spot := land[land.size() - 1] + Vector3(randfn(0, 1), 0, randfn(0, 1)) * float(skill.ecart) * 0.35
	if not Game.mode.judge_in(spot, side) and Game.mode.judge_margin(spot, side) > 0.12:
		leaving = true
		plan = {}
		return
	plan = Intercept.plan(sh.pos, sh.vel, feet(), side, skill.vite, 0.0)
	if plan.is_empty():
		target = Vector3(spot.x, 0, clampf(absf(spot.z), 0.8, 6.4) * side)
		return
	due = plan.t
	target = plan.spot
	planned_shot = {}
	if plan.late > 0.0 or plan.point.y < 0.7:
		var o: Vector3 = Vector3(plan.point.x, 0, plan.point.z) - plan.spot
		body.legs.lunge_at = plan.spot + o * 0.55

func _swing_if_needed() -> void:
	if planned_shot.is_empty() and due < Swing.PREP * 0.98:
		planned_shot = _choose()
		body.swing.start(plan.style, plan.point, planned_shot.dir, due)
	var low := clampf(1.0 - plan.point.y / 1.1, 0.0, 1.0)
	var near := smoothstep(0.35, 0.05, due)
	body.lunge = lerpf(body.lunge, maxf(low, 0.7 if plan.late > 0.0 else 0.0) * near, 0.2)
	if planned_shot.get("saut", false):
		body.jump = maxf(0.0, 0.34 * (1.0 - pow(due / 0.26, 2)))

# Choix tactique selon la hauteur du volant, le niveau et la position adverse.
func _choose() -> Dictionary:
	var p: Vector3 = plan.point
	var foe: Vector3 = rival.call(self)
	var w := Court.half_width(doubles) - 0.25
	var away := -signf(foe.x) if absf(foe.x) > 0.25 else (1.0 if randf() < 0.5 else -1.0)
	var depth := absf(p.z)
	var foe_deep := absf(foe.z) > 3.9
	var bold := randf()
	var kind := "lob"
	var to := Vector3(away * w * randf_range(0.45, 0.95), 0, 5.8)
	var saut := false
	if p.y > 2.0:
		if bold < skill.attaque and depth < 5.6:
			kind = "smash"
			to = Vector3((away if randf() < 0.65 else -away) * w * randf_range(0.4, 0.92), 0, randf_range(3.6, 5.4))
			saut = skill.smash > 50.0 and p.y > 2.3
		elif bold < float(skill.attaque) * 0.6 + 0.35 and foe_deep or randf() < 0.22:
			kind = "amorti"
			to = Vector3(away * w * randf_range(0.5, 0.95), 0, randf_range(1.0, 1.9))
		else:
			kind = "degage"
			to = Vector3(away * w * randf_range(0.4, 0.92), 0, randf_range(5.6, 6.35))
	elif depth < 2.6:
		if p.y > 1.45 and bold < float(skill.attaque) + 0.2:
			kind = "pousse"
			to = Vector3(away * w * 0.8, 0, randf_range(4.2, 5.8))
		elif bold < 0.45 and not doubles:
			kind = "filet"
			to = Vector3(away * w * randf_range(0.4, 0.9), 0, randf_range(0.6, 1.2))
		else:
			to.z = randf_range(5.5, 6.3)
	elif p.y > 1.1 and bold < 0.4:
		kind = "drive"
		to = Vector3(away * w * 0.75, 0, randf_range(4.0, 5.6))
	elif bold < 0.3:
		kind = "amorti"
		to = Vector3(away * w * 0.7, 0, randf_range(1.0, 1.8))
	# Les niveaux doux renvoient haut et vers toi.
	if randf() < skill.gentil:
		kind = "lob" if p.y < 1.8 else "degage"
		to = Vector3(clampf(foe.x + randf_range(-0.7, 0.9), -w, w), 0, clampf(absf(foe.z) + randf_range(-0.6, 0.6), 2.8, 5.4))
	to.z *= -side
	to += Vector3(randfn(0, 1), 0, randfn(0, 1)) * float(skill.ecart)
	if plan.late > 0.0 and kind in ["smash", "drive", "pousse"]:
		kind = "lob"
	var dir := Vector3(to.x - p.x, {"smash": -1.6, "lob": 4.0, "degage": 3.0, "filet": 2.0}.get(kind, 0.4), to.z - p.z).normalized()
	return {"kind": kind, "to": to, "dir": dir, "saut": saut}

func _hit() -> void:
	var sh := Game.shuttle
	var pl := plan
	plan = {}
	body.legs.lunge_at = null
	if sh.state != Shuttle.FLYING or sh.last_hitter == self:
		return
	# Assez près ? La raquette et la fente donnent un peu d'allonge.
	var o: Vector2 = Intercept.STANCE[pl.style]
	var ideal := Vector3(sh.pos.x - o.x * side, 0, sh.pos.z + o.y * side)
	var miss := feet().distance_to(ideal)
	if miss > 0.6 or randf() < float(skill.rate) * (0.5 + miss * 2.5 + clampf((sh.vel.length() - 14.0) * 0.12, 0.0, 3.5)):
		_recover()
		return
	var shot := planned_shot if not planned_shot.is_empty() else {"kind": "lob", "to": Vector3(0, 0, -side * 5.0)}
	var from := sh.pos
	from.y = maxf(from.y, 0.15)
	var margin: float = maxf(0.03, 0.16 + randfn(0, 1) * float(skill.ecart) * 0.17)
	var v := Solver.shot(shot.kind, from, shot.to, float(skill.smash) * randf_range(0.88, 1.05), margin)
	Hits.sound(from, v.length(), 0.0)
	sh.launch(from, v, self)
	Game.mode.on_hit(self, v)

func _run(d: float, dt: float) -> void:
	var gap := target - feet()
	gap.y = 0.0
	var vite: float = skill.vite
	if frozen:
		vite = 1.6
	var want := gap.normalized() * minf(vite, gap.length() * 5.0) if gap.length() > 0.04 else Vector3.ZERO
	if body.swing.active() and body.swing.t < 0.05 and body.swing.t > -0.12:
		want *= 0.35              # appui au moment de frapper
	body.speed = body.speed.move_toward(want, vite * 4.6 * d)
	body.global_position += body.speed * d
	body.crouch = lerpf(body.crouch, 0.075, 1.0 - exp(-dt * 5.0))
	if plan.is_empty():
		body.lunge = lerpf(body.lunge, 0.0, 1.0 - exp(-dt * 7.0))
		body.jump = move_toward(body.jump, 0.0, dt * 2.2)
	body.swing.guard = 1.0 if absf(feet().z) < 2.8 else 0.25
	# Le corps s'ouvre un peu vers le volant.
	var base := PI if side == 1 else 0.0
	var sh := Game.shuttle.pos - feet()
	var open := clampf(atan2(sh.x * -side, absf(sh.z)) , -0.5, 0.5) if Game.shuttle.visible else 0.0
	body.rotation.y = lerp_angle(body.rotation.y, base + open * 0.6 * (1.0 if side == -1 else 1.0), 1.0 - exp(-dt * 6.0))

# --- Service ---
func serve(right: bool, receiver_deep: bool) -> void:
	serving = true
	var sh := Game.shuttle
	var hold := func() -> Vector3: return body.to_global(Vector3(0.02, 0.92, 0.5) * (body.hip / 0.93))
	var long: bool = not doubles and (randf() < 0.45 or skill.gentil > 0.5) and not receiver_deep
	var x := 1.0 if right else -1.0       # carré de droite du receveur
	var w := Court.half_width(doubles)
	var to := Vector3(x * -side * randf_range(0.5, w - 0.5), 0, (randf_range(5.4, 6.2) if long else randf_range(2.35, 2.9)) * -side)
	if skill.gentil > 0.5:
		to = Vector3(x * -side * w * 0.5, 0, 4.6 * -side)
	to += Vector3(randfn(0, 1), 0, randfn(0, 1)) * float(skill.ecart) * 0.3
	var wait := randf_range(1.0, 1.7)
	while wait > 0.0:
		sh.hold_at(hold.call(), (Vector3(0, -0.8, 0.6 * -side)).normalized())
		wait -= 0.0 if get_tree().paused else get_physics_process_delta_time()
		await get_tree().physics_frame
		if not serving:
			return
	var p: Vector3 = hold.call()
	body.swing.start("service", p, Vector3(to.x - p.x, 1.5, to.z - p.z).normalized(), 0.45)
	while body.swing.t < 0.0:
		sh.hold_at(p, (Vector3(0, -0.8, 0.6 * -side)).normalized())
		await get_tree().physics_frame
		if not serving:
			return
	serving = false
	var v := Solver.shot("service_long" if long or skill.gentil > 0.5 else "service_court", p, to, 0.0, 0.07 + absf(randfn(0, 1)) * float(skill.ecart) * 0.2)
	Hits.sound(p, v.length(), 0.0)
	sh.launch(p, v, self)
	Game.mode.on_hit(self, v)

func cheer(won: bool) -> void:
	emotion = 1.0 if won else -1.0
	if won:
		body.swing.guard = 1.0
