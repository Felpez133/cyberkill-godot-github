
extends Camera2D
## Câmera do jogador (filha do personagem).
##
## PULO: enquanto o jogador está no ar, a câmera NÃO acompanha o pulo na vertical: ela fica na altura
## de onde ele saiu. Ela só volta a seguir quando:
##  - o jogador cai por mais de "tempo_para_seguir_queda" segundos (padrão 1 s); ou
##  - o jogador se afasta demais da altura travada (folgas abaixo), por exemplo subindo com wall jump
##    ou caindo de uma plataforma alta: nesse caso a câmera acompanha só o suficiente para ele não sair da tela.
## Ao pousar, a câmera volta suavemente ao centro. Para o comportamento antigo, desligue "segurar_no_pulo".
##
## O olhar para baixo depois de cair por muito tempo (tempo_para_ativar) continua como antes.
## A arena do boss congela este script com set_process(false) e muda o offset por conta própria.

@export var tempo_para_ativar: float = 4.0
@export var altura_extra: float = 250.0
@export var velocidade_normal: float = 5.0
@export var velocidade_queda: float = 8.0

@export_group("Pulo")
@export var segurar_no_pulo: bool = true
## Segundos caindo no ar até a câmera voltar a seguir o jogador na vertical.
@export var tempo_para_seguir_queda: float = 1.0
## Quanto o jogador pode subir acima da altura travada antes da câmera ir junto
## (fração da meia altura da tela: 0 = nada, 1 = até a borda de cima).
@export_range(0.0, 1.0) var folga_para_cima: float = 0.55
## Idem para baixo, ao cair.
@export_range(0.0, 1.0) var folga_para_baixo: float = 0.45
## Velocidade com que o offset acompanha a altura travada (maior = mais firme).
@export var velocidade_travar: float = 25.0

var tempo_caindo: float = 0.0
var offset_original: Vector2
## Altura (Y global) do jogador no último frame em que ele pisava no chão = onde a câmera "ficou".
var altura_referencia: float = 0.0


func _ready() -> void:
	offset_original = offset


func _process(delta: float) -> void:
	var personagem = get_parent()

	if not personagem is CharacterBody2D:
		return

	var no_chao: bool = personagem.is_on_floor()

	if not no_chao and personagem.velocity.y > 0:
		tempo_caindo += delta
	else:
		tempo_caindo = 0.0

	if no_chao:
		altura_referencia = personagem.global_position.y

	var alvo := offset_original
	var velocidade := velocidade_normal

	if tempo_caindo >= tempo_para_ativar:
		alvo.y += altura_extra
		velocidade = velocidade_queda

	var segurando := segurar_no_pulo and not no_chao and tempo_caindo < tempo_para_seguir_queda
	if segurando:
		var meia_altura := get_viewport_rect().size.y / zoom.y * 0.5
		var cima := meia_altura * folga_para_cima
		var baixo := meia_altura * folga_para_baixo
		var desvio: float = personagem.global_position.y - altura_referencia
		# Passou da folga: arrasta a referência junto, para o jogador não sair da tela.
		if desvio < -cima:
			altura_referencia = personagem.global_position.y + cima
		elif desvio > baixo:
			altura_referencia = personagem.global_position.y - baixo
		desvio = personagem.global_position.y - altura_referencia
		# Cancela o movimento vertical do jogador: o centro da tela fica parado.
		alvo.y = offset_original.y - desvio
		velocidade = velocidade_travar

	offset = offset.lerp(
		alvo,
		clamp(velocidade * delta, 0.0, 1.0)
	)
