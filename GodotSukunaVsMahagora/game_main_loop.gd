class_name GameMainLoop
extends SceneTree

var sukuna: Node
var mahagora: Node
var effects_root: Node2D
var environment: Node2D
var landscape_layers: Array = []

# Animation frame mappings (3 frames per action from extracted videos)
var sukuna_animations: Dictionary = {
	"idle": ["res://assets/sukuna/sukuna_stand.png", "res://assets/sukuna/sukuna_idle.png", "res://assets/sukuna/sukuna_attack.png"],
	"cleave": ["res://assets/sukuna/sukuna_stand.png", "res://assets/sukuna/sukuna_idle.png", "res://assets/sukuna/sukuna_attack.png"],
	"slash": ["res://assets/sukuna/sukuna_stand.png", "res://assets/sukuna/sukuna_idle.png", "res://assets/sukuna/sukuna_attack.png"],
	"dismantle": ["res://assets/sukuna/sukuna_stand.png", "res://assets/sukuna/sukuna_idle.png", "res://assets/sukuna/sukuna_attack.png"],
	"hand_to_hand": ["res://assets/sukuna/sukuna_stand.png", "res://assets/sukuna/sukuna_idle.png", "res://assets/sukuna/sukuna_attack.png"],
}

var mahagora_animations: Dictionary = {
	"idle": ["res://assets/mahagora/mahagora_stand.png", "res://assets/mahagora/mahagora_idle.png", "res://assets/mahagora/mahagora_attack.png"],
	"cleave": ["res://assets/mahagora/mahagora_stand.png", "res://assets/mahagora/mahagora_idle.png", "res://assets/mahagora/mahagora_attack.png"],
	"slash": ["res://assets/mahagora/mahagora_stand.png", "res://assets/mahagora/mahagora_idle.png", "res://assets/mahagora/mahagora_attack.png"],
	"dismantle": ["res://assets/mahagora/mahagora_stand.png", "res://assets/mahagora/mahagora_idle.png", "res://assets/mahagora/mahagora_attack.png"],
	"hand_to_hand": ["res://assets/mahagora/mahagora_stand.png", "res://assets/mahagora/mahagora_idle.png", "res://assets/mahagora/mahagora_attack.png"],
}

var domain_frames: Array = ["res://assets/effects/domain/domain_01.png", "res://assets/effects/domain/domain_02.png"]
var fuga_frames: Array = ["res://assets/effects/fuga/fuga_01.png", "res://assets/effects/fuga/fuga_02.png"]
var cleave_frames: Array = ["res://assets/effects/attacks/cleave_01.png"]
var slash_frames: Array = ["res://assets/effects/attacks/slash_01.png"]
var dismantle_frames: Array = ["res://assets/effects/attacks/dismantle_01.png"]

var landscape_textures: Array = [
	"res://assets/environments/landscape_01.png",
	"res://assets/environments/landscape_02.png",
	"res://assets/environments/landscape_03.png"
]

func _initialize() -> void:
	print("Sukuna vs Mahagora - Starting Game")
	
	var root = get_root()
	
	var main = Node2D.new()
	main.name = "Main"
	root.add_child(main)
	set_current_scene(main)
	
	# === ENVIRONMENT SYSTEM ===
	environment = Node2D.new()
	environment.name = "Environment"
	main.add_child(environment)
	
	# Create 3 parallax landscape layers
	var layer_scales: Array = [Vector2(1.5, 1.5), Vector2(1.2, 1.2), Vector2(1.0, 1.0)]
	var layer_speeds: Array = [20.0, 40.0, 60.0]
	var layer_positions: Array = [Vector2(-100, 100), Vector2(-200, 50), Vector2(-300, 0)]
	
	for i in range(3):
		var layer = Node2D.new()
		layer.name = "LandscapeLayer" + str(i)
		layer.position = layer_positions[i]
		environment.add_child(layer)
		
		var sprite = Sprite2D.new()
		sprite.texture = load(landscape_textures[i])
		sprite.scale = layer_scales[i]
		sprite.position = Vector2(640, 360)
		layer.add_child(sprite)
		
		landscape_layers.append({
			"node": layer,
			"speed": layer_speeds[i],
			"sprite": sprite,
			"offset": 0.0
		})
	
	# === EFFECTS ROOT ===
	effects_root = Node2D.new()
	effects_root.name = "EffectsRoot"
	effects_root.add_to_group("effects_root")
	main.add_child(effects_root)
	
	# Load BaseCharacter first, then Sukuna/Mahagora
	load("res://base_character.gd")
	var sukuna_script: Script = load("res://sukuna_character.gd")
	var mahagora_script: Script = load("res://mahagora_character.gd")
	
	# === SUKUNA ===
	sukuna = CharacterBody2D.new()
	sukuna.name = "Sukuna"
	sukuna.position = Vector2(300, 400)
	sukuna.set_script(sukuna_script)
	main.add_child(sukuna)
	
	# Sukuna animated sprite using extracted frames
	var sukuna_sprite = AnimatedSprite2D.new()
	sukuna_sprite.name = "SukunaSprite"
	sukuna_sprite.position = Vector2(0, -50)
	sukuna_sprite.scale = Vector2(2.0, 2.0)
	sukuna.add_child(sukuna_sprite)
	
	# Create animations from extracted frames
	var sukuna_anim_player = AnimationPlayer.new()
	sukuna_anim_player.name = "SukunaAnimPlayer"
	sukuna.add_child(sukuna_anim_player)
	
	sukuna_sprite.frames = _create_sprite_frames(sukuna_animations)
	sukuna_sprite.animation = "idle"
	sukuna_sprite.play()
	
	# === MAHAGORA ===
	mahagora = CharacterBody2D.new()
	mahagora.name = "Mahagora"
	mahagora.position = Vector2(900, 400)
	mahagora.set_script(mahagora_script)
	main.add_child(mahagora)
	
	# Mahagora animated sprite using extracted frames
	var mahagora_sprite = AnimatedSprite2D.new()
	mahagora_sprite.name = "MahagoraSprite"
	mahagora_sprite.position = Vector2(0, -50)
	mahagora_sprite.scale = Vector2(2.0, 2.0)
	mahagora.add_child(mahagora_sprite)
	
	var mahagora_anim_player = AnimationPlayer.new()
	mahagora_anim_player.name = "MahagoraAnimPlayer"
	mahagora.add_child(mahagora_anim_player)
	
	mahagora_sprite.frames = _create_sprite_frames(mahagora_animations)
	mahagora_sprite.animation = "idle"
	mahagora_sprite.play()
	
	# Set opponent references
	sukuna.opponent = mahagora
	mahagora.opponent = sukuna
	
	# === DOMAIN VFX (animated) ===
	var domain_vfx = AnimatedSprite2D.new()
	domain_vfx.texture = load(domain_frames[0])
	domain_vfx.position = Vector2(640, 360)
	domain_vfx.scale = Vector2(4.0, 4.0)
	domain_vfx.visible = false
	domain_vfx.name = "DomainVFX"
	effects_root.add_child(domain_vfx)
	
	# === FUGA VFX (animated) ===
	var fuga_vfx = AnimatedSprite2D.new()
	fuga_vfx.texture = load(fuga_frames[0])
	fuga_vfx.position = Vector2(0, 0)
	fuga_vfx.scale = Vector2(2.0, 2.0)
	fuga_vfx.visible = false
	fuga_vfx.name = "FugaVFX"
	effects_root.add_child(fuga_vfx)
	
	# === ATTACK VFX SPRITES ===
	var cleave_vfx = AnimatedSprite2D.new()
	cleave_vfx.texture = load(cleave_frames[0])
	cleave_vfx.position = Vector2(500, 300)
	cleave_vfx.scale = Vector2(1.5, 1.5)
	cleave_vfx.visible = false
	cleave_vfx.name = "CleaveVFX"
	effects_root.add_child(cleave_vfx)
	
	var slash_vfx = AnimatedSprite2D.new()
	slash_vfx.texture = load(slash_frames[0])
	slash_vfx.position = Vector2(700, 300)
	slash_vfx.scale = Vector2(1.5, 1.5)
	slash_vfx.visible = false
	slash_vfx.name = "SlashVFX"
	effects_root.add_child(slash_vfx)
	
	var dismantle_vfx = AnimatedSprite2D.new()
	dismantle_vfx.texture = load(dismantle_frames[0])
	dismantle_vfx.position = Vector2(500, 300)
	dismantle_vfx.scale = Vector2(2.0, 2.0)
	dismantle_vfx.visible = false
	dismantle_vfx.name = "DismantleVFX"
	effects_root.add_child(dismantle_vfx)
	
	# === ATTACK HUD ===
	var hud = CanvasLayer.new()
	hud.name = "AttackHUD"
	add_child(hud)
	
	var vbox = VBoxContainer.new()
	vbox.position = Vector2(20, 20)
	hud.add_child(vbox)
	
	var row1 = HBoxContainer.new()
	vbox.add_child(row1)
	
	_attack_button(row1, "Q - Cleave", func(): _call(sukuna, "cleave"))
	_attack_button(row1, "W - Slash", func(): _call(sukuna, "slash"))
	_attack_button(row1, "E - Dismantle", func(): _call(sukuna, "dismantle"))
	
	var row2 = HBoxContainer.new()
	vbox.add_child(row2)
	
	_attack_button(row2, "R - Hand to Hand", func(): _call(sukuna, "hand_to_hand"))
	_attack_button(row2, "F - Domain Expansion", func(): _call(sukuna, "domain_expansion_malevolent_shrine"))
	_attack_button(row2, "V - Fuga", func(): _call(sukuna, "fuga"))
	
	var status = Label.new()
	status.text = "Sukuna vs Mahagora - Story Mode"
	vbox.add_child(status)
	
	print("Sukuna vs Mahagora - Game Running! Q/W/E/R/F/V to attack")

func _create_sprite_frames(anim_dict: Dictionary) -> SpriteFrames:
	var frames = SpriteFrames.new()
	
	for anim_name in anim_dict.keys():
		var tex_array: Array = []
		for tex_path in anim_dict[anim_name]:
			tex_array.append(load(tex_path))
		frames.add_animation(anim_name, tex_array)
		frames.set_animation_loop(anim_name, true)
		frames.set_animation_speed(anim_name, 10.0)
	
	return frames

func _attack_button(container: Container, label: String, callback: Callable) -> void:
	var btn = Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(160, 50)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.add_child(btn)
	btn.pressed.connect(callback)

func _call(target: Object, method: String) -> void:
	if target.has_method(method):
		target.call(method)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_Q: _call(sukuna, "cleave")
			KEY_W: _call(sukuna, "slash")
			KEY_E: _call(sukuna, "dismantle")
			KEY_R: _call(sukuna, "hand_to_hand")
			KEY_F: _call(sukuna, "domain_expansion_malevolent_shrine")
			KEY_V: _call(sukuna, "fuga")

func _process(delta: float) -> void:
	# Update parallax environment
	if environment:
		for layer_data in landscape_layers:
			layer_data.offset += layer_data.speed * delta
			if layer_data.offset > 1280:
				layer_data.offset -= 1280
			layer_data.node.position.x = layer_data.offset - 300

func _idle(delta: float) -> void:
	pass

func _finalize() -> void:
	print("Sukuna vs Mahagora - Shutting down")

func _notification(what: int) -> void:
	pass
