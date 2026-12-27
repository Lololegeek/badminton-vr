class_name RacketGrip
extends RefCounted
# Tient la raquette dans la main et gère la frappe : contact réel, puissance, aide à la visée.
const BOOST := 1.32            # compense l'allonge et le coup de poignet qu'on n'a pas avec une manette
var me: Human
var last := Transform3D.IDENTITY
var fresh := true
var cool := 0.0
var best := 0.0
var _shuttle_last := Vector3.ZERO

func _init(h: Human) -> void:
	me = h

func pose_of(h: Hand) -> Transform3D:
	var tilt := deg_to_rad(Settings.racket_tilt() + (18.0 if h.pose.bare else 0.0))
	var f := h.frame
	var shaft := (-f.basis.z * cos(tilt) + f.basis.y * sin(tilt)).normalized()
	var face := f.basis.x
	return Transform3D(Basis(shaft.cross(face), shaft, face).orthonormalized(), f * Vector3(0, 0, -0.02))

func advance(dt: float) -> void:
	var h := me.main_hand()
	me.racket.visible = h.pose.valid and not Game.menu.visible
	cool -= dt
	if not h.pose.valid:
		fresh = true
		return
	var now := pose_of(h)
	var sh := Game.shuttle
	if fresh:
		last = now
		fresh = false
	me.racket.global_transform = now
	if me.racket.visible:
		h.glove.hold(now)
	# Vent dans les cordes.
	var tip_v := (now * Vector3(0, Racket.HEAD, 0) - last * Vector3(0, Racket.HEAD, 0)).length() / dt
	if tip_v > 9.0 and cool < -0.35:
		cool = 0.0
		Sfx.play("vent", now * Vector3(0, Racket.HEAD, 0), clampf(tip_v / 26.0, 0.1, 0.8), randf_range(0.9, 1.1))
	if cool <= 0.0 and me.can_hit and not me.get_tree().paused and (sh.state == Shuttle.FLYING or (sh.state == Shuttle.HELD and me.holding)) and (sh.last_hitter != me):
		var grow := 1.0 + Settings.assist() * 0.75
		# Le volant a déjà bougé pendant ce pas de temps : on compare les deux trajets.
		var c := Contact.sweep(last, now, _shuttle_last if sh.state == Shuttle.FLYING else sh.pos, sh.pos, dt, grow)
		if not c.is_empty():
			_strike(c, h)
	_shuttle_last = sh.pos
	last = now

func _strike(c: Dictionary, h: Hand) -> void:
	var sh := Game.shuttle
	var serve := me.holding
	var rv: Vector3 = c.velocity * (BOOST + 0.4 * Settings.assist())
	if serve and rv.length() < 0.7:
		return                    # la raquette effleure le volant tenu : on ne sert pas
	var v := Contact.bounce(sh.vel, rv, c.normal, c.off)
	v = v.limit_length(Solver.MAX_SPEED)
	var from: Vector3 = sh.pos
	from.y = maxf(from.y, 0.12)
	v = Assist.guide(from, v, me, serve)
	me.holding = false
	cool = 0.22
	Hits.sound(from, v.length(), c.off / 1.75)
	h.rumble(clampf(0.35 + v.length() / 40.0, 0.35, 1.0), 0.05 + minf(0.06, v.length() * 0.0015))
	sh.launch(from, v, me)
	me.hit.emit(v, {"off": c.off, "from": from, "serve": serve})
	if Game.mode:
		Game.mode.on_hit(me, v)
