class_name Menu
extends Node3D
# Panneau flottant devant le joueur.
var page := ""
var tiles: Array[Tile] = []
var content: Node3D
var beam: Node3D
var _held := false

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	beam = MeshKit.new().sphere(0.008, Vector3.ZERO, Color("ffcf5a"), Vector3.ONE, 8).node(false)
	beam.top_level = true
	add_child(beam)

func close() -> void:
	page = ""
	get_tree().paused = false
	visible = false
	beam.visible = false
	Game.human.racket.set_meta("cache", false)
	if content:
		content.queue_free()
		content = null
	tiles.clear()

func open(p: String) -> void:
	close()
	page = p
	visible = true
	get_tree().paused = Game.mode != null and p in ["pause", "reglages"]
	var me := Game.human
	var f := -me.camera.global_basis.z
	f.y = 0.0
	f = f.normalized() if f.length() > 0.1 else Vector3.FORWARD
	global_position = me.feet() + f * 0.62 + Vector3.UP * clampf(me.eye().y - 0.3, 0.75, 1.5)
	global_basis = Basis.looking_at(-f, Vector3.UP).rotated(f.cross(Vector3.UP).normalized(), 0.0)
	global_basis = Basis(Vector3.UP.cross(-f).normalized(), Vector3.UP, -f)
	rotate_object_local(Vector3.RIGHT, -0.18)
	content = Node3D.new()
	add_child(content)
	Pages.build(self, p)

func result(won: bool, m: Match) -> void:
	set_meta("gagne", won)
	set_meta("match", {"level": m.level, "doubles": m.doubles, "tournoi": m.has_meta("tournoi")})
	open("fin")

func frame(w: float, h: float, title: String, sub := "") -> void:
	content.add_child(MeshKit.new().box(Vector3(w, h, 0.02), Vector3(0, 0, -0.03), Color("0d1420"), 0.02).box(Vector3(w, 0.012, 0.004), Vector3(0, h / 2 - 0.115, -0.018), Color("d3222f"), 0.001).node(false))
	var t := Fonts.label(title, 0.052, Color.WHITE, Fonts.TITLE)
	t.position = Vector3(0, h / 2 - 0.05, -0.017)
	content.add_child(t)
	if sub != "":
		var s := Fonts.label(sub, 0.022, Color("9fd8ff"), Fonts.TEXT)
		s.position = Vector3(0, h / 2 - 0.093, -0.017)
		content.add_child(s)

func tile(p: Vector2, s: Vector2, text: String, go: Callable, c := Color("24344f"), val := "") -> Tile:
	var t := Tile.make(content, Vector3(p.x, p.y, 0), s, text, c, val)
	t.pressed.connect(go)
	tiles.append(t)
	return t

func _physics_process(_dt: float) -> void:
	if not visible:
		return
	var aimed: Tile = null
	beam.visible = false
	var click := false
	for h in Hand.both:
		if h.pose.valid and not h.pose.bare and not h.has_meta("ecran"):
			var hit := _ray(h.frame.origin, -h.frame.basis.z)
			if hit:
				aimed = hit
			click = click or (h.grip_node and h.grip_node.get_float("trigger") > 0.6)
	if Game.human.flat and DisplayServer.get_name() != "headless":
		var cam := Game.human.camera
		var m := get_viewport().get_mouse_position()
		aimed = _ray(cam.project_ray_origin(m), cam.project_ray_normal(m))
		click = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	for t in tiles:
		t.glow(t == aimed)
	if click and not _held and aimed and aimed.wait <= 0.0:
		aimed.press()
	_held = click

func _ray(o: Vector3, d: Vector3) -> Tile:
	var lo := content.to_local(o)
	var ld := content.global_basis.inverse() * d
	if absf(ld.z) < 0.01 or -lo.z / ld.z < 0.0:
		return null
	var p := lo + ld * (-lo.z / ld.z)
	if absf(p.x) < 0.6 and absf(p.y) < 0.5:
		beam.visible = true
		beam.global_position = content.to_global(p + Vector3(0, 0, 0.014))
	for t in tiles:
		if absf(p.x - t.position.x) < t.size.x / 2 and absf(p.y - t.position.y) < t.size.y / 2:
			return t
	return null
