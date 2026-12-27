extends Node3D
# Lance un essai : -- test=physique | match=2 | joueur | exercice=smash | photos
func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.save = {"niveau": 0, "tournoi": 0, "titres": 0, "smash": 0.0, "victoires": 0, "scores": {}}
	seed(int(a.get("graine", "1")))
	Game.start(self)
	await get_tree().process_frame
	if a.has("physique"):
		add_child(preload("res://tests/physics.gd").new())
	elif a.has("photos"):
		var p := preload("res://tests/photos.gd").new()
		p.only = a.get("vue", "")
		add_child(p)
	elif a.has("match") or a.has("double"):
		var p := preload("res://tests/bots.gd").new()
		p.level = int(a.get("match", a.get("double", "0")))
		p.doubles = a.has("double")
		add_child(p)
	else:
		var p := preload("res://tests/player.gd").new()
		p.args = a
		add_child(p)
