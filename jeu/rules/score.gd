class_name Score
extends RefCounted
# Comptage officiel : un point à chaque échange, deux points d'écart, plafond, service selon la parité.
signal game_won(team: int)
var to := 21
var cap := 30
var sets_needed := 1
var doubles := false
var pts := [0, 0]
var sets := [0, 0]
var history := []
var serving := 0               # équipe au service : 0 joueur, 1 adversaire
var spots := [[0, 1], [0, 1]]  # double : [joueur dans le carré droit, dans le carré gauche]
var over := false

func _init(points: int, sets_: int, doubles_: bool) -> void:
	to = points
	cap = {7: 11, 11: 15, 15: 21, 21: 30}.get(points, points + 6)
	sets_needed = sets_
	doubles = doubles_

func right_court() -> bool:
	return pts[serving] % 2 == 0

func server() -> int:
	return spots[serving][0 if right_court() else 1] if doubles else 0

func receiver() -> int:
	return spots[1 - serving][0 if right_court() else 1] if doubles else 0

# Renvoie "point", "jeu" ou "match".
func award(team: int) -> String:
	pts[team] += 1
	if doubles and team == serving:
		spots[team].reverse()      # l'équipe au service qui marque change de carré
	serving = team
	if (pts[team] >= to and pts[team] - pts[1 - team] >= 2) or pts[team] >= cap:
		sets[team] += 1
		history.append(pts.duplicate())
		if sets[team] >= sets_needed:
			over = true
			return "match"
		pts = [0, 0]
		spots = [[0, 1], [0, 1]]
		return "jeu"
	return "point"

func about_to_win(team: int) -> String:
	var p: int = pts[team] + 1
	if (p >= to and p - pts[1 - team] >= 2) or p >= cap:
		return "match" if sets[team] + 1 >= sets_needed else "jeu"
	return ""
