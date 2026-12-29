extends Control
## Main Menu (v3.5 Avant-Garde Edition) — Ripped-Paper Editorial Collage × Kinetic Brush-Slash Anime Cover.
## Uses bespoke transparent PNG art in res://assets/ui/, diagonal Polygon2D wedges, skewed alternating buttons.

const COL_OBSIDIAN := Color(0.04, 0.04, 0.055)
const COL_CHARCOAL := Color(0.075, 0.075, 0.095, 0.96)
const COL_IVORY := Color(0.957, 0.937, 0.902)
const COL_VERMILION := Color(0.902, 0.141, 0.180)
const COL_GOLD := Color(0.969, 0.776, 0.192)
const COL_CYAN := Color(0.122, 0.839, 1.0)
const COL_JADE := Color(0.24, 0.88, 0.54)
const COL_RULE := Color(0.957, 0.937, 0.902, 0.28)

const TEX_LOGO := "res://assets/ui/logo_shinobi_duo.png"
const TEX_BTN_IVORY := "res://assets/ui/btn_slash_ivory.png"
const TEX_BTN_OBSIDIAN := "res://assets/ui/btn_slash_obsidian.png"
const TEX_COLLAGE := "res://assets/ui/zine_collage.png"
const TEX_TORN_BANNER := "res://assets/ui/banner_ripped_finale.png"

var _help_panel: Control
var _help_overlay: ColorRect
var _ach_panel: Control
var _ach_overlay: ColorRect


func _style_flat(bg: Color, border: Color, bw: int = 1, bw_left: int = -1, bw_top: int = -1, radius: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	if bw_left >= 0:
		sb.border_width_left = bw_left
	if bw_top >= 0:
		sb.border_width_top = bw_top
	sb.set_corner_radius_all(radius)
	if radius == 0:
		sb.corner_radius_top_left = 12
		sb.corner_radius_bottom_right = 12
		sb.skew = Vector2(-0.18, 0.0)
	return sb


func _add_poly(pts: PackedVector2Array, col: Color, parent: Node = self) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = pts
	p.color = col
	parent.add_child(p)
	return p


func _add_tex_deco(path: String, pos: Vector2, sz: Vector2, rot_deg: float, alpha: float = 1.0, flip_h: bool = false, parent: Node = self) -> TextureRect:
	if not ResourceLoader.exists(path):
		return null
	var tr := TextureRect.new()
	tr.texture = load(path) as Texture2D
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.position = pos
	tr.size = sz
	tr.pivot_offset = sz * 0.5
	tr.rotation_degrees = rot_deg
	tr.flip_h = flip_h
	tr.modulate.a = alpha
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tr)
	return tr


func _add_barcode(pos: Vector2, height: float = 24.0) -> void:
	var pattern := [2, 1, 3, 1, 1, 2, 1, 3, 2, 1, 1, 2, 3, 1, 2, 1, 1, 2]
	var x := pos.x
	for i in pattern.size():
		var w := float(pattern[i])
		if i % 2 == 0:
			var bar := ColorRect.new()
			bar.position = Vector2(x, pos.y)
			bar.size = Vector2(w * 1.35, height)
			bar.rotation_degrees = -4.0
			bar.color = Color(COL_IVORY.r, COL_IVORY.g, COL_IVORY.b, 0.78)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(bar)
		x += w * 1.35 + 1.3


func _ready() -> void:
	AudioManager.play_bgm("menu")
	var bg_path := "res://assets/menu_bg.png"
	if ResourceLoader.exists(bg_path):
		var bg := TextureRect.new()
		bg.texture = load(bg_path) as Texture2D
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.pivot_offset = Vector2(640, 360)
		add_child(bg)
		var btw := bg.create_tween().set_loops()
		btw.tween_property(bg, "scale", Vector2(1.045, 1.045), 7.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		btw.tween_property(bg, "scale", Vector2.ONE, 7.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		var solid := ColorRect.new()
		solid.color = COL_OBSIDIAN
		solid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(solid)

	# Non-rectangular diagonal torn obsidian wedge backdrop on left (cuts dramatically toward heroes!)
	_add_poly(PackedVector2Array([
		Vector2(0, 0), Vector2(730, 0),
		Vector2(660, 180), Vector2(695, 290), Vector2(585, 490), Vector2(618, 560), Vector2(538, 720),
		Vector2(0, 720),
	]), Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.88))

	# Soft secondary shadow slice for depth
	_add_poly(PackedVector2Array([
		Vector2(730, 0), Vector2(768, 0),
		Vector2(620, 490), Vector2(578, 720), Vector2(538, 720),
		Vector2(618, 560), Vector2(585, 490), Vector2(695, 290), Vector2(660, 180),
	]), Color(COL_VERMILION.r, COL_VERMILION.g, COL_VERMILION.b, 0.18))

	# Thin razor-sharp diagonal crimson slash line slicing the screen
	_add_poly(PackedVector2Array([
		Vector2(726, 0), Vector2(735, 0), Vector2(544, 720), Vector2(535, 720),
	]), COL_VERMILION)

	# Thin ivory accent echo slash
	_add_poly(PackedVector2Array([
		Vector2(742, 0), Vector2(745, 0), Vector2(554, 720), Vector2(551, 720),
	]), Color(COL_IVORY.r, COL_IVORY.g, COL_IVORY.b, 0.45))

	# Ripped-paper zine collage layers tucked dynamically behind logo & bottom-right edge
	_add_tex_deco(TEX_COLLAGE, Vector2(-120, -64), Vector2(520, 480), -10.0, 0.34)
	_add_tex_deco(TEX_COLLAGE, Vector2(980, 470), Vector2(390, 360), 162.0, 0.22, true)

	# Diagonal jagged left spine stripe
	_add_poly(PackedVector2Array([Vector2(0, 0), Vector2(18, 0), Vector2(6, 720), Vector2(0, 720)]), COL_VERMILION)

	_spawn_ambient_embers()

	# Top editorial tilted tape tag + telemetry slash plaque
	var top_tape := Panel.new()
	top_tape.position = Vector2(32, 10)
	top_tape.size = Vector2(298, 26)
	top_tape.rotation_degrees = -1.6
	top_tape.add_theme_stylebox_override("panel", _style_flat(COL_IVORY, COL_OBSIDIAN, 1, 6))
	add_child(top_tape)
	var tape_lbl := Label.new()
	tape_lbl.text = "ISSUE 03 // VOL. XII  •  TOKYO EDITION"
	tape_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tape_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tape_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tape_lbl.add_theme_font_size_override("font_size", 11)
	tape_lbl.add_theme_color_override("font_color", COL_OBSIDIAN)
	top_tape.add_child(tape_lbl)

	# Skewed top-right record stamp using real diagonal Polygon2D
	_add_poly(PackedVector2Array([
		Vector2(764, 16), Vector2(1260, 8), Vector2(1248, 42), Vector2(748, 48)
	]), Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.90))
	_add_poly(PackedVector2Array([
		Vector2(764, 16), Vector2(1260, 8), Vector2(1259, 11), Vector2(762, 19)
	]), COL_VERMILION)
	var best_txt := (" • %.0fs" % GameData.boss_best_time) if GameData.boss_best_time > 0.0 else ""
	var rec_lbl := Label.new()
	rec_lbl.text = "W:%d  |  L:%d  |  BOSS:%d  |  CUP:%d  |  SURV:%d%s" % [GameData.wins, GameData.losses, GameData.boss_clears, GameData.tourney_wins, GameData.survival_best, best_txt]
	rec_lbl.position = Vector2(762, 16)
	rec_lbl.size = Vector2(486, 28)
	rec_lbl.rotation_degrees = -0.8
	rec_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rec_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rec_lbl.add_theme_font_size_override("font_size", 12)
	rec_lbl.add_theme_color_override("font_color", COL_GOLD)
	add_child(rec_lbl)

	# Monumental bespoke SHINOBI DUO brush-ink logo (floating subtly!)
	var logo := _add_tex_deco(TEX_LOGO, Vector2(36, 30), Vector2(376, 230), -2.0, 1.0)
	if logo != null:
		var ltw := logo.create_tween().set_loops()
		ltw.tween_property(logo, "position:y", 24.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		ltw.tween_property(logo, "position:y", 32.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Tilted acid-gold star stamp badge beside logo
	var stamp := _add_poly(PackedVector2Array([
		Vector2(410, 62), Vector2(516, 46), Vector2(526, 94), Vector2(418, 108)
	]), COL_GOLD)
	stamp.z_index = 2
	var stamp_lbl := Label.new()
	stamp_lbl.text = "NEW!\nv3.5"
	stamp_lbl.position = Vector2(422, 54)
	stamp_lbl.size = Vector2(90, 44)
	stamp_lbl.rotation_degrees = -8.0
	stamp_lbl.z_index = 3
	stamp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp_lbl.add_theme_font_size_override("font_size", 14)
	stamp_lbl.add_theme_color_override("font_color", COL_OBSIDIAN)
	add_child(stamp_lbl)

	# Diagonal subtitle ribbon slicing under logo
	var sub_bg := _add_poly(PackedVector2Array([
		Vector2(42, 234), Vector2(468, 218), Vector2(456, 246), Vector2(28, 260)
	]), COL_VERMILION)
	sub_bg.z_index = 1
	var sub_lbl := Label.new()
	sub_lbl.text = "◆  ĐẠI CHIẾN NHẪN GIẢ  •  ANIME MULTIVERSE"
	sub_lbl.position = Vector2(44, 228)
	sub_lbl.size = Vector2(412, 22)
	sub_lbl.rotation_degrees = -2.2
	sub_lbl.z_index = 2
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 12)
	sub_lbl.add_theme_color_override("font_color", COL_IVORY)
	add_child(sub_lbl)

	# Staggered, alternating-angle brush-slash mode buttons using real transparent PNG plaques!
	_add_slash_mode_btn("01", "ĐẤU VỚI MÁY", "1V1  •  BEST OF 3", Vector2(36, 264), Vector2(452, 68), -2.0, true, COL_VERMILION, func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, 0.9)
		GameData.mode = GameData.GameMode.VS_AI
		GameData.change_scene("res://scenes/select.tscn")
	)
	_add_slash_mode_btn("02", "ĐẤU GIẢI 8 VÕ SĨ", "TỨ KẾT → BÁN KẾT → CHUNG KẾT", Vector2(58, 336), Vector2(448, 56), 1.3, false, COL_GOLD, func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, 0.9)
		GameData.mode = GameData.GameMode.TOURNAMENT
		GameData.change_scene("res://scenes/select.tscn")
	)
	_add_slash_mode_btn("03", "VƯỢT 3 BOSS  ◆◆◆", "CHINH PHỤC 3 ẢI LIÊN TIẾP", Vector2(30, 396), Vector2(448, 56), -1.6, false, COL_VERMILION, func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, 0.9)
		GameData.mode = GameData.GameMode.BOSS_RUSH
		GameData.change_scene("res://scenes/select.tscn")
	)
	_add_slash_mode_btn("04", "SINH TỒN (ENDLESS)", "HỒI 32% HP SAU MỖI TRẬN", Vector2(60, 456), Vector2(448, 56), 1.1, false, COL_JADE, func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, 0.9)
		GameData.mode = GameData.GameMode.SURVIVAL
		GameData.change_scene("res://scenes/select.tscn")
	)
	_add_slash_mode_btn("05", "ĐẤU VỚI NGƯỜI (2P)", "CHUNG PHÍM  /  2 TAY CẦM", Vector2(34, 516), Vector2(448, 56), -1.8, false, COL_CYAN, func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, 0.9)
		GameData.mode = GameData.GameMode.VS_LOCAL
		GameData.change_scene("res://scenes/select.tscn")
	)

	# 4 tilted shard utility buttons (no boring straight grid!)
	_add_shard_btn("? CÁCH CHƠI", Vector2(38, 592), Vector2(114, 44), -2.4, COL_CHARCOAL, COL_IVORY, COL_RULE, func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, 0.85)
		_help_overlay.visible = true
		_help_panel.visible = true
	)
	_add_shard_btn("⚡ THỬ CHIÊU", Vector2(160, 588), Vector2(114, 44), 2.1, COL_GOLD, COL_OBSIDIAN, COL_OBSIDIAN, func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, 0.9)
		GameData.mode = GameData.GameMode.TRAINING
		GameData.change_scene("res://scenes/select.tscn")
	)
	_add_shard_btn("AI vs AI", Vector2(282, 594), Vector2(106, 44), -1.9, COL_CHARCOAL, COL_CYAN, COL_CYAN, func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, 0.9)
		GameData.mode = GameData.GameMode.AI_SPECTATOR
		GameData.change_scene("res://scenes/select.tscn")
	)
	_add_shard_btn("◆ %d/%d" % [GameData.get_achievement_count(), GameData.ACHIEVEMENT_DEFS.size()], Vector2(396, 588), Vector2(108, 44), 2.6, COL_CHARCOAL, COL_GOLD, COL_GOLD, func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, 0.85)
		_ach_overlay.visible = true
		_ach_panel.visible = true
	)

	# Editorial barcode footer
	_add_barcode(Vector2(38, 666), 24.0)
	var footer := Label.new()
	footer.text = "SHINOBI DUO  •  v3.6 ULTIMATE  •  %d FPS  •  %d ARENAS  •  %d FIGHTERS" % [GameData.target_fps, GameData.ARENA_ORDER.size(), GameData.FIGHTER_ORDER.size()]
	footer.position = Vector2(114, 670)
	footer.rotation_degrees = -0.8
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color(COL_IVORY.r, COL_IVORY.g, COL_IVORY.b, 0.72))
	add_child(footer)

	# Tilted touch toggle stamp next to audio (easy 1-tap mobile/tablet switch!)
	var touch_btn := Button.new()
	touch_btn.text = "TOUCH: ON" if GameData.show_touch_pad else "TOUCH: OFF"
	touch_btn.position = Vector2(936, 656)
	touch_btn.size = Vector2(150, 38)
	touch_btn.rotation_degrees = 2.0
	touch_btn.focus_mode = Control.FOCUS_NONE
	touch_btn.add_theme_font_size_override("font_size", 12)
	touch_btn.add_theme_color_override("font_color", COL_OBSIDIAN if GameData.show_touch_pad else COL_IVORY)
	touch_btn.add_theme_stylebox_override("normal", _style_flat(COL_CYAN if GameData.show_touch_pad else COL_CHARCOAL, COL_CYAN, 2))
	touch_btn.add_theme_stylebox_override("hover", _style_flat(COL_GOLD, COL_OBSIDIAN, 2))
	touch_btn.pressed.connect(func() -> void:
		GameData.show_touch_pad = not GameData.show_touch_pad
		GameData.save_data()
		touch_btn.text = "TOUCH: ON" if GameData.show_touch_pad else "TOUCH: OFF"
		touch_btn.add_theme_color_override("font_color", COL_OBSIDIAN if GameData.show_touch_pad else COL_IVORY)
		touch_btn.add_theme_stylebox_override("normal", _style_flat(COL_CYAN if GameData.show_touch_pad else COL_CHARCOAL, COL_CYAN, 2))
		AudioManager.play_sfx("ui_click", 0.04, 0.85)
	)
	add_child(touch_btn)

	# Tilted audio toggle stamp bottom-right
	var mute := Button.new()
	mute.text = "AUDIO: OFF" if GameData.audio_muted else "AUDIO: ON"
	mute.position = Vector2(1098, 656)
	mute.size = Vector2(150, 38)
	mute.rotation_degrees = -2.8
	mute.focus_mode = Control.FOCUS_NONE
	mute.add_theme_font_size_override("font_size", 12)
	mute.add_theme_color_override("font_color", COL_OBSIDIAN if not GameData.audio_muted else COL_IVORY)
	mute.add_theme_stylebox_override("normal", _style_flat(COL_IVORY if not GameData.audio_muted else COL_VERMILION, COL_OBSIDIAN, 2))
	mute.add_theme_stylebox_override("hover", _style_flat(COL_GOLD, COL_OBSIDIAN, 2))
	mute.pressed.connect(func() -> void:
		GameData.audio_muted = not GameData.audio_muted
		GameData.save_data()
		AudioManager.refresh_volumes()
		mute.text = "AUDIO: OFF" if GameData.audio_muted else "AUDIO: ON"
		mute.add_theme_color_override("font_color", COL_OBSIDIAN if not GameData.audio_muted else COL_IVORY)
		mute.add_theme_stylebox_override("normal", _style_flat(COL_IVORY if not GameData.audio_muted else COL_VERMILION, COL_OBSIDIAN, 2))
	)
	add_child(mute)

	_build_help_modal()
	_build_ach_modal()


func _spawn_ambient_embers() -> void:
	for i in 16:
		var dot := ColorRect.new()
		var sz := randf_range(3.0, 6.5)
		dot.size = Vector2(sz, sz)
		dot.rotation_degrees = randf_range(20.0, 70.0)
		dot.color = Color(COL_VERMILION.r, COL_VERMILION.g, COL_VERMILION.b, randf_range(0.32, 0.7)) if i % 3 == 0 else Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, randf_range(0.26, 0.6))
		dot.position = Vector2(randf_range(30, 1240), randf_range(120, 700))
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dot)
		var dur := randf_range(3.4, 6.8)
		var start_y := dot.position.y
		var tw := dot.create_tween().set_loops()
		tw.tween_property(dot, "position:y", start_y - randf_range(65, 160), dur)
		tw.parallel().tween_property(dot, "modulate:a", 0.0, dur)
		tw.tween_property(dot, "position:y", start_y, 0.01)
		tw.parallel().tween_property(dot, "modulate:a", 1.0, 0.5)


func _add_slash_mode_btn(index_txt: String, title_txt: String, sub_txt: String, pos: Vector2, sz: Vector2, rot_deg: float, is_hero: bool, accent: Color, on_press: Callable) -> void:
	var holder := Control.new()
	holder.position = pos
	holder.size = sz
	holder.pivot_offset = sz * 0.5
	holder.rotation_degrees = rot_deg
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)

	# Real bespoke transparent brush-slash PNG plaque behind the text
	var tex_path := TEX_BTN_IVORY if is_hero else TEX_BTN_OBSIDIAN
	var art_h := sz.y * (1.88 if is_hero else 1.48)
	var art := TextureRect.new()
	art.texture = load(tex_path) as Texture2D if ResourceLoader.exists(tex_path) else null
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.position = Vector2(-18.0, (sz.y - art_h) * 0.5)
	art.size = Vector2(sz.x + 36.0, art_h)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(art)

	# Skewed index tag breaking out of left corner!
	var idx_bg := Panel.new()
	idx_bg.position = Vector2(-24, -4 if is_hero else 2)
	idx_bg.size = Vector2(46, sz.y - (18 if is_hero else 12))
	idx_bg.rotation_degrees = -7.0 if is_hero else 5.0
	idx_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	idx_bg.add_theme_stylebox_override("panel", _style_flat(accent, COL_OBSIDIAN, 2))
	holder.add_child(idx_bg)

	var idx_lbl := Label.new()
	idx_lbl.text = index_txt
	idx_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	idx_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	idx_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	idx_lbl.add_theme_font_size_override("font_size", 20 if is_hero else 17)
	idx_lbl.add_theme_color_override("font_color", COL_IVORY if accent == COL_VERMILION else COL_OBSIDIAN)
	idx_bg.add_child(idx_lbl)

	var fg := COL_OBSIDIAN if is_hero else COL_IVORY
	var t_lbl := Label.new()
	t_lbl.text = title_txt
	t_lbl.position = Vector2(78, 12 if is_hero else 8)
	t_lbl.size = Vector2(sz.x - 126, 28)
	t_lbl.rotation_degrees = -1.6 if is_hero else -1.1
	t_lbl.add_theme_font_size_override("font_size", 21 if is_hero else 18)
	t_lbl.add_theme_color_override("font_color", fg)
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(t_lbl)

	var s_lbl := Label.new()
	s_lbl.text = sub_txt
	s_lbl.position = Vector2(80, 38 if is_hero else 32)
	s_lbl.size = Vector2(sz.x - 126, 18)
	s_lbl.rotation_degrees = -1.6 if is_hero else -1.1
	s_lbl.add_theme_font_size_override("font_size", 10 if is_hero else 10)
	s_lbl.add_theme_color_override("font_color", Color(fg.r, fg.g, fg.b, 0.72))
	s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(s_lbl)

	var arrow := Label.new()
	arrow.text = "▸"
	arrow.position = Vector2(sz.x - 56, 0)
	arrow.size = Vector2(30, sz.y)
	arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow.add_theme_font_size_override("font_size", 24)
	arrow.add_theme_color_override("font_color", accent)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(arrow)

	# Transparent click button over the whole plaque
	var btn := Button.new()
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(on_press)
	holder.add_child(btn)

	var base_x := pos.x
	btn.mouse_entered.connect(func() -> void:
		AudioManager.play_sfx("ui_hover", 0.04, 0.65)
		holder.z_index = 5
		var tw := holder.create_tween().set_parallel(true)
		tw.tween_property(holder, "position:x", base_x + 20.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(holder, "rotation_degrees", 0.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(holder, "scale", Vector2(1.045, 1.045), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func() -> void:
		holder.z_index = 0
		var tw := holder.create_tween().set_parallel(true)
		tw.tween_property(holder, "position:x", base_x, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(holder, "rotation_degrees", rot_deg, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(holder, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)


func _add_shard_btn(text_val: String, pos: Vector2, sz: Vector2, rot_deg: float, bg: Color, fg: Color, border: Color, on_press: Callable) -> void:
	var btn := Button.new()
	btn.text = text_val
	btn.position = pos
	btn.size = sz
	btn.pivot_offset = sz * 0.5
	btn.rotation_degrees = rot_deg
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_stylebox_override("normal", _style_flat(bg, border, 2))
	btn.add_theme_stylebox_override("hover", _style_flat(bg.lightened(0.16), COL_IVORY, 2))
	btn.pressed.connect(on_press)
	btn.mouse_entered.connect(func() -> void:
		btn.create_tween().tween_property(btn, "scale", Vector2(1.08, 1.08), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func() -> void:
		btn.create_tween().tween_property(btn, "scale", Vector2.ONE, 0.12)
	)
	add_child(btn)


func _add_key_row(parent: VBoxContainer, keys_text: String, desc_text: String, accent: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)

	var k_panel := PanelContainer.new()
	k_panel.custom_minimum_size = Vector2(186, 32)
	k_panel.add_theme_stylebox_override("panel", _style_flat(Color(0.11, 0.11, 0.14), accent, 1, 5))
	row.add_child(k_panel)

	var k_lbl := Label.new()
	k_lbl.text = keys_text
	k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	k_lbl.add_theme_font_size_override("font_size", 14)
	k_lbl.add_theme_color_override("font_color", accent.lightened(0.26))
	k_panel.add_child(k_lbl)

	var d_lbl := Label.new()
	d_lbl.text = desc_text
	d_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	d_lbl.add_theme_font_size_override("font_size", 16)
	d_lbl.add_theme_color_override("font_color", COL_IVORY)
	row.add_child(d_lbl)


func _build_help_modal() -> void:
	_help_overlay = ColorRect.new()
	_help_overlay.visible = false
	_help_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_help_overlay.color = Color(0.02, 0.02, 0.03, 0.84)
	add_child(_help_overlay)

	_help_panel = Control.new()
	_help_panel.visible = false
	_help_panel.position = Vector2(236, 92)
	_help_panel.size = Vector2(808, 536)
	_help_panel.rotation_degrees = -0.8
	add_child(_help_panel)
	GameData.add_cut_frame(_help_panel, Vector2.ZERO, Vector2(808, 536), Color(0.055, 0.055, 0.075, 0.98), COL_IVORY, 34.0, 34.0, 18.0, Vector2(10, 12), COL_VERMILION, 2.5)
	var h_tape := ColorRect.new()
	h_tape.position = Vector2(692, -10)
	h_tape.size = Vector2(118, 22)
	h_tape.rotation_degrees = 26.0
	h_tape.color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.92)
	h_tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help_panel.add_child(h_tape)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	_help_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var kicker := Label.new()
	kicker.text = "FIELD MANUAL  •  SHINOBI DUO ISSUE 03"
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker.add_theme_font_size_override("font_size", 11)
	kicker.add_theme_color_override("font_color", COL_VERMILION)
	vbox.add_child(kicker)

	var title := Label.new()
	title.text = "HƯỚNG DẪN ĐIỀU KHIỂN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", COL_IVORY)
	vbox.add_child(title)

	var p1_hdr := Label.new()
	p1_hdr.text = "01  /  NGƯỜI CHƠI 1 (P1)"
	p1_hdr.add_theme_font_size_override("font_size", 13)
	p1_hdr.add_theme_color_override("font_color", COL_CYAN)
	vbox.add_child(p1_hdr)

	_add_key_row(vbox, "A / D", "Di chuyển trái / phải (tự quay đầu)", COL_CYAN)
	_add_key_row(vbox, "Space / W", "Nhảy cao", COL_CYAN)
	_add_key_row(vbox, "F / S", "Đỡ đòn (bấm đúng lúc 0.18s = PHẢN ĐÒN!)", COL_CYAN)
	_add_key_row(vbox, "J / Chuột trái", "Đánh combo / Trên không (Giữ 0.4s = PHÁ THỦ)", COL_GOLD)
	_add_key_row(vbox, "Q  •  Z / X / C", "Lướt / Thế Thân (khi bị đánh, 30 NL) • 3 Chiêu", Color(1.0, 0.52, 0.24))
	_add_key_row(vbox, "R / ≤35% HP", "Tuyệt kỹ (100% Nộ) • Tự THỨC TỈNH tăng lực/tốc", COL_VERMILION)

	var p2_hdr := Label.new()
	p2_hdr.text = "02  /  NGƯỜI CHƠI 2 (Bàn phím Laptop, Numpad, hoặc Tay cầm 2)"
	p2_hdr.add_theme_font_size_override("font_size", 13)
	p2_hdr.add_theme_color_override("font_color", COL_VERMILION.lightened(0.18))
	vbox.add_child(p2_hdr)

	_add_key_row(vbox, "← → / ↑ / ↓", "Di chuyển / Nhảy / Đỡ đòn", COL_VERMILION.lightened(0.18))
	_add_key_row(vbox, "H / U / I-O-P / L", "Lướt / Đánh / 3 Chiêu / Ult (hoặc Tay cầm 2)", COL_VERMILION.lightened(0.18))

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(spacer)

	var close_btn := Button.new()
	close_btn.text = "ĐÓNG  [ESC]"
	close_btn.custom_minimum_size = Vector2(220, 44)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.add_theme_font_size_override("font_size", 15)
	close_btn.add_theme_color_override("font_color", COL_OBSIDIAN)
	close_btn.add_theme_stylebox_override("normal", _style_flat(COL_IVORY, COL_OBSIDIAN, 2, 6))
	close_btn.add_theme_stylebox_override("hover", _style_flat(COL_GOLD, COL_OBSIDIAN, 2, 6))
	close_btn.pressed.connect(func() -> void:
		_help_panel.visible = false
		_help_overlay.visible = false
	)
	vbox.add_child(close_btn)


func _build_ach_modal() -> void:
	_ach_overlay = ColorRect.new()
	_ach_overlay.visible = false
	_ach_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ach_overlay.color = Color(0.02, 0.02, 0.03, 0.84)
	add_child(_ach_overlay)

	_ach_panel = Control.new()
	_ach_panel.visible = false
	_ach_panel.position = Vector2(230, 88)
	_ach_panel.size = Vector2(820, 548)
	_ach_panel.rotation_degrees = 0.8
	add_child(_ach_panel)
	GameData.add_cut_frame(_ach_panel, Vector2.ZERO, Vector2(820, 548), Color(0.055, 0.055, 0.075, 0.98), COL_GOLD, 34.0, 34.0, 18.0, Vector2(10, 12), COL_GOLD, 2.5)
	var a_tape := ColorRect.new()
	a_tape.position = Vector2(-18, -10)
	a_tape.size = Vector2(118, 22)
	a_tape.rotation_degrees = -26.0
	a_tape.color = Color(COL_VERMILION.r, COL_VERMILION.g, COL_VERMILION.b, 0.92)
	a_tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ach_panel.add_child(a_tape)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 46)
	margin.add_theme_constant_override("margin_right", 46)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 22)
	_ach_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var kicker := Label.new()
	kicker.text = "CAREER ARCHIVE  •  HALL OF FAME"
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker.add_theme_font_size_override("font_size", 11)
	kicker.add_theme_color_override("font_color", COL_GOLD)
	vbox.add_child(kicker)

	var title := Label.new()
	title.text = "THÀNH TỰU  (%d / %d)" % [GameData.get_achievement_count(), GameData.ACHIEVEMENT_DEFS.size()]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", COL_IVORY)
	vbox.add_child(title)

	var stats_lbl := Label.new()
	stats_lbl.text = "PHẢN ĐÒN %d   |   THẾ THÂN %d   |   PHÁ THỦ %d   |   COMBO %d   |   VÔ ĐỊCH %d" % [
		GameData.total_parries, GameData.total_subs, GameData.total_breaks, GameData.best_combo, GameData.tourney_wins
	]
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_lbl.add_theme_font_size_override("font_size", 12)
	stats_lbl.add_theme_color_override("font_color", COL_CYAN)
	vbox.add_child(stats_lbl)

	for def in GameData.ACHIEVEMENT_DEFS:
		var aid: String = def["id"]
		var unlocked := bool(GameData.achievements.get(aid, false))
		var row_bg := PanelContainer.new()
		row_bg.add_theme_stylebox_override("panel", _style_flat(
			Color(0.14, 0.11, 0.05, 0.96) if unlocked else Color(0.09, 0.09, 0.12, 0.92),
			COL_GOLD if unlocked else Color(COL_IVORY.r, COL_IVORY.g, COL_IVORY.b, 0.18), 1, 5))
		vbox.add_child(row_bg)

		var row_m := MarginContainer.new()
		row_m.add_theme_constant_override("margin_left", 14)
		row_m.add_theme_constant_override("margin_right", 14)
		row_m.add_theme_constant_override("margin_top", 8)
		row_m.add_theme_constant_override("margin_bottom", 8)
		row_bg.add_child(row_m)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row_m.add_child(row)

		var icon_lbl := Label.new()
		icon_lbl.text = "✓" if unlocked else "—"
		icon_lbl.custom_minimum_size = Vector2(28, 0)
		icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icon_lbl.add_theme_font_size_override("font_size", 18)
		icon_lbl.add_theme_color_override("font_color", COL_GOLD if unlocked else Color(0.46, 0.46, 0.52))
		row.add_child(icon_lbl)

		var t_lbl := Label.new()
		t_lbl.text = "%s  —  %s" % [def["title"], def["desc"]]
		t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_lbl.add_theme_font_size_override("font_size", 15)
		t_lbl.add_theme_color_override("font_color", COL_IVORY if unlocked else Color(0.62, 0.62, 0.68))
		row.add_child(t_lbl)

	var close_btn := Button.new()
	close_btn.text = "ĐÓNG  [ESC]"
	close_btn.custom_minimum_size = Vector2(220, 44)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.add_theme_font_size_override("font_size", 15)
	close_btn.add_theme_color_override("font_color", COL_OBSIDIAN)
	close_btn.add_theme_stylebox_override("normal", _style_flat(COL_IVORY, COL_OBSIDIAN, 2, 6))
	close_btn.add_theme_stylebox_override("hover", _style_flat(COL_GOLD, COL_OBSIDIAN, 2, 6))
	close_btn.pressed.connect(func() -> void:
		_ach_panel.visible = false
		_ach_overlay.visible = false
	)
	vbox.add_child(close_btn)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.is_action_pressed("pause"):
		if _ach_panel and _ach_panel.visible:
			_ach_panel.visible = false
			_ach_overlay.visible = false
		elif _help_panel and _help_panel.visible:
			_help_panel.visible = false
			_help_overlay.visible = false
