class_name Outfit
# Couleurs de tenue, maillot floqué au nom du joueur.
static func dress(sk: Skeleton3D, look: Dictionary) -> void:
	for n in sk.find_children("*", "MeshInstance3D"):
		var mi: MeshInstance3D = n
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.extra_cull_margin = 1.0
		for i in mi.mesh.get_surface_count():
			var base: StandardMaterial3D = mi.mesh.surface_get_material(i)
			var m: StandardMaterial3D = base.duplicate()
			m.metallic_specular = 0.35
			match base.resource_name:
				"maillot":
					m.albedo_texture = _shirt(look)
				"short":
					m.albedo_color = look.get("short", Color("1b2236"))
				"chaussures":
					m.albedo_texture = _shoe(look.get("chaussure", Color("e9ecef")))
				"cheveux", "queue":
					m.vertex_color_use_as_albedo = true
					m.roughness = 0.62
			mi.set_surface_override_material(i, m)

static func _shoe(c: Color) -> Texture2D:
	var im := Image.create_empty(4, 1, false, Image.FORMAT_RGB8)
	im.set_pixel(0, 0, Color("f4f4f0"))
	im.set_pixel(1, 0, Color("f4f4f0"))
	im.set_pixel(2, 0, Color("20242c"))
	im.set_pixel(3, 0, c)
	return ImageTexture.create_from_image(im)

# Maillot 512 : moitié gauche devant, moitié droite dos.
static func _shirt(look: Dictionary) -> Texture2D:
	var a: Color = look.maillot
	var b: Color = look.get("bande", Color.WHITE)
	var im := Image.create_empty(512, 512, true, Image.FORMAT_RGB8)
	im.fill(a)
	var dark := a.darkened(0.22)
	for y in 512:
		for h in 2:
			var ox := h * 256
			match look.get("motif", 0):
				0:   # épaules contrastées
					if y < 150:
						var w := int(clampf((150 - y) * 1.2, 0, 256))
						for x in range(0, 256):
							if absi(x - 128) > 128 - w / 2 and absi(x - 128) > 34:
								im.set_pixel(ox + x, y, b)
				1:   # bande diagonale
					for x in range(0, 256):
						var d := (x + y * 0.6) - 230.0
						if d > 0 and d < 44:
							im.set_pixel(ox + x, y, b)
						elif d >= 44 and d < 54:
							im.set_pixel(ox + x, y, dark)
				2:   # rayures fines
					for x in range(0, 256):
						if (x / 14) % 2 == 0:
							im.set_pixel(ox + x, y, dark)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

# Nom dans le dos, posé sur la colonne vertébrale.
static func name_tag(a: Athlete, text: String, color: Color) -> void:
	var at := BoneAttachment3D.new()
	at.bone_name = "spine_03"
	a.map.sk.add_child(at)
	var l := Fonts.label(text, 0.052, color, Fonts.TITLE)
	l.position = Vector3(0, 0.07, -0.165)
	l.rotation_degrees = Vector3(-8, 180, 0)
	at.add_child(l)
