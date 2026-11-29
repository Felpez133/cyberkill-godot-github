
extends Node2D

# Falas da Punk ao chegar na cidade.
const CITY_INTRO: Array = [
	"Ei, Biker... você chegou. Bem-vindo à cidade. Sou eu de novo, a Punk, e vou continuar te acompanhando daqui em diante.",
	"Os portais antigos da rua estão desligados. O caminho agora é pela porta do prédio, logo à frente.",
	"Chegue perto dela e aperte {interact}. Lá dentro ficam os acessos às fases. Algumas coisas por aí só respondem ao comando {interact}: caixas, pendrives, botões...",
	"Pronto para começar? Então vamos nessa.",
]

# Falas da Punk ao VOLTAR de uma fase (botão que leva de volta à cidade). Edite à vontade.
const CITY_RETURN: Array = [
	"Você voltou, Biker. O núcleo da IA foi desligado e a cidade respira mais aliviada.",
	"Isso foi só o começo. A IA não vai ficar parada, e ainda existem outros núcleos por aí.",
	"Descanse um pouco. Quando estiver pronto, a porta do prédio continua à sua espera.",
]


func _ready() -> void:
	_play_narrator_intro()


func _play_narrator_intro() -> void:
	await get_tree().create_timer(0.8).timeout

	if not is_inside_tree():
		return
	if PlayerData.returned_from_level:
		PlayerData.returned_from_level = false
		Narrator.say(CITY_RETURN)
	elif Narrator.say(CITY_INTRO, "city_intro"):
		await Narrator.dialogue_finished # a missão só aparece depois da Punk explicar
	_show_mission()


## Missão "Entre na porta e encontre o portal das fases." (UI/mission_hud.tscn, nó MissionHUD).
## Some sozinha quando concluída (Hide When Done); não aparece de novo depois disso.
func _show_mission() -> void:
	var hud := get_node_or_null("MissionHUD") as CanvasLayer
	if hud != null and not PlayerData.missions_done.get("entrar_porta", false):
		hud.show()
