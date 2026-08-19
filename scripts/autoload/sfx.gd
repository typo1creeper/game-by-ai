extends Node
## Sound manager: plays preloaded WAV streams with pitch variation.

const STREAM_PATHS := {
	"shoot": "res://assets/audio/shoot.wav",
	"enemy_hit": "res://assets/audio/enemy_hit.wav",
	"explosion": "res://assets/audio/explosion.wav",
	"big_explosion": "res://assets/audio/big_explosion.wav",
	"pickup": "res://assets/audio/pickup.wav",
	"levelup": "res://assets/audio/levelup.wav",
	"player_hit": "res://assets/audio/player_hit.wav",
	"dash": "res://assets/audio/dash.wav",
	"boss_warn": "res://assets/audio/boss_warn.wav",
	"wave_clear": "res://assets/audio/wave_clear.wav",
	"ui_click": "res://assets/audio/ui_click.wav",
	"upgrade": "res://assets/audio/upgrade.wav",
}

const MUSIC_PATH := "res://assets/audio/bgm_loop.wav"

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _music_player: AudioStreamPlayer


func _ready() -> void:
	for sound_name: String in STREAM_PATHS:
		var stream: AudioStream = load(STREAM_PATHS[sound_name])
		if stream != null:
			_streams[sound_name] = stream
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)
	var music: AudioStreamWAV = load(MUSIC_PATH)
	if music != null:
		music.loop_mode = AudioStreamWAV.LOOP_FORWARD
		music.loop_begin = 0
		var bytes_per_frame := 4 if music.stereo else 2  # 16-bit samples
		music.loop_end = music.data.size() / bytes_per_frame
		_music_player.stream = music
	set_muted(GameState.muted)


func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not _streams.has(sound):
		return
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(0.94, 1.06)
	p.play()


func play_music() -> void:
	if _music_player.stream != null and not _music_player.playing:
		_music_player.play()


func stop_music() -> void:
	_music_player.stop()


func set_muted(m: bool) -> void:
	var vol := -80.0 if m else 0.0
	for p in _players:
		p.volume_db = vol
	if _music_player != null:
		_music_player.volume_db = vol
