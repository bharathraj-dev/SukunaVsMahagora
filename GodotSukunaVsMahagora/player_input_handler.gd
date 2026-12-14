class_name PlayerInputHandler
extends Node

@export var sukuna: SukunaCharacter
@export var mahagora: MahagoraCharacter
@export var game_manager: GameManager

func _unhandled_input(event: InputEvent) -> void:
	if not game_manager.sukuna_attack_options_enabled:
		return
	if event is InputEventKey and event.pressed:
		_match_key(event.keycode)

func _match_key(key: int) -> void:
	match key:
		KEY_Q: _on_cleave()
		KEY_W: _on_slash()
		KEY_E: _on_dismantle()
		KEY_R: _on_hand_to_hand()
		KEY_F: _on_domain()
		KEY_V: _on_fuga()

func _on_cleave() -> void:
	if sukuna: sukuna.cleave()
	if mahagora: mahagora.cleave()

func _on_slash() -> void:
	if sukuna: sukuna.slash()
	if mahagora: mahagora.slash()

func _on_dismantle() -> void:
	if sukuna: sukuna.dismantle()
	if mahagora: mahagora.dismantle()

func _on_hand_to_hand() -> void:
	if sukuna: sukuna.hand_to_hand()
	if mahagora: mahagora.hand_to_hand()

func _on_domain() -> void:
	if sukuna: sukuna.domain_expansion_malevolent_shrine()
	if mahagora: mahagora.domain_expansion()

func _on_fuga() -> void:
	if sukuna: sukuna.fuga()
	if mahagora: mahagora.fuga()
