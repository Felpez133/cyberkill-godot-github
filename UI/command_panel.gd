extends CanvasLayer
## PAINEL FIXO DE COMANDOS (UI/command_panel.tscn) — usado no tutorial.
##
## Fica no canto ESQUERDO da tela, perto do centro vertical, pequeno e translúcido.
## Mostra só os comandos que o tutorial já apresentou (set_commands / add_command) e usa
## as imagens de UI/keys/all do dispositivo que o jogador está usando (teclado ou controle,
## via autoload InputHints). Troca sozinho se o jogador mudar de dispositivo.
##
## Comandos: "move", "jump", "dash", "attack", "interact" (os nomes vêm do InputHints).

const LABELS := {"move": "Andar", "jump": "Pular", "dash": "Dash", "attack": "Atacar", "interact": "Interagir"}
const ICON_HEIGHT := 28.0

@export var margin_left: int = 10

var commands: Array[String] = []
var panel: PanelContainer
var box: VBoxContainer


func _ready() -> void:
	layer = 15
	_build()
	InputHints.device_changed.connect(_on_device_changed)
	_rebuild()


func set_commands(list: Array) -> void:
	commands.clear()
	for command in list:
		commands.append(str(command))
	_rebuild()


func add_command(command: String) -> void:
	if commands.has(command):
		return
	commands.append(command)
	_rebuild()


func _on_device_changed(_is_gamepad: bool) -> void:
	_rebuild()


func _build() -> void:
	panel = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.05, 0.1, 0.72)
	style.border_color = Color(0.2, 0.9, 1.0, 1.0)
	style.border_width_left = 3
	style.set_corner_radius_all(6)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	box = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)


func _rebuild() -> void:
	if box == null:
		return
	for child in box.get_children():
		child.queue_free()
	var title := Label.new()
	title.text = "COMANDOS"
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", Color(0.2, 0.9, 1.0))
	box.add_child(title)
	for command in commands:
		box.add_child(_make_row(command))
	panel.visible = not commands.is_empty()
	_reposition.call_deferred()


func _make_row(command: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	var textures := InputHints.icons(command)
	for texture in textures:
		var icon := TextureRect.new()
		icon.texture = texture
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_FIT_HEIGHT_PROPORTIONAL
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		icon.custom_minimum_size = Vector2(0.0, ICON_HEIGHT)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
	var label := Label.new()
	# Sem imagem para o botão: mostra o nome dele junto ao texto.
	label.text = LABELS.get(command, command.capitalize()) if not textures.is_empty() \
		else "%s: %s" % [InputHints.command_name(command), LABELS.get(command, command.capitalize())]
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	return row


## Mantém o painel colado à esquerda e centralizado na vertical depois que o tamanho muda.
func _reposition() -> void:
	panel.reset_size()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, margin_left)
