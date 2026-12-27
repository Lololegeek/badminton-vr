extends Node
# Un humain simulé joue un exercice ou un match.
var args := {}
func _ready() -> void:
	var arm := TestArm.new()
	arm.err = float(args.get("erreur", "0.06"))
	arm.power = float(args.get("force", "1.0"))
	arm.up = float(args.get("haut", "0.45"))
	add_child(arm)
	Settings.pick.aide = int(args.get("aide", "0"))
	Settings.pick.vitesse = int(args.get("vitesse", "0"))
	Settings.pick.depl = int(args.get("depl", "0"))
	if args.has("detail"):
		Game.shuttle.landed.connect(func(p): print("niveau sol %.1f %.1f par %s" % [p.x, p.z, "moi" if Game.shuttle.last_hitter == Game.human else "autre"]))
		Game.human.hit.connect(func(v, i): print("niveau coup %.0f km/h de %.1f %.1f, monte %.2f" % [v.length() * 3.6, i.from.y, i.from.z, v.y / v.length()]))
	if args.has("exercice"):
		var t := Training.new()
		t.drill = args.exercice
		Game.play(t)
		while not t.done:
			await get_tree().physics_frame
		print("exercice %s : %d/15 réussis, %d gestes, %d touches" % [t.drill, t.good, arm.tries, arm.touched])
	else:
		var m := Match.new()
		m.level = int(args.get("joueur", "0"))
		m.doubles = args.has("adeux")
		Game.play(m)
		var t := 0.0
		while not m.over and t < 1500.0:
			await get_tree().physics_frame
			t += 1.0 / 72.0
		print("joueur contre niveau %d : %s%s, %d gestes, %d touches, %.1f coups par échange, max %d, %s, %d s" % [m.level, m.score.history, "" if m.over else " BLOQUÉ %s" % [m.score.pts], arm.tries, arm.touched, float(m.stats.coups) / maxi(1, m.stats.echanges), m.best_rally, m.stats.pourquoi, int(t)])
	get_tree().quit()
