extends CanvasLayer
## Transição entre cenas (autoload "SceneTransition"): a tela escurece, a cena troca e a tela clareia.
##
## Uso:  SceneTransition.change_scene("res://Level01Entrance.tscn")
## Opcional: SceneTransition.change_scene(caminho, tempo_escurecendo, tempo_clareando)
## Funciona mesmo com o jogo pausado e ignora pedidos repetidos enquanto uma troca está em andamento.

const FADE_OUT_TIME := 0.45
const FADE_IN_TIME := 0.55

var fade: ColorRect
var busy := false


func _ready() -> void:
	layer = 100 # acima de tudo (a fala da Punk usa 60)
	process_mode = Node.PROCESS_MODE_ALWAYS
	fade = ColorRect.new()
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)


## Escurece, troca para a cena e clareia. Devolve false se a cena não existe ou se já há troca em andamento.
func change_scene(scene_path: String, out_time: float = FADE_OUT_TIME, in_time: float = FADE_IN_TIME) -> bool:
	if busy:
		return false
	if not ResourceLoader.exists(scene_path):
		push_error("SceneTransition: a cena de destino não existe: " + scene_path)
		return false
	busy = true
	fade.mouse_filter = Control.MOUSE_FILTER_STOP # bloqueia cliques durante a troca
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, out_time)
	await tween.finished
	var result := get_tree().change_scene_to_file(scene_path)
	if result != OK:
		push_error("SceneTransition: erro %d ao trocar para %s" % [result, scene_path])
		fade.color.a = 0.0
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		busy = false
		return false
	# Espera a cena nova entrar na árvore antes de clarear.
	await get_tree().process_frame
	await get_tree().process_frame
	var tween_in := create_tween()
	tween_in.tween_property(fade, "color:a", 0.0, in_time)
	await tween_in.finished
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	busy = false
	return true
