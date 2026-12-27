class_name Mover
extends RefCounted
# Ta pièce fait 2 mètres, le terrain en fait 13 : le jeu court pour toi, tu n'as qu'à frapper.
var me: Human
var target := Vector3.ZERO
var speed := Vector3.ZERO
var running := false
var home := Vector3(0, 0, 3.6)
var think := -1.0
var plan := {}
var hop := -1.0

func _init(h: Human) -> void:
	me = h

func stop() -> void:
	speed = Vector3.ZERO
	running = false
	think = -1.0
	hop = -1.0

func go(p: Vector3) -> void:
	target = p
	running = true
	hop = 0.12

func on_struck(by_team: int) -> void:
	if Settings.pick.depl == 2 or not me.playing:
		return
	if by_team == me.team:
		think = -1.0
		plan = {}
		go(home)
	else:
		think = 0.09

func _decide() -> void:
	var sh := Game.shuttle
	if sh.state != Shuttle.FLYING or not Game.mode or not Game.mode.is_for(me):
		return
	plan = Intercept.plan(sh.pos, sh.vel, me.feet(), me.side, 5.4, 0.0, me.eye().y + 0.72, true)
	if plan.is_empty():
		return
	var spot: Vector3 = plan.spot
	# Gaucher : on se place de l'autre côté.
	if Settings.hand() == 0:
		spot.x = 2.0 * plan.point.x - spot.x
	spot.x = clampf(spot.x, -3.2, 3.2)
	spot.z = clampf(spot.z, 0.75, 7.4)
	go(spot)

func advance(dt: float) -> void:
	var d := dt * Game.shuttle.pace
	if think > 0.0:
		think -= d
		if think <= 0.0:
			_decide()
	if Settings.pick.depl == 2:
		_stick(dt)
		return
	if not running:
		me.vignette.power(0.0, dt)
		return
	var gap := target - me.feet()
	gap.y = 0.0
	if Settings.pick.depl == 1:
		# Bonds : un fondu très bref, aucun défilement.
		hop -= dt
		me.vignette.blink(clampf(1.0 - absf(hop - 0.03) / 0.09, 0.0, 1.0))
		if hop <= 0.03 and gap.length() > 0.15:
			me.global_position += gap
		if hop < -0.06:
			running = false
			me.vignette.blink(0.0)
		return
	var want := gap.normalized() * minf(5.4, gap.length() * 4.5)
	speed = speed.move_toward(want, 21.0 * d)
	me.global_position += speed * d
	me.vignette.power(clampf(speed.length() / 4.0, 0.0, 1.0), dt)
	if gap.length() < 0.05 and speed.length() < 0.2:
		running = false

func _stick(dt: float) -> void:
	var h := me.free_hand().grip_node
	var s := h.get_vector2("primary") if h else Vector2.ZERO
	var f := me.camera.global_basis
	var ahead := Vector3(-f.z.x, 0, -f.z.z).normalized()
	var right := Vector3(f.x.x, 0, f.x.z).normalized()
	var want := (right * s.x + ahead * s.y) * 4.6
	speed = speed.move_toward(want, 20.0 * dt)
	var p := me.feet() + speed * dt
	p = Vector3(clampf(p.x, -4.0, 4.0), 0, clampf(p.z, 0.4, 8.2))
	me.global_position += p - me.feet()
	me.vignette.power(clampf(speed.length() / 4.0, 0.0, 1.0), dt)
