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
