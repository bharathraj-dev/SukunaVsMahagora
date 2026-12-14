class_name CombatEffects
extends Node3D

func spawn_attack(attack_type: String, attacker: BaseCharacter, defender: BaseCharacter, target_position: Variant = null, power_ratio: float = 1.0) -> void:
	var target := attacker.global_position - attacker.model_root.global_transform.basis.z * 3.0
	if defender != null and is_instance_valid(defender):
		target = defender.global_position
	if target_position is Vector3:
		target = target_position as Vector3
	var output_scale := 1.0 + maxf(0.0, power_ratio - 1.0) * 0.35
	var red := Color(1.0, 0.055, 0.025)
	var pale := Color(1.0, 0.72, 0.36)
	var cyan := Color(0.1, 0.82, 1.0)
	match attack_type:
		"cleave_spiderweb":
			spawn_spiderweb(target, 7.0 * output_scale, red, pale)
			return
		"ranged_dismantle":
			spawn_ranged_dismantle(attacker.global_position + Vector3.UP * 1.5, target, false)
			return
		"environmental_dismantle":
			spawn_environmental_dismantle(target, 11.0 * output_scale, 18.0 * output_scale)
			return
		"divine_flame":
			spawn_divine_flame(attacker.global_position + Vector3.UP * 1.7, target)
			return
	var effect := Node3D.new()
	effect.name = "AttackEffect"
	effect.position = target
	effect.scale = Vector3.ONE * (1.0 + maxf(0.0, power_ratio - 1.0) * 0.22)
	if defender != null and is_instance_valid(defender):
		var direction := target - attacker.global_position
		effect.rotation.y = atan2(-direction.x, -direction.z)
	add_child(effect)
	match attack_type:
		"cleave":
			_spawn_slash(effect, red, pale, 0.42, 3.8, -0.7)
			_spawn_slash(effect, red, pale, 0.32, 3.1, 0.75)
			_ring(effect, pale, 2.1, 0.38)
		"slash":
			_spawn_slash(effect, cyan, Color.WHITE, 0.22, 3.3, 0.9)
			_ring(effect, cyan, 1.35, 0.26)
		"dismantle":
			for index in 5:
				_spawn_slash(effect, red, pale, 0.34, 3.4 + index * 0.15, float(index - 2) * 0.48)
			_impact_orb(effect, red, 1.1, 0.5)
			_ring(effect, red, 3.0, 0.55)
		"hand_to_hand":
			_impact_orb(effect, pale, 0.7, 0.24)
			_ring(effect, pale, 1.15, 0.24)
		"hand_to_hand_technique":
			_spawn_slash(effect, Color(0.03, 0.01, 0.02), red, 0.62, 4.2, 0.4)
			_spawn_slash(effect, red, pale, 0.4, 4.8, -0.6)
			_impact_orb(effect, red, 1.8, 0.52)
			_ring(effect, red, 3.3, 0.55)
		"twin_cleave":
			_spawn_slash(effect, red, pale, 0.5, 4.8, 0.65)
			_spawn_slash(effect, red, pale, 0.5, 4.8, -0.65)
			_ring(effect, pale, 2.8, 0.42)
		"cleave_barrage":
			for index in 9:
				_spawn_slash(effect, red, pale, 0.22, 4.5 + float(index % 3) * 0.6, float(index - 4) * 0.24)
			_impact_orb(effect, red, 1.6, 0.55)
		"cleave_cross":
			for index in 4:
				_spawn_slash(effect, red, pale, 0.3, 6.0, float(index) * PI * 0.25)
			_ring(effect, red, 3.8, 0.6)
		"spiral_slash":
			for index in 10:
				_spawn_slash(effect, cyan, Color.WHITE, 0.16, 4.0, float(index) * TAU / 10.0)
			_ring(effect, cyan, 2.5, 0.45)
		"thousand_slash":
			for index in 24:
				_spawn_slash(effect, cyan, Color.WHITE, 0.1, 3.0 + float(index % 5) * 0.7, float(index) * 0.37)
			_ring(effect, cyan, 4.2, 0.65)
		"slash_rain":
			for index in 16:
				var rain := Node3D.new()
				rain.position = Vector3(randf_range(-3.0, 3.0), randf_range(2.0, 6.0), randf_range(-3.0, 3.0))
				effect.add_child(rain)
				_spawn_slash(rain, cyan, Color.WHITE, 0.12, 5.0, randf_range(-0.3, 0.3))
			_impact_orb(effect, cyan, 2.0, 0.6)
		"dismantle_barrage":
			for index in 12:
				_spawn_slash(effect, red, pale, 0.18, 5.5, float(index - 6) * 0.19)
			_impact_orb(effect, red, 2.2, 0.62)
		"dismantle_cross":
			for index in 6:
				_spawn_slash(effect, red, pale, 0.24, 7.0, float(index) * PI / 6.0)
			_ring(effect, red, 4.8, 0.7)
		"dismantle_web":
			for index in 14:
				_spawn_slash(effect, red, pale, 0.14, 6.5, float(index) * TAU / 14.0)
			_ring(effect, red, 5.5, 0.75)
		"dismantle_storm":
			for index in 28:
				_spawn_slash(effect, red, pale, 0.12, 7.5, float(index) * 0.43)
			_impact_orb(effect, red, 2.8, 0.8)
			_ring(effect, red, 6.0, 0.85)
		_:
			_ring(effect, pale, 1.2, 0.3)
	_expire(effect, 0.75)

func spawn_charge_aura(character: BaseCharacter) -> Node3D:
	var aura := Node3D.new()
	aura.name = "PeakChargeAura"
	character.add_child(aura)
	var material := _material(Color(1.0, 0.08, 0.035, 0.72), 4.0)
	for index in 3:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.82
		torus.outer_radius = 1.0
		torus.rings = 20
		torus.ring_segments = 48
		ring.mesh = torus
		ring.material_override = material
		ring.position.y = 0.16 + float(index) * 0.92
		ring.scale = Vector3(1.15 + float(index) * 0.22, 0.06, 1.15 + float(index) * 0.22)
		if index == 1:
			ring.rotation.x = PI * 0.5
		elif index == 2:
			ring.rotation.z = PI * 0.5
		aura.add_child(ring)
	var light := OmniLight3D.new()
	light.name = "ChargeLight"
	light.light_color = Color(1.0, 0.12, 0.04)
	light.light_energy = 2.0
	light.omni_range = 7.0
	light.position.y = 1.4
	aura.add_child(light)
	aura.set_meta("charge_material", material)
	return aura

func update_charge_aura(aura: Node3D, ratio: float, delta: float) -> void:
	if aura == null or not is_instance_valid(aura):
		return
	var charge := clampf(ratio, 0.0, 1.0)
	aura.rotation.y += delta * (1.2 + charge * 5.0)
	var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.018) * 0.035 * charge
	aura.scale = Vector3.ONE * (0.72 + charge * 0.58) * pulse
	var light := aura.get_node("ChargeLight") as OmniLight3D
	if light != null:
		light.light_energy = 2.0 + charge * 9.0
		light.light_color = Color(1.0, 0.12, 0.035).lerp(Color(1.0, 0.88, 0.38), charge)
		light.omni_range = 7.0 + charge * 8.0
	var material := aura.get_meta("charge_material", null) as StandardMaterial3D
	if material != null:
		var charge_color := Color(1.0, 0.12, 0.035).lerp(Color(1.0, 0.9, 0.48), charge)
		material.albedo_color = Color(charge_color.r, charge_color.g, charge_color.b, 0.58 + charge * 0.34)
		material.emission = charge_color
		material.emission_energy_multiplier = 3.5 + charge * 6.0

func clear_charge_aura(aura: Node3D) -> void:
	if aura != null and is_instance_valid(aura):
		aura.queue_free()

func spawn_peak_release(character: BaseCharacter, attack_type: String, power_ratio: float) -> void:
	var release := Node3D.new()
	release.name = "PeakOutputRelease"
	add_child(release)
	release.global_position = character.global_position
	var main_color := Color(1.0, 0.055, 0.025)
	var edge_color := Color(1.0, 0.72, 0.36)
	if attack_type.contains("slash"):
		main_color = Color(0.1, 0.82, 1.0)
		edge_color = Color.WHITE
	elif attack_type == "divine_flame":
		main_color = Color(1.0, 0.16, 0.015)
		edge_color = Color(1.0, 0.92, 0.55)
	elif attack_type.contains("hand_to_hand"):
		main_color = Color(0.65, 0.025, 0.04)
		edge_color = Color(1.0, 0.9, 0.72)
	var output_scale := 1.0 + maxf(0.0, power_ratio - 1.0) * 0.4
	_expanding_ring(release, main_color, 4.5 * output_scale, 0.55)
	_expanding_ring(release, edge_color, 7.5 * output_scale, 0.78)
	_spark_burst(release, Vector3.UP * 1.25, main_color, edge_color, 0.65)
	var strand_material := _material(Color(main_color.r, main_color.g, main_color.b, 0.78), 4.5)
	var core_material := _material(Color(edge_color.r, edge_color.g, edge_color.b, 0.94), 6.5)
	for index in 12:
		var angle := float(index) * TAU / 12.0
		var radius := 0.8 + float(index % 3) * 0.42
		var start := Vector3(cos(angle) * radius, 0.1, sin(angle) * radius)
		var end := start + Vector3(cos(angle) * 0.7, 3.2 + float(index % 4) * 0.65, sin(angle) * 0.7)
		_line_segment(release, start, end, 0.055, strand_material)
		_line_segment(release, start, end, 0.014, core_material)
	var light := OmniLight3D.new()
	light.light_color = edge_color
	light.light_energy = 12.0
	light.omni_range = 18.0
	light.position.y = 2.0
	release.add_child(light)
	var tween := release.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.75)
	tween.parallel().tween_property(strand_material, "albedo_color:a", 0.0, 0.8)
	tween.parallel().tween_property(core_material, "albedo_color:a", 0.0, 0.72)
	_expire(release, 1.0)

func spawn_spiderweb(surface_position: Vector3, radius: float = 7.0, main_color: Color = Color(1.0, 0.055, 0.025), edge_color: Color = Color(1.0, 0.72, 0.36)) -> Node3D:
	var effect := Node3D.new()
	effect.name = "SpiderwebCleave"
	add_child(effect)
	effect.global_position = surface_position
	effect.scale = Vector3(0.18, 1.0, 0.18)
	_surface_web(effect, radius, 16, 4, main_color, edge_color, 1.05)
	var strand_material := _material(Color(main_color.r, main_color.g, main_color.b, 0.74), 2.8)
	var core_material := _material(Color(edge_color.r, edge_color.g, edge_color.b, 0.94), 4.5)
	for index in 12:
		var angle := float(index) * TAU / 12.0 + randf_range(-0.12, 0.12)
		var base_radius := radius * randf_range(0.25, 0.88)
		var start := Vector3(cos(angle) * base_radius, 0.08, sin(angle) * base_radius)
		var elbow := start + Vector3(cos(angle + 0.35) * radius * 0.18, radius * randf_range(0.18, 0.34), sin(angle + 0.35) * radius * 0.18)
		var tip := start + Vector3(cos(angle - 0.28) * radius * randf_range(0.08, 0.3), radius * randf_range(0.38, 0.68), sin(angle - 0.28) * radius * randf_range(0.08, 0.3))
		_line_segment(effect, start, elbow, 0.055, strand_material)
		_line_segment(effect, elbow, tip, 0.04, strand_material)
		_line_segment(effect, start, elbow, 0.012, core_material)
		_line_segment(effect, elbow, tip, 0.01, core_material)
	for index in 5:
		var angle := float(index) * TAU / 5.0 + randf_range(-0.2, 0.2)
		var burst_position := Vector3(cos(angle) * radius * 0.72, 0.12, sin(angle) * radius * 0.72)
		_spark_burst(effect, burst_position, main_color, edge_color, 0.48)
	_expanding_ring(effect, main_color, radius * 1.08, 0.82)
	var light := OmniLight3D.new()
	light.light_color = main_color
	light.light_energy = 7.0
	light.omni_range = radius * 1.5
	light.position.y = 1.1
	effect.add_child(light)
	var tween := effect.create_tween()
	tween.set_parallel(true)
	tween.tween_property(effect, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(strand_material, "albedo_color:a", 0.0, 1.02)
	tween.tween_property(core_material, "albedo_color:a", 0.0, 0.92)
	tween.tween_property(light, "light_energy", 0.0, 1.0)
	_expire(effect, 1.2)
	return effect

func spawn_ranged_dismantle(origin: Vector3, target: Vector3, deflected: bool = false) -> Node3D:
	var effect := Node3D.new()
	effect.name = "DeflectedDismantle" if deflected else "RangedDismantle"
	add_child(effect)
	effect.global_position = origin
	var direction := target - origin
	var distance := maxf(direction.length(), 0.01)
	direction = direction.normalized()
	var endpoint := target
	var travel_time := 0.24
	if deflected:
		endpoint = origin.lerp(target, 0.52) + Vector3.UP * 0.12
		travel_time = 0.12
	var up := Vector3.RIGHT if absf(direction.dot(Vector3.UP)) > 0.98 else Vector3.UP
	var projectile := Node3D.new()
	projectile.name = "AirSlashProjectile"
	effect.add_child(projectile)
	projectile.global_transform = Transform3D(Basis.looking_at(direction, up), origin)
	var streak_material := _material(Color(0.48, 0.025, 0.32, 0.24), 2.2)
	var distortion_material := _material(Color(0.38, 0.06, 0.5, 0.035), 0.8)
	for index in 5:
		var offset := Vector3(float(index - 2) * 0.075, randf_range(-0.09, 0.09), 0.0)
		_line_segment(projectile, offset + Vector3.BACK * 1.7, offset + Vector3.FORWARD * 1.7, 0.022, streak_material)
	var distortion := MeshInstance3D.new()
	var distortion_box := BoxMesh.new()
	distortion_box.size = Vector3(0.42, 0.68, 3.8)
	distortion.mesh = distortion_box
	distortion.material_override = distortion_material
	distortion.position.z = -0.45
	projectile.add_child(distortion)
	var tween := effect.create_tween()
	tween.tween_property(projectile, "global_position", endpoint, travel_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		if is_instance_valid(projectile):
			projectile.queue_free()
		if deflected:
			_spark_burst(effect, endpoint - origin, Color.WHITE, Color(0.32, 0.8, 1.0), 0.48)
			_spawn_ricochets(effect, endpoint - origin, direction)
		else:
			_spawn_body_gashes(effect, target - origin, direction)
	)
	_expire(effect, 0.62 if deflected else 1.0)
	return effect

func spawn_sword_deflection(attacker: BaseCharacter, projectile_origin: Vector3, projectile_target: Vector3) -> void:
	if attacker == null or not is_instance_valid(attacker) or attacker.model_root == null:
		return
	var sword := _make_extermination_sword()
	sword.name = "SwordOfExtermination"
	attacker.model_root.add_child(sword)
	var hand_position := Vector3(0.64, 1.22, -0.32)
	sword.position = hand_position
	var intercept := projectile_origin.lerp(projectile_target, 0.52) + Vector3.UP * 0.12
	var aim := intercept - sword.global_position
	if aim.length_squared() < 0.001:
		aim = -attacker.model_root.global_transform.basis.z
	var sword_up := Vector3.RIGHT if absf(aim.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP
	sword.look_at(sword.global_position + aim, sword_up)
	attacker._play_animation("slash")
	_spark_burst(self, intercept, Color.WHITE, Color(0.32, 0.82, 1.0), 0.5)
	var materials: Array[StandardMaterial3D] = []
	for mesh_node in sword.find_children("*", "MeshInstance3D", true, false):
		var mesh := mesh_node as MeshInstance3D
		var material := mesh.material_override as StandardMaterial3D
		if material != null and not materials.has(material):
			materials.append(material)
	var tween := sword.create_tween()
	tween.set_parallel(true)
	tween.tween_property(sword, "quaternion", sword.quaternion * Quaternion(Vector3.UP, deg_to_rad(-115.0)) * Quaternion(Vector3.RIGHT, deg_to_rad(28.0)), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(sword, "position", hand_position + Vector3(-0.42, 0.18, -0.5), 0.36)
	for material in materials:
		tween.tween_property(material, "albedo_color:a", 0.0, 0.34).set_delay(0.14)
	tween.chain().tween_callback(sword.queue_free)
	_expire(sword, 0.65)

func spawn_environmental_dismantle(position: Vector3, radius: float, height: float = 20.0) -> void:
	var effect := Node3D.new()
	effect.name = "EnvironmentalDismantle"
	add_child(effect)
	effect.global_position = position
	effect.scale = Vector3(0.06, 1.0, 0.06)
	var red := Color(1.0, 0.055, 0.025)
	var pale := Color(1.0, 0.72, 0.36)
	_surface_web(effect, radius, 28, 5, red, pale, 1.5)
	var cut_material := _material(Color(red.r, red.g, red.b, 0.82), 3.2)
	var core_material := _material(Color(pale.r, pale.g, pale.b, 0.9), 4.2)
	for index in 20:
		var angle := float(index) * TAU / 20.0 + randf_range(-0.09, 0.09)
		var ground_radius := radius * randf_range(0.3, 0.9)
		var start := Vector3(cos(angle) * ground_radius, 0.08, sin(angle) * ground_radius)
		var end := start + Vector3(cos(angle + 0.22) * radius * 0.18, height * randf_range(0.55, 1.0), sin(angle + 0.22) * radius * 0.18)
		_line_segment(effect, start, end, 0.09, cut_material)
		_line_segment(effect, start, end, 0.018, core_material)
	for index in 10:
		var angle := float(index) * TAU / 10.0
		var next_angle := angle + TAU / 10.0
		var start := Vector3(cos(angle) * radius * 0.72, height * 0.68, sin(angle) * radius * 0.72)
		var end := Vector3(cos(next_angle) * radius * 0.72, height * randf_range(0.82, 1.05), sin(next_angle) * radius * 0.72)
		_line_segment(effect, start, end, 0.07, cut_material)
	var fragment_material := StandardMaterial3D.new()
	fragment_material.albedo_color = Color(0.19, 0.17, 0.18, 0.92)
	fragment_material.roughness = 0.95
	fragment_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var fragment_box := BoxMesh.new()
	fragment_box.size = Vector3.ONE
	for index in 36:
		var fragment := MeshInstance3D.new()
		fragment.mesh = fragment_box
		fragment.material_override = fragment_material
		var angle := randf() * TAU
		var fragment_radius := radius * sqrt(randf()) * 0.48
		fragment.position = Vector3(cos(angle) * fragment_radius, randf_range(height * 0.25, height), sin(angle) * fragment_radius)
		fragment.scale = Vector3(randf_range(0.18, 0.75), randf_range(0.3, 1.5), randf_range(0.16, 0.65))
		fragment.rotation = Vector3(randf() * PI, randf() * PI, randf() * PI)
		effect.add_child(fragment)
		var fall := fragment.create_tween()
		fall.set_parallel(true)
		fall.tween_property(fragment, "position", Vector3(fragment.position.x * 1.4, 0.12, fragment.position.z * 1.4), randf_range(1.1, 1.55)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(fragment, "rotation", fragment.rotation + Vector3(randf_range(2.0, 6.0), randf_range(2.0, 6.0), randf_range(2.0, 6.0)), 1.4)
	var light := OmniLight3D.new()
	light.light_color = red
	light.light_energy = 8.0
	light.omni_range = radius * 1.4
	light.position.y = 2.0
	effect.add_child(light)
	var tween := effect.create_tween()
	tween.set_parallel(true)
	tween.tween_property(effect, "scale", Vector3.ONE, 0.46).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.tween_property(cut_material, "albedo_color:a", 0.0, 1.5)
	tween.tween_property(core_material, "albedo_color:a", 0.0, 1.35)
	tween.tween_property(fragment_material, "albedo_color:a", 0.0, 1.7).set_delay(0.25)
	tween.tween_property(light, "light_energy", 0.0, 1.6)
	spawn_dust_cloud(position + Vector3.UP * 0.1, 1.6, 120)
	_expire(effect, 2.0)

func spawn_domain_cleave_rain(character: BaseCharacter, radius: float = 140.0) -> Node3D:
	var effect := Node3D.new()
	effect.name = "DomainCleaveRain"
	add_child(effect)
	effect.global_position = Vector3(character.global_position.x, 0.0, character.global_position.z)
	var red := Color(1.0, 0.055, 0.025)
	var pale := Color(1.0, 0.72, 0.36)
	for index in 14:
		var angle := float(index) * TAU / 14.0 + randf_range(-0.16, 0.16)
		var distance := sqrt(randf()) * radius * 0.92
		var slash_height := randf_range(13.0, 25.0)
		var reset_height := randf_range(24.0, 39.0)
		var slash_root := Node3D.new()
		slash_root.position = Vector3(cos(angle) * distance, reset_height, sin(angle) * distance)
		slash_root.rotation = Vector3(randf_range(-0.08, 0.08), randf() * TAU, randf_range(-0.2, 0.2))
		effect.add_child(slash_root)
		var slash_material := _material(Color(red.r, red.g, red.b, 0.78), 3.4)
		var core_material := _material(Color(pale.r, pale.g, pale.b, 0.94), 4.8)
		var slash := MeshInstance3D.new()
		var slash_box := BoxMesh.new()
		slash_box.size = Vector3(randf_range(0.14, 0.28), slash_height, 0.035)
		slash.mesh = slash_box
		slash.material_override = slash_material
		slash.position.y = slash_height * 0.5
		slash_root.add_child(slash)
		var core := MeshInstance3D.new()
		var core_box := BoxMesh.new()
		core_box.size = Vector3(0.035, slash_height * 1.015, 0.045)
		core.mesh = core_box
		core.material_override = core_material
		core.position.y = slash_height * 0.5
		slash_root.add_child(core)
		var rain_tween := slash_root.create_tween()
		rain_tween.tween_interval(randf_range(0.0, 2.2))
		rain_tween.tween_property(slash_root, "position:y", -slash_height * 0.2, randf_range(0.48, 0.82)).from(reset_height).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		rain_tween.tween_property(slash_material, "albedo_color:a", 0.0, 0.16)
		rain_tween.tween_property(core_material, "albedo_color:a", 0.0, 0.13)
		rain_tween.tween_callback(func() -> void:
			slash_root.position.y = reset_height + randf_range(0.0, 7.0)
			slash_material.albedo_color.a = 0.78
			core_material.albedo_color.a = 0.94
		)
		rain_tween.set_loops()
	for ring_radius in [radius * 0.28, radius * 0.58, radius * 0.94]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = ring_radius - 0.22
		torus.outer_radius = ring_radius
		torus.rings = 24
		torus.ring_segments = 96
		ring.mesh = torus
		var ring_material := _material(Color(red.r, red.g, red.b, 0.46), 2.8)
		ring.material_override = ring_material
		ring.position.y = 0.12
		ring.scale.y = 0.025
		effect.add_child(ring)
		var pulse := ring.create_tween()
		pulse.tween_property(ring, "scale", Vector3(1.025, 0.02, 1.025), 1.8)
		pulse.tween_property(ring, "scale", Vector3(1.0, 0.025, 1.0), 1.8)
		pulse.set_loops()
	var light := OmniLight3D.new()
	light.name = "DomainRedLight"
	light.light_color = red
	light.light_energy = 6.0
	light.omni_range = radius * 0.8
	light.position.y = 8.0
	effect.add_child(light)
	var light_pulse := light.create_tween()
	light_pulse.tween_property(light, "light_energy", 4.2, 1.4)
	light_pulse.tween_property(light, "light_energy", 6.0, 1.4)
	light_pulse.set_loops()
	_expire(effect, 21.0)
	return effect

func spawn_domain_dismantle_wave(center: Vector3, radius: float = 140.0) -> void:
	var effect := Node3D.new()
	effect.name = "DomainDismantleWave"
	add_child(effect)
	effect.global_position = center
	effect.scale = Vector3(0.04, 1.0, 0.04)
	var red := Color(1.0, 0.055, 0.025)
	var pale := Color(1.0, 0.72, 0.36)
	_surface_web(effect, radius, 32, 5, red, pale, 1.45)
	_expanding_ring(effect, pale, radius * 1.06, 1.25)
	var tween := effect.create_tween()
	tween.tween_property(effect, "scale", Vector3.ONE, 1.05).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	spawn_dust_cloud(center + Vector3.UP * 0.1, 1.6, 140)
	for index in 5:
		var angle := float(index) * TAU / 5.0
		spawn_dust_cloud(center + Vector3(cos(angle) * radius * 0.68, 0.1, sin(angle) * radius * 0.68), 1.4, 35)
	_expire(effect, 1.8)

func spawn_divine_flame(origin: Vector3, target: Vector3) -> void:
	var arrow := Node3D.new()
	arrow.name = "DivineFlameArrow"
	add_child(arrow)
	var direction := target - origin
	if direction.length_squared() < 0.001:
		direction = Vector3.FORWARD
	var up := Vector3.RIGHT if absf(direction.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP
	arrow.global_transform = Transform3D(Basis.looking_at(direction, up), origin)
	var orange := Color(1.0, 0.18, 0.015)
	var gold := Color(1.0, 0.68, 0.08)
	var white := Color(1.0, 0.96, 0.78)
	var outer_material := _material(Color(orange.r, orange.g, orange.b, 0.62), 4.5)
	var middle_material := _material(Color(gold.r, gold.g, gold.b, 0.76), 5.5)
	var core_material := _material(Color(white.r, white.g, white.b, 0.94), 7.0)
	var head := MeshInstance3D.new()
	var head_cylinder := CylinderMesh.new()
	head_cylinder.top_radius = 0.0
	head_cylinder.bottom_radius = 0.58
	head_cylinder.height = 2.5
	head_cylinder.radial_segments = 20
	head.mesh = head_cylinder
	head.material_override = outer_material
	head.rotation.x = -PI * 0.5
	head.position.z = -0.72
	arrow.add_child(head)
	var inner_head := MeshInstance3D.new()
	var inner_cylinder := CylinderMesh.new()
	inner_cylinder.top_radius = 0.0
	inner_cylinder.bottom_radius = 0.3
	inner_cylinder.height = 2.15
	inner_cylinder.radial_segments = 16
	inner_head.mesh = inner_cylinder
	inner_head.material_override = core_material
	inner_head.rotation.x = -PI * 0.5
	inner_head.position.z = -0.55
	arrow.add_child(inner_head)
	var shaft := MeshInstance3D.new()
	var shaft_cylinder := CylinderMesh.new()
	shaft_cylinder.top_radius = 0.1
	shaft_cylinder.bottom_radius = 0.14
	shaft_cylinder.height = 2.0
	shaft_cylinder.radial_segments = 12
	shaft.mesh = shaft_cylinder
	shaft.material_override = middle_material
	shaft.rotation.x = -PI * 0.5
	shaft.position.z = 0.75
	arrow.add_child(shaft)
	var trail := Node3D.new()
	arrow.add_child(trail)
	var trail_layers: Array[Dictionary] = [
		{"radius": 0.5, "length": 7.5, "offset": 4.45, "material": outer_material},
		{"radius": 0.31, "length": 5.8, "offset": 3.55, "material": middle_material},
		{"radius": 0.15, "length": 3.6, "offset": 2.45, "material": core_material}
	]
	for config: Dictionary in trail_layers:
		var flame := MeshInstance3D.new()
		var flame_cylinder := CylinderMesh.new()
		flame_cylinder.top_radius = float(config.radius)
		flame_cylinder.bottom_radius = 0.015
		flame_cylinder.height = float(config.length)
		flame_cylinder.radial_segments = 16
		flame.mesh = flame_cylinder
		flame.material_override = config.material as StandardMaterial3D
		flame.rotation.x = -PI * 0.5
		flame.position.z = float(config.offset)
		trail.add_child(flame)
	var flicker := trail.create_tween()
	flicker.tween_property(trail, "scale", Vector3(1.18, 0.86, 1.04), 0.075)
	flicker.tween_property(trail, "scale", Vector3(0.88, 1.14, 0.97), 0.07)
	flicker.set_loops()
	_spawn_fire_particles(arrow, 80, 0.5, 8.0, orange, false, true)
	var light := OmniLight3D.new()
	light.light_color = gold
	light.light_energy = 9.0
	light.omni_range = 13.0
	arrow.add_child(light)
	var tween := arrow.create_tween()
	tween.tween_property(arrow, "global_position", target, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		if is_instance_valid(arrow):
			arrow.queue_free()
		_spawn_flame_explosion(target)
	)
	_expire(arrow, 1.05)

func spawn_dust_cloud(position: Vector3, duration: float = 1.6, amount: int = 120) -> void:
	_spawn_ash_cloud(position, duration, amount)

func _make_extermination_sword() -> Node3D:
	var sword := Node3D.new()
	var silver := StandardMaterial3D.new()
	silver.albedo_color = Color(0.82, 0.88, 0.96)
	silver.metallic = 0.88
	silver.roughness = 0.19
	silver.emission_enabled = true
	silver.emission = Color(0.68, 0.8, 1.0)
	silver.emission_energy_multiplier = 0.65
	silver.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var bright := StandardMaterial3D.new()
	bright.albedo_color = Color.WHITE
	bright.emission_enabled = true
	bright.emission = Color(0.78, 0.9, 1.0)
	bright.emission_energy_multiplier = 2.2
	bright.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.035, 0.025, 0.045)
	dark.metallic = 0.55
	dark.roughness = 0.62
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var wrap := StandardMaterial3D.new()
	wrap.albedo_color = Color(0.12, 0.015, 0.025)
	wrap.roughness = 0.85
	wrap.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var blade := MeshInstance3D.new()
	var blade_box := BoxMesh.new()
	blade_box.size = Vector3(0.12, 0.045, 2.9)
	blade.mesh = blade_box
	blade.material_override = silver
	blade.position.z = -1.65
	sword.add_child(blade)
	var edge := MeshInstance3D.new()
	var edge_box := BoxMesh.new()
	edge_box.size = Vector3(0.018, 0.055, 2.86)
	edge.mesh = edge_box
	edge.material_override = bright
	edge.position = Vector3(0.065, 0.0, -1.64)
	sword.add_child(edge)
	var tip := MeshInstance3D.new()
	var tip_cylinder := CylinderMesh.new()
	tip_cylinder.top_radius = 0.0
	tip_cylinder.bottom_radius = 0.085
	tip_cylinder.height = 0.45
	tip_cylinder.radial_segments = 4
	tip.mesh = tip_cylinder
	tip.material_override = silver
	tip.rotation.x = -PI * 0.5
	tip.position.z = -3.325
	sword.add_child(tip)
	var guard := MeshInstance3D.new()
	var guard_box := BoxMesh.new()
	guard_box.size = Vector3(0.8, 0.11, 0.14)
	guard.mesh = guard_box
	guard.material_override = dark
	guard.position.z = -0.12
	sword.add_child(guard)
	var grip := MeshInstance3D.new()
	var grip_cylinder := CylinderMesh.new()
	grip_cylinder.top_radius = 0.07
	grip_cylinder.bottom_radius = 0.075
	grip_cylinder.height = 0.52
	grip_cylinder.radial_segments = 10
	grip.mesh = grip_cylinder
	grip.material_override = dark
	grip.rotation.x = PI * 0.5
	grip.position.z = 0.24
	sword.add_child(grip)
	for index in 7:
		var binding := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.069
		torus.outer_radius = 0.088
		torus.rings = 8
		torus.ring_segments = 12
		binding.mesh = torus
		binding.material_override = wrap
		binding.rotation.x = PI * 0.5
		binding.position.z = 0.015 + float(index) * 0.075
		sword.add_child(binding)
	var pommel := MeshInstance3D.new()
	var pommel_sphere := SphereMesh.new()
	pommel_sphere.radius = 0.12
	pommel_sphere.height = 0.24
	pommel_sphere.radial_segments = 12
	pommel_sphere.rings = 6
	pommel.mesh = pommel_sphere
	pommel.material_override = dark
	pommel.position.z = 0.56
	sword.add_child(pommel)
	return sword

func _spawn_body_gashes(parent: Node3D, position: Vector3, facing: Vector3) -> void:
	var impact := Node3D.new()
	impact.name = "DismantleGashes"
	impact.position = position
	var flat_facing := Vector3(facing.x, 0.0, facing.z)
	if flat_facing.length_squared() > 0.001:
		impact.rotation.y = atan2(-flat_facing.x, -flat_facing.z)
	parent.add_child(impact)
	var dark_material := StandardMaterial3D.new()
	dark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark_material.albedo_color = Color(0.055, 0.002, 0.009, 0.96)
	dark_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var red_material := _material(Color(1.0, 0.025, 0.015, 0.96), 4.2)
	var edge_material := _material(Color(1.0, 0.58, 0.3, 0.9), 5.0)
	for index in 6:
		var angle := randf_range(-0.82, 0.82)
		var gash := MeshInstance3D.new()
		var gash_box := BoxMesh.new()
		gash_box.size = Vector3(0.3, randf_range(3.1, 4.0), 0.07)
		gash.mesh = gash_box
		gash.material_override = dark_material
		gash.position = Vector3(float(index - 2.5) * 0.31, randf_range(1.2, 1.5), randf_range(-0.18, 0.18))
		gash.rotation.z = angle
		impact.add_child(gash)
		var core := MeshInstance3D.new()
		var core_box := BoxMesh.new()
		core_box.size = Vector3(0.055, gash_box.size.y * 1.01, 0.085)
		core.mesh = core_box
		core.material_override = red_material
		core.position = gash.position + Vector3(0.0, 0.0, -0.015)
		core.rotation.z = angle
		impact.add_child(core)
		var edge := MeshInstance3D.new()
		var edge_box := BoxMesh.new()
		edge_box.size = Vector3(0.012, core_box.size.y, 0.09)
		edge.mesh = edge_box
		edge.material_override = edge_material
		edge.position = core.position + Vector3(0.1, 0.0, -0.005)
		edge.rotation.z = angle
		impact.add_child(edge)
	var tween := impact.create_tween()
	tween.set_parallel(true)
	tween.tween_property(dark_material, "albedo_color:a", 0.0, 0.7)
	tween.tween_property(red_material, "albedo_color:a", 0.0, 0.62)
	tween.tween_property(edge_material, "albedo_color:a", 0.0, 0.58)
	tween.tween_property(impact, "scale", Vector3(1.08, 1.04, 1.08), 0.18).from(Vector3(0.72, 0.9, 0.72))

func _spawn_ricochets(parent: Node3D, position: Vector3, incoming: Vector3) -> void:
	for index in 7:
		var angle := float(index) * TAU / 7.0
		var direction := (incoming.bounce(Vector3.UP) * 0.45 + Vector3(cos(angle), randf_range(0.15, 0.85), sin(angle))).normalized()
		var streak := Node3D.new()
		streak.position = position
		var up := Vector3.RIGHT if absf(direction.dot(Vector3.UP)) > 0.98 else Vector3.UP
		streak.basis = Basis.looking_at(direction, up)
		parent.add_child(streak)
		var material := _material(Color(0.72, 0.9, 1.0, 0.92) if index % 2 == 0 else Color.WHITE, 6.0)
		_line_segment(streak, Vector3(0.0, 0.0, 1.4), Vector3(0.0, 0.0, -2.4), 0.035, material)
		var tween := streak.create_tween()
		tween.set_parallel(true)
		tween.tween_property(streak, "position", position + direction * randf_range(6.0, 10.0), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(material, "albedo_color:a", 0.0, 0.27)
		tween.chain().tween_callback(streak.queue_free)

func _spark_burst(parent: Node3D, position: Vector3, main_color: Color, edge_color: Color, duration: float) -> Node3D:
	var burst := Node3D.new()
	burst.name = "ImpactSparks"
	burst.position = position
	parent.add_child(burst)
	var main_material := _material(Color(main_color.r, main_color.g, main_color.b, 0.96), 5.5)
	var edge_material := _material(Color(edge_color.r, edge_color.g, edge_color.b, 0.98), 7.0)
	for index in 10:
		var angle := float(index) * TAU / 10.0
		var direction := Vector3(cos(angle), randf_range(-0.15, 1.0), sin(angle)).normalized()
		var length := randf_range(0.8, 1.8)
		_line_segment(burst, direction * 0.12, direction * length, 0.035, main_material)
		_line_segment(burst, direction * 0.12, direction * length * 0.82, 0.012, edge_material)
	_line_segment(burst, Vector3(-1.15, 0.0, 0.0), Vector3(1.15, 0.0, 0.0), 0.045, edge_material)
	_line_segment(burst, Vector3(0.0, -1.15, 0.0), Vector3(0.0, 1.15, 0.0), 0.045, edge_material)
	_line_segment(burst, Vector3(-0.8, -0.8, 0.0), Vector3(0.8, 0.8, 0.0), 0.03, main_material)
	_line_segment(burst, Vector3(-0.8, 0.8, 0.0), Vector3(0.8, -0.8, 0.0), 0.03, main_material)
	var core := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.17
	sphere.height = 0.34
	sphere.radial_segments = 12
	sphere.rings = 6
	core.mesh = sphere
	core.material_override = edge_material
	burst.add_child(core)
	var light := OmniLight3D.new()
	light.light_color = edge_color
	light.light_energy = 4.5
	light.omni_range = 5.0
	burst.add_child(light)
	var tween := burst.create_tween()
	tween.set_parallel(true)
	tween.tween_property(burst, "scale", Vector3.ONE * 1.25, duration * 0.45).from(Vector3.ONE * 0.25)
	tween.tween_property(main_material, "albedo_color:a", 0.0, duration)
	tween.tween_property(edge_material, "albedo_color:a", 0.0, duration * 0.9)
	tween.tween_property(light, "light_energy", 0.0, duration * 0.55)
	_expire(burst, duration + 0.1)
	return burst

func _surface_web(parent: Node3D, radius: float, ray_count: int, ring_count: int, main_color: Color, edge_color: Color, duration: float) -> Node3D:
	var web := Node3D.new()
	web.name = "RadialSlashWeb"
	web.scale = Vector3(0.12, 1.0, 0.12)
	parent.add_child(web)
	var main_material := _material(Color(main_color.r, main_color.g, main_color.b, 0.84), 3.2)
	var core_material := _material(Color(edge_color.r, edge_color.g, edge_color.b, 0.94), 4.6)
	var ray_width := clampf(radius * 0.009, 0.045, 0.34)
	var ring_width := clampf(radius * 0.006, 0.035, 0.24)
	for index in ray_count:
		var angle := float(index) * TAU / float(ray_count) + randf_range(-0.055, 0.055)
		var start := Vector3(cos(angle) * radius * 0.06, 0.055, sin(angle) * radius * 0.06)
		var end := Vector3(cos(angle) * radius * randf_range(0.92, 1.04), 0.055, sin(angle) * radius * randf_range(0.92, 1.04))
		_line_segment(web, start, end, ray_width, main_material)
		_line_segment(web, start, end, ray_width * 0.22, core_material)
	for ring_index in ring_count:
		var ring_radius := radius * (0.2 + float(ring_index) * 0.2)
		var segment_count := 22 + ring_index * 4
		var points: Array[Vector3] = []
		for point_index in segment_count + 1:
			var angle := float(point_index) * TAU / float(segment_count)
			var jagged_radius := ring_radius * randf_range(0.9, 1.1)
			points.append(Vector3(cos(angle) * jagged_radius, 0.065, sin(angle) * jagged_radius))
		for point_index in segment_count:
			_line_segment(web, points[point_index], points[point_index + 1], ring_width, main_material)
			_line_segment(web, points[point_index], points[point_index + 1], ring_width * 0.22, core_material)
	var tween := web.create_tween()
	tween.set_parallel(true)
	tween.tween_property(web, "scale", Vector3.ONE, minf(0.4, duration * 0.38)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(main_material, "albedo_color:a", 0.0, duration)
	tween.tween_property(core_material, "albedo_color:a", 0.0, duration * 0.9)
	return web

func _expanding_ring(parent: Node3D, color: Color, radius: float, duration: float) -> MeshInstance3D:
	var safe_radius := maxf(radius, 0.1)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	var thickness := clampf(safe_radius * 0.012, 0.02, 0.45)
	torus.inner_radius = 1.0 - thickness / safe_radius
	torus.outer_radius = 1.0
	torus.rings = 24
	torus.ring_segments = 96
	ring.mesh = torus
	var material := _material(Color(color.r, color.g, color.b, 0.88), 4.0)
	ring.material_override = material
	ring.position.y = 0.09
	ring.scale = Vector3(maxf(safe_radius * 0.06, 0.1), 0.02, maxf(safe_radius * 0.06, 0.1))
	parent.add_child(ring)
	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3(safe_radius * 1.12, 0.018, safe_radius * 1.12), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "albedo_color:a", 0.0, duration)
	tween.chain().tween_callback(ring.queue_free)
	return ring

func _line_segment(parent: Node3D, start: Vector3, end: Vector3, width: float, material: StandardMaterial3D) -> MeshInstance3D:
	var delta := end - start
	var length := delta.length()
	if length <= 0.001:
		return null
	var segment := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, maxf(width * 0.45, 0.008), length)
	segment.mesh = box
	segment.material_override = material
	segment.position = (start + end) * 0.5
	var up := Vector3.RIGHT if absf(delta.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP
	segment.basis = Basis.looking_at(delta, up)
	parent.add_child(segment)
	return segment

func _spawn_fire_particles(parent: Node3D, amount: int, lifetime: float, speed: float, color: Color, one_shot: bool, local: bool = false) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = lifetime
	particles.one_shot = one_shot
	particles.explosiveness = 0.9 if one_shot else 0.0
	particles.local_coords = local
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.3 if local else 1.8
	process.direction = Vector3.BACK if local else Vector3.UP
	process.spread = 30.0 if local else 180.0
	process.initial_velocity_min = speed * 0.55
	process.initial_velocity_max = speed
	process.gravity = Vector3(0.0, 0.8, 0.0) if local else Vector3(0.0, -2.5, 0.0)
	process.scale_min = 0.12 if local else 0.22
	process.scale_max = 0.58 if local else 1.15
	process.color = Color(color.r, color.g, color.b, 0.88)
	particles.process_material = process
	parent.add_child(particles)
	particles.emitting = true
	return particles

func _spawn_flame_explosion(position: Vector3) -> void:
	var explosion := Node3D.new()
	explosion.name = "DivineFlameExplosion"
	add_child(explosion)
	explosion.global_position = position
	var orange := Color(1.0, 0.16, 0.01)
	var gold := Color(1.0, 0.65, 0.06)
	var white := Color(1.0, 0.96, 0.76)
	var fire_material := _material(Color(orange.r, orange.g, orange.b, 0.68), 5.5)
	var core_material := _material(Color(white.r, white.g, white.b, 0.9), 8.0)
	var fireball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 5.0
	sphere.height = 10.0
	sphere.radial_segments = 28
	sphere.rings = 14
	fireball.mesh = sphere
	fireball.material_override = fire_material
	fireball.position.y = 2.2
	fireball.scale = Vector3.ONE * 0.08
	explosion.add_child(fireball)
	var core := MeshInstance3D.new()
	var core_sphere := SphereMesh.new()
	core_sphere.radius = 2.3
	core_sphere.height = 4.6
	core_sphere.radial_segments = 20
	core_sphere.rings = 10
	core.mesh = core_sphere
	core.material_override = core_material
	core.position.y = 1.2
	core.scale = Vector3.ONE * 0.1
	explosion.add_child(core)
	_expanding_ring(explosion, orange, 12.0, 0.9)
	_expanding_ring(explosion, gold, 17.0, 1.25)
	_spawn_fire_particles(explosion, 180, 1.35, 13.0, orange, true)
	for index in 12:
		var pillar_height := randf_range(4.0, 10.0)
		var angle := float(index) * TAU / 12.0 + randf_range(-0.18, 0.18)
		var distance := randf_range(0.8, 5.8)
		var pillar_material := _material(Color(gold.r, gold.g, gold.b, 0.7) if index % 2 == 0 else Color(orange.r, orange.g, orange.b, 0.66), 4.8)
		var pillar := MeshInstance3D.new()
		var pillar_cylinder := CylinderMesh.new()
		pillar_cylinder.top_radius = randf_range(0.08, 0.24)
		pillar_cylinder.bottom_radius = randf_range(0.4, 0.85)
		pillar_cylinder.height = pillar_height
		pillar_cylinder.radial_segments = 12
		pillar.mesh = pillar_cylinder
		pillar.material_override = pillar_material
		pillar.position = Vector3(cos(angle) * distance, pillar_height * 0.5, sin(angle) * distance)
		pillar.scale = Vector3(0.3, 0.05, 0.3)
		explosion.add_child(pillar)
		var pillar_tween := pillar.create_tween()
		pillar_tween.set_parallel(true)
		pillar_tween.tween_property(pillar, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pillar_tween.tween_property(pillar_material, "albedo_color:a", 0.0, randf_range(1.8, 2.5)).set_delay(0.2)
		pillar_tween.tween_property(pillar, "rotation:z", randf_range(-0.16, 0.16), 1.8)
	var light := OmniLight3D.new()
	light.light_color = gold
	light.light_energy = 24.0
	light.omni_range = 36.0
	light.position.y = 3.0
	explosion.add_child(light)
	var tween := explosion.create_tween()
	tween.set_parallel(true)
	tween.tween_property(fireball, "scale", Vector3.ONE * 2.1, 0.68).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.tween_property(core, "scale", Vector3.ONE * 1.8, 0.42).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.tween_property(fire_material, "albedo_color:a", 0.0, 0.82)
	tween.tween_property(core_material, "albedo_color:a", 0.0, 0.5)
	tween.tween_property(light, "light_energy", 0.0, 1.5)
	_expire(explosion, 3.1)

func spawn_infusion(character: BaseCharacter) -> void:
	var aura := Node3D.new()
	aura.name = "CursedTechniqueInfusion"
	aura.position = character.global_position
	add_child(aura)
	var ring := _make_ring(aura, Color(0.95, 0.025, 0.05), 1.8, 0.12)
	ring.position.y = 0.18
	var upper := _make_ring(aura, Color(1.0, 0.18, 0.08), 1.25, 0.08)
	upper.position.y = 2.1
	upper.rotation.x = PI * 0.5
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.025, 0.035)
	light.light_energy = 3.5
	light.omni_range = 7.0
	light.position.y = 1.4
	aura.add_child(light)
	var tween := create_tween()
	tween.tween_property(aura, "scale", Vector3.ONE * 1.25, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_expire(aura, 8.2)

func spawn_rct(character: BaseCharacter, brain_only: bool) -> void:
	var duration := 3.4 if brain_only else 4.4
	var color := Color(0.2, 0.95, 0.72) if not brain_only else Color(0.35, 0.78, 1.0)
	var aura := Node3D.new()
	aura.name = "BrainRCT" if brain_only else "BodyRCT"
	character.add_child(aura)
	var center_height := 2.35 if brain_only else 1.2
	var core := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.72 if brain_only else 1.0
	sphere.height = sphere.radius * 2.0
	sphere.radial_segments = 24
	sphere.rings = 12
	core.mesh = sphere
	var core_material := _material(Color(color.r, color.g, color.b, 0.18), 3.0)
	core.material_override = core_material
	core.position.y = center_height
	core.scale = Vector3(1.0, 1.45, 1.0) if not brain_only else Vector3.ONE
	aura.add_child(core)
	for ring_index in 2:
		var ring := _make_ring(aura, Color(color.r, color.g, color.b, 0.75), 1.15 + ring_index * 0.45, 0.07)
		ring.position.y = 0.18 if ring_index == 0 else center_height
		if ring_index == 1:
			ring.rotation.x = PI * 0.5 if brain_only else PI * 0.12
	for index in 12:
		var particle := Node3D.new()
		var particle_material := _material(color, 2.2)
		var horizontal := MeshInstance3D.new()
		var horizontal_box := BoxMesh.new()
		horizontal_box.size = Vector3(0.24, 0.035, 0.035)
		horizontal.mesh = horizontal_box
		horizontal.material_override = particle_material
		particle.add_child(horizontal)
		var vertical := MeshInstance3D.new()
		var vertical_box := BoxMesh.new()
		vertical_box.size = Vector3(0.035, 0.24, 0.035)
		vertical.mesh = vertical_box
		vertical.material_override = particle_material
		particle.add_child(vertical)
		var angle := float(index) * TAU / 12.0
		particle.position = Vector3(cos(angle) * 1.35, 0.45 if brain_only else 0.2, sin(angle) * 1.35)
		aura.add_child(particle)
		var rise := create_tween()
		rise.set_parallel(true)
		rise.tween_property(particle, "position:y", particle.position.y + 2.2, 1.1 + float(index % 3) * 0.18)
		rise.tween_property(particle, "rotation:y", angle + PI, 1.4)
		rise.tween_property(particle_material, "albedo_color:a", 0.0, 1.1 + float(index % 3) * 0.18)
		rise.chain().tween_callback(particle.queue_free)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 4.0
	light.omni_range = 6.0
	light.position.y = center_height
	aura.add_child(light)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(aura, "scale", Vector3.ONE, 0.35).from(Vector3.ONE * 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(core_material, "albedo_color:a", 0.0, duration)
	_expire(aura, duration)

func spawn_fuga(character: BaseCharacter) -> void:
	var forward := -character.model_root.global_transform.basis.z
	for index in 8:
		var trail := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.12 + index * 0.015, 1.2, 2.2)
		trail.mesh = box
		var material := _material(Color(1.0, 0.18, 0.035), 2.8)
		trail.material_override = material
		trail.position = character.global_position - forward * (0.8 + index * 0.7)
		trail.position.y = 1.2 + randf_range(-0.15, 0.15)
		trail.rotation.y = atan2(-forward.x, -forward.z)
		add_child(trail)
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(trail, "position", trail.position - forward * 3.0, 0.55 + index * 0.04)
		tween.tween_property(material, "albedo_color:a", 0.0, 0.55 + index * 0.04)
		tween.chain().tween_callback(trail.queue_free)

func spawn_domain_formation(center: Vector3) -> Node3D:
	var formation := Node3D.new()
	formation.name = "MalevolentShrineFormation"
	add_child(formation)
	formation.global_position = center
	var red := Color(1.0, 0.035, 0.02)
	var pale := Color(1.0, 0.62, 0.28)
	var ring_radii := [12.0, 30.0, 62.0, 100.0, 140.0]
	for index in ring_radii.size():
		var radius := float(ring_radii[index])
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		var thickness := clampf(radius * 0.012, 0.08, 0.65)
		torus.inner_radius = radius - thickness
		torus.outer_radius = radius
		torus.rings = 24
		torus.ring_segments = 96
		ring.mesh = torus
		var ring_material := _material(Color(pale.r, pale.g, pale.b, 0.86), 4.2)
		ring.material_override = ring_material
		ring.position.y = 0.16 + index * 0.08
		ring.scale = Vector3(0.02, 0.02, 0.02)
		formation.add_child(ring)
		var ring_tween := ring.create_tween()
		ring_tween.set_parallel(true)
		ring_tween.tween_property(ring, "scale", Vector3(1.0, 0.018, 1.0), 1.25 + index * 0.18).set_delay(index * 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		ring_tween.tween_property(ring_material, "albedo_color:a", 0.0, 1.4).set_delay(3.5 + index * 0.18)
		ring_tween.chain().tween_callback(ring.queue_free)
	for index in 42:
		var angle := float(index) * TAU / 42.0 + randf_range(-0.09, 0.09)
		var distance := randf_range(10.0, 132.0)
		var height := randf_range(8.0, 38.0)
		var pillar_root := Node3D.new()
		pillar_root.position = Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
		pillar_root.rotation.y = -angle
		formation.add_child(pillar_root)
		var pillar := MeshInstance3D.new()
		var pillar_box := BoxMesh.new()
		pillar_box.size = Vector3(randf_range(0.1, 0.28), height, randf_range(0.1, 0.28))
		pillar.mesh = pillar_box
		var pillar_material := _material(Color(red.r, red.g, red.b, randf_range(0.45, 0.85)), 3.8)
		pillar.material_override = pillar_material
		pillar.position.y = height * 0.5
		pillar.scale.y = 0.01
		pillar_root.add_child(pillar)
		var pillar_tween := pillar.create_tween()
		pillar_tween.set_parallel(true)
		pillar_tween.tween_property(pillar, "scale:y", 1.0, randf_range(0.65, 1.25)).set_delay(randf_range(0.0, 0.65)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		pillar_tween.tween_property(pillar_material, "albedo_color:a", 0.0, 1.1).set_delay(randf_range(2.7, 3.8))
		pillar_tween.chain().tween_callback(pillar_root.queue_free)
	for index in 56:
		var angle := float(index) * TAU / 56.0
		var distance := randf_range(14.0, 128.0)
		var height := randf_range(5.0, 42.0)
		var tangent := Vector3(-sin(angle), 0.0, cos(angle))
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		var start := radial * distance + Vector3.UP * height
		var end := start + tangent * randf_range(4.0, 11.0) + Vector3.UP * randf_range(-5.0, 5.0)
		var strand_material := _material(Color(pale.r, pale.g, pale.b, randf_range(0.35, 0.8)), 4.5)
		var strand := _line_segment(formation, start, end, randf_range(0.05, 0.14), strand_material)
		var strand_tween := strand.create_tween()
		strand_tween.tween_interval(randf_range(0.3, 1.8))
		strand_tween.tween_property(strand_material, "albedo_color:a", 0.0, 1.0)
		strand_tween.tween_callback(strand.queue_free)
	var dome := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 140.0
	sphere.height = 196.0
	sphere.radial_segments = 64
	sphere.rings = 24
	dome.mesh = sphere
	var dome_material := _material(Color(0.48, 0.005, 0.018, 0.07), 1.4)
	dome_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	dome.material_override = dome_material
	dome.position.y = -12.0
	dome.scale = Vector3(0.02, 0.01, 0.02)
	formation.add_child(dome)
	var dome_tween := dome.create_tween()
	dome_tween.set_parallel(true)
	dome_tween.tween_property(dome, "scale", Vector3(1.0, 0.34, 1.0), 2.25).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	dome_tween.tween_property(dome_material, "albedo_color:a", 0.0, 1.6).set_delay(3.8)
	var particles := _spawn_fire_particles(formation, 220, 3.0, 16.0, red, true)
	var particle_process := particles.process_material as ParticleProcessMaterial
	particle_process.emission_sphere_radius = 132.0
	var light := OmniLight3D.new()
	light.light_color = red
	light.light_energy = 14.0
	light.omni_range = 195.0
	light.position.y = 24.0
	formation.add_child(light)
	var light_tween := light.create_tween()
	light_tween.tween_property(light, "light_energy", 5.0, 3.8)
	_expire(formation, 6.2)
	return formation

func spawn_domain(character: BaseCharacter) -> void:
	var domain := Node3D.new()
	domain.name = "DomainPressure"
	domain.position = Vector3(character.global_position.x, 0.0, character.global_position.z)
	add_child(domain)
	var dome := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 140.0
	sphere.height = 196.0
	sphere.radial_segments = 64
	sphere.rings = 24
	dome.mesh = sphere
	var dome_material := _material(Color(0.48, 0.005, 0.018, 0.032), 1.2)
	dome_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	dome.material_override = dome_material
	dome.position.y = -12.0
	dome.scale = Vector3(0.03, 0.012, 0.03)
	domain.add_child(dome)
	for height in [0.22, 34.0, 72.0]:
		var ring := _make_ring(domain, Color(1.0, 0.015, 0.025, 0.8 if height < 1.0 else 0.18), 140.0, 20.0)
		ring.position.y = height
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.015, 0.03)
	light.light_energy = 9.0
	light.omni_range = 190.0
	light.position.y = 20.0
	domain.add_child(light)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(dome, "scale", Vector3(1.0, 0.34, 1.0), 1.1).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.tween_property(dome_material, "albedo_color:a", 0.014, 2.0)
	_expire(domain, 20.5)

func fade_character_to_ash(character: BaseCharacter) -> void:
	var meshes := character.model_root.find_children("*", "MeshInstance3D", true, false)
	var tween := create_tween()
	tween.set_parallel(true)
	for mesh_node in meshes:
		var mesh := mesh_node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in range(mesh.mesh.get_surface_count()):
			var source := mesh.get_active_material(surface)
			if not source is StandardMaterial3D:
				continue
			var material := (source as StandardMaterial3D).duplicate() as StandardMaterial3D
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
			mesh.set_surface_override_material(surface, material)
			tween.tween_property(material, "albedo_color:a", 0.0, 1.55)
	_spawn_ash_cloud(character.global_position + Vector3.UP * 1.2, 2.6, 220)
	tween.chain().tween_callback(character.model_root.hide)

func spawn_wheel_shatter(position: Vector3) -> void:
	var impact := Node3D.new()
	impact.position = position
	add_child(impact)
	_impact_orb(impact, Color(1.0, 0.12, 0.035), 2.4, 0.6)
	_ring(impact, Color(1.0, 0.035, 0.015), 4.5, 0.7)
	for index in 8:
		_spawn_slash(impact, Color(1.0, 0.03, 0.015), Color(1.0, 0.75, 0.42), 0.16, 8.0, float(index) * 0.55)
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var material := _material(Color(0.72, 0.76, 0.86, 0.9), 1.8)
	for index in 36:
		var shard := MeshInstance3D.new()
		shard.mesh = box
		shard.material_override = material
		shard.scale = Vector3(randf_range(0.06, 0.22), randf_range(0.08, 0.4), randf_range(0.05, 0.18))
		shard.position = Vector3.ZERO
		impact.add_child(shard)
		var direction := Vector3(randf_range(-1.0, 1.0), randf_range(0.15, 1.0), randf_range(-1.0, 1.0)).normalized()
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(shard, "position", direction * randf_range(3.0, 9.0), 0.9)
		tween.tween_property(shard, "rotation", Vector3(randf() * 8.0, randf() * 8.0, randf() * 8.0), 0.9)
		tween.tween_property(material, "albedo_color:a", 0.0, 0.9)
	_spawn_ash_cloud(position, 1.8, 100)
	_expire(impact, 1.2)

func _spawn_ash_cloud(position: Vector3, duration: float, amount: int) -> void:
	var ash := GPUParticles3D.new()
	ash.position = position
	ash.amount = amount
	ash.lifetime = duration
	ash.one_shot = true
	ash.explosiveness = 0.7
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 1.2
	process.direction = Vector3.UP
	process.spread = 180.0
	process.initial_velocity_min = 0.5
	process.initial_velocity_max = 2.8
	process.gravity = Vector3(0.0, 0.25, 0.0)
	process.scale_min = 0.3
	process.scale_max = 1.1
	process.color = Color(0.7, 0.68, 0.72, 0.85)
	ash.process_material = process
	add_child(ash)
	ash.emitting = true
	for index in 14:
		var puff := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = randf_range(0.35, 0.8)
		sphere.height = sphere.radius * 2.0
		sphere.radial_segments = 12
		sphere.rings = 6
		puff.mesh = sphere
		var puff_material := StandardMaterial3D.new()
		puff_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		puff_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff_material.albedo_color = Color(0.64, 0.62, 0.66, 0.32)
		puff.material_override = puff_material
		puff.position = Vector3(randf_range(-1.1, 1.1), randf_range(-0.3, 1.6), randf_range(-1.1, 1.1))
		ash.add_child(puff)
		var puff_tween := create_tween()
		puff_tween.set_parallel(true)
		puff_tween.tween_property(puff, "position", puff.position + Vector3(randf_range(-0.8, 0.8), randf_range(1.0, 2.8), randf_range(-0.8, 0.8)), duration)
		puff_tween.tween_property(puff, "scale", Vector3.ONE * randf_range(2.0, 3.5), duration)
		puff_tween.tween_property(puff_material, "albedo_color:a", 0.0, duration)
	_expire(ash, duration + 0.5)

func _spawn_slash(parent: Node3D, color: Color, edge_color: Color, width: float, height: float, angle: float) -> void:
	var slash := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, height, width * 0.55)
	slash.mesh = box
	var material := _material(color, 3.0)
	slash.material_override = material
	slash.position.y = 1.5
	slash.rotation.z = angle
	parent.add_child(slash)
	var edge := MeshInstance3D.new()
	var edge_box := BoxMesh.new()
	edge_box.size = Vector3(width * 0.12, height * 1.02, width * 0.7)
	edge.mesh = edge_box
	edge.material_override = _material(edge_color, 4.0)
	edge.position = Vector3(width * 0.35, 0.0, 0.0)
	edge.rotation.z = angle
	parent.add_child(edge)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(slash, "scale", Vector3(1.35, 1.08, 1.35), 0.3)
	tween.tween_property(edge, "scale", Vector3(1.35, 1.08, 1.35), 0.3)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.36)
	tween.chain().tween_callback(slash.queue_free)
	tween.chain().tween_callback(edge.queue_free)

func _ring(parent: Node3D, color: Color, radius: float, duration: float) -> MeshInstance3D:
	return _make_ring(parent, color, radius, duration)

func _make_ring(parent: Node3D, color: Color, radius: float, duration: float) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius * 0.86
	torus.outer_radius = radius
	torus.rings = 24
	torus.ring_segments = 32
	ring.mesh = torus
	var material := _material(color, 3.0)
	ring.material_override = material
	ring.scale.y = 0.08
	parent.add_child(ring)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3(1.28, 0.025, 1.28), duration)
	tween.tween_property(material, "albedo_color:a", 0.0, duration)
	return ring

func _impact_orb(parent: Node3D, color: Color, radius: float, duration: float) -> void:
	var orb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	orb.mesh = sphere
	var material := _material(color, 4.0)
	orb.material_override = material
	orb.position.y = 1.25
	orb.scale = Vector3.ONE * 0.2
	parent.add_child(orb)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(orb, "scale", Vector3.ONE * 1.5, duration)
	tween.tween_property(material, "albedo_color:a", 0.0, duration)
	tween.chain().tween_callback(orb.queue_free)

func _material(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material

func _expire(node: Node, delay: float) -> void:
	get_tree().create_timer(delay).timeout.connect(node.queue_free)
