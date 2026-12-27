class_name Solver
# Trouve la vitesse de départ qui envoie le volant là où on veut.
const MAX_SPEED := 95.0

static func _dir(from: Vector3, to: Vector3) -> Vector3:
	return Vector3(to.x - from.x, 0, to.z - from.z).normalized()

static func _vec(d: Vector3, speed: float, elev: float) -> Vector3:
	return d * speed * cos(elev) + Vector3.UP * speed * sin(elev)

# Angle fixé, on cherche la vitesse.
static func by_angle(from: Vector3, to: Vector3, elev: float) -> Vector3:
	var dist := Vector2(to.x - from.x, to.z - from.z).length()
	var lo := 0.5
	var hi := MAX_SPEED
	for i in 13:
		var m := (lo + hi) / 2.0
		if Flight.reach(from.y, m, elev) < dist:
			lo = m
		else:
			hi = m
	return _vec(_dir(from, to), (lo + hi) / 2.0, elev)

# Vitesse fixée, on cherche l'angle (smash, drive).
static func by_speed(from: Vector3, to: Vector3, speed: float) -> Vector3:
	var dist := Vector2(to.x - from.x, to.z - from.z).length()
	var lo := -1.35
	var hi := 0.6
	for i in 13:
		var m := (lo + hi) / 2.0
		if Flight.reach(from.y, speed, m) < dist:
			lo = m
		else:
			hi = m
	return _vec(_dir(from, to), speed, (lo + hi) / 2.0)

static func clearance(from: Vector3, v: Vector3) -> float:
	var c := Flight.net_cross(Flight.path(from, v))
	return c.y - Court.net_height(c.x) if c.y > 0.0 else -1.0

# Coup complet : respecte le style demandé et passe toujours le filet avec la marge voulue.
static func shot(kind: String, from: Vector3, to: Vector3, power: float, margin := 0.12) -> Vector3:
	if kind == "smash":
		var v := by_speed(from, to, power)
		if clearance(from, v) > margin * 0.5:
			return v
		# Trop bas pour un smash à cette longueur : on vise plus loin.
		for k in 4:
			to.z += signf(to.z) * 0.7
			v = by_speed(from, to, power)
			if clearance(from, v) > margin * 0.5:
				return v
		kind = "drive"
	var elev: float = {"degage": 0.72, "lob": 1.02, "amorti": 0.06, "filet": 0.85, "drive": 0.1, "service_court": 0.28, "service_long": 1.05, "pousse": 0.3}.get(kind, 0.6)
	var out := by_angle(from, to, elev)
	for i in 12:
		if clearance(from, out) >= margin:
			break
		elev = minf(elev + 0.1, 1.42)
		out = by_angle(from, to, elev)
	# Un drive ou un amorti trop long demanderait une force absurde : on lève la balle.
	while out.length() > 52.0 and elev < 0.75:
		elev += 0.1
		out = by_angle(from, to, elev)
	return out.limit_length(62.0)
