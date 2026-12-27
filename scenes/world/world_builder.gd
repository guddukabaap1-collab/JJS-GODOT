class_name WorldBuilder
extends RefCounted

static func build_jjs_city(parent: Node3D) -> void:
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.2, 0.22, 0.26)
	road_mat.roughness = 0.86
	var ground := _box(parent, Vector3(180, 1, 180), Vector3(0, -0.5, 0), road_mat)
	ground.name = "CityGround"

	var plaza_mat := StandardMaterial3D.new()
	plaza_mat.albedo_color = Color(0.76, 0.79, 0.84)
	_box(parent, Vector3(38, 0.2, 38), Vector3(0, 0.05, 0), plaza_mat)

	var tower_mat := StandardMaterial3D.new()
	tower_mat.albedo_color = Color(0.26, 0.48, 0.74)
	_box(parent, Vector3(16, 48, 16), Vector3(36, 24, -40), tower_mat)
	_box(parent, Vector3(16, 54, 16), Vector3(58, 27, -40), tower_mat)
	_box(parent, Vector3(12, 5, 7), Vector3(47, 36, -40), tower_mat)

	var mall_mat := StandardMaterial3D.new()
	mall_mat.albedo_color = Color(0.65, 0.72, 0.82)
	_box(parent, Vector3(26, 16, 20), Vector3(40, 8, 40), mall_mat)

	var park_mat := StandardMaterial3D.new()
	park_mat.albedo_color = Color(0.26, 0.56, 0.3)
	_box(parent, Vector3(34, 0.2, 34), Vector3(-40, 0.05, -40), park_mat)

	var prop_mat := StandardMaterial3D.new()
	prop_mat.albedo_color = Color(0.82, 0.22, 0.28)
	for pos in [Vector3(-12, 1.1, -12), Vector3(12, 1.1, -12), Vector3(-12, 1.1, 12), Vector3(12, 1.1, 12)]:
		_box(parent, Vector3(1.6, 2.2, 1.2), pos, prop_mat)

static func build_cursed_cave(parent: Node3D) -> Array:
	var cave_mat := StandardMaterial3D.new()
	cave_mat.albedo_color = Color(0.09, 0.1, 0.15)
	cave_mat.roughness = 0.92
	_box(parent, Vector3(44, 1, 240), Vector3(0, -0.5, -95), cave_mat)
	_box(parent, Vector3(3, 16, 240), Vector3(-21, 8, -95), cave_mat)
	_box(parent, Vector3(3, 16, 240), Vector3(21, 8, -95), cave_mat)

	var zones := [
		{"grade": 1, "z": -6.0, "hp": 60.0, "dmg": 7.0, "coins": 15, "color": Color(0.29, 0.87, 0.5)},
		{"grade": 2, "z": -48.0, "hp": 100.0, "dmg": 11.0, "coins": 35, "color": Color(0.22, 0.74, 0.97)},
		{"grade": 3, "z": -92.0, "hp": 155.0, "dmg": 15.0, "coins": 65, "color": Color(0.75, 0.52, 0.99)},
		{"grade": 4, "z": -136.0, "hp": 230.0, "dmg": 20.0, "coins": 110, "color": Color(1.0, 0.34, 0.13)},
		{"grade": 5, "z": -182.0, "hp": 420.0, "dmg": 27.0, "coins": 300, "color": Color(1.0, 0.0, 0.24)}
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
