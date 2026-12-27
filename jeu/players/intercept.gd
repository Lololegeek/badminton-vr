class_name Intercept
# Où et quand prendre le volant ? Sert aux bots et au déplacement automatique du joueur.

# Distance entre les pieds et le volant selon le type de coup, repère du joueur (x vers la droite, z vers le filet).
const STANCE := {"haut": Vector2(0.3, 0.22), "droit": Vector2(0.78, 0.42), "revers": Vector2(-0.68, 0.48)}

static func style(y: float, dx: float) -> String:
	if y > 1.75:
		return "haut"
	return "droit" if dx > -0.12 else "revers"

# feet : position actuelle ; side : +1 / -1 ; vite : vitesse de course. Renvoie {} si le volant est injouable.
static func plan(p: Vector3, v: Vector3, feet: Vector3, side: int, vite: float, delay: float, top := 2.62, patient := false) -> Dictionary:
	var dt := 1.0 / 60.0
	var pts := Flight.path(p, v, dt)
	var best := {}
	var score := -99.0
	var rescue := {}
	var gap := 99.0
	for i in range(3, pts.size(), 2):
		var q := pts[i]
		if q.z * side < 0.12 or q.y > top or q.y < 0.18:
			continue
		var t := i * dt
		var dx := (q.x - feet.x) * side
		for st in (["haut"] if q.y > 1.75 else ["droit", "revers"]):
			var o: Vector2 = STANCE[st]
			var spot := Vector3(q.x - o.x * side, 0, q.z + o.y * side)
			spot.z = maxf(spot.z * side, 0.55) * side
			var d := Vector2(spot.x - feet.x, spot.z - feet.z).length()
			var need := delay + _run_time(d, vite)
			var spare := t - need
			if spare < 0.0:
				if -spare < gap:
					gap = -spare
					rescue = {"t": t, "point": q, "spot": spot, "style": st, "late": -spare}
				continue
			# On aime frapper haut et tôt ; en revers seulement si nécessaire.
			var s := q.y * 1.0 - t * (0.15 if patient else 0.75) - (0.5 if st == "revers" else 0.0) - d * 0.12
			if q.y > 2.1 and q.y < 2.5:
				s += 0.35
			if q.y < 0.7:
				s -= 0.6
			if s > score:
				score = s
				best = {"t": t, "point": q, "spot": spot, "style": st, "late": 0.0}
	return best if not best.is_empty() else rescue

static func _run_time(d: float, vite: float) -> float:
	var acc := vite * 4.2
	var ramp := vite / acc
	var d_ramp := vite * ramp
	return 2.0 * sqrt(d / acc) if d < d_ramp else ramp * 2.0 + (d - d_ramp) / vite
