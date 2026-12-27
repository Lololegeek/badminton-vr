class_name Pages
# Contenu de chaque page du menu.
const RED := Color("c4202d")
const BLUE := Color("1f4fa8")
const GREEN := Color("1c7a58")
const GREY := Color("39445a")

static func build(m: Menu, p: String) -> void:
	match p:
		"accueil": _home(m)
		"simple": _levels(m, false)
		"double": _levels(m, true)
		"entrainement": _drills(m)
		"reglages": _settings(m)
		"pause": _pause(m)
		"fin": _end(m)
		"aide": _help(m)

static func _home(m: Menu) -> void:
	var s := Settings.save
	m.frame(0.92, 0.66, "PLEIN VOLANT", "%d victoires   %d titres   smash record %d km/h" % [s.victoires, s.titres, int(s.smash)])
	m.tile(Vector2(-0.22, 0.1), Vector2(0.42, 0.13), "MATCH SIMPLE", func(): m.open("simple"), RED)
	m.tile(Vector2(0.22, 0.1), Vector2(0.42, 0.13), "DOUBLE", func(): m.open("double"), BLUE)
	m.tile(Vector2(-0.22, -0.05), Vector2(0.42, 0.13), "TOURNOI", func(): Tournament.start(), Color("b8860b"))
	m.tile(Vector2(0.22, -0.05), Vector2(0.42, 0.13), "ENTRAÎNEMENT", func(): m.open("entrainement"), GREEN)
	m.tile(Vector2(-0.22, -0.2), Vector2(0.42, 0.11), "RÉGLAGES", func(): m.open("reglages"), GREY)
	m.tile(Vector2(0.22, -0.2), Vector2(0.42, 0.11), "COMMENT JOUER", func(): m.open("aide"), GREY)
	var r := Fonts.label("Tournoi : %s" % Tournament.ROUNDS[clampi(int(s.tournoi), 0, 5)], 0.022, Color("ffe9a8"), Fonts.TEXT)
	r.position = Vector3(0, -0.29, -0.017)
	m.content.add_child(r)

static func _levels(m: Menu, doubles: bool) -> void:
	m.frame(0.92, 0.7, "Double" if doubles else "Match simple", "%s points, volant %s, aide %s" % [Settings.text("points"), Settings.text("vitesse").to_lower(), Settings.text("aide").to_lower()])
	for i in 6:
		var p := Vector2(-0.22 + (i % 2) * 0.44, 0.13 - (i / 2) * 0.13)
		var t := m.tile(p, Vector2(0.42, 0.115), Roster.SKILL[i].nom, func(): Game.quick_match(i, doubles), GREEN.lerp(RED, i / 5.0))
		t.label.position.y = 0.018
		var w := Fonts.label(Roster.LIST[i].nom + ("" if not doubles else " + 1"), 0.024, Color("ffe9a8"), Fonts.TEXT)
		w.position = Vector3(0, -0.03, 0.0102)
		t.face.add_child(w)
	m.tile(Vector2(0, -0.27), Vector2(0.4, 0.08), "RETOUR", func(): m.open("accueil"), GREY)

static func _drills(m: Menu) -> void:
	m.frame(0.92, 0.7, "Entraînement", "15 volants par exercice")
	var i := 0
	for k in Training.DRILLS:
		var p := Vector2(-0.22 + (i % 2) * 0.44, 0.13 - (i / 2) * 0.13)
		var t := m.tile(p, Vector2(0.42, 0.115), Training.DRILLS[k].nom, func(): _train(k), GREEN)
		t.label.position.y = 0.018
		var r := Fonts.label("record %d / 15" % int(Settings.save.scores.get(k, 0)), 0.024, Color("ffe9a8"), Fonts.TEXT)
		r.position = Vector3(0, -0.03, 0.0102)
		t.face.add_child(r)
		i += 1
	m.tile(Vector2(0, -0.27), Vector2(0.4, 0.08), "RETOUR", func(): Game.home(), GREY)

static func _train(k: String) -> void:
	var t := Training.new()
	t.drill = k
	Game.play(t)

static func _settings(m: Menu) -> void:
	m.frame(1.02, 0.78, "Réglages", "Touche une ligne pour changer")
	var rows := [["aide", "Aide à la visée"], ["depl", "Déplacement"], ["vitesse", "Vitesse du volant"], ["points", "Points par set"], ["jeux", "Format"], ["main", "Main"], ["angle", "Angle raquette"], ["arbitre", "Arbitre"], ["confort", "Confort"]]
	for i in rows.size():
		var k: String = rows[i][0]
		var p := Vector2(-0.25 + (i % 2) * 0.5, 0.18 - (i / 2) * 0.098)
		var t := m.tile(p, Vector2(0.48, 0.086), rows[i][1], func(): pass, Color("24344f"), Settings.text(k))
		t.pressed.connect(func(): Settings.next(k); t.value.text = Settings.text(k))
	var back := "pause" if Game.mode else "accueil"
	m.tile(Vector2(0.25, 0.18 - 4 * 0.098), Vector2(0.48, 0.086), "RETOUR", func(): m.open(back), RED)

static func _pause(m: Menu) -> void:
	m.frame(0.62, 0.56, "Pause")
	m.tile(Vector2(0, 0.08), Vector2(0.5, 0.1), "REPRENDRE", func(): m.close(), GREEN)
	m.tile(Vector2(0, -0.04), Vector2(0.5, 0.1), "RÉGLAGES", func(): m.open("reglages"), GREY)
	m.tile(Vector2(0, -0.16), Vector2(0.5, 0.1), "QUITTER", func(): Game.home(), RED)

static func _end(m: Menu) -> void:
	var won: bool = m.get_meta("gagne")
	var d: Dictionary = m.get_meta("match")
	m.frame(0.66, 0.5, "Victoire !" if won else "Défaite", "Tu peux être fier" if won else "La revanche ?")
	var again := func():
		if d.tournoi:
			Tournament.start()
		else:
			Game.quick_match(d.level, d.doubles)
	m.tile(Vector2(0, 0.04), Vector2(0.54, 0.11), ("TOUR SUIVANT" if won else "RÉESSAYER") if d.tournoi else "REJOUER", again, GREEN)
	m.tile(Vector2(0, -0.1), Vector2(0.54, 0.11), "MENU", func(): Game.home(), GREY)

static func _help(m: Menu) -> void:
	m.frame(1.0, 0.74, "Comment jouer")
	var t := Fonts.label("Tu n'as pas besoin de courir : le jeu t'amène au volant, tu n'as qu'à frapper.\n\nPour servir, tape le volant que tu tiens dans l'autre main.\n\nHaut + fort vers le bas = smash.  Haut + vers le haut = dégagé.\nTout doux = amorti.\n\nRègle la sangle de la manette et vérifie qu'il n'y a rien ni personne autour de toi !\n\nPause : bouton menu, B ou Y. Mains nues : lève le poing libre au-dessus de la tête.", 0.031, Color("eaf2ff"), Fonts.TEXT, 0.92)
	t.position = Vector3(0, 0.01, -0.017)
	m.content.add_child(t)
	m.tile(Vector2(0, -0.31), Vector2(0.4, 0.08), "COMPRIS", func(): m.open("accueil"), GREEN)
