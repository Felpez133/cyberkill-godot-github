extends Label
## Label cujo texto usa {interact} {jump} {move} {dash} {attack}: mostra o nome da tecla/botão do
## dispositivo em uso e se atualiza sozinho quando o jogador troca de teclado para controle.
## Basta colocar este script num Label e escrever o texto com as chaves, ex.: PRESSIONE {interact} PARA ENTRAR.


func _ready() -> void:
	InputHints.bind_prompt(self, text)
