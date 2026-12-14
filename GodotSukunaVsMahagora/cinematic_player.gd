class_name CinematicPlayer
extends CanvasLayer

signal completed(sequence: String)
signal skipped(sequence: String)

const CINEMATIC_ROOT := "res://assets/cinematic/"
const FRAME_RATE := 8.0

var frames: Array[Texture2D] = []
var current_sequence: String = ""
var current_frame: int = 0
var frame_timer: float = 0.0
var is_playing: bool = false

var screen: ColorRect
var frame_rect: TextureRect
var top_bar: ColorRect
var bottom_bar: ColorRect
var title_label: Label
var skip_button: Button

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	hide()

func _build_ui() -> void:
	screen = ColorRect.new()
	screen.color = Color.BLACK
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	frame_rect = TextureRect.new()
	frame_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame_rect.stretch_mode = TextureRect.STRETCH_SCALE
	frame_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(frame_rect)
	top_bar = ColorRect.new()
	top_bar.color = Color.BLACK
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 34
	screen.add_child(top_bar)
	bottom_bar = ColorRect.new()
	bottom_bar.color = Color.BLACK
	bottom_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_bar.offset_top = -34
	screen.add_child(bottom_bar)
	title_label = Label.new()
	title_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title_label.position = Vector2(-320, 48)
	title_label.size = Vector2(640, 46)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 24)
	title_label.add_theme_color_override("font_color", Color(0.92, 0.9, 0.86))
	screen.add_child(title_label)
	skip_button = Button.new()
	skip_button.text = "SKIP CINEMATIC  [ENTER]"
	skip_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_button.position = Vector2(-260, -76)
	skip_button.size = Vector2(232, 38)
	skip_button.add_theme_font_size_override("font_size", 14)
	skip_button.pressed.connect(_skip)
	screen.add_child(skip_button)

func play(sequence: String, title: String = "") -> void:
	current_sequence = sequence
	frames.clear()
	current_frame = 0
	frame_timer = 0.0
	var directory := DirAccess.open(CINEMATIC_ROOT + sequence)
	if directory == null:
		finish()
		return
	var filenames := directory.get_files()
	filenames.sort()
	for filename in filenames:
		if filename.ends_with(".jpg") or filename.ends_with(".png"):
			var texture := load(CINEMATIC_ROOT + sequence + "/" + filename) as Texture2D
			if texture != null:
				frames.append(texture)
	if frames.is_empty():
		finish()
		return
	frame_rect.texture = frames[0]
	title_label.text = title
	title_label.visible = not title.is_empty()
	is_playing = true
	show()

func _process(delta: float) -> void:
	if not is_playing or frames.is_empty():
		return
	frame_timer += delta
	var frame_duration := 1.0 / FRAME_RATE
	while frame_timer >= frame_duration:
		frame_timer -= frame_duration
		current_frame += 1
		if current_frame >= frames.size():
			finish()
			return
		frame_rect.texture = frames[current_frame]

func _unhandled_input(event: InputEvent) -> void:
	if not is_playing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE or event.keycode == KEY_ESCAPE:
			_skip()

func _skip() -> void:
	if is_playing:
		skipped.emit(current_sequence)
		finish()

func finish() -> void:
	if not is_playing:
		return
	var sequence := current_sequence
	is_playing = false
	hide()
	completed.emit(sequence)
