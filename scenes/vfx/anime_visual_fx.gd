class_name AnimeVisualFX
extends RefCounted

static func create_face_texture(char_id: String) -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	match char_id:
		"sukuna":
			img.fill(Color(0.95, 0.80, 0.75, 1.0))
		"gono":
			img.fill(Color(0.98, 0.88, 0.83, 1.0))
		_:
			img.fill(Color(0.97, 0.84, 0.77, 1.0))

	var eye_color := Color(0.08, 0.08, 0.12, 1.0)
	var iris_color := Color(0.14, 0.78, 1.0, 1.0) if char_id == "gono" else (Color(0.95, 0.12, 0.25, 1.0) if char_id == "sukuna" else Color(0.45, 0.18, 0.14, 1.0))

	# Anime eyes (sclera + iris + brow)
	for x in range(24, 48):
		for y in range(52, 70):
			img.set_pixel(x, y, Color(0.96, 0.97, 1.0, 1.0))
			if x >= 31 and x <= 43 and y >= 55 and y <= 68:
				img.set_pixel(x, y, iris_color)
			if y <= 54 or x <= 25 or x >= 46:
				img.set_pixel(x, y, eye_color)
	for x in range(80, 104):
		for y in range(52, 70):
			img.set_pixel(x, y, Color(0.96, 0.97, 1.0, 1.0))
			if x >= 85 and x <= 97 and y >= 55 and y <= 68:
				img.set_pixel(x, y, iris_color)
			if y <= 54 or x <= 81 or x >= 102:
				img.set_pixel(x, y, eye_color)

	# Mouth / smirk
	var mouth_y := 88 if char_id == "sukuna" else 92
	for x in range(48, 81):
		img.set_pixel(x, mouth_y, Color(0.22, 0.08, 0.10, 1.0))
		if char_id == "sukuna" and x % 5 == 0:
			img.set_pixel(x, mouth_y - 2, Color(0.95, 0.95, 0.95, 1.0))

	# Sukuna cheek marks
	if char_id == "sukuna":
		for y in range(66, 86):
			img.set_pixel(20, y, Color(0.18, 0.06, 0.09, 1.0))
			img.set_pixel(108, y, Color(0.18, 0.06, 0.09, 1.0))

	return ImageTexture.create_from_image(img)

static func create_grid_texture(base_col: Color, line_col: Color, cells: int = 8) -> ImageTexture:
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(base_col)
	var step := size / cells
	for i in range(size):
		if i % step == 0 or i % step == 1:
			for j in range(size):
				img.set_pixel(i, j, line_col)
				img.set_pixel(j, i, line_col)
	var tex := ImageTexture.create_from_image(img)
	return tex

static func ensure_outline(mesh_inst: MeshInstance3D, char_id: String) -> void:
	if not mesh_inst or not mesh_inst.mesh:
		return
	var existing := mesh_inst.get_node_or_null("Outline") as MeshInstance3D
	if existing:
		return
	var outline := MeshInstance3D.new()
	outline.name = "Outline"
	outline.mesh = mesh_inst.mesh
	outline.scale = Vector3.ONE * 1.055
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_MODE_FRONT
	mat.albedo_color = Color(0.06, 0.05, 0.09, 1.0) if char_id != "sukuna" else Color(0.28, 0.03, 0.08, 1.0)
	outline.material_override = mat
	mesh_inst.add_child(outline)
