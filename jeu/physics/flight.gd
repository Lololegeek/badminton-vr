class_name Flight
# Aérodynamique d'un volant en plumes : 5 g et une traînée énorme, en v².
# Vitesse limite 6,8 m/s, donc la vitesse est divisée par deux environ tous les 3,3 m.
const G := 9.81
const TERMINAL := 6.8
const K := G / (TERMINAL * TERMINAL)

static func step(p: Vector3, v: Vector3, dt: float) -> Array:
	# Intégration au point milieu : précise même sur un smash.
	var a1 := Vector3(0, -G, 0) - v * v.length() * K
	var vm := v + a1 * dt * 0.5
	var a2 := Vector3(0, -G, 0) - vm * vm.length() * K
	return [p + vm * dt, v + a2 * dt]

# Trajectoire jusqu'au sol, un point tous les dt.
static func path(p: Vector3, v: Vector3, dt := 1.0 / 90.0, limit := 4.0) -> PackedVector3Array:
	var out := PackedVector3Array([p])
	var t := 0.0
	while p.y > 0.0 and t < limit:
		var s := step(p, v, dt)
		p = s[0]
		v = s[1]
		out.append(p)
		t += dt
	return out

# Hauteur au passage du filet (-1 si le volant ne l'atteint pas).
static func net_cross(pts: PackedVector3Array) -> Vector3:
	for i in range(1, pts.size()):
		if signf(pts[i].z) != signf(pts[i - 1].z) and pts[i].z != pts[i - 1].z:
			return pts[i - 1].lerp(pts[i], pts[i - 1].z / (pts[i - 1].z - pts[i].z))
	return Vector3(0, -1, 0)

# Portée au sol dans le plan vertical (rapide, sans vecteurs).
static func reach(h: float, speed: float, elev: float) -> float:
	var x := 0.0
	var y := h
	var vx := speed * cos(elev)
	var vy := speed * sin(elev)
	var dt := 1.0 / 60.0
	for i in 300:
		var s := sqrt(vx * vx + vy * vy)
		var h_ := minf(dt, 0.35 / maxf(s, 1.0))
		var mx := vx - vx * s * K * h_ * 0.5
		var my := vy - (G + vy * s * K) * h_ * 0.5
		var ms := sqrt(mx * mx + my * my)
		x += mx * h_
		y += my * h_
		vx -= mx * ms * K * h_
		vy -= (G + my * ms * K) * h_
		if y <= 0.0:
			return x
	return x
