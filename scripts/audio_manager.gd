extends Node
## Procedural AudioManager autoload for Shinobi Duo (SFX pool + looping BGM + persistent mute/volume).

const SFX_NAMES: Array[String] = [
	"ui_hover", "ui_click", "ui_select",
	"jump", "land", "dash", "woosh",
	"hit_light", "hit_heavy", "block", "guard_break", "clash",
	"shuriken", "smoke", "wind_orb", "lightning", "wood", "fire",
	"cutin", "ult_boom", "tick", "fight", "ko",
	"sub_log", "awaken",
	"katana_slash", "water_whoosh", "thunder_charge", "ki_charge", "void_hum",
	"round_gong", "victory_fanfare",
]

var _sfx: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _bgm_player: AudioStreamPlayer
var _bgm_streams: Dictionary = {}
var _current_bgm: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_pool.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_bgm_player)

	for s_name in SFX_NAMES:
		var path := "res://assets/audio/%s.wav" % s_name
		if ResourceLoader.exists(path):
			_sfx[s_name] = load(path) as AudioStream

	for b_name in ["menu", "battle", "chunin", "torii", "tokyo_neon"]:
		var bpath := "res://assets/audio/bgm_%s.wav" % b_name
		if ResourceLoader.exists(bpath):
			var st := load(bpath) as AudioStreamWAV
			if st != null:
				st.loop_mode = AudioStreamWAV.LOOP_FORWARD
				st.loop_begin = 0
				st.loop_end = int(round(st.get_length() * float(st.mix_rate)))
				_bgm_streams[b_name] = st

	refresh_volumes()


func _exit_tree() -> void:
	if _bgm_player != null:
		_bgm_player.stop()
		_bgm_player.stream = null
	for p in _pool:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_sfx.clear()
	_bgm_streams.clear()


func refresh_volumes() -> void:
	if _bgm_player == null:
		return
	if GameData.audio_muted or GameData.bgm_volume <= 0.01:
		_bgm_player.volume_db = -80.0
	else:
		_bgm_player.volume_db = linear_to_db(GameData.bgm_volume * 0.42)


func play_bgm(bgm_name: String) -> void:
	if bgm_name == _current_bgm and _bgm_player.playing:
		refresh_volumes()
		return
	if not _bgm_streams.has(bgm_name):
		return
	_current_bgm = bgm_name
	_bgm_player.stream = _bgm_streams[bgm_name]
	refresh_volumes()
	_bgm_player.play()


func play_sfx(sfx_name: String, pitch_jitter: float = 0.06, vol_mult: float = 1.0) -> void:
	if GameData.audio_muted or GameData.sfx_volume <= 0.01:
		return
	if not _sfx.has(sfx_name):
		return
	var p := _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = _sfx[sfx_name]
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 1.0
	p.volume_db = linear_to_db(clampf(GameData.sfx_volume * vol_mult * 0.72, 0.001, 1.5))
	p.play()
