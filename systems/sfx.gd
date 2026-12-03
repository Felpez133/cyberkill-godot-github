class_name Sfx
extends RefCounted
## Efeitos sonoros curtos (sem autoload): Sfx.play("impact"), Sfx.play("death")...
## Cada chamada cria um AudioStreamPlayer temporário na raiz da árvore (toca até o fim e some).
## Para trocar um som ou o volume, mude só a tabela SOUNDS ("db" = volume em decibéis).
##
##  impact       -> qualquer inimigo (inclusive o boss) levando dano (inimigos não têm som de morte)
##  death        -> o JOGADOR morrendo
##  boss_death   -> boss morrendo
##  error        -> SÓ quando o boss entra na fase 2 (começo do enrage)
##  notification -> toca junto com cada fala da Punk
##  jump         -> pulo do boss
##  player_jump  -> pulo do jogador (espaço / X no controle) e wall jump

const SOUNDS := {
	"impact": {"path": "res://sounds/hit/impact.wav", "db": -9.0},
	"death": {"path": "res://sounds/death/death sound.wav", "db": -2.0},
	"boss_death": {"path": "res://sounds/boss/boss destrosed.mp3", "db": 0.0},
	"error": {"path": "res://sounds/error sound/error sound.mp3", "db": -4.0},
	"notification": {"path": "res://sounds/cell phone/sound notific.mp3", "db": -3.0},
	"jump": {"path": "res://sounds/jump/jump sound.ogg", "db": -3.0},
	"player_jump": {"path": "res://sounds/jump/jump sound.ogg", "db": -6.0},
}

static var _cache: Dictionary = {}


static func play(key: String) -> void:
	var info: Dictionary = SOUNDS.get(key, {})
	if info.is_empty():
		push_warning("Sfx: som '%s' não existe." % key)
		return
	var path := str(info["path"])
	if not _cache.has(path):
		_cache[path] = load(path) as AudioStream if ResourceLoader.exists(path) else null
	var stream := _cache[path] as AudioStream
	if stream == null:
		push_warning("Sfx: não consegui carregar %s." % path)
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = float(info["db"])
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.autoplay = true
	player.finished.connect(player.queue_free)
	tree.root.add_child.call_deferred(player)
