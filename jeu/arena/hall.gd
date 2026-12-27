class_name Hall
extends Node3D
# La salle : terrain, filet, tribunes, public, arbitre, tableau.
var net: Net
var crowd: Crowd
var board: Board
var umpire: Athlete

func _ready() -> void:
	add_child(preload("res://arena/lights.gd").new())
	add_child(preload("res://arena/floor.gd").new())
	add_child(preload("res://arena/stands.gd").new())
	net = Net.new()
	add_child(net)
	crowd = Crowd.new()
	add_child(crowd)
	board = Board.new()
	add_child(board)
	_umpire()

func _umpire() -> void:
	var m := MeshKit.new()
	var steel := Color("3a4152")
	for s in [-1, 1]:
		m.box(Vector3(0.05, 1.5, 0.05), Vector3(-4.05, 0.75, s * 0.3), steel, 0.01)
		m.box(Vector3(0.05, 1.55, 0.05), Vector3(-4.75, 0.77, s * 0.3), steel, 0.01)
		m.box(Vector3(0.75, 0.05, 0.05), Vector3(-4.4, 1.72, s * 0.32), steel, 0.01)
	for i in 4:
		m.box(Vector3(0.06, 0.04, 0.6), Vector3(-4.03, 0.25 + i * 0.32, 0), steel, 0.01)
	m.box(Vector3(0.6, 0.06, 0.6), Vector3(-4.42, 1.47, 0), Color("1f4fa8"), 0.02)
	m.box(Vector3(0.06, 0.6, 0.6), Vector3(-4.74, 1.8, 0), Color("1f4fa8"), 0.02)
	m.box(Vector3(0.34, 0.03, 0.6), Vector3(-3.98, 1.06, 0), steel, 0.01)
	add_child(m.node())
	umpire = Athlete.make(self, {"corps": "homme_c", "maillot": Color("22304a"), "bande": Color("22304a"), "short": Color("14161c"), "chaussure": Color("14161c")}, false)
	umpire.warp(Vector3(-4.45, 1.03, 0), PI / 2)
	umpire.seated = true

func _process(_dt: float) -> void:
	if umpire and Game.shuttle:
		umpire.look = Game.shuttle.pos if Game.shuttle.visible else Game.human.eye()
