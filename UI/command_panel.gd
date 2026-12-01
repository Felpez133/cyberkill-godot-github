extends CanvasLayer
## PAINEL FIXO DE COMANDOS (UI/command_panel.tscn) — usado no tutorial.
##
## As teclas/botões são SPRITES 2D (Sprite2D) dentro de uma CanvasLayer: ficam fixos na tela e não
## andam com a câmera nem com o cenário. O painel é posicionado por código, a partir do tamanho da
## janela, no canto ESQUERDO e centralizado na vertical; ele mede o próprio conteúdo, então nunca
## fica cortado, e se refaz sozinho quando a janela muda de tamanho (qualquer resolução/proporção).
## Tamanhos: tudo é medido para uma tela de 648 px de altura e multiplicado por (altura da janela / 648),
## com limites (MIN_SCALE..MAX_SCALE), para as teclas ficarem legíveis sem ficarem gigantes.
##
## Mostra só os comandos que o tutorial já apresentou (set_commands / add_command), com as imagens de
## UI/keys/all do dispositivo em uso (teclado ou controle, via autoload InputHints). Troca sozinho se
## o jogador mudar de dispositivo.
## Comandos: "move", "jump", "dash", "attack", "interact".

const LABELS := {"move": "Andar", "jump": "Pular", "dash": "Dash", "attack": "Atacar", "interact": "Interagir"}

const BASE_HEIGHT := 648.0
const MIN_SCALE := 0.8
const MAX_SCALE := 1.6
const ICON_HEIGHT := 30.0   # altura das teclas (px, na tela de 648)
const FONT_SIZE := 16
const TITLE_FONT_SIZE := 13
const PAD := 10.0
const ROW_GAP := 8.0
const ICON_GAP := 4.0
const LABEL_GAP := 10.0
const BAR_WIDTH := 4.0
const MARGIN_LEFT := 12.0
const MARGIN_VERTICAL := 8.0

@export var panel_color: Color = Color(0.03, 0.05, 0.1, 0.78)
@export var accent_color: Color = Color(0.2, 0.9, 1.0, 1.0)
@export var text_color: Color = Color(0.94, 0.96, 1.0, 1.0)

var commands: Array[String] = []
var root: Node2D
var background: Polygon2D
var accent_bar: Polygon2D
var title_label: Label
var rows: Array = [] # cada item: {"icons": Array[Sprite2D], "label": Label}


func _ready() -> void:
	layer = 15
	root = Node2D.new()
	root.name = "Panel"
	add_child(root)
	get_viewport().size_changed.connect(_relayout)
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


func _rebuild() -> void:
	if root == null:
		return
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()
	rows.clear()
	root.visible = not commands.is_empty()
	background = Polygon2D.new()
	background.color = panel_color
	root.add_child(background)
	accent_bar = Polygon2D.new()
	accent_bar.color = accent_color
	root.add_child(accent_bar)
	title_label = _make_label("COMANDOS", accent_color)
	root.add_child(title_label)
	for command in commands:
		var icons: Array[Sprite2D] = []
		for texture in InputHints.icons(command):
			var icon := Sprite2D.new()
			icon.texture = texture
			icon.centered = false
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			root.add_child(icon)
			icons.append(icon)
		var text: String = LABELS.get(command, command.capitalize())
		if icons.is_empty():
			# Sem imagem para este botão: mostra o nome dele junto ao texto.
			text = "%s: %s" % [InputHints.command_name(command), text]
		var label := _make_label(text, text_color)
		root.add_child(label)
		rows.append({"icons": icons, "label": label})
	_relayout()


func _make_label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.03, 0.08, 1.0))
	label.add_theme_constant_override("outline_size", 4)
	return label


## Mede o conteúdo e posiciona tudo: canto esquerdo, centro vertical, sempre dentro da tela.
func _relayout() -> void:
	if root == null or background == null:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var s := clampf(viewport_size.y / BASE_HEIGHT, MIN_SCALE, MAX_SCALE)
	var pad := PAD * s

	title_label.add_theme_font_size_override("font_size", int(round(TITLE_FONT_SIZE * s)))
	title_label.size = title_label.get_minimum_size()
	title_label.position = Vector2(pad + BAR_WIDTH * s, pad)
	var content_width := title_label.size.x
	var y := pad + title_label.size.y + ROW_GAP * s

	var icon_height := ICON_HEIGHT * s
	for row in rows:
		var label: Label = row["label"]
		label.add_theme_font_size_override("font_size", int(round(FONT_SIZE * s)))
		label.size = label.get_minimum_size()
		var row_height := maxf(icon_height, label.size.y)
		var x := pad + BAR_WIDTH * s
		for icon in row["icons"]:
			var sprite := icon as Sprite2D
			var factor := icon_height / float(sprite.texture.get_height()) # mesma altura para todas as teclas
			sprite.scale = Vector2(factor, factor)
			sprite.position = Vector2(x, y + (row_height - icon_height) * 0.5)
			x += sprite.texture.get_width() * factor + ICON_GAP * s
		if not (row["icons"] as Array).is_empty():
			x += (LABEL_GAP - ICON_GAP) * s
		label.position = Vector2(x, y + (row_height - label.size.y) * 0.5)
		content_width = maxf(content_width, x - (pad + BAR_WIDTH * s) + label.size.x)
		y += row_height + ROW_GAP * s

	var panel_width := pad * 2.0 + BAR_WIDTH * s + content_width
	var panel_height := y - ROW_GAP * s + pad
	background.polygon = PackedVector2Array([Vector2(0, 0), Vector2(panel_width, 0), Vector2(panel_width, panel_height), Vector2(0, panel_height)])
	accent_bar.polygon = PackedVector2Array([Vector2(0, 0), Vector2(BAR_WIDTH * s, 0), Vector2(BAR_WIDTH * s, panel_height), Vector2(0, panel_height)])

	var top := clampf((viewport_size.y - panel_height) * 0.5, MARGIN_VERTICAL, maxf(MARGIN_VERTICAL, viewport_size.y - panel_height - MARGIN_VERTICAL))
	root.position = Vector2(MARGIN_LEFT * s, top)
