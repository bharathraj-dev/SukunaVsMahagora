extends Node3D

const ARENA_PATH := "res://assets/generated/shibuya_arena.glb"
const SHRINE_PATH := "res://assets/generated/malevolent_shrine.glb"
const SHRINE_VISUAL_SCALE: float = 1.25
const DOMAIN_MUSIC_PATH := "res://assets/sounds/domain_music.ogg"
const DOMAIN_VOICE_PATH := "res://assets/sounds/domain_voice.ogg"
const FUGA_VOICE_PATH := "res://assets/sounds/fuga_voice.ogg"

signal finale_fuga_triggered

var world_environment: WorldEnvironment
var environment: Environment
var key_light: DirectionalLight3D
var red_light: OmniLight3D
var cyan_light: OmniLight3D
var arena_root: Node3D
var city_root: ShibuyaCity
var shrine_root: Node3D
var camera: Camera3D
var effects: CombatEffects
var cinematic: CinematicPlayer
var sukuna: SukunaCharacter
var mahagora: MahagoraCharacter

var game_state: String = "title"
var phase: int = 0
var domain_unlocked: bool = false
var adaptation_cinematic_triggered: bool = false
var hand_to_hand_phase_triggered: bool = false
var ash_sequence_started: bool = false
var opening_dismantle_completed: bool = false
var opening_sequence_token: int = 0
var domain_sequence_started: bool = false
var domain_formation_token: int = 0
var domain_formation_timer: float = 0.0
var shrine_tween: Tween
var domain_terrain_timer: float = 0.0
var domain_effect_timer: float = 0.0
var domain_reveal_timer: float = 0.0
var options_return_state: String = "title"
var elapsed_combat_time: float = 0.0
var first_person_view: bool = false
var domain_music_player: AudioStreamPlayer
var domain_voice_player: AudioStreamPlayer
var fuga_voice_player: AudioStreamPlayer

var camera_shake: float = 0.0
var camera_look_target := Vector3.ZERO
var combo_count: int = 0
var combo_timer: float = 0.0
var announcement_timer: float = 0.0
var last_sukuna_health: float = 1600.0

var title_layer: CanvasLayer
var title_panel: Control
var controls_panel: Control
var result_panel: Control
var result_title: Label
var result_subtitle: Label
var hud_layer: CanvasLayer
var options_layer: CanvasLayer
var options_panel: Control

var sukuna_health_bar: ProgressBar
var sukuna_energy_bar: ProgressBar
var sukuna_brain_bar: ProgressBar
var sukuna_health_label: Label
var sukuna_energy_label: Label
var sukuna_brain_label: Label
var mahagora_health_bar: ProgressBar
var mahagora_energy_bar: ProgressBar
var mahagora_health_label: Label
var mahagora_energy_label: Label
var adaptation_bar: ProgressBar
var adaptation_label: Label
var charge_bar: ProgressBar
var charge_label: Label
var phase_label: Label
var objective_label: Label
var announcement_label: Label
var combo_label: Label
var controls_hint: Label
var vignette: ColorRect
var master_slider: HSlider
var sfx_slider: HSlider
var action_buttons: Dictionary = {}
var technique_buttons: Dictionary = {}
var move_buttons: Dictionary = {}
var move_button_state: Dictionary = {"up": false, "down": false, "left": false, "right": false}
var technique_panel: PanelContainer
var technique_toggle: Button
var camera_view_button: Button
var technique_open: bool = false

func _ready() -> void:
	_ensure_audio_buses()
	_build_audio_players()
	_build_world()
	_build_fighters()
	_build_camera()
	effects = CombatEffects.new()
	effects.name = "CombatEffects"
	add_child(effects)
	sukuna.effects_root = effects
	mahagora.effects_root = effects
	_build_hud()
	_build_title_screen()
	_build_options()
	cinematic = CinematicPlayer.new()
	cinematic.name = "CinematicPlayer"
	add_child(cinematic)
	cinematic.completed.connect(_on_cinematic_completed)
	_connect_signals()
	get_viewport().size_changed.connect(_layout_hud)
	_show_title()
	_update_hud()

func _ensure_audio_buses() -> void:
	for bus_name in ["SFX", "Music", "Voice"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, "Master")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(0.82))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), 0.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), -2.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voice"), 1.0)

func _build_audio_players() -> void:
	domain_music_player = AudioStreamPlayer.new()
	domain_music_player.name = "DomainMusic"
	domain_music_player.bus = "Music"
	var music_stream := load(DOMAIN_MUSIC_PATH) as AudioStreamOggVorbis
	if music_stream != null:
		music_stream.loop = true
		domain_music_player.stream = music_stream
	add_child(domain_music_player)
	domain_voice_player = AudioStreamPlayer.new()
	domain_voice_player.name = "DomainVoice"
	domain_voice_player.bus = "Voice"
	domain_voice_player.stream = load(DOMAIN_VOICE_PATH)
	add_child(domain_voice_player)
	fuga_voice_player = AudioStreamPlayer.new()
	fuga_voice_player.name = "FugaVoice"
	fuga_voice_player.bus = "Voice"
	fuga_voice_player.stream = load(FUGA_VOICE_PATH)
	add_child(fuga_voice_player)

func _play_domain_opening_audio(sequence_token: int) -> void:
	domain_music_player.stop()
	domain_voice_player.stop()
	domain_music_player.play()
	await get_tree().create_timer(1.35).timeout
	if sequence_token != domain_formation_token or game_state != "domain_cinematic":
		return
	domain_voice_player.play()

func _stop_domain_audio() -> void:
	domain_music_player.stop()
	domain_voice_player.stop()

func _play_fuga_voice() -> void:
	fuga_voice_player.stop()
	fuga_voice_player.play()

func _build_world() -> void:
	world_environment = WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.012, 0.016, 0.035)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.3, 0.34, 0.52)
	environment.ambient_light_energy = 0.62
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.12
	environment.glow_enabled = true
	environment.glow_intensity = 0.48
	environment.glow_bloom = 0.04
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.035, 0.045, 0.085)
	environment.fog_density = 0.0022
	world_environment.environment = environment
	add_child(world_environment)

	key_light = DirectionalLight3D.new()
	key_light.name = "Moonlight"
	key_light.rotation_degrees = Vector3(-38.0, -28.0, 0.0)
	key_light.light_color = Color(0.72, 0.8, 1.0)
	key_light.light_energy = 1.35
	key_light.shadow_enabled = true
	key_light.directional_shadow_max_distance = 90.0
	add_child(key_light)

	red_light = OmniLight3D.new()
	red_light.name = "ShibuyaRed"
	red_light.position = Vector3(-11.0, 5.5, -9.0)
	red_light.light_color = Color(1.0, 0.025, 0.06)
	red_light.light_energy = 2.8
	red_light.omni_range = 24.0
	add_child(red_light)

	cyan_light = OmniLight3D.new()
	cyan_light.name = "ShibuyaCyan"
	cyan_light.position = Vector3(12.0, 6.0, 10.0)
	cyan_light.light_color = Color(0.06, 0.62, 1.0)
	cyan_light.light_energy = 2.3
	cyan_light.omni_range = 25.0
	add_child(cyan_light)

	var arena_scene := load(ARENA_PATH) as PackedScene
	if arena_scene != null:
		arena_root = arena_scene.instantiate()
		arena_root.name = "ShibuyaArena"
		add_child(arena_root)
	else:
		arena_root = Node3D.new()
		add_child(arena_root)
		var ground_mesh := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(80.0, 80.0)
		ground_mesh.mesh = plane
		var ground_material := StandardMaterial3D.new()
		ground_material.albedo_color = Color(0.035, 0.04, 0.055)
		ground_material.roughness = 0.48
		ground_mesh.material_override = ground_material
		arena_root.add_child(ground_mesh)

	var ground_body := StaticBody3D.new()
	ground_body.name = "ArenaGroundCollision"
	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(80.0, 1.0, 80.0)
	ground_collision.shape = ground_shape
	ground_collision.position.y = -0.5
	ground_body.add_child(ground_collision)
	add_child(ground_body)

	city_root = ShibuyaCity.new()
	city_root.name = "ShibuyaCity500m"
	add_child(city_root)

	var shrine_scene := load(SHRINE_PATH) as PackedScene
	if shrine_scene != null:
		shrine_root = shrine_scene.instantiate()
		shrine_root.name = "MalevolentShrine"
		shrine_root.visible = false
		add_child(shrine_root)

func _build_fighters() -> void:
	sukuna = SukunaCharacter.new()
	sukuna.name = "Sukuna"
	sukuna.position = Vector3(-5.0, 0.12, 0.0)
	sukuna.combat_enabled = false
	add_child(sukuna)
	mahagora = MahagoraCharacter.new()
	mahagora.name = "Mahagora"
	mahagora.position = Vector3(5.0, 0.12, 0.0)
	mahagora.combat_enabled = false
	add_child(mahagora)
	sukuna.opponent = mahagora
	mahagora.opponent = sukuna
	_tune_character_materials(sukuna, true)
	_tune_character_materials(mahagora, false)
	last_sukuna_health = sukuna.health

func _tune_character_materials(character: BaseCharacter, is_sukuna: bool) -> void:
	if character.model_root == null:
		return
	for mesh_node in character.model_root.find_children("*", "MeshInstance3D", true, false):
		var mesh := mesh_node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in range(mesh.mesh.get_surface_count()):
			var source_material := mesh.get_active_material(surface)
			if source_material is StandardMaterial3D:
				var material := source_material as StandardMaterial3D
				material.cull_mode = BaseMaterial3D.CULL_DISABLED
				material.roughness = 0.78
				material.emission_enabled = true
				if is_sukuna:
					material.emission = Color(0.12, 0.002, 0.004)
					material.emission_energy_multiplier = 0.42
				else:
					material.emission = Color(0.018, 0.025, 0.045)
					material.emission_energy_multiplier = 0.32

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "BattleCamera"
	camera.position = Vector3(10.0, 8.5, 15.0)
	camera.fov = 52.0
	camera.near = 0.1
	camera.far = 900.0
	camera.current = true
	add_child(camera)
	camera_look_target = Vector3(0.0, 1.5, 0.0)
	camera.look_at(camera_look_target)

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "CombatHUD"
	hud_layer.layer = 10
	add_child(hud_layer)

	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(root)

	vignette = ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.color = Color(0.65, 0.0, 0.015, 0.42)
	vignette.modulate.a = 0.0
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vignette)

	var sukuna_panel := _make_fighter_panel("SUKUNA", Color(0.85, 0.025, 0.045), false)
	sukuna_health_bar = sukuna_panel.health_bar
	sukuna_energy_bar = sukuna_panel.energy_bar
	sukuna_health_label = sukuna_panel.health_label
	sukuna_energy_label = sukuna_panel.energy_label
	sukuna_brain_bar = sukuna_panel.brain_bar
	sukuna_brain_label = sukuna_panel.brain_label
	root.add_child(sukuna_panel.panel)

	var mahagora_panel := _make_fighter_panel("MAHAGORA", Color(0.12, 0.48, 0.85), true)
	mahagora_health_bar = mahagora_panel.health_bar
	mahagora_energy_bar = mahagora_panel.energy_bar
	mahagora_health_label = mahagora_panel.health_label
	mahagora_energy_label = mahagora_panel.energy_label
	root.add_child(mahagora_panel.panel)

	phase_label = Label.new()
	phase_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	phase_label.position = Vector2(-260, 26)
	phase_label.size = Vector2(520, 30)
	phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phase_label.add_theme_font_size_override("font_size", 17)
	phase_label.add_theme_color_override("font_color", Color(0.93, 0.91, 0.86))
	phase_label.add_theme_color_override("font_outline_color", Color.BLACK)
	phase_label.add_theme_constant_override("outline_size", 6)
	root.add_child(phase_label)

	objective_label = Label.new()
	objective_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	objective_label.position = Vector2(-330, 158)
	objective_label.size = Vector2(660, 24)
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_label.add_theme_font_size_override("font_size", 14)
	objective_label.add_theme_color_override("font_color", Color(0.68, 0.74, 0.86))
	objective_label.add_theme_color_override("font_outline_color", Color.BLACK)
	objective_label.add_theme_constant_override("outline_size", 4)
	root.add_child(objective_label)

	adaptation_label = Label.new()
	adaptation_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	adaptation_label.position = Vector2(-170, 188)
	adaptation_label.size = Vector2(340, 20)
	adaptation_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	adaptation_label.add_theme_font_size_override("font_size", 12)
	adaptation_label.add_theme_color_override("font_color", Color(0.4, 0.75, 1.0))
	root.add_child(adaptation_label)

	adaptation_bar = ProgressBar.new()
	adaptation_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	adaptation_bar.position = Vector2(-150, 210)
	adaptation_bar.size = Vector2(300, 9)
	adaptation_bar.min_value = 0.0
	adaptation_bar.max_value = 100.0
	adaptation_bar.show_percentage = false
	adaptation_bar.add_theme_stylebox_override("background", _bar_background())
	adaptation_bar.add_theme_stylebox_override("fill", _bar_fill(Color(0.2, 0.62, 1.0)))
	root.add_child(adaptation_bar)

	charge_label = Label.new()
	charge_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	charge_label.position = Vector2(-240, 236)
	charge_label.size = Vector2(480, 20)
	charge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	charge_label.add_theme_font_size_override("font_size", 13)
	charge_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.38))
	charge_label.add_theme_color_override("font_outline_color", Color.BLACK)
	charge_label.add_theme_constant_override("outline_size", 6)
	root.add_child(charge_label)

	charge_bar = ProgressBar.new()
	charge_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	charge_bar.position = Vector2(-190, 260)
	charge_bar.size = Vector2(380, 10)
	charge_bar.min_value = 0.0
	charge_bar.max_value = 100.0
	charge_bar.show_percentage = false
	charge_bar.add_theme_stylebox_override("background", _bar_background())
	charge_bar.add_theme_stylebox_override("fill", _bar_fill(Color(1.0, 0.72, 0.16)))
	root.add_child(charge_bar)
	charge_label.hide()
	charge_bar.hide()

	announcement_label = Label.new()
	announcement_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	announcement_label.position = Vector2(-480, -70)
	announcement_label.size = Vector2(960, 120)
	announcement_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	announcement_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	announcement_label.add_theme_font_size_override("font_size", 34)
	announcement_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.85))
	announcement_label.add_theme_color_override("font_outline_color", Color.BLACK)
	announcement_label.add_theme_constant_override("outline_size", 10)
	announcement_label.modulate.a = 0.0
	root.add_child(announcement_label)

	combo_label = Label.new()
	combo_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	combo_label.position = Vector2(-190, -180)
	combo_label.size = Vector2(170, 60)
	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	combo_label.add_theme_font_size_override("font_size", 25)
	combo_label.add_theme_color_override("font_color", Color(1.0, 0.22, 0.12))
	combo_label.add_theme_color_override("font_outline_color", Color.BLACK)
	combo_label.add_theme_constant_override("outline_size", 7)
	combo_label.text = ""
	root.add_child(combo_label)

	var action_bar := HBoxContainer.new()
	action_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	action_bar.position = Vector2(-490, -174)
	action_bar.size = Vector2(980, 68)
	action_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	action_bar.add_theme_constant_override("separation", 5)
	root.add_child(action_bar)
	var actions := [
		["cleave", "Q", "CLEAVE"],
		["slash", "W", "SLASH"],
		["dismantle", "E", "DISMANTLE"],
		["hand_to_hand", "R", "HAND-TO-HAND"],
		["hand_to_hand_technique", "T", "CURSED H2H"],
		["infuse", "G", "INFUSE"],
		["fuga", "SHIFT", "FUGA"],
		["body_rct", "H", "HEAL BODY"],
		["domain", "F", "DOMAIN"],
	]
	for action_data in actions:
		var action: String = action_data[0]
		var key: String = action_data[1]
		var label: String = action_data[2]
		var button := Button.new()
		button.text = key + "\n" + label
		button.custom_minimum_size = Vector2(100, 62)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 12)
		button.add_theme_stylebox_override("normal", _button_style(Color(0.035, 0.045, 0.075, 0.9), Color(0.12, 0.18, 0.28)))
		button.add_theme_stylebox_override("hover", _button_style(Color(0.12, 0.035, 0.055, 0.95), Color(0.72, 0.035, 0.06)))
		button.add_theme_stylebox_override("pressed", _button_style(Color(0.3, 0.025, 0.045, 0.98), Color(0.95, 0.08, 0.09)))
		button.add_theme_stylebox_override("disabled", _button_style(Color(0.02, 0.025, 0.035, 0.75), Color(0.08, 0.09, 0.11)))
		if BaseCharacter.ATTACK_DATA.has(action):
			button.button_down.connect(_begin_action_charge.bind(action))
			button.button_up.connect(_release_action_charge.bind(action))
		else:
			button.pressed.connect(_perform_action.bind(action))
		action_bar.add_child(button)
		action_buttons[action] = button

	controls_hint = Label.new()
	controls_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	controls_hint.position = Vector2(-390, -18)
	controls_hint.size = Vector2(780, 18)
	controls_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_hint.add_theme_font_size_override("font_size", 12)
	controls_hint.add_theme_color_override("font_color", Color(0.58, 0.64, 0.75))
	controls_hint.text = "WASD / ARROWS MOVE  •  V DODGE  •  HOLD ATTACK TO CHARGE  •  F2 SWITCH VIEW"
	root.add_child(controls_hint)
	_build_touch_controls(root)
	hud_layer.hide()

func _build_touch_controls(root: Control) -> void:
	var pad := GridContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	pad.position = Vector2(24, -158)
	pad.size = Vector2(150, 150)
	pad.columns = 3
	pad.add_theme_constant_override("h_separation", 4)
	pad.add_theme_constant_override("v_separation", 4)
	root.add_child(pad)
	var layout := [
		[["", ""], ["up", "▲"], ["", ""]],
		[["left", "◀"], ["", ""], ["right", "▶"]],
		[["", ""], ["down", "▼"], ["", ""]],
	]
	for row in layout:
		for cell in row:
			var direction: String = cell[0]
			if direction.is_empty():
				var spacer := Control.new()
				spacer.custom_minimum_size = Vector2(46, 46)
				pad.add_child(spacer)
				continue
			var button := Button.new()
			button.text = cell[1]
			button.custom_minimum_size = Vector2(46, 46)
			button.focus_mode = Control.FOCUS_NONE
			button.add_theme_font_size_override("font_size", 20)
			button.add_theme_stylebox_override("normal", _button_style(Color(0.025, 0.04, 0.07, 0.86), Color(0.18, 0.3, 0.46)))
			button.add_theme_stylebox_override("pressed", _button_style(Color(0.1, 0.3, 0.5, 0.96), Color(0.25, 0.8, 1.0)))
			button.button_down.connect(_on_move_button_down.bind(direction))
			button.button_up.connect(_on_move_button_up.bind(direction))
			pad.add_child(button)
			move_buttons[direction] = button
	var dodge_button := Button.new()
	dodge_button.text = "V\nDODGE"
	dodge_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	dodge_button.position = Vector2(-136, -146)
	dodge_button.size = Vector2(112, 74)
	dodge_button.focus_mode = Control.FOCUS_NONE
	dodge_button.add_theme_font_size_override("font_size", 15)
	dodge_button.add_theme_stylebox_override("normal", _button_style(Color(0.04, 0.09, 0.13, 0.9), Color(0.08, 0.55, 0.8)))
	dodge_button.add_theme_stylebox_override("hover", _button_style(Color(0.03, 0.24, 0.34, 0.96), Color(0.15, 0.85, 1.0)))
	dodge_button.pressed.connect(_perform_action.bind("dodge"))
	root.add_child(dodge_button)
	action_buttons["dodge"] = dodge_button

	technique_toggle = Button.new()
	technique_toggle.text = "TECHNIQUES  [TAB]"
	technique_toggle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	technique_toggle.position = Vector2(-150, -242)
	technique_toggle.size = Vector2(300, 34)
	technique_toggle.focus_mode = Control.FOCUS_NONE
	technique_toggle.add_theme_font_size_override("font_size", 13)
	technique_toggle.add_theme_stylebox_override("normal", _button_style(Color(0.05, 0.025, 0.045, 0.94), Color(0.55, 0.035, 0.07)))
	technique_toggle.add_theme_stylebox_override("hover", _button_style(Color(0.22, 0.02, 0.04, 0.98), Color(0.95, 0.08, 0.12)))
	technique_toggle.pressed.connect(_toggle_techniques)
	root.add_child(technique_toggle)

	camera_view_button = Button.new()
	camera_view_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	camera_view_button.position = Vector2(170, -242)
	camera_view_button.size = Vector2(170, 34)
	camera_view_button.focus_mode = Control.FOCUS_NONE
	camera_view_button.add_theme_font_size_override("font_size", 13)
	camera_view_button.add_theme_stylebox_override("normal", _button_style(Color(0.025, 0.045, 0.075, 0.94), Color(0.12, 0.32, 0.5)))
	camera_view_button.add_theme_stylebox_override("hover", _button_style(Color(0.02, 0.16, 0.25, 0.98), Color(0.15, 0.72, 1.0)))
	camera_view_button.pressed.connect(_toggle_camera_view)
	root.add_child(camera_view_button)
	_update_camera_view_button()

	technique_panel = PanelContainer.new()
	technique_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	technique_panel.position = Vector2(-450, -554)
	technique_panel.size = Vector2(900, 300)
	technique_panel.add_theme_stylebox_override("panel", _button_style(Color(0.012, 0.018, 0.03, 0.97), Color(0.5, 0.035, 0.065)))
	root.add_child(technique_panel)
	var technique_layout := VBoxContainer.new()
	technique_layout.add_theme_constant_override("separation", 5)
	technique_panel.add_child(technique_layout)
	var groups := [
		["CLEAVE", [["cleave", "Q", "CLEAVE"], ["twin_cleave", "C", "TWIN CLEAVE"], ["cleave_barrage", "X", "BARRAGE"], ["cleave_cross", "1", "CROSS"], ["cleave_spiderweb", "K", "SPIDERWEB"]]],
		["SLASH", [["slash", "W", "SLASH"], ["spiral_slash", "Z", "SPIRAL"], ["thousand_slash", "B", "THOUSAND"], ["slash_rain", "N", "RAIN"]]],
		["DISMANTLE", [["dismantle", "E", "DISMANTLE"], ["dismantle_barrage", "Y", "BARRAGE"], ["dismantle_cross", "U", "CROSS"], ["dismantle_web", "I", "WEB"], ["dismantle_storm", "J", "STORM"]]],
		["RANGED", [["ranged_dismantle", "M", "INVISIBLE CUT"], ["environmental_dismantle", "P", "TERRAIN CUT"]]],
		["FINISHER", [["divine_flame", "0", "DIVINE FLAME"]]],
		["RCT", [["body_rct", "H", "HEAL BODY"], ["brain_rct", "L", "HEAL BRAIN"]]],
	]
	for group in groups:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		technique_layout.add_child(row)
		var category := Label.new()
		category.text = group[0]
		category.custom_minimum_size = Vector2(88, 42)
		category.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		category.add_theme_font_size_override("font_size", 11)
		category.add_theme_color_override("font_color", Color(0.85, 0.3, 0.35))
		row.add_child(category)
		for action_data in group[1]:
			var action: String = action_data[0]
			var key: String = action_data[1]
			var label: String = action_data[2]
			var button := Button.new()
			button.text = key + "  " + label
			button.custom_minimum_size = Vector2(148, 42)
			button.focus_mode = Control.FOCUS_NONE
			button.add_theme_font_size_override("font_size", 11)
			button.add_theme_stylebox_override("normal", _button_style(Color(0.035, 0.04, 0.065, 0.94), Color(0.2, 0.16, 0.24)))
			button.add_theme_stylebox_override("hover", _button_style(Color(0.18, 0.025, 0.045, 0.98), Color(0.85, 0.06, 0.1)))
			button.add_theme_stylebox_override("pressed", _button_style(Color(0.45, 0.02, 0.04, 1.0), Color(1.0, 0.3, 0.32)))
			if BaseCharacter.ATTACK_DATA.has(action):
				button.button_down.connect(_begin_action_charge.bind(action))
				button.button_up.connect(_release_action_charge.bind(action))
			else:
				button.pressed.connect(_perform_action.bind(action))
			row.add_child(button)
			technique_buttons[action] = button
	technique_panel.hide()

func _toggle_techniques() -> void:
	technique_open = not technique_open
	technique_panel.visible = technique_open

func _toggle_camera_view() -> void:
	if game_state not in ["combat", "domain", "fuga_ready", "fuga_finale"]:
		return
	first_person_view = not first_person_view
	_update_camera_view_button()

func _update_camera_view_button() -> void:
	if camera_view_button == null:
		return
	camera_view_button.text = "F2  SUKUNA VIEW" if first_person_view else "F2  THIRD PERSON"
	camera_view_button.modulate = Color(1.2, 0.9, 0.95) if first_person_view else Color.WHITE

func _on_move_button_down(direction: String) -> void:
	move_button_state[direction] = true

func _on_move_button_up(direction: String) -> void:
	move_button_state[direction] = false

func _clear_move_buttons() -> void:
	for direction in move_button_state:
		move_button_state[direction] = false

func _get_move_input() -> Vector3:
	if camera == null:
		return Vector3.ZERO
	var right := camera.global_transform.basis.x
	var forward := -camera.global_transform.basis.z
	right.y = 0.0
	forward.y = 0.0
	right = right.normalized()
	forward = forward.normalized()
	var movement := Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or move_button_state["up"]:
		movement += forward
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or move_button_state["down"]:
		movement -= forward
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or move_button_state["right"]:
		movement += right
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or move_button_state["left"]:
		movement -= right
	return movement.normalized()

func _make_fighter_panel(display_name: String, accent: Color, right_side: bool) -> Dictionary:
	var panel := PanelContainer.new()
	var panel_height := 106 if right_side else 142
	panel.custom_minimum_size = Vector2(350, panel_height)
	if right_side:
		panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		panel.offset_left = -374
		panel.offset_right = -24
	else:
		panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		panel.offset_left = 24
		panel.offset_right = 374
	panel.offset_top = 24
	panel.offset_bottom = 24 + panel_height
	panel.add_theme_stylebox_override("panel", _button_style(Color(0.018, 0.024, 0.042, 0.9), accent.darkened(0.45)))
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 3)
	panel.add_child(layout)
	var name_label := Label.new()
	name_label.text = display_name
	name_label.add_theme_font_size_override("font_size", 19)
	name_label.add_theme_color_override("font_color", accent.lightened(0.35))
	layout.add_child(name_label)
	var health_row := HBoxContainer.new()
	health_row.add_theme_constant_override("separation", 7)
	layout.add_child(health_row)
	var health_caption := Label.new()
	health_caption.text = "HP"
	health_caption.custom_minimum_size.x = 24
	health_caption.add_theme_font_size_override("font_size", 11)
	health_row.add_child(health_caption)
	var health_bar := ProgressBar.new()
	health_bar.custom_minimum_size = Vector2(210, 17)
	health_bar.max_value = 100.0
	health_bar.value = 100.0
	health_bar.show_percentage = false
	health_bar.add_theme_stylebox_override("background", _bar_background())
	health_bar.add_theme_stylebox_override("fill", _bar_fill(accent))
	health_row.add_child(health_bar)
	var health_label := Label.new()
	health_label.custom_minimum_size.x = 72
	health_label.add_theme_font_size_override("font_size", 11)
	health_row.add_child(health_label)
	var energy_row := HBoxContainer.new()
	energy_row.add_theme_constant_override("separation", 7)
	layout.add_child(energy_row)
	var energy_caption := Label.new()
	energy_caption.text = "CE"
	energy_caption.custom_minimum_size.x = 24
	energy_caption.add_theme_font_size_override("font_size", 11)
	energy_row.add_child(energy_caption)
	var energy_bar := ProgressBar.new()
	energy_bar.custom_minimum_size = Vector2(210, 11)
	energy_bar.max_value = 100.0
	energy_bar.value = 100.0
	energy_bar.show_percentage = false
	energy_bar.add_theme_stylebox_override("background", _bar_background())
	energy_bar.add_theme_stylebox_override("fill", _bar_fill(Color(0.12, 0.72, 0.95)))
	energy_row.add_child(energy_bar)
	var energy_label := Label.new()
	energy_label.custom_minimum_size.x = 72
	energy_label.add_theme_font_size_override("font_size", 11)
	energy_row.add_child(energy_label)
	var brain_bar: ProgressBar = null
	var brain_label: Label = null
	if not right_side:
		var brain_row := HBoxContainer.new()
		brain_row.add_theme_constant_override("separation", 7)
		layout.add_child(brain_row)
		var brain_caption := Label.new()
		brain_caption.text = "BRAIN"
		brain_caption.custom_minimum_size.x = 34
		brain_caption.add_theme_font_size_override("font_size", 10)
		brain_row.add_child(brain_caption)
		brain_bar = ProgressBar.new()
		brain_bar.custom_minimum_size = Vector2(200, 9)
		brain_bar.max_value = 100.0
		brain_bar.show_percentage = false
		brain_bar.add_theme_stylebox_override("background", _bar_background())
		brain_bar.add_theme_stylebox_override("fill", _bar_fill(Color(0.18, 0.8, 0.64)))
		brain_row.add_child(brain_bar)
		brain_label = Label.new()
		brain_label.custom_minimum_size.x = 72
		brain_label.add_theme_font_size_override("font_size", 10)
		brain_row.add_child(brain_label)
	return {
		"panel": panel,
		"health_bar": health_bar,
		"energy_bar": energy_bar,
		"brain_bar": brain_bar,
		"health_label": health_label,
		"energy_label": energy_label,
		"brain_label": brain_label,
	}

func _bar_background() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.02, 0.03, 0.95)
	style.border_color = Color(0.2, 0.24, 0.32, 0.55)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	return style

func _bar_fill(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(3)
	return style

func _button_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0
	return style

func _build_title_screen() -> void:
	title_layer = CanvasLayer.new()
	title_layer.name = "TitleScreen"
	title_layer.layer = 15
	add_child(title_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_layer.add_child(root)
	var background := TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.texture = load("res://assets/cinematic/title_background.jpg") as Texture2D
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	root.add_child(background)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.005, 0.008, 0.018, 0.68)
	root.add_child(shade)

	title_panel = Control.new()
	title_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(title_panel)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	layout.position = Vector2(-270, -235)
	layout.size = Vector2(540, 470)
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_theme_constant_override("separation", 8)
	title_panel.add_child(layout)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 30
	layout.add_child(spacer)
	var sukuna_title := Label.new()
	sukuna_title.text = "SUKUNA"
	sukuna_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sukuna_title.add_theme_font_size_override("font_size", 64)
	sukuna_title.add_theme_color_override("font_color", Color(0.95, 0.035, 0.055))
	sukuna_title.add_theme_color_override("font_outline_color", Color.BLACK)
	sukuna_title.add_theme_constant_override("outline_size", 10)
	layout.add_child(sukuna_title)
	var versus := Label.new()
	versus.text = "V S"
	versus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	versus.add_theme_font_size_override("font_size", 22)
	versus.add_theme_color_override("font_color", Color(0.65, 0.68, 0.76))
	layout.add_child(versus)
	var mahagora_title := Label.new()
	mahagora_title.text = "MAHAGORA"
	mahagora_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mahagora_title.add_theme_font_size_override("font_size", 49)
	mahagora_title.add_theme_color_override("font_color", Color(0.9, 0.94, 1.0))
	mahagora_title.add_theme_color_override("font_outline_color", Color.BLACK)
	mahagora_title.add_theme_constant_override("outline_size", 10)
	layout.add_child(mahagora_title)
	var subtitle := Label.new()
	subtitle.text = "SHIBUYA INCIDENT  —  ADAPT OR BE ERASED"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color(0.64, 0.7, 0.82))
	layout.add_child(subtitle)
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	layout.add_child(gap)
	var start_button := _title_button("ENTER THE BATTLE")
	start_button.pressed.connect(_start_game)
	layout.add_child(start_button)
	var controls_button := _title_button("CONTROLS")
	controls_button.pressed.connect(func() -> void: controls_panel.show())
	layout.add_child(controls_button)
	var quit_button := _title_button("QUIT")
	quit_button.pressed.connect(get_tree().quit)
	layout.add_child(quit_button)
	var footer := Label.new()
	footer.text = "3D fan-game reconstruction using the supplied recordings and models"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color(0.42, 0.46, 0.55))
	layout.add_child(footer)

	controls_panel = PanelContainer.new()
	controls_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	controls_panel.position = Vector2(-270, -220)
	controls_panel.size = Vector2(540, 440)
	controls_panel.add_theme_stylebox_override("panel", _button_style(Color(0.015, 0.02, 0.035, 0.98), Color(0.4, 0.03, 0.05)))
	root.add_child(controls_panel)
	var controls_layout := VBoxContainer.new()
	controls_layout.add_theme_constant_override("separation", 9)
	controls_panel.add_child(controls_layout)
	var controls_title := Label.new()
	controls_title.text = "COMBAT CONTROLS"
	controls_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_title.add_theme_font_size_override("font_size", 25)
	controls_layout.add_child(controls_title)
	var controls_text := Label.new()
	controls_text.text = "WASD / Arrows / On-screen pad  Move\nQ / C / X / 1 / K  Cleave variants and Spiderweb\nW / Z / B / N  Slash variants\nE / Y / U / I / J  Dismantle variants\nM  Invisible ranged Dismantle\nP  Environmental Dismantle\nR  Hand-to-hand combo\nG  Infuse cursed technique\nT  Infused hand-to-hand technique\nShift  Fuga\nV  Dodge (hold a direction to steer)\nF  Malevolent Shrine — 140 m sure-hit barrier\n0  Divine Flame\nH  Reverse Cursed Technique — heal body\nL  Reverse Cursed Technique — heal brain\nTab  Open all technique buttons\nO / Esc  Options\nHold any attack key/button  Charge technique\nRelease  Unleash peak output (up to 3x)\nRapid attack presses buffer into a combo"
	controls_text.add_theme_font_size_override("font_size", 14)
	controls_layout.add_child(controls_text)
	var close_controls := _title_button("BACK")
	close_controls.pressed.connect(func() -> void: controls_panel.hide())
	controls_layout.add_child(close_controls)
	controls_panel.hide()

	result_panel = Control.new()
	result_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(result_panel)
	var result_layout := VBoxContainer.new()
	result_layout.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	result_layout.position = Vector2(-250, -165)
	result_layout.size = Vector2(500, 330)
	result_layout.alignment = BoxContainer.ALIGNMENT_CENTER
	result_layout.add_theme_constant_override("separation", 14)
	result_panel.add_child(result_layout)
	result_title = Label.new()
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title.add_theme_font_size_override("font_size", 44)
	result_title.add_theme_color_override("font_outline_color", Color.BLACK)
	result_title.add_theme_constant_override("outline_size", 8)
	result_layout.add_child(result_title)
	result_subtitle = Label.new()
	result_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_subtitle.add_theme_font_size_override("font_size", 16)
	result_subtitle.add_theme_color_override("font_color", Color(0.7, 0.74, 0.83))
	result_layout.add_child(result_subtitle)
	var retry_button := _title_button("FIGHT AGAIN")
	retry_button.pressed.connect(_restart_game)
	result_layout.add_child(retry_button)
	var menu_button := _title_button("MAIN MENU")
	menu_button.pressed.connect(_restart_game)
	result_layout.add_child(menu_button)
	result_panel.hide()

func _title_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(280, 48)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_stylebox_override("normal", _button_style(Color(0.08, 0.012, 0.025, 0.96), Color(0.5, 0.035, 0.06)))
	button.add_theme_stylebox_override("hover", _button_style(Color(0.34, 0.018, 0.04, 0.98), Color(0.95, 0.08, 0.1)))
	button.add_theme_stylebox_override("pressed", _button_style(Color(0.55, 0.025, 0.045, 1.0), Color.WHITE))
	return button

func _build_options() -> void:
	options_layer = CanvasLayer.new()
	options_layer.name = "Options"
	options_layer.layer = 18
	add_child(options_layer)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.0, 0.0, 0.0, 0.68)
	options_layer.add_child(shade)
	options_panel = PanelContainer.new()
	options_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	options_panel.position = Vector2(-245, -280)
	options_panel.size = Vector2(490, 560)
	options_panel.add_theme_stylebox_override("panel", _button_style(Color(0.018, 0.024, 0.04, 0.98), Color(0.35, 0.04, 0.055)))
	options_layer.add_child(options_panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	options_panel.add_child(layout)
	var title := Label.new()
	title.text = "OPTIONS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	layout.add_child(title)
	var master_label := Label.new()
	master_label.text = "Master Volume"
	layout.add_child(master_label)
	master_slider = HSlider.new()
	master_slider.min_value = 0.0
	master_slider.max_value = 1.0
	master_slider.step = 0.01
	master_slider.value = 0.82
	master_slider.value_changed.connect(_on_master_volume_changed)
	layout.add_child(master_slider)
	var sfx_label := Label.new()
	sfx_label.text = "Combat SFX"
	layout.add_child(sfx_label)
	sfx_slider = HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.01
	sfx_slider.value = 1.0
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	layout.add_child(sfx_slider)
	var recovery_label := Label.new()
	recovery_label.text = "Reverse Cursed Technique"
	recovery_label.add_theme_color_override("font_color", Color(0.35, 0.9, 0.72))
	layout.add_child(recovery_label)
	var recovery_row := HBoxContainer.new()
	recovery_row.add_theme_constant_override("separation", 10)
	layout.add_child(recovery_row)
	var body_rct_button := _title_button("H  HEAL BODY")
	body_rct_button.custom_minimum_size.x = 215
	body_rct_button.add_theme_font_size_override("font_size", 14)
	body_rct_button.pressed.connect(_use_rct_from_options.bind("body_rct"))
	recovery_row.add_child(body_rct_button)
	var brain_rct_button := _title_button("L  HEAL BRAIN")
	brain_rct_button.custom_minimum_size.x = 215
	brain_rct_button.add_theme_font_size_override("font_size", 14)
	brain_rct_button.pressed.connect(_use_rct_from_options.bind("brain_rct"))
	recovery_row.add_child(brain_rct_button)
	var hint := Label.new()
	hint.text = "Body RCT is also always available on H.\nHold any attack to charge; release at peak for 3x output.\nO / ESC to resume"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	layout.add_child(hint)
	var resume_button := _title_button("RESUME")
	resume_button.pressed.connect(_close_options)
	layout.add_child(resume_button)
	var restart_button := _title_button("RESTART BATTLE")
	restart_button.pressed.connect(_restart_game)
	layout.add_child(restart_button)
	var menu_button := _title_button("MAIN MENU")
	menu_button.pressed.connect(_restart_game)
	layout.add_child(menu_button)
	options_layer.hide()

func _connect_signals() -> void:
	sukuna.attack_landed.connect(_on_sukuna_attack_landed)
	sukuna.charge_changed.connect(_on_charge_changed)
	sukuna.charge_peaked.connect(_on_charge_peaked)
	sukuna.peak_attack_released.connect(_on_peak_attack_released)
	mahagora.attack_landed.connect(_on_mahagora_attack_landed)
	mahagora.adaptation_changed.connect(_on_adaptation_changed)
	sukuna.died.connect(_on_sukuna_died)
	mahagora.died.connect(_on_mahagora_died)
	sukuna.stats_changed.connect(_on_sukuna_stats_changed)
	sukuna.terrain_dismantled.connect(_on_terrain_dismantled)
	sukuna.domain_targeted.connect(_on_domain_targeted)
	mahagora.technique_deflected.connect(_on_technique_deflected)

func _show_title() -> void:
	game_state = "title"
	phase = 0
	_stop_domain_audio()
	fuga_voice_player.stop()
	title_layer.show()
	title_panel.show()
	controls_panel.hide()
	result_panel.hide()
	hud_layer.hide()
	options_layer.hide()
	if shrine_root != null:
		shrine_root.visible = false
	sukuna.combat_enabled = false
	mahagora.combat_enabled = false
	sukuna.input_vector = Vector3.ZERO
	mahagora.input_vector = Vector3.ZERO
	_clear_move_buttons()

func _start_game() -> void:
	_stop_domain_audio()
	fuga_voice_player.stop()
	first_person_view = false
	_update_camera_view_button()
	title_layer.hide()
	title_panel.hide()
	controls_panel.hide()
	result_panel.hide()
	hud_layer.hide()
	game_state = "intro"
	domain_unlocked = false
	adaptation_cinematic_triggered = false
	hand_to_hand_phase_triggered = false
	ash_sequence_started = false
	opening_dismantle_completed = false
	opening_sequence_token += 1
	domain_sequence_started = false
	domain_formation_token += 1
	domain_formation_timer = 0.0
	if shrine_tween != null and shrine_tween.is_valid():
		shrine_tween.kill()
	shrine_tween = null
	if shrine_root != null:
		shrine_root.visible = false
	domain_terrain_timer = 0.0
	domain_effect_timer = 0.0
	domain_reveal_timer = 0.0
	technique_open = false
	technique_panel.hide()
	_clear_move_buttons()
	elapsed_combat_time = 0.0
	cinematic.play("intro_all", "SHIBUYA INCIDENT")

func _begin_combat() -> void:
	game_state = "opening_dismantle"
	phase = 1
	hud_layer.show()
	_set_combat_enabled(false)
	objective_label.text = "Sukuna tests an invisible technique from afar"
	_update_hud()
	_run_opening_dismantle()

func _run_opening_dismantle() -> void:
	if opening_dismantle_completed:
		_finish_opening_dismantle()
		return
	opening_sequence_token += 1
	var sequence_token := opening_sequence_token
	sukuna.global_position = Vector3(-9.0, 0.12, 0.0)
	mahagora.global_position = Vector3(9.0, 0.12, 0.0)
	mahagora.dismantle_perception = false
	_announce("DISMANTLE — INVISIBLE CUTS", 2.0)
	await get_tree().create_timer(0.75).timeout
	if sequence_token != opening_sequence_token:
		return
	sukuna.combat_enabled = true
	sukuna._face_direction(mahagora.global_position - sukuna.global_position, 1.0)
	sukuna.cursed_energy = maxf(sukuna.cursed_energy, sukuna._get_energy_cost(35.0))
	sukuna.perform_attack("ranged_dismantle")
	camera_shake = 0.45
	await get_tree().create_timer(1.1).timeout
	if sequence_token != opening_sequence_token:
		return
	mahagora.health = minf(mahagora.max_health, mahagora.health + 640.0)
	mahagora.wheel_spin_boost = 13.0
	mahagora.adaptation_pulse = 1.0
	if effects != null and effects.has_method("spawn_rct"):
		effects.spawn_rct(mahagora, false)
	_announce("THE WHEEL TURNS — WOUNDS RESTORED", 1.8)
	objective_label.text = "Mahagora healed and is learning to perceive the slashes"
	await get_tree().create_timer(1.35).timeout
	if sequence_token != opening_sequence_token:
		return
	mahagora.dismantle_perception = true
	sukuna.attack_cooldowns["ranged_dismantle"] = 0.0
	sukuna.cursed_energy = maxf(sukuna.cursed_energy, sukuna._get_energy_cost(35.0))
	if sukuna.combat_state != "attacking":
		sukuna.combat_state = "idle"
	sukuna.perform_attack("ranged_dismantle")
	await get_tree().create_timer(0.95).timeout
	if sequence_token != opening_sequence_token:
		return
	_announce("HE CAN SEE MY CURSED TECHNIQUE", 2.5)
	camera_shake = 0.38
	await get_tree().create_timer(1.6).timeout
	if sequence_token != opening_sequence_token:
		return
	var collapse_position := Vector3(0.0, 0.0, -7.0)
	effects.spawn_environmental_dismantle(collapse_position, 15.0, 24.0)
	city_root.dismantle_area(collapse_position, 15.0, 1.8)
	camera_shake = 0.8
	_announce("DISMANTLE — TERRAIN CONTROL", 1.8)
	objective_label.text = "Collapse the battlefield to control the engagement"
	await get_tree().create_timer(1.7).timeout
	if sequence_token != opening_sequence_token:
		return
	_finish_opening_dismantle()

func _finish_opening_dismantle() -> void:
	opening_sequence_token += 1
	opening_dismantle_completed = true
	game_state = "combat"
	phase = 1
	_set_combat_enabled(true)
	objective_label.text = "Force adaptation by repeating techniques"
	_announce("FIGHT", 1.6)
	_update_hud()

func _start_adaptation_cinematic() -> void:
	if game_state != "combat" or adaptation_cinematic_triggered:
		return
	adaptation_cinematic_triggered = true
	game_state = "adaptation_cinematic"
	_set_combat_enabled(false)
	cinematic.play("adaptation_all", "MAHAGORA ADAPTS")

func _finish_adaptation_cinematic() -> void:
	game_state = "combat"
	phase = 2
	_set_combat_enabled(true)
	objective_label.text = "Vary attacks and close the distance"
	_announce("ADAPTATION ESCALATION", 1.8)

func _unlock_domain() -> void:
	if domain_unlocked or game_state != "combat":
		return
	domain_unlocked = true
	sukuna.cursed_energy = maxf(sukuna.cursed_energy, sukuna._get_energy_cost(BaseCharacter.DOMAIN_ENERGY_COST))
	objective_label.text = "F — invoke Malevolent Shrine"
	_announce("DOMAIN EXPANSION READY  [F]", 2.4)
	_update_hud()

func _apply_domain_atmosphere() -> void:
	environment.background_color = Color(0.12, 0.002, 0.008)
	environment.ambient_light_color = Color(0.52, 0.08, 0.1)
	environment.ambient_light_energy = 0.72
	environment.fog_light_color = Color(0.16, 0.005, 0.012)
	environment.fog_density = 0.0012
	key_light.light_color = Color(1.0, 0.18, 0.16)
	red_light.light_energy = 8.0
	red_light.omni_range = 190.0
	cyan_light.light_energy = 0.5

func _start_domain_cinematic() -> void:
	if game_state != "combat" or not domain_unlocked:
		return
	if sukuna.cursed_energy < sukuna._get_energy_cost(BaseCharacter.DOMAIN_ENERGY_COST):
		return
	domain_formation_token += 1
	var sequence_token := domain_formation_token
	game_state = "domain_cinematic"
	phase = 4
	domain_formation_timer = 0.0
	domain_reveal_timer = 5.8
	_set_combat_enabled(false)
	cinematic.hide()
	hud_layer.show()
	_apply_domain_atmosphere()
	sukuna.combat_state = "idle"
	mahagora.combat_state = "idle"
	sukuna._play_animation("domain_expansion")
	_play_domain_opening_audio(sequence_token)
	mahagora._play_animation("idle", true)
	objective_label.text = "Malevolent Shrine is forming — Enter to skip"
	_announce("DOMAIN EXPANSION — MALEVOLENT SHRINE", 2.4)
	if shrine_root != null:
		shrine_root.visible = true
		shrine_root.position = Vector3(0.0, -18.0, -42.0)
		shrine_root.scale = Vector3.ONE * 0.035
		shrine_root.rotation = Vector3.ZERO
		shrine_tween = create_tween()
		shrine_tween.set_parallel(true)
		shrine_tween.tween_property(shrine_root, "position", Vector3(0.0, -0.12, -42.0), 2.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		shrine_tween.tween_property(shrine_root, "scale", Vector3.ONE * SHRINE_VISUAL_SCALE, 2.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	effects.spawn_domain_formation(Vector3.ZERO)
	camera_shake = 0.4
	await get_tree().create_timer(2.7).timeout
	if sequence_token != domain_formation_token or game_state != "domain_cinematic":
		return
	objective_label.text = "Open barrier — 140 m of certain slashes"
	_announce("OPEN BARRIER — 140 METER SURE-HIT", 2.0)
	camera_shake = 0.85
	await get_tree().create_timer(2.4).timeout
	if sequence_token != domain_formation_token or game_state != "domain_cinematic":
		return
	_begin_domain_gameplay()

func _skip_domain_formation() -> void:
	if game_state == "domain_cinematic":
		_stop_domain_audio()
		_begin_domain_gameplay()

func _begin_domain_gameplay() -> void:
	domain_formation_token += 1
	if shrine_tween != null and shrine_tween.is_valid():
		shrine_tween.kill()
	shrine_tween = null
	if shrine_root != null:
		shrine_root.visible = true
		shrine_root.position = Vector3(0.0, -0.12, -42.0)
		shrine_root.scale = Vector3.ONE * SHRINE_VISUAL_SCALE
	game_state = "domain"
	phase = 4
	mahagora.domain_finale_enabled = true
	mahagora.domain_cleave_survival = true
	mahagora.health = 900.0
	mahagora.combat_state = "idle"
	mahagora._play_animation("idle", true)
	sukuna.cancel_charge()
	sukuna.combat_state = "idle"
	sukuna.cursed_energy = maxf(sukuna.cursed_energy, sukuna._get_energy_cost(BaseCharacter.DOMAIN_ENERGY_COST))
	sukuna.combat_enabled = true
	mahagora.combat_enabled = true
	if city_root != null:
		city_root.dismantle_area(Vector3.ZERO, BaseCharacter.DOMAIN_RADIUS, 2.8)
	domain_reveal_timer = 5.0
	domain_terrain_timer = 4.5
	domain_effect_timer = 0.0
	_apply_domain_atmosphere()
	if sukuna.activate_domain_expansion():
		sukuna.domain_timer = 20.0
	objective_label.text = "140 m sure-hit radius — Cleave entities, Dismantle structures"
	_announce("MALEVOLENT SHRINE — OPEN BARRIER", 2.8)
	camera_shake = 1.0
	domain_sequence_started = true
	_run_domain_sequence()
	_update_hud()

func _run_domain_sequence() -> void:
	await get_tree().create_timer(5.2).timeout
	if game_state != "domain":
		return
	city_root.erase_city(Vector3.ZERO, BaseCharacter.DOMAIN_RADIUS)
	effects.spawn_domain_dismantle_wave(Vector3.ZERO, BaseCharacter.DOMAIN_RADIUS)
	_announce("DISMANTLE — EVERY INANIMATE TARGET", 2.4)
	objective_label.text = "Buildings and roads erased — a flat 140 m crater remains"
	await get_tree().create_timer(4.4).timeout
	if game_state != "domain":
		return
	_announce("MAHAGORA IS ADAPTING TO SLASHING", 2.4)
	objective_label.text = "Endless Cleaves continue as Mahagora regenerates"
	await get_tree().create_timer(2.4).timeout
	if game_state != "domain":
		return
	_announce("MALEVOLENT SHRINE — ERASURE", 2.0)
	_start_ash_erasure()

func _start_ash_erasure() -> void:
	if ash_sequence_started:
		return
	ash_sequence_started = true
	game_state = "ash_erasure"
	phase = 5
	domain_reveal_timer = 0.0
	_stop_domain_audio()
	_set_combat_enabled(false)
	mahagora.domain_cleave_survival = false
	mahagora.domain_finale_enabled = true
	sukuna.deactivate_domain_expansion()
	if city_root != null:
		city_root.erase_city(Vector3.ZERO, BaseCharacter.DOMAIN_RADIUS)
		effects.spawn_domain_dismantle_wave(Vector3.ZERO, BaseCharacter.DOMAIN_RADIUS)
	sukuna.combat_state = "idle"
	sukuna._play_animation("idle", true)
	effects.spawn_attack("dismantle", sukuna, mahagora)
	effects.fade_character_to_ash(mahagora)
	camera_shake = 1.0
	objective_label.text = "Mahagora and every structure within 140 m become ash"
	_announce("MALEVOLENT SHRINE — BODY ERASED", 2.1)
	_update_hud()
	await get_tree().create_timer(1.7).timeout
	mahagora.erase_body()
	_announce("ONLY THE ADAPTATION WHEEL REMAINS", 2.0)
	mahagora.start_domain_adaptation_spin()
	await mahagora.domain_adaptation_spin_finished
	_announce("THE WHEEL HAS ADAPTED", 1.8)
	objective_label.text = "The surviving wheel approaches Sukuna"
	var approach_direction := sukuna.global_position - mahagora.global_position
	approach_direction.y = 0.0
	approach_direction = approach_direction.normalized()
	var wheel_destination := sukuna.global_position - approach_direction * 2.8
	wheel_destination.y = mahagora.global_position.y
	var approach := create_tween()
	approach.tween_property(mahagora, "global_position", wheel_destination, 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(2.8).timeout
	sukuna.combat_enabled = true
	sukuna.cursed_energy = maxf(sukuna.cursed_energy, sukuna._get_energy_cost(BaseCharacter.FUGA_ENERGY_COST))
	var fuga_offset := mahagora.global_position - sukuna.global_position
	fuga_offset.y = 0.0
	var fuga_distance := fuga_offset.length()
	var fuga_direction := fuga_offset.normalized()
	sukuna._face_direction(fuga_direction, 1.0)
	game_state = "fuga_ready"
	objective_label.text = "Press SHIFT or the FUGA button — Sukuna will say Fuga"
	_announce("FUGA READY — PRESS SHIFT", 1.8)
	_update_hud()
	await finale_fuga_triggered
	if game_state != "fuga_finale":
		return
	var lunge := create_tween()
	var lunge_distance := minf(5.2, maxf(0.8, fuga_distance - 0.6))
	lunge.tween_property(sukuna, "global_position", sukuna.global_position + fuga_direction * lunge_distance, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(0.58).timeout
	var wheel_position := mahagora.wheel_root.global_position if mahagora.wheel_root != null else mahagora.global_position + Vector3.UP * 3.4
	effects.spawn_wheel_shatter(wheel_position)
	mahagora.destroy_wheel()
	camera_shake = 1.25
	await get_tree().create_timer(0.35).timeout
	effects.spawn_divine_flame(sukuna.global_position + Vector3.UP * 1.7, wheel_position)
	_announce("DIVINE FLAME — THE END", 1.8)
	camera_shake = 1.6
	await get_tree().create_timer(1.05).timeout
	_start_finale()

func _start_finale() -> void:
	game_state = "finale_cinematic"
	_set_combat_enabled(false)
	hud_layer.hide()
	cinematic.play("finale_all", "THE KING OF CURSES PREVAILS")

func _on_cinematic_completed(sequence: String) -> void:
	match sequence:
		"intro_all":
			_begin_combat()
		"adaptation_all":
			_finish_adaptation_cinematic()
		"domain_all":
			_begin_domain_gameplay()
		"finale_all":
			_show_result(true)

func _set_combat_enabled(enabled: bool) -> void:
	sukuna.combat_enabled = enabled
	mahagora.combat_enabled = enabled
	if not enabled:
		sukuna.cancel_charge()
		sukuna.input_vector = Vector3.ZERO
		mahagora.input_vector = Vector3.ZERO
		_clear_move_buttons()
		sukuna.audio_player.stop()
		mahagora.audio_player.stop()

func _perform_action(action: String) -> void:
	if action == "fuga" and game_state == "fuga_ready":
		if sukuna.activate_fuga():
			game_state = "fuga_finale"
			objective_label.text = "Fuga opens — the surviving wheel is engulfed"
			_announce("FUGA", 1.4)
			_play_fuga_voice()
			_update_hud()
			finale_fuga_triggered.emit()
		return
	if game_state != "combat" and game_state != "domain":
		return
	if BaseCharacter.ATTACK_DATA.has(action):
		if action == "divine_flame" and not domain_unlocked:
			return
		queue_attack(action)
		return
	match action:
		"infuse":
			sukuna.infuse_technique()
		"fuga":
			if sukuna.activate_fuga():
				_play_fuga_voice()
		"dodge":
			sukuna.dodge(_get_move_input())
		"domain":
			_start_domain_cinematic()
		"body_rct":
			sukuna.activate_body_rct()
		"brain_rct":
			sukuna.activate_brain_rct()

func _begin_action_charge(action: String) -> void:
	if game_state != "combat" and game_state != "domain":
		return
	if not BaseCharacter.ATTACK_DATA.has(action):
		return
	if action == "divine_flame" and not domain_unlocked:
		return
	if not sukuna.begin_charge(action):
		queue_attack(action)

func _release_action_charge(action: String) -> void:
	if sukuna.charging_attack == action:
		sukuna.release_charge()

func queue_attack(action: String) -> void:
	if game_state != "combat" and game_state != "domain":
		return
	if action == "divine_flame" and not domain_unlocked:
		return
	sukuna.queue_attack(action)

func _attack_action_for_key(key: int) -> String:
	match key:
		KEY_Q:
			return "cleave"
		KEY_C:
			return "twin_cleave"
		KEY_X:
			return "cleave_barrage"
		KEY_1:
			return "cleave_cross"
		KEY_K:
			return "cleave_spiderweb"
		KEY_W:
			return "slash"
		KEY_Z:
			return "spiral_slash"
		KEY_B:
			return "thousand_slash"
		KEY_N:
			return "slash_rain"
		KEY_E:
			return "dismantle"
		KEY_M:
			return "ranged_dismantle"
		KEY_P:
			return "environmental_dismantle"
		KEY_Y:
			return "dismantle_barrage"
		KEY_U:
			return "dismantle_cross"
		KEY_I:
			return "dismantle_web"
		KEY_J:
			return "dismantle_storm"
		KEY_R:
			return "hand_to_hand"
		KEY_T:
			return "hand_to_hand_technique"
		KEY_0:
			return "divine_flame"
	return ""

func _on_charge_changed(_attack_type: String, ratio: float) -> void:
	if charge_bar == null or charge_label == null:
		return
	var charging := not sukuna.charging_attack.is_empty()
	charge_bar.visible = charging
	charge_label.visible = charging
	if not charging:
		return
	charge_bar.value = ratio * 100.0
	var display_name: String = String(sukuna.charging_attack).to_upper().replace("_", " ")
	if ratio >= 1.0:
		charge_label.text = display_name + "  —  PEAK READY  " + "%.1fx" % SukunaCharacter.MAX_CHARGE_MULTIPLIER
	else:
		charge_label.text = display_name + "  —  CHARGING  " + str(int(ratio * 100.0)) + "%"

func _on_charge_peaked(attack_type: String) -> void:
	if game_state == "combat" or game_state == "domain":
		_announce("PEAK OUTPUT READY — RELEASE " + String(attack_type).to_upper().replace("_", " "), 0.8)

func _on_peak_attack_released(attack_type: String, ratio: float) -> void:
	if ratio >= 0.98:
		camera_shake = maxf(camera_shake, 0.58 if attack_type != "divine_flame" else 1.0)

func _use_rct_from_options(action: String) -> void:
	_close_options()
	_perform_action(action)

func _on_terrain_dismantled(position: Vector3, radius: float, _attack_type: String) -> void:
	if city_root != null:
		city_root.dismantle_area(position, radius, 1.7)
	camera_shake = maxf(camera_shake, 0.55)

func _on_domain_targeted(_attack_type: String, target: BaseCharacter, _amount: float) -> void:
	domain_effect_timer -= 0.22
	if domain_effect_timer > 0.0 or effects == null:
		return
	domain_effect_timer = 0.3
	var impact := target.global_position + Vector3(randf_range(-0.5, 0.5), randf_range(0.3, 1.4), randf_range(-0.5, 0.5))
	effects.spawn_attack("cleave", sukuna, target, impact)
	camera_shake = maxf(camera_shake, 0.12)

func _on_technique_deflected(attack_type: String) -> void:
	if attack_type != "ranged_dismantle":
		return
	camera_shake = maxf(camera_shake, 0.42)
	if game_state == "combat":
		_announce("SWORD OF EXTERMINATION — TECHNIQUE DEFLECTED", 2.0)
		objective_label.text = "Mahagora can now perceive invisible Dismantle"

func _on_adaptation_changed(_attack_type: String, _resistance: float, adaptation_level: float) -> void:
	if game_state == "combat" and not adaptation_cinematic_triggered and adaptation_level >= 0.28:
		call_deferred("_start_adaptation_cinematic")

func _on_sukuna_attack_landed(attack_type: String, _defender: BaseCharacter) -> void:
	if attack_type == "hand_to_hand":
		combo_count += 1
		combo_timer = 1.4
	if attack_type == "hand_to_hand_technique":
		combo_count += 3
		combo_timer = 1.8
	elif attack_type.contains("cleave") or attack_type.contains("slash") or attack_type.contains("dismantle"):
		combo_count += 2
		combo_timer = 1.4
	camera_shake = maxf(camera_shake, 0.16 if attack_type == "hand_to_hand" else 0.32)
	if attack_type == "hand_to_hand_technique" or attack_type == "dismantle":
		camera_shake = 0.5

func _on_mahagora_attack_landed(attack_type: String, _defender: BaseCharacter) -> void:
	camera_shake = maxf(camera_shake, 0.22 if attack_type == "hand_to_hand" else 0.36)

func _on_sukuna_stats_changed() -> void:
	if sukuna.health < last_sukuna_health:
		var damage_ratio := (last_sukuna_health - sukuna.health) / maxf(1.0, sukuna.max_health)
		vignette.modulate.a = clampf(0.45 + damage_ratio * 3.0, 0.0, 1.0)
		create_tween().tween_property(vignette, "modulate:a", 0.0, 0.28)
	last_sukuna_health = sukuna.health

func _on_sukuna_died(_character: BaseCharacter) -> void:
	if game_state == "combat" or game_state == "domain":
		_show_result(false)

func _on_mahagora_died(_character: BaseCharacter) -> void:
	if game_state == "domain" or game_state == "divine_flame":
		_start_ash_erasure()
	elif game_state == "combat":
		_start_domain_cinematic()

func _show_result(victory: bool) -> void:
	game_state = "victory" if victory else "defeat"
	_stop_domain_audio()
	fuga_voice_player.stop()
	first_person_view = false
	_update_camera_view_button()
	_set_combat_enabled(false)
	hud_layer.hide()
	options_layer.hide()
	title_layer.show()
	title_panel.hide()
	controls_panel.hide()
	result_panel.show()
	if victory:
		result_title.text = "VICTORY"
		result_title.add_theme_color_override("font_color", Color(0.95, 0.035, 0.06))
		result_subtitle.text = "Mahagora has fallen inside Malevolent Shrine.\nBattle time: " + _format_time(elapsed_combat_time)
	else:
		result_title.text = "DEFEAT"
		result_title.add_theme_color_override("font_color", Color(0.2, 0.55, 1.0))
		result_subtitle.text = "The King of Curses adapts. So must you.\nPress Enter to fight again."

func _restart_game() -> void:
	get_tree().reload_current_scene()

func _toggle_options() -> void:
	if game_state != "combat" and game_state != "domain":
		return
	if options_layer.visible:
		_close_options()
		return
	options_return_state = game_state
	game_state = "options"
	_set_combat_enabled(false)
	options_layer.show()

func _close_options() -> void:
	if game_state != "options":
		return
	game_state = options_return_state
	options_layer.hide()
	_set_combat_enabled(true)

func _on_master_volume_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(maxf(0.0001, value)))

func _on_sfx_volume_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(maxf(0.0001, value)))
	sukuna.set_sfx_volume(value)
	mahagora.set_sfx_volume(value)

func _unhandled_input(event: InputEvent) -> void:
	if cinematic.is_playing:
		return
	if event is InputEventKey:
		var key := int(event.keycode)
		if event.pressed and not event.echo:
			if game_state == "domain_cinematic" and (key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_SPACE or key == KEY_ESCAPE):
				_skip_domain_formation()
				return
				if game_state == "title" and controls_panel.visible:
					if key == KEY_ESCAPE or key == KEY_ENTER:
						controls_panel.hide()
				return
			if game_state == "title" and key == KEY_ENTER:
				_start_game()
				return
			if (game_state == "victory" or game_state == "defeat") and key == KEY_ENTER:
				_restart_game()
				return
			if game_state == "options" and (key == KEY_O or key == KEY_ESCAPE):
				_close_options()
				return
			if (game_state == "combat" or game_state == "domain") and (key == KEY_O or key == KEY_ESCAPE):
				_toggle_options()
				return
			if (game_state == "combat" or game_state == "domain") and key == KEY_TAB:
				_toggle_techniques()
				return
			if game_state in ["combat", "domain", "fuga_ready", "fuga_finale"] and key == KEY_F2:
				_toggle_camera_view()
				return
			if game_state == "fuga_ready" and key == KEY_SHIFT:
				_perform_action("fuga")
				return
			if game_state != "combat" and game_state != "domain":
				return
			var attack_action := _attack_action_for_key(key)
			if not attack_action.is_empty():
				_begin_action_charge(attack_action)
				return
			match key:
				KEY_G:
					_perform_action("infuse")
				KEY_SHIFT:
					_perform_action("fuga")
				KEY_V:
					_perform_action("dodge")
				KEY_F:
					_perform_action("domain")
				KEY_H:
					_perform_action("body_rct")
				KEY_L:
					_perform_action("brain_rct")
		elif not event.pressed:
			var attack_action := _attack_action_for_key(key)
			if not attack_action.is_empty():
				_release_action_charge(attack_action)

func _physics_process(delta: float) -> void:
	if game_state == "combat" or game_state == "domain":
		elapsed_combat_time += delta
		sukuna.input_vector = _get_move_input()
		if game_state == "combat":
			if not hand_to_hand_phase_triggered and mahagora.get_health_percent() <= 0.55:
				hand_to_hand_phase_triggered = true
				phase = 3
				objective_label.text = "G infuses cursed-technique hand-to-hand"
				_announce("CURSED TECHNIQUE: INFUSE  [G]", 2.0)
			if not domain_unlocked and mahagora.get_health_percent() <= 0.30:
				_unlock_domain()
	else:
		sukuna.input_vector = Vector3.ZERO

func _process(delta: float) -> void:
	if game_state == "domain_cinematic":
		domain_formation_timer += delta
	elif game_state == "domain":
		domain_reveal_timer = maxf(0.0, domain_reveal_timer - delta)
		domain_terrain_timer -= delta
		if domain_terrain_timer <= 0.0:
			domain_terrain_timer = 4.5
			effects.spawn_domain_dismantle_wave(Vector3.ZERO, BaseCharacter.DOMAIN_RADIUS)
			camera_shake = maxf(camera_shake, 0.32)
	_update_camera(delta)
	_update_hud()
	if announcement_timer > 0.0:
		announcement_timer -= delta
		announcement_label.modulate.a = minf(1.0, announcement_timer / 0.35)
	else:
		announcement_label.modulate.a = 0.0
	if combo_timer > 0.0:
		combo_timer -= delta
		combo_label.text = str(combo_count) + " HIT COMBO"
		combo_label.modulate.a = minf(1.0, combo_timer / 0.3)
	else:
		combo_count = 0
		combo_label.text = ""

func _update_camera(delta: float) -> void:
	if camera == null or sukuna == null or mahagora == null:
		return
	var first_person_active := first_person_view and game_state in ["combat", "fuga_ready", "fuga_finale"]
	if first_person_view and game_state == "domain" and domain_reveal_timer <= 0.0:
		first_person_active = true
	sukuna.model_root.visible = not first_person_active
	camera.near = 0.06 if first_person_active else 0.1
	if first_person_active:
		var forward := -sukuna.global_transform.basis.z
		forward.y = 0.0
		forward = forward.normalized()
		var eye_position := sukuna.global_position + Vector3.UP * 3.55 + forward * 0.12
		var look_position := mahagora.global_position + Vector3.UP * 2.2
		if mahagora.ash_erased and mahagora.wheel_root != null:
			look_position = mahagora.wheel_root.global_position + Vector3.UP * 0.15
		camera.position = camera.position.lerp(eye_position, 1.0 - exp(-delta * 14.0))
		camera.fov = 78.0
		camera_shake = maxf(0.0, camera_shake - delta * 2.4)
		if camera_shake > 0.0:
			camera.position += Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 0.6), randf_range(-1.0, 1.0)) * camera_shake * 0.35
		camera_look_target = look_position
		camera.look_at(camera_look_target)
		return
	var midpoint := (sukuna.global_position + mahagora.global_position) * 0.5
	midpoint.y = 1.45
	var offset := Vector3(10.5, 8.0, 14.5)
	if game_state == "domain_cinematic":
		midpoint = Vector3(0.0, 8.0, -8.0)
		var reveal := clampf(domain_formation_timer / 5.0, 0.0, 1.0)
		reveal = reveal * reveal * (3.0 - 2.0 * reveal)
		offset = Vector3(20.0, 11.0, 30.0).lerp(Vector3(155.0, 105.0, 205.0), reveal)
	elif game_state == "domain" and domain_reveal_timer > 0.0:
		midpoint = Vector3(0.0, 12.0, 0.0)
		offset = Vector3(185.0, 135.0, 245.0)
	elif game_state == "opening_dismantle":
		offset = Vector3(13.0, 6.0, 17.0)
	elif game_state == "divine_flame":
		midpoint = mahagora.global_position + Vector3.UP * 1.4
		offset = Vector3(14.0, 8.0, 18.0)
	elif game_state == "domain":
		offset = Vector3(24.0, 17.0, 31.0)
	elif game_state == "ash_erasure":
		midpoint.y = 2.25
		offset = Vector3(8.0, 5.5, 10.5)
	elif game_state == "fuga_finale":
		offset = Vector3(9.0, 5.0, 12.0)
	var desired := midpoint + offset
	camera.position = camera.position.lerp(desired, 1.0 - exp(-delta * 3.2))
	camera.fov = 52.0
	camera_shake = maxf(0.0, camera_shake - delta * 1.8)
	if camera_shake > 0.0:
		camera.position += Vector3(randf_range(-1.0, 1.0), randf_range(-0.7, 0.7), randf_range(-1.0, 1.0)) * camera_shake
	camera_look_target = camera_look_target.lerp(midpoint, 1.0 - exp(-delta * 5.0))
	camera.look_at(camera_look_target)

func _update_hud() -> void:
	if hud_layer == null or not hud_layer.visible:
		return
	sukuna_health_bar.value = sukuna.get_health_percent() * 100.0
	sukuna_energy_bar.value = sukuna.get_energy_percent() * 100.0
	sukuna_brain_bar.value = sukuna.get_brain_burnout_percent() * 100.0
	sukuna_brain_bar.modulate = Color(1.0, 0.45, 0.35) if sukuna.is_brain_burned_out() else Color.WHITE
	mahagora_health_bar.value = mahagora.get_health_percent() * 100.0
	mahagora_energy_bar.value = mahagora.get_energy_percent() * 100.0
	sukuna_health_label.text = str(int(ceil(sukuna.health))) + " / " + str(int(sukuna.max_health))
	sukuna_energy_label.text = str(int(sukuna.cursed_energy)) + " CE"
	sukuna_brain_label.text = "BURNED OUT" if sukuna.is_brain_burned_out() else ("CLEAR" if sukuna.brain_burnout < 1.0 else str(int(sukuna.brain_burnout)) + "%")
	mahagora_health_label.text = str(int(ceil(mahagora.health))) + " / " + str(int(mahagora.max_health))
	mahagora_energy_label.text = str(int(mahagora.cursed_energy)) + " CE"
	var adaptation := mahagora.get_adaptation_level()
	var adaptation_target := 0.0
	for target in mahagora.technique_adaptation_target.values():
		adaptation_target = maxf(adaptation_target, float(target))
	adaptation_bar.value = adaptation / 0.68 * 100.0
	if adaptation_target > adaptation + 0.005:
		adaptation_label.text = "ADAPTING  %d%% LEARNED  /  %d%% TARGET" % [int(adaptation * 100.0), int(adaptation_target * 100.0)]
	else:
		adaptation_label.text = "MAHAGORA ADAPTATION  " + str(int(adaptation * 100.0)) + "%"
	if game_state == "fuga_ready":
		adaptation_label.text = "DOMAIN ADAPTED  —  FUGA READY"
	elif mahagora.domain_adapted:
		adaptation_label.text = "DOMAIN ADAPTATION COMPLETE  —  WHEEL ACCELERATING"
	elif game_state == "domain" and mahagora.domain_cleave_survival:
		adaptation_label.text = "SLASHING ADAPTATION  —  RAPID REGENERATION"
	elif mahagora.dismantle_perception:
		adaptation_label.text = "INVISIBLE DISMANTLE PERCEIVED  —  SWORD READY"
	match phase:
		1:
			phase_label.text = "PHASE 1  —  FIRST CONTACT"
		2:
			phase_label.text = "PHASE 2  —  ADAPTATION"
		3:
			phase_label.text = "PHASE 3  —  CURSED HAND-TO-HAND"
		4:
			phase_label.text = "FINAL PHASE  —  MALEVOLENT SHRINE"
		5:
			phase_label.text = "DOMAIN  —  ERASURE AND ADAPTATION"
		_:
			phase_label.text = "SHIBUYA INCIDENT"
	_update_action_buttons()

func _update_action_buttons() -> void:
	if sukuna == null:
		return
	var combat_active := game_state in ["combat", "domain", "fuga_ready"]
	var labels := {
		"cleave": "Q\nCLEAVE",
		"twin_cleave": "C\nTWIN CLEAVE",
		"cleave_barrage": "X\nCLEAVE BARRAGE",
		"cleave_cross": "1\nCLEAVE CROSS",
		"cleave_spiderweb": "K\nSPIDERWEB",
		"slash": "W\nSLASH",
		"spiral_slash": "Z\nSPIRAL SLASH",
		"thousand_slash": "B\nTHOUSAND SLASH",
		"slash_rain": "N\nSLASH RAIN",
		"dismantle": "E\nDISMANTLE",
		"ranged_dismantle": "M\nINVISIBLE CUT",
		"environmental_dismantle": "P\nTERRAIN CUT",
		"dismantle_barrage": "Y\nDISMANTLE BARRAGE",
		"dismantle_cross": "U\nDISMANTLE CROSS",
		"dismantle_web": "I\nDISMANTLE WEB",
		"dismantle_storm": "J\nDISMANTLE STORM",
		"hand_to_hand": "R\nHAND-TO-HAND",
		"hand_to_hand_technique": "T\nCURSED H2H",
		"infuse": "G\nINFUSE",
		"fuga": "SHIFT\nFUGA",
		"dodge": "V\nDODGE",
		"domain": "F\nDOMAIN",
		"divine_flame": "0\nDIVINE FLAME",
		"body_rct": "H\nHEAL BODY",
		"brain_rct": "L\nHEAL BRAIN",
	}
	var charge_ratio := sukuna.get_charge_ratio()
	var charging := not sukuna.charging_attack.is_empty()
	_on_charge_changed(sukuna.charging_attack, charge_ratio)
	for button_map in [action_buttons, technique_buttons]:
		for action in button_map:
			var button := button_map[action] as Button
			var disabled := not combat_active or charging
			var text: String = labels[action]
			if game_state == "fuga_ready":
				if action == "fuga":
					text = "SHIFT\nFUGA NOW"
				else:
					disabled = true
			if action == sukuna.charging_attack:
				text = text.split("\n")[0] + "\nCHARGING" if charge_ratio < 1.0 else text.split("\n")[0] + "\nPEAK READY"
			if BaseCharacter.ATTACK_DATA.has(action):
				var cooldown := sukuna.get_cooldown_remaining(action)
				var data: Dictionary = BaseCharacter.ATTACK_DATA[action]
				var energy_cost := sukuna._get_energy_cost(float(data.get("energy", 0.0)))
				if cooldown > 0.0 and action != sukuna.charging_attack:
					disabled = true
					text = text.split("\n")[0] + "\n" + "%.1fs" % cooldown
				if sukuna.cursed_energy < energy_cost:
					disabled = true
				if action == "hand_to_hand_technique" and not sukuna.technique_infused:
					disabled = true
					text = "T\nINFUSE [G]"
			match action:
				"dodge":
					if sukuna.get_dodge_cooldown_remaining() > 0.0:
						disabled = true
						text = "V\n%.1fs" % sukuna.get_dodge_cooldown_remaining()
					if sukuna.cursed_energy < sukuna._get_energy_cost(sukuna.dodge_energy_cost):
						disabled = true
				"infuse":
					if sukuna.cursed_energy < sukuna._get_energy_cost(sukuna.technique_infuse_cost):
						disabled = true
				"fuga":
					if sukuna.fuga_active or sukuna.cursed_energy < sukuna._get_energy_cost(BaseCharacter.FUGA_ENERGY_COST):
						disabled = true
				"body_rct":
					if sukuna.body_rct_active:
						disabled = true
						text = "H\nHEALING"
					elif sukuna.body_rct_cooldown_timer > 0.0:
						disabled = true
						text = "H\n%.1fs" % sukuna.body_rct_cooldown_timer
					elif sukuna.health >= sukuna.max_health or sukuna.cursed_energy < sukuna._get_energy_cost(SukunaCharacter.BODY_RCT_ENERGY_COST):
						disabled = true
						text = "H\nHP FULL" if sukuna.health >= sukuna.max_health else "H\nLOW CE"
				"brain_rct":
					if sukuna.brain_rct_active:
						disabled = true
						text = "L\nRECOVERING"
					elif sukuna.brain_rct_cooldown_timer > 0.0:
						disabled = true
						text = "L\n%.1fs" % sukuna.brain_rct_cooldown_timer
					elif sukuna.brain_burnout <= 0.0 or sukuna.cursed_energy < sukuna._get_energy_cost(SukunaCharacter.BRAIN_RCT_ENERGY_COST):
						disabled = true
						text = "L\nBRAIN CLEAR" if sukuna.brain_burnout <= 0.0 else "L\nLOW CE"
				"domain":
					if not domain_unlocked:
						disabled = true
						text = "F\nLOCKED"
					elif game_state != "combat":
						disabled = true
				"divine_flame":
					if not domain_unlocked:
						disabled = true
						text = "0\nLOCKED"
			button.disabled = disabled
			button.text = text
			if action == "domain" and domain_unlocked and game_state == "combat":
				button.modulate = Color(1.15, 0.85, 0.9)
			else:
				button.modulate = Color.WHITE

func _announce(text: String, duration: float) -> void:
	announcement_label.text = text
	announcement_timer = duration
	announcement_label.modulate.a = 1.0

func _layout_hud() -> void:
	if hud_layer == null:
		return
	_update_hud()

func _format_time(seconds: float) -> String:
	var minutes := int(seconds) / 60
	var remaining := int(seconds) % 60
	return "%02d:%02d" % [minutes, remaining]
