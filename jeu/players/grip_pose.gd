class_name GripPose
extends RefCounted
# Prise de raquette d'une main donnée, calculée d'avance par outils/grips.py.
var map: SkeletonMap
var racket := Transform3D.IDENTITY   # raquette vue du poignet, main au repos
var turns := {}                      # rotation locale de chaque phalange

func _init(m: SkeletonMap, model: String) -> void:
	map = m
	var g: Dictionary = GripData.DATA[model]
	var d: Vector3 = g.d
	var n: Vector3 = g.n
	racket = Transform3D(Basis(d.cross(n), d, n).orthonormalized(), g.c)
	turns = g.turns

func apply() -> void:
	for b in turns:
		map.sk.set_bone_pose_rotation(map.id[b], (turns[b] as Quaternion).normalized())
