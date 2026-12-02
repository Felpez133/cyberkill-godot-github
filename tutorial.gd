extends Node2D
## Tutorial do CyberKill.
##
## Os diálogos agora são da PUNK (autoload Narrator: retrato, nome, delay de 1,5 s para pular e
## textos que mudam conforme teclado/controle). Os textos usam {move} {jump} {interact} {dash}
## {attack}. O painel de comandos fixo (UI/command_panel.tscn) mostra só o que já foi ensinado.
##
## O cenário (chão, paredes e pilares no TileMapLayer), o jogador, a caixa do Wall Jump,
## a arma e os gatilhos de diálogo agora são NÓS da cena Tutorial.tscn: abra a cena no
## editor e mova/duplique tudo visualmente. Este script cuida só dos diálogos e do fluxo.
##
## Gatilhos: filhos do nó "Triggers" (cena Tutorial/tutorial_trigger.tscn).
## Escolha a etapa de cada um no Inspector (propriedade "Stage").

var pending_finish := false
var command_panel: CanvasLayer
var attack_command_added := false
var shown_stages: Dictionary = {}
var player_start := Vector2.ZERO
var spike_lock := false

func _ready() -> void:
	PlayerData.new_game()
	_connect_triggers()
	_connect_spikes()
	_setup_command_panel()
	Narrator.dialogue_finished.connect(_on_dialogue_finished)
	# A Punk se apresenta ANTES de dar qualquer instrução.
	_show_dialogue([
		"Oi, Biker! Eu sou a Punk e vou te guiar durante o treinamento.",
		"Ande com {move} e pule com {jump}. Para interagir com objetos, use {interact}.\n\nAvance pelo cenário que eu ensino o resto.",
	])


func _setup_command_panel() -> void:
	command_panel = (load("res://UI/command_panel.tscn") as PackedScene).instantiate()
	add_child(command_panel)
	command_panel.call("set_commands", ["move", "jump", "interact"])


func _process(_delta: float) -> void:
	# O ataque só entra no painel depois que o jogador pega a arma.
	if not attack_command_added and PlayerData.has_weapon and command_panel != null:
		attack_command_added = true
		command_panel.call("add_command", "attack")

## Espinhos do buraco (TileMapLayer2/Area2D): voltam o jogador ao começo SEM repetir os diálogos
## já mostrados e com um único aviso "tente de novo".
func _connect_spikes() -> void:
	var player := get_node_or_null("Player") as Node2D
	if player != null:
		player_start = player.global_position
	var spikes := get_node_or_null("TileMapLayer2/Area2D") as Area2D
	if spikes == null:
		push_warning("Tutorial: Area2D dos espinhos (TileMapLayer2/Area2D) não encontrada.")
		return
	spikes.body_entered.connect(_on_spikes_entered)

func _on_spikes_entered(body: Node2D) -> void:
	if not body.is_in_group("player") or spike_lock:
		return
	spike_lock = true
	body.global_position = player_start
	body.set("velocity", Vector2.ZERO)
	body.set("is_dashing", false)
	body.set("air_dashes_remaining", body.get("max_air_dashes"))
	var camera := body.get_node_or_null("Camera2D") as Camera2D
	if camera != null:
		camera.reset_smoothing()
	_show_dialogue(["Os espinhos te mandaram de volta ao começo.\n\nTente de novo!"])
	spike_lock = false

func _connect_triggers() -> void:
	var triggers := get_node_or_null("Triggers")
	if triggers == null:
		push_warning("Tutorial: nó 'Triggers' não encontrado; os diálogos de etapa não serão ativados.")
		return
	for trigger in triggers.get_children():
		var stage = trigger.get("stage")
		if trigger is Area2D and stage != null:
			trigger.body_entered.connect(_on_trigger_entered.bind(int(stage)))

func _on_trigger_entered(body: Node2D, stage: int) -> void:
	if not body.is_in_group("player") or shown_stages.has(stage):
		return
	shown_stages[stage] = true
	match stage:
		0:
			_show_dialogue(["Você pode andar para a esquerda e para a direita com {move}.\n\nPule com {jump} para alcançar plataformas e evitar obstáculos."])
		1:
			# Texto resumido (antes era em dois parágrafos longos).
			_show_dialogue(["Uma caixa! Chegue perto e aperte {interact}: ela explode e revela um pendrive.\n\nPegue o pendrive também com {interact} para desbloquear o Wall Jump."])
		2:
			if PlayerData.has_wall_jump:
				# Texto resumido.
				_show_dialogue(["Wall Jump liberado! Encoste em uma parede e aperte {jump}: o Biker é impulsionado para longe dela.\n\nDá para repetir o salto, respeitando um pequeno intervalo."])
			else:
				_show_dialogue(["A habilidade Wall Jump ainda está bloqueada. Abra a caixa com {interact} e pegue o pendrive (também com {interact}) antes de tentar saltar nas paredes."])
		3:
			_show_dialogue(["A arma está logo adiante. Chegue perto e aperte {interact} para pegá-la.\n\nSem arma, o Biker não tem ataque."])
		5:
			if command_panel != null:
				command_panel.call("add_command", "dash")
			_show_dialogue(["Esse buraco é largo demais para um pulo comum.\n\nPule e, no ar, aperte {dash} para dar um DASH: um impulso rápido para a frente na direção em que você olha.\n\nVocê tem até 2 dashes antes de tocar o chão de novo (eles recarregam ao pisar). Cair nos espinhos te leva de volta ao começo."])
		4:
			_show_dialogue(["Agora que você tem uma arma, use {attack} para disparar.\n\nBoa! O treinamento terminou. Siga para a cidade quando estiver pronto."], true)

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.02, 0.07, 0.97)
	style.border_color = Color(0.05, 0.8, 1.0, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	return style

## Mostra uma ou mais falas da Punk (Narrator). "finish" = é a última fala do tutorial: depois dela
## vem a escolha de dificuldade.
func _show_dialogue(lines: Array, finish: bool = false) -> void:
	pending_finish = finish
	Narrator.say(lines, "", true)


func _on_dialogue_finished(_id: String) -> void:
	if pending_finish:
		pending_finish = false
		_show_difficulty_choice()


## --- ESCOLHA DE DIFICULDADE (acontece quando o tutorial termina) ---------------------------------
## O valor escolhido vai para PlayerData.difficulty (via Difficulty.set_mode) e vale na campanha toda.
var difficulty_chosen := false

func _show_difficulty_choice() -> void:
	get_tree().paused = true
	var layer := CanvasLayer.new()
	layer.layer = 51
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.005, 0.008, 0.025, 0.72)
	layer.add_child(shade)

	var panel := Panel.new()
	panel.position = Vector2(65, 250)
	panel.size = Vector2(1030, 390)
	panel.add_theme_stylebox_override("panel", _panel_style())
	layer.add_child(panel)

	var title := Label.new()
	title.position = Vector2(28, 20)
	title.size = Vector2(970, 38)
	title.text = "ESCOLHA A DIFICULDADE"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.35, 0.9, 1.0))
	panel.add_child(title)

	var body := Label.new()
	body.position = Vector2(28, 68)
	body.size = Vector2(970, 190)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 16)
	body.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	body.text = "Agora que você já conhece os controles, escolha como será a campanha. A escolha vale até o fim dela.\n\nFÁCIL: mapas menores, menos inimigos e com menos vida, bosses de uma fase só e mais setas e dicas ensinando as mecânicas.\n\nMÉDIO: mapas maiores, mais inimigos com a vida padrão, bosses de duas fases e menos setas, só com introduções curtas.\n\nDIFÍCIL: igual ao médio, mas você tem só 1 vida e os inimigos têm 40% mais vida."
	panel.add_child(body)

	var easy_button := Button.new()
	easy_button.position = Vector2(60, 295)
	easy_button.size = Vector2(280, 56)
	easy_button.text = "FÁCIL"
	easy_button.pressed.connect(_on_difficulty_chosen.bind(Difficulty.Mode.EASY))
	panel.add_child(easy_button)

	var medium_button := Button.new()
	medium_button.position = Vector2(375, 295)
	medium_button.size = Vector2(280, 56)
	medium_button.text = "MÉDIO"
	medium_button.pressed.connect(_on_difficulty_chosen.bind(Difficulty.Mode.MEDIUM))
	panel.add_child(medium_button)

	var hard_button := Button.new()
	hard_button.position = Vector2(690, 295)
	hard_button.size = Vector2(280, 56)
	hard_button.text = "DIFÍCIL"
	var red := Color(1.0, 0.15, 0.15)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		hard_button.add_theme_color_override(color_name, red)
	hard_button.pressed.connect(_on_difficulty_chosen.bind(Difficulty.Mode.HARD))
	panel.add_child(hard_button)

	medium_button.grab_focus()

func _on_difficulty_chosen(mode: int) -> void:
	if difficulty_chosen:
		return
	difficulty_chosen = true
	Difficulty.set_mode(mode)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://node_2d.tscn")

