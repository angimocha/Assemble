extends Node
## Toca sons em vários AudioStreamPlayers filhos.
## SFXPlayer usa play(); MusicPlayer usa play_music(), que troca de trilha
## com um crossfade e não reinicia a trilha que já está tocando.

const SILENT_DB := -40.0

var _current_music: AudioStreamPlayer
var _fade: Tween


func play(audio: AudioStream, single=false) -> void:
	if not audio:
		return

	if single:
		stop()

	for player: AudioStreamPlayer in get_children():
		if not player.playing:
			player.stream = audio
			player.play()
			return


## Troca a música de fundo com crossfade (segundos).
func play_music(music: AudioStream, fade_time := 1.2) -> void:
	if not music:
		return
	if _current_music and _current_music.stream == music and _current_music.playing:
		return

	var previous := _current_music
	var next: AudioStreamPlayer
	for player: AudioStreamPlayer in get_children():
		if player != previous:
			next = player
			break
	if not next:
		return

	if _fade and _fade.is_valid():
		_fade.kill()
	for player: AudioStreamPlayer in get_children():
		if player != previous and player != next:
			player.stop()

	next.stream = music
	next.volume_db = SILENT_DB
	next.play()
	_current_music = next

	_fade = create_tween().set_parallel()
	_fade.tween_property(next, "volume_db", 0.0, fade_time)
	if previous:
		_fade.tween_property(previous, "volume_db", SILENT_DB, fade_time)
		_fade.chain().tween_callback(previous.stop)


func stop() -> void:
	for player: AudioStreamPlayer in get_children():
		player.stop()
	_current_music = null
