class_name BaseCharacter
extends CharacterBody3D

signal stats_changed
signal died(character: BaseCharacter)
signal attack_landed(attack_type: String, defender: BaseCharacter)
signal technique_released(attack_type: String, power_ratio: float)
signal dodge_started
signal dodge_ended
signal adaptation_changed(attack_type: String, resistance: float, adaptation_level: float)
signal adaptation_started(attack_type: String, target: float)
signal technique_deflected(attack_type: String)
signal terrain_dismantled(position: Vector3, radius: float, attack_type: String)
signal domain_targeted(attack_type: String, target: BaseCharacter, amount: float)

@export var display_name: String = "Fighter"
@export var team: String = "neutral"
@export var opponent: BaseCharacter
@export var health: float = 1000.0
@export var max_health: float = 1000.0
@export var cursed_energy: float = 500.0
@export var max_cursed_energy: float = 500.0
@export var energy_regen: float = 24.0
@export var move_speed: float = 6.0
@export var brain_burnout: float = 0.0
@export var damage_multiplier: float = 1.0
@export var arena: AABB = AABB(Vector3(-34, 0, -34), Vector3(68, 8, 68))
@export var model_path: String = ""
@export var effects_root: Node3D
@export var combat_enabled: bool = true

@export var cleave_sfx: String = ""
@export var slash_sfx: String = ""
@export var dismantle_sfx: String = ""
@export var hand_to_hand_sfx: String = ""
@export var technique_h2h_sfx: String = ""
@export var domain_sfx: String = ""
@export var fuga_sfx: String = ""
@export var dodge_sfx: String = ""

@export var dodge_speed: float = 15.0
@export var dodge_duration: float = 0.42
@export var dodge_cooldown: float = 1.15
@export var dodge_energy_cost: float = 20.0
@export var technique_infuse_cost: float = 40.0
@export var technique_infuse_duration: float = 8.0

const ATTACK_DATA: Dictionary = {
	"cleave": {"damage": 135.0, "cooldown": 1.45, "range": 15.0, "energy": 0.0, "hit_delay": 0.16, "knockback": 4.0, "state_time": 0.55},
	"twin_cleave": {"damage": 185.0, "cooldown": 2.1, "range": 16.0, "energy": 15.0, "hit_delay": 0.20, "knockback": 5.0, "state_time": 0.68},
	"cleave_barrage": {"damage": 320.0, "cooldown": 4.0, "range": 18.0, "energy": 40.0, "hit_delay": 0.36, "knockback": 6.0, "state_time": 1.05},
	"cleave_cross": {"damage": 270.0, "cooldown": 3.4, "range": 20.0, "energy": 35.0, "hit_delay": 0.30, "knockback": 7.0, "state_time": 0.92},
	"cleave_spiderweb": {"damage": 390.0, "cooldown": 4.6, "range": 9.0, "energy": 38.0, "hit_delay": 0.38, "knockback": 6.0, "state_time": 1.02, "terrain_radius": 8.0},
	"slash": {"damage": 72.0, "cooldown": 0.48, "range": 10.0, "energy": 0.0, "hit_delay": 0.10, "knockback": 1.5, "state_time": 0.32},
	"spiral_slash": {"damage": 120.0, "cooldown": 1.25, "range": 12.0, "energy": 10.0, "hit_delay": 0.18, "knockback": 2.5, "state_time": 0.52},
	"thousand_slash": {"damage": 280.0, "cooldown": 3.2, "range": 15.0, "energy": 30.0, "hit_delay": 0.32, "knockback": 4.0, "state_time": 0.95},
	"slash_rain": {"damage": 240.0, "cooldown": 2.9, "range": 18.0, "energy": 25.0, "hit_delay": 0.28, "knockback": 5.0, "state_time": 0.86},
	"dismantle": {"damage": 245.0, "cooldown": 2.8, "range": 19.0, "energy": 25.0, "hit_delay": 0.24, "knockback": 7.0, "state_time": 0.78},
	"ranged_dismantle": {"damage": 310.0, "cooldown": 3.1, "range": 90.0, "energy": 35.0, "hit_delay": 0.34, "knockback": 6.0, "state_time": 0.88},
	"environmental_dismantle": {"damage": 0.0, "cooldown": 4.2, "range": 14.0, "energy": 30.0, "hit_delay": 0.28, "knockback": 0.0, "state_time": 0.86, "terrain_radius": 13.0},
	"dismantle_barrage": {"damage": 420.0, "cooldown": 4.8, "range": 22.0, "energy": 55.0, "hit_delay": 0.42, "knockback": 8.0, "state_time": 1.22},
	"dismantle_cross": {"damage": 380.0, "cooldown": 4.1, "range": 24.0, "energy": 50.0, "hit_delay": 0.36, "knockback": 9.0, "state_time": 1.08},
	"dismantle_web": {"damage": 460.0, "cooldown": 5.3, "range": 26.0, "energy": 65.0, "hit_delay": 0.46, "knockback": 10.0, "state_time": 1.34},
	"dismantle_storm": {"damage": 560.0, "cooldown": 6.2, "range": 28.0, "energy": 80.0, "hit_delay": 0.52, "knockback": 12.0, "state_time": 1.52},
	"hand_to_hand": {"damage": 52.0, "cooldown": 0.34, "range": 4.6, "energy": 0.0, "hit_delay": 0.12, "knockback": 2.0, "state_time": 0.30},
	"hand_to_hand_technique": {"damage": 185.0, "cooldown": 1.25, "range": 5.8, "energy": 60.0, "hit_delay": 0.20, "knockback": 9.0, "state_time": 0.58},
	"divine_flame": {"damage": 4200.0, "cooldown": 16.0, "range": 140.0, "energy": 180.0, "hit_delay": 0.72, "knockback": 18.0, "state_time": 1.3},
}
const ATTACK_ANIMATION: Dictionary = {
	"twin_cleave": "cleave",
	"cleave_barrage": "cleave",
	"cleave_cross": "cleave",
	"cleave_spiderweb": "cleave",
	"spiral_slash": "slash",
	"thousand_slash": "slash",
	"slash_rain": "slash",
	"dismantle_barrage": "dismantle",
	"ranged_dismantle": "dismantle",
	"environmental_dismantle": "dismantle",
	"dismantle_cross": "dismantle",
	"dismantle_web": "dismantle",
	"dismantle_storm": "dismantle",
	"divine_flame": "fuga",
}
const DOMAIN_DURATION: float = 8.0
const DOMAIN_ENERGY_COST: float = 200.0
const DOMAIN_RADIUS: float = 140.0
const DOMAIN_DAMAGE_PER_SECOND: float = 62.0
const DOMAIN_DAMAGE_MULTIPLIER: float = 1.35
const FUGA_DURATION: float = 2.2
const FUGA_SPEED_MULTIPLIER: float = 2.35
const FUGA_ENERGY_COST: float = 80.0
const MAX_BRAIN_BURNOUT := 100.0
const ATTACK_FAMILY := {
	"cleave": ["cleave", "twin_cleave", "cleave_barrage", "cleave_cross", "cleave_spiderweb"],
	"slash": ["slash", "spiral_slash", "thousand_slash", "slash_rain"],
	"dismantle": ["dismantle", "ranged_dismantle", "environmental_dismantle", "dismantle_barrage", "dismantle_cross", "dismantle_web", "dismantle_storm"],
	"hand_to_hand": ["hand_to_hand", "hand_to_hand_technique"],
}

var input_vector: Vector3 = Vector3.ZERO
var combat_state: String = "idle"
var attack_cooldowns: Dictionary = {}
var queued_attacks: Array[String] = []
var technique_usage_count: Dictionary = {}
var technique_resistance: Dictionary = {}
var technique_adaptation_target: Dictionary = {}
var adaptation_rate: float = 0.075
var _adaptation_signal_timer: float = 0.0
var _adaptation_changed_type: String = ""
var technique_infused: bool = false
var domain_active: bool = false
var fuga_active: bool = false

var model_root: Node3D
var animation_player: AnimationPlayer
var audio_player: AudioStreamPlayer
var sfx_volume: float = 1.0
var sfx_cache: Dictionary = {}

var domain_timer: float = 0.0
var fuga_timer: float = 0.0
var _domain_damage_timer: float = 0.0
var _technique_timer: float = 0.0
var _attack_state_timer: float = 0.0
var _attack_token: int = 0
var _locomotion_animation: String = "idle"
var _h2h_combo: int = 0
var _last_h2h_time: float = -100.0

var is_dodging: bool = false
var dodge_timer: float = 0.0
var dodge_cooldown_timer: float = 0.0
var dodge_direction: Vector3 = Vector3.ZERO
var _knockback_velocity: Vector3 = Vector3.ZERO

func _ready() -> void:
	if health <= 0.0:
		health = max_health
	if cursed_energy <= 0.0:
		cursed_energy = max_cursed_energy
	_setup_collision()
	_setup_model()
	_setup_audio()
	for attack_type in ATTACK_DATA:
		attack_cooldowns[attack_type] = 0.0
		technique_usage_count[attack_type] = 0
		technique_resistance[attack_type] = 0.0
		technique_adaptation_target[attack_type] = 0.0
	_play_animation("idle", true)

func _setup_collision() -> void:
	if has_node("CollisionShape3D"):
		return
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.58
	capsule.height = 2.5
	collision.shape = capsule
	collision.position.y = 1.25
	add_child(collision)
	floor_snap_length = 0.25
	floor_max_angle = deg_to_rad(50.0)

func _setup_model() -> void:
	model_root = Node3D.new()
	model_root.name = "Model"
	add_child(model_root)
	var model_scene: PackedScene = null
	if model_path != "":
		model_scene = load(model_path) as PackedScene
	if model_scene != null:
		var instance := model_scene.instantiate()
		model_root.add_child(instance)
		var players := instance.find_children("*", "AnimationPlayer", true, false)
		if not players.is_empty():
			animation_player = players[0] as AnimationPlayer
	else:
		var mesh := MeshInstance3D.new()
		mesh.name = "FallbackMesh"
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.55
		capsule.height = 2.6
		mesh.mesh = capsule
		mesh.position.y = 1.3
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.65, 0.08, 0.12) if team == "player" else Color(0.75, 0.78, 0.9)
		material.emission_enabled = true
		material.emission = material.albedo_color.darkened(0.5)
		material.emission_energy_multiplier = 0.45
		mesh.material_override = material
		model_root.add_child(mesh)

func _setup_audio() -> void:
	audio_player = AudioStreamPlayer.new()
	audio_player.name = "CombatAudio"
	audio_player.volume_db = 0.0
	var sfx_bus := AudioServer.get_bus_index("SFX")
	if sfx_bus >= 0:
		audio_player.bus = "SFX"
	add_child(audio_player)

func _physics_process(delta: float) -> void:
	_update_adaptation(delta)
	if not is_alive():
		velocity = Vector3.ZERO
		return
	if not combat_enabled:
		input_vector = Vector3.ZERO
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		_regenerate_energy(delta)
		_update_timers(delta)
		_update_movement(delta)
	_apply_gravity(delta)
	_apply_knockback(delta)
	move_and_slide()
	position.x = clampf(position.x, arena.position.x, arena.position.x + arena.size.x)
	position.z = clampf(position.z, arena.position.z, arena.position.z + arena.size.z)
	_update_locomotion_animation(delta)

func _regenerate_energy(delta: float) -> void:
	if cursed_energy < max_cursed_energy:
		var recovery_multiplier := maxf(0.25, 1.0 - brain_burnout / 125.0)
		cursed_energy = minf(max_cursed_energy, cursed_energy + energy_regen * recovery_multiplier * delta)
		stats_changed.emit()

func _update_adaptation(delta: float) -> void:
	if technique_adaptation_target.is_empty():
		return
	var largest_change := 0.0
	for attack_type in technique_adaptation_target:
		var target := float(technique_adaptation_target.get(attack_type, 0.0))
		var current := float(technique_resistance.get(attack_type, 0.0))
		var next_value := move_toward(current, target, adaptation_rate * delta)
		if not is_equal_approx(current, next_value):
			technique_resistance[attack_type] = next_value
			if absf(next_value - current) > largest_change:
				largest_change = absf(next_value - current)
				_adaptation_changed_type = str(attack_type)
	_adaptation_signal_timer -= delta
	if _adaptation_signal_timer <= 0.0 and largest_change > 0.0:
		_adaptation_signal_timer = 0.2
		var attack_type := _adaptation_changed_type
		adaptation_changed.emit(attack_type, get_resistance(attack_type), get_adaptation_level())

func _get_energy_cost(base_cost: float) -> float:
	if brain_burnout <= 65.0:
		return base_cost
	return base_cost * (1.0 + (brain_burnout - 65.0) / 140.0)

func _add_brain_burnout(amount: float) -> void:
	if amount <= 0.0:
		return
	var was_burned_out := brain_burnout >= 80.0
	brain_burnout = clampf(brain_burnout + amount, 0.0, MAX_BRAIN_BURNOUT)
	if was_burned_out != (brain_burnout >= 80.0):
		stats_changed.emit()

func _on_technique_used(_attack_type: String) -> void:
	pass

func _update_timers(delta: float) -> void:
	if domain_active:
		domain_timer -= delta
		_apply_domain_pressure(delta)
		if domain_timer <= 0.0:
			deactivate_domain_expansion()
	if fuga_active:
		fuga_timer -= delta
		if fuga_timer <= 0.0:
			deactivate_fuga()
	if _technique_timer > 0.0:
		_technique_timer -= delta
		if _technique_timer <= 0.0:
			technique_infused = false
			stats_changed.emit()
	if dodge_cooldown_timer > 0.0:
		dodge_cooldown_timer -= delta
	if is_dodging:
		dodge_timer -= delta
		if dodge_timer <= 0.0:
			_finish_dodge()
	if _attack_state_timer > 0.0:
		_attack_state_timer -= delta
		if _attack_state_timer <= 0.0 and combat_state == "attacking":
			combat_state = "idle"
			_try_start_queued_attack()

func _update_movement(delta: float) -> void:
	if is_dodging:
		velocity.x = dodge_direction.x * dodge_speed
		velocity.z = dodge_direction.z * dodge_speed
		return
	if combat_state == "attacking" or combat_state == "in_domain" or combat_state == "charging":
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var speed := move_speed
	if fuga_active:
		speed *= FUGA_SPEED_MULTIPLIER
	if domain_active:
		speed *= 0.82
	var direction := input_vector.normalized()
	if direction.length_squared() > 0.01:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		_face_direction(direction, delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		if opponent != null and is_instance_valid(opponent):
			_face_direction(opponent.position - position, delta)

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = -0.1

func _apply_knockback(delta: float) -> void:
	if _knockback_velocity.length_squared() > 0.01:
		velocity += _knockback_velocity
		_knockback_velocity = _knockback_velocity.lerp(Vector3.ZERO, 1.0 - exp(-delta * 10.0))

func _face_direction(direction: Vector3, delta: float) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.001:
		return
	var target_yaw := atan2(-flat.x, -flat.z)
	model_root.rotation.y = lerp_angle(model_root.rotation.y, target_yaw, 1.0 - exp(-delta * 14.0))

func _update_locomotion_animation(delta: float) -> void:
	if not is_alive() or combat_state != "idle" or domain_active or fuga_active:
		return
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var target := "idle"
	if horizontal_speed > move_speed * 1.2:
		target = "run"
	elif horizontal_speed > 0.25:
		target = "walk"
	if target != _locomotion_animation:
		_locomotion_animation = target
		_play_animation(target, true)

func _play_animation(name: String, loop: bool = false) -> void:
	if animation_player == null or not animation_player.has_animation(name):
		return
	if loop:
		var animation := animation_player.get_animation(name)
		if animation != null:
			animation.loop_mode = Animation.LOOP_LINEAR
	if animation_player.current_animation == name and animation_player.is_playing():
		return
	animation_player.play(name)

func is_alive() -> bool:
	return health > 0.0 and combat_state != "dead"

func get_health_percent() -> float:
	return health / maxf(max_health, 1.0)

func get_energy_percent() -> float:
	return cursed_energy / maxf(max_cursed_energy, 1.0)

func get_brain_burnout_percent() -> float:
	return brain_burnout / MAX_BRAIN_BURNOUT

func is_brain_burned_out() -> bool:
	return brain_burnout >= 80.0

func get_cooldown_remaining(attack_type: String) -> float:
	return maxf(0.0, float(attack_cooldowns.get(attack_type, 0.0)) - Time.get_ticks_msec() / 1000.0)

func get_dodge_cooldown_remaining() -> float:
	return maxf(0.0, dodge_cooldown_timer)

func queue_attack(attack_type: String) -> bool:
	if not is_alive() or not combat_enabled or is_dodging or combat_state == "charging" or not ATTACK_DATA.has(attack_type):
		return false
	var data: Dictionary = ATTACK_DATA[attack_type]
	var now := Time.get_ticks_msec() / 1000.0
	if now < float(attack_cooldowns.get(attack_type, 0.0)):
		return false
	if cursed_energy < _get_energy_cost(float(data.get("energy", 0.0))):
		return false
	if attack_type == "hand_to_hand_technique" and not technique_infused:
		return false
	if combat_state == "attacking" and _attack_state_timer > 0.0:
		if queued_attacks.size() >= 4:
			return false
		queued_attacks.append(attack_type)
		return true
	perform_attack(attack_type)
	return true

func _try_start_queued_attack() -> void:
	if queued_attacks.is_empty() or not is_alive() or not combat_enabled or is_dodging:
		return
	var next_attack := queued_attacks.pop_front() as String
	perform_attack(next_attack)

func perform_attack(attack_type: String, target_position: Variant = null, power_ratio: float = 1.0) -> bool:
	cancel_charge()
	if not is_alive() or not combat_enabled or is_dodging or combat_state == "charging":
		return false
	var data: Dictionary = ATTACK_DATA.get(attack_type, {})
	if data.is_empty():
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if now < float(attack_cooldowns.get(attack_type, 0.0)):
		return false
	if combat_state == "attacking" and _attack_state_timer > 0.0:
		if attack_type != "hand_to_hand" or _attack_state_timer > 0.12:
			return false
	if attack_type == "hand_to_hand_technique" and not technique_infused:
		return false
	var energy_cost := _get_energy_cost(float(data.get("energy", 0.0)))
	if cursed_energy < energy_cost:
		return false
	cursed_energy = maxf(0.0, cursed_energy - energy_cost)
	_on_technique_used(attack_type)
	attack_cooldowns[attack_type] = now + float(data.get("cooldown", 0.5))
	combat_state = "attacking"
	_attack_state_timer = float(data.get("state_time", 0.4))
	_attack_token += 1
	var token := _attack_token
	if attack_type == "hand_to_hand":
		_h2h_combo = _h2h_combo + 1 if now - _last_h2h_time < 0.85 else 1
		_h2h_combo = clampi(_h2h_combo, 1, 3)
		_last_h2h_time = now
	if opponent != null and is_instance_valid(opponent):
		_face_direction(opponent.position - position, 1.0)
	var animation_name := str(ATTACK_ANIMATION.get(attack_type, attack_type))
	_play_animation(animation_name)
	_play_attack_sfx(animation_name)
	technique_released.emit(attack_type, power_ratio)
	if opponent != null and is_instance_valid(opponent):
		opponent.observe_technique_release(attack_type, power_ratio)
	if power_ratio > 1.05 and effects_root != null and effects_root.has_method("spawn_peak_release"):
		effects_root.spawn_peak_release(self, attack_type, power_ratio)
	if effects_root != null and effects_root.has_method("spawn_attack"):
		var deflected := opponent != null and is_instance_valid(opponent) and opponent.deflects_technique(attack_type)
		if deflected and effects_root.has_method("spawn_ranged_dismantle") and effects_root.has_method("spawn_sword_deflection"):
			var projectile_target := opponent.global_position + Vector3.UP * 1.4
			if target_position is Vector3:
				projectile_target = target_position
			effects_root.spawn_sword_deflection(opponent, global_position + Vector3.UP * 1.5, projectile_target)
			effects_root.spawn_ranged_dismantle(global_position + Vector3.UP * 1.5, projectile_target, true)
		else:
			effects_root.spawn_attack(attack_type, self, opponent, target_position, power_ratio)
	stats_changed.emit()
	await get_tree().create_timer(float(data.get("hit_delay", 0.12))).timeout
	if token == _attack_token and is_alive() and combat_enabled:
		_resolve_attack(attack_type, target_position, power_ratio)
	return true

func _resolve_attack(attack_type: String, target_position: Variant = null, power_ratio: float = 1.0) -> void:
	var data: Dictionary = ATTACK_DATA[attack_type]
	var impact_position := global_position
	if target_position is Vector3:
		impact_position = target_position
	var output_scale := 1.0 + maxf(0.0, power_ratio - 1.0) * 0.35
	if data.has("terrain_radius"):
		terrain_dismantled.emit(impact_position, float(data.terrain_radius) * output_scale, attack_type)
	if attack_type == "environmental_dismantle":
		return
	if opponent == null or not is_instance_valid(opponent) or not opponent.is_alive():
		return
	if opponent.deflects_technique(attack_type):
		opponent.technique_deflected.emit(attack_type)
		return
	var in_range := global_position.distance_to(opponent.global_position) <= float(data.get("range", 5.0))
	if attack_type == "cleave_spiderweb":
		in_range = opponent.global_position.distance_to(impact_position) <= float(data.get("terrain_radius", 8.0)) * output_scale
	if not in_range:
		return
	var amount := float(data.get("damage", 0.0)) * damage_multiplier * maxf(1.0, power_ratio)
	amount *= get_learned_power(attack_type)
	amount *= maxf(0.72, 1.0 - brain_burnout / 360.0)
	if domain_active:
		amount *= DOMAIN_DAMAGE_MULTIPLIER
	if technique_infused and attack_type == "hand_to_hand":
		amount *= 1.6
	if attack_type == "hand_to_hand":
		amount *= 1.0 + float(_h2h_combo - 1) * 0.28
	amount = opponent.apply_resistance(amount, attack_type)
	var direction := (opponent.global_position - impact_position).normalized()
	if direction.length_squared() < 0.01:
		direction = (opponent.global_position - global_position).normalized()
	var knockback := float(data.get("knockback", 0.0)) * (1.0 + maxf(0.0, power_ratio - 1.0) * 0.25)
	if attack_type == "hand_to_hand" and _h2h_combo >= 3:
		knockback *= 2.2
	opponent.take_damage(amount, self, attack_type, direction, knockback)
	attack_landed.emit(attack_type, opponent)

func observe_technique_release(_attack_type: String, _power_ratio: float = 1.0) -> void:
	pass

func cancel_charge() -> void:
	pass

func deflects_technique(_attack_type: String) -> bool:
	return false

func take_damage(amount: float, instigator: Node, attack_type: String = "", knockback_direction: Vector3 = Vector3.ZERO, knockback_force: float = 0.0) -> void:
	if not is_alive() or amount <= 0.0:
		return
	if is_dodging:
		amount *= 0.08
	if knockback_force > 0.0:
		_knockback_velocity += Vector3(knockback_direction.x, 0.0, knockback_direction.z).normalized() * knockback_force
	health = maxf(0.0, health - amount)
	stats_changed.emit()
	if health <= 0.0:
		_on_death()
	elif combat_state != "attacking" and not is_dodging:
		_play_animation("hit")

func record_technique(attack_type: String) -> void:
	if not technique_usage_count.has(attack_type):
		technique_usage_count[attack_type] = 0
		technique_resistance[attack_type] = 0.0
		technique_adaptation_target[attack_type] = 0.0
	var uses := int(technique_usage_count[attack_type]) + 1
	technique_usage_count[attack_type] = uses
	var target := clampf(1.0 - pow(0.86, float(uses)), 0.0, 0.68)
	technique_adaptation_target[attack_type] = maxf(float(technique_adaptation_target[attack_type]), target)
	adaptation_started.emit(attack_type, target)

func get_resistance(attack_type: String) -> float:
	return float(technique_resistance.get(attack_type, 0.0))

func get_adaptation_target(attack_type: String) -> float:
	return float(technique_adaptation_target.get(attack_type, 0.0))

func get_adaptation_progress() -> float:
	var target_total := 0.0
	var current_total := 0.0
	for attack_type in technique_adaptation_target:
		target_total += float(technique_adaptation_target[attack_type])
		current_total += get_resistance(str(attack_type))
	if target_total <= 0.0:
		return 0.0
	return clampf(current_total / target_total, 0.0, 1.0)

func get_learned_power(attack_type: String) -> float:
	return 1.0 + get_resistance(attack_type) * 0.55

func get_adaptation_level() -> float:
	var highest := 0.0
	for value in technique_resistance.values():
		highest = maxf(highest, float(value))
	return highest

func apply_resistance(amount: float, attack_type: String) -> float:
	return amount * (1.0 - get_resistance(attack_type))

func dodge(direction: Vector3 = Vector3.ZERO) -> bool:
	if not is_alive() or not combat_enabled or is_dodging or dodge_cooldown_timer > 0.0:
		return false
	var energy_cost := _get_energy_cost(dodge_energy_cost)
	if cursed_energy < energy_cost:
		return false
	cursed_energy = maxf(0.0, cursed_energy - energy_cost)
	_on_technique_used("dodge")
	is_dodging = true
	dodge_timer = dodge_duration
	dodge_cooldown_timer = dodge_cooldown
	combat_state = "dodging"
	_attack_token += 1
	dodge_direction = direction.normalized()
	if dodge_direction.length_squared() < 0.01 and opponent != null:
		dodge_direction = (global_position - opponent.global_position).normalized()
		dodge_direction.y = 0.0
	velocity.x = dodge_direction.x * dodge_speed
	velocity.z = dodge_direction.z * dodge_speed
	_play_animation("dodge")
	_play_sfx(dodge_sfx)
	dodge_started.emit()
	stats_changed.emit()
	return true

func _finish_dodge() -> void:
	is_dodging = false
	dodge_timer = 0.0
	dodge_direction = Vector3.ZERO
	combat_state = "idle"
	velocity.x = 0.0
	velocity.z = 0.0
	dodge_ended.emit()

func infuse_technique() -> bool:
	if not is_alive() or not combat_enabled or cursed_energy < _get_energy_cost(technique_infuse_cost):
		return false
	cursed_energy = maxf(0.0, cursed_energy - _get_energy_cost(technique_infuse_cost))
	_on_technique_used("technique_infuse")
	technique_infused = true
	_technique_timer = technique_infuse_duration
	stats_changed.emit()
	if effects_root != null and effects_root.has_method("spawn_infusion"):
		effects_root.spawn_infusion(self)
	return true

func activate_fuga() -> bool:
	var energy_cost := _get_energy_cost(FUGA_ENERGY_COST)
	if not is_alive() or not combat_enabled or fuga_active or cursed_energy < energy_cost:
		return false
	cursed_energy = maxf(0.0, cursed_energy - energy_cost)
	_on_technique_used("fuga")
	fuga_active = true
	fuga_timer = FUGA_DURATION
	_play_animation("fuga")
	_play_sfx(fuga_sfx)
	stats_changed.emit()
	_on_fuga_activate()
	return true

func deactivate_fuga() -> void:
	fuga_active = false
	fuga_timer = 0.0
	if combat_state != "attacking" and combat_state != "dead":
		combat_state = "idle"

func activate_domain_expansion() -> bool:
	var energy_cost := _get_energy_cost(DOMAIN_ENERGY_COST)
	if not is_alive() or not combat_enabled or domain_active or cursed_energy < energy_cost:
		return false
	cursed_energy = maxf(0.0, cursed_energy - energy_cost)
	_on_technique_used("domain_expansion")
	domain_active = true
	domain_timer = DOMAIN_DURATION
	_domain_damage_timer = 0.0
	combat_state = "in_domain"
	_play_animation("domain_expansion")
	_play_sfx(domain_sfx)
	stats_changed.emit()
	_on_domain_activate()
	return true

func deactivate_domain_expansion() -> void:
	domain_active = false
	domain_timer = 0.0
	_domain_damage_timer = 0.0
	if combat_state == "in_domain":
		combat_state = "idle"

func _apply_domain_pressure(delta: float) -> void:
	if opponent == null or not is_instance_valid(opponent) or not opponent.is_alive():
		return
	_domain_damage_timer += delta
	while _domain_damage_timer >= 0.22:
		_domain_damage_timer -= 0.22
		var amount := DOMAIN_DAMAGE_PER_SECOND + opponent.max_health * 0.028 + opponent.cursed_energy * 0.012
		amount *= get_learned_power("cleave")
		amount *= maxf(0.72, 1.0 - brain_burnout / 360.0)
		var final_damage := opponent.apply_resistance(amount, "cleave")
		opponent.take_damage(final_damage, self, "cleave")
		opponent.record_technique("cleave")
		domain_targeted.emit("cleave", opponent, final_damage)

func _on_domain_activate() -> void:
	pass

func _on_fuga_activate() -> void:
	pass

func _on_death() -> void:
	combat_state = "dead"
	domain_active = false
	fuga_active = false
	velocity = Vector3.ZERO
	_play_animation("death")
	died.emit(self)

func _play_attack_sfx(attack_type: String) -> void:
	if attack_type.contains("cleave"):
		_play_sfx(cleave_sfx)
	elif attack_type.contains("slash"):
		_play_sfx(slash_sfx)
	elif attack_type.contains("dismantle"):
		_play_sfx(dismantle_sfx)
	elif attack_type == "divine_flame":
		_play_sfx(fuga_sfx)
	elif attack_type == "hand_to_hand":
		_play_sfx(hand_to_hand_sfx)
	elif attack_type == "hand_to_hand_technique":
		_play_sfx(technique_h2h_sfx)

func _play_sfx(path: String) -> void:
	if path == "" or audio_player == null:
		return
	if not sfx_cache.has(path):
		var stream := load(path) as AudioStream
		if stream == null:
			return
		sfx_cache[path] = stream
	audio_player.stream = sfx_cache[path]
	audio_player.volume_db = linear_to_db(maxf(0.0001, sfx_volume))
	audio_player.play()

func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	audio_player.volume_db = linear_to_db(maxf(0.0001, sfx_volume))
