class_name Shuttle
extends Node3D
# Le volant : vol, retournement après la frappe, filet, sol.
signal landed(pos: Vector3)
signal struck(by: Object)
signal net_touched
enum { REST, HELD, FLYING, DEAD }
var state := REST
var pos := Vector3.ZERO
var prev := Vector3.ZERO
var vel := Vector3.ZERO
var last_hitter: Object
var hits := 0
var pace := 1.0
var axis := Vector3.DOWN          # où pointe le bouchon
var axis_v := Vector3.ZERO
var spin := 0.0
var flown := 0.0
var trail: ShuttleTrail
var model: MeshInstance3D
var shade: MeshInstance3D

func _ready() -> void:
	process_physics_priority = 10
	model = ShuttleModel.build()
	add_child(model)
	trail = ShuttleTrail.new()
	add_child(trail)
	shade = ShuttleModel.shadow()
	add_child(shade)
	rest()

func rest() -> void:
	state = REST
	visible = false
	hits = 0
	last_hitter = null

func hold_at(p: Vector3, cork := Vector3.DOWN) -> void:
	state = HELD
	visible = true
	pos = p
	prev = p
	vel = Vector3.ZERO
	axis = cork
	axis_v = Vector3.ZERO
	trail.wipe()
	_show()

func launch(p: Vector3, v: Vector3, by: Object) -> void:
	state = FLYING
	visible = true
	pos = p
	prev = p
	vel = v
	last_hitter = by
	hits += 1
	flown = 0.0
	# Le volant part plumes en avant puis se retourne en quelques dizaines de millisecondes.
	axis_v += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 3.0
	struck.emit(by)

func let_fall() -> void:
	state = FLYING
	last_hitter = null

func _physics_process(dt: float) -> void:
	if state == FLYING or state == DEAD:
		prev = pos
		var left := dt * pace
		while left > 0.0 and (state == FLYING or state == DEAD):
			var h := minf(left, 1.0 / 240.0)
			left -= h
			_advance(h)
		flown += dt * pace
	_turn(dt * pace)
	_show()

func _advance(h: float) -> void:
	var s := Flight.step(pos, vel, h)
	var q: Vector3 = s[0]
	if signf(q.z) != signf(pos.z) and pos.z != 0.0 and absf(q.x) < Court.W_DOUBLE:
		var c := pos.lerp(q, pos.z / (pos.z - q.z))
		var top := Court.net_height(c.x)
		if c.y < top + 0.012 and c.y > 0.76:
			_hit_net(c, top)
			return
	pos = q
	vel = s[1]
	if pos.y <= 0.03:
		pos.y = 0.03
		if state == FLYING:
			state = DEAD
			Sfx.play("sol", pos, 0.8, randf_range(0.92, 1.08))
			landed.emit(pos)
		vel = Vector3(vel.x * 0.25, absf(vel.y) * 0.22, vel.z * 0.25)
		if vel.length() < 0.5:
			vel = Vector3.ZERO
			state = REST

func _hit_net(c: Vector3, top: float) -> void:
	var from := signf(pos.z)
	Sfx.play("filet", c, clampf(vel.length() / 14.0, 0.25, 1.0))
	Game.hall.net.shake(c, vel)
	net_touched.emit()
	if top - c.y < 0.03 and randf() < 0.6:
		# Bande : il bascule de l'autre côté, au désespoir de l'adversaire.
		pos = Vector3(c.x, top + 0.02, -from * 0.03)
		vel = Vector3(vel.x * 0.2, 0.5, -from * clampf(absf(vel.z) * 0.12, 0.3, 0.9))
	else:
		pos = Vector3(c.x, c.y, from * 0.04)
		vel = Vector3(vel.x * 0.12, minf(vel.y, 0.0) * 0.3, from * absf(vel.z) * 0.05)

func _turn(dt: float) -> void:
	if state == HELD or state == REST:
		return
	var speed := vel.length()
	if speed > 0.3 and dt > 0.0:
		var goal := vel / speed
		var stiff := 40.0 + speed * speed * 9.0
		var n := 4
		for i in n:
			var h := dt / n
			var pull := (goal - axis * goal.dot(axis)) * stiff
			if goal.dot(axis) < -0.95:
				pull += axis.cross(Vector3(0.3, 0.8, 0.5)).normalized() * stiff * 0.4
			axis_v += (pull - axis_v * (7.0 + speed * 1.3)) * h
			axis = (axis + axis_v * h).normalized()
			axis_v -= axis * axis_v.dot(axis)
	spin += dt * speed * 1.4

func _show() -> void:
	if not visible:
		return
	var y := -axis
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	model.global_transform = Transform3D(Basis(x, y, x.cross(y)) * Basis(Vector3.UP, spin), pos)
	shade.global_position = Vector3(pos.x, 0.006, pos.z)
	shade.scale = Vector3.ONE * clampf(1.0 + pos.y * 0.25, 1.0, 2.4)
	trail.follow(pos, vel.length() if state == FLYING else 0.0)
