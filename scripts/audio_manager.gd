extends Node

# AFTERSHIFT audio manager.
# - A small pool of players for overlapping sound effects.
# - Two music loops (Reality Zero / Reality Echo) that play in sync and are
#   crossfaded when the player shifts, so the soundtrack follows the world.

const SFX_FILES := {
	"jump": "res://audio/sfx_jump.wav",
	"land": "res://audio/sfx_land.wav",
	"step": "res://audio/sfx_step.wav",
	"shift_echo": "res://audio/sfx_shift_echo.wav",
	"shift_zero": "res://audio/sfx_shift_zero.wav",
	"blocked": "res://audio/sfx_blocked.wav",
	"shard": "res://audio/sfx_shard.wav",
	"unlock": "res://audio/sfx_unlock.wav",
	"death": "res://audio/sfx_death.wav",
	"checkpoint": "res://audio/sfx_checkpoint.wav",
	"stomp": "res://audio/sfx_stomp.wav",
	"start": "res://audio/sfx_start.wav",
	"pause": "res://audio/sfx_pause.wav",
	"resume": "res://audio/sfx_resume.wav",
	"win": "res://audio/sfx_win.wav",
	"emp_fire": "res://audio/sfx_emp_fire.wav",
	"emp_impact": "res://audio/sfx_emp_impact.wav",
	"emp_recharge": "res://audio/sfx_emp_recharge.wav"
}
const MUSIC_ZERO_PATH := "res://audio/music_zero.wav"
const MUSIC_ECHO_PATH := "res://audio/music_echo.wav"
const POOL_SIZE := 10
const SILENT_DB := -80.0

var sfx_streams := {}
var pool: Array[AudioStreamPlayer] = []
var pool_next := 0
var music_zero: AudioStreamPlayer
var music_echo: AudioStreamPlayer
var muted := false
var mode := ""
var ducked := false
var fade_tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in SFX_FILES.keys():
		var path: String = SFX_FILES[key]
		if ResourceLoader.exists(path):
			sfx_streams[key] = load(path)
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	music_zero = _make_music_player(MUSIC_ZERO_PATH)
	music_echo = _make_music_player(MUSIC_ECHO_PATH)
	# Start both loops together so they stay phase-locked; only one is audible.
	for m in [music_zero, music_echo]:
		if m.stream != null:
			m.volume_db = SILENT_DB
			m.play()

func _make_music_player(path: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	add_child(player)
	if ResourceLoader.exists(path):
		var stream = load(path)
		if stream is AudioStreamWAV and stream.format == AudioStreamWAV.FORMAT_16_BITS:
			var bytes_per_sample := 2 * (2 if stream.stereo else 1)
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = stream.data.size() / bytes_per_sample
		player.stream = stream
	# Safety net: if looping isn't available for any reason, restart on finish.
	player.finished.connect(func(): player.play())
	return player

func play(sfx_name: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not sfx_streams.has(sfx_name):
		return
	var p := pool[pool_next]
	pool_next = (pool_next + 1) % POOL_SIZE
	p.stream = sfx_streams[sfx_name]
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()

func play_varied(sfx_name: String, volume_db: float = 0.0) -> void:
	play(sfx_name, randf_range(0.93, 1.07), volume_db)

# mode: "title", "zero", "echo", "won", "off"
func set_music(new_mode: String) -> void:
	if new_mode == mode:
		return
	mode = new_mode
	_apply_music()

func set_ducked(value: bool) -> void:
	ducked = value
	_apply_music()

func _apply_music() -> void:
	var zero_db := SILENT_DB
	var echo_db := SILENT_DB
	var fade := 0.55
	match mode:
		"title":
			zero_db = -9.0
			fade = 1.2
		"zero":
			zero_db = -5.0
		"echo":
			echo_db = -5.0
		"won":
			zero_db = -11.0
			fade = 1.5
	if ducked:
		if zero_db > SILENT_DB:
			zero_db -= 12.0
		if echo_db > SILENT_DB:
			echo_db -= 12.0
	if fade_tween != null and fade_tween.is_valid():
		fade_tween.kill()
	fade_tween = create_tween().set_parallel(true)
	fade_tween.tween_property(music_zero, "volume_db", zero_db, fade)
	fade_tween.tween_property(music_echo, "volume_db", echo_db, fade)

func toggle_mute() -> bool:
	muted = not muted
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), muted)
	return muted
