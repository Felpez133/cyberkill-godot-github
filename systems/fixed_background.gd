extends CanvasLayer
## FUNDO FIXO COM SPRITE 2D (systems/fixed_background.gd).
##
## Um Sprite2D dentro de uma CanvasLayer: o fundo fica FIXO na tela e não anda com a câmera nem com o
## cenário. O sprite cobre a janela inteira mantendo a proporção da imagem (sem esticar; o excesso é
## cortado) e é recalculado sempre que a janela muda de tamanho, então vale para qualquer resolução.
## Usado no tutorial. Para trocar a imagem, mude "Texture"; para clarear/escurecer, "Tint".
## A camada (Layer) deve ser menor que 0 para ficar atrás de todo o cenário.

@export var texture: Texture2D
@export var tint: Color = Color.WHITE

var sprite: Sprite2D


func _ready() -> void:
	if texture == null:
		push_warning("FixedBackground: sem textura.")
		return
	sprite = Sprite2D.new()
	sprite.name = "Fundo"
	sprite.texture = texture
	sprite.modulate = tint
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	get_viewport().size_changed.connect(_fit)
	_fit()


## Centraliza e escala (uma escala só nos dois eixos) para cobrir a janela.
func _fit() -> void:
	if sprite == null:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var factor := maxf(viewport_size.x / float(texture.get_width()), viewport_size.y / float(texture.get_height()))
	sprite.scale = Vector2(factor, factor)
	sprite.position = viewport_size * 0.5
