class_name SukunaCharacter
extends BaseCharacter

signal charge_changed(attack_type: String, ratio: float)
signal charge_peaked(attack_type: String)
signal peak_attack_released(attack_type: String, ratio: float)

const BODY_RCT_ENERGY_COST := 45.0
const BODY_RCT_DURATION := 4.0
const BODY_RCT_COOLDOWN := 11.0
const BODY_RCT_HEAL_RATE := 105.0
const BODY_RCT_ENERGY_DRAIN := 14.0
const BRAIN_RCT_ENERGY_COST := 35.0
const BRAIN_RCT_DURATION := 3.0
const BRAIN_RCT_COOLDOWN := 9.0
const BRAIN_RCT_RECOVERY_RATE := 42.0
const BRAIN_RCT_ENERGY_DRAIN := 8.0
const MAX_CHARGE_MULTIPLIER := 3.0

var body_rct_active: bool = false
var body_rct_timer: float = 0.0
var body_rct_cooldown_timer: float = 0.0
var brain_rct_active: bool = false
var brain_rct_timer: float = 0.0
var brain_rct_cooldown_timer: float = 0.0
var charging_attack: String = ""
var charge_elapsed: float = 0.0
var charge_duration: float = 1.0
var charge_aura: Node3D
var _charge_peak_announced: bool = false

func _ready() -> void:
	display_name = "SUKUNA"
	team = "player"
	max_health = 1600.0
	health = 1600.0
	max_cursed_energy = 1000.0
	cursed_energy = 1000.0
	energy_regen = 26.0
	move_speed = 7.2
	model_path = "res://assets/generated/sukuna.glb"
	cleave_sfx = "res://assets/sounds/cleave.wav"
	slash_sfx = "res://assets/sounds/slash.wav"
	dismantle_sfx = "res://assets/sounds/dismantle.wav"
	hand_to_hand_sfx = "res://assets/sounds/hand_to_hand.wav"
	technique_h2h_sfx = "res://assets/sounds/hand_to_hand.wav"
	domain_sfx = ""
	fuga_sfx = ""
	dodge_sfx = "res://assets/sounds/slash.wav"
	super._ready()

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

func cleave_spiderweb() -> void:
	perform_attack("cleave_spiderweb", _surface_target(5.5, 0.08))

func ranged_dismantle() -> void:
	perform_attack("ranged_dismantle")

func environmental_dismantle() -> void:
	perform_attack("environmental_dismantle", _surface_target(9.0, 0.1))

func divine_flame() -> void:
	perform_attack("divine_flame")

func _surface_target(distance: float, height: float) -> Vector3:
	var direction := -model_root.global_transform.basis.z
	direction.y = 0.0
	var surface := global_position + direction.normalized() * distance
	surface.y = height
	return surface

func get_charge_duration(attack_type: String) -> float:
	var data: Dictionary = ATTACK_DATA.get(attack_type, {})
	if data.is_empty():
		return 0.0
	return clampf(0.72 + float(data.get("state_time", 0.4)) * 0.35 + float(data.get("energy", 0.0)) * 0.004, 0.8, 1.55)

func get_charge_ratio() -> float:
	if charging_attack.is_empty() or charge_duration <= 0.0:
		return 0.0
	return clampf(charge_elapsed / charge_duration, 0.0, 1.0)

func get_charge_power() -> float:
	return lerpf(1.0, MAX_CHARGE_MULTIPLIER, get_charge_ratio())

func can_charge_attack(attack_type: String) -> bool:
	if not is_alive() or not combat_enabled or is_dodging or combat_state != "idle" or not ATTACK_DATA.has(attack_type):
		return false
	if Time.get_ticks_msec() / 1000.0 < float(attack_cooldowns.get(attack_type, 0.0)):
		return false
	if cursed_energy < _get_energy_cost(float(ATTACK_DATA[attack_type].get("energy", 0.0))):
		return false
	if attack_type == "hand_to_hand_technique" and not technique_infused:
		return false
	return true

func begin_charge(attack_type: String) -> bool:
	if not can_charge_attack(attack_type):
		return false
	if not charging_attack.is_empty() and charging_attack != attack_type:
		cancel_charge()
	charging_attack = attack_type
	charge_duration = get_charge_duration(attack_type)
	charge_elapsed = 0.0
	_charge_peak_announced = false
	combat_state = "charging"
	_play_animation("idle", true)
	if opponent != null and is_instance_valid(opponent):
		_face_direction(opponent.global_position - global_position, 1.0)
	if effects_root != null and effects_root.has_method("spawn_charge_aura"):
		charge_aura = effects_root.spawn_charge_aura(self)
	charge_changed.emit(attack_type, 0.0)
	return true

func release_charge() -> bool:
	if charging_attack.is_empty():
		return false
	var attack_type := charging_attack
	var ratio := get_charge_ratio()
	var target_position: Variant = null
	if attack_type == "cleave_spiderweb":
		target_position = _surface_target(5.5, 0.08)
	elif attack_type == "environmental_dismantle":
		target_position = _surface_target(9.0, 0.1)
	cancel_charge()
	await perform_attack(attack_type, target_position, lerpf(1.0, MAX_CHARGE_MULTIPLIER, ratio))
	peak_attack_released.emit(attack_type, ratio)
	return true
func cancel_charge() -> void:
	if charging_attack.is_empty() and charge_aura == null:
		return
	charging_attack = ""
	charge_elapsed = 0.0
	charge_duration = 1.0
	_charge_peak_announced = false
	if combat_state == "charging":
		combat_state = "idle"
	if effects_root != null and effects_root.has_method("clear_charge_aura"):
		effects_root.clear_charge_aura(charge_aura)
	charge_aura = null
	charge_changed.emit("", 0.0)

func domain_expansion_malevolent_shrine() -> void:
	activate_domain_expansion()

func fuga() -> void:
	activate_fuga()

func dodge(direction: Vector3 = Vector3.ZERO) -> bool:
	cancel_charge()
	return super.dodge(direction)

func _on_domain_activate() -> void:
	if effects_root != null and effects_root.has_method("spawn_domain"):
		effects_root.spawn_domain(self)
	if effects_root != null and effects_root.has_method("spawn_domain_cleave_rain"):
		effects_root.spawn_domain_cleave_rain(self, BaseCharacter.DOMAIN_RADIUS)
	if effects_root != null and effects_root.has_method("spawn_domain_dismantle_wave"):
		effects_root.spawn_domain_dismantle_wave(global_position, BaseCharacter.DOMAIN_RADIUS)

func _on_fuga_activate() -> void:
	if effects_root != null and effects_root.has_method("spawn_fuga"):
		effects_root.spawn_fuga(self)

func _physics_process(delta: float) -> void:
	body_rct_cooldown_timer = maxf(0.0, body_rct_cooldown_timer - delta)
	brain_rct_cooldown_timer = maxf(0.0, brain_rct_cooldown_timer - delta)
	if not is_alive() or not combat_enabled:
		cancel_charge()
		_end_body_rct()
		_end_brain_rct()
		super._physics_process(delta)
		return
	if not charging_attack.is_empty():
		charge_elapsed = minf(charge_duration, charge_elapsed + delta)
		var charge_ratio := get_charge_ratio()
		if effects_root != null and effects_root.has_method("update_charge_aura"):
			effects_root.update_charge_aura(charge_aura, charge_ratio, delta)
		charge_changed.emit(charging_attack, charge_ratio)
		if charge_ratio >= 1.0 and not _charge_peak_announced:
			_charge_peak_announced = true
			charge_peaked.emit(charging_attack)
	if body_rct_active:
		body_rct_timer -= delta
		cursed_energy = maxf(0.0, cursed_energy - BODY_RCT_ENERGY_DRAIN * delta)
		health = minf(max_health, health + BODY_RCT_HEAL_RATE * delta)
		stats_changed.emit()
		if body_rct_timer <= 0.0 or cursed_energy <= 0.0 or health >= max_health:
			_end_body_rct()
	if brain_rct_active:
		brain_rct_timer -= delta
		cursed_energy = maxf(0.0, cursed_energy - BRAIN_RCT_ENERGY_DRAIN * delta)
		brain_burnout = maxf(0.0, brain_burnout - BRAIN_RCT_RECOVERY_RATE * delta)
		stats_changed.emit()
		if brain_rct_timer <= 0.0 or cursed_energy <= 0.0 or brain_burnout <= 0.0:
			_end_brain_rct()
	if brain_burnout > 80.0:
		health = maxf(0.0, health - (brain_burnout - 80.0) * 0.08 * delta)
		stats_changed.emit()
		if health <= 0.0:
			_on_death()
	super._physics_process(delta)

func activate_body_rct() -> bool:
	cancel_charge()
	if not is_alive() or not combat_enabled or body_rct_active or body_rct_cooldown_timer > 0.0:
		return false
	if health >= max_health or cursed_energy < _get_energy_cost(BODY_RCT_ENERGY_COST):
		return false
	cursed_energy = maxf(0.0, cursed_energy - _get_energy_cost(BODY_RCT_ENERGY_COST))
	body_rct_active = true
	body_rct_timer = BODY_RCT_DURATION
	body_rct_cooldown_timer = BODY_RCT_COOLDOWN
	if effects_root != null and effects_root.has_method("spawn_rct"):
		effects_root.spawn_rct(self, false)
	stats_changed.emit()
	return true

func activate_brain_rct() -> bool:
	cancel_charge()
	if not is_alive() or not combat_enabled or brain_rct_active or brain_rct_cooldown_timer > 0.0:
		return false
	if brain_burnout <= 0.0 or cursed_energy < _get_energy_cost(BRAIN_RCT_ENERGY_COST):
		return false
	cursed_energy = maxf(0.0, cursed_energy - _get_energy_cost(BRAIN_RCT_ENERGY_COST))
	brain_rct_active = true
	brain_rct_timer = BRAIN_RCT_DURATION
	brain_rct_cooldown_timer = BRAIN_RCT_COOLDOWN
	if effects_root != null and effects_root.has_method("spawn_rct"):
		effects_root.spawn_rct(self, true)
	stats_changed.emit()
	return true

func _end_body_rct() -> void:
	body_rct_active = false
	body_rct_timer = 0.0

func _end_brain_rct() -> void:
	brain_rct_active = false
	brain_rct_timer = 0.0

func _on_technique_used(attack_type: String) -> void:
	var strain := 1.0 + float(ATTACK_DATA.get(attack_type, {}).get("energy", 0.0)) * 0.055
	match attack_type:
		"domain_expansion":
			strain = 18.0
		"fuga":
			strain = 12.0
		"dodge":
			strain = 0.8
		"technique_infuse":
			strain = 4.0
		"ranged_dismantle":
			strain = 5.0
		"cleave_spiderweb":
			strain = 7.0
		"environmental_dismantle":
			strain = 4.0
		"divine_flame":
			strain = 26.0
	_add_brain_burnout(strain)

func _on_death() -> void:
	cancel_charge()
	_end_body_rct()
	_end_brain_rct()
	super._on_death()
