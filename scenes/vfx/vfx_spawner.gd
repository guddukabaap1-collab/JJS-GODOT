class_name VFXSpawner
extends RefCounted

static func spawn_shockwave(parent: Node, pos: Vector3, color: Color, end_radius: float, duration: float = 0.35) -> void:
	if not parent:
		return
	var mesh_inst := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.25
	torus.outer_radius = 0.45
	torus.rings = 12
	torus.ring_segments = 24
	mesh_inst.mesh = torus

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_MODE_DISABLED
	mat.albedo_color = Color(color.r * 0.85, color.g * 0.85, color.b * 0.85, 0.65)
	mesh_inst.material_override = mat
	parent.add_child(mesh_inst)
	mesh_inst.global_position = pos

	var tw := parent.create_tween().set_parallel(true)
	tw.tween_property(mesh_inst, "scale", Vector3.ONE * end_radius, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mesh_inst.queue_free)

static func spawn_sky_beam(parent: Node, pos: Vector3, color: Color, height: float = 28.0, radius: float = 1.2, duration: float = 0.45) -> void:
	if not parent:
		return
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 0.55
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 16
	beam.mesh = cyl

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(color.r * 0.9, color.g * 0.9, color.b * 0.9, 0.55)
	beam.material_override = mat
	parent.add_child(beam)
	beam.global_position = pos + Vector3(0.0, height * 0.5, 0.0)

	var tw := parent.create_tween().set_parallel(true)
	tw.tween_property(beam, "scale", Vector3(1.6, 1.0, 1.6), duration)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(beam.queue_free)

static func spawn_rune_circle(parent: Node, pos: Vector3, color: Color, radius: float = 4.2, duration: float = 0.65) -> void:
	if not parent:
		return
	var group := Node3D.new()
	parent.add_child(group)
	group.global_position = Vector3(pos.x, 0.08, pos.z)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_MODE_DISABLED
	mat.albedo_color = Color(color.r, color.g, color.b, 0.6)

	for i in range(2):
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		var r := radius if i == 0 else radius * 0.6
		torus.inner_radius = r - 0.14
		torus.outer_radius = r
		torus.rings = 6
		torus.ring_segments = 32
		ring.mesh = torus
		ring.rotation_x = PI * 0.5
		ring.material_override = mat
		group.add_child(ring)

	var tw := parent.create_tween().set_parallel(true)
	tw.tween_property(group, "rotation:y", PI * 2.2, duration)
	tw.tween_property(group, "scale", Vector3(1.25, 1.0, 1.25), duration)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(group.queue_free)

static func spawn_sparks(parent: Node, pos: Vector3, color: Color, amount: int = 18) -> void:
	if not parent:
		return
	var p := CPUParticles3D.new()
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = amount
	p.lifetime = 0.42
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 180.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 16.0
	p.gravity = Vector3(0.0, -18.0, 0.0)
	p.color = color
	var box := BoxMesh.new()
	box.size = Vector3(0.14, 0.14, 0.45)
	p.mesh = box
	parent.add_child(p)
	p.global_position = pos
	parent.get_tree().create_timer(1.2).timeout.connect(p.queue_free)
