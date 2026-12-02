extends CanvasLayer
## Diálogos da PUNK (autoload "Narrator" — o nome do autoload foi mantido para não quebrar nada).
##
## Uso em qualquer script:
##     Narrator.say(["Primeira fala.", "Segunda fala."], "id_unico")
## Com um id, a fala só toca UMA vez por jogo (PlayerData.narration_seen, zerado em new_game()).
## Sem id, toca sempre. Para forçar de novo: Narrator.say(linhas, id, true).
## Cada fala pode ser um texto ou um dicionário {"text": "...", "speaker": "OUTRO NOME"}.
## Também dá para usar a cena Narrator/narrator_trigger.tscn: arraste para a fase,
## escreva as falas no Inspector e pronto.
##
## Retrato: a Punk (sprites/personagens beta/2 Punk/Punk_idle.png, recortada no busto e animada).
## Para usar outra imagem, mude PORTRAIT_SHEET / PORTRAIT_REGION abaixo.
## Avançar: E, Enter/Espaço, clique (teclado) ou A/B (controle) — só depois de SKIP_DELAY segundos
## (1,5 s) em CADA fala, para dar tempo de começar a ler.
## Os textos aceitam {interact} {jump} {move} {dash} {attack}: viram o nome da tecla/botão do
## dispositivo que o jogador está usando (veja systems/input_hints.gd).

signal dialogue_finished(id: String)

## Tempo mínimo (segundos) antes de poder pular cada fala.
const SKIP_DELAY := 1.5
## Punk: 4 quadros de 48x48; o recorte pega cabeça e busto.
const PORTRAIT_SHEET := "res://sprites/personagens beta/2 Punk/Punk_idle.png"
const PORTRAIT_FRAME_WIDTH := 48
const PORTRAIT_FRAMES := 4
const PORTRAIT_REGION := Rect2(0, 12, 28, 28)
const PORTRAIT_FPS := 5.0

## Retrato por nome de quem fala (linhas {"text": ..., "speaker": "Biker"}). Quem não está na lista usa a Punk.
const PORTRAITS := {
	"Punk": {"sheet": PORTRAIT_SHEET, "region": PORTRAIT_REGION, "frame_width": 48, "frames": 4},
	"Biker": {"sheet": "res://sprites/personagens beta/1 Biker/Biker_idle.png", "region": Rect2(4, 4, 32, 32), "frame_width": 48, "frames": 4},
}

@export var speaker_name := "Punk"
@export var chars_per_second := 45.0
@export var pause_game := true

var active := false
var queue: Array = []
var current_id := ""
var typed_chars := 0.0
var typing := false
var paused_before := false

var root: Control
var name_label: Label
var text_label: Label
var hint_label: Label
var portrait_rect: TextureRect
var portrait_fallback: ColorRect
var portrait_atlas: AtlasTexture
var portrait_time := 0.0
var portrait_config: Dictionary = {}
var skip_delay_left := 0.0
var current_raw := ""


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	root.hide()
	InputHints.device_changed.connect(_on_device_changed)


func say(lines: Array, id: String = "", force: bool = false) -> bool:
	if lines.is_empty():
		return false
	if id != "" and not force and PlayerData.narration_seen.get(id, false):
		return false
	if id != "":
		PlayerData.narration_seen[id] = true
	for line in lines:
		queue.append(line)
	if active:
		return true
	current_id = id
	active = true
	paused_before = get_tree().paused
	if pause_game:
		get_tree().paused = true
	root.show()
	Sfx.play("notification") # uma vez só, quando o diálogo da Punk aparece
	_play_first_dialogue_error()
	_next_line()
	return true


## Som de erro na PRIMEIRA fala da Punk no node_2d e no tutorial (volta a tocar em jogo novo).
func _play_first_dialogue_error() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var path := scene.scene_file_path.to_lower()
	if path != "res://node_2d.tscn" and path != "res://tutorial.tscn":
		return
	var key := "sfx_error_" + path
	if PlayerData.narration_seen.get(key, false):
		return
	PlayerData.narration_seen[key] = true
	Sfx.play("error")


func _next_line() -> void:
	if queue.is_empty():
		_finish()
		return
	var line = queue.pop_front()
	var speaker := speaker_name
	var text := ""
	if line is Dictionary:
		text = str(line.get("text", ""))
		speaker = str(line.get("speaker", speaker_name))
	else:
		text = str(line)
	name_label.text = speaker
	_set_portrait(speaker)
	current_raw = text
	text_label.text = InputHints.format(text)
	text_label.visible_characters = 0
	typed_chars = 0.0
	typing = true
	skip_delay_left = SKIP_DELAY
	_update_hint()


func _finish() -> void:
	active = false
	typing = false
	root.hide()
	if pause_game:
		get_tree().paused = paused_before
	var finished_id := current_id
	current_id = ""
	dialogue_finished.emit(finished_id)


func _process(delta: float) -> void:
	if not active:
		return
	_animate_portrait(delta)
	if skip_delay_left > 0.0:
		skip_delay_left = maxf(0.0, skip_delay_left - delta)
		if skip_delay_left == 0.0:
			_update_hint()
	if not typing:
		return
	typed_chars += chars_per_second * delta
	var total := text_label.get_total_character_count()
	text_label.visible_characters = int(typed_chars)
	if int(typed_chars) >= total:
		text_label.visible_characters = -1
		typing = false


func _input(event: InputEvent) -> void:
	if not active:
		return
	var advance := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance = true
	elif (event is InputEventKey or event is InputEventJoypadButton) and event.pressed and not event.is_echo():
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
			advance = true
	if not advance:
		return
	get_viewport().set_input_as_handled()
	if skip_delay_left > 0.0:
		return # delay obrigatório: ainda não pode pular esta fala
	if typing:
		text_label.visible_characters = -1
		typing = false
	else:
		_next_line()


## Aviso de como avançar (muda com o dispositivo; fica apagado durante o delay).
func _update_hint() -> void:
	if hint_label == null:
		return
	if skip_delay_left > 0.0:
		hint_label.text = "..."
	else:
		hint_label.text = InputHints.advance_hint() + "  ▶"


## Troca o retrato conforme quem fala (Punk ou Biker).
func _set_portrait(speaker: String) -> void:
	if portrait_atlas == null:
		return
	var config: Dictionary = PORTRAITS.get(speaker, PORTRAITS["Punk"])
	if config == portrait_config:
		return
	var sheet := str(config["sheet"])
	if not ResourceLoader.exists(sheet):
		return
	portrait_config = config
	portrait_atlas.atlas = load(sheet)
	portrait_time = 0.0


func _animate_portrait(delta: float) -> void:
	if portrait_atlas == null or portrait_config.is_empty():
		return
	portrait_time += delta
	var frames := int(portrait_config["frames"])
	var frame_width := int(portrait_config["frame_width"])
	var region: Rect2 = portrait_config["region"]
	var frame := int(portrait_time * PORTRAIT_FPS) % frames
	portrait_atlas.region = Rect2(frame * frame_width + region.position.x, region.position.y, region.size.x, region.size.y)


## Se o jogador trocar de teclado para controle (ou o contrário) no meio da fala, o texto é refeito.
func _on_device_changed(_is_gamepad: bool) -> void:
	if active:
		text_label.text = InputHints.format(current_raw)
		_update_hint()


func _build_ui() -> void:
	root = Control.new()
	root.name = "NarratorRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var panel := Panel.new()
	panel.name = "Panel"
	panel.anchor_left = 0.05
	panel.anchor_right = 0.95
	panel.anchor_top = 0.68
	panel.anchor_bottom = 0.96
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.02, 0.07, 0.95)
	style.border_color = Color(0.05, 0.8, 1.0, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	portrait_fallback = ColorRect.new()
	portrait_fallback.name = "PortraitFallback"
	portrait_fallback.color = Color(0.05, 0.25, 0.35, 1.0)
	portrait_fallback.position = Vector2(16, 16)
	portrait_fallback.size = Vector2(110, 110)
	panel.add_child(portrait_fallback)
	var initial := Label.new()
	initial.text = "P"
	initial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	initial.add_theme_font_size_override("font_size", 56)
	initial.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
	portrait_fallback.add_child(initial)

	portrait_rect = TextureRect.new()
	portrait_rect.name = "Portrait"
	portrait_rect.position = Vector2(16, 16)
	portrait_rect.size = Vector2(110, 110)
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	panel.add_child(portrait_rect)
	portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(PORTRAIT_SHEET):
		portrait_atlas = AtlasTexture.new()
		portrait_atlas.atlas = load(PORTRAIT_SHEET)
		portrait_atlas.region = PORTRAIT_REGION
		portrait_rect.texture = portrait_atlas
		portrait_fallback.hide()

	name_label = Label.new()
	name_label.name = "Name"
	name_label.position = Vector2(150, 12)
	name_label.size = Vector2(600, 32)
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.add_theme_color_override("font_color", Color(0.35, 0.9, 1.0))
	panel.add_child(name_label)

	text_label = Label.new()
	text_label.name = "Text"
	text_label.position = Vector2(150, 48)
	text_label.size = Vector2(800, 90)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.add_theme_font_size_override("font_size", 18)
	text_label.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	panel.add_child(text_label)
	# O texto acompanha a largura do painel em qualquer resolução.
	text_label.anchor_right = 1.0
	text_label.offset_right = -20.0

	hint_label = Label.new()
	hint_label.name = "Hint"
	hint_label.anchor_left = 1.0
	hint_label.anchor_right = 1.0
	hint_label.anchor_top = 1.0
	hint_label.anchor_bottom = 1.0
	hint_label.offset_left = -240.0
	hint_label.offset_right = -16.0
	hint_label.offset_top = -30.0
	hint_label.offset_bottom = -6.0
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_label.add_theme_font_size_override("font_size", 13)
	hint_label.add_theme_color_override("font_color", Color(0.55, 0.62, 0.72))
	panel.add_child(hint_label)
