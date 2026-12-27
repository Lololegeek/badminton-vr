extends Node
var only := ""
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/pv_%s.jpg" % n, 0.9)
	print(n, " tirages ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	RenderingServer.render_loop_enabled = false

func cam(p: Vector3, to: Vector3, fov := 70.0) -> void:
	var c := get_node_or_null("c") as Camera3D
	if c == null:
		c = Camera3D.new()
		c.name = "c"
		add_child(c)
	c.fov = fov
	c.look_at_from_position(p, to)
	c.current = true

func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func want(n: String) -> bool:
	return only == "" or only == n

func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	await ticks(20)
	Game.human.camera.fov = 92
	if want("menu"):
		await shot("menu")
	if only == "pages":
		var me := Game.human
		var h: Hand = me.hands[1]
		h.scripted = true
		h.set_meta("essai", true)
		for q in ["simple", "entrainement", "reglages", "aide", "pause"]:
			Game.menu.open(q)
			await ticks(2)
			await shot("p_" + q)
		Game.menu.set_meta("gagne", true)
		Game.menu.set_meta("match", {"level": 0, "doubles": false, "tournoi": true})
		Game.menu.open("fin")
		await ticks(2)
		await shot("p_fin")
		# un vrai doigt traverse les boutons : menu, simple, premier niveau
		h.pose.valid = true
		Game.menu.open("accueil")
		for i in 2:
			await ticks(40)
			var t: Tile = Game.menu.tiles[0]
			for z in range(20, -3, -1):
				if not is_instance_valid(t):
					break
				var tip := t.global_transform * Vector3(0, 0, z * 0.006)
				h.pose.frame = Transform3D(Game.menu.global_basis, Vector3.ZERO)
				SynthHand.fill(h.pose, 1, 1.0, 0.0)
				h.pose.frame.origin = tip - h.pose.tip()
				SynthHand.fill(h.pose, 1, 1.0, 0.0)
				await get_tree().physics_frame
			print("tirages doigt : page '%s' mode %s" % [Game.menu.page, Game.mode])
		await ticks(300)
		Game.pause()
		var was := Game.shuttle.pos
		await ticks(200)
		print("tirages pause : bouge de %.3f m, état %d, pause %s, score %s" % [Game.shuttle.pos.distance_to(was), Game.shuttle.state, get_tree().paused, Game.mode.score.pts])
		Game.menu.close()
		await ticks(200)
		print("tirages reprise : %s" % [Game.shuttle.pos != was])
		get_tree().quit()
		return
	if want("mains"):
		Game.menu.close()
		Game.human.camera.rotation.x = -0.25
		for q in 2:
			var h := Game.human.hands[q]
			h.scripted = true
			h.set_meta("essai", true)
			h.pose.valid = true
			h.pose.frame = Transform3D(Basis.from_euler(Vector3(0.5, 0, 0)), Game.human.eye() + Vector3(-0.17 if q == 0 else 0.17, -0.2, -0.42))
			SynthHand.fill(h.pose, q, 0.0 if q == 0 else 1.0, 0.0 if q == 0 else 1.0)
		await ticks(3)
		await shot("mains")
	if only == "prise":
		Game.menu.close()
		var a := Athlete.make(Game.root, Roster.LIST[2])
		a.warp(Vector3(0, 0, 0.8), 0.0)
		a.look = Vector3(0, 1.5, 6)
		var c := Vector3(-0.35, 2.45, 1.1)
		var list := [["attente", "", 9.0], ["haut_arme", "haut", -0.2], ["haut_impact", "haut", 0.0], ["droit_impact", "droit", 0.0], ["revers_impact", "revers", 0.0], ["service", "service", 0.0]]
		for l in list:
			a.swing.kind = l[1]
			a.swing.contact = {"haut": Vector3(-0.3, 2.5, 1.02), "droit": Vector3(-0.78, 1.0, 1.22), "revers": Vector3(0.68, 1.1, 1.28), "service": Vector3(0.02, 0.92, 1.3)}.get(l[1], c)
			a.swing.out = Vector3(0, 0.1, 1)
			for i in 30:
				a.swing.t = l[2]
				a._pose(0.05)
			a.set_process(false)
			var h: Vector3 = a.racket.global_position
			cam(Vector3(-0.9, 1.6, 4.0), Vector3(-0.1, 1.35, 0.8), 48)
			await shot("a_%s_0" % l[0])
			cam(h + Vector3(-0.1, 0.12, 0.62), h, 40)
			await shot("a_%s_1" % l[0])
			cam(h + Vector3(-0.6, 0.1, -0.1), h, 40)
			await shot("a_%s_2" % l[0])
			cam(h + Vector3(0.6, 0.1, 0.1), h, 40)
			await shot("a_%s_3" % l[0])
		# la main du joueur
		a.visible = false
		var me := Game.human
		for q in 2:
			var h := me.hands[q]
			h.scripted = true
			h.set_meta("essai", true)
			h.pose.valid = true
			h.pose.frame = Transform3D(Basis.from_euler(Vector3(0.3, 0, 0)), me.eye() + Vector3(-0.2 if q == 0 else 0.2, -0.22, -0.42))
			SynthHand.fill(h.pose, q, 1.0, 1.0)
		await ticks(3)
		me.camera.current = true
		me.camera.fov = 75
		await shot("a_toi_0")
		var g: Vector3 = me.racket.global_position
		cam(g + Vector3(-0.35, 0.05, 0.1), g, 45)
		await shot("a_toi_1")
		cam(g + Vector3(0.35, 0.05, 0.1), g, 45)
		await shot("a_toi_2")
		cam(g + Vector3(0, 0.05, -0.36), g, 45)
		await shot("a_toi_3")
		get_tree().quit()
		return
	if want("salle"):
		cam(Vector3(5.5, 4.5, 10.5), Vector3(0, 0.8, 0))
		await shot("salle")
	Settings.pick.vitesse = 2
	var m := Match.new()
	m.level = 4
	m.auto = true
	m.doubles = only == "double"
	Game.play(m)
	var foe: Bot = m.teams[1][0]
	var done := {}
	var t := 0
	while t < 72 * 60 and done.size() < 7:
		t += 1
		await get_tree().physics_frame
		var s := foe.body.swing
		var k := ""
		for q in [["arme", -0.2], ["impact", 0.0], ["fin", 0.13]]:
			if s.active() and absf(s.t - q[1]) < 0.012:
				k = s.kind + "_" + q[0]
		if k != "" and not done.has(k) and (only == "" or only in [k, "gestes", "double"]):
			done[k] = 1
			var f := foe.feet()
			cam(f + Vector3(-1.9, 1.75, 2.5), f + Vector3(-0.15, 1.25, 0), 60)
			await get_tree().process_frame
			await shot("g_" + k)
	if want("jeu"):
		Game.human.place(Vector3(0, 0, 4.0))
		m.teams[0][0].body.visible = false
		Game.human.camera.current = true
		await get_tree().process_frame
		await shot("jeu")
	get_tree().quit()
