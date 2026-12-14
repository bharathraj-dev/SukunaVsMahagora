class_name GameManager
extends Node

@export var total_chapters: int = 5
@export var sukuna_attack_options_enabled: bool = true
@export var active_character: BaseCharacter

const CHAPTER_TITLES: Array = [
	"Chapter 1 — First Contact",
	"Chapter 2 — The Shibuya Rift",
	"Chapter 3 — Mahagora Awakens",
	"Chapter 4 — Malevolent Shrine",
	"Chapter 5 — The Final Binding Vow",
]

var current_chapter: int = 0
var chapter_completed: Array = []
var story_complete: bool = false

func _ready() -> void:
	reset_story()

func reset_story() -> void:
	chapter_completed.resize(total_chapters)
	chapter_completed.fill(false)
	current_chapter = 0
	story_complete = false

func get_chapter_title(index: int) -> String:
	if index < 0 or index >= CHAPTER_TITLES.size():
		return ""
	return CHAPTER_TITLES[index]

func get_current_chapter_title() -> String:
	return get_chapter_title(clampi(current_chapter, 0, total_chapters - 1))

func start_story_chapter(chapter_index: int) -> void:
	if chapter_index < 0 or chapter_index >= total_chapters:
		return
	current_chapter = chapter_index

func end_story_chapter(player_won: bool) -> void:
	if current_chapter < 0 or current_chapter >= total_chapters:
		return
	if player_won:
		chapter_completed[current_chapter] = true
		current_chapter += 1
		if current_chapter >= total_chapters:
			story_complete = true

func get_current_chapter() -> int:
	return current_chapter

func is_story_complete() -> bool:
	return story_complete

func enable_sukuna_attack_options(enable: bool) -> void:
	sukuna_attack_options_enabled = enable

func set_active_character(character: BaseCharacter) -> void:
	active_character = character
