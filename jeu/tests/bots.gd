extends Node
# Deux bots de même niveau : l'échange doit être crédible.
var level := 0
var doubles := false
func _ready() -> void:
	Settings.pick.points = 2
	Settings.pick.vitesse = 2
	var m := Match.new()
	m.level = level
	m.doubles = doubles
	m.auto = true
	Game.play(m)
	var gaps := []
	for b in m.bots:
		b.body.set_meta("t", 0.0)
	get_tree().physics_frame.connect(func():
		for b in m.bots:
			if is_instance_valid(b) and b.body.swing.t >= 0.0 and b.body.swing.t < 0.0139:
				gaps.append([b.body.swing.kind, b.body.head_point().distance_to(b.body.swing.contact)]))
	m.finished.connect(func(_w):
		var by := {}
		for g in gaps:
			if not by.has(g[0]): by[g[0]] = []
			by[g[0]].append(g[1])
		for k in by:
			by[k].sort()
			print("niveau ecart tamis-volant %s : médian %.2f m, pire %.2f m (%d)" % [k, by[k][by[k].size() / 2], by[k][-1], by[k].size()]))
	m.finished.connect(func(won):
		print("%s niveau %d : %s, %d points, %.1f coups par échange, max %d, vitesse max %d km/h, raisons %s, fautes adverses %s" % ["double" if doubles else "simple", level, m.score.history, m.stats.echanges, float(m.stats.coups) / m.stats.echanges, m.best_rally, int(m.top_speed * 3.6), m.stats.pourquoi, won])
		get_tree().quit())
	await get_tree().create_timer(2400.0).timeout
	print("BLOQUÉ : score %s échange %d" % [m.score.pts, m.rally])
	get_tree().quit()
