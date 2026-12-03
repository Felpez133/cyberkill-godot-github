extends Node2D
## NPC parado: toca a animação "idle" em loop, não se move e não ataca.
## Para trocar a aparência: selecione o nó AnimatedSprite2D, abra o painel SpriteFrames
## (Inspector > Sprite Frames) e troque as imagens da animação "idle".
##
## BALÃO DE FALA: cada NPC tem um nó filho "SpeechBubble" (NPCs/speech_bubble.tscn).
##  - O balão SÓ APARECE quando o jogador chega perto (Show Distance) e some quando ele se afasta.
##  - "Bubble Lines": as falas do NPC. Cada vez que o jogador se aproxima mostra a próxima da lista;
##    se ele ficar parado perto, a fala troca sozinha a cada "Line Time" segundos.
##  - Se "Bubble Lines" estiver vazia, usa "Bubble Text".
##  - "Bubble Visible": marque para o balão ficar sempre aparecendo (ignora a distância).
##  - Por código: npc.say("Olá!"), npc.say("Olá!", 3.0) (some depois de 3 s) e npc.hide_bubble().

## Marque para o NPC olhar para a esquerda.
@export var face_left: bool = false
@export var idle_animation: StringName = &"idle"
@export_group("Balão de fala")
@export_multiline var bubble_text: String = "..."
## As falas do NPC (uma por linha da lista). Mantenha cada uma curta, para caber no balão.
@export var bubble_lines: PackedStringArray = PackedStringArray()
## Marque para o balão ficar SEMPRE visível (por padrão ele só aparece com o jogador perto).
@export var bubble_visible: bool = false
## Distância (px) em que o balão aparece.
@export var show_distance: float = 140.0
## Segundos até a fala trocar sozinha, se o jogador continuar perto.
@export var line_time: float = 5.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var bubble: Node2D = get_node_or_null("SpeechBubble") as Node2D

var _near := false
var _line_index := -1
var _line_clock := 0.0
var _manual := false


func _ready() -> void:
	sprite.flip_h = face_left
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(idle_animation):
		sprite.play(idle_animation)
	if bubble != null:
		bubble.set("text", bubble_text)
		bubble.visible = bubble_visible
	set_process(bubble != null and not bubble_visible)


## O balão aparece só com o jogador perto (com uma folga de 20 px na saída para não ficar piscando).
func _process(delta: float) -> void:
	if _manual:
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var reach := show_distance + (20.0 if _near else 0.0)
	var now_near := player != null and global_position.distance_to(player.global_position) <= reach
	if now_near and not _near:
		_near = true
		_next_line()
		bubble.show()
	elif not now_near and _near:
		_near = false
		bubble.hide()
	elif _near and bubble_lines.size() > 1:
		_line_clock += delta
		if _line_clock >= line_time:
			_next_line()


func _next_line() -> void:
	_line_clock = 0.0
	if bubble_lines.is_empty():
		bubble.set("text", bubble_text)
		return
	_line_index = (_line_index + 1) % bubble_lines.size()
	bubble.set("text", bubble_lines[_line_index])


func say(text: String, duration: float = 0.0) -> void:
	if bubble != null:
		_manual = true
		bubble.call("say", text, duration)
		if duration > 0.0:
			await get_tree().create_timer(duration).timeout
			_manual = false


func hide_bubble() -> void:
	if bubble != null:
		_manual = false
		_near = false
		bubble.call("hide_bubble")
