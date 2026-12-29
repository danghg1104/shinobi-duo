extends Node2D
## 2D fighting battle controller: parallax arena, atmosphere, dynamic zoom camera,
## pause modal, VS intro, K.O. slow-mo, timeout handling, cut-in freeze, and Boss Rush timer.

var _arena: Dictionary = {}
var _bg_sprite: Sprite2D
var _fg_parallax: Node2D
var _camera: Camera2D
var _p1: ShinobiFighter
var _p2: ShinobiFighter
var _hud: ShinobiBattleHUD

var _round_num: int = 1
var _round_time: float = 99.0
var _p1_wins: int = 0
var _p2_wins: int = 0
var _round_active: bool = false
var _transitioning: bool = false
var _round_seq: int = 0
var _match_elapsed: float = 0.0
var _ko_slowmo_timer: float = 0.0
var _cutin_active: bool = false
var _paused: bool = false
var _sim_speed: float = 1.0

var _shake_strength: float = 0.0
var _shake_timer: float = 0.0
var _hitstop_timer: float = 0.0
var _speedline_rect: ColorRect
var _speedline_mat: ShaderMaterial
var _speedline_timer: float = 0.0
var _speedline_dur: float = 0.25
var _speedline_peak: float = 0.0
var _skill_zoom_bonus: float = 0.0
var _skill_zoom_timer: float = 0.0
var _ko_roll_target: float = 0.0
var _cutin_roll_target: float = 0.0
var _tr_prev_dmg: float = 0.0
var _tr_last_dmg: float = 0.0
var _tr_combo_dmg: float = 0.0
var _tr_emit_t: float = 0.0


func _ready() -> void:
	Engine.max_fps = GameData.target_fps
	Engine.time_scale = 1.0
	get_tree().paused = false
	GameData.reset_match_stats()
	_arena = GameData.get_arena(GameData.arena_id)
	ShinobiVFX.prewarm_fighters([GameData.p1_id, GameData.p2_id])
	_build_arena()
	_build_fighters()
	_build_camera()
	_build_hud()
	var bgm_key := "battle"
	match GameData.arena_id:
		"chunin":
			bgm_key = "chunin"
		"torii":
			bgm_key = "torii"
		"tokyo_neon":
			bgm_key = "tokyo_neon"
	AudioManager.play_bgm(bgm_key)
	if GameData.mode != GameData.GameMode.TRAINING:
		_hud.show_vs_intro(_p1.data, _p2.data)
		var seq := _round_seq
		get_tree().create_timer(0.95, false, false, true).timeout.connect(func() -> void:
			if is_instance_valid(self) and seq == _round_seq:
				_start_round()
		)
	else:
		_start_round()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if get_tree() != null:
		get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()


func _build_arena() -> void:
	var bg_path: String = _arena["bg"]
	if ResourceLoader.exists(bg_path):
		var tex := load(bg_path) as Texture2D
		if tex:
			_bg_sprite = Sprite2D.new()
			_bg_sprite.texture = tex
			_bg_sprite.position = Vector2(0.0, 360.0)
			var scale_x := 1540.0 / float(tex.get_width())
			var scale_y := 860.0 / float(tex.get_height())
			var s := maxf(scale_x, scale_y)
			_bg_sprite.scale = Vector2(s, s)
			_bg_sprite.z_index = -10
			var amb_path := "res://assets/shaders/arena_ambient.gdshader"
			if ResourceLoader.exists(amb_path):
				var amb_mat := ShaderMaterial.new()
				amb_mat.shader = load(amb_path) as Shader
				var amode := 0
				if GameData.arena_id == "chunin":
					amode = 1
				elif GameData.arena_id == "torii":
					amode = 2
				elif GameData.arena_id == "tokyo_neon":
					amode = 3
				elif GameData.arena_id == "crimson_snow":
					amode = 4
				elif GameData.arena_id == "sky_temple":
					amode = 5
				amb_mat.set_shader_parameter("arena_mode", amode)
				_bg_sprite.material = amb_mat
			add_child(_bg_sprite)
	else:
		var sky := ColorRect.new()
		sky.color = _arena["sky_top"]
		sky.position = Vector2(-900, -120)
		sky.size = Vector2(1800, 900)
		sky.z_index = -10
		add_child(sky)

		var floor_rect := ColorRect.new()
		floor_rect.color = _arena["ground_color"]
		floor_rect.position = Vector2(-900, float(_arena["ground_y"]) - 16.0)
		floor_rect.size = Vector2(1800, 260)
		floor_rect.z_index = -9
		add_child(floor_rect)

	ShinobiVFX.spawn_arena_atmosphere(self, GameData.arena_id, float(_arena["ground_y"]))
	_fg_parallax = ShinobiVFX.spawn_foreground_parallax(self, GameData.arena_id, float(_arena["ground_y"]))


func _build_fighters() -> void:
	var gy := float(_arena["ground_y"])
	var is_spectator := GameData.mode == GameData.GameMode.AI_SPECTATOR
	var p2_is_ai := GameData.mode != GameData.GameMode.VS_LOCAL
	var is_training := GameData.mode == GameData.GameMode.TRAINING

	_p1 = ShinobiFighter.new()
	_p1.configure(1, GameData.p1_id, is_spectator, GameData.ai_difficulty if is_spectator else 0, gy, false)
	add_child(_p1)

	_p2 = ShinobiFighter.new()
	_p2.configure(2, GameData.p2_id, p2_is_ai and not is_training, GameData.ai_difficulty, gy, is_training)
	add_child(_p2)

	_p1.opponent = _p2
	_p2.opponent = _p1

	for f in [_p1, _p2]:
		f.fighter_ko.connect(_on_fighter_ko)
		f.request_shake.connect(_on_shake)
		f.request_hitstop.connect(_on_hitstop)
		f.request_speedlines.connect(_pulse_speedlines)
		f.request_camera_zoom.connect(_on_camera_zoom_pulse)
		f.ultimate_triggered.connect(_on_ultimate)


func _build_camera() -> void:
	_camera = Camera2D.new()
	_camera.position = Vector2(0.0, 360.0)
	_camera.ignore_rotation = false
	_camera.enabled = true
	add_child(_camera)

	# Fullscreen zero-texture manga radial speed-lines overlay layer
	var sl_path := "res://assets/shaders/manga_speedlines.gdshader"
	if ResourceLoader.exists(sl_path):
		var cl := CanvasLayer.new()
		cl.layer = 18
		add_child(cl)
		_speedline_rect = ColorRect.new()
		_speedline_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_speedline_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_speedline_mat = ShaderMaterial.new()
		_speedline_mat.shader = load(sl_path) as Shader
		_speedline_mat.set_shader_parameter("intensity", 0.0)
		_speedline_rect.material = _speedline_mat
		cl.add_child(_speedline_rect)


func _pulse_speedlines(intensity: float, color: Color, duration: float) -> void:
	if _speedline_mat == null:
		return
	_speedline_peak = maxf(_speedline_peak, clampf(intensity, 0.0, 1.0))
	_speedline_dur = maxf(0.08, duration)
	_speedline_timer = maxf(_speedline_timer, _speedline_dur)
	_speedline_mat.set_shader_parameter("line_color", color)
	_speedline_mat.set_shader_parameter("time_offset", randf() * 10.0)
	_speedline_mat.set_shader_parameter("intensity", _speedline_peak)


func _build_hud() -> void:
	_hud = ShinobiBattleHUD.new()
	add_child(_hud)
	_hud.setup(_p1.data, _p2.data, GameData.p1_id)

	_p1.stats_changed.connect(_hud.update_stats)
	_p2.stats_changed.connect(_hud.update_stats)
	_p1.skill_cd_changed.connect(_hud.update_skill_cd)
	_p1.combo_changed.connect(_hud.update_combo)
	_p2.combo_changed.connect(_hud.update_combo)
	_p1.awakening_changed.connect(_hud.update_awakening)
	_p2.awakening_changed.connect(_hud.update_awakening)
	_p1.sub_status_changed.connect(_hud.update_sub_status)
	_p2.sub_status_changed.connect(_hud.update_sub_status)

	_hud.touch_action.connect(_on_touch_action)
	_hud.pause_requested.connect(_toggle_pause)
	_hud.rematch_requested.connect(func() -> void: GameData.change_scene("res://scenes/battle.tscn"))
	_hud.select_requested.connect(func() -> void: GameData.change_scene("res://scenes/select.tscn"))
	_hud.exit_to_menu.connect(func() -> void: GameData.change_scene("res://scenes/menu.tscn"))
	_hud.training_reset_requested.connect(func() -> void:
		if is_instance_valid(_p1):
			_p1.reset_training_meters()
		if is_instance_valid(_p2):
			_p2.reset_training_meters()
	)
	_hud.rig_toggle_requested.connect(func() -> void:
		if is_instance_valid(_p1):
			_p1.rebuild_visuals()
		if is_instance_valid(_p2):
			_p2.rebuild_visuals()
	)
	_hud.speed_changed.connect(func(spd: float) -> void:
		_sim_speed = spd
		if not _paused and _ko_slowmo_timer <= 0.0 and _hitstop_timer <= 0.0:
			Engine.time_scale = _sim_speed
	)
	_hud.update_round_info(_round_num, _p1_wins, _p2_wins)


func _toggle_pause() -> void:
	if _transitioning and _ko_slowmo_timer > 0.0:
		return
	_paused = not _paused
	get_tree().paused = _paused
	if _paused:
		Engine.time_scale = 1.0
	else:
		Engine.time_scale = _sim_speed
	AudioManager.play_sfx("ui_click", 0.04, 0.85)
	_hud.set_pause_visible(_paused)


func _start_round() -> void:
	_round_seq += 1
	var seq := _round_seq
	_round_active = false
	_transitioning = false
	_ko_slowmo_timer = 0.0
	_hitstop_timer = 0.0
	_cutin_active = false
	_ko_roll_target = 0.0
	_cutin_roll_target = 0.0
	if is_instance_valid(_camera):
		_camera.rotation_degrees = 0.0
	if _speedline_mat != null:
		_speedline_timer = 0.0
		_speedline_peak = 0.0
		_speedline_mat.set_shader_parameter("intensity", 0.0)
	Engine.time_scale = 1.0
	_round_time = 99.0

	# Clear leftover projectiles between rounds
	for p in get_tree().get_nodes_in_group("projectiles"):
		if is_instance_valid(p):
			p.queue_free()

	_p1.controls_enabled = false
	_p2.controls_enabled = false
	var p1_hp_ratio := GameData.survival_hp_ratio if (GameData.mode == GameData.GameMode.SURVIVAL and _round_num == 1) else 1.0
	_p1.reset_for_round(-220.0, p1_hp_ratio)
	_p2.reset_for_round(220.0, 1.0)
	_hud.update_round_info(_round_num, _p1_wins, _p2_wins)
	_hud.update_timer(int(_round_time))

	# Dramatic tint on decisive Round 3 (1 - 1)
	if is_instance_valid(_bg_sprite):
		_bg_sprite.modulate = Color(1.0, 0.84, 0.78) if (_p1_wins == 1 and _p2_wins == 1) else Color(1, 1, 1)

	if GameData.mode == GameData.GameMode.TRAINING:
		_hud.show_banner("THỬ CHIÊU!", 0.9)
		_round_active = true
		_p1.controls_enabled = true
		return

	if _p1_wins == 1 and _p2_wins == 1:
		AudioManager.play_sfx("round_gong", 0.02, 1.12)
		_pulse_speedlines(0.75, Color(0.969, 0.776, 0.192), 0.75)
		_hud.show_banner("HIỆP QUYẾT ĐỊNH!", 0.82)
	else:
		AudioManager.play_sfx("round_gong", 0.03, 0.95)
		_hud.show_banner("HIỆP %d" % _round_num, 0.75)
	get_tree().create_timer(0.8, false, false, true).timeout.connect(func() -> void:
		if is_instance_valid(self) and seq == _round_seq:
			AudioManager.play_sfx("tick", 0.0, 0.85)
			_hud.show_banner("3", 0.36)
	)
	get_tree().create_timer(1.2, false, false, true).timeout.connect(func() -> void:
		if is_instance_valid(self) and seq == _round_seq:
			AudioManager.play_sfx("tick", 0.04, 0.9)
			_hud.show_banner("2", 0.36)
	)
	get_tree().create_timer(1.6, false, false, true).timeout.connect(func() -> void:
		if is_instance_valid(self) and seq == _round_seq:
			AudioManager.play_sfx("tick", 0.08, 0.95)
			_hud.show_banner("1", 0.36)
	)
	get_tree().create_timer(2.0, false, false, true).timeout.connect(func() -> void:
		if is_instance_valid(self) and seq == _round_seq:
			AudioManager.play_sfx("fight", 0.0, 1.05)
			_hud.show_banner("CHIẾN!", 0.55)
			_round_active = true
			_p1.controls_enabled = true
			_p2.controls_enabled = true
	)


func _on_ultimate(slot: int, fighter_data: Dictionary) -> void:
	var seq := _round_seq
	_cutin_active = true
	_p1.set_cutin_freeze(true)
	_p2.set_cutin_freeze(true)
	for p in get_tree().get_nodes_in_group("projectiles"):
		if is_instance_valid(p):
			p.frozen = true

	_hud.play_ultimate_cutin(fighter_data, slot)
	_cutin_roll_target = -1.6 if slot == 1 else 1.6
	_pulse_speedlines(0.92, fighter_data.get("accent", Color(1.0, 0.84, 0.28)), 0.72)
	var caster := _p1 if slot == 1 else _p2
	if is_instance_valid(caster):
		ShinobiVFX.spawn_ground_decal(self, Vector2(caster.global_position.x, float(_arena["ground_y"])), fighter_data.get("accent", Color(1.0, 0.84, 0.28)), 1.15)
	if is_instance_valid(_bg_sprite):
		var base_col := Color(1.0, 0.84, 0.78) if (_p1_wins == 1 and _p2_wins == 1) else Color(1, 1, 1)
		var tw := create_tween()
		tw.tween_property(_bg_sprite, "modulate", Color(0.42, 0.38, 0.52), 0.14)
		tw.tween_interval(0.56)
		tw.tween_property(_bg_sprite, "modulate", base_col, 0.35)

	get_tree().create_timer(0.66, false, false, true).timeout.connect(func() -> void:
		if not is_instance_valid(self) or seq != _round_seq:
			return
		_cutin_active = false
		_cutin_roll_target = 0.0
		_p1.set_cutin_freeze(false)
		_p2.set_cutin_freeze(false)
		for p in get_tree().get_nodes_in_group("projectiles"):
			if is_instance_valid(p):
				p.frozen = false
	)


func _on_fighter_ko(loser_slot: int) -> void:
	_end_round(2 if loser_slot == 1 else 1, false)


func _end_round(winner: int, by_timeout: bool) -> void:
	if _transitioning:
		return
	_transitioning = true
	_round_active = false
	var seq := _round_seq
	_p1.controls_enabled = false
	_p2.controls_enabled = false
	_p1.set_cutin_freeze(false)
	_p2.set_cutin_freeze(false)

	if winner == 0:
		_hud.show_banner("HÒA!\nĐẤU LẠI HIỆP", 1.8)
		AudioManager.play_sfx("ko", 0.0, 0.9)
		get_tree().create_timer(2.0, false, false, true).timeout.connect(func() -> void:
			if is_instance_valid(self) and seq == _round_seq:
				_start_round()
		)
		return

	if winner == 1:
		_p1_wins += 1
		_p1.play_victory_pose()
	else:
		_p2_wins += 1
		_p2.play_victory_pose()

	_hud.update_round_info(_round_num, _p1_wins, _p2_wins)
	var heading := "HẾT GIỜ!" if by_timeout else "K.O.!"
	_hud.show_banner("%s\nP%d thắng hiệp" % [heading, winner], 1.9)
	AudioManager.play_sfx("ko", 0.0, 1.1)
	_hud.flash_screen(Color(1, 1, 1), 0.55 if not by_timeout else 0.25, 0.24)
	_on_shake(16.0 if not by_timeout else 8.0, 0.36)

	if not by_timeout:
		_ko_slowmo_timer = 0.85
		_ko_roll_target = 2.4 if winner == 1 else -2.4
		_pulse_speedlines(0.96, Color(0.957, 0.937, 0.902), 0.85)
		var loser := _p2 if winner == 1 else _p1
		if is_instance_valid(loser):
			ShinobiVFX.spawn_ground_decal(self, Vector2(loser.global_position.x, float(_arena["ground_y"])), loser.data.get("accent", Color(1.0, 0.36, 0.22)), 1.38)
		Engine.time_scale = 0.22

	get_tree().create_timer(2.15, false, false, true).timeout.connect(func() -> void:
		if not is_instance_valid(self) or seq != _round_seq:
			return
		Engine.time_scale = _sim_speed
		if _p1_wins >= 2 or _p2_wins >= 2:
			_finish_match(1 if _p1_wins >= 2 else 2)
		else:
			_round_num += 1
			_start_round()
	)


func _finish_match(winner: int) -> void:
	Engine.time_scale = 1.0
	GameData.p1_rounds_won = _p1_wins
	GameData.p2_rounds_won = _p2_wins
	GameData.last_winner = winner
	if GameData.mode == GameData.GameMode.SURVIVAL and winner == 1:
		GameData.survival_hp_ratio = clampf(_p1.hp / maxf(1.0, _p1.max_hp), 0.15, 1.0)
	GameData.record_match(winner == 1, _match_elapsed)
	GameData.change_scene("res://scenes/result.tscn")


func _on_camera_zoom_pulse(bonus: float, dur: float) -> void:
	_skill_zoom_bonus = maxf(_skill_zoom_bonus, clampf(bonus, 0.0, 0.28))
	_skill_zoom_timer = maxf(_skill_zoom_timer, maxf(0.15, dur))


func _on_shake(strength: float, duration: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_timer = maxf(_shake_timer, duration)


func _on_hitstop(duration: float) -> void:
	if _ko_slowmo_timer > 0.0:
		return
	_hitstop_timer = maxf(_hitstop_timer, duration)
	Engine.time_scale = 0.1


func _on_touch_action(action_name: String, pressed: bool) -> void:
	if pressed:
		Input.action_press(action_name)
	else:
		Input.action_release(action_name)


func _process(delta: float) -> void:
	var real_delta := delta / maxf(0.01, Engine.time_scale)

	if _ko_slowmo_timer > 0.0:
		_ko_slowmo_timer -= real_delta
		if _ko_slowmo_timer <= 0.0:
			_ko_roll_target = 0.0
			Engine.time_scale = _sim_speed
	elif _hitstop_timer > 0.0:
		_hitstop_timer -= real_delta
		if _hitstop_timer <= 0.0:
			Engine.time_scale = _sim_speed

	if _speedline_timer > 0.0 and _speedline_mat != null:
		_speedline_timer -= real_delta
		if _speedline_timer <= 0.0:
			_speedline_peak = 0.0
			_speedline_mat.set_shader_parameter("intensity", 0.0)
		else:
			_speedline_mat.set_shader_parameter("intensity", _speedline_peak * clampf(_speedline_timer / _speedline_dur, 0.0, 1.0))

	if _round_active and GameData.mode != GameData.GameMode.TRAINING and not _paused and not _cutin_active:
		_match_elapsed += real_delta
		_round_time = maxf(0.0, _round_time - real_delta)
		_hud.update_timer(int(ceil(_round_time)))
		if _round_time <= 0.0 and not _transitioning:
			var p1_pct := _p1.hp / maxf(1.0, _p1.max_hp)
			var p2_pct := _p2.hp / maxf(1.0, _p2.max_hp)
			if absf(p1_pct - p2_pct) < 0.005:
				_end_round(0, true)
			else:
				_end_round(1 if p1_pct > p2_pct else 2, true)

	if not is_instance_valid(_p1) or not is_instance_valid(_p2):
		return

	if GameData.mode == GameData.GameMode.TRAINING:
		var cur_dmg: float = float(GameData.match_stats.get("p1_dmg", 0.0))
		if cur_dmg > _tr_prev_dmg + 0.01:
			_tr_last_dmg = cur_dmg - _tr_prev_dmg
			_tr_combo_dmg = _tr_combo_dmg + _tr_last_dmg if _p1._hit_combo > 1 else _tr_last_dmg
			_tr_prev_dmg = cur_dmg
		elif _p1._hit_combo <= 0:
			_tr_combo_dmg = 0.0
		_tr_emit_t -= real_delta
		if _tr_emit_t <= 0.0:
			_tr_emit_t = 0.065
			var fps_f := float(maxi(1, GameData.target_fps))
			_hud.update_training_telemetry(
				_tr_last_dmg, _tr_combo_dmg, int(GameData.match_stats.get("p1_max_combo", 0)),
				int(round(_p1._action_lock * fps_f)), int(round(_p2._hitstun_timer * fps_f))
			)

	var mid_x := (_p1.global_position.x + _p2.global_position.x) * 0.5
	var dist := absf(_p1.global_position.x - _p2.global_position.x)
	var target_zoom := clampf(1.22 - (dist - 220.0) / 1400.0, 0.94, 1.2)
	var focus_x := mid_x
	if _ko_slowmo_timer > 0.0:
		target_zoom = minf(1.46, target_zoom + 0.26)
	elif _transitioning and not _round_active and (_p1.is_victory or _p2.is_victory):
		# Victory hero cam glides cleanly onto the round winner!
		focus_x = _p1.global_position.x if _p1.is_victory else _p2.global_position.x
		target_zoom = 1.32
	elif _cutin_active:
		target_zoom = minf(1.34, target_zoom + 0.14)
	elif _skill_zoom_timer > 0.0:
		_skill_zoom_timer -= real_delta
		target_zoom = minf(1.36, target_zoom + _skill_zoom_bonus)
		if _skill_zoom_timer <= 0.0:
			_skill_zoom_bonus = 0.0
	var target_pos := Vector2(clampf(focus_x, -220.0, 220.0), 340.0 if _ko_slowmo_timer > 0.0 else 350.0)
	var target_roll := _ko_roll_target if _ko_slowmo_timer > 0.0 else (_cutin_roll_target if _cutin_active else 0.0)

	_camera.global_position = _camera.global_position.lerp(target_pos, 7.5 * real_delta)
	_camera.zoom = _camera.zoom.lerp(Vector2(target_zoom, target_zoom), 6.0 * real_delta)
	_camera.rotation_degrees = lerpf(_camera.rotation_degrees, target_roll, 7.0 * real_delta)

	if is_instance_valid(_bg_sprite):
		_bg_sprite.position.x = -_camera.global_position.x * 0.16
	if is_instance_valid(_fg_parallax):
		_fg_parallax.position.x = -_camera.global_position.x * 0.30

	if _shake_timer > 0.0:
		_shake_timer -= real_delta
		_camera.offset = Vector2(randf_range(-_shake_strength, _shake_strength), randf_range(-_shake_strength, _shake_strength))
		if _shake_timer <= 0.0:
			_shake_strength = 0.0
			_camera.offset = Vector2.ZERO
