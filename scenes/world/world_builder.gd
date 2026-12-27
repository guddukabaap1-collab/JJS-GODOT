class_name WorldBuilder
extends RefCounted

static func build_jjs_city(parent: Node3D) -> void:
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_texture = AnimeVisualFX.create_grid_texture(Color(0.14, 0.16, 0.22), Color(0.26, 0.30, 0.40), 16)
	road_mat.uv1_scale = Vector3(12, 12, 1)
	road_mat.roughness = 0.85
	var ground := _box(parent, Vector3(200, 1, 200), Vector3(0, -0.5, 0), road_mat)
	ground.name = "CityGround"

	var plaza_mat := StandardMaterial3D.new()
	plaza_mat.albedo_texture = AnimeVisualFX.create_grid_texture(Color(0.66, 0.71, 0.79), Color(0.38, 0.45, 0.58), 8)
	plaza_mat.uv1_scale = Vector3(3, 3, 1)
	_box(parent, Vector3(44, 0.22, 44), Vector3(0, 0.05, 0), plaza_mat)

	var tower_mat := StandardMaterial3D.new()
	tower_mat.albedo_texture = AnimeVisualFX.create_grid_texture(Color(0.18, 0.36, 0.58), Color(0.08, 0.16, 0.28), 6)
	tower_mat.uv1_scale = Vector3(1, 4, 1)
	_box(parent, Vector3(16, 48, 16), Vector3(38, 24, -44), tower_mat)
	_box(parent, Vector3(16, 54, 16), Vector3(60, 27, -44), tower_mat)
	_box(parent, Vector3(12, 5, 7), Vector3(49, 36, -44), tower_mat)

	var mall_mat := StandardMaterial3D.new()
	mall_mat.albedo_texture = AnimeVisualFX.create_grid_texture(Color(0.50, 0.58, 0.70), Color(0.24, 0.30, 0.40), 6)
	_box(parent, Vector3(26, 16, 20), Vector3(44, 8, 44), mall_mat)

	var park_mat := StandardMaterial3D.new()
	park_mat.albedo_texture = AnimeVisualFX.create_grid_texture(Color(0.18, 0.46, 0.26), Color(0.10, 0.28, 0.16), 8)
	_box(parent, Vector3(36, 0.22, 36), Vector3(-44, 0.05, -44), park_mat)

	var prop_mat := StandardMaterial3D.new()
	prop_mat.albedo_color = Color(0.88, 0.18, 0.28)
	prop_mat.emission_enabled = true
	prop_mat.emission = Color(0.45, 0.05, 0.12)
	for pos in [Vector3(-14, 1.1, -14), Vector3(14, 1.1, -14), Vector3(-14, 1.1, 14), Vector3(14, 1.1, 14)]:
		_box(parent, Vector3(1.6, 2.2, 1.2), pos, prop_mat)

static func build_cursed_cave(parent: Node3D) -> Array:
	var cave_mat := StandardMaterial3D.new()
	cave_mat.albedo_texture = AnimeVisualFX.create_grid_texture(Color(0.08, 0.09, 0.15), Color(0.32, 0.14, 0.52), 10)
	cave_mat.uv1_scale = Vector3(4, 18, 1)
	_box(parent, Vector3(44, 1, 240), Vector3(0, -0.5, -95), cave_mat)
	_box(parent, Vector3(3, 16, 240), Vector3(-21, 8, -95), cave_mat)
	_box(parent, Vector3(3, 16, 240), Vector3(21, 8, -95), cave_mat)

	var zones := [
		{"grade": 1, "z": -10.0, "hp": 60.0, "dmg": 7.0, "coins": 15, "color": Color(0.29, 0.87, 0.5)},
		{"grade": 2, "z": -52.0, "hp": 100.0, "dmg": 11.0, "coins": 35, "color": Color(0.22, 0.74, 0.97)},
		{"grade": 3, "z": -96.0, "hp": 155.0, "dmg": 15.0, "coins": 65, "color": Color(0.75, 0.52, 0.99)},
		{"grade": 4, "z": -140.0, "hp": 230.0, "dmg": 20.0, "coins": 110, "color": Color(1.0, 0.34, 0.13)},
		{"grade": 5, "z": -186.0, "hp": 420.0, "dmg": 27.0, "coins": 300, "color": Color(1.0, 0.0, 0.24)}
	]
	for z in zones:
		var marker := StandardMaterial3D.new()
		marker.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		marker.albedo_color = z["color"]
		_box(parent, Vector3(14, 0.18, 14), Vector3(0, 0.06, z["z"]), marker)
	return zones

static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)
	return body
