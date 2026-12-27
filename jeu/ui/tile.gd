class_name Tile
extends Node3D
# Bouton rectangulaire : on l'enfonce du doigt, ou on le vise et on appuie sur la gâchette.
signal pressed
var size := Vector2(0.3, 0.09)
var face: MeshInstance3D
var mat: StandardMaterial3D
var color := Color("24344f")
var label: Label3D
var value: Label3D
var depth := 0.0
var hot := false
var down := false
var wait := 0.35

static func make(parent: Node3D, pos: Vector3, size_: Vector2, text: String, c := Color("24344f"), val := "") -> Tile:
	var t := Tile.new()
	t.size = size_
	t.color = c
	t.position = pos
	parent.add_child(t)
	t.face = MeshKit.new().box(Vector3(size_.x, size_.y, 0.018), Vector3.ZERO, Color.WHITE, 0.008).node(false)
	t.mat = MeshKit.mat().duplicate()
	t.mat.albedo_color = c
	t.face.material_override = t.mat
	t.add_child(t.face)
	var h := minf(size_.y * 0.42, 0.038)
	t.label = Fonts.label(text, h, Color.WHITE if c.get_luminance() < 0.5 else Color("16181f"), Fonts.TITLE if val == "" else Fonts.TEXT)
	var w := t.label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * t.label.pixel_size
	var room := size_.x * (0.9 if val == "" else 0.45)
	if w > room:
		t.label.pixel_size *= room / w
	t.label.position = Vector3(0, 0, 0.0102)
	t.face.add_child(t.label)
	if val != "":
		t.label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		t.label.position.x = -size_.x / 2 + 0.018
		t.value = Fonts.label(val, h, Color("ffcf5a"), Fonts.TEXT)
		t.value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		t.value.position = Vector3(size_.x / 2 - 0.018, 0, 0.0102)
		t.face.add_child(t.value)
	return t

func _physics_process(dt: float) -> void:
	wait -= dt
	var want := 0.0
	hot = false
	for p in Hand.pokes:
		var l := to_local(p)
		if absf(l.x) < size.x / 2 + 0.006 and absf(l.y) < size.y / 2 + 0.006 and l.z > -0.05 and l.z < 0.06:
			hot = true
			want = maxf(want, clampf((0.026 - l.z) / 0.024, 0.0, 1.0))
	depth = want if want > depth else move_toward(depth, want, dt * 8.0)
	face.position.z = -depth * 0.014
	if depth > 0.7 and not down:
		down = true
		if wait <= 0.0:
			press()
	elif depth < 0.35:
		down = false

func glow(on: bool) -> void:
	mat.albedo_color = color.lightened(0.22) if on or hot else color

func press() -> void:
	wait = 0.35
	Sfx.play("clic", global_position, 0.8)
	for h in Hand.both:
		if h.pose.valid:
			h.tap()
	pressed.emit()
