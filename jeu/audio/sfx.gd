extends Node
# Bruitages 3D (frappes, pas) et sons d'ambiance.
var pool: Array[AudioStreamPlayer3D] = []
var wide: Array[AudioStreamPlayer] = []
var cache := {}
var next := 0
var next_w := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 24:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 6.0
		p.max_distance = 45.0
		p.attenuation_filter_cutoff_hz = 20500
		add_child(p)
		pool.append(p)
	for i in 4:
		var w := AudioStreamPlayer.new()
		add_child(w)
		wide.append(w)

func stream(name_: String) -> AudioStream:
	if not cache.has(name_):
		var path := "res://audio/sons/%s.ogg" % name_
		cache[name_] = load(path) if ResourceLoader.exists(path) else null
		if cache[name_] == null:
			push_warning("Son manquant : " + name_)
	return cache[name_]

func play(name_: String, pos: Vector3, volume := 1.0, pitch := 1.0) -> void:
	var s := stream(name_)
	if s == null:
		return
	var p := pool[next]
	next = (next + 1) % pool.size()
	p.stream = s
	p.global_position = pos
	p.volume_db = linear_to_db(clampf(volume, 0.01, 1.6))
	p.pitch_scale = pitch
	p.play()

func flat(name_: String, volume := 1.0) -> void:
	var w := wide[next_w]
	next_w = (next_w + 1) % wide.size()
	w.stream = stream(name_)
	w.volume_db = linear_to_db(clampf(volume, 0.01, 1.5)) - 4.0
	w.play()
