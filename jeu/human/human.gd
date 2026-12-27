class_name Human
extends XROrigin3D
# Toi : casque, mains, raquette, et le déplacement qui t'amène au bon endroit.
signal hit(v: Vector3, info: Dictionary)
const EYE := 1.66
var team := 0
var index := 0
var camera: XRCamera3D
var hands: Array[Hand] = []
var racket: Racket
var grip: RacketGrip
var mover: Mover
var flat := true
var playing := false
var can_hit := true
var holding := false           # volant dans la main libre, prêt à servir
var serve_right := true
var doubles := false
var side := 1
var vignette: Vignette
var _calibrated := 0.0
var _menu := 0.0
var _turned := false

func _ready() -> void:
	flat = not get_viewport().use_xr
	process_mode = Node.PROCESS_MODE_ALWAYS
	camera = XRCamera3D.new()
	camera.near = 0.05
	camera.far = 90.0
	add_child(camera)
	camera.current = true
	for i in 2:
		var h := Hand.new(i)
		hands.append(h)
		add_child(h)
	racket = Racket.new()
	racket.top_level = true
	add_child(racket)
	grip = RacketGrip.new(self)
	mover = Mover.new(self)
	vignette = Vignette.new()
	camera.add_child(vignette)
	if flat:
		camera.position.y = EYE
		add_child(preload("res://human/desktop.gd").new())

func eye() -> Vector3:
	return camera.global_position

func feet() -> Vector3:
	return Vector3(camera.global_position.x, 0, camera.global_position.z)

func main_hand() -> Hand:
	return hands[Settings.hand()]

func free_hand() -> Hand:
	return hands[1 - Settings.hand()]

# Amène le joueur (sa tête, pas le centre de sa pièce) à un endroit du terrain.
func place(p: Vector3) -> void:
	var d := p - feet()
	global_position += Vector3(d.x, 0, d.z)
	mover.stop()

func recenter() -> void:
	if flat:
		return
	var yaw := camera.global_rotation.y
	var keep := feet()
	global_rotation.y -= yaw
	place(keep)

func stop_play() -> void:
	playing = false
	holding = false
	mover.stop()

func warp(p: Vector3) -> void:
	place(p)

func take_shuttle(right: bool) -> void:
	holding = true
	Game.shuttle.last_hitter = null
	serve_right = right

func on_struck(by_team: int) -> void:
	mover.on_struck(by_team)

func _physics_process(dt: float) -> void:
	Hand.refresh_pokes()
	if not flat and _calibrated < 1.2:
		_calibrated += dt
		if _calibrated >= 1.2:
			recenter()
	if not get_tree().paused:
		mover.advance(dt)
	if holding:
		var h := free_hand()
		var p := h.pinch_point() + Vector3(0, -0.01, 0) if h.pose.valid else eye() + global_basis * Vector3(-0.12, -0.55, -0.5)
		Game.shuttle.hold_at(p, Vector3(0, -0.85, -0.5).normalized())
	grip.advance(dt)
	_buttons(dt)

func _buttons(dt: float) -> void:
	var down := hands.any(func(h): return h.grip_node and (h.grip_node.is_button_pressed("menu_button") or h.grip_node.is_button_pressed("by_button")))
	# Mains nues : poing libre levé au-dessus de la tête pendant une seconde.
	var h := free_hand()
	if h.pose.valid and h.pose.bare and h.pose.grab > 0.8 and h.frame.origin.y > eye().y + 0.12:
		down = true
	_menu = _menu + dt if down else 0.0
	if _menu > (0.05 if not h.pose.bare else 0.9):
		_menu = -99.0
		Game.pause()
	var s := main_hand().grip_node.get_vector2("primary").x if main_hand().grip_node else 0.0
	if absf(s) < 0.4:
		_turned = false
	elif absf(s) > 0.75 and not _turned:
		_turned = true
		var keep := feet()
		global_rotation.y -= signf(s) * PI / 6
		place(keep)
