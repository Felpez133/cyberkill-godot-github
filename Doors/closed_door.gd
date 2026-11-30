@tool
extends StaticBody2D
## PORTA FECHADA com botão (Doors/closed_door.tscn) — usada no nível FÁCIL (level-1-cut.tscn).
## Fica trancada (colisão ligada) até um botão (button.tscn) mandá-la abrir:
##   Vanish Targets = esta porta   (o botão chama open_door() quando a câmera já está olhando para ela)
##   Camera Focus   = esta porta   (a câmera viaja até ela e volta — a mesma animação do Level 1)
## Mude o "Size" no Inspector para encaixar a porta exatamente na passagem.
##
## COMO ELA ABRE: a folha RECOLHE na direção de "Open Direction" sem sair do espaço que ocupa
## (a porta encolhe até a borda daquele lado), então nunca atravessa o cenário. Por padrão abre
## para BAIXO — o lado contrário ao da porta de mão única da fase 1 (Doors/one_way_door.gd),
## que desliza para CIMA. Troque "Open Direction" para UP, LEFT ou RIGHT se preferir.

signal opened

enum OpenDirection { UP, DOWN, LEFT, RIGHT }

@export var size: Vector2 = Vector2(32, 128):
	set(value):
		size = value
		_apply_size()
@export var door_color: Color = Color(0.32, 0.42, 0.62, 1.0)
@export var open_direction: OpenDirection = OpenDirection.DOWN

var is_open := false


func _ready() -> void:
	_apply_size()


func _apply_size() -> void:
	if not is_inside_tree():
		return
	var shape_node := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node != null:
		var rect := RectangleShape2D.new()
		rect.size = size
		shape_node.shape = rect
	var half := size * 0.5
	var visual := get_node_or_null("Leaf/Visual") as Polygon2D
	if visual != null:
		visual.polygon = PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)])
		visual.color = door_color
	var stripe := get_node_or_null("Leaf/Stripe") as Polygon2D
	if stripe != null:
		stripe.polygon = PackedVector2Array([Vector2(-4, -half.y + 6), Vector2(4, -half.y + 6), Vector2(4, half.y - 6), Vector2(-4, half.y - 6)])


## Chamado pelo botão (interactive_button.gd). A colisão só some no fim, junto com a animação.
func open_door(duration: float = 1.0) -> void:
	if is_open:
		return
	is_open = true
	var leaf := get_node_or_null("Leaf") as Node2D
	if leaf == null:
		_finish_open()
		return
	var half := size * 0.5
	# A borda "fixa" é a do lado para onde a porta abre; a folha encolhe em direção a ela.
	var anchor := Vector2.ZERO
	var axis := Vector2.ONE
	match open_direction:
		OpenDirection.UP:
			anchor = Vector2(0.0, -half.y)
			axis = Vector2(1.0, 0.0)
		OpenDirection.DOWN:
			anchor = Vector2(0.0, half.y)
			axis = Vector2(1.0, 0.0)
		OpenDirection.LEFT:
			anchor = Vector2(-half.x, 0.0)
			axis = Vector2(0.0, 1.0)
		OpenDirection.RIGHT:
			anchor = Vector2(half.x, 0.0)
			axis = Vector2(0.0, 1.0)
	var tween := create_tween()
	tween.tween_method(_set_leaf_progress.bind(leaf, anchor, axis), 0.0, 1.0, maxf(duration, 0.05)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(_finish_open)


## progress 0 = fechada, 1 = aberta. Mantém a borda "anchor" no lugar enquanto a folha encolhe.
func _set_leaf_progress(progress: float, leaf: Node2D, anchor: Vector2, axis: Vector2) -> void:
	var remaining := 1.0 - progress
	# axis marca o eixo que NÃO encolhe (1 = mantém a escala).
	leaf.scale = Vector2(axis.x if axis.x > 0.0 else remaining, axis.y if axis.y > 0.0 else remaining)
	# Compensa a posição para a borda do lado de abertura ficar parada.
	leaf.position = anchor * progress


func _finish_open() -> void:
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	var shape_node := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node != null:
		shape_node.set_deferred("disabled", true)
	hide()
	opened.emit()
