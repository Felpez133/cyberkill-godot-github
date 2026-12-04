class_name CreditsConfig
extends RefCounted
## CONFIGURAÇÃO CENTRAL DOS CRÉDITOS E DA TELA DE AGRADECIMENTO.
## É AQUI que você troca nomes, textos, cores e tempos. Nenhum outro script tem nomes escritos.
## (A sequência em si está em Credits/ending_sequence.gd.)
##
## Todos os nomes abaixo são PROVISÓRIOS (entre colchetes). Troque pelos nomes reais.

## Cada bloco aparece sozinho na tela, na ordem da lista.
##   "role"  = a função (linha pequena, colorida)
##   "names" = quem fez (um nome por linha). Pode ter 1 ou vários.
## Para adicionar alguém: coloque mais um texto em "names". Para criar uma função nova:
## copie uma linha inteira { ... } e mude o "role" e os "names".
const ENTRIES: Array[Dictionary] = [
	{"role": "Desenvolvido por", "grupo cyberkill": ["cyberkill"]},
	{"role": "Programação", "Felipe": ["[NOME]"]},
	{"role": "Arte", "João": ["[NOME]"]},
	{"role": "Roteiro", "Leonardo e Giovane": ["[NOME]"]},
	{"role": "Musica", "Davi": ["[NOME]"]},
	{"role": "Agradecimentos especiais", "Miguel Beltran": ["[NOME]", "[NOME]"]},
]

## Tela final de agradecimento.
const THANKS_TITLE := "OBRIGADO POR JOGAR!"
const THANKS_SUBTITLE := "Esperamos que você tenha aproveitado essa jornada."
const MENU_BUTTON_TEXT := "VOLTAR AO MENU"

## Tempos (segundos).
const PAUSE_BEFORE_CREDITS := 0.8   # depois que o personagem para e fica virado para a direita
const ENTRY_FADE_IN := 0.8
const ENTRY_HOLD := 2.6
const ENTRY_FADE_OUT := 0.8
const ENTRY_GAP := 0.3
const DIM_TIME := 2.0               # escurecimento suave entre os créditos e o agradecimento
const THANKS_TITLE_TIME := 1.2
const THANKS_SUBTITLE_DELAY := 1.0
const MENU_BUTTON_DELAY := 2.5

## Cores e tamanhos.
const ROLE_COLOR := Color(0.35, 0.9, 1.0)
const NAME_COLOR := Color(0.95, 0.97, 1.0)
const THANKS_COLOR := Color(1.0, 1.0, 1.0)
const THANKS_SUB_COLOR := Color(0.78, 0.9, 1.0)
const DIM_COLOR := Color(0.01, 0.015, 0.05)
const DIM_ALPHA := 0.78
const ROLE_FONT_SIZE := 22
const NAME_FONT_SIZE := 34
const THANKS_FONT_SIZE := 64
const THANKS_SUB_FONT_SIZE := 26

## Onde os créditos aparecem: parte da largura da tela (0 a 1). O personagem fica no centro virado
## para a direita, então os textos ficam à direita, de frente para ele, sem cobri-lo.
const CREDITS_LEFT := 0.58
const CREDITS_RIGHT := 0.95
const CREDITS_TOP := 0.18
const CREDITS_BOTTOM := 0.70
