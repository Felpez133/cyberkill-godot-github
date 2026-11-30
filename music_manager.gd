extends Node
## Música de fundo contínua (autoload "MusicManager").
##
## A música toca nas cenas listadas em MUSIC_SCENES e NÃO reinicia ao trocar entre elas
## (cidade -> prédio/seletor de fases -> fase 1, morrer e recarregar a fase, etc.).
## Ao ir para uma cena que não está na lista (menu, prólogo, tutorial), ela some com fade.
## Para a música tocar em outra cena, acrescente o caminho da cena em MUSIC_SCENES.

const MUSIC_PATH := "res://sounds/BackgroundMusic/Endless Cyber Runner.mp3"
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
const TARGET_VOLUME_DB := -3.5
const SILENT_DB := -40.0
const FADE_TIME := 0.8

var player: AudioStreamPlayer
var tween: Tween
var last_scene: Node = null
var normal_stream: AudioStream
var ending_playing := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	player.name = "Music"
	# Barramento "Music" criado pelo GameSettings (slider de música nas Configurações).
	player.bus = GameSettings.MUSIC_BUS if AudioServer.get_bus_index(GameSettings.MUSIC_BUS) != -1 else "Master"
	if ResourceLoader.exists(MUSIC_PATH):
		var stream := load(MUSIC_PATH)
		if stream is AudioStreamMP3:
			stream.loop = true
		player.stream = stream
	normal_stream = player.stream
	add_child(player)


func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene == null or scene == last_scene:
		return
	last_scene = scene
	ending_playing = false # saiu da cena do final: a música normal pode voltar depois
	if MUSIC_SCENES.has(scene.scene_file_path):
		play_music()
	else:
		stop_music()


func play_music() -> void:
	if player == null or normal_stream == null:
		return
	if player.stream != normal_stream:
		player.stop()
		player.stream = normal_stream
	if tween:
		tween.kill()
	if not player.playing:
		player.volume_db = SILENT_DB
		player.play()
	tween = create_tween()
	tween.tween_property(player, "volume_db", TARGET_VOLUME_DB, FADE_TIME)


func stop_music() -> void:
	if player == null or not player.playing:
		return
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(player, "volume_db", SILENT_DB, FADE_TIME)
	tween.tween_callback(player.stop)


## Música do final: troca a música de fundo pela "happy end" com transição (fade), uma única vez.
## Procura o arquivo em ENDING_MUSIC_FOLDER; se não achar, avisa no Output e NÃO toca outra música.
func play_ending_music() -> bool:
	if ending_playing:
		return true # já está tocando: não reinicia
	var path := _find_ending_track()
	if path == "":
		push_warning("MusicManager: nenhuma música encontrada em %s (esperado: happy end)." % ENDING_MUSIC_FOLDER)
		return false
	var stream := load(path) as AudioStream
	if stream == null:
		push_warning("MusicManager: não consegui carregar %s." % path)
		return false
	if "loop" in stream:
		stream.set("loop", true)
	ending_playing = true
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
	tween.tween_property(player, "volume_db", TARGET_VOLUME_DB, FADE_TIME * 2.0)
	return true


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

