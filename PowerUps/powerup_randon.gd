extends "res://PowerUps/powerup_pickup.gd"
## Power-up ALEATÓRIO (cena: PowerUps/powerup_randon.tscn).
## Sorteia uma habilidade e avisa qual foi. Cada habilidade tem o seu ponto fraco/forte.
## Para mudar números ou criar habilidades novas, edite a lista ABILITIES abaixo.
## Chaves aceitas: name, desc, speed (multiplicador), jump (multiplicador), damage (multiplicador),
## one_hit_kill (true/false), weight (peso no sorteio; padrão 1).
## CHANCES: o TIRO HITKILL tem peso 10 e as outras 3 habilidades têm peso 30 cada (total 100): hitkill = 10%.

const ABILITIES: Array[Dictionary] = [
	{
		"id": "hitkill",
		"name": "TIRO HITKILL",
		"desc": "Cada tiro seu mata qualquer inimigo na hora.",
		"one_hit_kill": true,
		"weight": 10,
	},
	{
		"id": "fast",
		"weight": 30,
		"name": "VELOCIDADE +",
		"desc": "Você corre muito mais rápido, mas seus tiros causam metade do dano.",
		"speed": 1.6,
		"damage": 0.5,
	},
	{
		"id": "strong",
		"weight": 30,
		"name": "DANO +",
		"desc": "Seus tiros causam o dobro de dano, mas você anda mais devagar.",
		"damage": 2.0,
		"speed": 0.65,
	},
	{
		"id": "superjump",
		"weight": 30,
		"name": "SUPER PULO",
		"desc": "Você pula muito mais alto.",
		"jump": 1.7,
	},
]


## Sorteio com pesos (campo "weight" de cada habilidade).
func _pick_ability() -> Dictionary:
	var total := 0.0
	for ability in ABILITIES:
		total += float(ability.get("weight", 1))
	var roll := randf() * total
	for ability in ABILITIES:
		roll -= float(ability.get("weight", 1))
		if roll < 0.0:
			return ability
	return ABILITIES[ABILITIES.size() - 1]


func _run() -> void:
	var dialog := _new_dialog()
	var lines := ""
	for ability in ABILITIES:
		lines += "•  %s — %s\n" % [ability["name"], ability["desc"]]
	dialog.open(
		"POWER-UP  //  ALEATÓRIO",
		"AVISO: este power-up sorteia UMA habilidade que dura a partida inteira. Algumas têm ponto fraco:\n\n%s\nVocê pode recusar e deixar o power-up onde está." % lines,
		"SORTEAR",
		"RECUSAR"
	)
	var accepted: bool = await dialog.answered
	if not accepted:
		dialog.close()
		return

	# Roleta: passa pelos nomes e para na habilidade sorteada.
	var chosen: Dictionary = _pick_ability()
	dialog.open("SORTEANDO...", "", "", "")
	var steps := 16
	for i in range(steps):
		dialog.set_body(">>  " + String(ABILITIES[i % ABILITIES.size()]["name"]))
		await get_tree().create_timer(0.07 + 0.012 * i, true).timeout
	dialog.open(
		"VOCÊ GANHOU: " + String(chosen["name"]),
		"%s\n\nO efeito dura a partida inteira e começa quando você fechar este aviso." % chosen["desc"],
		"ENTENDI"
	)
	await dialog.answered
	dialog.close()
	var effect := chosen.duplicate()
	effect["duration"] = 0.0  # 0 = permanente (só a VIDA INFINITA tem timer)
	_give(effect)
