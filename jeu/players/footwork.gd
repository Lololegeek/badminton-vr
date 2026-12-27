class_name Footwork
extends RefCounted
# Les pieds se posent vraiment au sol et ne glissent pas : chaque pied fait un pas quand le corps s'éloigne.
var me: Athlete
var feet := [Vector3.ZERO, Vector3.ZERO]      # gauche, droite (monde)
var from := [Vector3.ZERO, Vector3.ZERO]
var goal := [Vector3.ZERO, Vector3.ZERO]
var phase := [1.0, 1.0]
var time := [0.2, 0.2]
var lift := [0.0, 0.0]
var center := Vector3.ZERO
var dip := 0.0
var lunge_at = null                            # où planter le pied droit en fente
var _squeak := 0.0

func _init(a: Athlete) -> void:
	me = a

func _rest_spot(i: int, lead := 0.0) -> Vector3:
	var w := 0.21 + me.crouch * 0.7
	var p := me.global_transform * Vector3(w if i == 0 else -w, 0, 0.05 if i == 0 else 0.1)
	return Vector3(p.x, 0, p.z) + me.speed * lead

func reset() -> void:
	for i in 2:
		feet[i] = _rest_spot(i)
		phase[i] = 1.0
	lunge_at = null

func advance(dt: float) -> void:
	var v := me.speed.length()
	_squeak -= dt
	for i in 2:
		if phase[i] < 1.0:
			phase[i] = minf(1.0, phase[i] + dt / time[i])
			var k: float = smoothstep(0.0, 1.0, phase[i])
			feet[i] = (from[i] as Vector3).lerp(goal[i], k)
			lift[i] = sin(phase[i] * PI) * (0.05 + clampf(v * 0.022, 0.0, 0.1))
			if phase[i] >= 1.0:
				lift[i] = 0.0
				if v > 2.2 and _squeak < 0.0 and randf() < 0.3:
					_squeak = 0.5
					Sfx.play("crisse%d" % randi_range(1, 3), feet[i], 0.35, randf_range(0.9, 1.15))
				else:
					Sfx.play("pas", feet[i], clampf(0.08 + v * 0.05, 0.0, 0.35), randf_range(0.85, 1.15))
	var worst := -1
	var gap := 0.13 + v * 0.045
	for i in 2:
		var d: float = (feet[i] as Vector3).distance_to(_rest_spot(i))
		if phase[i] >= 1.0 and d > gap:
			gap = d
			worst = i
	if worst >= 0 and phase[1 - worst] >= (1.0 if v < 1.0 else 0.62):
		_step(worst, _rest_spot(worst, 0.16 if v > 0.5 else 0.0), clampf(0.24 - v * 0.022, 0.13, 0.24))
	if lunge_at != null and phase[1] >= 1.0 and (feet[1] as Vector3).distance_to(lunge_at) > 0.15:
		_step(1, lunge_at, 0.2)
	var mid: Vector3 = me.to_local(((feet[0] as Vector3) + feet[1]) / 2.0)
	center = center.lerp(Vector3(clampf(mid.x, -0.3, 0.3), 0, clampf(mid.z, -0.3, 0.35)), 1.0 - exp(-dt * 10.0))
	dip = lerpf(dip, clampf(((feet[0] as Vector3).distance_to(feet[1]) - 0.5) * 0.22, 0.0, 0.2), 1.0 - exp(-dt * 12.0))

func _step(i: int, to: Vector3, seconds: float) -> void:
	from[i] = feet[i]
	goal[i] = Vector3(to.x, 0, to.z)
	phase[i] = 0.0
	time[i] = seconds

func place(map: SkeletonMap) -> void:
	for i in 2:
		var s: String = ["l", "r"][i]
		var foot_h: float = map.rest["foot_" + s].y
		var p := me.to_local(feet[i]) + Vector3(0, foot_h + lift[i] + me.jump * 0.92, 0)
		var pitch: float = lift[i] * 3.2
		if me.seated:
			p = Vector3(0.14 if i == 0 else -0.14, foot_h, 0.42)
			pitch = 0.0
		var out := 0.22 if i == 0 else -0.22
		map.limb("thigh_" + s, "calf_" + s, "foot_" + s, p, Vector3(out * 1.4, 0.15, 1.0))
		map.turn("foot_" + s, Basis.from_euler(Vector3(pitch + me.jump * 1.6, out, 0)))
		map.follow("ball_" + s)
