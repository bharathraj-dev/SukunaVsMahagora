class_name ShibuyaCity
extends Node3D

const CITY_RADIUS := 250.0
const DOMAIN_RADIUS := 140.0

var buildings: Array[Dictionary] = []
var road_meshes: Array[MeshInstance3D] = []
var road_stripes: Array[MeshInstance3D] = []
var ash_craters: Array[Dictionary] = []
var domain_revealed: bool = false
var roads_erasing: bool = false
var roads_erased: bool = false
var road_tween: Tween

func _ready() -> void:
	name = "ShibuyaCity"
	_build_ground()
	_build_roads()
	_build_buildings()

func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(CITY_RADIUS * 2.0, 0.4, CITY_RADIUS * 2.0)
	ground.mesh = plane
	ground.position.y = -0.28
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.025, 0.032, 0.047)
	material.roughness = 0.88
	ground.material_override = material
	add_child(ground)

func _build_roads() -> void:
	var road_material := StandardMaterial3D.new()
	road_material.albedo_color = Color(0.012, 0.017, 0.027)
	road_material.roughness = 0.68
	var stripe_material := StandardMaterial3D.new()
	stripe_material.albedo_color = Color(0.28, 0.25, 0.19)
	stripe_material.emission_enabled = true
	stripe_material.emission = Color(0.2, 0.16, 0.09)
	stripe_material.emission_energy_multiplier = 0.35
	var unit_box := BoxMesh.new()
	unit_box.size = Vector3.ONE
	for coordinate in range(-240, 241, 40):
		for vertical in [true, false]:
			var road := MeshInstance3D.new()
			road.mesh = unit_box
			road.material_override = road_material
			road.position = Vector3(float(coordinate), -0.04, 0.0) if vertical else Vector3(0.0, -0.04, float(coordinate))
			road.scale = Vector3(8.0, 0.08, 500.0) if vertical else Vector3(500.0, 0.08, 8.0)
			add_child(road)
			road_meshes.append(road)
			for stripe in range(-9, 10):
				var dash := MeshInstance3D.new()
				dash.mesh = unit_box
				dash.material_override = stripe_material
				var offset := float(stripe * 26.0)
				dash.position = Vector3(float(coordinate), 0.015, offset) if vertical else Vector3(offset, 0.015, float(coordinate))
				dash.scale = Vector3(0.12, 0.02, 5.0) if vertical else Vector3(5.0, 0.02, 0.12)
				add_child(dash)
				road_stripes.append(dash)

func _build_buildings() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1968
	var unit_box := BoxMesh.new()
	unit_box.size = Vector3.ONE
	var far_mesh := MultiMesh.new()
	far_mesh.transform_format = MultiMesh.TRANSFORM_3D
	far_mesh.mesh = unit_box
	var far_material := StandardMaterial3D.new()
	far_material.albedo_color = Color(0.055, 0.068, 0.095)
	far_material.emission_enabled = true
	far_material.emission = Color(0.025, 0.045, 0.075)
	far_material.emission_energy_multiplier = 0.6
	for grid_x in range(-240, 241, 30):
		for grid_z in range(-240, 241, 30):
			var distance := Vector2(float(grid_x), float(grid_z)).length()
			if distance < 165.0 or distance > 246.0 or rng.randf() < 0.16:
				continue
			var width := rng.randf_range(10.0, 20.0)
			var depth := rng.randf_range(10.0, 20.0)
			var height := rng.randf_range(22.0, 86.0)
			var transform := Transform3D(Basis.from_scale(Vector3(width, height, depth)), Vector3(float(grid_x) + rng.randf_range(-2.0, 2.0), height * 0.5, float(grid_z) + rng.randf_range(-2.0, 2.0)))
			far_mesh.instance_count += 1
			far_mesh.set_instance_transform(far_mesh.instance_count - 1, transform)
	var far_instance := MultiMeshInstance3D.new()
	far_instance.multimesh = far_mesh
	far_instance.material_override = far_material
	far_instance.position.y = 0.15
	add_child(far_instance)

	var close_materials: Array[StandardMaterial3D] = []
	for index in 4:
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.075 + index * 0.014, 0.084 + index * 0.012, 0.11 + index * 0.014)
		material.roughness = 0.74
		material.emission_enabled = true
		material.emission = Color(0.025, 0.045, 0.08)
		material.emission_energy_multiplier = 0.45
		close_materials.append(material)
	var neon_red := StandardMaterial3D.new()
	neon_red.albedo_color = Color(0.8, 0.015, 0.04)
	neon_red.emission_enabled = true
	neon_red.emission = Color(1.0, 0.015, 0.04)
	neon_red.emission_energy_multiplier = 2.8
	var neon_cyan := StandardMaterial3D.new()
	neon_cyan.albedo_color = Color(0.02, 0.5, 0.8)
	neon_cyan.emission_enabled = true
	neon_cyan.emission = Color(0.02, 0.65, 1.0)
	neon_cyan.emission_energy_multiplier = 2.5
	for grid_x in range(-144, 145, 24):
		for grid_z in range(-144, 145, 24):
			var distance := Vector2(float(grid_x), float(grid_z)).length()
			if distance < 31.0 or distance > 149.0 or rng.randf() < 0.22:
				continue
			var width := rng.randf_range(9.0, 17.0)
			var depth := rng.randf_range(9.0, 17.0)
			var height := rng.randf_range(16.0, 58.0)
			var cut_height := height * rng.randf_range(0.32, 0.58)
			var root := Node3D.new()
			root.position = Vector3(float(grid_x) + rng.randf_range(-2.0, 2.0), 0.0, float(grid_z) + rng.randf_range(-2.0, 2.0))
			add_child(root)
			var lower := MeshInstance3D.new()
			lower.mesh = unit_box
			lower.material_override = close_materials[rng.randi_range(0, close_materials.size() - 1)]
			lower.position.y = cut_height * 0.5
			lower.scale = Vector3(width, cut_height, depth)
			root.add_child(lower)
			var upper := MeshInstance3D.new()
			upper.mesh = unit_box
			upper.material_override = lower.material_override
			upper.position.y = cut_height + (height - cut_height) * 0.5
			upper.scale = Vector3(width, height - cut_height, depth)
			root.add_child(upper)
			if rng.randf() < 0.55:
				var sign := MeshInstance3D.new()
				sign.mesh = unit_box
				sign.material_override = neon_red if rng.randf() < 0.5 else neon_cyan
				sign.position = Vector3(0.0, cut_height + 2.0, depth * 0.51)
				sign.scale = Vector3(width * 0.72, 0.7, 0.12)
				upper.add_child(sign)
				sign.position = Vector3(0.0, -(height - cut_height) * 0.5 + 2.0, depth * 0.505)
			buildings.append({"root": root, "lower": lower, "upper": upper, "width": width, "depth": depth, "height": height, "cut_height": cut_height, "distance": root.position.length(), "cut": false, "erased": false, "tween": null, "effects": []})

func cut_city(center: Vector3 = Vector3.ZERO) -> void:
	if domain_revealed:
		return
	domain_revealed = true
	_spawn_domain_boundary(center)
	for building in buildings:
		var offset: Vector3 = building.root.position - center
		offset.y = 0.0
		if offset.length() > DOMAIN_RADIUS:
			continue
		_cut_building(building, center)

func dismantle_area(center: Vector3 = Vector3.ZERO, radius: float = DOMAIN_RADIUS, duration: float = 2.4) -> void:
	var effect_radius := maxf(radius, 0.0)
	if effect_radius <= 0.0:
		return
	var effect_duration := maxf(duration, 0.0)
	if effect_duration <= 0.0:
		erase_city(center, effect_radius)
		return
	_fade_roads(effect_duration, effect_radius >= DOMAIN_RADIUS * 0.7)
	_reveal_crater(center, effect_radius, effect_duration)
	for building in buildings:
		if bool(building.erased):
			continue
		if _flat_distance(building.root.position, center) > effect_radius:
			continue
		_erase_building_to_dust(building, center, effect_radius, effect_duration)

func erase_city(center: Vector3 = Vector3.ZERO, radius: float = DOMAIN_RADIUS) -> void:
	var effect_radius := maxf(radius, 0.0)
	if effect_radius <= 0.0:
		return
	for building in buildings:
		if _flat_distance(building.root.position, center) > effect_radius:
			continue
		_erase_building_now(building)
	_erase_roads_now()
	_reveal_crater(center, effect_radius, 0.0)

func _flat_distance(from: Vector3, center: Vector3) -> float:
	var offset := from - center
	offset.y = 0.0
	return offset.length()

func _fade_roads(duration: float, erase_all: bool = true) -> void:
	if not erase_all or roads_erased or roads_erasing:
		return
	roads_erasing = true
	var road_material := StandardMaterial3D.new()
	road_material.albedo_color = Color(0.012, 0.017, 0.027, 1.0)
	road_material.roughness = 0.68
	road_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	road_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var stripe_material := StandardMaterial3D.new()
	stripe_material.albedo_color = Color(0.28, 0.25, 0.19, 1.0)
	stripe_material.emission_enabled = true
	stripe_material.emission = Color(0.2, 0.16, 0.09)
	stripe_material.emission_energy_multiplier = 0.35
	stripe_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stripe_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for road in road_meshes:
		if is_instance_valid(road):
			road.material_override = road_material
	for stripe in road_stripes:
		if is_instance_valid(stripe):
			stripe.material_override = stripe_material
	var delay := minf(0.12, duration * 0.1)
	var fade_duration := maxf(duration - delay, 0.01)
	var tween := create_tween()
	road_tween = tween
	tween.tween_interval(delay)
	tween.set_parallel(true)
	tween.tween_property(road_material, "albedo_color:a", 0.0, fade_duration)
	tween.tween_property(stripe_material, "albedo_color:a", 0.0, fade_duration)
	tween.chain().tween_callback(_finish_road_fade)

func _finish_road_fade() -> void:
	road_tween = null
	roads_erasing = false
	roads_erased = true
	for road in road_meshes:
		if is_instance_valid(road):
			road.hide()
	for stripe in road_stripes:
		if is_instance_valid(stripe):
			stripe.hide()

func _erase_roads_now() -> void:
	if is_instance_valid(road_tween):
		road_tween.kill()
	road_tween = null
	roads_erasing = false
	roads_erased = true
	for road in road_meshes:
		if is_instance_valid(road):
			road.hide()
	for stripe in road_stripes:
		if is_instance_valid(stripe):
			stripe.hide()

func _reveal_crater(center: Vector3, radius: float, duration: float) -> void:
	var flat_center := Vector3(center.x, 0.0, center.z)
	for crater in ash_craters:
		var crater_center: Vector3 = crater.center
		if crater_center.distance_squared_to(flat_center) < 0.0001 and is_equal_approx(float(crater.radius), radius):
			if duration <= 0.0:
				_finish_crater(crater)
			return
	var crater := _build_crater(flat_center, radius)
	ash_craters.append(crater)
	if duration <= 0.0:
		_finish_crater(crater)
		return
	var root := crater.root as Node3D
	var disk_material := crater.disk_material as StandardMaterial3D
	var mark_material := crater.mark_material as StandardMaterial3D
	var delay := minf(0.18, duration * 0.12)
	var reveal_duration := maxf(duration - delay, 0.01)
	var tween := root.create_tween()
	crater.tween = tween
	tween.tween_interval(delay)
	tween.set_parallel(true)
	tween.tween_property(disk_material, "albedo_color:a", 1.0, reveal_duration)
	tween.tween_property(mark_material, "albedo_color:a", 0.38, reveal_duration)
	tween.tween_property(root, "scale", Vector3.ONE, minf(reveal_duration, 0.85))
	tween.chain().tween_callback(_finish_crater.bind(crater))

func _build_crater(center: Vector3, radius: float) -> Dictionary:
	var root := Node3D.new()
	root.name = "AshCrater"
	root.position = center
	root.scale = Vector3.ONE * 0.94
	add_child(root)
	var disk_material := StandardMaterial3D.new()
	disk_material.albedo_color = Color(0.065, 0.058, 0.052, 0.0)
	disk_material.roughness = 1.0
	disk_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disk_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var disk_mesh := CylinderMesh.new()
	disk_mesh.top_radius = radius
	disk_mesh.bottom_radius = radius
	disk_mesh.height = 0.02
	disk_mesh.radial_segments = 128
	var disk := MeshInstance3D.new()
	disk.mesh = disk_mesh
	disk.material_override = disk_material
	disk.position.y = 0.01
	disk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(disk)
	var mark_material := StandardMaterial3D.new()
	mark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mark_material.albedo_color = Color(0.12, 0.035, 0.025, 0.0)
	mark_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mark_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for ring_ratio in [0.88, 0.965]:
		var ring_width := maxf(radius * 0.006, 0.08)
		var ring_radius := radius * float(ring_ratio)
		var torus := TorusMesh.new()
		torus.inner_radius = maxf(ring_radius - ring_width * 0.5, 0.01)
		torus.outer_radius = minf(ring_radius + ring_width * 0.5, radius)
		torus.rings = 6
		torus.ring_segments = 128
		var ring := MeshInstance3D.new()
		ring.mesh = torus
		ring.material_override = mark_material
		ring.position.y = 0.03
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ring)
	var crack_transforms: Array[Transform3D] = []
	for index in 24:
		var angle := float(index) * TAU / 24.0 + sin(float(index) * 2.17) * 0.025
		var inner_radius := radius * (0.16 + float(index % 4) * 0.035)
		for segment in range(5):
			var start_radius := inner_radius + float(segment) * radius * 0.145
			var end_radius := minf(start_radius + radius * (0.11 + float((index + segment) % 3) * 0.015), radius * 0.965)
			var start_angle := angle + sin(float(segment * 2 + index)) * 0.018
			var end_angle := angle + sin(float(segment * 2 + index + 1)) * 0.018
			var start := Vector3(cos(start_angle) * start_radius, 0.0, sin(start_angle) * start_radius)
			var end := Vector3(cos(end_angle) * end_radius, 0.0, sin(end_angle) * end_radius)
			var delta := end - start
			var midpoint := (start + end) * 0.5
			midpoint.y = 0.03
			var basis := Basis(Vector3.UP, atan2(delta.x, delta.z)) * Basis.from_scale(Vector3(maxf(radius * 0.002, 0.025), 0.006, delta.length()))
			crack_transforms.append(Transform3D(basis, midpoint))
	var crack_mesh := BoxMesh.new()
	crack_mesh.size = Vector3.ONE
	var cracks := MultiMesh.new()
	cracks.transform_format = MultiMesh.TRANSFORM_3D
	cracks.mesh = crack_mesh
	cracks.instance_count = crack_transforms.size()
	for index in crack_transforms.size():
		cracks.set_instance_transform(index, crack_transforms[index])
	var crack_instance := MultiMeshInstance3D.new()
	crack_instance.multimesh = cracks
	crack_instance.material_override = mark_material
	crack_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(crack_instance)
	return {"root": root, "disk_material": disk_material, "mark_material": mark_material, "center": center, "radius": radius, "tween": null}

func _finish_crater(crater: Dictionary) -> void:
	var tween := crater.get("tween") as Tween
	if is_instance_valid(tween):
		tween.kill()
	crater.tween = null
	var root := crater.root as Node3D
	root.scale = Vector3.ONE
	var disk_material := crater.disk_material as StandardMaterial3D
	var mark_material := crater.mark_material as StandardMaterial3D
	disk_material.albedo_color.a = 1.0
	mark_material.albedo_color.a = 0.38

func _prepare_fading_material(mesh: MeshInstance3D) -> StandardMaterial3D:
	var source := mesh.material_override as StandardMaterial3D
	var material := source.duplicate() as StandardMaterial3D
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mesh.material_override = material
	return material

func _spawn_cut_flash(building: Dictionary) -> MeshInstance3D:
	var cut_flash := MeshInstance3D.new()
	var flash_box := BoxMesh.new()
	flash_box.size = Vector3(float(building.width) * 1.08, 0.16, float(building.depth) * 1.08)
	cut_flash.mesh = flash_box
	var flash_material := StandardMaterial3D.new()
	flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flash_material.albedo_color = Color(1.0, 0.15, 0.05, 0.9)
	flash_material.emission_enabled = true
	flash_material.emission = Color(1.0, 0.03, 0.01)
	flash_material.emission_energy_multiplier = 5.0
	flash_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	cut_flash.material_override = flash_material
	cut_flash.position.y = float(building.cut_height)
	cut_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	building.root.add_child(cut_flash)
	building.effects.append(cut_flash)
	return cut_flash

func _spawn_dust_puffs(building: Dictionary) -> Dictionary:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.24, 0.22, 0.2, 0.3)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 6
	var puffs: Array[Dictionary] = []
	var width := float(building.width)
	var depth := float(building.depth)
	for index in 6:
		var angle := float(index) * TAU / 6.0 + width * 0.17
		var spread := 0.3 + float(index % 3) * 0.2
		var puff := MeshInstance3D.new()
		puff.mesh = sphere
		puff.material_override = material
		puff.position = Vector3(cos(angle) * width * spread, 0.35 + float(index % 2) * 0.18, sin(angle) * depth * spread)
		puff.scale = Vector3(width * (0.42 + float(index % 2) * 0.12), 0.8 + float(index % 3) * 0.25, depth * (0.42 + float(index % 2) * 0.12))
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		building.root.add_child(puff)
		building.effects.append(puff)
		puffs.append({"node": puff, "position": puff.position, "scale": puff.scale})
	return {"material": material, "puffs": puffs}

func _stop_building_tween(building: Dictionary) -> void:
	var tween := building.get("tween") as Tween
	if is_instance_valid(tween):
		tween.kill()
	building.tween = null

func _clear_building_effects(building: Dictionary) -> void:
	for effect in building.effects:
		var node := effect as Node
		if is_instance_valid(node):
			node.queue_free()
	building.effects.clear()

func _erase_building_to_dust(building: Dictionary, center: Vector3, radius: float, duration: float) -> void:
	if bool(building.erased):
		return
	building.erased = true
	building.cut = true
	_stop_building_tween(building)
	_clear_building_effects(building)
	var root := building.root as Node3D
	root.show()
	var lower := building.lower as MeshInstance3D
	var upper := building.upper as MeshInstance3D
	lower.show()
	upper.show()
	var lower_material := _prepare_fading_material(lower)
	var upper_material := _prepare_fading_material(upper)
	lower_material.albedo_color.a = 1.0
	upper_material.albedo_color.a = 1.0
	var cut_flash := _spawn_cut_flash(building)
	var flash_material := cut_flash.material_override as StandardMaterial3D
	var dust := _spawn_dust_puffs(building)
	var dust_material := dust.material as StandardMaterial3D
	var width := float(building.width)
	var depth := float(building.depth)
	var height := float(building.height)
	var cut_height := float(building.cut_height)
	var delay := minf(_flat_distance(root.position, center) / maxf(radius, 0.001) * duration * 0.18, duration * 0.22)
	var fall_duration := maxf(duration - delay, 0.01)
	var lower_position := lower.position
	var upper_position := upper.position
	var lower_rotation := lower.rotation
	var upper_rotation := upper.rotation
	var tween := root.create_tween()
	building.tween = tween
	tween.tween_interval(delay)
	tween.set_parallel(true)
	tween.tween_property(lower, "position", lower_position + Vector3(-width * 0.16, -cut_height * 0.42, -depth * 0.1), fall_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(lower, "rotation", lower_rotation + Vector3(0.09, -0.04, -0.2), fall_duration)
	tween.tween_property(lower, "scale", Vector3.ZERO, fall_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(upper, "position", upper_position + Vector3(width * 0.2, -(height - cut_height) * 0.7, depth * 0.14), fall_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(upper, "rotation", upper_rotation + Vector3(-0.1, 0.05, 0.22), fall_duration)
	tween.tween_property(upper, "scale", Vector3.ZERO, fall_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(lower_material, "albedo_color:a", 0.0, fall_duration)
	tween.tween_property(upper_material, "albedo_color:a", 0.0, fall_duration)
	tween.tween_property(flash_material, "albedo_color:a", 0.0, minf(0.55, duration * 0.3))
	tween.tween_property(dust_material, "albedo_color:a", 0.0, minf(duration * 0.78, fall_duration))
	for index in dust.puffs.size():
		var puff_data: Dictionary = dust.puffs[index]
		var puff := puff_data.node as MeshInstance3D
		var puff_position: Vector3 = puff_data.position
		var puff_scale: Vector3 = puff_data.scale
		var puff_delay := delay + float(index) * minf(0.035, duration * 0.02)
		var puff_duration := maxf(duration - puff_delay, 0.01)
		tween.tween_interval(puff_delay)
		tween.tween_property(puff, "position", puff_position + Vector3(cos(float(index)) * 0.7, 0.9 + float(index % 3) * 0.2, sin(float(index)) * 0.7), puff_duration * 0.7)
		tween.tween_property(puff, "scale", puff_scale * Vector3(1.7, 1.5, 1.7), puff_duration * 0.7)
	tween.chain().tween_callback(_finish_building_erase.bind(building))

func _finish_building_erase(building: Dictionary) -> void:
	building.tween = null
	var root := building.root as Node3D
	var lower := building.lower as MeshInstance3D
	var upper := building.upper as MeshInstance3D
	lower.hide()
	upper.hide()
	root.hide()
	_clear_building_effects(building)

func _erase_building_now(building: Dictionary) -> void:
	building.erased = true
	building.cut = true
	_stop_building_tween(building)
	var root := building.root as Node3D
	var lower := building.lower as MeshInstance3D
	var upper := building.upper as MeshInstance3D
	lower.hide()
	upper.hide()
	root.hide()
	_clear_building_effects(building)

func _spawn_domain_boundary(center: Vector3) -> void:
	var boundary := Node3D.new()
	boundary.position = center
	add_child(boundary)
	for height in [0.18, 34.0, 72.0]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = DOMAIN_RADIUS - 0.35
		torus.outer_radius = DOMAIN_RADIUS
		torus.rings = 8
		torus.ring_segments = 128
		ring.mesh = torus
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.albedo_color = Color(0.95, 0.005, 0.02, 0.82 if height < 1.0 else 0.16)
		material.emission_enabled = true
		material.emission = Color(1.0, 0.01, 0.025)
		material.emission_energy_multiplier = 4.0
		ring.material_override = material
		ring.position.y = height
		boundary.add_child(ring)
	var tween := create_tween()
	tween.tween_interval(20.0)
	tween.tween_callback(boundary.queue_free)
	var slash_material := StandardMaterial3D.new()
	slash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	slash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	slash_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	slash_material.albedo_color = Color(1.0, 0.08, 0.04, 0.7)
	slash_material.emission_enabled = true
	slash_material.emission = Color(1.0, 0.015, 0.01)
	slash_material.emission_energy_multiplier = 5.0
	var slash_box := BoxMesh.new()
	slash_box.size = Vector3.ONE
	for index in 48:
		var angle := float(index) * TAU / 48.0 + 0.13
		var radius := 18.0 + float(index % 7) * 17.0
		var slash := MeshInstance3D.new()
		slash.mesh = slash_box
		slash.material_override = slash_material
		slash.position = center + Vector3(cos(angle) * radius, 0.35 + float(index % 5) * 5.0, sin(angle) * radius)
		slash.rotation = Vector3(0.0, -angle + 0.6, 0.0)
		slash.scale = Vector3(75.0, 0.07, 0.18 + float(index % 3) * 0.1)
		add_child(slash)
		var slash_tween := create_tween()
		slash_tween.tween_interval(0.3 + float(index % 12) * 0.08)
		slash_tween.tween_property(slash_material, "albedo_color:a", 0.0, 1.1)
		slash_tween.tween_callback(slash.queue_free)

func _cut_building(building: Dictionary, _center: Vector3) -> void:
	if bool(building.cut) or bool(building.erased):
		return
	building.cut = true
	var root := building.root as Node3D
	var upper := building.upper as MeshInstance3D
	var original_position := upper.position
	var original_rotation := upper.rotation
	var material := _prepare_fading_material(upper)
	var cut_flash := _spawn_cut_flash(building)
	var flash_material := cut_flash.material_override as StandardMaterial3D
	var delay := float(building.distance) / DOMAIN_RADIUS * 0.75
	var tween := root.create_tween()
	building.tween = tween
	tween.tween_interval(delay)
	tween.set_parallel(true)
	tween.tween_property(upper, "position", original_position + Vector3(2.0, -float(building.height) * 0.32, 1.0), 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(upper, "rotation", original_rotation + Vector3(0.12, 0.0, 0.22), 2.4)
	tween.tween_property(material, "albedo_color:a", 0.0, 2.4)
	tween.tween_property(flash_material, "albedo_color:a", 0.0, 0.6)
	tween.chain().tween_callback(func() -> void:
		building.tween = null
		upper.hide()
		if is_instance_valid(cut_flash):
			cut_flash.queue_free()
		building.effects.erase(cut_flash)
	)
