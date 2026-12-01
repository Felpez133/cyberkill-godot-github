extends "res://Narrator/narrator_trigger.gd"
## AVISO DA PASSAGEM SECRETA (Narrator/passage_warning_trigger.tscn).
## Area2D na região da passagem secreta. Se o jogador entra aqui SEM ter apertado o botão que libera a
## passagem, começa sozinho uma conversa entre a Punk e o Biker avisando que é preciso ativá-la.
##  - O estado vem do botão (campo "Button" = o botão da passagem; usa interactive_button.gd > used):
##    se ele já foi apertado, a conversa não aparece e nada é bloqueado.
##  - Só dispara UMA vez por entrada: enquanto o jogador continua dentro da área não repete; se sair e
##    voltar (ainda sem ter ativado a passagem) a conversa pode aparecer de novo.
## Os textos são editáveis aqui no Inspector (use {interact} etc. para nomes de teclas/botões).

## O botão que libera a passagem (ex.: ../BotaoPassagemSecreta).
@export var button: NodePath
@export_multiline var punk_line: String = "Ei, Biker! Você precisa ativar a passagem secreta antes de continuar!"
@export_multiline var biker_line: String = "Entendido. Vou procurar o mecanismo para liberar a passagem."

var _inside := false


func _ready() -> void:
	super()
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player") or _inside:
		return
	_inside = true
	if _passage_is_open():
		return
	# Sem id: pode aparecer de novo se o jogador sair e voltar sem ter ativado a passagem.
	Narrator.say([
		{"text": punk_line, "speaker": "Punk"},
		{"text": biker_line, "speaker": "Biker"},
	], "", true)


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_inside = false


## A passagem está liberada quando o botão já foi usado. Sem botão configurado, não mostra nada.
func _passage_is_open() -> bool:
	var passage_button := get_node_or_null(button)
	if passage_button == null:
		push_warning("PassageWarning: o campo 'Button' não aponta para o botão da passagem secreta.")
		return true
	return bool(passage_button.get("used"))
