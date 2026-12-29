extends CanvasLayer
class_name ShinobiBattleHUD
## Battle HUD (v3.5 Avant-Garde Edition) — Kinetic Slanted Parallelogram Bars, Ink-Burst Skill Rings,
## Ripped-Paper Ultimate Cut-In & Diagonal Colliding VS Shards.
## Preserves 100% signals, public methods, HUD change-caching & Android safe insets.

signal touch_action(action_name: String, pressed: bool)
signal pause_requested
signal rematch_requested
signal select_requested
signal exit_to_menu
signal training_reset_requested
signal rig_toggle_requested
signal speed_changed(speed_mult: float)

const COL_OBSIDIAN := Color(0.04, 0.04, 0.055)
const COL_PANEL := Color(0.055, 0.055, 0.075, 0.92)
const COL_IVORY := Color(0.957, 0.937, 0.902)
const COL_VERMILION := Color(0.902, 0.141, 0.180)
const COL_GOLD := Color(0.969, 0.776, 0.192)
const COL_CYAN := Color(0.122, 0.839, 1.0)
const COL_RULE := Color(0.957, 0.937, 0.902, 0.28)

const TEX_SKILL_RING := "res://assets/ui/hud_skill_ring.png"
const TEX_TORN_BANNER := "res://assets/ui/banner_ripped_finale.png"
const TEX_COLLAGE := "res://assets/ui/zine_collage.png"

var _p1_hp_trail: ProgressBar
var _p2_hp_trail: ProgressBar
var _p1_hp: ProgressBar
var _p2_hp: ProgressBar
var _p1_hp_poly: Polygon2D
var _p2_hp_poly: Polygon2D
var _p1_trail_poly: Polygon2D
var _p2_trail_poly: Polygon2D
var _p1_en_poly: Polygon2D
var _p2_en_poly: Polygon2D
var _p1_hp_lbl: Label
var _p2_hp_lbl: Label
var _p1_en: ProgressBar
var _p2_en: ProgressBar
var _p1_pips: Array[ColorRect] = []
var _p2_pips: Array[ColorRect] = []
var _p1_low_hp: bool = false
var _p2_low_hp: bool = false
var _p1_awaken_badge: Label
var _p2_awaken_badge: Label
var _p1_sub_lbl: Label
var _p2_sub_lbl: Label
var _pulse_t: float = 0.0
var _ult_ready: bool = false

var _round_lbl: Label
var _timer_lbl: Label
var _sub_lbl: Label
var _training_lbl: Label
var _banner_lbl: Label
var _p1_combo_lbl: Label
var _p2_combo_lbl: Label

var _skill_btns: Array[Button] = []
var _skill_rings: Array[TextureRect] = []
var _skill_cd_lbls: Array[Label] = []
var _skill_wipes: Array[ColorRect] = []
var _skill_icons: Array[TextureRect] = []
var _skill_meta: Array = []

var _keycap_panel: Node2D
var _touch_pad: Control
var _mute_btn: Button
var _flash_rect: ColorRect

var _cutin_root: Control
var _cutin_band: Control
var _cutin_art: TextureRect
var _cutin_img: TextureRect
var _cutin_name: Label
var _cutin_sub: Label

var _vs_root: Control
var _vs_p1_panel: Control
var _vs_p2_panel: Control
var _vs_lbl: Label
var _vs_banter_lbl: Label

var _pause_overlay: ColorRect
var _pause_panel: Control
var _pause_mute_btn: Button
var _pause_touch_btn: Button
var _pause_dummy_btn: Button
var _pause_parry_btn: Button
var _pause_hitbox_btn: Button
var _pause_rig_btn: Button
var _pause_fps_btn: Button
var _pause_speed_btn: Button
var _sim_speed_idx: int = 1
var _dpad_dir: int = 0
var _dpad_touch_idx: int = -1
var _dpad_panel: Control
var _dpad_thumb: Polygon2D
var _p1_sub_state: int = -1
var _p2_sub_state: int = -1
var _p1_hp_txt_cache: String = ""
var _p2_hp_txt_cache: String = ""
var _p1_ult_txt_cache: String = ""
var _skill_cd_cache: Array[String] = ["", "", "", ""]
var _p1_en_afford_cache: Array[bool] = [true, true, true, true]
var _safe_left: float = 0.0
var _safe_right: float = 0.0
var _safe_top: float = 0.0
var _safe_bottom: float = 0.0


func _style_box(bg: Color, border: Color, bw: int = 1, radius: int = 0, bw_top: int = -1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	if bw_top >= 0:
		sb.border_width_top = bw_top
	sb.set_corner_radius_all(radius)
	if radius == 0:
		sb.corner_radius_top_left = 10
		sb.corner_radius_bottom_right = 10
		sb.skew = Vector2(-0.18, 0.0)
	return sb


func _slanted_quad(x: float, y: float, w: float, h: float, slant: float, rtl: bool) -> PackedVector2Array:
	if rtl:
		return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w + slant, y + h), Vector2(x + slant, y + h)])
	return PackedVector2Array([Vector2(x + slant, y), Vector2(x + w + slant, y), Vector2(x + w, y + h), Vector2(x, y + h)])


func _update_bar_poly(poly: Polygon2D, pos: Vector2, sz: Vector2, ratio: float, slant: float, rtl: bool) -> void:
	if poly == null:
		return
	var r := clampf(ratio, 0.0, 1.0)
	var fw := sz.x * r
	if rtl:
		var sx := pos.x + (sz.x - fw)
		poly.polygon = _slanted_quad(sx, pos.y, fw, sz.y, slant, true)
	else:
		poly.polygon = _slanted_quad(pos.x, pos.y, fw, sz.y, slant, false)


func _make_slanted_portrait(tex: Texture2D, pts: PackedVector2Array, box_sz: Vector2) -> Polygon2D:
	var poly := Polygon2D.new()
	poly.polygon = pts
	poly.texture = tex
	var ts := tex.get_size()
	var sc := maxf(box_sz.x / maxf(1.0, ts.x), box_sz.y / maxf(1.0, ts.y))
	var off_x := (box_sz.x - ts.x * sc) * 0.5
	var off_y := (box_sz.y - ts.y * sc) * 0.5
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append(Vector2((p.x - off_x) / sc, (p.y - off_y) / sc))
	poly.uv = uvs
	return poly


func setup(p1_data: Dictionary, p2_data: Dictionary, p1_id: String = "arashi") -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_compute_safe_insets()
	_skill_meta = p1_data["skills"]
	_build_top_hud(p1_data, p2_data)
	_build_side_controls()
	_build_bottom_left_controls()
	_build_skill_circles(p1_id)
	_build_center_overlays()
	_build_vs_intro()
	_build_pause_modal()
	_refresh_touch_mode()


func _compute_safe_insets() -> void:
	var win_sz := Vector2(DisplayServer.window_get_size())
	var vp_sz := get_viewport().get_visible_rect().size
	if win_sz.x <= 1.0 or win_sz.y <= 1.0:
		return
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return
	var win_pos := Vector2(DisplayServer.window_get_position())
	var sx := vp_sz.x / win_sz.x
	var sy := vp_sz.y / win_sz.y
	_safe_left = clampf((float(safe.position.x) - win_pos.x) * sx, 0.0, 90.0)
	_safe_top = clampf((float(safe.position.y) - win_pos.y) * sy, 0.0, 48.0)
	_safe_right = clampf(((win_pos.x + win_sz.x) - float(safe.position.x + safe.size.x)) * sx, 0.0, 90.0)
	_safe_bottom = clampf(((win_pos.y + win_sz.y) - float(safe.position.y + safe.size.y)) * sy, 0.0, 48.0)


func _process(delta: float) -> void:
	_pulse_t += delta
	# Smooth trailing damage bars (source of truth stays ProgressBar, visual renders as slanted Polygon2D!)
	if _p1_hp_trail and _p1_hp:
		_p1_hp_trail.max_value = _p1_hp.max_value
		if _p1_hp_trail.value > _p1_hp.value:
			_p1_hp_trail.value = maxf(_p1_hp.value, _p1_hp_trail.value - delta * maxf(24.0, (_p1_hp_trail.value - _p1_hp.value) * 3.8))
		else:
			_p1_hp_trail.value = _p1_hp.value
		_update_bar_poly(_p1_trail_poly, Vector2(114, 41), Vector2(396, 26), _p1_hp_trail.value / maxf(1.0, _p1_hp_trail.max_value), 16.0, false)
	if _p2_hp_trail and _p2_hp:
		_p2_hp_trail.max_value = _p2_hp.max_value
		if _p2_hp_trail.value > _p2_hp.value:
			_p2_hp_trail.value = maxf(_p2_hp.value, _p2_hp_trail.value - delta * maxf(24.0, (_p2_hp_trail.value - _p2_hp.value) * 3.8))
		else:
			_p2_hp_trail.value = _p2_hp.value
		_update_bar_poly(_p2_trail_poly, Vector2(20, 41), Vector2(396, 26), _p2_hp_trail.value / maxf(1.0, _p2_hp_trail.max_value), 16.0, true)

	# Low-HP pulse (<25%)
	var pulse := 0.5 + 0.5 * sin(_pulse_t * 10.0)
	if _p1_hp_poly:
		_p1_hp_poly.color = Color(1.0, lerpf(0.18, 0.55, pulse), 0.14) if _p1_low_hp else Color(0.95, 0.42, 0.14)
	if _p2_hp_poly:
		_p2_hp_poly.color = Color(1.0, lerpf(0.10, 0.42, pulse), 0.18) if _p2_low_hp else COL_VERMILION

	# Alive gentle spin on kinetic ink-burst skill rings!
	for i in _skill_rings.size():
		var r := _skill_rings[i]
		if is_instance_valid(r):
			var spd := 92.0 if (i == 4 and _ult_ready) else (10.0 if i == 4 else 5.0 * (1.0 if i % 2 == 0 else -1.0))
			r.rotation_degrees += spd * delta

	if _skill_btns.size() > 4:
		if _ult_ready:
			var up := 0.5 + 0.5 * sin(_pulse_t * 9.0)
			_skill_btns[4].modulate = Color(1.0 + 0.35 * up, 1.0 + 0.28 * up, 0.78 + 0.22 * up)
			_skill_btns[4].scale = Vector2.ONE * (1.0 + 0.065 * up)
		else:
			_skill_btns[4].scale = Vector2.ONE


func _build_top_hud(p1_data: Dictionary, p2_data: Dictionary) -> void:
	# Jagged ripped-edge top backing shards instead of boxy flat wedges!
	var left_veil := Polygon2D.new()
	left_veil.polygon = PackedVector2Array([Vector2(0, 0), Vector2(624, 0), Vector2(592, 44), Vector2(562, 68), Vector2(548, 108), Vector2(410, 102), Vector2(360, 114), Vector2(0, 106)])
	left_veil.color = Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.62)
	add_child(left_veil)
	var left_slash := Line2D.new()
	left_slash.points = PackedVector2Array([Vector2(624, 0), Vector2(592, 44), Vector2(562, 68), Vector2(548, 108)])
	left_slash.width = 2.5
	left_slash.default_color = COL_CYAN
	add_child(left_slash)
	var right_veil := Polygon2D.new()
	right_veil.polygon = PackedVector2Array([Vector2(656, 0), Vector2(1280, 0), Vector2(1280, 106), Vector2(920, 114), Vector2(870, 102), Vector2(732, 108), Vector2(718, 68), Vector2(688, 44)])
	right_veil.color = Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.62)
	add_child(right_veil)
	var right_slash := Line2D.new()
	right_slash.points = PackedVector2Array([Vector2(656, 0), Vector2(688, 44), Vector2(718, 68), Vector2(732, 108)])
	right_slash.width = 2.5
	right_slash.default_color = COL_VERMILION
	add_child(right_slash)

	# Left anchored P1 cluster
	var left_box := Control.new()
	left_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	left_box.offset_left = _safe_left
	left_box.offset_top = _safe_top
	left_box.size = Vector2(540, 120)
	left_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_box)

	_add_avatar(left_box, Vector2(16, 12), p1_data["portrait"], COL_CYAN, "P1", true)

	var p1_name := Label.new()
	p1_name.text = str(p1_data["name"]).to_upper()
	p1_name.position = Vector2(128, 13)
	p1_name.rotation_degrees = -1.2
	p1_name.add_theme_font_size_override("font_size", 19)
	p1_name.add_theme_color_override("font_color", COL_IVORY)
	p1_name.add_theme_constant_override("outline_size", 4)
	left_box.add_child(p1_name)

	var p1_tag := Label.new()
	p1_tag.text = ("MÁY 1 — %s" % str(GameData.get_difficulty_label(GameData.ai_difficulty)).to_upper()) if GameData.mode == GameData.GameMode.AI_SPECTATOR else "PLAYER 01"
	p1_tag.position = Vector2(360 if GameData.mode == GameData.GameMode.AI_SPECTATOR else 434, 17)
	p1_tag.size = Vector2(154 if GameData.mode == GameData.GameMode.AI_SPECTATOR else 82, 18)
	p1_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p1_tag.add_theme_font_size_override("font_size", 11)
	p1_tag.add_theme_color_override("font_color", COL_CYAN)
	left_box.add_child(p1_tag)

	# Hidden ProgressBars retain exact state/trailing math; slanted Polygon2Ds draw razor-sharp visuals!
	_p1_hp_trail = _make_hidden_bar(left_box, Vector2(114, 41), Vector2(396, 26), false)
	_p1_hp = _make_hidden_bar(left_box, Vector2(114, 41), Vector2(396, 26), false)
	_add_slanted_bar_frame(left_box, Vector2(114, 41), Vector2(396, 26), 16.0, false)
	_p1_trail_poly = _add_fill_poly(left_box, COL_IVORY)
	_p1_hp_poly = _add_fill_poly(left_box, Color(0.95, 0.42, 0.14))
	_p1_hp_lbl = _make_bar_text(left_box, Vector2(124, 41), Vector2(376, 26), "100 / 100")

	_p1_en = _make_hidden_bar(left_box, Vector2(114, 72), Vector2(248, 10), false)
	_add_slanted_bar_frame(left_box, Vector2(114, 72), Vector2(248, 10), 8.0, false, Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.5))
	_p1_en_poly = _add_fill_poly(left_box, COL_CYAN)

	_p1_sub_lbl = Label.new()
	_p1_sub_lbl.text = "THẾ THÂN: SẴN"
	_p1_sub_lbl.position = Vector2(370, 68)
	_p1_sub_lbl.size = Vector2(142, 18)
	_p1_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_p1_sub_lbl.add_theme_font_size_override("font_size", 10)
	_p1_sub_lbl.add_theme_color_override("font_color", Color(0.58, 1.0, 0.72))
	_p1_sub_lbl.add_theme_constant_override("outline_size", 3)
	left_box.add_child(_p1_sub_lbl)

	for i in 2:
		_p1_pips.append(_make_pip(left_box, Vector2(118 + i * 24, 90)))

	_p1_awaken_badge = Label.new()
	_p1_awaken_badge.text = "◆ THỨC TỈNH ◆"
	_p1_awaken_badge.position = Vector2(174, 86)
	_p1_awaken_badge.visible = false
	_p1_awaken_badge.add_theme_font_size_override("font_size", 11)
	_p1_awaken_badge.add_theme_color_override("font_color", COL_GOLD)
	_p1_awaken_badge.add_theme_constant_override("outline_size", 4)
	left_box.add_child(_p1_awaken_badge)

	_p1_combo_lbl = Label.new()
	_p1_combo_lbl.position = Vector2(88, 146)
	_p1_combo_lbl.rotation_degrees = -6.0
	_p1_combo_lbl.add_theme_font_size_override("font_size", 38)
	_p1_combo_lbl.add_theme_color_override("font_color", COL_GOLD)
	_p1_combo_lbl.add_theme_color_override("font_outline_color", COL_OBSIDIAN)
	_p1_combo_lbl.add_theme_constant_override("outline_size", 8)
	left_box.add_child(_p1_combo_lbl)

	# Right anchored P2 cluster
	var right_box := Control.new()
	right_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right_box.offset_left = -540 - _safe_right
	right_box.offset_right = -_safe_right
	right_box.offset_top = _safe_top
	right_box.offset_bottom = 120 + _safe_top
	right_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(right_box)

	_add_avatar(right_box, Vector2(436, 12), p2_data["portrait"], COL_VERMILION, "P2", false)

	var p2_name := Label.new()
	p2_name.text = str(p2_data["name"]).to_upper()
	p2_name.position = Vector2(210, 13)
	p2_name.size = Vector2(204, 24)
	p2_name.rotation_degrees = 1.2
	p2_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p2_name.add_theme_font_size_override("font_size", 19)
	p2_name.add_theme_color_override("font_color", COL_IVORY)
	p2_name.add_theme_constant_override("outline_size", 4)
	right_box.add_child(p2_name)

	var p2_tag := Label.new()
	if GameData.mode == GameData.GameMode.TRAINING:
		p2_tag.text = "HÌNH NHÂN"
	elif GameData.mode == GameData.GameMode.VS_LOCAL:
		p2_tag.text = "PLAYER 02"
	elif GameData.mode == GameData.GameMode.BOSS_RUSH:
		p2_tag.text = "BOSS — %s" % str(GameData.get_difficulty_label(GameData.ai_difficulty)).to_upper()
	elif GameData.mode == GameData.GameMode.AI_SPECTATOR:
		p2_tag.text = "MÁY 2 — %s" % str(GameData.get_difficulty_label(GameData.ai_difficulty)).to_upper()
	else:
		p2_tag.text = "AI — %s" % str(GameData.get_difficulty_label(GameData.ai_difficulty)).to_upper()
	p2_tag.position = Vector2(22, 17)
	p2_tag.add_theme_font_size_override("font_size", 11)
	p2_tag.add_theme_color_override("font_color", COL_VERMILION.lightened(0.24))
	right_box.add_child(p2_tag)

	_p2_hp_trail = _make_hidden_bar(right_box, Vector2(20, 41), Vector2(396, 26), true)
	_p2_hp = _make_hidden_bar(right_box, Vector2(20, 41), Vector2(396, 26), true)
	_add_slanted_bar_frame(right_box, Vector2(20, 41), Vector2(396, 26), 16.0, true)
	_p2_trail_poly = _add_fill_poly(right_box, COL_IVORY)
	_p2_hp_poly = _add_fill_poly(right_box, COL_VERMILION)
	_p2_hp_lbl = _make_bar_text(right_box, Vector2(36, 41), Vector2(376, 26), "100 / 100")

	_p2_en = _make_hidden_bar(right_box, Vector2(180, 72), Vector2(248, 10), true)
	_add_slanted_bar_frame(right_box, Vector2(180, 72), Vector2(248, 10), 8.0, true, Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.5))
	_p2_en_poly = _add_fill_poly(right_box, COL_CYAN)

	_p2_sub_lbl = Label.new()
	_p2_sub_lbl.text = "THẾ THÂN: SẴN"
	_p2_sub_lbl.position = Vector2(28, 68)
	_p2_sub_lbl.size = Vector2(142, 18)
	_p2_sub_lbl.add_theme_font_size_override("font_size", 10)
	_p2_sub_lbl.add_theme_color_override("font_color", Color(0.58, 1.0, 0.72))
	_p2_sub_lbl.add_theme_constant_override("outline_size", 3)
	right_box.add_child(_p2_sub_lbl)

	for i in 2:
		_p2_pips.append(_make_pip(right_box, Vector2(402 - i * 24, 90)))

	_p2_awaken_badge = Label.new()
	_p2_awaken_badge.text = "◆ THỨC TỈNH ◆"
	_p2_awaken_badge.position = Vector2(252, 86)
	_p2_awaken_badge.size = Vector2(120, 18)
	_p2_awaken_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_p2_awaken_badge.visible = false
	_p2_awaken_badge.add_theme_font_size_override("font_size", 11)
	_p2_awaken_badge.add_theme_color_override("font_color", COL_GOLD)
	_p2_awaken_badge.add_theme_constant_override("outline_size", 4)
	right_box.add_child(_p2_awaken_badge)

	_p2_combo_lbl = Label.new()
	_p2_combo_lbl.position = Vector2(270, 146)
	_p2_combo_lbl.size = Vector2(220, 46)
	_p2_combo_lbl.rotation_degrees = 6.0
	_p2_combo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_p2_combo_lbl.add_theme_font_size_override("font_size", 38)
	_p2_combo_lbl.add_theme_color_override("font_color", COL_VERMILION.lightened(0.2))
	_p2_combo_lbl.add_theme_color_override("font_outline_color", COL_OBSIDIAN)
	_p2_combo_lbl.add_theme_constant_override("outline_size", 8)
	right_box.add_child(_p2_combo_lbl)

	# Center diamond-crest Timer stamp!
	var center_box := Control.new()
	center_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	center_box.offset_left = -150
	center_box.offset_right = 150
	center_box.offset_bottom = 122
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center_box)

	var crest := Polygon2D.new()
	crest.polygon = PackedVector2Array([Vector2(150, 2), Vector2(214, 52), Vector2(150, 102), Vector2(86, 52)])
	crest.color = Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.88)
	center_box.add_child(crest)
	var crest_rim := Line2D.new()
	crest_rim.points = PackedVector2Array([Vector2(150, 2), Vector2(214, 52), Vector2(150, 102), Vector2(86, 52), Vector2(150, 2)])
	crest_rim.width = 2.0
	crest_rim.default_color = COL_GOLD
	center_box.add_child(crest_rim)

	_round_lbl = Label.new()
	_round_lbl.text = "HIỆP 1"
	_round_lbl.position = Vector2(50, 14)
	_round_lbl.size = Vector2(200, 20)
	_round_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_round_lbl.add_theme_font_size_override("font_size", 11)
	_round_lbl.add_theme_color_override("font_color", COL_GOLD)
	_round_lbl.add_theme_constant_override("outline_size", 3)
	center_box.add_child(_round_lbl)

	_timer_lbl = Label.new()
	_timer_lbl.text = "99"
	_timer_lbl.position = Vector2(50, 26)
	_timer_lbl.size = Vector2(200, 62)
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_timer_lbl.add_theme_font_size_override("font_size", 46)
	_timer_lbl.add_theme_color_override("font_color", COL_IVORY)
	_timer_lbl.add_theme_color_override("font_outline_color", COL_OBSIDIAN)
	_timer_lbl.add_theme_constant_override("outline_size", 8)
	center_box.add_child(_timer_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.position = Vector2(10, 96)
	_sub_lbl.size = Vector2(280, 20)
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_size_override("font_size", 10)
	_sub_lbl.add_theme_color_override("font_color", COL_IVORY)
	_sub_lbl.add_theme_constant_override("outline_size", 4)
	if GameData.mode == GameData.GameMode.BOSS_RUSH:
		_sub_lbl.text = str(GameData.BOSS_LADDER[GameData.boss_stage]["label"]).to_upper()
	elif GameData.mode == GameData.GameMode.SURVIVAL:
		_sub_lbl.text = "SURVIVAL  •  CHUỖI: %d" % GameData.survival_streak
	elif GameData.mode == GameData.GameMode.TOURNAMENT:
		_sub_lbl.text = "TOURNAMENT  •  %s" % str(GameData.get_tourney_round_label()).to_upper()
	else:
		_sub_lbl.text = str(GameData.get_arena(GameData.arena_id)["name"]).to_upper()
	center_box.add_child(_sub_lbl)

	# Training-only live Damage & Frame-Data Telemetry cut-shard strip
	if GameData.mode == GameData.GameMode.TRAINING:
		var tr_frame := GameData.add_cut_frame(center_box, Vector2(-130, 118), Vector2(560, 30), Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.90), COL_CYAN, 10.0, 10.0, 12.0, Vector2(3, 3), COL_CYAN, 1.8)
		_training_lbl = Label.new()
		_training_lbl.text = "LAST: 0  |  COMBO: 0  |  MAX: 0  |  LOCK: 0f  |  STUN: 0f"
		_training_lbl.position = Vector2(14, 0)
		_training_lbl.size = Vector2(534, 30)
		_training_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_training_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_training_lbl.add_theme_font_size_override("font_size", 11)
		_training_lbl.add_theme_color_override("font_color", COL_CYAN)
		tr_frame.add_child(_training_lbl)


func _make_hidden_bar(parent: Node, pos: Vector2, sz: Vector2, rtl: bool) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = pos
	bar.size = sz
	bar.visible = false
	bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN if rtl else ProgressBar.FILL_BEGIN_TO_END
	parent.add_child(bar)
	return bar


func _add_slanted_bar_frame(parent: Node, pos: Vector2, sz: Vector2, slant: float, rtl: bool, rim_col: Color = Color(0.957, 0.937, 0.902, 0.85)) -> void:
	var bg := Polygon2D.new()
	bg.polygon = _slanted_quad(pos.x, pos.y, sz.x, sz.y, slant, rtl)
	bg.color = Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.90)
	parent.add_child(bg)
	var pts := _slanted_quad(pos.x, pos.y, sz.x, sz.y, slant, rtl)
	pts.append(pts[0])
	var rim := Line2D.new()
	rim.points = pts
	rim.width = 2.0
	rim.default_color = rim_col
	parent.add_child(rim)


func _add_fill_poly(parent: Node, col: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.color = col
	parent.add_child(p)
	return p


func _add_avatar(parent: Node, pos: Vector2, tex_path: String, side_col: Color, tag: String, is_left: bool) -> void:
	var holder := Control.new()
	holder.position = pos
	holder.size = Vector2(96, 86)
	parent.add_child(holder)

	var sl := 12.0
	var pts := PackedVector2Array([
		Vector2(sl, 0), Vector2(96, 0), Vector2(96 - sl, 86), Vector2(0, 86)
	]) if is_left else PackedVector2Array([
		Vector2(0, 0), Vector2(96 - sl, 0), Vector2(96, 86), Vector2(sl, 86)
	])
	var rim := Polygon2D.new()
	rim.polygon = pts
	rim.color = side_col
	rim.scale = Vector2(1.06, 1.06)
	rim.position = Vector2(-3.0, -2.5)
	holder.add_child(rim)

	var bg := Polygon2D.new()
	bg.polygon = pts
	bg.color = COL_OBSIDIAN
	holder.add_child(bg)

	if ResourceLoader.exists(tex_path):
		var tex := load(tex_path) as Texture2D
		if tex != null:
			holder.add_child(_make_slanted_portrait(tex, pts, Vector2(96, 86)))

	var badge_bg := Panel.new()
	badge_bg.position = Vector2(4 if is_left else 62, 64)
	badge_bg.size = Vector2(30, 20)
	badge_bg.rotation_degrees = -6.0 if is_left else 6.0
	badge_bg.add_theme_stylebox_override("panel", _style_box(side_col, COL_OBSIDIAN, 2))
	holder.add_child(badge_bg)
	var badge := Label.new()
	badge.text = tag
	badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 10)
	badge.add_theme_color_override("font_color", COL_OBSIDIAN)
	badge_bg.add_child(badge)


func _make_bar_text(parent: Node, pos: Vector2, sz: Vector2, txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.position = pos
	l.size = sz
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", COL_IVORY)
	l.add_theme_color_override("font_outline_color", COL_OBSIDIAN)
	l.add_theme_constant_override("outline_size", 4)
	parent.add_child(l)
	return l


func _make_pip(parent: Node, pos: Vector2) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = Vector2(13, 13)
	r.rotation_degrees = 45.0
	r.color = Color(0.14, 0.14, 0.18, 0.90)
	parent.add_child(r)
	return r


func _build_side_controls() -> void:
	var box := Control.new()
	box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	box.size = Vector2(80, 320)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

	var menu_btn := Button.new()
	menu_btn.text = "☰"
	menu_btn.tooltip_text = "Tạm dừng / Cài đặt (Esc)"
	menu_btn.position = Vector2(18, 198)
	menu_btn.size = Vector2(44, 44)
	menu_btn.rotation_degrees = -6.0
	menu_btn.focus_mode = Control.FOCUS_NONE
	menu_btn.add_theme_font_size_override("font_size", 19)
	menu_btn.add_theme_color_override("font_color", COL_IVORY)
	menu_btn.add_theme_stylebox_override("normal", _style_box(COL_PANEL, COL_GOLD, 2))
	menu_btn.add_theme_stylebox_override("hover", _style_box(COL_VERMILION, COL_IVORY, 2))
	menu_btn.pressed.connect(func() -> void: emit_signal("pause_requested"))
	box.add_child(menu_btn)

	_mute_btn = Button.new()
	_mute_btn.text = "🔇" if GameData.audio_muted else "🔊"
	_mute_btn.tooltip_text = "Tắt / Bật âm thanh"
	_mute_btn.position = Vector2(20, 254)
	_mute_btn.size = Vector2(44, 44)
	_mute_btn.rotation_degrees = 5.0
	_mute_btn.focus_mode = Control.FOCUS_NONE
	_mute_btn.add_theme_font_size_override("font_size", 18)
	_mute_btn.add_theme_color_override("font_color", COL_IVORY)
	_mute_btn.add_theme_stylebox_override("normal", _style_box(COL_PANEL, COL_IVORY, 1))
	_mute_btn.add_theme_stylebox_override("hover", _style_box(COL_VERMILION, COL_IVORY, 2))
	_mute_btn.pressed.connect(_toggle_mute)
	box.add_child(_mute_btn)


func _toggle_mute() -> void:
	GameData.audio_muted = not GameData.audio_muted
	GameData.save_data()
	AudioManager.refresh_volumes()
	if _mute_btn:
		_mute_btn.text = "🔇" if GameData.audio_muted else "🔊"
	if _pause_mute_btn:
		_pause_mute_btn.text = "Âm thanh: TẮT" if GameData.audio_muted else "Âm thanh: BẬT"


func _build_bottom_left_controls() -> void:
	var bl := Control.new()
	bl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl.offset_left = _safe_left
	bl.offset_top = -140 - _safe_bottom
	bl.offset_right = 560 + _safe_left
	bl.offset_bottom = -_safe_bottom
	bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bl)

	_keycap_panel = GameData.add_cut_frame(bl, Vector2(18, 46), Vector2(552, 74), Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.86), COL_IVORY, 14.0, 16.0, 12.0, Vector2(4, 4), COL_VERMILION, 1.6)

	var vbox := VBoxContainer.new()
	vbox.position = Vector2(24, 8)
	vbox.size = Vector2(510, 58)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 5)
	_keycap_panel.add_child(vbox)

	var row1 := Label.new()
	if GameData.mode == GameData.GameMode.AI_SPECTATOR:
		row1.text = "SPECTATOR  •  CẢ 2 VÕ SĨ TỰ CHIẾN ĐẤU"
	else:
		row1.text = "[A/D] Chạy  [Space] Nhảy  [F/S] Đỡ (0.18s PHẢN)  [Q khi bị đánh] THẾ THÂN"
	row1.add_theme_font_size_override("font_size", 11)
	row1.add_theme_color_override("font_color", COL_IVORY)
	vbox.add_child(row1)

	var row2 := Label.new()
	if GameData.mode == GameData.GameMode.AI_SPECTATOR:
		row2.text = "[Esc / ☰] Tạm dừng, tốc độ trận, đổi đấu sĩ hoặc chỉnh âm lượng"
	else:
		row2.text = "COMBO: J→J→J (Space hất tung / Q lướt đuổi / Z-X-C-R HỦY CHIÊU)"
	row2.add_theme_font_size_override("font_size", 11)
	row2.add_theme_color_override("font_color", COL_GOLD)
	vbox.add_child(row2)

	_touch_pad = Control.new()
	_touch_pad.size = Vector2(560, 138)
	_touch_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl.add_child(_touch_pad)

	# Slanted arcade-cut virtual movement rail with true multi-touch finger index tracking!
	GameData.add_cut_frame(_touch_pad, Vector2(16, 40), Vector2(186, 80), Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.84), COL_CYAN, 16.0, 16.0, 14.0, Vector2(4, 4), Color(0, 0, 0, 0), 2.2)
	_dpad_panel = Control.new()
	_dpad_panel.position = Vector2(16, 40)
	_dpad_panel.size = Vector2(186, 80)
	_dpad_panel.gui_input.connect(_on_dpad_input)
	_dpad_panel.mouse_exited.connect(func() -> void:
		if _dpad_touch_idx == -1:
			_set_dpad_dir(0)
	)
	_touch_pad.add_child(_dpad_panel)

	var dlbl := Label.new()
	dlbl.text = "◀      ▶"
	dlbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dlbl.add_theme_font_size_override("font_size", 22)
	dlbl.add_theme_color_override("font_color", COL_IVORY)
	_dpad_panel.add_child(dlbl)

	_dpad_thumb = Polygon2D.new()
	_dpad_thumb.polygon = GameData.make_cut_poly(Vector2(48, 56), 10.0, 0.0, 10.0, 0.0, 8.0)
	_dpad_thumb.position = Vector2(69, 12)
	_dpad_thumb.color = Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.44)
	_dpad_panel.add_child(_dpad_thumb)

	_make_touch_btn(_touch_pad, "NHẢY", "jump", Vector2(212, 38), Vector2(88, 78), Color(0.32, 0.92, 0.56))
	_make_touch_btn(_touch_pad, "ĐỠ", "block", Vector2(306, 44), Vector2(80, 74), COL_CYAN)
	_make_touch_btn(_touch_pad, "ĐÁNH", "attack", Vector2(392, 30), Vector2(114, 88), COL_VERMILION)


func _exit_tree() -> void:
	_dpad_touch_idx = -1
	_set_dpad_dir(0)


func _on_dpad_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _dpad_touch_idx == -1:
			_dpad_touch_idx = st.index
			_apply_dpad_x(st.position.x)
		elif not st.pressed and st.index == _dpad_touch_idx:
			_dpad_touch_idx = -1
			_set_dpad_dir(0)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _dpad_touch_idx:
			_apply_dpad_x(sd.position.x)
	elif event is InputEventMouseButton and _dpad_touch_idx == -1:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			_apply_dpad_x(mb.position.x)
		else:
			_set_dpad_dir(0)
	elif event is InputEventMouseMotion and _dpad_touch_idx == -1:
		var mm := event as InputEventMouseMotion
		if mm.button_mask != 0:
			_apply_dpad_x(mm.position.x)


func _apply_dpad_x(local_x: float) -> void:
	var half := _dpad_panel.size.x * 0.5
	var dx := local_x - half
	if absf(dx) < 12.0:
		_set_dpad_dir(0)
	elif dx < 0.0:
		_set_dpad_dir(-1)
	else:
		_set_dpad_dir(1)


func _set_dpad_dir(new_dir: int) -> void:
	if new_dir == _dpad_dir:
		return
	if _dpad_dir == -1:
		emit_signal("touch_action", "move_left", false)
	elif _dpad_dir == 1:
		emit_signal("touch_action", "move_right", false)
	_dpad_dir = new_dir
	if _dpad_dir == -1:
		emit_signal("touch_action", "move_left", true)
	elif _dpad_dir == 1:
		emit_signal("touch_action", "move_right", true)
	if _dpad_thumb:
		_dpad_thumb.position.x = 16.0 if _dpad_dir == -1 else (122.0 if _dpad_dir == 1 else 69.0)


func _make_touch_btn(parent: Node, txt: String, act: String, pos: Vector2, sz: Vector2, col: Color) -> void:
	var holder := Control.new()
	holder.position = pos
	holder.size = sz
	holder.pivot_offset = sz * 0.5
	parent.add_child(holder)
	GameData.add_cut_frame(holder, Vector2.ZERO, sz, Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.86), col, 14.0, 14.0, 10.0, Vector2(3, 4), col, 2.2)
	var btn := Button.new()
	btn.text = txt
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 18 if txt == "ĐÁNH" else 16)
	btn.add_theme_color_override("font_color", COL_IVORY)
	btn.button_down.connect(func() -> void:
		holder.scale = Vector2(0.92, 0.92)
		emit_signal("touch_action", act, true)
	)
	btn.button_up.connect(func() -> void:
		holder.scale = Vector2.ONE
		emit_signal("touch_action", act, false)
	)
	holder.add_child(btn)


func _refresh_touch_mode() -> void:
	if _touch_pad:
		_touch_pad.visible = GameData.show_touch_pad
	if _keycap_panel:
		_keycap_panel.visible = not GameData.show_touch_pad
	if _pause_touch_btn:
		_pause_touch_btn.text = "Cảm ứng: BẬT" if GameData.show_touch_pad else "Cảm ứng: TẮT"


func _build_skill_circles(p1_id: String) -> void:
	var br := Control.new()
	br.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br.offset_left = -660 - _safe_right
	br.offset_top = -148 - _safe_bottom
	br.offset_right = -_safe_right
	br.offset_bottom = -_safe_bottom
	br.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(br)

	var actions := ["dash", "skill_z", "skill_x", "skill_c", "skill_r"]
	var start_x := 22.0
	var gap := 124.0
	var y_wave := [28.0, 20.0, 26.0, 18.0, 10.0]
	var ring_tex: Texture2D = load(TEX_SKILL_RING) as Texture2D if ResourceLoader.exists(TEX_SKILL_RING) else null

	for i in 5:
		var meta: Dictionary = _skill_meta[i]
		var col: Color = meta["color"]
		var bx := start_x + i * gap
		var by: float = y_wave[i]
		var bsz := 94.0 if i == 4 else 88.0

		var btn := Button.new()
		btn.position = Vector2(bx, by)
		btn.size = Vector2(bsz, bsz)
		btn.pivot_offset = Vector2(bsz * 0.5, bsz * 0.5)
		btn.flat = true
		btn.focus_mode = Control.FOCUS_NONE
		var cost_val := int(meta.get("cost", 0))
		var dmg_val := int(meta.get("dmg", 0))
		if i == 0:
			btn.tooltip_text = "%s (%s) — Hồi: %.1fs" % [meta["name"], meta["key"], float(meta["cd"])]
		elif i == 4:
			btn.tooltip_text = "%s (%s) — Tuyệt kỹ (100%% Nộ) • Sát thương: %d" % [meta["name"], meta["key"], dmg_val]
		else:
			btn.tooltip_text = "%s (%s) — Hồi: %.1fs • Năng lượng: %d • Sát thương: %d" % [meta["name"], meta["key"], float(meta["cd"]), cost_val, dmg_val]

		var act_name: String = actions[i]
		btn.button_down.connect(func() -> void: emit_signal("touch_action", act_name, true))
		btn.button_up.connect(func() -> void: emit_signal("touch_action", act_name, false))
		br.add_child(btn)
		_skill_btns.append(btn)

		# Dark circular obsidian backdrop so icon pops cleanly
		var disc := Panel.new()
		disc.position = Vector2(8, 8)
		disc.size = Vector2(bsz - 16, bsz - 16)
		disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		disc.add_theme_stylebox_override("panel", _style_box(COL_OBSIDIAN, col, 1, int((bsz - 16) * 0.5)))
		btn.add_child(disc)

		var icon_path := "res://assets/icons/%s_%d.png" % [p1_id, i]
		var icon_rect := TextureRect.new()
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_rect.position = Vector2(10, 10)
		icon_rect.size = Vector2(bsz - 20, bsz - 20)
		if ResourceLoader.exists(icon_path):
			icon_rect.texture = load(icon_path) as Texture2D
		btn.add_child(icon_rect)
		_skill_icons.append(icon_rect)

		# Real bespoke shattering ink-brush kinetic ring PNG wrapping the icon!
		var ring := TextureRect.new()
		ring.texture = ring_tex
		ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ring.position = Vector2(-10, -10)
		ring.size = Vector2(bsz + 20, bsz + 20)
		ring.pivot_offset = ring.size * 0.5
		ring.modulate = col.lightened(0.32) if i < 4 else COL_GOLD
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(ring)
		_skill_rings.append(ring)

		# Vertical cooldown wipe overlay
		var wipe := ColorRect.new()
		wipe.color = Color(0.02, 0.02, 0.04, 0.78)
		wipe.position = Vector2(10, 10)
		wipe.size = Vector2(bsz - 20, 0)
		wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wipe.visible = false
		btn.add_child(wipe)
		_skill_wipes.append(wipe)

		var cd_lbl := Label.new()
		cd_lbl.text = "0%" if i == 4 else ""
		cd_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cd_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cd_lbl.add_theme_font_size_override("font_size", 21 if i == 4 else 24)
		cd_lbl.add_theme_color_override("font_color", COL_GOLD)
		cd_lbl.add_theme_color_override("font_outline_color", COL_OBSIDIAN)
		cd_lbl.add_theme_constant_override("outline_size", 6)
		btn.add_child(cd_lbl)
		_skill_cd_lbls.append(cd_lbl)

		# Asymmetrical slanted cut-corner keycap stamp breaking out of bottom-left!
		var key_holder := GameData.add_cut_frame(br, Vector2(bx - 8, by + bsz - 30), Vector2(30, 28), COL_IVORY, COL_OBSIDIAN, 7.0, 7.0, 5.0, Vector2(2, 3), Color(0, 0, 0, 0), 2.0)
		var key_badge := Label.new()
		key_badge.text = meta["key"]
		key_badge.size = Vector2(30, 28)
		key_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key_badge.add_theme_font_size_override("font_size", 13)
		key_badge.add_theme_color_override("font_color", COL_OBSIDIAN)
		key_holder.add_child(key_badge)

		# Slanted cut-corner micro caption ribbon under each ring (clips cleanly for long skill names!)
		var name_holder := GameData.add_cut_frame(br, Vector2(bx - 12, by + bsz + 2), Vector2(114, 21), Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.92), col, 6.0, 6.0, 6.0, Vector2(2, 2), col, 1.4)
		var name_txt := str(meta["name"]).to_upper()
		var name_lbl := Label.new()
		name_lbl.text = name_txt
		name_lbl.position = Vector2(7, 0)
		name_lbl.size = Vector2(100, 21)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_lbl.add_theme_font_size_override("font_size", 8 if name_txt.length() >= 15 else 9)
		name_lbl.add_theme_color_override("font_color", COL_IVORY)
		name_holder.add_child(name_lbl)


func _build_center_overlays() -> void:
	_banner_lbl = Label.new()
	_banner_lbl.visible = false
	_banner_lbl.set_anchors_preset(Control.PRESET_CENTER)
	_banner_lbl.offset_left = -360
	_banner_lbl.offset_right = 360
	_banner_lbl.offset_top = -120
	_banner_lbl.offset_bottom = 60
	_banner_lbl.pivot_offset = Vector2(360, 90)
	_banner_lbl.rotation_degrees = -4.0
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_lbl.add_theme_font_size_override("font_size", 68)
	_banner_lbl.add_theme_color_override("font_color", COL_IVORY)
	_banner_lbl.add_theme_color_override("font_outline_color", COL_VERMILION)
	_banner_lbl.add_theme_constant_override("outline_size", 14)
	add_child(_banner_lbl)

	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(1, 1, 1, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.visible = false
	add_child(_flash_rect)

	# Ripped-paper editorial Ultimate Cut-In Slash!
	_cutin_root = Control.new()
	_cutin_root.visible = false
	_cutin_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cutin_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cutin_root)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.80)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_root.add_child(dim)

	_cutin_band = Control.new()
	_cutin_band.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	_cutin_band.offset_left = -80
	_cutin_band.offset_right = 80
	_cutin_band.offset_top = -170
	_cutin_band.offset_bottom = 170
	_cutin_band.rotation_degrees = -4.2
	_cutin_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_root.add_child(_cutin_band)

	if ResourceLoader.exists(TEX_TORN_BANNER):
		_cutin_art = TextureRect.new()
		_cutin_art.texture = load(TEX_TORN_BANNER) as Texture2D
		_cutin_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_cutin_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_cutin_art.position = Vector2(-60, -40)
		_cutin_art.size = Vector2(1560, 420)
		_cutin_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cutin_band.add_child(_cutin_art)

	var eye_pts := PackedVector2Array([Vector2(154, 58), Vector2(562, 58), Vector2(522, 278), Vector2(114, 278)])
	var eye_sh := Polygon2D.new()
	eye_sh.polygon = eye_pts
	eye_sh.position = Vector2(8, 8)
	eye_sh.color = Color(COL_VERMILION.r, COL_VERMILION.g, COL_VERMILION.b, 0.72)
	_cutin_band.add_child(eye_sh)
	var eye_bg := Polygon2D.new()
	eye_bg.polygon = eye_pts
	eye_bg.color = COL_OBSIDIAN
	_cutin_band.add_child(eye_bg)

	_cutin_img = TextureRect.new()
	_cutin_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cutin_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cutin_img.clip_contents = true
	_cutin_img.position = Vector2(150, 62)
	_cutin_img.size = Vector2(376, 212)
	_cutin_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_band.add_child(_cutin_img)

	var eye_rim := Line2D.new()
	var eye_closed := eye_pts.duplicate()
	eye_closed.append(eye_pts[0])
	eye_rim.points = eye_closed
	eye_rim.width = 4.0
	eye_rim.default_color = COL_IVORY
	_cutin_band.add_child(eye_rim)

	var eye_tag := Label.new()
	eye_tag.text = "ULTIMATE // R"
	eye_tag.position = Vector2(128, 36)
	eye_tag.size = Vector2(160, 20)
	eye_tag.add_theme_font_size_override("font_size", 11)
	eye_tag.add_theme_color_override("font_color", COL_GOLD)
	eye_tag.add_theme_constant_override("outline_size", 4)
	_cutin_band.add_child(eye_tag)

	_cutin_sub = Label.new()
	_cutin_sub.position = Vector2(560, 82)
	_cutin_sub.size = Vector2(720, 38)
	_cutin_sub.add_theme_font_size_override("font_size", 22)
	_cutin_sub.add_theme_color_override("font_color", COL_GOLD)
	_cutin_sub.add_theme_constant_override("outline_size", 6)
	_cutin_band.add_child(_cutin_sub)

	_cutin_name = Label.new()
	_cutin_name.position = Vector2(560, 122)
	_cutin_name.size = Vector2(760, 118)
	_cutin_name.add_theme_font_size_override("font_size", 58)
	_cutin_name.add_theme_color_override("font_color", COL_IVORY)
	_cutin_name.add_theme_color_override("font_outline_color", COL_OBSIDIAN)
	_cutin_name.add_theme_constant_override("outline_size", 12)
	_cutin_band.add_child(_cutin_name)


func _build_vs_intro() -> void:
	_vs_root = Control.new()
	_vs_root.visible = false
	_vs_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vs_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vs_root)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.86)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vs_root.add_child(bg)

	if ResourceLoader.exists(TEX_COLLAGE):
		var col_bg := TextureRect.new()
		col_bg.texture = load(TEX_COLLAGE) as Texture2D
		col_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		col_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		col_bg.position = Vector2(360, 80)
		col_bg.size = Vector2(560, 560)
		col_bg.modulate.a = 0.55
		col_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_vs_root.add_child(col_bg)

	_vs_p1_panel = Control.new()
	_vs_p1_panel.size = Vector2(360, 240)
	_vs_p1_panel.pivot_offset = Vector2(180, 120)
	_vs_p1_panel.rotation_degrees = -4.0
	_vs_root.add_child(_vs_p1_panel)

	_vs_p2_panel = Control.new()
	_vs_p2_panel.size = Vector2(360, 240)
	_vs_p2_panel.pivot_offset = Vector2(180, 120)
	_vs_p2_panel.rotation_degrees = 4.0
	_vs_root.add_child(_vs_p2_panel)

	_vs_lbl = Label.new()
	_vs_lbl.text = "VS"
	_vs_lbl.set_anchors_preset(Control.PRESET_CENTER)
	_vs_lbl.offset_left = -120
	_vs_lbl.offset_right = 120
	_vs_lbl.offset_top = -60
	_vs_lbl.offset_bottom = 60
	_vs_lbl.pivot_offset = Vector2(120, 60)
	_vs_lbl.rotation_degrees = -6.0
	_vs_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vs_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_vs_lbl.add_theme_font_size_override("font_size", 104)
	_vs_lbl.add_theme_color_override("font_color", COL_IVORY)
	_vs_lbl.add_theme_color_override("font_outline_color", COL_VERMILION)
	_vs_lbl.add_theme_constant_override("outline_size", 16)
	_vs_root.add_child(_vs_lbl)

	_vs_banter_lbl = Label.new()
	_vs_banter_lbl.set_anchors_preset(Control.PRESET_CENTER)
	_vs_banter_lbl.offset_left = -460
	_vs_banter_lbl.offset_right = 460
	_vs_banter_lbl.offset_top = 142
	_vs_banter_lbl.offset_bottom = 186
	_vs_banter_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vs_banter_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_vs_banter_lbl.add_theme_font_size_override("font_size", 17)
	_vs_banter_lbl.add_theme_color_override("font_color", COL_GOLD)
	_vs_banter_lbl.add_theme_constant_override("outline_size", 5)
	_vs_root.add_child(_vs_banter_lbl)


func show_vs_intro(p1_data: Dictionary, p2_data: Dictionary) -> void:
	for c in _vs_p1_panel.get_children():
		c.queue_free()
	for c in _vs_p2_panel.get_children():
		c.queue_free()
	_fill_vs_panel(_vs_p1_panel, p1_data, COL_CYAN, true)
	_fill_vs_panel(_vs_p2_panel, p2_data, COL_VERMILION, false)
	if _vs_banter_lbl:
		_vs_banter_lbl.text = GameData.get_banter(GameData.p1_id, GameData.p2_id)

	_vs_root.visible = true
	_vs_root.modulate.a = 1.0
	var vp := get_viewport().get_visible_rect().size
	var cy := vp.y * 0.5 - 120.0
	_vs_p1_panel.position = Vector2(-420, cy)
	_vs_p2_panel.position = Vector2(vp.x + 60, cy)
	_vs_lbl.scale = Vector2(2.4, 2.4)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_vs_p1_panel, "position:x", vp.x * 0.5 - 454.0, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(_vs_p2_panel, "position:x", vp.x * 0.5 + 94.0, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(_vs_lbl, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(0.45)
	tw.tween_property(_vs_root, "modulate:a", 0.0, 0.22)
	tw.chain().tween_callback(func() -> void: _vs_root.visible = false)


func _fill_vs_panel(panel: Control, f: Dictionary, border_col: Color, is_left: bool) -> void:
	var sl := 26.0
	var pts := PackedVector2Array([
		Vector2(sl, 0), Vector2(360, 0), Vector2(360 - sl, 240), Vector2(0, 240)
	]) if is_left else PackedVector2Array([
		Vector2(0, 0), Vector2(360 - sl, 0), Vector2(360, 240), Vector2(sl, 240)
	])
	var rim := Polygon2D.new()
	rim.polygon = pts
	rim.color = border_col
	rim.scale = Vector2(1.03, 1.03)
	rim.position = Vector2(-5.0, -3.5)
	panel.add_child(rim)
	var bg := Polygon2D.new()
	bg.polygon = pts
	bg.color = COL_OBSIDIAN
	panel.add_child(bg)
	if ResourceLoader.exists(f["portrait"]):
		var tex := load(f["portrait"]) as Texture2D
		if tex != null:
			panel.add_child(_make_slanted_portrait(tex, pts, Vector2(360, 240)))
	var strip := Panel.new()
	strip.position = Vector2(20, 192)
	strip.size = Vector2(320, 42)
	strip.rotation_degrees = -2.0 if is_left else 2.0
	strip.add_theme_stylebox_override("panel", _style_box(Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.94), border_col, 2))
	panel.add_child(strip)
	var nm := Label.new()
	nm.text = str(f["name"]).to_upper()
	nm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nm.add_theme_font_size_override("font_size", 22)
	nm.add_theme_color_override("font_color", COL_IVORY)
	strip.add_child(nm)


func _build_pause_modal() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.visible = false
	_pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.82)
	add_child(_pause_overlay)

	_pause_panel = Control.new()
	_pause_panel.visible = false
	_pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	_pause_panel.offset_left = -282
	_pause_panel.offset_right = 282
	_pause_panel.offset_top = -316
	_pause_panel.offset_bottom = 316
	_pause_panel.pivot_offset = Vector2(282, 316)
	_pause_panel.rotation_degrees = -0.8
	add_child(_pause_panel)
	GameData.add_cut_frame(_pause_panel, Vector2.ZERO, Vector2(564, 632), Color(0.055, 0.055, 0.075, 0.98), COL_IVORY, 36.0, 36.0, 18.0, Vector2(10, 12), COL_VERMILION, 2.6)
	var pause_tape := ColorRect.new()
	pause_tape.position = Vector2(440, -10)
	pause_tape.size = Vector2(118, 22)
	pause_tape.rotation_degrees = 24.0
	pause_tape.color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.92)
	pause_tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_panel.add_child(pause_tape)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 42)
	margin.add_theme_constant_override("margin_right", 42)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 24)
	_pause_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var kicker := Label.new()
	kicker.text = "MATCH CONTROL  •  SHINOBI DUO"
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker.add_theme_font_size_override("font_size", 10)
	kicker.add_theme_color_override("font_color", COL_VERMILION)
	vbox.add_child(kicker)

	var title := Label.new()
	title.text = "PAUSED  •  TẠM DỪNG"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", COL_IVORY)
	vbox.add_child(title)

	_add_slider_row(vbox, "Nhạc nền (BGM)", GameData.bgm_volume, func(v: float) -> void:
		GameData.bgm_volume = v
		AudioManager.refresh_volumes()
		GameData.save_data()
	)
	_add_slider_row(vbox, "Hiệu ứng (SFX)", GameData.sfx_volume, func(v: float) -> void:
		GameData.sfx_volume = v
		GameData.save_data()
		AudioManager.play_sfx("ui_hover", 0.04, 0.7)
	)

	var toggle_row := HBoxContainer.new()
	toggle_row.add_theme_constant_override("separation", 8)
	vbox.add_child(toggle_row)

	_pause_mute_btn = _make_modal_btn(
		"Âm thanh: TẮT" if GameData.audio_muted else "Âm thanh: BẬT",
		Color(0.11, 0.11, 0.15), COL_IVORY, COL_RULE, _toggle_mute
	)
	_pause_mute_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_mute_btn.add_theme_font_size_override("font_size", 13)
	toggle_row.add_child(_pause_mute_btn)

	_pause_touch_btn = _make_modal_btn(
		"Cảm ứng: BẬT" if GameData.show_touch_pad else "Cảm ứng: TẮT",
		Color(0.11, 0.11, 0.15), COL_IVORY, COL_RULE,
		func() -> void:
			GameData.show_touch_pad = not GameData.show_touch_pad
			GameData.save_data()
			_refresh_touch_mode()
			AudioManager.play_sfx("ui_click", 0.04, 0.8)
	)
	_pause_touch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_touch_btn.add_theme_font_size_override("font_size", 13)
	toggle_row.add_child(_pause_touch_btn)

	_pause_fps_btn = _make_modal_btn(
		"FPS: %d ↻" % GameData.target_fps,
		Color(0.09, 0.14, 0.18), COL_CYAN, COL_CYAN,
		func() -> void:
			GameData.target_fps = 30 if GameData.target_fps == 60 else 60
			Engine.max_fps = GameData.target_fps
			GameData.save_data()
			_pause_fps_btn.text = "FPS: %d ↻" % GameData.target_fps
			AudioManager.play_sfx("ui_click", 0.04, 0.85)
	)
	_pause_fps_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_fps_btn.add_theme_font_size_override("font_size", 13)
	toggle_row.add_child(_pause_fps_btn)

	if GameData.mode == GameData.GameMode.TRAINING:
		var trow := HBoxContainer.new()
		trow.add_theme_constant_override("separation", 8)
		vbox.add_child(trow)

		var reset_btn := _make_modal_btn("Hồi HP/Nộ", Color(0.09, 0.18, 0.14), Color(0.76, 1.0, 0.84), Color(0.28, 0.86, 0.54), func() -> void:
			emit_signal("training_reset_requested")
			emit_signal("pause_requested")
		)
		reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		trow.add_child(reset_btn)

		_pause_dummy_btn = _make_modal_btn(
			"Tự đỡ: BẬT" if GameData.dummy_auto_block else "Tự đỡ: TẮT",
			Color(0.16, 0.14, 0.08), COL_GOLD, COL_GOLD,
			func() -> void:
				GameData.dummy_auto_block = not GameData.dummy_auto_block
				_pause_dummy_btn.text = "Tự đỡ: BẬT" if GameData.dummy_auto_block else "Tự đỡ: TẮT"
				AudioManager.play_sfx("ui_click", 0.04, 0.8)
		)
		_pause_dummy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		trow.add_child(_pause_dummy_btn)

		var trow2 := HBoxContainer.new()
		trow2.add_theme_constant_override("separation", 8)
		vbox.add_child(trow2)

		_pause_parry_btn = _make_modal_btn(
			"Tự phản đòn: BẬT" if GameData.dummy_auto_parry else "Tự phản đòn: TẮT",
			Color(0.18, 0.10, 0.14), COL_IVORY, COL_VERMILION,
			func() -> void:
				GameData.dummy_auto_parry = not GameData.dummy_auto_parry
				_pause_parry_btn.text = "Tự phản đòn: BẬT" if GameData.dummy_auto_parry else "Tự phản đòn: TẮT"
				AudioManager.play_sfx("ui_click", 0.04, 0.8)
		)
		_pause_parry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		trow2.add_child(_pause_parry_btn)

		_pause_hitbox_btn = _make_modal_btn(
			"Hitbox: BẬT" if GameData.show_hitboxes else "Hitbox: TẮT",
			Color(0.09, 0.15, 0.20), COL_CYAN, COL_CYAN,
			func() -> void:
				GameData.show_hitboxes = not GameData.show_hitboxes
				_pause_hitbox_btn.text = "Hitbox: BẬT" if GameData.show_hitboxes else "Hitbox: TẮT"
				AudioManager.play_sfx("ui_click", 0.04, 0.8)
		)
		_pause_hitbox_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		trow2.add_child(_pause_hitbox_btn)

		_pause_rig_btn = _make_modal_btn(
			"Rig 2D (Arashi): BẬT" if GameData.use_skeleton_rig else "Rig 2D (Arashi): TẮT",
			Color(0.14, 0.11, 0.22), COL_IVORY, COL_RULE,
			func() -> void:
				GameData.use_skeleton_rig = not GameData.use_skeleton_rig
				_pause_rig_btn.text = "Rig 2D (Arashi): BẬT" if GameData.use_skeleton_rig else "Rig 2D (Arashi): TẮT"
				AudioManager.play_sfx("ui_click", 0.04, 0.8)
				emit_signal("rig_toggle_requested")
		)
		vbox.add_child(_pause_rig_btn)

	if GameData.mode == GameData.GameMode.AI_SPECTATOR:
		_pause_speed_btn = _make_modal_btn(
			"Tốc độ trận: 1.0×  ↻",
			Color(0.10, 0.14, 0.20), COL_CYAN, COL_CYAN,
			func() -> void:
				var speeds := [0.5, 1.0, 2.0]
				_sim_speed_idx = (_sim_speed_idx + 1) % speeds.size()
				var spd: float = speeds[_sim_speed_idx]
				_pause_speed_btn.text = "Tốc độ trận: %.1f×  ↻" % spd
				AudioManager.play_sfx("ui_click", 0.04, 0.8)
				emit_signal("speed_changed", spd)
		)
		vbox.add_child(_pause_speed_btn)

	vbox.add_child(_make_modal_btn("▶  TIẾP TỤC", COL_IVORY, COL_OBSIDIAN, COL_OBSIDIAN, func() -> void:
		emit_signal("pause_requested")
	))
	vbox.add_child(_make_modal_btn("↻  ĐẤU LẠI", Color(0.12, 0.12, 0.16), COL_IVORY, COL_RULE, func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, 0.85)
		emit_signal("rematch_requested")
	))
	vbox.add_child(_make_modal_btn("ĐỔI VÕ SĨ", Color(0.12, 0.12, 0.16), COL_IVORY, COL_RULE, func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, 0.85)
		emit_signal("select_requested")
	))
	vbox.add_child(_make_modal_btn("VỀ MENU CHÍNH", Color(0.26, 0.07, 0.09), COL_IVORY, COL_VERMILION, func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, 0.85)
		emit_signal("exit_to_menu")
	))


func _add_slider_row(parent: VBoxContainer, label_txt: String, init_val: float, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(148, 26)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", COL_IVORY)
	row.add_child(lbl)

	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = init_val
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(func(v: float) -> void: on_change.call(v))
	row.add_child(sl)


func _make_modal_btn(txt: String, bg: Color, fg: Color, border: Color, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 42)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", fg)
	var sb_n := _style_box(bg, border, 2, 0)
	sb_n.corner_radius_top_left = 14
	sb_n.corner_radius_bottom_right = 14
	sb_n.skew = Vector2(-0.18, 0.0)
	var sb_h := _style_box(bg.lightened(0.14) if bg != COL_IVORY else COL_GOLD, COL_IVORY if bg != COL_IVORY else COL_OBSIDIAN, 2, 0)
	sb_h.corner_radius_top_left = 14
	sb_h.corner_radius_bottom_right = 14
	sb_h.skew = Vector2(-0.18, 0.0)
	b.add_theme_stylebox_override("normal", sb_n)
	b.add_theme_stylebox_override("hover", sb_h)
	b.pressed.connect(on_press)
	return b


func set_pause_visible(show: bool) -> void:
	_pause_overlay.visible = show
	_pause_panel.visible = show
	_refresh_touch_mode()


func flash_screen(col: Color, alpha: float = 0.45, dur: float = 0.22) -> void:
	_flash_rect.visible = true
	_flash_rect.color = Color(col.r, col.g, col.b, alpha)
	var tw := create_tween()
	tw.tween_property(_flash_rect, "color:a", 0.0, dur)
	tw.chain().tween_callback(func() -> void: _flash_rect.visible = false)


func update_stats(slot: int, hp: float, max_hp: float, energy: float, max_energy: float, ult_pct: float) -> void:
	if slot == 1:
		_p1_hp.max_value = max_hp
		_p1_hp.value = hp
		_update_bar_poly(_p1_hp_poly, Vector2(114, 41), Vector2(396, 26), hp / maxf(1.0, max_hp), 16.0, false)
		var hp_txt := "%.0f / %.0f" % [hp, max_hp]
		if hp_txt != _p1_hp_txt_cache:
			_p1_hp_txt_cache = hp_txt
			_p1_hp_lbl.text = hp_txt
		_p1_en.max_value = max_energy
		_p1_en.value = energy
		_update_bar_poly(_p1_en_poly, Vector2(114, 72), Vector2(248, 10), energy / maxf(1.0, max_energy), 8.0, false)
		_p1_low_hp = (hp / maxf(1.0, max_hp)) <= 0.25 and hp > 0.0
		_ult_ready = ult_pct >= 100.0
		var ult_txt := "SẴN!" if _ult_ready else ("%d%%" % int(ult_pct))
		if ult_txt != _p1_ult_txt_cache:
			_p1_ult_txt_cache = ult_txt
			_skill_cd_lbls[4].text = ult_txt
			if not _ult_ready:
				_skill_btns[4].modulate = Color(0.76, 0.78, 0.84)
		for i in range(1, 4):
			var cost: float = float(_skill_meta[i].get("cost", 0.0))
			var afford := energy >= cost
			if afford != _p1_en_afford_cache[i] and _skill_icons.size() > i:
				_p1_en_afford_cache[i] = afford
				_skill_icons[i].modulate = Color(1, 1, 1) if afford else Color(0.42, 0.44, 0.52)
	else:
		_p2_hp.max_value = max_hp
		_p2_hp.value = hp
		_update_bar_poly(_p2_hp_poly, Vector2(20, 41), Vector2(396, 26), hp / maxf(1.0, max_hp), 16.0, true)
		var hp_txt2 := "%.0f / %.0f" % [hp, max_hp]
		if hp_txt2 != _p2_hp_txt_cache:
			_p2_hp_txt_cache = hp_txt2
			_p2_hp_lbl.text = hp_txt2
		_p2_en.max_value = max_energy
		_p2_en.value = energy
		_update_bar_poly(_p2_en_poly, Vector2(180, 72), Vector2(248, 10), energy / maxf(1.0, max_energy), 8.0, true)
		_p2_low_hp = (hp / maxf(1.0, max_hp)) <= 0.25 and hp > 0.0


func update_skill_cd(slot: int, skill_idx: int, remaining: float, total: float) -> void:
	if slot != 1 or skill_idx < 0 or skill_idx >= 4:
		return
	var wipe := _skill_wipes[skill_idx]
	var max_h := 68.0
	if remaining > 0.05:
		var ratio := clampf(remaining / maxf(0.1, total), 0.0, 1.0)
		if not wipe.visible:
			wipe.visible = true
			_skill_btns[skill_idx].modulate = Color(0.72, 0.72, 0.78)
		wipe.size.y = max_h * ratio
		wipe.position.y = 10.0 + max_h * (1.0 - ratio)
		var txt := ("%.1f" % remaining) if remaining < 1.0 else ("%d" % int(ceil(remaining)))
		if txt != _skill_cd_cache[skill_idx]:
			_skill_cd_cache[skill_idx] = txt
			_skill_cd_lbls[skill_idx].text = txt
	elif wipe.visible or _skill_cd_cache[skill_idx] != "":
		wipe.visible = false
		_skill_cd_cache[skill_idx] = ""
		_skill_cd_lbls[skill_idx].text = ""
		_skill_btns[skill_idx].modulate = Color(1, 1, 1)


func update_combo(slot: int, combo: int) -> void:
	var lbl := _p1_combo_lbl if slot == 1 else _p2_combo_lbl
	if lbl == null:
		return
	if combo < 2:
		lbl.text = ""
		return
	var rank := ""
	var col := COL_IVORY
	if combo >= 9:
		rank = "\nTHẦN THÁNH!"
		col = COL_CYAN
	elif combo >= 6:
		rank = "\nMÃN NHÃN!"
		col = COL_VERMILION.lightened(0.18)
	elif combo >= 4:
		rank = "\nTUYỆT VỜI!"
		col = COL_GOLD
	else:
		rank = "\nLIÊN KÍCH"
		col = COL_IVORY
	lbl.text = "%d HIT%s" % [combo, rank]
	lbl.add_theme_color_override("font_color", col)
	lbl.pivot_offset = lbl.size * 0.5
	lbl.scale = Vector2(1.42, 1.42)
	lbl.create_tween().tween_property(lbl, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func update_awakening(slot: int, active: bool) -> void:
	var lbl := _p1_awaken_badge if slot == 1 else _p2_awaken_badge
	if lbl != null:
		lbl.visible = active


func update_sub_status(slot: int, cd_remaining: float, ready: bool) -> void:
	var lbl := _p1_sub_lbl if slot == 1 else _p2_sub_lbl
	if lbl == null:
		return
	var state_key := 999 if ready else (int(ceil(cd_remaining)) if cd_remaining > 0.05 else -1)
	var prev_key := _p1_sub_state if slot == 1 else _p2_sub_state
	if state_key == prev_key:
		return
	if slot == 1:
		_p1_sub_state = state_key
	else:
		_p2_sub_state = state_key
	if ready:
		lbl.text = "THẾ THÂN: SẴN"
		lbl.add_theme_color_override("font_color", Color(0.58, 1.0, 0.72))
	elif cd_remaining > 0.05:
		lbl.text = "THẾ THÂN: %ds" % state_key
		lbl.add_theme_color_override("font_color", Color(0.76, 0.78, 0.84))
	else:
		lbl.text = "THẾ THÂN: 30 NL"
		lbl.add_theme_color_override("font_color", COL_GOLD)


func update_round_info(round_num: int, p1_wins: int, p2_wins: int) -> void:
	_round_lbl.text = "HIỆP %d" % round_num
	for i in 2:
		_p1_pips[i].color = COL_CYAN if i < p1_wins else Color(0.14, 0.14, 0.18, 0.90)
		_p2_pips[i].color = COL_VERMILION if i < p2_wins else Color(0.14, 0.14, 0.18, 0.90)


func update_timer(sec: int) -> void:
	_timer_lbl.text = "%d" % sec
	_timer_lbl.add_theme_color_override("font_color", COL_VERMILION if sec <= 10 else COL_IVORY)


func update_training_telemetry(last_dmg: float, combo_dmg: float, max_combo: int, p1_lock_f: int, dummy_stun_f: int) -> void:
	if _training_lbl == null:
		return
	_training_lbl.text = "LAST: %.0f  |  COMBO: %.0f  |  MAX: %d HIT  |  LOCK: %df  |  STUN: %df" % [last_dmg, combo_dmg, max_combo, p1_lock_f, dummy_stun_f]


func show_banner(text_val: String, duration: float = 0.8) -> void:
	_banner_lbl.text = text_val
	_banner_lbl.visible = true
	_banner_lbl.modulate.a = 1.0
	_banner_lbl.scale = Vector2(1.26, 1.26)
	var tw := create_tween()
	tw.tween_property(_banner_lbl, "scale", Vector2(1, 1), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(0.14, duration - 0.28))
	tw.tween_property(_banner_lbl, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(func() -> void: _banner_lbl.visible = false)


func play_ultimate_cutin(fighter_data: Dictionary, _slot: int) -> void:
	var accent: Color = fighter_data["accent"]
	if _cutin_art != null:
		_cutin_art.modulate = Color.WHITE.lerp(accent, 0.42)
	# Auto-prefer dedicated wide eye cut-in (res://assets/cutins/<id>.png) else tight upper-face AtlasTexture crop!
	var fid := str(fighter_data.get("name", "")).to_lower()
	var dedicated_path := "res://assets/cutins/%s.png" % fid
	var tex_path: String = fighter_data["cutin"]
	if ResourceLoader.exists(dedicated_path):
		_cutin_img.texture = load(dedicated_path) as Texture2D
	elif ResourceLoader.exists(tex_path):
		var src_tex := load(tex_path) as Texture2D
		if src_tex != null:
			var ts := src_tex.get_size()
			var at := AtlasTexture.new()
			at.atlas = src_tex
			at.region = Rect2(ts.x * 0.08, ts.y * 0.08, ts.x * 0.84, ts.y * 0.44)
			_cutin_img.texture = at
	_cutin_sub.text = "SPECIAL FEATURE  •  TUYỆT KỸ  //  %s" % str(fighter_data["name"]).to_upper()
	_cutin_name.text = "%s!" % str(fighter_data["ult_name"]).to_upper()

	_cutin_root.visible = true
	_cutin_root.modulate.a = 1.0
	_cutin_band.position.x = -1400.0
	var tw := create_tween()
	tw.tween_property(_cutin_band, "position:x", -90.0, 0.15).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cutin_band, "position:x", -34.0, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_cutin_band, "position:x", 1420.0, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_cutin_root, "modulate:a", 0.0, 0.16)
	tw.chain().tween_callback(func() -> void: _cutin_root.visible = false)
