class_name RealHand
extends Node3D
# Vraie main articulée, posée sur les 26 points suivis par le casque (ou simulés par la manette).
const FINGERS := {"thumb": [2, 3, 4, 5], "index": [7, 8, 9, 10], "middle": [12, 13, 14, 15], "ring": [17, 18, 19, 20], "pinky": [22, 23, 24, 25]}
var s := "r"
var map: SkeletonMap
var body: Node3D
var _fit: Basis
var grip: GripPose

func _init(side: int) -> void:
	s = "l" if side == 0 else "r"
	top_level = true
	body = load("res://humains/main_%s.glb" % s).instantiate()
	add_child(body)
	map = SkeletonMap.new(body.find_children("*", "Skeleton3D")[0])
	grip = GripPose.new(map, "main_" + s)
	for m in body.find_children("*", "MeshInstance3D"):
		m.extra_cull_margin = 4.0
	_fit = SkeletonMap.frame(map.rest["middle_01_" + s] - map.rest["hand_" + s], map.rest["index_01_" + s] - map.rest["pinky_01_" + s]).inverse()

# La main empoigne la raquette, doigts fermés sur le manche.
func hold(racket: Transform3D) -> void:
	var b := racket.basis * grip.racket.basis.inverse()
	global_transform = Transform3D(b, racket.origin - b * (grip.racket.origin + map.rest["hand_" + s]))
	grip.apply()

func show_pose(pose: HandPose) -> void:
	var j := pose.joints
	var b := SkeletonMap.frame(j[12] - j[1], j[7] - j[22]) * _fit
	global_transform = Transform3D(b, j[1] - b * map.rest["hand_" + s])
	var inv := b.inverse()
	for f in FINGERS:
		var ids: Array = FINGERS[f]
		var turn := Basis.IDENTITY
		for k in 3:
			var n := "%s_0%d_%s" % [f, k + 1, s]
			var next := "%s_0%d_%s" % [f, mini(k + 2, 3), s]
			var prev := n if k < 2 else "%s_02_%s" % [f, s]
			var dir: Vector3 = (map.rest[next] - map.rest[prev]).normalized()
			var want: Vector3 = inv * (j[ids[k + 1]] - j[ids[k]])
			if want.length() < 0.002:
				continue
			var now := turn * dir
			var g := Basis(Quaternion(now, want.normalized())) * turn
			map.sk.set_bone_pose_rotation(map.id[n], (turn.inverse() * g).get_rotation_quaternion())
			turn = g
