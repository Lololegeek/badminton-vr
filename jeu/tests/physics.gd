extends Node
func _ready() -> void:
	# demi-vitesse, dégagé, smash, amorti
	var p := Vector3(0, 60, 0)
	var v := Vector3(50, 0, 0)
	while v.length() > 25.0:
		var s := Flight.step(p, v, 1.0 / 240.0)
		p = s[0]
		v = s[1]
	print("vitesse divisée par deux en %.2f m" % p.x)
	for t in [["degage", Vector3(0, 2.5, 5.8), Vector3(1, 0, -6), 0.0], ["smash", Vector3(0, 2.7, 4.5), Vector3(1, 0, -4.5), 80.0], ["smash", Vector3(0, 2.5, 4.5), Vector3(1, 0, -4.5), 30.0], ["amorti", Vector3(0, 2.5, 5), Vector3(1, 0, -1.5), 0.0], ["filet", Vector3(0, 1.1, 0.8), Vector3(0.5, 0, -0.8), 0.0], ["lob", Vector3(0, 0.4, 1.5), Vector3(0.5, 0, -5.9), 0.0], ["service_court", Vector3(0.5, 1.05, 2.3), Vector3(-0.6, 0, -2.5), 0.0], ["service_long", Vector3(0.5, 1.05, 2.3), Vector3(-0.6, 0, -6), 0.0]]:
		var w := Solver.shot(t[0], t[1], t[2], t[3])
		var pts := Flight.path(t[1], w, 1.0 / 240.0)
		var top := 0.0
		for q in pts:
			top = maxf(top, q.y)
		print("%-14s %5.1f km/h  tombe à %.2f m de la cible, passe le filet de %.2f m, sommet %.1f m, vol %.2f s" % [t[0], w.length() * 3.6, Vector2(pts[-1].x - t[2].x, pts[-1].z - t[2].z).length(), Solver.clearance(t[1], w), top, pts.size() / 240.0])
	var ok := 0
	var s := Score.new(21, 1, false)
	for i in 40:
		s.award(i % 2)
	ok += int(s.pts == [20, 20] and not s.over)
	for i in 18:
		s.award(i % 2)
	ok += int(s.pts == [29, 29] and not s.over)
	ok += int(s.award(0) == "match" and s.history[0] == [30, 29])
	var d := Score.new(21, 1, true)
	var first := d.server()
	d.award(0)
	ok += int(d.server() == first and not d.right_court())
	d.award(1)
	d.award(0)
	ok += int(d.server() == d.spots[0][0] and d.right_court())
	ok += int(Court.in_service(Vector3(-1, 0, -3), -1, true, false) and not Court.in_service(Vector3(1, 0, -3), -1, true, false))
	print("règles : %d/6" % ok)
	get_tree().quit()
