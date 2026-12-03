extends CanvasLayer
## RELÓGIO DA PARTIDA (autoload "GameTimer", systems/game_timer.gd).
##
## - COMEÇA quando o jogador entra no tutorial (tutorial.gd chama GameTimer.start()).
## - Dura DURATION segundos (3 minutos) e continua entre cenas (tutorial, cidade, fases, boss).
## - NÃO conta com o jogo pausado (diálogos da Punk e menu de pausa).
## - Chegou a zero: o jogo congela e aparece a tela "ACABOU O TEMPO!" com o botão de voltar ao menu.
## - Se o jogador MATAR O BOSS da fase 2, a sequência final chama GameTimer.stop(): o relógio para,
##   some da tela e entram os créditos.
## - Voltou para o menu (Menu.tscn / MainMenu.tscn): o relógio é zerado e fica pronto para
##   recomeçar quando o próximo tutorial começar.
## Para mudar a duração padrão, altere DURATION. Os cheats "4min" e "5min" (GameSettings) trocam para 4 ou 5 minutos.

signal time_up

const DURATION := 180.0
const MENU_SCENE := "res://Menu.tscn"
## Caminhos (em minúsculas) das cenas de menu: ao entrar numa delas o relógio é zerado.
const MENU_SCENES: Array[String] = ["res://menu.tscn", "res://mainmenu.tscn"]

var time_left := DURATION
var _sub_label: Label
var running := false
var _time_up_shown := false
var _label: Label
var _overlay: Control
var _menu_button: Button


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS # precisa funcionar com o jogo pausado (tela de fim de tempo)
	_build_label()
	_build_overlay()


func _build_label() -> void:
	_label = Label.new()
	_label.anchor_left = 1.0
	_label.anchor_right = 1.0
	_label.offset_left = -240.0
	_label.offset_right = -16.0
	_label.offset_top = 8.0
	_label.offset_bottom = 44.0
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.add_theme_font_size_override("font_size", 26)
	_label.add_theme_color_override("font_outline_color", Color(0, 0.03, 0.08, 1))
	_label.add_theme_constant_override("outline_size", 6)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.visible = false
	add_child(_label)


func _build_overlay() -> void:
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.0, 0.03, 0.88)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	_overlay.add_child(box)
	var title := _make_text("ACABOU O TEMPO!", 64, Color(1.0, 0.25, 0.3))
	box.add_child(title)
	_sub_label = _make_text("O tempo terminou antes de você derrotar o boss.", 24, Color(0.85, 0.92, 1.0))
	box.add_child(_sub_label)
	_menu_button = Button.new()
	_menu_button.text = "VOLTAR AO MENU"
	_menu_button.custom_minimum_size = Vector2(260, 52)
	_menu_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_menu_button.pressed.connect(_on_menu_pressed)
	box.add_child(_menu_button)


func _make_text(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	label.add_theme_constant_override("outline_size", 6)
	return label


## Duração da partida em segundos: 3 min, ou 4/5 min se o cheat "4min"/"5min" estiver ligado.
func duration() -> float:
	if GameSettings.cheat_time_minutes > 0:
		return GameSettings.cheat_time_minutes * 60.0
	return DURATION


## Começa a contar (chamado ao entrar no tutorial). Se já está contando, não faz nada: assim recarregar o
## tutorial depois de morrer não devolve os 3 minutos.
func start() -> void:
	if running or _time_up_shown:
		return
	time_left = duration()
	running = true
	_label.show()
	_update_label()


## Para o relógio e o tira da tela (boss derrotado: o tempo não importa mais).
func stop() -> void:
	running = false
	_label.hide()


## Zera tudo: relógio parado, 3:00 de volta e tela de fim de tempo escondida. Chamado ao voltar ao menu.
func reset() -> void:
	running = false
	time_left = duration()
	_label.hide()
	if _time_up_shown:
		_time_up_shown = false
		_overlay.hide()
		get_tree().paused = false


func _process(delta: float) -> void:
	_check_menu()
	if _time_up_shown:
		# Nada (falas, menu de pausa) pode destravar o jogo atrás da tela de fim de tempo.
		if not get_tree().paused:
			get_tree().paused = true
		return
	if not running or get_tree().paused:
		return
	time_left = maxf(time_left - delta, 0.0)
	_update_label()
	if time_left <= 0.0:
		_on_time_up()


## Entrou numa cena de menu: zera o relógio para a próxima partida.
func _check_menu() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	if MENU_SCENES.has(scene.scene_file_path.to_lower()) and (running or _time_up_shown or time_left != duration()):
		reset()


func _update_label() -> void:
	var total := int(ceil(time_left))
	_label.text = "TEMPO  %d:%02d" % [floori(total / 60.0), total % 60]
	var color := Color(0.85, 0.95, 1.0)
	if time_left <= 10.0:
		color = Color(1.0, 0.25, 0.3)
		_label.modulate.a = 1.0 if int(Time.get_ticks_msec() / 300) % 2 == 0 else 0.45
	else:
		_label.modulate.a = 1.0
		if time_left <= 30.0:
			color = Color(1.0, 0.7, 0.2)
	_label.add_theme_color_override("font_color", color)


func _on_time_up() -> void:
	running = false
	_time_up_shown = true
	_label.hide()
	get_tree().paused = true
	_overlay.show()
	_menu_button.grab_focus()
	time_up.emit()


# O ESC não pode fechar a tela de fim de tempo (o menu de pausa do jogador despausaria o jogo).
func _input(event: InputEvent) -> void:
	if _time_up_shown and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()


func _on_menu_pressed() -> void:
	_menu_button.disabled = true
	reset()
	var ok: bool = await SceneTransition.change_scene(MENU_SCENE)
	if not ok:
		get_tree().change_scene_to_file(MENU_SCENE)
	_menu_button.disabled = false
