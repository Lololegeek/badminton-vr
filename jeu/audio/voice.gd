extends Node
# L'arbitre : enchaîne des mots enregistrés (nombres, annonces).
var player: AudioStreamPlayer
var queue: Array[String] = []

func _ready() -> void:
	player = AudioStreamPlayer.new()
	player.volume_db = -7.0
	add_child(player)

func say(words: Array) -> void:
	if Settings.pick.arbitre == 1:
		return
	for w in words:
		queue.append(str(w))

func hush() -> void:
	queue.clear()

func _process(_dt: float) -> void:
	if queue.is_empty() or player.playing:
		return
	var w: String = queue.pop_front()
	var path := "res://audio/voix/%s.ogg" % w
	if ResourceLoader.exists(path):
		player.stream = load(path)
		player.play()
	else:
		push_warning("Voix manquante : " + w)

func score(a: int, b: int) -> void:
	say(["n%d" % a, "partout"] if a == b else ["n%d" % a, "n%d" % b])
