class_name Athlete
extends Node3D
# Un joueur visible : corps animé en direct (jambes qui font de vrais pas, buste qui tourne, bras qui frappe).
# Regarde vers +Z dans son propre repère.
const LIFT := 0.985
var map: SkeletonMap
var racket: Racket
var legs: Footwork
var swing: Swing
var speed := Vector3.ZERO      # vitesse au sol, repère monde
var look := Vector3(0, 1.5, 5) # point regardé, monde
var crouch := 0.05
var jump := 0.0
var lunge := 0.0
var seated := false
var hip := 0.9
var body: Node3D
var _chest := Vector3.ZERO     # lacet, tangage, roulis du buste
var _head := Basis.IDENTITY
var grip: GripPose
var _fingers := false
var t := randf() * 9.0

static func make(parent: Node3D, look_: Dictionary, with_racket := true) -> Athlete:
	var a := Athlete.new()
	a.body = load("res://humains/%s.glb" % look_.corps).instantiate()
	a.add_child(a.body)
	var sk: Skeleton3D = a.body.find_children("*", "Skeleton3D")[0]
	a.map = SkeletonMap.new(sk)
	a.hip = a.map.rest.pelvis.y
	a.grip = GripPose.new(a.map, look_.corps)
	Outfit.dress(sk, look_)
	parent.add_child(a)
	a.legs = Footwork.new(a)
	a.swing = Swing.new(a)
	if with_racket:
		a.racket = Racket.new()
		a.add_child(a.racket)
	return a

func warp(p: Vector3, yaw: float) -> void:
	position = p
	rotation.y = yaw
	speed = Vector3.ZERO
	legs.reset()

func _process(dt: float) -> void:
	t += dt
	swing.advance(dt * Game.shuttle.pace)
	legs.advance(dt)
	_pose(dt)

func _pose(dt: float) -> void:
	var local_v := global_basis.inverse() * speed
	var pose := swing.sample()
	var want := Vector3(pose.twist, 0.16 + clampf(local_v.z * 0.03, -0.12, 0.14) + pose.bend + lunge * 0.22, -clampf(local_v.x * 0.025, -0.1, 0.1) + pose.tilt)
	_chest = _chest.lerp(want, 1.0 - exp(-dt * 16.0))
	var breathe := sin(t * 2.1) * 0.006
	var low := crouch + lunge * 0.24 + legs.dip
	var pel := Vector3(legs.center.x * 0.6, hip * LIFT - low + jump + breathe, legs.center.z * 0.6 - 0.02)
	if seated:
		pel = Vector3(0, hip * 0.62, 0)
	map.turn("Root", Basis.IDENTITY)
	map.move_root("pelvis", pel, Basis.from_euler(Vector3(_chest.y * 0.25, _chest.x * 0.35, _chest.z * 0.3)))
	for i in 3:
		var k: float = [0.5, 0.75, 1.0][i]
		map.turn("spine_0%d" % (i + 1), Basis.from_euler(Vector3(_chest.y * k, _chest.x * (0.35 + 0.65 * k), _chest.z * k)))
	map.turn("neck_01", Basis.from_euler(Vector3(_chest.y * 0.5, _chest.x * 0.5, 0)))
	_turn_head(dt)
	for s in ["l", "r"]:
		var up: float = pose.shrug if s == "r" else pose.shrug_l
		map.turn("clavicle_" + s, map.rot.spine_03 * Basis(Vector3.BACK, (up if s == "l" else -up)))
	_arms(pose)
	legs.place(map)
	if not _fingers:
		_fingers = true
		_curl_fingers()

func _turn_head(dt: float) -> void:
	var eye: Vector3 = map.joint("head") + Vector3(0, 0.08, 0)
	var d := (to_local(look) - eye).normalized()
	var yaw := clampf(atan2(d.x, d.z), _chest.x - 1.1, _chest.x + 1.1)
	var pitch := clampf(-asin(clampf(d.y, -1, 1)), -0.85, 0.6)
	_head = _head.slerp(Basis.from_euler(Vector3(pitch * 0.85, yaw, 0)), 1.0 - exp(-dt * 12.0)).orthonormalized()
	map.turn("head", _head)

func _arms(pose: Dictionary) -> void:
	# Bras droit : la raquette commande, la main l'empoigne, le coude s'adapte.
	var s: Vector3 = pose.shaft
	var n: Vector3 = pose.face
	var rb := Basis(s.cross(n).normalized(), s, n).orthonormalized()
	var hb := rb * grip.racket.basis.inverse()
	var wrist: Vector3 = pose.hand - hb * grip.racket.origin
	var shoulder: Vector3 = map.joint("upperarm_r")
	var length: float = (map.rest.lowerarm_r - map.rest.upperarm_r).length() + (map.rest.hand_r - map.rest.lowerarm_r).length()
	var reach: Vector3 = wrist - shoulder
	if reach.length() > length * 0.995:
		wrist = shoulder + reach.normalized() * length * 0.995
	map.limb("upperarm_r", "lowerarm_r", "hand_r", wrist, pose.elbow)
	_twist("r", hb)
	map.turn("hand_r", hb)
	if racket:
		racket.transform = Transform3D(rb, map.at.hand_r + hb * grip.racket.origin)
	var l: Vector3 = pose.left
	map.limb("upperarm_l", "lowerarm_l", "hand_l", l, Vector3(0.5, -0.7, -0.5))
	var fore: Vector3 = (map.joint("hand_l") - map.at.lowerarm_l).normalized()
	map.turn("hand_l", _hand_basis("l", (fore + pose.left_point * 0.5).normalized(), Vector3(-0.3, 0.75, 0.45)))

# L'avant-bras accompagne la moitié de la rotation du poignet, sinon la peau se vrille.
func _twist(s: String, hand: Basis) -> void:
	var low: Basis = map.rot["lowerarm_" + s]
	var axis: Vector3 = (map.joint("hand_" + s) - map.at["lowerarm_" + s]).normalized()
	var q := (hand * low.inverse()).get_rotation_quaternion()
	var a := wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(axis), q.w), -PI, PI)
	map.turn("lowerarm_" + s, Basis(axis, clampf(a * 0.55, -1.5, 1.5)) * low)

func _hand_basis(s: String, fingers: Vector3, thumb: Vector3) -> Basis:
	var rf: Vector3 = (map.rest["middle_01_" + s] - map.rest["hand_" + s]).normalized()
	var rt: Vector3 = (map.rest["index_01_" + s] - map.rest["pinky_01_" + s])
	return SkeletonMap.frame(fingers, thumb) * SkeletonMap.frame(rf, rt).inverse()

# Doigts refermés sur le manche à droite, main souple à gauche.
func _curl_fingers() -> void:
	grip.apply()
	for s in ["l"]:
		var side: Vector3 = (map.rest["index_01_" + s] - map.rest["pinky_01_" + s]).normalized()
		var f: Vector3 = (map.rest["middle_01_" + s] - map.rest["hand_" + s]).normalized()
		var palm := side.cross(f) * (1.0 if s == "r" else -1.0)
		if palm.y > 0.0:
			palm = -palm
		var ax := f.cross(palm).normalized()
		for n in ["index", "middle", "ring", "pinky"]:
			for k in 3:
				var a: float = [1.0, 1.25, 0.8][k] if s == "r" else [0.25, 0.4, 0.25][k]
				map.sk.set_bone_pose_rotation(map.id["%s_0%d_%s" % [n, k + 1, s]], Quaternion(ax, a))
		for k in 3:
			map.sk.set_bone_pose_rotation(map.id["thumb_0%d_%s" % [k + 1, s]], Quaternion((palm + f * 0.4).normalized().cross(side).normalized(), ([0.1, 0.4, 0.5][k] if s == "r" else 0.1)))

# Position du tamis au moment de frapper, repère monde.
func head_point() -> Vector3:
	return racket.global_transform * Vector3(0, Racket.HEAD, 0) if racket else global_position + Vector3.UP
