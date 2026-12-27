class_name Referee
extends RefCounted
# Décide qui gagne l'échange.
var doubles := false
var serve := true
var serve_right := true
var last_team := -1

func begin(right: bool) -> void:
	serve = true
	serve_right = right
	last_team = -1

# Une équipe vient de frapper. Renvoie l'équipe fautive ou -1.
func on_hit(team: int) -> int:
	if last_team == team:
		return team               # deux touches du même côté
	if last_team != -1:
		serve = false
	last_team = team
	return -1

# Le volant est au sol. Renvoie {team, why}.
func on_land(p: Vector3) -> Dictionary:
	var hitter := last_team
	if hitter == -1:
		return {}
	var target := 1 if hitter == 1 else -1        # côté où il devait tomber
	var good := Court.in_service(p, target, serve_right, doubles) if serve else Court.inside(p, target, doubles)
	if good:
		return {"team": hitter, "why": "dedans"}
	if p.z * target < 0.0:
		return {"team": 1 - hitter, "why": "filet"}
	return {"team": 1 - hitter, "why": "dehors"}
