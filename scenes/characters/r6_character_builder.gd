class_name R6CharacterBuilder
extends RefCounted

static func apply_character_style(visual: Node3D, char_id: String) -> void:
	var data := MovesetRegistry.get_data(char_id)
	var jacket_mat := StandardMaterial3D.new()
	jacket_mat.albedo_color = data["jacket_color"]
	jacket_mat.roughness = 0.42
	jacket_mat.rim_enabled = true
	jacket_mat.rim = 0.35

	var hair_mat := StandardMaterial3D.new()
	hair_mat.albedo_color = data["hair_color"]
	hair_mat.roughness = 0.36
	hair_mat.emission_enabled = true
	hair_mat.emission = data["aura_color"] * 0.14

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.96, 0.83, 0.76)
	skin_mat.roughness = 0.55

	var aura_mat := StandardMaterial3D.new()
	aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aura_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	aura_mat.cull_mode = BaseMaterial3D.CULL_MODE_DISABLED
	aura_mat.albedo_color = Color(data["aura_color"].r, data["aura_color"].g, data["aura_color"].b, 0.38)

	for part_name in ["Torso", "RightLeg", "LeftLeg"]:
		var m := visual.get_node_or_null(part_name) as MeshInstance3D
		if m:
			m.material_override = jacket_mat
			AnimeVisualFX.ensure_outline(m, char_id)

	for arm_name in ["RightArm", "LeftArm"]:
		var arm := visual.get_node_or_null(arm_name) as MeshInstance3D
		if arm:
			arm.material_override = jacket_mat
			AnimeVisualFX.ensure_outline(arm, char_id)

	var head := visual.get_node_or_null("Head") as MeshInstance3D
	if head:
		head.material_override = skin_mat
		AnimeVisualFX.ensure_outline(head, char_id)
		var face := head.get_node_or_null("FaceDecal") as MeshInstance3D
		if not face:
			face = MeshInstance3D.new()
			face.name = "FaceDecal"
			var q := QuadMesh.new()
			q.size = Vector2(0.50, 0.46)
			face.mesh = q
			face.position = Vector3(0.0, 0.0, -0.278)
			head.add_child(face)
		var fmat := StandardMaterial3D.new()
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat.albedo_texture = AnimeVisualFX.create_face_texture(char_id)
		face.material_override = fmat

	var hair := visual.get_node_or_null("HairCrown") as MeshInstance3D
	if hair:
		hair.material_override = hair_mat
		AnimeVisualFX.ensure_outline(hair, char_id)

	var aura := visual.get_node_or_null("AuraRing") as MeshInstance3D
	if not aura:
		aura = MeshInstance3D.new()
		aura.name = "AuraRing"
		var torus := TorusMesh.new()
		torus.inner_radius = 0.55
		torus.outer_radius = 0.72
		aura.mesh = torus
		aura.position = Vector3(0.0, 0.08, 0.0)
		visual.add_child(aura)
	aura.material_override = aura_mat

static func flash_hit(visual: Node3D, color: Color = Color(1.0, 0.25, 0.35)) -> void:
	if not visual:
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	for part_name in ["Torso", "Head", "RightArm", "LeftArm", "RightLeg", "LeftLeg"]:
		var m := visual.get_node_or_null(part_name) as MeshInstance3D
		if m:
			var orig := m.material_override
			m.material_override = mat
			var t := visual.get_tree().create_timer(0.09)
			t.timeout.connect(func():
				if is_instance_valid(m):
					m.material_override = orig
			)
