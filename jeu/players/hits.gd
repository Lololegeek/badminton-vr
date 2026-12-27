class_name Hits
# Le son d'une frappe dépend de sa force et de son centrage.
static func sound(p: Vector3, speed: float, off: float) -> void:
	if off > 0.93:
		Sfx.play("cadre", p, 0.9, randf_range(0.95, 1.08))
		return
	var k := clampf(speed / 45.0, 0.0, 1.0)
	if k > 0.55:
		Sfx.play("smash", p, 0.6 + k * 0.6, randf_range(0.95, 1.06))
	Sfx.play("frappe" if k > 0.2 else "touche", p, clampf(0.35 + k, 0.3, 1.1), randf_range(0.94, 1.08) + k * 0.1)
