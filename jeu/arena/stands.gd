extends Node3D
# Gradins, panneaux de pub (marques inventées) et bancs des joueurs.
const ADS := [["VOLTIGE", "d3222f"], ["Café Plume", "f2b632"], ["NORDIK SPORT", "1f4fa8"], ["Zéphyr", "1f9c9a"], ["LIFTO", "7a2f8f"], ["Bouchon & Cie", "e2572b"]]
func _ready() -> void:
	var m := MeshKit.new()
	var dark := Color("222a3a")
	for s in [-1, 1]:
		for r in 6:
			m.box(Vector3(0.95, 0.5 + r * 0.45, 26), Vector3(s * (8.6 + r * 0.95), (0.5 + r * 0.45) / 2, 0), dark.lightened(0.03 * (r % 2)), 0.02)
			m.box(Vector3(26, 0.5 + r * 0.45, 0.95), Vector3(0, (0.5 + r * 0.45) / 2, s * (12.6 + r * 0.95)), dark.lightened(0.03 * (r % 2)), 0.02)
		m.box(Vector3(0.3, 14, 48), Vector3(s * 16.5, 7, 0), Color("10141d"), 0.02)
		m.box(Vector3(34, 14, 0.3), Vector3(0, 7, s * 20.5), Color("10141d"), 0.02)
		m.box(Vector3(1.6, 0.06, 0.4), Vector3(4.9, 0.44, s * 3.2), Color("d8dce4"), 0.02)
		for x in [-0.65, 0.65]:
			m.box(Vector3(0.05, 0.42, 0.35), Vector3(4.9 + x, 0.21, s * 3.2), Color("3a4152"), 0.01)
	var k := 0
	for s in [-1, 1]:
		for i in 6:
			_ad(m, Vector3(s * 7.6, 0.45, -8.75 + i * 3.5), Vector3(0, -s * 90, 0), ADS[(k + i) % 6])
		for i in 4:
			_ad(m, Vector3(-5.25 + i * 3.5, 0.45, s * 11.4), Vector3(0, 0 if s < 0 else 180, 0), ADS[(k + i + 3) % 6])
		k += 2
	add_child(m.node(false))

func _ad(m: MeshKit, p: Vector3, deg: Vector3, ad: Array) -> void:
	var c := Color(ad[1])
	m.box(Vector3(3.4, 0.9, 0.08), p, c, 0.015, deg)
	var l := Fonts.label(ad[0], 0.4, Color.WHITE if c.get_luminance() < 0.45 else Color("16181f"), Fonts.TITLE)
	l.transform = MeshKit.at(p, deg) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.046))
	add_child(l)
