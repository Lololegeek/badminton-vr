class_name Board
extends Node3D
# Tableau géant au fond de la salle, et rappel du score au-dessus du filet après chaque point.
var names: Array[Label3D] = []
var pts: Array[Label3D] = []
var sets: Array[Label3D] = []
var dots: Array[MeshInstance3D] = []
var line: Label3D
var toast: Label3D
var sub: Label3D

func _ready() -> void:
	var m := MeshKit.new()
	m.box(Vector3(7.4, 2.7, 0.2), Vector3(0, 6.2, -14.2), Color("0b0f17"), 0.05)
	m.box(Vector3(7.0, 0.92, 0.04), Vector3(0, 6.75, -14.08), Color("16233a"), 0.02)
	m.box(Vector3(7.0, 0.92, 0.04), Vector3(0, 5.73, -14.08), Color("3a1a1d"), 0.02)
	for x in [-2.6, 2.6]:
		m.box(Vector3(0.12, 5, 0.12), Vector3(x, 9.9, -14.2), Color("20242e"), 0.02)
	add_child(m.node(false))
	for i in 2:
		var y := 6.75 - i * 1.02
		names.append(_text("", 0.5, Vector3(-3.1, y, -14.04), HORIZONTAL_ALIGNMENT_LEFT))
		sets.append(_text("", 0.44, Vector3(1.75, y, -14.04), HORIZONTAL_ALIGNMENT_CENTER, Color("ffcf5a")))
		pts.append(_text("", 0.78, Vector3(2.75, y, -14.04), HORIZONTAL_ALIGNMENT_CENTER))
		var d := MeshKit.new().sphere(0.09, Vector3(-3.32, y, -14.02), Color.WHITE, Vector3(1, 1, 0.3)).node(false)
		d.visible = false
		dots.append(d)
		add_child(d)
	line = _text("", 0.3, Vector3(0, 5.04, -14.04), HORIZONTAL_ALIGNMENT_CENTER, Color("9fd8ff"))
	toast = _text("", 0.42, Vector3(0, 2.75, -1.2), HORIZONTAL_ALIGNMENT_CENTER)
	toast.outline_size = 12
	toast.outline_modulate = Color("0b0f17")
	toast.no_depth_test = true
	sub = _text("", 0.17, Vector3(0, 2.42, -1.2), HORIZONTAL_ALIGNMENT_CENTER, Color("ffe9a8"))
	sub.outline_size = 12
	sub.outline_modulate = Color("0b0f17")
	sub.no_depth_test = true

func _text(s: String, size: float, p: Vector3, align: int, c := Color.WHITE) -> Label3D:
	var l := Fonts.label(s, size, c, Fonts.TITLE)
	l.position = p
	l.horizontal_alignment = align
	add_child(l)
	return l

func idle() -> void:
	show_names("PLEIN", "VOLANT")
	for l in pts + sets:
		l.text = ""
	for d in dots:
		d.visible = false
	line.text = "Record de smash : %d km/h" % int(Settings.save.smash) if Settings.save.smash > 0 else "Bienvenue sur le court"

func show_names(a: String, b: String) -> void:
	names[0].text = a
	names[1].text = b

func show_score(s: Score) -> void:
	for i in 2:
		pts[i].text = str(s.pts[i])
		sets[i].text = str(s.sets[i]) if s.sets_needed > 1 else ""
		dots[i].visible = s.serving == i

func info(s: String) -> void:
	line.text = s

func say(big: String, small := "", seconds := 1.8) -> void:
	toast.text = big
	sub.text = small
	for l in [toast, sub]:
		l.modulate.a = 1.0
		l.outline_modulate.a = 1.0
	toast.scale = Vector3.ONE * 0.5
	var tw := create_tween()
	tw.tween_property(toast, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(seconds)
	tw.tween_callback(func():
		if toast.text == big:
			toast.text = ""
			sub.text = "")
