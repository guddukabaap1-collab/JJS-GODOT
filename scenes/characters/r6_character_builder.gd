class_name R6CharacterBuilder
extends RefCounted

static func apply_character_style(visual: Node3D, char_id: String) -> void:
	var data := MovesetRegistry.get_data(char_id)
	var jacket_mat := StandardMaterial3D.new()
	jacket_mat.albedo_color = data["jacket_color"]
	jacket_mat.roughness = 0.48

	var hair_mat := StandardMaterial3D.new()
	hair_mat.albedo_color = data["hair_color"]
	hair_mat.roughness = 0.42

	var aura_mat := StandardMaterial3D.new()
	aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aura_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	aura_mat.albedo_color = Color(data["aura_color"].r, data["aura_color"].g, data["aura_color"].b, 0.35)

	for part_name in ["Torso", "RightArm", "LeftArm", "RightLeg", "LeftLeg"]:
		var m := visual.get_node_or_null(part_name) as MeshInstance3D
		if m:
			m.material_override = jacket_mat

	var hair := visual.get_node_or_null("HairCrown") as MeshInstance3D
	if hair:
		hair.material_override = hair_mat

	var aura := visual.get_node_or_null("AuraRing") as MeshInstance3D
	if aura:
		aura.material_override = aura_mat
