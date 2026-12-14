class_name CombatSettings
extends Resource

@export var attack_database: Dictionary = {
	"cleave": AttackData.new(),
	"slash": AttackData.new(),
	"dismantle": AttackData.new(),
	"hand_to_hand": AttackData.new(),
	"domain_expansion": AttackData.new(),
	"fuga": AttackData.new()
}

@export var domain_duration: float = 8.0
@export var domain_cooldown: float = 60.0
@export var fuga_speed_multiplier: float = 3.0
@export var fuga_duration: float = 2.0
