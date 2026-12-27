class_name Training
extends Node3D
# Lanceur de volants et zones à viser, un exercice par coup.
const DRILLS := {
	"degage": {"nom": "Dégagé", "texte": "Frappe haut au-dessus de ta tête, envoie au fond du terrain.", "lance": "lob", "vers": Vector3(0.25, 0, 4.9), "place": Vector3(0, 0, 5.0), "zone": [Vector3(0, 0, -5.6), Vector2(5.0, 2.0)]},
	"smash": {"nom": "Smash", "texte": "Bras tendu, frappe vers le bas de toutes tes forces.", "lance": "lob", "vers": Vector3(0.25, 0, 3.6), "place": Vector3(0, 0, 3.7), "zone": [Vector3(0, 0, -4.0), Vector2(5.0, 3.6)]},
	"amorti": {"nom": "Amorti", "texte": "Même geste que le smash, mais tout doux, juste derrière le filet.", "lance": "lob", "vers": Vector3(0.25, 0, 4.6), "place": Vector3(0, 0, 4.7), "zone": [Vector3(0, 0, -1.4), Vector2(5.0, 1.9)]},
	"filet": {"nom": "Jeu au filet", "texte": "Pose le volant de l'autre côté en le touchant à peine.", "lance": "filet", "vers": Vector3(0.55, 0, 0.95), "place": Vector3(0, 0, 1.6), "zone": [Vector3(0, 0, -1.2), Vector2(5.0, 1.7)]},
	"defense": {"nom": "Défense", "texte": "Des smashs t'arrivent dessus : renvoie-les haut et loin.", "lance": "smash", "vers": Vector3(0.45, 0, 4.4), "place": Vector3(0, 0, 3.7), "zone": [Vector3(0, 0, -4.9), Vector2(5.0, 3.4)]},
	"service": {"nom": "Service", "texte": "Frappe le volant tenu dans l'autre main, vers le carré en diagonale.", "lance": "", "vers": Vector3.ZERO, "place": Vector3(0.55, 0, 2.4), "zone": [Vector3(-1.3, 0, -4.3), Vector2(2.5, 4.6)]},
}
const TOTAL := 15
var drill := "degage"
var n := 0
var good := 0
var streak := 0
var best := 0
var open := false
var done := false
var machine: Node3D
var pad: MeshInstance3D

func _ready() -> void:
	var d: Dictionary = DRILLS[drill]
	Game.shuttle.pace = Settings.pace()
	Game.human.doubles = false
	Game.human.playing = true
	Game.human.can_hit = true
	Game.human.mover.home = d.place
	Game.human.place(d.place)
	Game.shuttle.landed.connect(_landed)
	_machine()
	_zone(d.zone[0], d.zone[1])
	Game.hall.board.show_names(d.nom.to_upper(), "RÉUSSIS")
	Game.hall.board.info(d.texte)
	Game.hall.board.say(d.nom, d.texte, 3.5)
	_run()

func _exit_tree() -> void:
	Game.human.playing = false

func _machine() -> void:
	var m := MeshKit.new()
	m.box(Vector3(0.5, 0.35, 0.5), Vector3(0, 0.95, 0), Color("d3222f"), 0.06)
	m.cyl(0.06, 0.3, Vector3(0, 1.1, 0.25), Color("16181f"), 0.01, Vector3(60, 0, 0))
	m.cyl(0.05, 0.5, Vector3(0.12, 1.35, -0.05), Color("f2f2ee"), 0.01)
	for i in 3:
		m.cyl(0.018, 0.95, Vector3(cos(i * 2.09) * 0.22, 0.42, sin(i * 2.09) * 0.22), Color("3a4152"), 0.004, Vector3(sin(i * 2.09) * -18, 0, cos(i * 2.09) * 18))
	machine = m.node()
	machine.position = Vector3(0, 0, -4.4 if drill != "filet" else -1.6)
	machine.visible = drill != "service"
	add_child(machine)

func _zone(p: Vector3, s: Vector2) -> void:
	pad = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = s
	pad.mesh = q
	pad.position = p + Vector3.UP * 0.004
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.82, 0.25, 0.32)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pad.material_override = m
	add_child(pad)

func wait(s: float) -> void:
	while s > 0.0:
		await get_tree().physics_frame
		if not get_tree().paused:
			s -= get_physics_process_delta_time()

func _run() -> void:
	await wait(3.0)
	while n < TOTAL:
		n += 1
		open = true
		_show()
		if DRILLS[drill].lance == "":
			Game.human.take_shuttle(true)
			while open:
				await get_tree().physics_frame
		else:
			_feed()
			var t := 6.5
			while open and t > 0.0:
				await get_tree().physics_frame
				if not get_tree().paused:
					t -= get_physics_process_delta_time()
		open = false
		await wait(1.1)
	done = true
	var note := int(good * 100.0 / TOTAL)
	Settings.save.scores[drill] = maxi(int(Settings.save.scores.get(drill, 0)), good)
	Settings.store()
	Game.hall.board.say("%d / %d" % [good, TOTAL], "Meilleure série : %d   Record : %d" % [best, Settings.save.scores[drill]], 5.0)
	Game.hall.crowd.react(note / 100.0)
	await wait(4.0)
	if Game.mode == self:
		Game.menu.open("entrainement")

func _feed() -> void:
	var d: Dictionary = DRILLS[drill]
	var from := machine.position + Vector3(0, 1.2 if d.lance != "smash" else 2.4, 0.35)
	var to: Vector3 = d.vers + Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.3, 0.3))
	if Settings.hand() == 0:
		to.x = -to.x
	Sfx.play("lanceur", from, 0.8)
	Game.shuttle.hits = 0
	Game.shuttle.launch(from, Solver.shot(d.lance, from, to, 26.0), self)
	Game.human.on_struck(1)

func _show() -> void:
	var b := Game.hall.board
	b.pts[0].text = "%d" % n
	b.pts[1].text = "%d" % good

func on_hit(_who: Object, v: Vector3) -> void:
	var kmh := v.length() * 3.6
	if kmh > 90.0:
		Game.hall.board.info("%d km/h" % int(kmh))
	if kmh > Settings.save.smash:
		Settings.save.smash = kmh

func is_for(_who: Object) -> bool:
	return true

func judge_in(_p: Vector3, _s: int) -> bool:
	return true

func judge_margin(_p: Vector3, _s: int) -> float:
	return 0.0

func _landed(p: Vector3) -> void:
	if not open:
		return
	if Game.shuttle.last_hitter == null:
		Game.human.take_shuttle(true)
		return
	open = false
	var z: Array = DRILLS[drill].zone
	var c: Vector3 = z[0]
	var s: Vector2 = z[1]
	var ok := Game.shuttle.last_hitter == Game.human and absf(p.x - c.x) <= s.x / 2 and absf(p.z - c.z) <= s.y / 2
	if ok:
		good += 1
		streak += 1
		best = maxi(best, streak)
		Sfx.flat("bien", 0.5)
		Game.hall.board.say("Oui !" if streak < 3 else "Série de %d !" % streak, "", 0.8)
	else:
		streak = 0
		if Game.shuttle.last_hitter == Game.human:
			Game.hall.board.say("Presque", "vise la zone jaune", 0.8)
	var m: StandardMaterial3D = pad.material_override
	m.albedo_color = Color(0.3, 1.0, 0.45, 0.6) if ok else Color(1.0, 0.35, 0.3, 0.5)
	create_tween().tween_property(m, "albedo_color", Color(1.0, 0.82, 0.25, 0.32), 0.8)
	_show()
