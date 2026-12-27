extends Node3D
# Point d'entrée : casque si présent, sinon mode écran.

func _ready() -> void:
	var xr := XRServer.find_interface("OpenXR")
	if xr and xr.is_initialized():
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		xr.connect("session_begun", _on_session_begun)
		xr.connect("pose_recentered", func(): Game.human.recenter())
	Game.start(self)

func _on_session_begun() -> void:
	var xr := XRServer.find_interface("OpenXR")
	var rate: float = xr.call("get_display_refresh_rate")
	Engine.physics_ticks_per_second = int(rate) if rate > 0.0 else 72
