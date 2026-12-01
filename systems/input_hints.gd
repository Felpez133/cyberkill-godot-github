extends Node
## DETECÇÃO TECLADO/CONTROLE + TEXTOS E ÍCONES DE COMANDO (autoload "InputHints").
##
## - Guarda qual foi o ÚLTIMO dispositivo usado (teclado/mouse ou controle) e avisa pelo sinal
##   device_changed quando o jogador troca no meio do jogo.
## - Os comandos vêm do InputMap do projeto (nada de teclas escritas à mão): se você mudar a
##   tecla de uma ação em Projeto > Configurações > Mapa de Entrada, os textos e ícones acompanham.
## - Ícones: UI/keys/all (variante "_light", boa para fundo escuro).
##
## Comandos lógicos: move, jump, dash, attack, interact.
## Uso:
##   InputHints.format("Aperte {interact} para abrir")   -> "Aperte E para abrir" / "Aperte B para abrir"
##   InputHints.bind_prompt(label, "{interact}  —  ABRIR") -> Label que se atualiza ao trocar de dispositivo
##   InputHints.icons("dash")                              -> Array[Texture2D] do dispositivo atual

signal device_changed(is_gamepad: bool)

const ICON_DIR := "res://UI/keys/all/"
const ICON_SUFFIX := "_light.png"
const AXIS_THRESHOLD := 0.5

## Ações do InputMap que formam cada comando lógico.
const COMMAND_ACTIONS := {
	"move": ["move_left", "move_right"],
	"jump": ["move_up"],
	"dash": ["dash"],
	"attack": ["attack"],
	"interact": ["interact"],
}

const XBOX_BUTTONS := {0: "A", 1: "B", 2: "X", 3: "Y", 9: "LB", 10: "RB", 6: "MENU", 4: "VIEW"}
const PS_BUTTONS := {0: "CRUZ", 1: "BOLINHA", 2: "QUADRADO", 3: "TRIÂNGULO", 9: "L1", 10: "R1", 6: "OPTIONS", 4: "CREATE"}
const XBOX_ICONS := {0: "xbox_a_color", 1: "xbox_b_color", 2: "xbox_x_color", 3: "xbox_y_color", 9: "xbox_lb", 10: "xbox_rb"}
const PS_ICONS := {0: "ps5_cross_color", 1: "ps5_circle_color", 2: "ps5_square_color", 3: "ps5_triangle_color", 9: "ps5_l1", 10: "ps5_r1"}

const KEY_NAMES := {"Space": "ESPAÇO", "Shift": "SHIFT", "Enter": "ENTER", "Escape": "ESC", "Ctrl": "CTRL", "Alt": "ALT", "Tab": "TAB"}
const KEY_ICONS := {"Space": "space_text", "Shift": "shift", "Enter": "return", "Escape": "escape", "Ctrl": "control", "Alt": "alt", "Tab": "tab",
	"Left": "arrow_left", "Right": "arrow_right", "Up": "arrow_up", "Down": "arrow_down"}

var using_gamepad := false
## "xbox" ou "ps5" (detectado pelo nome do controle).
var gamepad_style := "xbox"

var _bound_prompts: Array = []
var _icon_cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	# Navegação por teclado/controle numa tela de botões sem nada selecionado: seleciona o primeiro.
	if event.is_pressed() and (event.is_action("ui_up") or event.is_action("ui_down") \
			or event.is_action("ui_left") or event.is_action("ui_right") or event.is_action("ui_accept")):
		_ensure_focus.call_deferred()
	var gamepad_now := using_gamepad
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return
		gamepad_now = false
	elif event is InputEventMouseButton:
		if not event.pressed:
			return
		gamepad_now = false
	elif event is InputEventJoypadButton:
		if not event.pressed:
			return
		gamepad_now = true
		_update_style(event.device)
	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) < AXIS_THRESHOLD:
			return # ignora o "drift" do analógico
		gamepad_now = true
		_update_style(event.device)
	else:
		return
	if gamepad_now != using_gamepad:
		using_gamepad = gamepad_now
		_refresh_prompts()
		device_changed.emit(using_gamepad)


## Se há botões visíveis e nenhum está selecionado, seleciona o primeiro (o indicador de seleção
## vem do tema UI/ui_theme.tres). Não faz nada durante o jogo normal (sem botões na tela).
func _ensure_focus() -> void:
	if get_viewport().gui_get_focus_owner() != null:
		return
	var target := _find_focusable(get_tree().root)
	if target != null:
		target.grab_focus()


func _find_focusable(node: Node) -> Control:
	if node is Control:
		var control := node as Control
		if control.is_visible_in_tree() and control.focus_mode == Control.FOCUS_ALL \
				and (control is BaseButton or control is Range):
			if not (control is BaseButton and (control as BaseButton).disabled):
				return control
	for child in node.get_children():
		var found := _find_focusable(child)
		if found != null:
			return found
	return null


func _update_style(device_id: int) -> void:
	var joy_name := Input.get_joy_name(device_id).to_lower()
	var is_ps := joy_name.contains("playstation") or joy_name.contains("ps5") or joy_name.contains("ps4") \
		or joy_name.contains("dualsense") or joy_name.contains("dualshock") or joy_name.contains("sony")
	gamepad_style = "ps5" if is_ps else "xbox"


# ------------------------------------------------------------------ textos
## Nome do comando no dispositivo atual (ex.: "E", "ESPAÇO", "A e D", "ANALÓGICO ESQUERDO", "RT").
func command_name(command: String) -> String:
	var names: Array[String] = []
	for action in COMMAND_ACTIONS.get(command, []):
		var event := _first_event(action)
		if event != null:
			var event_name := _event_name(event)
			if not names.has(event_name):
				names.append(event_name)
	if names.is_empty():
		return command.to_upper()
	return " e ".join(names)


## Troca {move} {jump} {dash} {attack} {interact} e {advance} pelo nome no dispositivo atual.
func format(text: String) -> String:
	for command in COMMAND_ACTIONS:
		text = text.replace("{%s}" % command, command_name(command))
	return text.replace("{advance}", advance_hint())


## Texto do aviso "como avançar" dos diálogos.
func advance_hint() -> String:
	if using_gamepad:
		return "%s / %s" % [_button_name(0), _button_name(1)]
	return "E / ENTER / CLIQUE"


## Define o texto de um Label de prompt e o mantém atualizado quando o jogador troca de dispositivo.
func bind_prompt(label: Label, raw_text: String) -> void:
	if label == null:
		return
	label.text = format(raw_text)
	for entry in _bound_prompts:
		if entry["label"] == label:
			entry["raw"] = raw_text
			return
	_bound_prompts.append({"label": label, "raw": raw_text})


func _refresh_prompts() -> void:
	for i in range(_bound_prompts.size() - 1, -1, -1):
		var entry: Dictionary = _bound_prompts[i]
		if not is_instance_valid(entry["label"]):
			_bound_prompts.remove_at(i)
		else:
			(entry["label"] as Label).text = format(entry["raw"])


# ------------------------------------------------------------------ ícones
## Ícones do comando no dispositivo atual (UI/keys/all). Lista vazia se não houver imagem.
func icons(command: String) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	if using_gamepad and command == "move":
		_push_icon(result, "leftstick")
		return result
	for action in COMMAND_ACTIONS.get(command, []):
		var event := _first_event(action)
		if event != null:
			_push_icon(result, _event_icon_name(event))
	return result


func _push_icon(list: Array[Texture2D], icon_name: String) -> void:
	if icon_name == "":
		return
	if not _icon_cache.has(icon_name):
		var path := ICON_DIR + icon_name + ICON_SUFFIX
		_icon_cache[icon_name] = load(path) if ResourceLoader.exists(path) else null
	var texture := _icon_cache[icon_name] as Texture2D
	if texture != null:
		list.append(texture)


# ------------------------------------------------------------------ InputMap
func _first_event(action: StringName) -> InputEvent:
	if not InputMap.has_action(action):
		return null
	for event in InputMap.action_get_events(action):
		if using_gamepad:
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				return event
		elif event is InputEventKey or event is InputEventMouseButton:
			return event
	return null


func _event_name(event: InputEvent) -> String:
	if event is InputEventKey:
		var key_name := _key_string(event)
		return KEY_NAMES.get(key_name, key_name.to_upper())
	if event is InputEventMouseButton:
		return "BOTÃO ESQUERDO DO MOUSE" if event.button_index == MOUSE_BUTTON_LEFT else "BOTÃO DIREITO DO MOUSE"
	if event is InputEventJoypadButton:
		return _button_name(event.button_index)
	if event is InputEventJoypadMotion:
		match event.axis:
			0, 1: return "ANALÓGICO ESQUERDO"
			2, 3: return "ANALÓGICO DIREITO"
			4: return "LT" if gamepad_style == "xbox" else "L2"
			5: return "RT" if gamepad_style == "xbox" else "R2"
	return "?"


func _event_icon_name(event: InputEvent) -> String:
	if event is InputEventKey:
		var key_name := _key_string(event)
		return KEY_ICONS.get(key_name, key_name.to_lower())
	if event is InputEventMouseButton:
		return "left_mouse_button" if event.button_index == MOUSE_BUTTON_LEFT else "right_mouse_button"
	if event is InputEventJoypadButton:
		var table: Dictionary = XBOX_ICONS if gamepad_style == "xbox" else PS_ICONS
		return table.get(event.button_index, "")
	if event is InputEventJoypadMotion:
		match event.axis:
			0, 1: return "leftstick"
			2, 3: return "rightstick"
			4: return "xbox_lt" if gamepad_style == "xbox" else "ps5_l2"
			5: return "xbox_rt" if gamepad_style == "xbox" else "ps5_r2"
	return ""


func _key_string(event: InputEventKey) -> String:
	var code: int = event.physical_keycode
	if code != 0:
		return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(code))
	return OS.get_keycode_string(event.keycode)


func _button_name(button_index: int) -> String:
	var table: Dictionary = XBOX_BUTTONS if gamepad_style == "xbox" else PS_BUTTONS
	return table.get(button_index, "BOTÃO %d" % button_index)
