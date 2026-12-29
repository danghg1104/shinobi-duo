extends CharacterBody2D
class_name ShinobiFighter
## 2D anime fighting-game character with articulated poses, guard break, combo, 4 skills + Ultimate, and AI bot.

signal stats_changed(slot: int, hp: float, max_hp: float, energy: float, max_energy: float, ult_pct: float)
signal skill_cd_changed(slot: int, skill_idx: int, remaining: float, total: float)
signal combo_changed(slot: int, combo: int)
signal ultimate_triggered(slot: int, fighter_data: Dictionary)
signal fighter_ko(slot: int)
signal request_shake(strength: float, duration: float)
signal request_hitstop(duration: float)
signal awakening_changed(slot: int, active: bool)
signal sub_status_changed(slot: int, cd_remaining: float, ready: bool)
signal request_speedlines(intensity: float, color: Color, duration: float)
signal request_camera_zoom(zoom_mult: float, duration: float)

const GRAVITY: float = 1650.0
const GROUND_LIMIT_X: float = 540.0
const PUSHBOX_MIN_DIST: float = 78.0
const INPUT_BUFFER_SEC: float = 0.22
const PARRY_WINDOW_SEC: float = 0.18
const SUB_ENERGY_COST: float = 30.0
const SUB_COOLDOWN_SEC: float = 10.0
const AWAKEN_HP_RATIO: float = 0.35
const CANCEL_WINDOW_SEC: float = 0.36

const ELEMENT_TRAIL_COLORS: Dictionary = {
	"arashi": Color(1.0, 0.72, 0.18),
	"kuro": Color(0.28, 0.62, 1.0),
	"takeshi": Color(0.36, 0.90, 0.44),
	"enma": Color(0.96, 0.28, 0.22),
	"rei": Color(0.56, 0.36, 1.0),
	"kazan": Color(0.98, 0.18, 0.26),
	"hinoko": Color(0.20, 0.88, 1.0),
	"raiden": Color(1.0, 0.90, 0.18),
	"kairo": Color(1.0, 0.95, 0.62),
	"kenjin": Color(0.26, 0.94, 0.56),
	"goken": Color(0.82, 0.95, 1.0),
	"shiroi": Color(0.98, 0.20, 0.28),
	"yamiro": Color(0.58, 0.30, 1.0),
	"buzan": Color(0.98, 0.24, 0.20),
	"hayan": Color(0.30, 0.92, 0.76),
	"haruto": Color(0.20, 0.96, 0.66),
	"hanlin": Color(0.24, 0.96, 0.70),
	"tieulam": Color(0.94, 0.20, 0.32),
	"tangvu": Color(0.24, 0.66, 1.0),
	"kienton": Color(1.0, 0.86, 0.24),
	"hoshi": Color(1.0, 0.82, 0.16),
	"ruka": Color(0.34, 0.88, 1.0),
	"seiro": Color(0.72, 0.36, 1.0),
	"aurelia": Color(1.0, 0.88, 0.32),
}

const ARENA_RIM_COLORS: Dictionary = {
	"valley": Color(1.0, 0.82, 0.48),
	"chunin": Color(0.76, 0.90, 1.0),
	"torii": Color(1.0, 0.46, 0.22),
	"tokyo_neon": Color(0.32, 0.90, 1.0),
	"crimson_snow": Color(1.0, 0.34, 0.38),
	"sky_temple": Color(1.0, 0.90, 0.46),
}

static var _shared_fighter_shader: Shader = null

const AWAKEN_COLORS: Dictionary = {
	"arashi": Color(1.0, 0.78, 0.18),
	"kuro": Color(0.86, 0.26, 0.98),
	"takeshi": Color(0.42, 1.0, 0.56),
	"enma": Color(1.0, 0.30, 0.18),
	"rei": Color(0.66, 0.36, 1.0),
	"kazan": Color(0.98, 0.20, 0.28),
	"hinoko": Color(1.0, 0.52, 0.14),
	"raiden": Color(1.0, 0.88, 0.18),
	"kairo": Color(1.0, 0.94, 0.56),
	"kenjin": Color(0.28, 0.94, 0.56),
	"goken": Color(0.84, 0.95, 1.0),
	"shiroi": Color(0.98, 0.18, 0.28),
	"yamiro": Color(0.66, 0.32, 1.0),
	"buzan": Color(1.0, 0.22, 0.18),
	"hayan": Color(0.36, 0.96, 0.82),
	"haruto": Color(0.24, 1.0, 0.72),
	"hanlin": Color(0.30, 1.0, 0.74),
	"tieulam": Color(0.98, 0.20, 0.32),
	"tangvu": Color(0.28, 0.72, 1.0),
	"kienton": Color(1.0, 0.88, 0.28),
	"hoshi": Color(1.0, 0.42, 0.14),
	"ruka": Color(0.42, 0.92, 1.0),
	"seiro": Color(0.80, 0.36, 1.0),
	"aurelia": Color(1.0, 0.90, 0.34),
}

var slot: int = 1 # 1 = P1, 2 = P2
var fighter_id: String = "arashi"
var data: Dictionary = {}
var is_ai: bool = false
var ai_difficulty: int = 1 # 0=Easy, 1=Medium, 2=Hard
var is_training_dummy: bool = false
var is_boss: bool = false
var skin_idx: int = 0
var _skin_tint: Color = Color(1, 1, 1)
var _telegraph_timer: float = 0.0
var _active_reach: float = 0.0
var opponent: ShinobiFighter
var ground_y: float = 585.0
var controls_enabled: bool = false
var cutin_frozen: bool = false

var max_hp: float = 100.0
var hp: float = 100.0
var max_energy: float = 100.0
var energy: float = 100.0
var ult_pct: float = 0.0
var facing: float = 1.0

var is_blocking: bool = false
var is_ko: bool = false
var is_dashing: bool = false
var is_victory: bool = false
var is_awakened: bool = false
var _awaken_used: bool = false
var _sub_cd: float = 0.0
var _cancel_window: float = 0.0
var _dash_timer: float = 0.0
var _hitstun_timer: float = 0.0
var _action_lock: float = 0.0
var _afterimage_t: float = 0.0
var _bind_timer: float = 0.0
var _invuln_timer: float = 0.0
var _counter_timer: float = 0.0
var _counter_style: String = "enma"
var _infinity_timer: float = 0.0
var _time_stop_timer: float = 0.0
var _block_held_time: float = 0.0
var _was_on_ground: bool = true
var _air_hits_left: int = 2
var _can_chain_cancel: bool = false
var _buffer_action: String = ""
var _buffer_timer: float = 0.0
var _delayed_hit_seq: int = 0
var _p2_prev_keys: Dictionary = {}

var _combo_step: int = 0
var _combo_reset: float = 0.0
var _hit_combo: int = 0
var _hit_combo_fade: float = 0.0
var _attack_hold_time: float = 0.0
var _attack_holding: bool = false

# Cooldowns for Q (0), Z (1), X (2), C (3)
var _skill_cd: Array[float] = [0.0, 0.0, 0.0, 0.0]

# AI timers
var _ai_think_t: float = 0.0
var _ai_move_dir: float = 0.0
var _ai_block: bool = false

# Visual state
var _anim_t: float = 0.0
var _pose: String = "idle"
var _pose_timer: float = 0.0
var _flash_timer: float = 0.0
var _squash: Vector2 = Vector2.ONE
var _turn_whip: float = 1.0
var _prev_facing: float = 1.0
var _lean_angle: float = 0.0
var _hit_shake_t: float = 0.0
var _block_recoil_x: float = 0.0
var _run_dust_t: float = 0.0
var _awaken_wisp_t: float = 0.0
var _prev_vy: float = 0.0
var _skid_timer: float = 0.0
var _hud_emit_t: float = 0.0
var _skill_override_anim: String = ""
var _skill_override_timer: float = 0.0
var _skill_alpha: float = 1.0
var _skill_spin_rad: float = 0.0
var _skill_extra_y: float = 0.0
var _visual_root: Node2D
var _sprite: Sprite2D
var _anim_sprite: AnimatedSprite2D
var _fx_mat: ShaderMaterial
var _use_sheet_anim: bool = false
var _has_extra_sheet: bool = false
var _sprite_tex: Texture2D
var _base_scale: Vector2 = Vector2.ONE
var _rig_active: bool = false
var _rig_pivot: Node2D
var _skel: Skeleton2D
var _bone_hip: Bone2D
var _bone_torso: Bone2D
var _bone_arm_front: Bone2D
var _bone_arm_near: Bone2D
var _bone_leg_back: Bone2D
var _bone_leg_front: Bone2D
var _rig_torso: Sprite2D
var _rig_arm_front: Node2D
var _rig_arm_near: Node2D
var _rig_leg_back: Node2D
var _rig_leg_front: Node2D
var _ring_color: Color = Color(0.22, 0.94, 0.98)


func configure(p_slot: int, p_id: String, p_is_ai: bool, p_ai_diff: int, p_ground_y: float, p_dummy: bool = false) -> void:
	slot = p_slot
	fighter_id = p_id
	data = GameData.get_fighter(p_id)
	is_ai = p_is_ai
	ai_difficulty = p_ai_diff
	ground_y = p_ground_y
	is_training_dummy = p_dummy
	is_boss = (GameData.mode == GameData.GameMode.BOSS_RUSH and slot == 2)
	skin_idx = GameData.p1_skin if slot == 1 else GameData.p2_skin
	_skin_tint = GameData.get_skin_modulate(skin_idx)
	var boss_hp_mult := 1.0 + (0.14 * float(GameData.boss_stage) if is_boss else 0.0)
	max_hp = roundf(float(data["max_hp"]) * boss_hp_mult)
	hp = max_hp
	facing = 1.0 if slot == 1 else -1.0
	if slot == 1 and skin_idx > 0:
		_ring_color = GameData.SKIN_DATA[skin_idx]["ring"]
	else:
		_ring_color = Color(0.22, 0.92, 0.98) if slot == 1 else (Color(0.98, 0.72, 0.16) if is_boss else Color(1.0, 0.36, 0.22))


func _ready() -> void:
	add_to_group("fighters")
	_visual_root = Node2D.new()
	add_child(_visual_root)
	rebuild_visuals()
	_emit_stats()


func rebuild_visuals() -> void:
	for c in _visual_root.get_children():
		c.queue_free()
	_sprite = null
	_anim_sprite = null
	_use_sheet_anim = false
	_has_extra_sheet = false
	_rig_active = false
	_skel = null
	_bone_hip = null
	_bone_torso = null
	_bone_arm_front = null
	_bone_arm_near = null
	_bone_leg_back = null
	_bone_leg_front = null

	# Hướng 3: Real Skeleton2D + Bone2D rig toggle for Arashi!
	if fighter_id == "arashi" and GameData.use_skeleton_rig and _try_build_arashi_rig():
		return
	# Universal sprite-sheet loader: automatically supports all current (8) and future (24+) fighters!
	var block_frames := {"arashi": "atk_17.png", "kuro": "atk_10.png", "takeshi": "atk_19.png", "enma": "atk_20.png"}
	if _try_build_sheet_for("res://assets/sprites/%s_frames/" % fighter_id, str(block_frames.get(fighter_id, "atk_01.png"))):
		return
	if fighter_id == "arashi" and _try_build_arashi_rig():
		return
	var sp_path: String = data.get("sprite", "")
	if sp_path != "" and ResourceLoader.exists(sp_path):
		var tex := load(sp_path) as Texture2D
		if tex:
			_sprite_tex = tex
			_sprite = Sprite2D.new()
			_sprite.texture = tex
			var h := maxf(1.0, float(tex.get_height()))
			var sc := 168.0 / h
			_base_scale = Vector2(sc, sc)
			_sprite.scale = _base_scale
			_sprite.offset = Vector2(0.0, -h * 0.5)
			_apply_fighter_shader(_sprite)
			_visual_root.add_child(_sprite)


func _apply_fighter_shader(target: CanvasItem) -> void:
	if _shared_fighter_shader == null:
		var sp := "res://assets/shaders/fighter_fx.gdshader"
		if ResourceLoader.exists(sp):
			_shared_fighter_shader = load(sp) as Shader
	if _shared_fighter_shader == null:
		return
	if _fx_mat == null:
		_fx_mat = ShaderMaterial.new()
		_fx_mat.shader = _shared_fighter_shader
	var rim: Color = ARENA_RIM_COLORS.get(GameData.arena_id, Color(1.0, 0.84, 0.50))
	var rim_str := 0.52
	if skin_idx > 0 and skin_idx < GameData.SKIN_DATA.size():
		var sd: Dictionary = GameData.SKIN_DATA[skin_idx]
		if float(sd.get("rim_str", 0.0)) > 0.01:
			rim = sd["rim"]
			rim_str = float(sd["rim_str"])
	var acol: Color = AWAKEN_COLORS.get(fighter_id, Color(1.0, 0.82, 0.22))
	_fx_mat.set_shader_parameter("rim_color", rim)
	_fx_mat.set_shader_parameter("rim_strength", rim_str)
	_fx_mat.set_shader_parameter("aura_color", acol)
	_fx_mat.set_shader_parameter("flash_amount", 0.0)
	_fx_mat.set_shader_parameter("aura_amount", 0.0)
	_fx_mat.set_shader_parameter("bind_amount", 0.0)
	target.material = _fx_mat


func _sync_fighter_shader_uniforms() -> void:
	if _fx_mat == null:
		return
	_fx_mat.set_shader_parameter("flash_amount", 1.0 if _flash_timer > 0.0 else 0.0)
	_fx_mat.set_shader_parameter("aura_amount", 0.92 if (is_awakened and not is_ko) else 0.0)
	_fx_mat.set_shader_parameter("bind_amount", 1.0 if _bind_timer > 0.0 else 0.0)


func _current_frame_tex() -> Texture2D:
	if _use_sheet_anim and _anim_sprite != null and _anim_sprite.sprite_frames != null:
		var anim_name: StringName = _anim_sprite.animation
		if _anim_sprite.sprite_frames.has_animation(anim_name):
			var fc := _anim_sprite.sprite_frames.get_frame_count(anim_name)
			if fc > 0:
				var fidx := clampi(_anim_sprite.frame, 0, fc - 1)
				return _anim_sprite.sprite_frames.get_frame_texture(anim_name, fidx)
	return _sprite_tex


func _trail_color() -> Color:
	return ELEMENT_TRAIL_COLORS.get(fighter_id, data.get("accent", Color(1.0, 0.8, 0.3)))


func _try_build_arashi_sheet() -> bool:
	return _try_build_sheet_for("res://assets/sprites/arashi_frames/", "atk_17.png")


func _try_build_takeshi_sheet() -> bool:
	# Kept only as fallback if atk_01.png is missing; uses normalized 220x220 idle frame so scale always matches!
	var base := "res://assets/sprites/takeshi_frames/"
	var idle_path := base + "idle_norm.png"
	if not ResourceLoader.exists(base + "run_01.png") or not ResourceLoader.exists(idle_path):
		return false
	return _try_build_sheet_for(base, "atk_01.png")


func _try_build_sheet_for(base: String, block_file: String) -> bool:
	if not ResourceLoader.exists(base + "atk_01.png"):
		return false
	var sf := SpriteFrames.new()
	sf.remove_animation("default")

	# idle: rock-solid fighting stance (no random arm swinging!)
	sf.add_animation("idle")
	sf.set_animation_speed("idle", 1.0)
	sf.set_animation_loop("idle", true)
	sf.add_frame("idle", load(base + "atk_01.png") as Texture2D)

	# run: full 30-frame ninja run cycle locked at 30 FPS! (falls back gracefully if missing)
	sf.add_animation("run")
	sf.set_animation_speed("run", 30.0)
	sf.set_animation_loop("run", true)
	var run_added := 0
	for i in range(1, 31):
		var p := base + ("run_%02d.png" % i)
		if ResourceLoader.exists(p):
			sf.add_frame("run", load(p) as Texture2D)
			run_added += 1
	if run_added == 0:
		sf.add_frame("run", load(base + "atk_01.png") as Texture2D)

	# Clean, deliberate 3-frame normal attacks per fighter (zero wild flailing!)
	var curated_attacks := {
		"arashi": {"punch1": [2, 4, 1], "punch2": [6, 8, 10], "punch3": [23, 25, 27]},
		"kuro": {"punch1": [2, 6, 8], "punch2": [12, 13, 19], "punch3": [15, 17, 19]},
		"takeshi": {"punch1": [2, 4, 1], "punch2": [6, 8, 10], "punch3": [14, 16, 18]},
		"enma": {"punch1": [2, 3, 1], "punch2": [6, 8, 10], "punch3": [12, 13, 19]},
		"rei": {"punch1": [1, 3, 5], "punch2": [5, 7, 8], "punch3": [19, 20, 22]},
		"kazan": {"punch1": [1, 6, 5], "punch2": [24, 25, 30], "punch3": [17, 18, 20]},
		"hinoko": {"punch1": [2, 3, 1], "punch2": [6, 8, 10], "punch3": [15, 27, 29]},
		"raiden": {"punch1": [1, 4, 6], "punch2": [13, 14, 16], "punch3": [25, 27, 26]},
		"kairo": {"punch1": [1, 3, 1], "punch2": [11, 13, 14], "punch3": [26, 28, 29]},
		"kenjin": {"punch1": [2, 3, 1], "punch2": [4, 7, 10], "punch3": [25, 27, 28]},
		"goken": {"punch1": [2, 4, 6], "punch2": [7, 8, 9], "punch3": [19, 20, 29]},
		"shiroi": {"punch1": [2, 4, 1], "punch2": [7, 8, 10], "punch3": [17, 15, 16]},
	}
	var combos: Dictionary = curated_attacks.get(fighter_id, {"punch1": [2, 4, 1], "punch2": [6, 8, 10], "punch3": [23, 25, 27]})
	for cname in combos.keys():
		sf.add_animation(cname)
		sf.set_animation_speed(cname, 9.0)
		sf.set_animation_loop(cname, false)
		var frames_list: Array = combos[cname]
		for fi in frames_list:
			var p := base + ("atk_%02d.png" % int(fi))
			if ResourceLoader.exists(p):
				sf.add_frame(cname, load(p) as Texture2D)

	# heavy: clean 2-frame hold (windup -> powerful extended strike)
	sf.add_animation("heavy_hold")
	sf.set_animation_speed("heavy_hold", 7.0)
	sf.set_animation_loop("heavy_hold", false)
	var h_list: Array = combos["punch3"]
	for hi in [h_list[0], h_list[1]]:
		var hp_path := base + ("atk_%02d.png" % int(hi))
		if ResourceLoader.exists(hp_path):
			sf.add_frame("heavy_hold", load(hp_path) as Texture2D)

	# block: guard stance
	sf.add_animation("block")
	sf.set_animation_speed("block", 8.0)
	sf.set_animation_loop("block", true)
	var bpath := base + block_file
	sf.add_frame("block", load(bpath if ResourceLoader.exists(bpath) else base + "atk_01.png") as Texture2D)

	# throw: real 6-frame shuriken throw when available
	if ResourceLoader.exists(base + "throw_01.png"):
		sf.add_animation("throw")
		sf.set_animation_speed("throw", 18.0)
		sf.set_animation_loop("throw", false)
		for i in range(1, 7):
			var tp := base + ("throw_%02d.png" % i)
			if ResourceLoader.exists(tp):
				sf.add_frame("throw", load(tp) as Texture2D)

	# dash: high-lean ninja sprint frames
	sf.add_animation("dash")
	sf.set_animation_speed("dash", 30.0)
	sf.set_animation_loop("dash", true)
	var dash_added := 0
	for i in [4, 5, 6, 7]:
		var dp := base + ("run_%02d.png" % i)
		if ResourceLoader.exists(dp):
			sf.add_frame("dash", load(dp) as Texture2D)
			dash_added += 1
	if dash_added == 0:
		sf.add_frame("dash", load(base + "atk_24.png") as Texture2D)

	# jump: mid-air stride / high kick frames (replaced automatically if extra_07..12 exist!)
	sf.add_animation("jump")
	sf.set_animation_speed("jump", 12.0)
	sf.set_animation_loop("jump", true)
	if ResourceLoader.exists(base + "run_08.png"):
		sf.add_frame("jump", load(base + "run_08.png") as Texture2D)
	if ResourceLoader.exists(base + "run_19.png"):
		sf.add_frame("jump", load(base + "run_19.png") as Texture2D)
	if sf.get_frame_count("jump") == 0:
		sf.add_frame("jump", load(base + "atk_17.png") as Texture2D)

	# Hướng 2: Optional 6x5 extra poses sheet (idle breathing, jump up/apex/fall, block, hit, ko, skid, victory)
	_has_extra_sheet = ResourceLoader.exists(base + "extra_01.png") and ResourceLoader.exists(base + "extra_22.png")
	if _has_extra_sheet:
		var extra_defs := {
			"idle_ex": {"range": [1, 6], "fps": 7.0, "loop": true},
			"jump_up": {"range": [7, 9], "fps": 12.0, "loop": false},
			"jump_apex": {"range": [10, 10], "fps": 1.0, "loop": true},
			"jump_fall": {"range": [11, 12], "fps": 8.0, "loop": true},
			"block_ex": {"range": [13, 14], "fps": 6.0, "loop": true},
			"hit_ex": {"range": [15, 17], "fps": 12.0, "loop": false},
			"ko_ex": {"range": [19, 22], "fps": 10.0, "loop": false},
			"skid_ex": {"range": [25, 26], "fps": 8.0, "loop": true},
			"victory_ex": {"range": [29, 30], "fps": 5.0, "loop": true},
		}
		for ename in extra_defs.keys():
			var ed: Dictionary = extra_defs[ename]
			sf.add_animation(ename)
			sf.set_animation_speed(ename, float(ed["fps"]))
			sf.set_animation_loop(ename, bool(ed["loop"]))
			var er: Array = ed["range"]
			for ei in range(er[0], er[1] + 1):
				var ep := base + ("extra_%02d.png" % ei)
				if ResourceLoader.exists(ep):
					sf.add_frame(ename, load(ep) as Texture2D)

	_anim_sprite = AnimatedSprite2D.new()
	_anim_sprite.sprite_frames = sf
	var sc := 180.0 / 220.0
	_base_scale = Vector2(sc, sc)
	_anim_sprite.scale = _base_scale
	_anim_sprite.position = Vector2(0.0, -90.0)
	_anim_sprite.play("idle_ex" if _has_extra_sheet else "idle")
	_apply_fighter_shader(_anim_sprite)
	_visual_root.add_child(_anim_sprite)
	_sprite_tex = load(base + "atk_01.png") as Texture2D
	_use_sheet_anim = true
	return true


func set_skill_pose(frame_file: String, dur: float, alpha: float = 1.0, extra_y: float = 0.0) -> void:
	_skill_alpha = alpha
	_skill_extra_y = extra_y
	if _anim_sprite == null or not _use_sheet_anim:
		_skill_override_timer = maxf(_skill_override_timer, dur)
		return
	var aname := "sk_" + frame_file.replace(".png", "")
	var sf := _anim_sprite.sprite_frames
	if not sf.has_animation(aname):
		var p := "res://assets/sprites/%s_frames/%s" % [fighter_id, frame_file]
		if not ResourceLoader.exists(p):
			return
		sf.add_animation(aname)
		sf.set_animation_speed(aname, 1.0)
		sf.set_animation_loop(aname, true)
		sf.add_frame(aname, load(p) as Texture2D)
	_skill_override_anim = aname
	_skill_override_timer = dur
	_pose = "cast"
	_pose_timer = maxf(_pose_timer, dur)


func set_skill_alpha(alpha: float) -> void:
	_skill_alpha = alpha


func play_skill_spin(dur: float, turns: float = 1.0) -> void:
	var target := TAU * turns * facing
	_skill_spin_rad = 0.0
	var tw := create_tween()
	tw.tween_property(self, "_skill_spin_rad", target, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _skill_spin_rad = 0.0)


func _update_sheet_anim() -> void:
	if not _use_sheet_anim or _anim_sprite == null:
		return
	var target_anim := "idle_ex" if _has_extra_sheet else "idle"
	var rot := _lean_angle + _skill_spin_rad
	var pos_x := _block_recoil_x
	var pos_y := -90.0 + _skill_extra_y
	if _skill_override_timer > 0.0 and _skill_override_anim != "" and _anim_sprite.sprite_frames.has_animation(_skill_override_anim):
		target_anim = _skill_override_anim
	else:
		match _pose:
			"idle":
				target_anim = "idle_ex" if _has_extra_sheet else "idle"
			"skid":
				target_anim = "skid_ex" if _has_extra_sheet else "idle"
			"run":
				target_anim = "run"
			"dash":
				target_anim = "dash"
			"jump", "jump_up":
				target_anim = "jump_up" if _has_extra_sheet else "jump"
			"jump_apex":
				target_anim = "jump_apex" if _has_extra_sheet else "jump"
			"jump_fall":
				target_anim = "jump_fall" if _has_extra_sheet else "jump"
			"attack":
				target_anim = "punch1" if _combo_step == 1 else "punch2"
			"kick":
				target_anim = "punch3"
			"heavy":
				target_anim = "heavy_hold" if _anim_sprite.sprite_frames.has_animation("heavy_hold") else "punch3"
			"cast":
				target_anim = "punch2"
			"throw":
				target_anim = "throw" if _anim_sprite.sprite_frames.has_animation("throw") else "punch2"
			"block":
				target_anim = "block_ex" if _has_extra_sheet else "block"
			"hit":
				if _has_extra_sheet:
					target_anim = "hit_ex"
					rot = -0.05 * facing
				else:
					target_anim = "idle"
					rot = -0.22 * facing
				if _hit_shake_t > 0.0:
					pos_x += sin(_anim_t * 68.0) * 6.5
			"ko":
				if _has_extra_sheet:
					target_anim = "ko_ex"
					rot = 0.0
					pos_y = -88.0
				else:
					target_anim = "idle"
					rot = -1.45 * facing
					pos_y = -28.0
			"victory":
				target_anim = "victory_ex" if _has_extra_sheet else "idle"
				rot = 0.0

	if _anim_sprite.animation != target_anim:
		_anim_sprite.play(target_anim)
	_anim_sprite.flip_h = facing < 0.0
	_anim_sprite.rotation = rot
	var breath := (1.0 + sin(_anim_t * 4.2) * 0.014) if (_pose == "idle" and not _has_extra_sheet and _skill_override_timer <= 0.0) else 1.0
	var sx := _base_scale.x * _squash.x * _turn_whip
	var sy := _base_scale.y * _squash.y * breath
	_anim_sprite.scale = Vector2(sx, sy)
	var foot_offset := (1.0 - _squash.y * breath) * 90.0
	_anim_sprite.position = Vector2(pos_x, pos_y + foot_offset)
	_sync_fighter_shader_uniforms()
	if _fx_mat != null:
		_anim_sprite.modulate = Color(_skin_tint.r, _skin_tint.g, _skin_tint.b, _skill_alpha)
	else:
		var base_mod := Color(2.4, 2.2, 2.2) if _flash_timer > 0.0 else (Color(0.65, 1.0, 0.62) if _bind_timer > 0.0 else _skin_tint)
		_anim_sprite.modulate = Color(base_mod.r, base_mod.g, base_mod.b, _skill_alpha)


func _make_rig_part(path: String, pivot_px: Vector2) -> Node2D:
	var node := Node2D.new()
	node.position = pivot_px - Vector2(90.0, 280.0)
	if ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		if tex:
			var sp := Sprite2D.new()
			sp.texture = tex
			sp.centered = false
			sp.position = -pivot_px
			node.add_child(sp)
	return node


func _try_build_arashi_rig() -> bool:
	var base := "res://assets/sprites/arashi_rig/"
	if not ResourceLoader.exists(base + "torso.png"):
		return false
	_rig_active = true
	var sc := 178.0 / 280.0
	_base_scale = Vector2(sc, sc)
	_sprite_tex = load(data.get("sprite", "")) as Texture2D

	_rig_pivot = Node2D.new()
	_rig_pivot.scale = _base_scale
	_visual_root.add_child(_rig_pivot)

	# Hướng 3: True Godot Skeleton2D + Bone2D articulated hierarchy!
	_skel = Skeleton2D.new()
	_rig_pivot.add_child(_skel)

	_bone_hip = Bone2D.new()
	_bone_hip.name = "Hip"
	_bone_hip.set_autocalculate_length_and_angle(false)
	_bone_hip.set_length(64.0)
	_bone_hip.position = Vector2(0.0, -128.0) # Matches pivot (90, 152) relative to ground (90, 280)
	_bone_hip.rest = _bone_hip.transform
	_skel.add_child(_bone_hip)

	_bone_leg_back = Bone2D.new()
	_bone_leg_back.name = "LegBack"
	_bone_leg_back.set_autocalculate_length_and_angle(false)
	_bone_leg_back.set_length(124.0)
	_bone_leg_back.position = Vector2(-20.0, 4.0)
	_bone_leg_back.rest = _bone_leg_back.transform
	_bone_hip.add_child(_bone_leg_back)
	var sp_lb := Sprite2D.new()
	sp_lb.texture = load(base + "leg_back.png") as Texture2D
	sp_lb.centered = false
	sp_lb.position = Vector2(-70.0, -156.0)
	_bone_leg_back.add_child(sp_lb)

	_bone_leg_front = Bone2D.new()
	_bone_leg_front.name = "LegFront"
	_bone_leg_front.set_autocalculate_length_and_angle(false)
	_bone_leg_front.set_length(120.0)
	_bone_leg_front.position = Vector2(12.0, 4.0)
	_bone_leg_front.rest = _bone_leg_front.transform
	_bone_hip.add_child(_bone_leg_front)
	var sp_lf := Sprite2D.new()
	sp_lf.texture = load(base + "leg_front.png") as Texture2D
	sp_lf.centered = false
	sp_lf.position = Vector2(-102.0, -156.0)
	_bone_leg_front.add_child(sp_lf)

	_bone_torso = Bone2D.new()
	_bone_torso.name = "Torso"
	_bone_torso.set_autocalculate_length_and_angle(false)
	_bone_torso.set_length(96.0)
	_bone_torso.position = Vector2(0.0, 0.0)
	_bone_torso.rest = _bone_torso.transform
	_bone_hip.add_child(_bone_torso)
	_rig_torso = Sprite2D.new()
	_rig_torso.texture = load(base + "torso.png") as Texture2D
	_rig_torso.centered = false
	_rig_torso.position = Vector2(-90.0, -152.0)
	_bone_torso.add_child(_rig_torso)

	_bone_arm_near = Bone2D.new()
	_bone_arm_near.name = "ArmNear"
	_bone_arm_near.set_autocalculate_length_and_angle(false)
	_bone_arm_near.set_length(64.0)
	_bone_arm_near.position = Vector2(-8.0, -68.0)
	_bone_arm_near.rest = _bone_arm_near.transform
	_bone_torso.add_child(_bone_arm_near)
	if ResourceLoader.exists(base + "arm_near.png"):
		var sp_an := Sprite2D.new()
		sp_an.texture = load(base + "arm_near.png") as Texture2D
		sp_an.centered = false
		sp_an.position = Vector2(-82.0, -84.0)
		_bone_arm_near.add_child(sp_an)

	_bone_arm_front = Bone2D.new()
	_bone_arm_front.name = "ArmFront"
	_bone_arm_front.set_autocalculate_length_and_angle(false)
	_bone_arm_front.set_length(64.0)
	_bone_arm_front.position = Vector2(32.0, -70.0)
	_bone_arm_front.rest = _bone_arm_front.transform
	_bone_torso.add_child(_bone_arm_front)
	var sp_af := Sprite2D.new()
	sp_af.texture = load(base + "arm_front.png") as Texture2D
	sp_af.centered = false
	sp_af.position = Vector2(-122.0, -82.0)
	_bone_arm_front.add_child(sp_af)

	return true


func _update_rig_anim() -> void:
	if not _rig_active or _rig_pivot == null or _bone_hip == null:
		return
	var sx := _base_scale.x * facing * _squash.x * _turn_whip
	var sy := _base_scale.y * _squash.y
	var bob_y := 0.0
	var torso_rot := 0.0
	var lb_rot := 0.0
	var lf_rot := 0.0
	var af_rot := 0.0
	var an_rot := 0.0
	var blend := 0.28 # Smooth organic bone blending!

	match _pose:
		"idle", "skid":
			var b := sin(_anim_t * 4.8)
			bob_y = b * 3.2
			torso_rot = b * 0.03 + _lean_angle * 0.5
			af_rot = b * 0.12 - 0.10
			an_rot = -b * 0.10 + 0.08
			lb_rot = 0.12 + b * 0.03
			lf_rot = -0.14 - b * 0.03
		"run":
			var s := sin(_anim_t * 17.5)
			var c := cos(_anim_t * 17.5)
			lb_rot = s * 0.78
			lf_rot = -s * 0.78
			af_rot = -s * 0.72 - 0.24
			an_rot = s * 0.62 - 0.18
			torso_rot = 0.24 + c * 0.04
			bob_y = -absf(s) * 7.5
		"dash":
			torso_rot = 0.42
			lb_rot = 0.88
			lf_rot = -0.36
			af_rot = -1.05
			an_rot = -0.82
		"jump", "jump_up":
			lb_rot = 0.62
			lf_rot = -0.52
			af_rot = -0.68
			an_rot = 0.35
			torso_rot = 0.08
		"jump_apex":
			lb_rot = 0.42
			lf_rot = 0.22
			af_rot = -0.45
			an_rot = -0.25
		"jump_fall":
			lb_rot = -0.24
			lf_rot = 0.38
			af_rot = -0.95
			an_rot = -0.78
			torso_rot = -0.06
		"attack":
			torso_rot = 0.20
			af_rot = -0.92 if _combo_step == 1 else -0.52
			an_rot = 0.38 if _combo_step == 1 else -0.88
			lf_rot = -0.28
			lb_rot = 0.34
			blend = 0.48
		"heavy":
			torso_rot = 0.32
			af_rot = -1.12
			an_rot = 0.45
			lf_rot = -0.38
			lb_rot = 0.46
			blend = 0.52
		"kick":
			torso_rot = -0.24
			lf_rot = -1.32
			lb_rot = 0.20
			af_rot = -0.38
			an_rot = 0.42
			blend = 0.5
		"cast", "throw":
			torso_rot = 0.14
			af_rot = -0.76
			an_rot = -0.52
			bob_y = -4.0
		"block":
			torso_rot = -0.10
			af_rot = -1.14
			an_rot = -1.06
			lb_rot = 0.26
			lf_rot = -0.22
			bob_y = 8.0
		"hit":
			torso_rot = -0.32
			af_rot = 0.56
			an_rot = 0.42
			lf_rot = 0.38
			bob_y = 6.0
			blend = 0.55
		"ko":
			torso_rot = -1.48
			bob_y = 32.0
			af_rot = 0.65
			an_rot = 0.45

	_rig_pivot.scale = Vector2(sx, sy)
	_rig_pivot.position = Vector2(_block_recoil_x + (sin(_anim_t * 68.0) * 6.5 if _hit_shake_t > 0.0 else 0.0), 0.0)
	_bone_hip.position.y = lerpf(_bone_hip.position.y, -128.0 + bob_y, blend)
	_bone_torso.rotation = lerpf(_bone_torso.rotation, torso_rot, blend)
	_bone_leg_back.rotation = lerpf(_bone_leg_back.rotation, lb_rot, blend)
	_bone_leg_front.rotation = lerpf(_bone_leg_front.rotation, lf_rot, blend)
	_bone_arm_front.rotation = lerpf(_bone_arm_front.rotation, af_rot, blend)
	_bone_arm_near.rotation = lerpf(_bone_arm_near.rotation, an_rot, blend)

	var mod := Color(2.4, 2.2, 2.2) if _flash_timer > 0.0 else (Color(0.65, 1.0, 0.62) if _bind_timer > 0.0 else _skin_tint)
	_rig_pivot.modulate = mod


func reset_for_round(spawn_x: float, hp_ratio: float = 1.0) -> void:
	global_position = Vector2(spawn_x, ground_y)
	velocity = Vector2.ZERO
	hp = clampf(roundf(max_hp * hp_ratio), 1.0, max_hp)
	energy = max_energy
	is_ko = false
	is_blocking = false
	is_dashing = false
	is_victory = false
	is_awakened = false
	_awaken_used = false
	_sub_cd = 0.0
	_cancel_window = 0.0
	_telegraph_timer = 0.0
	_active_reach = 0.0
	cutin_frozen = false
	_delayed_hit_seq += 1
	_dash_timer = 0.0
	_hitstun_timer = 0.0
	_action_lock = 0.0
	_afterimage_t = 0.0
	_bind_timer = 0.0
	_invuln_timer = 0.0
	_counter_timer = 0.0
	_infinity_timer = 0.0
	_flash_timer = 0.0
	_block_held_time = 0.0
	_was_on_ground = true
	_air_hits_left = 2
	_can_chain_cancel = false
	_buffer_action = ""
	_buffer_timer = 0.0
	_combo_step = 0
	_combo_reset = 0.0
	_hit_combo = 0
	_hit_combo_fade = 0.0
	_attack_hold_time = 0.0
	_attack_holding = false
	_p2_prev_keys.clear()
	_pose = "idle"
	_pose_timer = 0.0
	_squash = Vector2.ONE
	_turn_whip = 1.0
	_prev_facing = 1.0 if slot == 1 else -1.0
	_lean_angle = 0.0
	_hit_shake_t = 0.0
	_block_recoil_x = 0.0
	_run_dust_t = 0.0
	_prev_vy = 0.0
	_skid_timer = 0.0
	_skill_override_anim = ""
	_skill_override_timer = 0.0
	_skill_alpha = 1.0
	_skill_spin_rad = 0.0
	_skill_extra_y = 0.0
	facing = 1.0 if slot == 1 else -1.0
	for i in 4:
		_skill_cd[i] = 0.0
		emit_signal("skill_cd_changed", slot, i, 0.0, float(data["skills"][i]["cd"]))
	emit_signal("combo_changed", slot, 0)
	emit_signal("awakening_changed", slot, false)
	emit_signal("sub_status_changed", slot, 0.0, energy >= SUB_ENERGY_COST)
	_emit_stats()


func reset_training_meters() -> void:
	hp = max_hp
	energy = max_energy
	ult_pct = 100.0
	_bind_timer = 0.0
	_hitstun_timer = 0.0
	_sub_cd = 0.0
	_cancel_window = 0.0
	for i in 4:
		_skill_cd[i] = 0.0
		emit_signal("skill_cd_changed", slot, i, 0.0, float(data["skills"][i]["cd"]))
	emit_signal("sub_status_changed", slot, 0.0, true)
	_emit_stats()


func set_cutin_freeze(active: bool) -> void:
	cutin_frozen = active


func _p2_just_pressed(keycode: int) -> bool:
	var now := Input.is_key_pressed(keycode)
	var prev := bool(_p2_prev_keys.get(keycode, false))
	_p2_prev_keys[keycode] = now
	return now and not prev


func _p2_just_pressed_joy(device_id: int, btn: int) -> bool:
	var key := 100000 + device_id * 100 + btn
	var now := Input.is_joy_button_pressed(device_id, btn)
	var prev := bool(_p2_prev_keys.get(key, false))
	_p2_prev_keys[key] = now
	return now and not prev


func play_victory_pose() -> void:
	is_victory = true
	is_blocking = false
	is_dashing = false
	_pose = "victory"
	_squash = Vector2(0.90, 1.14)
	ShinobiVFX.spawn_ring_burst(get_parent(), global_position + Vector2(0, -18), data["accent"], 120.0, 0.42)


func _set_buffer(action: String) -> void:
	_buffer_action = action
	_buffer_timer = INPUT_BUFFER_SEC


func _physics_process(delta: float) -> void:
	if cutin_frozen:
		queue_redraw()
		return
	if _time_stop_timer > 0.0:
		_time_stop_timer -= delta
		if _anim_sprite != null:
			_anim_sprite.pause()
			_anim_sprite.modulate = Color(0.68, 0.62, 0.88)
		if _time_stop_timer <= 0.0 and _anim_sprite != null:
			_anim_sprite.play()
			_anim_sprite.modulate = Color.WHITE
		queue_redraw()
		return
	if _anim_sprite != null:
		_anim_sprite.modulate = _anim_sprite.modulate.lerp(Color.WHITE, minf(1.0, 12.0 * delta))
	_anim_t += delta
	_update_timers(delta)

	if is_ko:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		_apply_vertical(delta)
		global_position += velocity * delta
		global_position.y = minf(global_position.y, ground_y)
		_pose = "ko"
		queue_redraw()
		return

	if is_victory:
		velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
		_apply_vertical(delta)
		global_position += velocity * delta
		global_position.y = minf(global_position.y, ground_y)
		_squash = _squash.lerp(Vector2.ONE, minf(1.0, 10.0 * delta))
		_turn_whip = lerpf(_turn_whip, 1.0, minf(1.0, 18.0 * delta))
		_lean_angle = lerpf(_lean_angle, 0.0, minf(1.0, 12.0 * delta))
		_pose = "victory"
		queue_redraw()
		return

	if is_training_dummy:
		hp = minf(max_hp, hp + 14.0 * delta)
		energy = max_energy

	var move_dir := 0.0
	var want_jump := false
	var want_block := false
	var want_dash := false
	var want_attack := false
	var want_skill := -1

	if controls_enabled and is_training_dummy and (GameData.dummy_auto_block or GameData.dummy_auto_parry):
		want_block = is_instance_valid(opponent) and absf(opponent.global_position.x - global_position.x) < 260.0
	elif controls_enabled and not is_training_dummy:
		if is_ai:
			var ai_cmd := _compute_ai(delta)
			move_dir = ai_cmd["move"]
			want_jump = ai_cmd["jump"]
			want_block = ai_cmd["block"]
			want_dash = ai_cmd["dash"]
			want_attack = ai_cmd["attack"]
			want_skill = ai_cmd["skill"]
		elif slot == 1:
			move_dir = Input.get_axis("move_left", "move_right")
			var joy_x := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
			if absf(joy_x) > 0.25:
				move_dir = clampf(joy_x, -1.0, 1.0)
			if Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT):
				move_dir = -1.0
			elif Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT):
				move_dir = 1.0
			want_jump = Input.is_action_just_pressed("jump") or _p2_just_pressed_joy(0, JOY_BUTTON_A)
			want_block = Input.is_action_pressed("block") or Input.is_joy_button_pressed(0, JOY_BUTTON_Y)
			want_dash = Input.is_action_just_pressed("dash") or _p2_just_pressed_joy(0, JOY_BUTTON_B)
			want_attack = _read_p1_attack(delta) or _p2_just_pressed_joy(0, JOY_BUTTON_X)
			if Input.is_action_just_pressed("skill_z") or _p2_just_pressed_joy(0, JOY_BUTTON_LEFT_SHOULDER):
				want_skill = 1
			elif Input.is_action_just_pressed("skill_x") or _p2_just_pressed_joy(0, JOY_BUTTON_RIGHT_SHOULDER):
				want_skill = 2
			elif Input.is_action_just_pressed("skill_c") or _p2_just_pressed_joy(0, JOY_BUTTON_DPAD_UP):
				want_skill = 3
			elif Input.is_action_just_pressed("skill_r") or _p2_just_pressed_joy(0, JOY_BUTTON_DPAD_DOWN):
				want_skill = 4
		else:
			# Local P2 keyboard & Gamepad (Device 1) controls (Laptop H/U/I/O/P/L or Numpad 0..5!)
			if Input.is_key_pressed(KEY_LEFT):
				move_dir -= 1.0
			if Input.is_key_pressed(KEY_RIGHT):
				move_dir += 1.0
			var j2_x := Input.get_joy_axis(1, JOY_AXIS_LEFT_X)
			if absf(j2_x) > 0.25:
				move_dir = clampf(j2_x, -1.0, 1.0)
			if Input.is_joy_button_pressed(1, JOY_BUTTON_DPAD_LEFT):
				move_dir = -1.0
			elif Input.is_joy_button_pressed(1, JOY_BUTTON_DPAD_RIGHT):
				move_dir = 1.0
			want_jump = _p2_just_pressed(KEY_UP) or _p2_just_pressed_joy(1, JOY_BUTTON_A)
			want_block = Input.is_key_pressed(KEY_DOWN) or Input.is_joy_button_pressed(1, JOY_BUTTON_Y)
			want_dash = _p2_just_pressed(KEY_KP_0) or _p2_just_pressed(KEY_H) or _p2_just_pressed_joy(1, JOY_BUTTON_B)
			want_attack = _p2_just_pressed(KEY_KP_1) or _p2_just_pressed(KEY_U) or _p2_just_pressed_joy(1, JOY_BUTTON_X)
			if _p2_just_pressed(KEY_KP_2) or _p2_just_pressed(KEY_I) or _p2_just_pressed_joy(1, JOY_BUTTON_LEFT_SHOULDER):
				want_skill = 1
			elif _p2_just_pressed(KEY_KP_3) or _p2_just_pressed(KEY_O) or _p2_just_pressed_joy(1, JOY_BUTTON_RIGHT_SHOULDER):
				want_skill = 2
			elif _p2_just_pressed(KEY_KP_4) or _p2_just_pressed(KEY_P) or _p2_just_pressed_joy(1, JOY_BUTTON_DPAD_UP):
				want_skill = 3
			elif _p2_just_pressed(KEY_KP_5) or _p2_just_pressed(KEY_L) or _p2_just_pressed_joy(1, JOY_BUTTON_DPAD_DOWN):
				want_skill = 4

	# Store input buffer so fast combos never drop at 30 FPS!
	if not is_ai and not is_training_dummy:
		if want_skill == 4:
			_set_buffer("ult")
		elif want_skill >= 1 and want_skill <= 3:
			_set_buffer("skill_%d" % want_skill)
		elif want_dash:
			_set_buffer("dash")
		elif want_jump:
			_set_buffer("jump")
		elif want_attack:
			_set_buffer("attack")

	# Consume buffered input right as action lock clears OR during an active hit-confirm cancel window!
	var buf_can_cancel := _can_chain_cancel and _cancel_window > 0.0 and _pose in ["attack", "heavy", "kick"]
	if _hitstun_timer <= 0.0 and _bind_timer <= 0.0 and _buffer_timer > 0.0 and _buffer_action != "" and (_action_lock <= 0.0 or buf_can_cancel):
		match _buffer_action:
			"ult":
				if ult_pct >= 100.0:
					want_skill = 4
					_buffer_action = ""
			"skill_1", "skill_2", "skill_3":
				var si := int(_buffer_action.substr(6, 1))
				if _skill_cd[si] <= 0.0 and energy >= float(data["skills"][si].get("cost", 15.0)):
					want_skill = si
					_buffer_action = ""
			"dash":
				if _skill_cd[0] <= 0.0:
					want_dash = true
					_buffer_action = ""
			"jump":
				if is_on_ground() and (_action_lock <= 0.0 or (buf_can_cancel and _combo_step >= 1)):
					want_jump = true
					_buffer_action = ""
			"attack":
				if _action_lock <= 0.0 or (buf_can_cancel and (_combo_step < 3 or (not is_on_ground() and _air_hits_left > 0))):
					want_attack = true
					_buffer_action = ""

	# Turn around when running backward; auto-face opponent when standing or attacking
	if not is_dashing and _hitstun_timer <= 0.0:
		if absf(move_dir) > 0.1 and _action_lock <= 0.0 and not want_block:
			facing = 1.0 if move_dir > 0.0 else -1.0
		elif is_instance_valid(opponent) and (_action_lock > 0.0 or want_attack or want_skill > 0 or want_block):
			var dx := opponent.global_position.x - global_position.x
			if absf(dx) > 10.0:
				facing = 1.0 if dx >= 0.0 else -1.0

	# Smooth turnaround whip & skid dust when flipping 180 degrees at speed!
	if facing != _prev_facing:
		_prev_facing = facing
		_turn_whip = 0.56
		if is_on_ground() and absf(velocity.x) > 150.0:
			_skid_timer = 0.16
			ShinobiVFX.spawn_dust_puff(get_parent(), global_position, -facing, 4)

	# Elastic spring recovery for physics animation feel (Hướng 1!)
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, 14.0 * delta))
	_turn_whip = lerpf(_turn_whip, 1.0, minf(1.0, 18.0 * delta))
	_block_recoil_x = move_toward(_block_recoil_x, 0.0, 85.0 * delta)
	var target_lean := clampf(velocity.x / 320.0, -1.0, 1.0) * 0.08 * (1.0 if is_on_ground() else 0.4)
	if _skid_timer > 0.0:
		_skid_timer -= delta
		target_lean = -facing * 0.12
	_lean_angle = lerpf(_lean_angle, target_lean, minf(1.0, 12.0 * delta))

	if _bind_timer > 0.0 or _hitstun_timer > 0.0:
		# Kawarimi / Substitution escape when stunned!
		if want_dash and _try_substitution():
			pass
		elif _bind_timer > 0.0:
			velocity.x = 0.0
			is_blocking = false
			_block_held_time = 0.0
		else:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			is_blocking = false
			_block_held_time = 0.0
			_pose = "hit"
	elif is_dashing:
		velocity.x = facing * 640.0
		velocity.y = 0.0
		_afterimage_t -= delta
		if _afterimage_t <= 0.0:
			_afterimage_t = 0.032
			ShinobiVFX.spawn_afterimage(get_parent(), global_position, _trail_color(), facing, _current_frame_tex(), _base_scale)
		_pose = "dash"
	else:
		var was_blocking := is_blocking
		var can_cancel := _can_chain_cancel and _cancel_window > 0.0 and _pose in ["attack", "heavy", "kick"]
		is_blocking = want_block and is_on_ground() and _action_lock <= 0.0
		if is_blocking:
			_block_held_time = (_block_held_time + delta) if was_blocking else 0.0
			velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
			_pose = "block"
		else:
			_block_held_time = 0.0
			var awaken_spd := 1.12 if is_awakened else 1.0
			var speed: float = float(data["speed"]) * 0.85 * awaken_spd * (0.48 if _action_lock > 0.0 else 1.0)
			velocity.x = move_toward(velocity.x, move_dir * speed, 3100.0 * delta)
			if want_jump and is_on_ground() and (_action_lock <= 0.0 or can_cancel):
				if can_cancel:
					ShinobiVFX.spawn_afterimage(get_parent(), global_position, _trail_color(), facing, _current_frame_tex(), _base_scale)
					_cancel_window = 0.0
					_can_chain_cancel = false
					_action_lock = 0.0
				velocity.y = float(data["jump_vel"]) * 1.04
				_squash = Vector2(0.76, 1.26)
				AudioManager.play_sfx("jump", 0.08, 0.90)
				ShinobiVFX.spawn_dust_puff(get_parent(), global_position, facing, 4)
			if want_dash and _skill_cd[0] <= 0.0 and (_action_lock <= 0.0 or can_cancel):
				if can_cancel:
					ShinobiVFX.spawn_ring_burst(get_parent(), global_position + Vector2(0, -76), _trail_color(), 52.0, 0.14)
					_cancel_window = 0.0
					_can_chain_cancel = false
					_action_lock = 0.0
				_squash = Vector2(1.26, 0.78)
				ShinobiVFX.spawn_dust_puff(get_parent(), global_position, facing, 5)
				_do_dash()
			elif want_skill == 4 and ult_pct >= 100.0 and (_action_lock <= 0.0 or can_cancel):
				if can_cancel:
					ShinobiVFX.spawn_afterimage(get_parent(), global_position, _trail_color(), facing, _current_frame_tex(), _base_scale)
					ShinobiVFX.spawn_ring_burst(get_parent(), global_position + Vector2(0, -76), Color(1.0, 0.88, 0.24), 78.0, 0.22)
					AudioManager.play_sfx("ui_select", 0.04, 0.82)
				_cancel_window = 0.0
				_can_chain_cancel = false
				_squash = Vector2(1.16, 0.86)
				_do_ultimate()
			elif want_skill >= 1 and want_skill <= 3 and (_action_lock <= 0.0 or can_cancel):
				if can_cancel:
					ShinobiVFX.spawn_afterimage(get_parent(), global_position, _trail_color(), facing, _current_frame_tex(), _base_scale)
					ShinobiVFX.spawn_ring_burst(get_parent(), global_position + Vector2(0, -76), _trail_color(), 62.0, 0.18)
					AudioManager.play_sfx("ui_select", 0.06, 0.72)
				_cancel_window = 0.0
				_can_chain_cancel = false
				_squash = Vector2(1.14, 0.88)
				_try_skill(want_skill)
			elif want_attack and (_action_lock <= 0.0 or (can_cancel and (_combo_step < 3 or (not is_on_ground() and _air_hits_left > 0)))):
				if not is_on_ground() and _air_hits_left > 0:
					_cancel_window = 0.0
					_can_chain_cancel = false
					_do_air_attack()
				elif is_on_ground():
					_cancel_window = 0.0
					_can_chain_cancel = false
					_do_normal_attack(false)

	_prev_vy = velocity.y
	_apply_vertical(delta)
	global_position += velocity * delta

	# Landing detection + velocity-scaled squash + dust + SFX
	var on_ground_now := global_position.y >= ground_y
	if on_ground_now:
		if not _was_on_ground:
			var impact := clampf(absf(_prev_vy) / 680.0, 0.35, 1.0)
			_squash = Vector2(1.0 + 0.24 * impact, 1.0 - 0.20 * impact)
			AudioManager.play_sfx("land", 0.1, 0.65 + 0.3 * impact)
			ShinobiVFX.spawn_dust_puff(get_parent(), Vector2(global_position.x, ground_y), facing, 4 + int(impact * 3))
			_air_hits_left = 2
		global_position.y = ground_y
		velocity.y = 0.0
	_was_on_ground = on_ground_now

	# Footstep dust synced to sprint stride!
	if on_ground_now and absf(velocity.x) > 190.0 and _pose == "run":
		_run_dust_t -= delta
		if _run_dust_t <= 0.0:
			_run_dust_t = 0.18
			ShinobiVFX.spawn_dust_puff(get_parent(), global_position, facing, 1)

	# Pushbox separation so fighters never overlap on the exact same pixel
	if is_instance_valid(opponent) and not opponent.is_ko and not is_dashing and not opponent.is_dashing:
		var dy := absf(opponent.global_position.y - global_position.y)
		if dy < 92.0:
			var dx := global_position.x - opponent.global_position.x
			var dist := absf(dx)
			if dist < PUSHBOX_MIN_DIST:
				var push_dir := (1.0 if dx > 0.0 else -1.0) if dist > 0.5 else (1.0 if slot == 2 else -1.0)
				var overlap := (PUSHBOX_MIN_DIST - dist) * 0.5
				global_position.x += push_dir * overlap
				opponent.global_position.x -= push_dir * overlap
				opponent.global_position.x = clampf(opponent.global_position.x, -GROUND_LIMIT_X, GROUND_LIMIT_X)

	# Corner wall-bounce spark when knocked into arena edge
	if absf(global_position.x) >= GROUND_LIMIT_X and _hitstun_timer > 0.0 and absf(velocity.x) > 120.0:
		var wall_sign := 1.0 if global_position.x > 0.0 else -1.0
		velocity.x = -wall_sign * 145.0
		ShinobiVFX.spawn_corner_spark(get_parent(), Vector2(wall_sign * GROUND_LIMIT_X, global_position.y - 58.0), wall_sign)
		AudioManager.play_sfx("land", 0.12, 0.9)
		emit_signal("request_shake", 5.0, 0.12)
	global_position.x = clampf(global_position.x, -GROUND_LIMIT_X, GROUND_LIMIT_X)

	if _pose_timer <= 0.0 and _hitstun_timer <= 0.0 and not is_dashing and not is_blocking:
		if not is_on_ground():
			if velocity.y < -150.0:
				_pose = "jump_up"
			elif velocity.y > 150.0:
				_pose = "jump_fall"
			else:
				_pose = "jump_apex"
		elif _skid_timer > 0.0:
			_pose = "skid"
		elif absf(velocity.x) > 30.0:
			_pose = "run"
		else:
			_pose = "idle"

	queue_redraw()


func _read_p1_attack(delta: float) -> bool:
	var key_or_touch := Input.is_action_pressed("attack")
	var mouse_ok := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and get_viewport().gui_get_hovered_control() == null
	var pressed := key_or_touch or mouse_ok

	if pressed:
		if not _attack_holding:
			_attack_holding = true
			_attack_hold_time = 0.0
			return true
		_attack_hold_time += delta
		if _attack_hold_time >= 0.42 and _action_lock <= 0.0:
			_attack_hold_time = 0.0
			_do_normal_attack(true)
			return false
	else:
		_attack_holding = false
		_attack_hold_time = 0.0
	return false


func is_on_ground() -> bool:
	return global_position.y >= ground_y - 2.0


func _apply_vertical(delta: float) -> void:
	if not is_on_ground() and not is_dashing:
		velocity.y += GRAVITY * delta


func _update_timers(delta: float) -> void:
	if _dash_timer > 0.0:
		_dash_timer -= delta
		if _dash_timer <= 0.0:
			is_dashing = false
	if _hitstun_timer > 0.0:
		_hitstun_timer -= delta
	if _time_stop_timer > 0.0:
		_time_stop_timer = maxf(0.0, _time_stop_timer - delta)
	if _action_lock > 0.0:
		_action_lock -= delta
	if _pose_timer > 0.0:
		_pose_timer -= delta
	if _skill_override_timer > 0.0:
		_skill_override_timer -= delta
		if _skill_override_timer <= 0.0:
			_skill_override_anim = ""
			_skill_alpha = 1.0
			_skill_extra_y = 0.0
	if _flash_timer > 0.0:
		_flash_timer -= delta
	if _hit_shake_t > 0.0:
		_hit_shake_t -= delta
	if _bind_timer > 0.0:
		_bind_timer -= delta
	if _invuln_timer > 0.0:
		_invuln_timer -= delta
	if _counter_timer > 0.0:
		_counter_timer -= delta
	if _infinity_timer > 0.0:
		_infinity_timer -= delta
	if _cancel_window > 0.0:
		_cancel_window -= delta
		if _cancel_window <= 0.0:
			_can_chain_cancel = false
	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
	if _pose_timer <= 0.0:
		_active_reach = 0.0
	if _sub_cd > 0.0:
		_sub_cd = maxf(0.0, _sub_cd - delta * (3.5 if GameData.mode == GameData.GameMode.TRAINING else 1.0))
	if _buffer_timer > 0.0:
		_buffer_timer -= delta
		if _buffer_timer <= 0.0:
			_buffer_action = ""
	if _combo_reset > 0.0:
		_combo_reset -= delta
		if _combo_reset <= 0.0:
			_combo_step = 0
	if _hit_combo_fade > 0.0:
		_hit_combo_fade -= delta
		if _hit_combo_fade <= 0.0 and _hit_combo > 0:
			_hit_combo = 0
			emit_signal("combo_changed", slot, 0)

	var training_fast := GameData.mode == GameData.GameMode.TRAINING
	for i in 4:
		if _skill_cd[i] > 0.0:
			var rate := 4.5 if training_fast else 1.0
			_skill_cd[i] = maxf(0.0, _skill_cd[i] - delta * rate)
			emit_signal("skill_cd_changed", slot, i, _skill_cd[i], float(data["skills"][i]["cd"]))

	var regen := 28.0 if training_fast else (7.2 if is_awakened else 5.0)
	energy = minf(max_energy, energy + regen * delta)
	if is_awakened and not is_ko:
		_awaken_wisp_t -= delta
		if _awaken_wisp_t <= 0.0:
			_awaken_wisp_t = 0.16
			var acol: Color = AWAKEN_COLORS.get(fighter_id, Color(1.0, 0.82, 0.22))
			var wisp := Polygon2D.new()
			wisp.polygon = PackedVector2Array([Vector2(0, -9), Vector2(5, 0), Vector2(0, 9), Vector2(-5, 0)])
			wisp.color = Color(acol.r, acol.g, acol.b, 0.72)
			wisp.material = ShinobiVFX._make_add_mat()
			wisp.global_position = global_position + Vector2(randf_range(-34, 34), randf_range(-20, -6))
			wisp.z_index = 14
			get_parent().add_child(wisp)
			var wtw := wisp.create_tween().set_parallel(true)
			wtw.tween_property(wisp, "global_position:y", wisp.global_position.y - randf_range(75, 130), 0.48)
			wtw.tween_property(wisp, "modulate:a", 0.0, 0.48)
			wtw.chain().tween_callback(wisp.queue_free)
	if training_fast and slot == 1:
		ult_pct = minf(100.0, ult_pct + 20.0 * delta)
	_hud_emit_t -= delta
	if _hud_emit_t <= 0.0:
		_hud_emit_t = 0.065 # ~15 Hz passive HUD update (zero per-frame UI churn!)
		emit_signal("sub_status_changed", slot, _sub_cd, _sub_cd <= 0.0 and energy >= SUB_ENERGY_COST)
		_emit_stats()


func _emit_stats() -> void:
	emit_signal("stats_changed", slot, hp, max_hp, energy, max_energy, ult_pct)


func _compute_ai(delta: float) -> Dictionary:
	var out := {"move": 0.0, "jump": false, "block": false, "dash": false, "attack": false, "skill": -1}
	if not is_instance_valid(opponent) or opponent.is_ko:
		return out

	_ai_think_t -= delta
	var dx := opponent.global_position.x - global_position.x
	var dist := absf(dx)
	var dir := 1.0 if dx >= 0.0 else -1.0

	# Personality tuning per fighter (deliberate tactical duel, no skill spam!)
	var pref_dist := 105.0
	var skill_rate := 0.08
	match fighter_id:
		"kuro":
			pref_dist = 95.0
			skill_rate = 0.11
		"takeshi":
			pref_dist = 205.0
			skill_rate = 0.10
		"enma":
			pref_dist = 155.0
			skill_rate = 0.10

	# Smart projectile evasion on Medium/Hard AI
	if ai_difficulty >= 1:
		for node in get_tree().get_nodes_in_group("projectiles"):
			if not is_instance_valid(node) or node.owner_fighter == self:
				continue
			var pdx: float = global_position.x - node.global_position.x
			if absf(pdx) < 210.0 and signf(node.velocity.x) == signf(pdx):
				if is_on_ground() and randf() < (0.12 + ai_difficulty * 0.14):
					out["jump"] = true
				elif randf() < (0.28 + ai_difficulty * 0.2):
					out["block"] = true

	if _ai_think_t <= 0.0:
		_ai_think_t = lerpf(0.48, 0.26, float(ai_difficulty) / 2.0) + randf_range(0.0, 0.12)
		_ai_block = false
		var block_chance := (0.28 + ai_difficulty * 0.18) + (0.14 if fighter_id == "enma" else 0.0)
		if dist < 138.0 and opponent._action_lock > 0.0 and randf() < block_chance:
			_ai_block = true
		elif dist > pref_dist:
			_ai_move_dir = dir
		elif fighter_id == "takeshi" and dist < 140.0 and randf() < 0.45:
			_ai_move_dir = -dir
		else:
			_ai_move_dir = 0.0 if randf() < 0.52 else -dir

		if dist > 250.0 and _skill_cd[0] <= 0.0 and randf() < (0.2 + ai_difficulty * 0.16):
			out["dash"] = true
		if dist > 180.0 and dist < 440.0 and randf() < (0.12 + ai_difficulty * 0.12):
			out["jump"] = true

	out["move"] = _ai_move_dir
	if not out["block"]:
		out["block"] = _ai_block

	# AI attempts Kawarimi / Substitution escape on Medium/Hard when stuck in combo!
	if (_hitstun_timer > 0.0 or _bind_timer > 0.0) and _sub_cd <= 0.0 and energy >= SUB_ENERGY_COST and ai_difficulty >= 1:
		if randf() < (0.04 + ai_difficulty * 0.05):
			out["dash"] = true
			return out

	if ult_pct >= 100.0 and dist < 380.0 and randf() < (0.35 + ai_difficulty * 0.25):
		out["skill"] = 4
	elif dist < 120.0:
		if _action_lock <= 0.0 and _hitstun_timer <= 0.0 and _bind_timer <= 0.0 and opponent.is_blocking and ai_difficulty >= 1 and randf() < 0.24:
			# AI tries Guard-Break heavy strike!
			_do_normal_attack(true)
		elif randf() < (0.26 + ai_difficulty * 0.16):
			out["attack"] = true
	elif dist >= 120.0 and dist < 400.0:
		var pick := randi_range(1, 3)
		if fighter_id == "takeshi" and opponent._bind_timer <= 0.0 and _skill_cd[1] <= 0.0 and energy >= 20.0 and randf() < 0.30:
			pick = 1
		if fighter_id == "kuro" and dist > 210.0 and _skill_cd[1] <= 0.0 and energy >= 18.0 and randf() < 0.30:
			pick = 1
		if _skill_cd[pick] <= 0.0 and energy >= float(data["skills"][pick]["cost"]) and randf() < (skill_rate + ai_difficulty * 0.06):
			out["skill"] = pick

	return out


func _try_substitution() -> bool:
	if _sub_cd > 0.0 or energy < SUB_ENERGY_COST or is_ko:
		return false
	energy -= SUB_ENERGY_COST
	_sub_cd = SUB_COOLDOWN_SEC
	_hitstun_timer = 0.0
	_bind_timer = 0.0
	_action_lock = 0.08
	_invuln_timer = 0.38
	is_blocking = false
	_block_held_time = 0.0
	velocity = Vector2.ZERO

	var old_pos := global_position
	var escape_map := {
		"kuro": {"sfx": "lightning", "label": "THUẤN THÂN!", "col": Color(0.36, 0.76, 1.0)},
		"takeshi": {"sfx": "wood", "label": "MỘC ẢNH!", "col": Color(0.42, 0.94, 0.48)},
		"enma": {"sfx": "fire", "label": "HỎA ẢNH!", "col": Color(1.0, 0.46, 0.18)},
		"rei": {"sfx": "void_hum", "label": "VÔ HẠN!", "col": Color(0.68, 0.44, 1.0)},
		"kazan": {"sfx": "katana_slash", "label": "HUYẾT ẢNH!", "col": Color(0.98, 0.24, 0.28)},
		"hinoko": {"sfx": "water_whoosh", "label": "THỦY ẢNH!", "col": Color(0.24, 0.88, 1.0)},
		"raiden": {"sfx": "thunder_charge", "label": "LÔI THIỂM!", "col": Color(1.0, 0.90, 0.24)},
		"kairo": {"sfx": "ki_charge", "label": "VÂN ẢNH!", "col": Color(0.96, 0.96, 1.0)},
		"kenjin": {"sfx": "katana_slash", "label": "PHONG ẢNH!", "col": Color(0.32, 0.94, 0.56)},
		"goken": {"sfx": "ki_charge", "label": "THUẤN DI!", "col": Color(0.84, 0.96, 1.0)},
		"shiroi": {"sfx": "katana_slash", "label": "THUẤN BỘ!", "col": Color(0.98, 0.22, 0.28)},
		"yamiro": {"sfx": "void_hum", "label": "ẢNH BỘ!", "col": Color(0.62, 0.34, 1.0)},
		"buzan": {"sfx": "katana_slash", "label": "HUYẾT BỘ!", "col": Color(0.98, 0.24, 0.20)},
		"hayan": {"sfx": "woosh", "label": "CƠ ĐỘNG!", "col": Color(0.34, 0.96, 0.82)},
		"haruto": {"sfx": "lightning", "label": "BỨT TỐC!", "col": Color(0.24, 0.96, 0.68)},
		"hanlin": {"sfx": "katana_slash", "label": "NGỰ KIẾM!", "col": Color(0.28, 0.96, 0.72)},
		"tieulam": {"sfx": "thunder_charge", "label": "LÔI ĐỘN!", "col": Color(0.96, 0.24, 0.34)},
		"tangvu": {"sfx": "wood", "label": "QUỶ ẢNH!", "col": Color(0.28, 0.74, 1.0)},
		"kienton": {"sfx": "katana_slash", "label": "KIM QUANG!", "col": Color(1.0, 0.88, 0.28)},
		"hoshi": {"sfx": "ki_charge", "label": "BÌNH TĨNH!", "col": Color(1.0, 0.86, 0.24)},
		"ruka": {"sfx": "thunder_charge", "label": "THẦN TỐC!", "col": Color(0.38, 0.92, 1.0)},
		"seiro": {"sfx": "void_hum", "label": "TINH LINH!", "col": Color(0.76, 0.38, 1.0)},
		"aurelia": {"sfx": "katana_slash", "label": "PHONG VƯƠNG!", "col": Color(1.0, 0.90, 0.34)},
	}
	# ONLY Arashi (Naruto) turns into a wooden decoy log (Kawarimi)!
	if fighter_id == "arashi":
		AudioManager.play_sfx("sub_log", 0.06, 1.0)
		ShinobiVFX.spawn_substitution_log(get_parent(), old_pos, facing)
	else:
		var esc: Dictionary = escape_map.get(fighter_id, {"sfx": "dash", "label": "NÉ TRÁNH!", "col": data["accent"]})
		AudioManager.play_sfx(str(esc["sfx"]), 0.06, 1.05)
		ShinobiVFX.spawn_element_dash(get_parent(), fighter_id, old_pos, -facing, data["accent"])
		ShinobiVFX.spawn_afterimage(get_parent(), old_pos, esc["col"], facing, _sprite_tex, _base_scale)
	if is_instance_valid(opponent):
		var behind_dir := -1.0 if opponent.facing >= 0.0 else 1.0
		var tx := opponent.global_position.x + behind_dir * 116.0
		if absf(tx) > GROUND_LIMIT_X - 20.0:
			tx = opponent.global_position.x - behind_dir * 116.0
		global_position.x = clampf(tx, -GROUND_LIMIT_X, GROUND_LIMIT_X)
		facing = 1.0 if opponent.global_position.x >= global_position.x else -1.0
	if fighter_id == "arashi":
		ShinobiVFX.spawn_smoke_poof(get_parent(), global_position + Vector2(0, -56), 0.78)
		ShinobiVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -134), "THẾ THÂN!", Color(0.62, 1.0, 0.72), true)
	else:
		var esc2: Dictionary = escape_map.get(fighter_id, {"label": "NÉ TRÁNH!", "col": data["accent"]})
		ShinobiVFX.spawn_element_dash(get_parent(), fighter_id, global_position, facing, data["accent"])
		ShinobiVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -134), str(esc2["label"]), esc2["col"], true)
	var skey := "p1_subs" if slot == 1 else "p2_subs"
	GameData.match_stats[skey] = int(GameData.match_stats.get(skey, 0)) + 1
	emit_signal("sub_status_changed", slot, _sub_cd, false)
	emit_signal("request_shake", 4.5, 0.12)
	_emit_stats()
	return true


func _trigger_awakening() -> void:
	if _awaken_used or is_training_dummy or is_ko:
		return
	_awaken_used = true
	is_awakened = true
	var acol: Color = AWAKEN_COLORS.get(fighter_id, Color(1.0, 0.82, 0.22))
	AudioManager.play_sfx("awaken", 0.02, 1.05)
	ShinobiVFX.spawn_awakening_burst(get_parent(), global_position, acol)
	ShinobiVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -150), "THỨC TỈNH!", acol.lightened(0.28), true)
	emit_signal("awakening_changed", slot, true)
	emit_signal("request_speedlines", 0.72, acol, 0.34)
	emit_signal("request_shake", 10.0, 0.28)
	emit_signal("request_hitstop", 0.06)


func _do_dash() -> void:
	is_dashing = true
	_dash_timer = 0.20
	_invuln_timer = 0.24
	var dcd := float(data["skills"][0]["cd"])
	_skill_cd[0] = dcd
	emit_signal("skill_cd_changed", slot, 0, _skill_cd[0], dcd)
	var dash_sfx := "dash"
	match fighter_id:
		"kuro":
			dash_sfx = "lightning"
		"raiden", "ruka", "tieulam":
			dash_sfx = "thunder_charge"
		"enma", "buzan":
			dash_sfx = "fire"
		"kazan", "kenjin", "shiroi", "hayan", "hanlin", "kienton", "aurelia":
			dash_sfx = "katana_slash"
		"hinoko":
			dash_sfx = "water_whoosh"
		"rei", "yamiro", "seiro":
			dash_sfx = "void_hum"
		"goken", "kairo", "haruto", "hoshi":
			dash_sfx = "ki_charge"
		"takeshi", "tangvu":
			dash_sfx = "wood"
		"arashi":
			dash_sfx = "woosh"
	AudioManager.play_sfx(dash_sfx, 0.08, 1.0)
	ShinobiVFX.spawn_element_dash(get_parent(), fighter_id, global_position, facing, data["accent"])
	ShinobiVFX.spawn_afterimage(get_parent(), global_position, _trail_color(), facing, _current_frame_tex(), _base_scale)


func _do_air_attack() -> void:
	_air_hits_left = maxi(0, _air_hits_left - 1)
	_action_lock = 0.19
	_pose = "kick" if _air_hits_left == 0 else "attack"
	_pose_timer = 0.24
	velocity.x = facing * (290.0 if _air_hits_left == 1 else 240.0)
	velocity.y = minf(velocity.y, -210.0)
	AudioManager.play_sfx("woosh", 0.1, 1.02 if _air_hits_left == 0 else 0.94)
	_melee_check(118.0, 4.8 if _air_hits_left == 1 else 6.2, Vector2(140.0, -280.0 if _air_hits_left == 1 else -190.0), data["accent"], false)


func _do_normal_attack(is_heavy_break: bool) -> void:
	_combo_step = (_combo_step % 3) + 1
	_combo_reset = 0.92
	_action_lock = 0.38 if is_heavy_break else (0.24 if _combo_step == 1 else (0.26 if _combo_step == 2 else 0.30))
	_pose = "heavy" if is_heavy_break else ("kick" if _combo_step == 3 else "attack")
	_pose_timer = 0.40 if is_heavy_break else (0.28 if _combo_step < 3 else 0.34)
	_squash = Vector2(1.28, 0.82) if is_heavy_break else Vector2(1.18, 0.88)
	var step_lunge := 175.0 if is_heavy_break else (128.0 if _combo_step == 1 else (142.0 if _combo_step == 2 else 170.0))
	velocity.x = facing * step_lunge
	AudioManager.play_sfx("woosh", 0.1, 1.04 if is_heavy_break else (0.88 + float(_combo_step) * 0.08))

	var col: Color = Color(1.0, 0.82, 0.24) if is_heavy_break else data["accent"]
	if is_heavy_break:
		_telegraph_timer = 0.28
		ShinobiVFX.spawn_telegraph_flash(get_parent(), global_position + Vector2(facing * 18.0, -142.0), Color(1.0, 0.82, 0.18))
	if not _use_sheet_anim:
		ShinobiVFX.spawn_slash_arc(
			get_parent(),
			global_position + Vector2(facing * 52.0, -76.0),
			facing,
			col,
			96.0 if is_heavy_break else 72.0,
			-20.0 if _combo_step == 1 else (18.0 if _combo_step == 2 else 0.0)
		)
	var dmg := 9.0 if is_heavy_break else (4.0 if _combo_step == 1 else (4.5 if _combo_step == 2 else 6.5))
	var kb := Vector2(260.0, -320.0) if is_heavy_break else (Vector2(185.0, -490.0) if _combo_step == 3 else (Vector2(92.0, -45.0) if _combo_step == 1 else Vector2(108.0, -65.0)))
	_melee_check(128.0 if is_heavy_break else 118.0, dmg, kb, col, is_heavy_break)


func _delayed_melee_check(delay: float, reach: float, dmg: float, kb: Vector2, col: Color, breaks_guard: bool) -> void:
	var seq := _delayed_hit_seq
	get_tree().create_timer(delay, false, false, true).timeout.connect(func() -> void:
		if not is_instance_valid(self) or is_ko or cutin_frozen or seq != _delayed_hit_seq:
			return
		_melee_check(reach, dmg, kb, col, breaks_guard)
	)


func _try_skill(idx: int) -> void:
	var sk: Dictionary = data["skills"][idx]
	var cost: float = float(sk.get("cost", 15.0))
	if _skill_cd[idx] > 0.0 or energy < cost:
		return

	energy -= cost
	_skill_cd[idx] = float(sk["cd"])
	emit_signal("skill_cd_changed", slot, idx, _skill_cd[idx], float(sk["cd"]))
	_emit_stats()

	var s_type: String = sk["type"]
	var dmg: float = float(sk.get("dmg", 14.0))
	var col: Color = sk["color"]

	_action_lock = 0.42
	_pose = "cast"
	_pose_timer = 0.38
	if idx == 3:
		_telegraph_timer = 0.30
		ShinobiVFX.spawn_telegraph_flash(get_parent(), global_position + Vector2(facing * 18.0, -148.0), Color(1.0, 0.32, 0.22))

	if SignatureSkills.execute_skill(self, s_type, dmg, col):
		return

	match s_type:
		"projectile":
			if fighter_id == "arashi":
				_pose = "throw"
				_pose_timer = 0.34
				_action_lock = 0.30
				var tseq := _delayed_hit_seq
				# Launch 3 sleek steel shurikens right as the arm whips forward!
				get_tree().create_timer(0.14, false, false, true).timeout.connect(func() -> void:
					if not is_instance_valid(self) or is_ko or cutin_frozen or tseq != _delayed_hit_seq:
						return
					AudioManager.play_sfx("shuriken", 0.08, 0.95)
					for vy in [-70.0, 0.0, 70.0]:
						var proj_a := ShinobiProjectile.new()
						proj_a.setup(self, global_position + Vector2(facing * 62.0, -82.0), Vector2(facing * 720.0, vy), dmg * 0.55, Vector2(180.0, -100.0), col, 18.0, 26.0, false)
						get_parent().add_child(proj_a)
				)
			elif fighter_id == "takeshi":
				AudioManager.play_sfx("wood", 0.08, 1.0)
				ShinobiVFX.spawn_takeshi_dragon(get_parent(), global_position, facing, 1.08)
				_delayed_melee_check(0.14, 280.0, dmg, Vector2(360.0, -220.0), col, false)
			elif fighter_id == "enma":
				var proj_e := ShinobiProjectile.new()
				proj_e.setup(self, global_position + Vector2(facing * 58.0, -76.0), Vector2(facing * 690.0, 0.0), dmg, Vector2(280.0, -160.0), col, 32.0, 0.0, true)
				get_parent().add_child(proj_e)
				AudioManager.play_sfx("fire", 0.07, 1.0)
				ShinobiVFX.spawn_enma_fireburst(get_parent(), global_position, facing, 0.72)
			else:
				var proj_vfx := {
					"rei": {"p": "res://assets/vfx/rei/blue", "sc": 0.68, "sfx": "dash", "r": 28.0, "spd": 670.0, "gb": false},
					"kazan": {"p": "res://assets/vfx/kazan/dismantle", "sc": 0.72, "sfx": "woosh", "r": 30.0, "spd": 760.0, "gb": false},
					"hinoko": {"p": "res://assets/vfx/hinoko/wheel", "sc": 0.72, "sfx": "dash", "r": 30.0, "spd": 700.0, "gb": false},
					"kairo": {"p": "res://assets/vfx/kairo/bajrang", "sc": 0.76, "sfx": "woosh", "r": 32.0, "spd": 710.0, "gb": true},
					"kenjin": {"p": "res://assets/vfx/dash/wind", "sc": 0.74, "sfx": "woosh", "r": 28.0, "spd": 740.0, "gb": false},
					"goken": {"p": "res://assets/vfx/dash/silver", "sc": 0.68, "sfx": "dash", "r": 26.0, "spd": 760.0, "gb": false},
					"shiroi": {"p": "res://assets/vfx/shiroi/getsuga", "sc": 0.78, "sfx": "woosh", "r": 34.0, "spd": 750.0, "gb": false},
				}
				var pv: Dictionary = proj_vfx.get(fighter_id, {"p": "", "sc": 0.70, "sfx": "shuriken", "r": 24.0, "spd": 690.0, "gb": false})
				var proj := ShinobiProjectile.new()
				proj.setup(self, global_position + Vector2(facing * 62.0, -78.0), Vector2(facing * float(pv["spd"]), 0.0), dmg, Vector2(280.0, -160.0), col, float(pv["r"]), 0.0, bool(pv["gb"]))
				if str(pv["p"]) != "":
					proj.set_vfx(str(pv["p"]), float(pv["sc"]), 20.0, true)
				get_parent().add_child(proj)
				AudioManager.play_sfx(str(pv["sfx"]), 0.08, 0.96)
				ShinobiVFX.spawn_element_dash(get_parent(), fighter_id, global_position + Vector2(facing * 24.0, 0.0), facing, col)
		"blink":
			var blink_sfx := "lightning" if fighter_id in ["kuro", "raiden"] else ("fire" if fighter_id == "enma" else "dash")
			AudioManager.play_sfx(blink_sfx, 0.08, 0.96)
			if is_instance_valid(opponent):
				var target_x := clampf(opponent.global_position.x - facing * 64.0, -GROUND_LIMIT_X, GROUND_LIMIT_X)
				if fighter_id == "kuro":
					ShinobiVFX.spawn_kuro_blink(get_parent(), global_position, 1.0)
					ShinobiVFX.spawn_afterimage(get_parent(), global_position, col, facing, _sprite_tex, _base_scale)
					global_position.x = target_x
					facing = 1.0 if opponent.global_position.x >= global_position.x else -1.0
					ShinobiVFX.spawn_kuro_blink(get_parent(), global_position, 1.15)
				elif fighter_id == "enma":
					ShinobiVFX.spawn_crimson_eye_flash(get_parent(), global_position)
					ShinobiVFX.spawn_afterimage(get_parent(), global_position, col, facing, _sprite_tex, _base_scale)
					global_position.x = target_x
					facing = 1.0 if opponent.global_position.x >= global_position.x else -1.0
					ShinobiVFX.spawn_enma_susanoo(get_parent(), global_position, facing, 0.72)
				else:
					ShinobiVFX.spawn_element_dash(get_parent(), fighter_id, global_position, facing, col)
					ShinobiVFX.spawn_afterimage(get_parent(), global_position, col, facing, _sprite_tex, _base_scale)
					global_position.x = target_x
					facing = 1.0 if opponent.global_position.x >= global_position.x else -1.0
					match fighter_id:
						"rei":
							ShinobiVFX.spawn_rei_blue(get_parent(), global_position, facing, 0.85)
						"raiden":
							ShinobiVFX.spawn_dash_burst(get_parent(), "lightning", global_position + Vector2(facing * 32.0, -78.0), facing, 0.98)
						"goken":
							ShinobiVFX.spawn_dash_burst(get_parent(), "silver", global_position + Vector2(facing * 32.0, -78.0), facing, 0.96)
						"shiroi":
							ShinobiVFX.spawn_shiroi_getsuga(get_parent(), global_position, facing, 0.88)
						_:
							ShinobiVFX.spawn_element_dash(get_parent(), fighter_id, global_position, facing, col)
				_melee_check(145.0, dmg, Vector2(280.0, -190.0), col, false)
		"rush":
			velocity.x = facing * 680.0
			if fighter_id == "arashi":
				AudioManager.play_sfx("smoke", 0.08, 1.0)
				ShinobiVFX.spawn_shadow_clone_rush(get_parent(), global_position, facing, _sprite_tex, _base_scale, col)
				ShinobiVFX.spawn_speed_streaks(get_parent(), global_position, facing, col, 8)
				_delayed_melee_check(0.08, 220.0, dmg, Vector2(360.0, -240.0), col, false)
			elif fighter_id == "kuro":
				_pose = "kick"
				_pose_timer = 0.36
				AudioManager.play_sfx("woosh", 0.08, 1.05)
				ShinobiVFX.spawn_afterimage(get_parent(), global_position, col, facing, _sprite_tex, _base_scale)
				ShinobiVFX.spawn_kuro_slash(get_parent(), global_position, facing, 1.15, false)
				var kseq := _delayed_hit_seq
				get_tree().create_timer(0.11, false, false, true).timeout.connect(func() -> void:
					if is_instance_valid(self) and not is_ko and not cutin_frozen and kseq == _delayed_hit_seq:
						ShinobiVFX.spawn_kuro_slash(get_parent(), global_position, facing, 1.25, true)
				)
				_melee_check(195.0, dmg, Vector2(330.0, -220.0), col, false)
			elif fighter_id == "kazan":
				AudioManager.play_sfx("woosh", 0.08, 1.05)
				ShinobiVFX.spawn_element_dash(get_parent(), fighter_id, global_position, facing, col)
				ShinobiVFX.spawn_kazan_dismantle(get_parent(), global_position, facing, 1.02)
				var kzseq := _delayed_hit_seq
				get_tree().create_timer(0.11, false, false, true).timeout.connect(func() -> void:
					if is_instance_valid(self) and not is_ko and not cutin_frozen and kzseq == _delayed_hit_seq:
						ShinobiVFX.spawn_kazan_dismantle(get_parent(), global_position + Vector2(facing * 42.0, -14.0), facing, 1.18)
				)
				_melee_check(205.0, dmg, Vector2(340.0, -220.0), col, false)
			elif fighter_id == "hinoko":
				AudioManager.play_sfx("dash", 0.08, 1.02)
				ShinobiVFX.spawn_element_dash(get_parent(), fighter_id, global_position, facing, col)
				ShinobiVFX.spawn_hinoko_wheel(get_parent(), global_position, facing, 1.02)
				_melee_check(195.0, dmg, Vector2(320.0, -220.0), col, false)
			elif fighter_id == "raiden":
				AudioManager.play_sfx("lightning", 0.08, 1.08)
				ShinobiVFX.spawn_dash_burst(get_parent(), "lightning", global_position + Vector2(facing * 24.0, -78.0), facing, 1.04)
				var rdseq := _delayed_hit_seq
				get_tree().create_timer(0.10, false, false, true).timeout.connect(func() -> void:
					if is_instance_valid(self) and not is_ko and not cutin_frozen and rdseq == _delayed_hit_seq:
						ShinobiVFX.spawn_dash_burst(get_parent(), "lightning", global_position + Vector2(facing * 64.0, -78.0), facing, 1.14)
				)
				_melee_check(215.0, dmg, Vector2(330.0, -220.0), col, false)
			elif fighter_id == "kairo":
				AudioManager.play_sfx("smoke", 0.08, 1.02)
				ShinobiVFX.spawn_element_dash(get_parent(), fighter_id, global_position, facing, col)
				ShinobiVFX.spawn_kairo_bajrang(get_parent(), global_position, facing, 0.88)
				_melee_check(200.0, dmg, Vector2(340.0, -220.0), col, false)
			elif fighter_id == "kenjin":
				AudioManager.play_sfx("woosh", 0.08, 1.06)
				ShinobiVFX.spawn_element_dash(get_parent(), fighter_id, global_position, facing, col)
				ShinobiVFX.spawn_kenjin_asura(get_parent(), global_position, facing, 0.96)
				_melee_check(205.0, dmg, Vector2(340.0, -220.0), col, false)
			else:
				AudioManager.play_sfx("dash", 0.08, 1.0)
				ShinobiVFX.spawn_element_dash(get_parent(), fighter_id, global_position, facing, col)
				ShinobiVFX.spawn_afterimage(get_parent(), global_position, col, facing, _sprite_tex, _base_scale)
				ShinobiVFX.spawn_dust_puff(get_parent(), global_position, facing, 6)
				_melee_check(165.0, dmg, Vector2(310.0, -210.0), col, false)
		"orb_burst":
			match fighter_id:
				"arashi":
					AudioManager.play_sfx("wind_orb", 0.06, 1.0)
					ShinobiVFX.spawn_cyclone_sphere(get_parent(), global_position + Vector2(facing * 64.0, -66.0), facing, 82.0, col)
				"takeshi":
					AudioManager.play_sfx("wood", 0.06, 1.05)
					ShinobiVFX.spawn_takeshi_fist(get_parent(), global_position, facing, 1.15)
				"rei":
					AudioManager.play_sfx("ult_boom", 0.06, 1.1)
					ShinobiVFX.spawn_rei_red(get_parent(), global_position, facing, 1.08)
				"hinoko":
					AudioManager.play_sfx("fire", 0.06, 1.04)
					ShinobiVFX.spawn_hinoko_sundragon(get_parent(), global_position, facing, 0.96)
				"kenjin":
					AudioManager.play_sfx("wind_orb", 0.06, 1.02)
					ShinobiVFX.spawn_kenjin_twister(get_parent(), global_position, facing, 1.02)
				"goken":
					AudioManager.play_sfx("wind_orb", 0.06, 1.08)
					ShinobiVFX.spawn_goken_kame(get_parent(), global_position, facing, 1.08)
				_:
					AudioManager.play_sfx("wind_orb", 0.06, 1.0)
					ShinobiVFX.spawn_element_dash(get_parent(), fighter_id, global_position, facing, col)
			ShinobiVFX.spawn_hit_sparks(get_parent(), global_position + Vector2(facing * 64.0, -72.0), col, 14)
			_delayed_melee_check(0.10, 235.0 if fighter_id in ["goken", "kenjin", "hinoko"] else 195.0, dmg, Vector2(380.0, -290.0), col, true)
			emit_signal("request_shake", 9.0, 0.2)
		"lightning":
			if fighter_id == "kuro":
				_pose = "heavy"
				_pose_timer = 0.42
				velocity.x = facing * 520.0
				AudioManager.play_sfx("lightning", 0.07, 1.05)
				ShinobiVFX.spawn_kuro_chidori(get_parent(), global_position, facing, 1.08)
				ShinobiVFX.spawn_speed_streaks(get_parent(), global_position, facing, col, 8)
				_delayed_melee_check(0.12, 260.0, dmg, Vector2(390.0, -280.0), col, true)
			elif fighter_id == "enma":
				_pose = "heavy"
				_pose_timer = 0.44
				AudioManager.play_sfx("fire", 0.07, 1.05)
				ShinobiVFX.spawn_enma_susanoo(get_parent(), global_position, facing, 0.92)
				ShinobiVFX.spawn_enma_fireburst(get_parent(), global_position, facing, 0.95)
				_delayed_melee_check(0.12, 275.0, dmg, Vector2(400.0, -290.0), col, true)
			elif fighter_id == "kazan":
				_pose = "heavy"
				_pose_timer = 0.44
				AudioManager.play_sfx("fire", 0.07, 1.06)
				ShinobiVFX.spawn_kazan_fuga(get_parent(), global_position, facing, 1.08)
				_delayed_melee_check(0.12, 280.0, dmg, Vector2(400.0, -290.0), col, true)
			elif fighter_id == "raiden":
				_pose = "heavy"
				_pose_timer = 0.42
				velocity.x = facing * 520.0
				AudioManager.play_sfx("lightning", 0.07, 1.1)
				ShinobiVFX.spawn_dash_burst(get_parent(), "lightning", global_position + Vector2(facing * 52.0, -80.0), facing, 1.15)
				ShinobiVFX.spawn_raiden_dragon(get_parent(), global_position, facing, 0.92)
				_delayed_melee_check(0.12, 285.0, dmg, Vector2(390.0, -280.0), col, true)
			elif fighter_id == "kairo":
				_pose = "heavy"
				_pose_timer = 0.42
				AudioManager.play_sfx("lightning", 0.07, 1.08)
				var k_pos := opponent.global_position if is_instance_valid(opponent) else global_position + Vector2(facing * 180.0, 0.0)
				ShinobiVFX.spawn_dash_burst(get_parent(), "lightning", k_pos + Vector2(0.0, -140.0), facing, 1.28, 90.0)
				if is_instance_valid(opponent) and absf(opponent.global_position.x - k_pos.x) < 130.0:
					opponent.receive_hit(dmg, Vector2(facing * 240.0, -340.0), col, self, true)
			elif fighter_id == "shiroi":
				_pose = "heavy"
				_pose_timer = 0.42
				AudioManager.play_sfx("ult_boom", 0.07, 1.06)
				ShinobiVFX.spawn_shiroi_mugetsu(get_parent(), global_position, facing, 1.02)
				_delayed_melee_check(0.12, 290.0, dmg, Vector2(400.0, -290.0), col, true)
			else:
				AudioManager.play_sfx("lightning", 0.07, 1.0)
				var strike_pos := opponent.global_position if is_instance_valid(opponent) else global_position + Vector2(facing * 200.0, 0.0)
				ShinobiVFX.spawn_dash_burst(get_parent(), "lightning", strike_pos + Vector2(0.0, -140.0), facing, 1.22, 90.0)
				if is_instance_valid(opponent) and absf(opponent.global_position.x - strike_pos.x) < 120.0:
					opponent.receive_hit(dmg, Vector2(facing * 240.0, -340.0), col, self, true)
			emit_signal("request_shake", 10.0, 0.22)
		"bind":
			AudioManager.play_sfx("wood", 0.07, 1.0)
			var bpos := opponent.global_position if is_instance_valid(opponent) else global_position + Vector2(facing * 180.0, 0.0)
			if fighter_id == "takeshi":
				ShinobiVFX.spawn_takeshi_bind(get_parent(), bpos, 1.12)
			else:
				ShinobiVFX.spawn_wood_stakes(get_parent(), bpos, 5)
				ShinobiVFX.spawn_ring_burst(get_parent(), bpos + Vector2(0, -18), col, 95.0, 0.4)
			if is_instance_valid(opponent) and absf(opponent.global_position.x - global_position.x) < 380.0:
				opponent._bind_timer = 1.15
				opponent.receive_hit(dmg, Vector2(facing * 80.0, -60.0), col, self, false)
				energy = minf(max_energy, energy + 18.0)
				_emit_stats()


func _do_ultimate() -> void:
	ult_pct = 0.0
	_invuln_timer = 1.35
	_action_lock = 0.95
	_pose = "cast"
	_pose_timer = 0.95
	_emit_stats()
	AudioManager.play_sfx("cutin", 0.0, 1.0)
	emit_signal("ultimate_triggered", slot, data)
	emit_signal("request_shake", 16.0, 0.45)

	var ult_type: String = str(data["skills"][4]["type"])
	var ult_dmg: float = float(data["skills"][4]["dmg"])
	var col: Color = data["accent"]
	var sec: Color = data["secondary"]
	var useq := _delayed_hit_seq

	get_tree().create_timer(0.68, false, false, true).timeout.connect(func() -> void:
		if not is_instance_valid(self) or is_ko or useq != _delayed_hit_seq:
			return
		AudioManager.play_sfx("ult_boom", 0.04, 1.1)
		ShinobiVFX.spawn_ground_decal(get_parent(), Vector2(global_position.x + facing * 140.0, ground_y), col, 1.45)
		emit_signal("request_camera_zoom", 0.14, 1.05)
		if SignatureSkills.execute_ultimate(self, ult_type, ult_dmg, col, sec):
			emit_signal("request_hitstop", 0.085)
			emit_signal("request_shake", 18.0, 0.35)
			return
		ShinobiVFX.spawn_fighter_ultimate(get_parent(), fighter_id, global_position, facing, col, sec)
		if not _use_sheet_anim:
			ShinobiVFX.spawn_ring_burst(get_parent(), global_position + Vector2(facing * 140.0, -45.0), col, 185.0, 0.42)
			ShinobiVFX.spawn_hit_sparks(get_parent(), global_position + Vector2(facing * 165.0, -62.0), col, 22)
		if is_instance_valid(opponent) and not opponent.is_ko:
			if absf(opponent.global_position.x - global_position.x) < 460.0:
				opponent.receive_hit(ult_dmg, Vector2(facing * 460.0, -390.0), col, self, true)
		emit_signal("request_hitstop", 0.085)
		emit_signal("request_shake", 18.0, 0.35)
	)


func _melee_check(reach: float, dmg: float, kb: Vector2, col: Color, breaks_guard: bool) -> void:
	_active_reach = reach
	if not is_instance_valid(opponent) or opponent.is_ko or opponent.cutin_frozen:
		return
	var dx := opponent.global_position.x - global_position.x
	var dy := absf(opponent.global_position.y - global_position.y)
	if dx * facing >= -24.0 and absf(dx) <= reach and dy <= 115.0:
		# Clash check: both fighters trading active melee strikes at the exact same moment!
		if (not breaks_guard
			and not opponent.is_blocking
			and not opponent.is_dashing
			and opponent._invuln_timer <= 0.0
			and opponent._pose in ["attack", "heavy", "kick"]
			and opponent._pose_timer > 0.14):
			var mid := (global_position + opponent.global_position) * 0.5 + Vector2(0.0, -68.0)
			velocity = Vector2(-facing * 260.0, -120.0)
			opponent.velocity = Vector2(facing * 260.0, -120.0)
			_action_lock = 0.22
			opponent._action_lock = 0.22
			_pose_timer = 0.05
			opponent._pose_timer = 0.05
			GameData.match_stats["clashes"] = int(GameData.match_stats.get("clashes", 0)) + 1
			AudioManager.play_sfx("clash", 0.06, 1.05)
			ShinobiVFX.spawn_clash_burst(get_parent(), mid)
			ShinobiVFX.spawn_damage_number(get_parent(), mid + Vector2(0, -48), "VA CHẠM!", Color(1.0, 0.92, 0.34), true)
			emit_signal("request_speedlines", 0.86, Color(0.957, 0.937, 0.902), 0.28)
			emit_signal("request_hitstop", 0.08)
			emit_signal("request_shake", 9.0, 0.18)
			return
		opponent.receive_hit(dmg, Vector2(kb.x * facing, kb.y), col, self, breaks_guard)
		emit_signal("request_shake", 6.5 if breaks_guard else 4.0, 0.14)
		if breaks_guard:
			emit_signal("request_hitstop", 0.05)


func receive_hit(dmg: float, kb: Vector2, spark_col: Color, attacker: Node2D, breaks_guard: bool = false) -> void:
	if is_ko or _invuln_timer > 0.0 or cutin_frozen:
		return

	# Unique counter stances (Enma Gunbai / KienTon Golden Lotus / Aurelia Avalon)
	if _counter_timer > 0.0:
		_counter_timer = 0.0
		_action_lock = 0.0
		AudioManager.play_sfx("ult_boom", 0.04, 1.12)
		match _counter_style:
			"kienton":
				ShinobiVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -146), "KIM THUẪN PHẢN!", Color(1.0, 0.88, 0.28), true)
				ShinobiVFX._spawn_vfx_anim(get_parent(), "res://assets/vfx/kienton/myriad_swords", global_position + Vector2(facing * 50.0, -96.0), 10.0, true, Vector2(1.05, 1.05), false, 37)
				if is_instance_valid(opponent) and not opponent.is_ko and absf(opponent.global_position.x - global_position.x) < 460.0:
					opponent.receive_hit(14.0, Vector2(facing * 420.0, -260.0), Color(1.0, 0.88, 0.28), self, true)
			"aurelia":
				hp = minf(max_hp, hp + 8.0)
				_emit_stats()
				ShinobiVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -146), "AVALON PHẢN QUANG!", Color(0.56, 0.88, 1.0), true)
				ShinobiVFX._spawn_vfx_anim(get_parent(), "res://assets/vfx/aurelia/excalibur", global_position + Vector2(facing * 120.0, -86.0), 11.0, true, Vector2(facing * 1.15, 0.95), false, 37)
				if is_instance_valid(opponent) and not opponent.is_ko and absf(opponent.global_position.x - global_position.x) < 440.0:
					opponent.receive_hit(13.0, Vector2(facing * 400.0, -220.0), Color(1.0, 0.90, 0.34), self, true)
			_:
				ShinobiVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -146), "VŨ ĐIỆP PHẢN KÍCH!", Color(1.0, 0.44, 0.96), true)
				ShinobiVFX.spawn_enma_susanoo(get_parent(), global_position, facing, 1.05)
				if is_instance_valid(opponent) and not opponent.is_ko and absf(opponent.global_position.x - global_position.x) < 420.0:
					opponent.receive_hit(14.0, Vector2(facing * 420.0, -240.0), Color(0.86, 0.28, 1.0), self, true)
		emit_signal("request_hitstop", 0.07)
		emit_signal("request_shake", 12.0, 0.24)
		return

	# Gojo Limitless Infinity barrier: negates normal non-guard-break strikes!
	if _infinity_timer > 0.0 and not breaks_guard:
		AudioManager.play_sfx("clash", 0.06, 0.95)
		ShinobiVFX.spawn_dash_burst(get_parent(), "void", global_position + Vector2(-facing * 24.0, -80.0), -facing, 0.72)
		ShinobiVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -132), "VÔ HẠ HẠN!", Color(0.56, 0.92, 1.0))
		return

	var final_dmg := dmg
	var blocked := is_blocking and not breaks_guard
	if blocked:
		var is_parry := (_block_held_time <= PARRY_WINDOW_SEC) or (is_training_dummy and GameData.dummy_auto_parry)
		if is_parry:
			# Perfect Block / Parry!
			var pkey := "p1_parries" if slot == 1 else "p2_parries"
			GameData.match_stats[pkey] = int(GameData.match_stats.get(pkey, 0)) + 1
			energy = minf(max_energy, energy + 26.0)
			ult_pct = minf(100.0, ult_pct + 10.0)
			_action_lock = 0.0
			AudioManager.play_sfx("clash", 0.04, 1.1)
			ShinobiVFX.spawn_clash_burst(get_parent(), global_position + Vector2(-facing * 26.0, -68.0))
			ShinobiVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -132), "PHẢN ĐÒN!", Color(1.0, 0.92, 0.28), true)
			if is_instance_valid(attacker) and attacker is ShinobiFighter:
				var patk := attacker as ShinobiFighter
				patk._hitstun_timer = 0.45
				patk.velocity = Vector2(-patk.facing * 220.0, -80.0)
			emit_signal("request_speedlines", 0.78, Color(0.969, 0.776, 0.192), 0.24)
			emit_signal("request_hitstop", 0.065)
			emit_signal("request_shake", 7.0, 0.16)
			_emit_stats()
			return
		final_dmg *= 0.22
		energy = minf(max_energy, energy + 10.0)
		ult_pct = minf(100.0, ult_pct + 4.0)
		_squash = Vector2(0.88, 1.10)
		_block_recoil_x = -facing * 14.0
		AudioManager.play_sfx("block", 0.08, 0.95)
		ShinobiVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -112), "ĐỠ!", Color(0.55, 0.92, 1.0))
		ShinobiVFX.spawn_ring_burst(get_parent(), global_position + Vector2(-facing * 26.0, -64.0), Color(0.45, 0.9, 1.0), 46.0, 0.18)
	else:
		var guard_broken := is_blocking and breaks_guard
		var is_counter := (not guard_broken and is_instance_valid(attacker) and _pose in ["attack", "heavy", "kick", "cast"] and _pose_timer > 0.10 and _hitstun_timer <= 0.0)
		var counter_mult := 1.15 if is_counter else 1.0
		var scaled_dmg := final_dmg
		var atk_combo := 0
		if is_instance_valid(attacker) and attacker is ShinobiFighter:
			var atk_ref := attacker as ShinobiFighter
			atk_combo = atk_ref._hit_combo
			var dmg_mult := 1.10 if atk_ref.is_awakened else 1.0
			var is_ult_like := dmg >= 20.0
			var min_scale := 0.70 if is_ult_like else 0.45
			var combo_scale := clampf(1.0 - 0.10 * float(maxi(0, atk_combo - 2)), min_scale, 1.0)
			scaled_dmg = final_dmg * dmg_mult * combo_scale * counter_mult
			# Enable smooth Gatling Cancel Window on normal hit (chain J→J→J, Jump, Dash, Skill, Ult!)
			if atk_ref._pose in ["attack", "heavy", "kick"]:
				atk_ref._cancel_window = CANCEL_WINDOW_SEC
				atk_ref._can_chain_cancel = true

		if guard_broken:
			is_blocking = false
			_block_held_time = 0.0
			if is_instance_valid(attacker) and attacker is ShinobiFighter:
				var bkey := "p1_breaks" if (attacker as ShinobiFighter).slot == 1 else "p2_breaks"
				GameData.match_stats[bkey] = int(GameData.match_stats.get(bkey, 0)) + 1
			AudioManager.play_sfx("guard_break", 0.05, 1.1)
			ShinobiVFX.spawn_guard_shatter(get_parent(), global_position + Vector2(facing * 22.0, -68.0), facing)
			ShinobiVFX.spawn_ground_decal(get_parent(), Vector2(global_position.x, ground_y), Color(1.0, 0.72, 0.22), 0.95)
			ShinobiVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -138), "PHÁ THỦ!", Color(1.0, 0.85, 0.2), true)
			emit_signal("request_speedlines", 0.74, Color(0.902, 0.141, 0.180), 0.24)
			emit_signal("request_hitstop", 0.058)
		elif is_counter:
			AudioManager.play_sfx("hit_heavy", 0.06, 1.08)
			ShinobiVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -142), "PHẢN KÍCH!", Color(1.0, 0.90, 0.28), true)
			emit_signal("request_hitstop", 0.045)
		else:
			AudioManager.play_sfx("hit_heavy" if (breaks_guard or dmg >= 10.0) else "hit_light", 0.08, 1.0 + clampf(float(atk_combo) * 0.03, 0.0, 0.24))
			emit_signal("request_hitstop", 0.036 if (breaks_guard or dmg >= 6.0) else 0.024)
		hp = maxf(0.0, hp - scaled_dmg)
		if is_instance_valid(attacker) and attacker is ShinobiFighter:
			var dkey := "p1_dmg" if (attacker as ShinobiFighter).slot == 1 else "p2_dmg"
			GameData.match_stats[dkey] = float(GameData.match_stats.get(dkey, 0.0)) + scaled_dmg
		# Keep airborne juggles floating right in front of the attacker for silky air follow-ups!
		var adj_kb := kb
		if not is_on_ground() and not breaks_guard and dmg < 15.0:
			adj_kb = Vector2(kb.x * 0.62, minf(kb.y, -235.0))
		velocity = adj_kb
		var base_stun := 1.10 if guard_broken else (0.44 if breaks_guard else (0.46 if dmg >= 6.0 else 0.35))
		_hitstun_timer = base_stun if guard_broken else maxf(0.16, base_stun - 0.025 * float(maxi(0, atk_combo - 5)))
		_flash_timer = 0.12
		_hit_shake_t = 0.16 if not guard_broken else 0.26
		_squash = Vector2(0.78, 1.22)
		ult_pct = minf(100.0, ult_pct + 4.2)
		ShinobiVFX.spawn_hit_sparks(get_parent(), global_position + Vector2(0, -66.0), spark_col, 9)
		ShinobiVFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -108), "%d" % int(round(scaled_dmg)), Color(1.0, 0.42, 0.26) if not breaks_guard else Color(1.0, 0.86, 0.2), breaks_guard or is_counter)

	if is_instance_valid(attacker) and attacker is ShinobiFighter:
		var atk := attacker as ShinobiFighter
		if not blocked:
			atk.energy = minf(atk.max_energy, atk.energy + 6.0)
		atk.ult_pct = minf(100.0, atk.ult_pct + (5.8 if not blocked else 2.5))
		atk._hit_combo += 1
		atk._hit_combo_fade = 2.0
		var ckey := "p1_max_combo" if atk.slot == 1 else "p2_max_combo"
		GameData.match_stats[ckey] = maxi(int(GameData.match_stats.get(ckey, 0)), atk._hit_combo)
		atk.emit_signal("combo_changed", atk.slot, atk._hit_combo)
		atk._emit_stats()

	_emit_stats()
	if hp > 0.0 and not _awaken_used and (hp / maxf(1.0, max_hp)) <= AWAKEN_HP_RATIO:
		_trigger_awakening()
	if hp <= 0.0 and not is_training_dummy:
		is_ko = true
		_delayed_hit_seq += 1
		velocity = Vector2(-facing * 320.0, -290.0)
		emit_signal("fighter_ko", slot)


func _update_sprite_anim() -> void:
	if _sprite == null:
		return
	var sx := _base_scale.x * facing
	var sy := _base_scale.y
	var rot := 0.0
	var pos_y := 0.0

	match _pose:
		"idle":
			var breath := sin(_anim_t * 5.0) * 0.03
			sy *= 1.0 + breath
			sx *= 1.0 - breath * 0.6
		"run":
			# Smooth forward shinobi sprint lean (no bunny hop!)
			rot = 0.22 * facing
			sx *= 1.06
			sy *= 0.96
			pos_y = 0.0
			if fmod(_anim_t, 0.16) < 0.05:
				ShinobiVFX.spawn_dust_puff(get_parent(), global_position, facing, 1)
		"dash":
			rot = 0.28 * facing
			sx *= 1.12
			sy *= 0.88
		"jump":
			sy *= 1.08
			sx *= 0.92
			rot = 0.08 * facing
		"attack":
			rot = 0.18 * facing
			sx *= 1.12
			sy *= 0.94
		"heavy":
			rot = 0.24 * facing
			sx *= 1.22
			sy *= 0.92
		"kick":
			rot = -0.18 * facing
			sx *= 1.16
		"cast":
			sy *= 1.06
			pos_y = -8.0
		"block":
			sy *= 0.94
			sx *= 0.96
			rot = -0.06 * facing
		"hit":
			rot = -0.24 * facing
			sx *= 0.92
			sy *= 1.05
		"ko":
			rot = -1.45 * facing
			pos_y = -18.0

	_sprite.position = Vector2(0.0, pos_y)
	_sprite.rotation = rot
	_sprite.scale = Vector2(sx, sy)
	_sync_fighter_shader_uniforms()
	if _fx_mat != null:
		_sprite.modulate = Color(1, 1, 1)
	elif _flash_timer > 0.0:
		_sprite.modulate = Color(2.4, 2.2, 2.2)
	elif _bind_timer > 0.0:
		_sprite.modulate = Color(0.65, 1.0, 0.62)
	else:
		_sprite.modulate = Color(1, 1, 1)


func _draw() -> void:
	# Height-aware ground shadow + positioning ring (shrinks smoothly when jumping!)
	var air_h := maxf(0.0, ground_y - global_position.y)
	var sh_scale := clampf(1.0 - air_h / 340.0, 0.44, 1.0)
	draw_set_transform(Vector2(0, air_h + 2.0), 0.0, Vector2(sh_scale, 0.28 * sh_scale))
	draw_circle(Vector2.ZERO, 40.0, Color(0.02, 0.02, 0.04, 0.45 * sh_scale))
	if is_boss:
		var bpulse := 1.0 + sin(_anim_t * 6.5) * 0.08
		draw_arc(Vector2.ZERO, 60.0 * bpulse, 0.0, TAU, 36, Color(1.0, 0.28, 0.16, 0.55), 5.0)
		draw_arc(Vector2.ZERO, 54.0, 0.0, TAU, 36, Color(1.0, 0.82, 0.22, 0.96), 4.0)
	else:
		draw_arc(Vector2.ZERO, 50.0, 0.0, TAU, 36, Color(_ring_color.r, _ring_color.g, _ring_color.b, 0.95), 6.0)
	draw_circle(Vector2.ZERO, 46.0, Color(_ring_color.r, _ring_color.g, _ring_color.b, 0.16))

	# Awakening Phase 2 pulsing aura flames around fighter!
	if is_awakened and not is_ko:
		var acol: Color = AWAKEN_COLORS.get(fighter_id, Color(1.0, 0.82, 0.22))
		var apulse := 1.0 + sin(_anim_t * 11.0) * 0.1
		draw_arc(Vector2.ZERO, 64.0 * apulse, 0.0, TAU, 36, Color(acol.r, acol.g, acol.b, 0.72), 6.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for f_i in 5:
			var ang := float(f_i) * TAU / 5.0 + _anim_t * 3.2
			var fx := cos(ang) * 44.0
			var fy := -78.0 + sin(_anim_t * 9.0 + f_i) * 18.0
			draw_circle(Vector2(fx, fy), 6.5 + sin(_anim_t * 14.0 + f_i) * 2.0, Color(acol.r, acol.g, acol.b, 0.44))
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.28))

	# Guard-Break charge bar (unflipped world space above head while holding attack!)
	if _attack_holding and _attack_hold_time > 0.08 and not is_ko:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var pct := clampf(_attack_hold_time / 0.42, 0.0, 1.0)
		var bw := 66.0
		var bh := 7.0
		var by := -188.0
		draw_rect(Rect2(-bw * 0.5 - 2, by - 2, bw + 4, bh + 4), Color(0.04, 0.04, 0.08, 0.85))
		draw_rect(Rect2(-bw * 0.5, by, bw * pct, bh), Color(1.0, lerpf(0.85, 0.28, pct), 0.16))

	# Telegraph warning icon (!) above head for Guard-Break / Heavy skills
	if _telegraph_timer > 0.0 and not is_ko:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var pulse_t := 1.0 + sin(_anim_t * 28.0) * 0.2
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, -210 - 10 * pulse_t),
			Vector2(10 * pulse_t, -198),
			Vector2(0, -186 + 6 * pulse_t),
			Vector2(-10 * pulse_t, -198),
		]), Color(1.0, 0.26, 0.18, 0.92))
		draw_circle(Vector2(0, -198), 4.0, Color(1, 1, 0.85))

	# Optional Hitbox / Pushbox debug overlay for Training Mode
	if GameData.show_hitboxes:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_rect(Rect2(-PUSHBOX_MIN_DIST * 0.5, -158, PUSHBOX_MIN_DIST, 158), Color(0.2, 0.9, 1.0, 0.72), false, 2.0)
		if _active_reach > 0.0:
			var rx := 0.0 if facing >= 0.0 else -_active_reach
			draw_rect(Rect2(rx, -118, _active_reach, 96), Color(1.0, 0.45, 0.18, 0.28), true)
			draw_rect(Rect2(rx, -118, _active_reach, 96), Color(1.0, 0.65, 0.18, 0.9), false, 2.0)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))

	if _use_sheet_anim:
		_update_sheet_anim()
		if is_blocking:
			var is_pw := _block_held_time <= PARRY_WINDOW_SEC
			var sh_col := Color(1.0, 0.90, 0.24, 0.95) if is_pw else Color(0.28, 0.90, 1.0, 0.88)
			draw_colored_polygon(PackedVector2Array([Vector2(28, -126), Vector2(62, -104), Vector2(66, -54), Vector2(28, -28), Vector2(40, -76)]), Color(sh_col.r, sh_col.g, sh_col.b, 0.16))
			draw_polyline(PackedVector2Array([Vector2(28, -126), Vector2(62, -104), Vector2(66, -54), Vector2(28, -28)]), sh_col, 6.0 if is_pw else 4.5)
			draw_polyline(PackedVector2Array([Vector2(30, -122), Vector2(60, -102), Vector2(64, -56), Vector2(30, -32)]), Color(1, 1, 1, 0.95), 2.0)
		if _bind_timer > 0.0:
			for x_off in [-22, 0, 22]:
				draw_line(Vector2(x_off, 2), Vector2(x_off * 0.5, -68), Color(0.32, 0.68, 0.22), 8.0)
		return

	if _rig_active:
		_update_rig_anim()
		if is_blocking:
			draw_arc(Vector2(30, -76), 54.0, -1.15, 1.15, 22, Color(0.42, 0.94, 1.0, 0.88), 7.0)
			draw_arc(Vector2(30, -76), 54.0, -1.15, 1.15, 22, Color(1, 1, 1, 0.96), 2.5)
		if _bind_timer > 0.0:
			for x_off in [-22, 0, 22]:
				draw_line(Vector2(x_off, 2), Vector2(x_off * 0.5, -68), Color(0.32, 0.68, 0.22), 8.0)
		return

	if _sprite != null:
		_update_sprite_anim()
		if is_blocking:
			draw_arc(Vector2(30, -76), 54.0, -1.15, 1.15, 22, Color(0.42, 0.94, 1.0, 0.88), 7.0)
			draw_arc(Vector2(30, -76), 54.0, -1.15, 1.15, 22, Color(1, 1, 1, 0.96), 2.5)
		if _bind_timer > 0.0:
			for x_off in [-22, 0, 22]:
				draw_line(Vector2(x_off, 2), Vector2(x_off * 0.5, -68), Color(0.32, 0.68, 0.22), 8.0)
		return

	# Character articulated cel-shaded anime silhouette
	var skin: Color = data.get("skin", Color(0.95, 0.8, 0.65))
	var hair: Color = data.get("hair", Color(0.98, 0.84, 0.22))
	var outfit: Color = data.get("outfit", Color(0.95, 0.42, 0.08))
	var pants: Color = data.get("pants", Color(0.92, 0.38, 0.06))
	var dark: Color = data.get("accent_dark", Color(0.12, 0.16, 0.28))
	var ink := Color(0.06, 0.05, 0.08)

	if _flash_timer > 0.0:
		outfit = outfit.lightened(0.6)
		skin = Color(1, 1, 1)

	var bob := sin(_anim_t * 6.0) * 3.0 if _pose == "idle" else 0.0
	var lean := 0.0
	var l_leg := Vector2(-13, 0)
	var r_leg := Vector2(15, 0)
	var f_arm := Vector2(30, -72)
	var b_arm := Vector2(-24, -68)

	match _pose:
		"run":
			lean = 0.22
			var s := sin(_anim_t * 16.0)
			l_leg = Vector2(-16 + s * 22, -maxf(0, -s * 8))
			r_leg = Vector2(16 - s * 22, -maxf(0, s * 8))
			f_arm = Vector2(18 - s * 20, -68)
			b_arm = Vector2(-22 + s * 18, -68)
		"dash":
			lean = 0.42
			l_leg = Vector2(-28, -4)
			r_leg = Vector2(22, -6)
			f_arm = Vector2(-24, -76)
			b_arm = Vector2(-36, -68)
		"jump":
			l_leg = Vector2(-12, -16)
			r_leg = Vector2(22, -26)
			f_arm = Vector2(26, -86)
		"attack":
			lean = 0.18
			f_arm = Vector2(56, -78)
			b_arm = Vector2(-22, -68)
		"heavy":
			lean = 0.26
			f_arm = Vector2(64, -84)
			b_arm = Vector2(-28, -72)
		"kick":
			lean = -0.18
			r_leg = Vector2(56, -54)
			f_arm = Vector2(-14, -82)
		"cast":
			f_arm = Vector2(46, -82)
			b_arm = Vector2(38, -64)
		"block":
			lean = -0.06
			f_arm = Vector2(22, -92)
			b_arm = Vector2(16, -78)
		"hit":
			lean = -0.28
			f_arm = Vector2(-16, -88)
		"ko":
			draw_set_transform(Vector2(0, -14), -PI * 0.48 * facing, Vector2(facing, 1.0))

	var hip := Vector2(0, -44 + bob)
	var shoulder := hip + Vector2(sin(lean) * 44, -cos(lean) * 44)
	var head := shoulder + Vector2(sin(lean) * 18, -22)

	# Back scarf / hair flow
	var scarf := PackedVector2Array([
		shoulder + Vector2(-8, -4),
		shoulder + Vector2(-42 - absf(velocity.x) * 0.05, -2 + sin(_anim_t * 10.0) * 6.0),
		shoulder + Vector2(-34 - absf(velocity.x) * 0.04, 12 + sin(_anim_t * 10.0) * 6.0),
	])
	draw_colored_polygon(scarf, dark)

	# Legs
	draw_line(hip, l_leg, ink, 17.0)
	draw_line(hip, l_leg, pants, 12.0)
	draw_line(hip, r_leg, ink, 17.0)
	draw_line(hip, r_leg, pants, 12.0)

	# Torso
	draw_line(hip + Vector2(0, 4), shoulder, ink, 34.0)
	draw_line(hip + Vector2(0, 4), shoulder, outfit, 28.0)

	# Back arm
	draw_line(shoulder, b_arm, ink, 14.0)
	draw_line(shoulder, b_arm, outfit.darkened(0.15), 9.0)

	# Head + spiky anime hair + headband
	draw_circle(head, 19.0, ink)
	draw_circle(head, 16.0, skin)
	var hair_pts := PackedVector2Array([
		head + Vector2(-18, 2), head + Vector2(-22, -16),
		head + Vector2(-8, -14), head + Vector2(-4, -29),
		head + Vector2(6, -18), head + Vector2(18, -26),
		head + Vector2(16, -8), head + Vector2(21, -2),
	])
	draw_colored_polygon(hair_pts, hair)
	draw_polyline(hair_pts, ink, 2.5)
	draw_rect(Rect2(head.x - 16, head.y - 10, 32, 6), dark)
	draw_rect(Rect2(head.x + 5, head.y - 2, 7, 4), ink) # Eye

	# Front arm + fist
	draw_line(shoulder, f_arm, ink, 15.0)
	draw_line(shoulder, f_arm, outfit, 10.0)
	draw_circle(f_arm, 7.0, ink)
	draw_circle(f_arm, 5.0, skin)

	# Block energy shield
	if is_blocking:
		draw_arc(Vector2(24, -64), 46.0, -1.1, 1.1, 18, Color(0.45, 0.94, 1.0, 0.85), 6.0)
		draw_arc(Vector2(24, -64), 46.0, -1.1, 1.1, 18, Color(1, 1, 1, 0.9), 2.5)

	# Bind roots overlay
	if _bind_timer > 0.0:
		for x_off in [-18, 0, 18]:
			draw_line(Vector2(x_off, 2), Vector2(x_off * 0.6, -56), Color(0.32, 0.64, 0.22), 7.0)
