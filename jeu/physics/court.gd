class_name Court
# Le terrain officiel, en mètres. Filet en z = 0, joueur côté z positif.
const LENGTH := 13.4
const HALF := 6.7
const W_DOUBLE := 3.05
const W_SINGLE := 2.59
const SHORT := 1.98           # ligne de service court
const LONG_D := 5.94          # service long en double
const NET_POST := 1.55
const NET_MID := 1.524
const CORK := 0.013           # un volant qui touche la ligne est bon

static func net_height(x: float) -> float:
	return lerpf(NET_MID, NET_POST, clampf(absf(x) / W_DOUBLE, 0.0, 1.0))

static func half_width(doubles: bool) -> float:
	return W_DOUBLE if doubles else W_SINGLE

# side : +1 côté joueur, -1 côté adverse.
static func inside(p: Vector3, side: int, doubles: bool) -> bool:
	return absf(p.x) <= half_width(doubles) + CORK and p.z * side >= -CORK and p.z * side <= HALF + CORK

# Carré de service : right = carré de droite vu par le receveur.
static func in_service(p: Vector3, side: int, right: bool, doubles: bool) -> bool:
	var far := LONG_D if doubles else HALF
	var x := p.x * side * (1.0 if right else -1.0)
	var z := p.z * side
	return x >= -CORK and x <= half_width(doubles) + CORK and z >= SHORT - CORK and z <= far + CORK
