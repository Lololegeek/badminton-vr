extends Node
# Chef d'orchestre : la salle, le joueur, et le mode en cours.
var root: Node3D
var hall: Hall
var human: Human
var shuttle: Shuttle
var mode: Node
var menu: Menu

func start(r: Node3D) -> void:
	root = r
	hall = Hall.new()
	root.add_child(hall)
	shuttle = Shuttle.new()
	root.add_child(shuttle)
	human = Human.new()
	root.add_child(human)
	menu = Menu.new()
	root.add_child(menu)
	home()

func clear_mode() -> void:
	if mode:
		mode.queue_free()
		mode = null
	shuttle.rest()
	human.stop_play()

func home() -> void:
	clear_mode()
	human.place(Vector3(0, 0, 4.2))
	hall.board.idle()
	menu.open("accueil")

func play(m: Node) -> void:
	clear_mode()
	menu.close()
	mode = m
	root.add_child(m)

func quick_match(level: int, doubles: bool) -> void:
	var m := Match.new()
	m.level = level
	m.doubles = doubles
	play(m)

func pause() -> void:
	if mode and not menu.visible:
		menu.open("pause")
