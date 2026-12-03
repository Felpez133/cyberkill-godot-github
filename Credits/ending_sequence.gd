extends Node
## SEQUÊNCIA DE ENCERRAMENTO DA FASE 2 (Credits/ending_sequence.gd).
## Está no nó "EndingSequence" de level_2.tscn. Quem edita textos/nomes/cores/tempos é o
## Credits/credits_config.gd; esta classe só conduz a ordem dos acontecimentos:
##
##  1. o boss morre (sinal boss_morreu: o jogador já fica travado e invulnerável) e a animação de
##     morte termina (sinal boss_derrotado do Boss/boss_fb1.gd) — só então a sequência começa, e só uma vez;
##  2. o personagem caminha, com a física normal, a partir de onde está até o CENTRO HORIZONTAL DA TELA
##     (centro da câmera, que na arena fica travada no meio da sala) sem teletransporte;
##  3. para, fica virado para a DIREITA em idle;
##  4. os créditos aparecem (um bloco por vez, com fade) e a música "happy end" começa;
##  5. a tela escurece suavemente e surge "OBRIGADO POR JOGAR!" e depois a mensagem complementar;
##  6. depois de um tempo aparece o botão para voltar ao menu (a tela não reinicia sozinha).
##
## O controle do jogador é travado por personagem.gd (begin_scripted_control) só durante a sequência.

signal sequence_started
signal sequence_finished

## O boss da arena (arraste o nó Boss da cena).
@export var boss: Node2D
## Tempo máximo da caminhada (se algo travar o personagem, a sequência segue mesmo assim).
@export var walk_timeout: float = 20.0
## Distância (px) do centro em que ele considera que chegou.
@export var arrive_tolerance: float = 6.0
@export_file("*.tscn") var menu_scene: String = "res://Menu.tscn"
## Plano B: segundos depois da morte do boss em que os créditos começam mesmo sem o aviso final.
const FALLBACK_START_DELAY := 6.0

var started := false
var player: Node2D

var layer: CanvasLayer
var dim: ColorRect
var credit_box: VBoxContainer
var role_label: Label
var names_label: Label
var thanks_title: Label
var thanks_sub: Label
var menu_button: Button


func _ready() -> void:
	if boss == null:
		push_warning("EndingSequence: o campo 'Boss' está vazio.")
		return
	boss.connect("boss_morreu", _on_boss_dying)
	boss.connect("boss_derrotado", _on_boss_defeated)


## O boss começou a morrer: o relógio da partida PARA, o jogador já não recebe comandos nem leva dano
## durante a animação e, por garantia, a sequência dos créditos é agendada mesmo que o aviso final
## do boss ("boss_derrotado") não chegue (o primeiro que acontecer inicia; só roda uma vez).
func _on_boss_dying() -> void:
	print("[Ending] boss morreu: relógio parado, créditos a caminho")
	GameTimer.stop()
	player = get_tree().get_first_node_in_group("player") as Node2D
	if player != null and player.has_method("begin_scripted_control"):
		player.call("begin_scripted_control")
	await get_tree().create_timer(FALLBACK_START_DELAY).timeout
	if not started:
		push_warning("EndingSequence: 'boss_derrotado' não chegou; iniciando os créditos pelo plano B.")
		_on_boss_defeated()


## A animação de morte acabou: começa a sequência (uma única vez).
func _on_boss_defeated() -> void:
	if started:
		return
	started = true
	print("[Ending] iniciando a sequência de créditos")
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Node2D
	sequence_started.emit()
	_run()


func _run() -> void:
	await _walk_to_center()
	await get_tree().create_timer(CreditsConfig.PAUSE_BEFORE_CREDITS).timeout
	_build_ui()
	await _play_credits()
	await _show_thanks()
	sequence_finished.emit()


# ---------------------------------------------------------------- caminhada
func _walk_to_center() -> void:
	if player == null:
		return
	player.call("begin_scripted_control")
	var camera := get_viewport().get_camera_2d()
	var target_x := camera.get_screen_center_position().x if camera != null else player.global_position.x
	var start_sign := signf(target_x - player.global_position.x)
	var elapsed := 0.0
	while elapsed < walk_timeout:
		var delta_x := target_x - player.global_position.x
		# Chegou (ou passou do ponto): para.
		if absf(delta_x) <= arrive_tolerance or signf(delta_x) != start_sign:
			break
		player.set("scripted_direction", signf(delta_x))
		await get_tree().physics_frame
		elapsed += get_physics_process_delta_time()
	player.set("scripted_direction", 0.0)
	await get_tree().physics_frame
	# Virado para a direita, em idle (o idle é tocado pelo próprio jogador quando a direção é 0).
	player.call("update_facing", 1.0)
	player.call("play_animation", "idle")


# ---------------------------------------------------------------- interface
func _build_ui() -> void:
	layer = CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	dim = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(CreditsConfig.DIM_COLOR, 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)

	# Créditos: coluna à direita, de frente para o personagem (que fica no centro olhando para a direita).
	var area := Control.new()
	area.anchor_left = CreditsConfig.CREDITS_LEFT
	area.anchor_right = CreditsConfig.CREDITS_RIGHT
	area.anchor_top = CreditsConfig.CREDITS_TOP
	area.anchor_bottom = CreditsConfig.CREDITS_BOTTOM
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(area)
	credit_box = VBoxContainer.new()
	credit_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	credit_box.alignment = BoxContainer.ALIGNMENT_CENTER
	credit_box.add_theme_constant_override("separation", 10)
	credit_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	credit_box.modulate.a = 0.0
	area.add_child(credit_box)
	role_label = _make_label(CreditsConfig.ROLE_FONT_SIZE, CreditsConfig.ROLE_COLOR)
	names_label = _make_label(CreditsConfig.NAME_FONT_SIZE, CreditsConfig.NAME_COLOR)
	credit_box.add_child(role_label)
	credit_box.add_child(names_label)

	# Tela de agradecimento (no alto da tela; o personagem fica no chão, embaixo).
	thanks_title = _make_label(CreditsConfig.THANKS_FONT_SIZE, CreditsConfig.THANKS_COLOR)
	_place_wide(thanks_title, 0.14, 0.30)
	thanks_title.text = CreditsConfig.THANKS_TITLE
	thanks_title.modulate.a = 0.0
	root.add_child(thanks_title)
	thanks_sub = _make_label(CreditsConfig.THANKS_SUB_FONT_SIZE, CreditsConfig.THANKS_SUB_COLOR)
	_place_wide(thanks_sub, 0.32, 0.40)
	thanks_sub.text = CreditsConfig.THANKS_SUBTITLE
	thanks_sub.modulate.a = 0.0
	root.add_child(thanks_sub)
	menu_button = Button.new()
	menu_button.text = CreditsConfig.MENU_BUTTON_TEXT
	menu_button.anchor_left = 0.5
	menu_button.anchor_right = 0.5
	menu_button.anchor_top = 0.44
	menu_button.anchor_bottom = 0.44
	menu_button.offset_left = -130.0
	menu_button.offset_right = 130.0
	menu_button.offset_top = 0.0
	menu_button.offset_bottom = 52.0
	menu_button.modulate.a = 0.0
	menu_button.disabled = true
	menu_button.pressed.connect(_return_to_menu)
	root.add_child(menu_button)


func _make_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.03, 0.08, 1.0))
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _place_wide(label: Label, top: float, bottom: float) -> void:
	label.anchor_left = 0.0
	label.anchor_right = 1.0
	label.anchor_top = top
	label.anchor_bottom = bottom


# ---------------------------------------------------------------- créditos
func _play_credits() -> void:
	var first := true
	for entry in CreditsConfig.ENTRIES:
		role_label.text = str(entry.get("role", ""))
		names_label.text = "\n".join(PackedStringArray(entry.get("names", [])))
		if first:
			first = false
			# A música começa junto com o primeiro bloco de créditos.
			_start_ending_music()
		var tween := create_tween()
		tween.tween_property(credit_box, "modulate:a", 1.0, CreditsConfig.ENTRY_FADE_IN)
		tween.tween_interval(CreditsConfig.ENTRY_HOLD)
		tween.tween_property(credit_box, "modulate:a", 0.0, CreditsConfig.ENTRY_FADE_OUT)
		tween.tween_interval(CreditsConfig.ENTRY_GAP)
		await tween.finished


func _start_ending_music() -> void:
	var music := get_node_or_null("/root/MusicManager")
	if music != null and music.has_method("play_ending_music"):
		music.call("play_ending_music")


# ---------------------------------------------------------------- agradecimento
func _show_thanks() -> void:
	# Transição suave: a tela escurece (o personagem continua visível por baixo).
	var fade := create_tween()
	fade.tween_property(dim, "color:a", CreditsConfig.DIM_ALPHA, CreditsConfig.DIM_TIME)
	await fade.finished
	await get_tree().process_frame
	thanks_title.pivot_offset = thanks_title.size * 0.5
	thanks_title.scale = Vector2(0.92, 0.92)
	var title_tween := create_tween().set_parallel(true)
	title_tween.tween_property(thanks_title, "modulate:a", 1.0, CreditsConfig.THANKS_TITLE_TIME)
	title_tween.tween_property(thanks_title, "scale", Vector2.ONE, CreditsConfig.THANKS_TITLE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await title_tween.finished
	await get_tree().create_timer(CreditsConfig.THANKS_SUBTITLE_DELAY).timeout
	var sub_tween := create_tween()
	sub_tween.tween_property(thanks_sub, "modulate:a", 1.0, CreditsConfig.THANKS_TITLE_TIME)
	await sub_tween.finished
	await get_tree().create_timer(CreditsConfig.MENU_BUTTON_DELAY).timeout
	menu_button.disabled = false
	var button_tween := create_tween()
	button_tween.tween_property(menu_button, "modulate:a", 1.0, 0.8)
	await button_tween.finished
	menu_button.grab_focus()


func _return_to_menu() -> void:
	menu_button.disabled = true
	GameTimer.reset()
	SceneTransition.change_scene(menu_scene)
