class_name Trophy
static func show_to(me: Human) -> void:
	var gold := Color("ffc21a")
	var m := MeshKit.new()
	m.lathe([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.09, 0.05), Vector2(0.03, 0.08), Vector2(0.025, 0.16), Vector2(0.08, 0.22), Vector2(0.12, 0.34), Vector2(0.125, 0.4), Vector2(0.115, 0.4), Vector2(0.07, 0.24), Vector2(0, 0.22)], Vector3.ZERO, gold, 24, Vector3.ZERO, true)
	for s in [-1, 1]:
		m.torus(0.05, 0.01, Vector3(s * 0.14, 0.3, 0), gold, Vector3(90, 0, 0))
	var n := m.node()
	var mt: StandardMaterial3D = MeshKit.mat().duplicate()
	mt.metallic = 0.7
	mt.roughness = 0.25
	n.material_override = mt
	Game.root.add_child(n)
	n.global_position = me.feet() + Vector3(0, 1.1, -0.7)
	var tw := n.create_tween()
	tw.tween_property(n, "rotation:y", TAU * 3, 12.0)
	tw.tween_callback(n.queue_free)
	Confetti.rain(Game.root, Vector3(0, 7, 2), 260)
	Game.hall.crowd.react(1.0)
