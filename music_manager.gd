extends Node
## Música do jogo (autoload "MusicManager"). Um único AudioStreamPlayer: nunca há duas músicas ao mesmo tempo.
##
## QUAL MÚSICA TOCA ONDE
##  - SCENE_TRACKS: cenas com trilha própria (prólogo = "intro", tutorial = "tutorial").
##  - MUSIC_SCENES: cenas com a música de fundo normal ("normal"), que NÃO reinicia ao trocar entre elas
##    (cidade -> prédio/seletor de fases -> fase 1, morrer e recarregar a fase, etc.).
##  - Qualquer outra cena (menu...): a música some com fade.
##  - Boss: a arena chama play_boss_music() quando a luta começa e stop_music() quando o boss morre.
##  - Final: play_ending_music() ("happy end", pasta sounds/happy end/).
## Ao trocar de cena o efeito de "boss"/"final" é desfeito e a trilha da nova cena entra com fade.
## Para trocar uma trilha: mude o caminho em TRACKS (ou substitua o arquivo). "db" é o volume.
## As trilhas intro/tutorial/boss são PROVISÓRIAS (geradas por tools/generate_music.py).

const MUSIC_PATH := "res://sounds/BackgroundMusic/Endless Cyber Runner.mp3"
const TRACKS := {
	"normal": {"path": MUSIC_PATH, "db": -3.5},
	"intro": {"path": "res://sounds/intro/intro.ogg", "db": -6.0},
	"tutorial": {"path": "res://sounds/tutorial/tutorial.mp3", "db": -5.0}, # baixa, para não atrapalhar a leitura
	"boss": {"path": "res://sounds/boss/boss.mp3", "db": -4.0},
}
## Chaves em minúsculas (o caminho da cena é comparado em minúsculas).
const SCENE_TRACKS := {
	"res://introcinematic.tscn": "intro",
	"res://tutorial.tscn": "tutorial",
}
const MUSIC_SCENES: Array[String] = [
	"res://node_2d.tscn",
	"res://WorldMap.tscn",
	"res://BuildingInterior.tscn",
	"res://Level01Entrance.tscn",
	"res://level-1-cut.tscn",
	"res://level_2.tscn",
	"res://WorldSelect.tscn",
]
## Música do final (créditos): procurada na pasta "happy end" pelo nome, em mp3/ogg/wav.
const ENDING_MUSIC_FOLDER := "res://sounds/happy end/"
const ENDING_MUSIC_EXTENSIONS: Array[String] = ["mp3", "ogg", "wav"]
const ENDING_DB := -3.5
const SILENT_DB := -40.0
const FADE_TIME := 0.8

var player: AudioStreamPlayer
var tween: Tween
var last_scene: Node = null
## Trilha que está tocando (ou entrando): "normal", "intro", "tutorial", "boss", "ending" ou "".
var current_key := ""
## Trilha forçada pela cena (boss/final): enquanto existir, a regra por cena não troca a música.
var forced_key := ""
var _stream_cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	player.name = "Music"
	# Barramento "Music" criado pelo GameSettings (slider de música nas Configurações).
	player.bus = GameSettings.MUSIC_BUS if AudioServer.get_bus_index(GameSettings.MUSIC_BUS) != -1 else "Master"
	add_child(player)


func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene == null or scene == last_scene:
		return
	last_scene = scene
	forced_key = "" # saiu da cena do boss/final: volta a valer a trilha da cena
	var path := scene.scene_file_path
	if SCENE_TRACKS.has(path.to_lower()):
		_switch_to(SCENE_TRACKS[path.to_lower()])
	elif MUSIC_SCENES.has(path):
		_switch_to("normal")
	else:
		stop_music()


## Música de fundo normal (compatível com o uso anterior).
func play_music() -> void:
	_switch_to("normal")


## Para a música com fade (se estiver tocando).
func stop_music() -> void:
	current_key = ""
	forced_key = ""
	if player == null or not player.playing:
		return
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(player, "volume_db", SILENT_DB, FADE_TIME)
	tween.tween_callback(player.stop)


## Trilha do boss: chamada pela arena quando a luta começa (troca a música atual com fade, sem sobrepor).
func play_boss_music() -> void:
	print("[MusicManager] música do boss: ", TRACKS["boss"]["path"])
	forced_key = "boss"
	_switch_to("boss")


## Música do final: troca a música atual pela "happy end" com transição (fade), uma única vez.
## Procura o arquivo em ENDING_MUSIC_FOLDER; se não achar, avisa no Output e NÃO toca outra música.
func play_ending_music() -> bool:
	if current_key == "ending":
		return true # já está tocando: não reinicia
	var path := _find_ending_track()
	if path == "":
		push_warning("MusicManager: nenhuma música encontrada em %s (esperado: happy end)." % ENDING_MUSIC_FOLDER)
		return false
	var stream := _load_stream(path)
	if stream == null:
		push_warning("MusicManager: não consegui carregar %s." % path)
		return false
	forced_key = "ending"
	_play_stream("ending", stream, ENDING_DB)
	return true


func _switch_to(key: String) -> void:
	if forced_key != "" and key != forced_key:
		return # boss/final em andamento: a regra por cena não troca a música
	if key == current_key and player.playing:
		return # já está tocando: não reinicia
	var info: Dictionary = TRACKS.get(key, {})
	var stream := _load_stream(str(info.get("path", "")))
	if stream == null:
		push_warning("MusicManager: trilha '%s' não encontrada (%s)." % [key, info.get("path", "")])
		stop_music()
		return
	_play_stream(key, stream, float(info.get("db", -3.5)))


## Fade out da música atual (se houver), troca o stream e faz fade in. Nunca toca duas ao mesmo tempo.
func _play_stream(key: String, stream: AudioStream, db: float) -> void:
	current_key = key
	print("[MusicManager] tocando '", key, "' (", db, " dB)")
	if tween:
		tween.kill()
	tween = create_tween()
	if player.playing:
		tween.tween_property(player, "volume_db", SILENT_DB, FADE_TIME)
	tween.tween_callback(func() -> void:
		player.stop()
		player.stream = stream
		player.volume_db = SILENT_DB
		player.play())
	tween.tween_property(player, "volume_db", db, FADE_TIME * 2.0)


func _load_stream(path: String) -> AudioStream:
	# Se o arquivo não existir com essa extensão, tenta as outras (mp3/ogg/wav).
	if path != "" and not ResourceLoader.exists(path):
		for ext: String in ["mp3", "ogg", "wav"]:
			var alt: String = path.get_basename() + "." + ext
			if ResourceLoader.exists(alt):
				path = alt
				break
	if path == "" or not ResourceLoader.exists(path):
		return null
	if not _stream_cache.has(path):
		var stream := load(path) as AudioStream
		if stream != null and "loop" in stream:
			stream.set("loop", true)
		_stream_cache[path] = stream
	return _stream_cache[path]


func _find_ending_track() -> String:
	var dir := DirAccess.open(ENDING_MUSIC_FOLDER)
	if dir == null:
		return ""
	var best := ""
	for file in dir.get_files():
		var clean := file.trim_suffix(".import").trim_suffix(".remap")
		if ENDING_MUSIC_EXTENSIONS.has(clean.get_extension().to_lower()):
			if best == "" or clean.to_lower().contains("happy"):
				best = ENDING_MUSIC_FOLDER + clean
	return best
