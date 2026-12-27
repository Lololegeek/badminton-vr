class_name Tournament
# Six tours, un adversaire de plus en plus fort. La progression est gardée.
const ROUNDS := ["Premier tour", "Deuxième tour", "Huitième", "Quart de finale", "Demi-finale", "FINALE"]

static func start() -> void:
	var i := clampi(int(Settings.save.tournoi), 0, 5)
	var m := Match.new()
	m.level = i
	m.foe_index = i
	m.set_meta("tournoi", i)
	m.finished.connect(func(won): _done(won, i))
	Game.play(m)
	Game.hall.board.info("%s : %s" % [ROUNDS[i], Roster.LIST[i].nom])

static func _done(won: bool, i: int) -> void:
	if not won:
		return
	if i >= 5:
		Settings.save.tournoi = 0
		Settings.save.titres += 1
		Trophy.show_to(Game.human)
	else:
		Settings.save.tournoi = i + 1
	Settings.store()
