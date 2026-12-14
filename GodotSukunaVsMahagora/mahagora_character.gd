class_name MahagoraCharacter
extends BaseCharacter

signal domain_adaptation_spin_finished

@export var auto_attack_interval: float = 1.55
@export var ai_adaptation_aggression: float = 0.5
@export var wheel_path: String = "res://assets/generated/adaptation_wheel.glb"

const BASE_WHEEL_SCALE := 0.58

var wheel_root: Node3D
var wheel_spinner: Node3D
var wheel_light: OmniLight3D
var wheel_skeleton: Skeleton3D
var wheel_head_bone: int = -1
var wheel_follows_head: bool = true
var wheel_spin_speed: float = 0.65
var wheel_spin_boost: float = 0.0
var wheel_spin_remaining: float = 0.0
var wheel_reaction_color := Color(0.4, 0.7, 1.0)
var adaptation_pulse: float = 0.0
var _ai_attack_timer: float = 1.2
var _ai_strafe_timer: float = 0.0
var _ai_strafe_direction: float = 1.0
var _domain_used: bool = false
var domain_finale_enabled: bool = false
var domain_adapted: bool = false
var domain_spin_active: bool = false
var _domain_adaptation_targeted: bool = false
var dismantle_perception: bool = false
var domain_cleave_survival: bool = false
var ash_erased: bool = false

func _ready() -> void:
	display_name = "MAHAGORA"
	team = "enemy"
	max_health = 2200.0
	health = 2200.0
	max_cursed_energy = 1200.0
	cursed_energy = 1200.0
	energy_regen = 30.0
	move_speed = 5.4
	model_path = "res://assets/generated/mahagora.glb"
	cleave_sfx = "res://assets/sounds/cleave.wav"
	slash_sfx = "res://assets/sounds/slash.wav"
	dismantle_sfx = "res://assets/sounds/dismantle.wav"
	hand_to_hand_sfx = "res://assets/sounds/hand_to_hand.wav"
	technique_h2h_sfx = "res://assets/sounds/hand_to_hand.wav"
	domain_sfx = ""
	fuga_sfx = ""
	dodge_sfx = "res://assets/sounds/slash.wav"
	super._ready()
	_setup_wheel()
	adaptation_changed.connect(_on_adaptation_changed)
	adaptation_rate = 0.09

func _setup_wheel() -> void:
	var skeletons := model_root.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		wheel_skeleton = skeletons[0] as Skeleton3D
		wheel_head_bone = wheel_skeleton.find_bone("head")
	var wheel_scene := load(wheel_path) as PackedScene
	if wheel_scene == null:
		return
	wheel_root = Node3D.new()
	wheel_root.name = "AdaptationWheelMount"
	add_child(wheel_root)
	wheel_spinner = Node3D.new()
	wheel_spinner.name = "AdaptationWheelSpinner"
	wheel_root.add_child(wheel_spinner)
	var wheel := wheel_scene.instantiate()
	wheel_spinner.add_child(wheel)
	wheel_root.position = Vector3(0.0, 3.76, 0.18)
	wheel_root.scale = Vector3.ONE * BASE_WHEEL_SCALE
	wheel_root.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	wheel_light = OmniLight3D.new()
	wheel_light.name = "AdaptationLight"
	wheel_light.light_color = Color(0.45, 0.75, 1.0)
	wheel_light.light_energy = 1.4
	wheel_light.omni_range = 6.0
	wheel_root.add_child(wheel_light)

func _physics_process(delta: float) -> void:
	_update_wheel(delta)
	if not combat_enabled or not is_alive() or opponent == null:
		super._physics_process(delta)
		return
	if domain_finale_enabled and domain_cleave_survival:
		health = minf(max_health, health + 340.0 * delta)
		cursed_energy = minf(max_cursed_energy, cursed_energy + 85.0 * delta)
		stats_changed.emit()
	_update_ai_movement(delta)
	super._physics_process(delta)
	if not is_alive() or opponent == null or not opponent.is_alive():
		return
	_ai_attack_timer -= delta
	if _ai_attack_timer <= 0.0:
		_ai_attack_timer = maxf(0.72, auto_attack_interval + randf_range(-0.22, 0.22))
		_ai_choose_attack()

func _update_adaptation(delta: float) -> void:
	super._update_adaptation(delta)
	if _domain_adaptation_targeted and not domain_adapted and get_resistance("domain_expansion") >= 0.675:
		domain_adapted = true
		adaptation_rate = 0.09
		adaptation_changed.emit("domain_expansion", get_resistance("domain_expansion"), get_adaptation_level())

func observe_technique_release(attack_type: String, power_ratio: float = 1.0) -> void:
	if not is_alive() or ash_erased:
		return
	wheel_spin_remaining = minf(TAU * 4.0, wheel_spin_remaining + TAU * clampf(power_ratio, 1.0, 2.5))
	wheel_spin_boost = minf(14.0, wheel_spin_boost + 2.0 + maxf(0.0, power_ratio - 1.0) * 1.2)
	adaptation_pulse = maxf(adaptation_pulse, 0.85)
	if attack_type.contains("cleave") or attack_type.contains("slash"):
		wheel_reaction_color = Color(1.0, 0.12, 0.06)
	elif attack_type.contains("dismantle"):
		wheel_reaction_color = Color(0.72, 0.22, 1.0)
	elif attack_type == "divine_flame":
		wheel_reaction_color = Color(1.0, 0.48, 0.04)
	else:
		wheel_reaction_color = Color(1.0, 0.72, 0.24)
	record_technique(attack_type)

func record_technique(attack_type: String) -> void:
	var is_new := get_adaptation_target(attack_type) <= 0.0
	super.record_technique(attack_type)
	if is_new:
		wheel_spin_boost = minf(14.0, wheel_spin_boost + 2.4)
		adaptation_pulse = maxf(adaptation_pulse, 0.45)
	var slashing_variants: Array = []
	slashing_variants.append_array(ATTACK_FAMILY["cleave"])
	slashing_variants.append_array(ATTACK_FAMILY["slash"])
	if attack_type in slashing_variants:
		for variant in slashing_variants:
			var variant_name := str(variant)
			if variant_name != attack_type:
				super.record_technique(variant_name)
		wheel_spin_boost = minf(14.0, wheel_spin_boost + 0.65)
		adaptation_pulse = maxf(adaptation_pulse, 0.5)

func _update_wheel(delta: float) -> void:
	if wheel_root == null:
		return
	if wheel_follows_head and wheel_skeleton != null and wheel_head_bone >= 0:
		var head_position := wheel_skeleton.global_transform * wheel_skeleton.get_bone_global_pose(wheel_head_bone).origin
		wheel_root.global_position = head_position + model_root.global_basis * Vector3(0.0, 0.45, 0.18)
		wheel_root.rotation.y = model_root.rotation.y
	wheel_spin_boost = maxf(0.0, wheel_spin_boost - delta * 2.8)
	adaptation_pulse = maxf(0.0, adaptation_pulse - delta * 1.8)
	var adaptation := get_adaptation_level()
	wheel_spin_speed = 0.55 + adaptation * 7.5 + wheel_spin_boost
	var spin_step := delta * wheel_spin_speed
	if domain_spin_active:
		var adaptation_step := minf(wheel_spin_remaining, delta * TAU / 2.4)
		wheel_spin_remaining = maxf(0.0, wheel_spin_remaining - adaptation_step)
		spin_step = adaptation_step
		if wheel_spin_remaining <= 0.0:
			domain_spin_active = false
			technique_resistance["domain_expansion"] = 0.68
			domain_adapted = true
			adaptation_rate = 0.09
			adaptation_pulse = 1.0
			adaptation_changed.emit("domain_expansion", get_resistance("domain_expansion"), get_adaptation_level())
			domain_adaptation_spin_finished.emit()
	elif wheel_spin_remaining > 0.0:
		var reaction_step := minf(wheel_spin_remaining, delta * (10.5 + adaptation * 7.0 + wheel_spin_boost * 0.12))
		wheel_spin_remaining = maxf(0.0, wheel_spin_remaining - reaction_step)
		spin_step = maxf(spin_step, reaction_step)
	wheel_spinner.rotate_y(spin_step)
	var pulse_scale := BASE_WHEEL_SCALE + adaptation * 0.07 + adaptation_pulse * 0.05
	wheel_root.scale = wheel_root.scale.lerp(Vector3.ONE * pulse_scale, 1.0 - exp(-delta * 8.0))
	if wheel_light != null:
		wheel_light.light_energy = 1.2 + adaptation * 5.0 + adaptation_pulse * 7.0
		var reaction_color := Color(0.4, 0.7, 1.0).lerp(wheel_reaction_color, clampf(adaptation_pulse * 1.6, 0.0, 1.0))
		wheel_light.light_color = reaction_color.lerp(Color(1.0, 0.15, 0.25), adaptation * 0.65)

func _update_ai_movement(delta: float) -> void:
	input_vector = Vector3.ZERO
	var offset := opponent.global_position - global_position
	offset.y = 0.0
	var distance := offset.length()
	var direction := offset.normalized()
	var desired_range := lerpf(4.0, 9.5, get_adaptation_level())
	if distance > desired_range + 1.2:
		input_vector = direction
	elif distance < desired_range - 2.0:
		input_vector = -direction
	_ai_strafe_timer -= delta
	if _ai_strafe_timer <= 0.0:
		_ai_strafe_timer = randf_range(1.0, 2.4)
		_ai_strafe_direction = -1.0 if randf() < 0.5 else 1.0
		input_vector += Vector3(-direction.z, 0.0, direction.x) * _ai_strafe_direction * lerpf(0.22, 0.62, get_adaptation_level())
	if distance < 7.0 and opponent.combat_state == "attacking" and randf() < 0.035 + get_adaptation_level() * 0.08:
		dodge(Vector3(-direction.z, 0.0, direction.x) * _ai_strafe_direction)

func _ai_choose_attack() -> void:
	var distance := global_position.distance_to(opponent.global_position)
	var adaptation := get_adaptation_level()
	var attack := ""
	if distance < 5.4:
		attack = "hand_to_hand" if randf() < 0.68 else "dismantle"
	elif distance < 11.0:
		attack = "slash" if randf() < 0.52 else "cleave"
	else:
		attack = "cleave" if randf() < 0.62 else "dismantle"
	var learned_variants: Array[String] = []
	for family in ATTACK_FAMILY:
		if str(family) in str(attack) or (attack == "hand_to_hand" and str(family) == "hand_to_hand"):
			for variant in ATTACK_FAMILY[family]:
				var variant_name := str(variant)
				if variant_name != attack and get_resistance(variant_name) >= 0.12:
					learned_variants.append(variant_name)
	if not learned_variants.is_empty() and randf() < 0.24 + adaptation * 0.48:
		var learned_attack := learned_variants[randi() % learned_variants.size()]
		if cursed_energy >= _get_energy_cost(float(ATTACK_DATA[learned_attack].get("energy", 0.0))):
			attack = learned_attack
	if cursed_energy >= _get_energy_cost(DOMAIN_ENERGY_COST) and not _domain_used and get_health_percent() < 0.42 and randf() < 0.22:
		_domain_used = true
		domain_expansion()
		return
	if cursed_energy >= _get_energy_cost(FUGA_ENERGY_COST) and distance > 15.0 and randf() < 0.16 + adaptation * 0.1:
		fuga()
		return
	if attack == "dismantle" and cursed_energy < _get_energy_cost(25.0):
		attack = "cleave"
	if has_method(attack):
		call(attack)

func _on_adaptation_changed(_attack_type: String, resistance: float, adaptation_level: float) -> void:
	wheel_spin_boost = minf(14.0, wheel_spin_boost + 1.1 + resistance * 2.0)
	adaptation_pulse = maxf(adaptation_pulse, 0.72)
	damage_multiplier = 1.0 + adaptation_level * 0.42
	auto_attack_interval = lerpf(1.65, 0.92, adaptation_level)

func adapt_to_domain() -> void:
	start_domain_adaptation_spin()

func start_domain_adaptation_spin() -> void:
	_domain_adaptation_targeted = true
	domain_adapted = false
	domain_spin_active = true
	technique_usage_count["domain_expansion"] = 8
	technique_adaptation_target["domain_expansion"] = 0.68
	technique_resistance["domain_expansion"] = minf(get_resistance("domain_expansion"), 0.60)
	adaptation_rate = 0.0
	adaptation_pulse = 1.0
	wheel_spin_boost = 0.0
	wheel_spin_remaining = TAU
	wheel_reaction_color = Color(1.0, 0.12, 0.06)

func erase_body() -> void:
	ash_erased = true
	wheel_follows_head = false
	domain_cleave_survival = false
	health = 0.0
	combat_state = "dead"
	model_root.hide()
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO

func destroy_wheel() -> void:
	if wheel_root != null:
		wheel_root.queue_free()
		wheel_root = null
		wheel_spinner = null

func cleave() -> void:
	perform_attack("cleave")

func slash() -> void:
	perform_attack("slash")

func dismantle() -> void:
	perform_attack("dismantle")

func hand_to_hand() -> void:
	perform_attack("hand_to_hand")

func hand_to_hand_technique() -> void:
	perform_attack("hand_to_hand_technique")

func domain_expansion() -> void:
	activate_domain_expansion()

func fuga() -> void:
	activate_fuga()

func deflects_technique(attack_type: String) -> bool:
	return dismantle_perception and attack_type == "ranged_dismantle" and not domain_finale_enabled

func take_damage(amount: float, instigator: Node, attack_type: String = "", knockback_direction: Vector3 = Vector3.ZERO, knockback_force: float = 0.0) -> void:
	if deflects_technique(attack_type):
		_play_animation("slash")
		technique_deflected.emit(attack_type)
		return
	if domain_cleave_survival and amount >= health:
		amount = maxf(0.0, health - 1.0)
	elif not domain_finale_enabled and amount >= health:
		amount = maxf(0.0, health - 1.0)
	super.take_damage(amount, instigator, attack_type, knockback_direction, knockback_force)

func _on_domain_activate() -> void:
	if effects_root != null and effects_root.has_method("spawn_domain"):
		effects_root.spawn_domain(self)

func _on_fuga_activate() -> void:
	if effects_root != null and effects_root.has_method("spawn_fuga"):
		effects_root.spawn_fuga(self)
