extends Node2D
## FUNDO DO SUBMUNDO (systems/underground_background.gd).
##
## Parede de tijolos velha e apagada (marrom/cinza dessaturado, tijolos manchados e buracos escuros)
## para dar contraste com a cidade colorida lá em cima. A textura é gerada por código — nenhum
## arquivo novo; para usar uma imagem sua, ponha uma textura em "Texture Override" (ela se repete).
##
## ONDE APARECE: só dentro de "Region" (retângulo em coordenadas do MUNDO). O topo da região tem uma
## faixa de transição ("Fade Height") que aparece aos poucos, sem corte seco. Acima da região não
## existe nada: continuam o céu e a cidade da fase. Depois dos tiles, o fundo só aparece nos vazios
## (cavernas), porque fica ATRÁS do mapa e do jogador.
##
## CAMADAS: o nó deve ficar na árvore DEPOIS do céu/parallax/cenário decorativo e ANTES do mapa
## (nó "map" / TileMapLayer) e do jogador. Como é do mundo (não da tela), ele se move junto com a
## câmera, como o cenário.

@export var region := Rect2(-6000.0, 820.0, 12000.0, 4400.0)
@export var fade_height := 180.0
@export_range(0.0, 1.0) var strength := 1.0
@export var texture_override: Texture2D

const BRICK_W := 32
const BRICK_H := 14
const MORTAR := 2
const COLS := 3
const ROWS := 6
const FADE_STRIPS := 12

var _texture: Texture2D


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_texture = texture_override if texture_override != null else _make_brick_texture()
	queue_redraw()


func _draw() -> void:
	if _texture == null:
		return
	# Bloco principal: ladrilho nativo (tile = true), o jeito mais seguro de repetir a textura.
	var body := Rect2(region.position.x, region.position.y + fade_height, region.size.x, region.size.y - fade_height)
	draw_texture_rect(_texture, body, true, Color(1.0, 1.0, 1.0, strength))
	# Faixa de transição no topo: tiras com opacidade crescente, com o desenho da textura alinhado
	# ao do bloco principal (o recorte é medido a partir do canto do bloco).
	for i in FADE_STRIPS:
		var strip := Rect2(region.position.x, region.position.y + fade_height * i / FADE_STRIPS, region.size.x, fade_height / FADE_STRIPS + 1.0)
		var source := Rect2(strip.position - body.position, strip.size)
		draw_texture_rect_region(_texture, strip, source, Color(1.0, 1.0, 1.0, strength * float(i + 1) / FADE_STRIPS), false, false)


## Tijolos 32x14 em 6 fiadas, com argamassa escura, variação de tom, manchas e buracos.
func _make_brick_texture() -> Texture2D:
	var width := BRICK_W * COLS
	var height := BRICK_H * ROWS
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.06, 0.055, 0.06))
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261128
	for row in ROWS:
		var shift := BRICK_W / 2 if row % 2 == 1 else 0
		for col in COLS + 1:
			var left := col * BRICK_W - shift
			var base := Color(0.27, 0.235, 0.215)
			var roll := rng.randf()
			if roll < 0.08:
				base = Color(0.12, 0.11, 0.115) # tijolo faltando / buraco escuro
			elif roll < 0.22:
				base = Color(0.22, 0.235, 0.215) # mancha esverdeada de umidade
			base = base.lightened(rng.randf_range(-0.12, 0.10))
			for y in range(MORTAR, BRICK_H):
				for x in range(MORTAR, BRICK_W):
					var shade := rng.randf_range(-0.018, 0.018)
					if y == MORTAR:
						shade += 0.035 # borda de cima mais clara
					elif y == BRICK_H - 1:
						shade -= 0.04 # borda de baixo mais escura
					var c := Color(base.r + shade, base.g + shade, base.b + shade, 1.0)
					image.set_pixel(posmod(left + x, width), row * BRICK_H + y, c)
	return ImageTexture.create_from_image(image)
