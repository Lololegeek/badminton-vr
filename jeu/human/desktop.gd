extends Node
# Sans casque : la souris déplace la main, bouger vite = frapper. Clic droit maintenu : regarder autour.
var aim := Vector2(0.25, -0.1)
var yaw := 0.0
var pitch := -0.04
var wrist := 0.0
var last := Vector2.ZERO

func _ready() -> void:
	process_physics_priority = -10

func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			yaw -= e.relative.x * 0.003
			pitch = clampf(pitch - e.relative.y * 0.003, -1.2, 1.2)
		else:
			aim += Vector2(e.relative.x, -e.relative.y) * 0.0016
			aim = aim.clamp(Vector2(-0.8, -0.8), Vector2(0.9, 0.75))
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		Game.pause()

func _physics_process(dt: float) -> void:
	var me := Game.human
	if me.hands.is_empty() or me.main_hand().has_meta("essai"):
		return
	var cam := me.camera
	cam.rotation = Vector3(pitch, yaw, 0)
	var h := me.main_hand()
	var v := (aim - last) / dt
	last = aim
	wrist = lerpf(wrist, clampf(v.length() * 0.22, 0.0, 1.0), 0.35)
	var p := cam.global_transform * Vector3(aim.x * 0.8, aim.y * 0.8, -0.5 - wrist * 0.25)
	h.pose.frame = Transform3D(cam.global_basis * Basis.from_euler(Vector3(0.75 - wrist * 1.4, -aim.x * 0.5, 0)) * Basis(Vector3.FORWARD, -1.35), p)
	h.pose.grab = 1.0
	SynthHand.fill(h.pose, h.side, 1.0, 1.0)
	h.pose.valid = true
	h.scripted = true
	h.set_meta("ecran", true)
