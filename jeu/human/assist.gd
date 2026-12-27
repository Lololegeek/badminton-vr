class_name Assist
# Aide à la visée : garde ton intention (direction, force, hauteur) et corrige juste ce qu'il faut.
static func guide(from: Vector3, v: Vector3, me: Human, serve: bool) -> Vector3:
	var k := Settings.assist()
	if k <= 0.0:
		return v
	var fwd := -float(me.side)
	# Geste vers l'arrière ou totalement mou : on ne fait pas de miracle.
	if v.z * fwd < 0.3:
		v.z = fwd * maxf(0.6, absf(v.z) * 0.4)
	var pts := Flight.path(from, v, 1.0 / 60.0)
	var land := pts[pts.size() - 1]
	var w := Court.half_width(me.doubles) - 0.3
	var goal := Vector3(clampf(land.x, -w, w), 0, clampf(land.z * fwd, 0.9, 6.15) * fwd)
	if serve:
		var x := (1.0 if me.serve_right else -1.0) * float(me.side) * -1.0
		goal.x = x * clampf(absf(goal.x), 0.35, w)
		goal.z = clampf(goal.z * fwd, 2.35, 5.5 if me.doubles else 6.1) * fwd
	var elev := asin(clampf(v.y / maxf(0.1, v.length()), -1.0, 1.0))
	if not serve:
		var depth := absf(goal.z)
		if elev > 0.25:                       # dégagé ou lob franc : il va au fond
			depth = lerpf(depth, maxf(depth, 5.7), clampf((v.length() - 13.0) / 13.0, 0.0, 1.0))
		if absf(from.z) < 2.2 and v.length() < 13.0:   # toucher au filet : il retombe juste derrière
			depth = minf(depth, 1.3)
		goal.z = depth * fwd
	var ideal: Vector3
	if elev < -0.05 and from.y > 1.7 and v.length() > 14.0:
		goal.z = clampf(absf(goal.z), 2.8, 6.0) * fwd
		ideal = Solver.shot("smash", from, goal, v.length())
	else:
		elev = clampf(elev, 0.05, 1.25)
		ideal = Solver.by_angle(from, goal, elev)
		for i in 12:
			if Solver.clearance(from, ideal) > 0.1:
				break
			elev = minf(elev + 0.09, 1.4)
			ideal = Solver.by_angle(from, goal, elev)
	var out := v.lerp(ideal, k)
	return ideal if k > 0.6 and Solver.clearance(from, out) < 0.04 else out
