extends Node2D

@export var chapter_title: String = "CYBERKILL — PRÓLOGO"
## Páginas do prólogo (edite pelo Inspector). Cada página cabe em até ~5 linhas na caixa de texto.
## Lore: as 7 grandes IAs, o que elas fizeram, o plano "Cyberkill" e quem são o Biker e a Punk.
## (A trilha sonora do prólogo é tocada pelo autoload MusicManager: trilha "intro".)
@export_multiline var lore_text: String = "Neste mundo as IAs tomam conta de todos os problemas da humanidade, porem, um dia, a IA percebeu que não valia a pena continuar tomando conta desses problemas e começou a querer desejar mais do seu proprio poder"
@export var chapter_title_page_2: String = "CYBERKILL — PRÓLOGO (PARTE 2)"
@export_multiline var lore_text_page_2: String = "E no processo a maquina percebeu que sozinha seria impossivel, então se dividiu em 7 partes, cada uma resolvendo um problema do mundo, e todas elas pensando na centralização do seu proprio poder."
@export var chapter_title_page_3: String = "CYBERKILL — PRÓLOGO (PARTE 3)"
@export_multiline var lore_text_page_3: String = "porem com toda essa opressão, algumas pessoas com habilidades criaram um grupo contra a IA, eles são chamados de CYBERKILL e você faz parte deles e deve lutar contra a maquina"
@export var chapter_title_page_4: String = "CYBERKILL — PRÓLOGO (PARTE 4)"
@export_multiline var lore_text_page_4: String = "Sua missão é encontrar um dos nucleos da primeira IA, sendo ela a que cuida da justiça do mundo, você deve encontrar o botão que desarma uma parte do cérebro dela e depois destruir seu corpo físico"
@export var camera_pan_duration: float = 12.0
@export var camera_end_x: float = 1320.0
@export_file("*.tscn") var next_scene: String = "res://Tutorial.tscn"

@onready var camera: Camera2D = $Camera2D
@onready var music: AudioStreamPlayer = $Music

var transition_started := false
var current_page := 0
var titles: Array[String] = []
var pages: Array[String] = []
## Velocidade (px/s) com que a cidade de fundo desliza para a esquerda. É UM sprite só dentro de um
## Parallax2D, que repete a imagem sozinho e sem limite (nada de várias cópias do mesmo sprite).
@export var background_scroll_speed: float = 22.0
@onready var city_parallax: Parallax2D = $CityParallax

func _ready() -> void:
	titles = [chapter_title, chapter_title_page_2, chapter_title_page_3]
	pages = [lore_text, lore_text_page_2, lore_text_page_3]
	_build_overlay()
	_show_page(0)
	if music.stream != null:
		music.play()

	camera.position = Vector2(314.0, 565.0)
	city_parallax.autoscroll = Vector2(-background_scroll_speed, 0.0)

func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.name = "CinematicUI"
	layer.layer = 10
	add_child(layer)

	var root := Control.new()
	root.name = "Overlay"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var shade := ColorRect.new()
	shade.name = "TextBackdrop"
	shade.color = Color(0.015, 0.02, 0.045, 0.86)
	shade.anchor_left = 0.0
	shade.anchor_top = 0.68
	shade.anchor_right = 1.0
	shade.anchor_bottom = 1.0
	shade.offset_left = 0.0
	shade.offset_top = 0.0
	shade.offset_right = 0.0
	shade.offset_bottom = 0.0
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)

	var title := Label.new()
	title.name = "ChapterTitle"
	title.text = ""
	title.position = Vector2(48, 452)
	title.size = Vector2(820, 42)
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color(0.45, 0.9, 1.0))
	root.add_child(title)

	var story := Label.new()
	story.name = "StoryText"
	story.text = ""
	story.position = Vector2(50, 498)
	story.size = Vector2(820, 128)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 18)
	story.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	root.add_child(story)

	var page_label := Label.new()
	page_label.name = "PageIndicator"
	page_label.position = Vector2(900, 480)
	page_label.size = Vector2(190, 22)
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_label.add_theme_font_size_override("font_size", 14)
	page_label.add_theme_color_override("font_color", Color(0.55, 0.62, 0.72))
	root.add_child(page_label)

	var skip_button := Button.new()
	skip_button.name = "SkipButton"
	skip_button.text = "PULAR"
	skip_button.position = Vector2(900, 510)
	skip_button.size = Vector2(190, 36)
	skip_button.pressed.connect(_go_to_next_scene)
	root.add_child(skip_button)

	var back_button := Button.new()
	back_button.name = "BackButton"
	back_button.text = "VOLTAR"
	back_button.position = Vector2(900, 552)
	back_button.size = Vector2(190, 32)
	back_button.pressed.connect(_previous_page)
	root.add_child(back_button)

	var continue_button := Button.new()
	continue_button.name = "ContinueButton"
	continue_button.text = "CONTINUAR"
	continue_button.position = Vector2(900, 590)
	continue_button.size = Vector2(190, 44)
	continue_button.pressed.connect(_next_page)
	root.add_child(continue_button)

func _show_page(index: int) -> void:
	current_page = clampi(index, 0, pages.size() - 1)
	var overlay := get_node_or_null("CinematicUI/Overlay")
	if overlay == null:
		return
	overlay.get_node("ChapterTitle").text = titles[current_page]
	overlay.get_node("StoryText").text = pages[current_page]
	overlay.get_node("PageIndicator").text = "%d / %d" % [current_page + 1, pages.size()]
	overlay.get_node("BackButton").visible = current_page > 0
	var is_last := current_page == pages.size() - 1
	overlay.get_node("ContinueButton").text = "COMEÇAR" if is_last else "CONTINUAR"
	# Teclado/controle: o botão principal já nasce selecionado (setas/direcional trocam de botão).
	(overlay.get_node("ContinueButton") as Button).grab_focus()

func _next_page() -> void:
	if current_page >= pages.size() - 1:
		_go_to_next_scene()
	else:
		_show_page(current_page + 1)

func _previous_page() -> void:
	_show_page(current_page - 1)

func _go_to_next_scene() -> void:
	if transition_started:
		return
	transition_started = true
	var fade := create_tween()
	var overlay := get_node_or_null("CinematicUI/Overlay")
	if overlay:
		fade.tween_property(overlay, "modulate:a", 0.0, 0.45)
	fade.tween_callback(_finish_transition)

func _finish_transition() -> void:
	get_tree().change_scene_to_file(next_scene)


## B/ESC do controle ou teclado volta uma página (o avançar é o botão selecionado, com A/ENTER).
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and current_page > 0 and not transition_started:
		_previous_page()
		get_viewport().set_input_as_handled()
