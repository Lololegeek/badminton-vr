class_name Match
extends Node3D
# Un match complet, simple ou double, avec les vraies règles.
signal decided(team: int, why: String)
signal finished(won: bool)
const WHY := {"dedans": "Bon !", "dehors": "Dehors", "filet": "Dans le filet", "double": "Deux touches", "haut": "Service trop haut (1,15 m)"}
var level := 0
var doubles := false
var foe_index := -1
var auto := false              # tests : le joueur est remplacé par un bot
var score: Score
var ref := Referee.new()
var bots: Array[Bot] = []
var teams := [[], []]
var taker: Object
var live := false
var rally := 0
var best_rally := 0
var top_speed := 0.0
var over := false
var stats := {"echanges": 0, "coups": 0, "pourquoi": {}}

func _ready() -> void:
	var me := Game.human
	var foe: Dictionary = Roster.LIST[foe_index if foe_index >= 0 else level]
	var skill: Dictionary = Roster.SKILL[level]
	ref.doubles = doubles
	score = Score.new(Settings.points(), Settings.sets_to_win(), doubles)
	score.serving = randi() % 2
	me.doubles = doubles
	me.playing = true
	Game.shuttle.pace = Settings.pace()
	teams[0].append(_bot(Roster.LIST[2], Roster.SKILL[clampi(level, 0, 5)], 0, 0) if auto else me)
	teams[1].append(_bot(foe, skill, 1, 0))
	if doubles:
		teams[0].append(_bot(Roster.LIST[(level + 3) % 6], Roster.SKILL[clampi(level + 1, 0, 5)], 0, 1))
		teams[1].append(_bot(Roster.LIST[(level + 1) % 6], skill, 1, 1))
	Game.hall.umpire.visible = not doubles
	Game.shuttle.landed.connect(_on_landed)
	Game.hall.board.show_names("TOI" if not doubles else "TOI + " + teams[0][1].look.court, foe.court if not doubles else foe.court + " / " + teams[1][1].look.court)
	Game.hall.board.show_score(score)
	Game.hall.board.info("%s, %s" % [foe.pays, skill.nom])
	_run()

func _exit_tree() -> void:
	Game.hall.umpire.visible = true
	Game.human.playing = false
	Voice.hush()

func _bot(look: Dictionary, skill: Dictionary, team: int, i: int) -> Bot:
	var b := Bot.make(self, look, skill, team, i)
	b.doubles = doubles
	b.mine = func(x): return taker == x
	b.rival = func(x): return _nearest_foe(x)
	bots.append(b)
	return b

func _nearest_foe(b: Bot) -> Vector3:
	var t: Array = teams[1 - b.team]
	if t.size() == 1:
		return t[0].feet()
	# En double, on vise le moins bien placé : ici, celui du côté le plus ouvert.
	return (t[0].feet() + t[1].feet()) / 2.0

func wait(s: float) -> void:
	while s > 0.0:
		await get_tree().physics_frame
		if not get_tree().paused:
			s -= get_physics_process_delta_time()

# --- Déroulé ---
func _run() -> void:
	Game.hall.board.say("%s" % (score.to if score.sets_needed == 1 else "2 sets gagnants"), "points pour gagner" if score.sets_needed == 1 else "en %d points" % score.to, 1.6)
	Voice.say(["debut"])
	await wait(2.4)
	while not score.over:
		await _rally()
	_end()

func _rally() -> void:
	var right := score.right_court()
	var t := score.serving
	ref.begin(right)
	rally = 0
	taker = null
	_place(right)
	await wait(1.1)
	var server: Object = teams[t][score.server()]
	var point := score.about_to_win(t)
	if point == "" and score.about_to_win(1 - t) != "":
		point = score.about_to_win(1 - t)
	if point != "" and (score.pts[0] + score.pts[1]) > 0:
		Voice.say(["volant_" + point])
	live = true
	Game.human.can_hit = true
	if server == Game.human:
		Game.human.take_shuttle(right)
		Game.hall.board.say("À toi de servir", "Frappe le volant dans ta main, vers le carré %s" % ("de gauche" if right else "de droite"), 2.2)
	else:
		if not auto and score.serving == 1:
			Game.hall.board.info("Service %s" % server.look.court)
		server.serve(right, false)
	var r: Array = await decided
	live = false
	_after(r[0], r[1])
	await wait(2.3)
	if not score.over:
		Game.shuttle.rest()

func _spot(side: int, right: bool, server: bool) -> Vector3:
	var x := float(side) * (1.0 if right else -1.0)
	return Vector3(x * (0.55 if server else 1.05), 0, side * (2.35 if server else (3.1 if doubles else 3.5)))

func _place(right: bool) -> void:
	for t in 2:
		var side := 1 if t == 0 else -1
		var is_server := t == score.serving
		var lead: int = score.server() if is_server else score.receiver()
		for i in teams[t].size():
			var p := _spot(side, right, is_server) if i == lead else Vector3(-signf(_spot(side, right, is_server).x) * 0.9, 0, side * 4.6)
			_send(teams[t][i], p)

func _send(who: Object, p: Vector3) -> void:
	if who == Game.human:
		Game.human.mover.home = p
		if Settings.pick.depl != 2:
			Game.human.mover.go(p)
	else:
		who.frozen = false
		who.plan = {}
		who.leaving = false
		who.serving = false
		who.home = p
		who.target = p

# --- Pendant l'échange ---
func on_hit(who: Object, v: Vector3) -> void:
	if not live:
		return
	var team: int = who.team
	if who == Game.human and rally == 0 and Settings.pick.aide == 3 and Game.shuttle.pos.y > 1.15:
		_decide(1, "haut")
		return
	if ref.on_hit(team) != -1:
		_decide(1 - team, "double")
		return
	rally += 1
	top_speed = maxf(top_speed, v.length())
	var kmh := v.length() * 3.6
	if kmh > 110.0:
		Game.hall.board.info("%s : %d km/h" % ["Ton smash" if who == Game.human else who.look.court, int(kmh)])
	if who == Game.human and kmh > Settings.save.smash:
		Settings.save.smash = kmh
	Game.hall.crowd.tension(rally)
	_homes(team)
	taker = _assign(1 - team)
	Game.human.on_struck(team)
	for b in bots:
		b.on_struck(team)

# Après la frappe, chacun se replace.
func _homes(team: int) -> void:
	for t in 2:
		var side := 1 if t == 0 else -1
		for i in teams[t].size():
			var p := Vector3(0, 0, side * 3.7)
			if doubles:
				p = Vector3((1.0 if i == 0 else -1.0) * side * 1.35, 0, side * 3.6)
			elif t == team:
				p.x = clampf(Game.shuttle.pos.x * 0.18, -0.4, 0.4)
			if teams[t][i] == Game.human:
				Game.human.mover.home = p
			else:
				teams[t][i].home = p

func _assign(team: int) -> Object:
	var t: Array = teams[team]
	if t.size() == 1:
		return t[0]
	var side := 1 if team == 0 else -1
	if rally == 1:
		return t[score.receiver()]      # au service, seul le receveur a le droit de jouer
	var best: Object = null
	var cost := 1e9
	for p in t:
		var plan := Intercept.plan(Game.shuttle.pos, Game.shuttle.vel, p.feet(), side, 4.5, 0.1)
		var c: float = 9.0 if plan.is_empty() else Vector2(plan.spot.x - p.feet().x, plan.spot.z - p.feet().z).length() + plan.late * 6.0
		if p == Game.human:
			c -= 0.35
		if c < cost:
			cost = c
			best = p
	return best

func is_for(who: Object) -> bool:
	return taker == who

func judge_in(p: Vector3, side: int) -> bool:
	return Court.in_service(p, side, ref.serve_right, doubles) if ref.serve else Court.inside(p, side, doubles)

func judge_margin(p: Vector3, side: int) -> float:
	var w := Court.half_width(doubles)
	var far := Court.LONG_D if doubles and ref.serve else Court.HALF
	var m := maxf(absf(p.x) - w, absf(p.z) - far)
	if ref.serve:
		m = maxf(m, Court.SHORT - p.z * side)
		m = maxf(m, -p.x * side * (1.0 if ref.serve_right else -1.0))
	return m

func _on_landed(p: Vector3) -> void:
	if not live:
		return
	var r := ref.on_land(p)
	if r.is_empty():
		# Volant lâché avant le service : on recommence.
		Game.human.take_shuttle(ref.serve_right)
		return
	_decide(r.team, r.why)

func _decide(team: int, why: String) -> void:
	if live:
		live = false
		decided.emit(team, why)

func _after(team: int, why: String) -> void:
	stats.echanges += 1
	stats.coups += rally
	stats.pourquoi[why] = int(stats.pourquoi.get(why, 0)) + 1
	best_rally = maxi(best_rally, rally)
	var was := score.serving
	var before: Array = score.pts.duplicate()
	var what := score.award(team)
	Game.human.holding = false
	for b in bots:
		b.plan = {}
		b.frozen = true
		b.target = b.feet()
		b.cheer(b.team == team)
	var fine := clampf(rally / 14.0, 0.0, 0.7) + (0.35 if team == 0 and not auto else 0.12)
	Game.hall.crowd.react(1.0 if what != "point" else fine)
	Game.hall.crowd.tension(0)
	if why == "dehors" and rally > 5:
		Game.hall.crowd.gasp()
	if why in ["dehors", "haut", "double"]:
		Voice.say([{"dehors": "dehors", "haut": "faute", "double": "faute"}[why]])
	Game.hall.board.show_score(score)
	if what == "point":
		if was != team:
			Voice.say(["changement"])
		Voice.score(score.pts[team], score.pts[1 - team])
		Game.hall.board.say("%d - %d" % [score.pts[0], score.pts[1]], WHY[why] + (", échange de %d coups !" % rally if rally >= 10 else ""))
	else:
		before[team] += 1
		Voice.say(["jeu"])
		Game.hall.board.say("%d - %d" % before, "Set pour %s" % ("toi !" if team == 0 else teams[1][0].look.court), 2.6)

func _end() -> void:
	over = true
	var won: bool = score.sets[0] >= score.sets_needed
	Voice.say(["match_gagne" if won else "match_perdu"])
	Game.hall.crowd.react(1.0)
	if won:
		Confetti.rain(self, Vector3(0, 7, 2))
		Settings.save.victoires += 1
	Settings.store()
	Game.hall.board.say("GAGNÉ !" if won else "PERDU", "%s   Plus long échange : %d coups   Vitesse max : %d km/h" % ["  ".join(score.history.map(func(s): return "%d-%d" % s)), best_rally, int(top_speed * 3.6)], 6.0)
	await wait(5.0)
	finished.emit(won)
	if not auto and is_inside_tree() and Game.mode == self:
		Game.menu.result(won, self)
