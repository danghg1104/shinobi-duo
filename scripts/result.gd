extends Control
## Match Result (v3.5 Avant-Garde Edition) — Ripped-Poster Backpage Explosion & Tilted Polaroid Score.
## Uses bespoke transparent PNG art in res://assets/ui/, skewed Polygon2D portrait shards, masking tape decals.

const COL_OBSIDIAN := Color(0.04, 0.04, 0.055)
const COL_CARD := Color(0.068, 0.068, 0.09, 0.96)
const COL_IVORY := Color(0.957, 0.937, 0.902)
const COL_VERMILION := Color(0.902, 0.141, 0.180)
const COL_GOLD := Color(0.969, 0.776, 0.192)
const COL_CYAN := Color(0.122, 0.839, 1.0)
const COL_RULE := Color(0.957, 0.937, 0.902, 0.24)

const TEX_TORN_BANNER := "res://assets/ui/banner_ripped_finale.png"
const TEX_COLLAGE := "res://assets/ui/zine_collage.png"
const TEX_BTN_IVORY := "res://assets/ui/btn_slash_ivory.png"
const TEX_BTN_OBSIDIAN := "res://assets/ui/btn_slash_obsidian.png"


func _style(bg: Color, border: Color, bw: int = 1, bw_left: int = -1, bw_top: int = -1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	if bw_left >= 0:
		sb.border_width_left = bw_left
	if bw_top >= 0:
		sb.border_width_top = bw_top
	sb.corner_radius_top_left = 10
	sb.corner_radius_bottom_right = 10
	sb.skew = Vector2(-0.18, 0.0)
	return sb


func _add_poly(pts: PackedVector2Array, col: Color, parent: Node = self) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = pts
	p.color = col
	parent.add_child(p)
	return p


func _make_slanted_portrait(tex: Texture2D, pts: PackedVector2Array, box_sz: Vector2, tint: Color = Color(1, 1, 1)) -> Polygon2D:
	var poly := Polygon2D.new()
	poly.polygon = pts
	poly.texture = tex
	poly.color = tint
	var ts := tex.get_size()
	var sc := maxf(box_sz.x / maxf(1.0, ts.x), box_sz.y / maxf(1.0, ts.y))
	var off_x := (box_sz.x - ts.x * sc) * 0.5
	var off_y := (box_sz.y - ts.y * sc) * 0.5
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append(Vector2((p.x - off_x) / sc, (p.y - off_y) / sc))
	poly.uv = uvs
	return poly


func _add_barcode(parent: Node, pos: Vector2, height: float = 20.0, col: Color = COL_OBSIDIAN) -> void:
	var pattern := [2, 1, 3, 1, 1, 2, 1, 3, 2, 1, 1, 2, 3, 1, 2, 1, 1, 2, 1, 2]
	var x := pos.x
	for i in pattern.size():
		var w := float(pattern[i])
		if i % 2 == 0:
			var bar := ColorRect.new()
			bar.position = Vector2(x, pos.y)
			bar.size = Vector2(w * 1.3, height)
			bar.color = Color(col.r, col.g, col.b, 0.78)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			parent.add_child(bar)
		x += w * 1.3 + 1.3


func _ready() -> void:
	AudioManager.play_bgm("menu")
	var bg := ColorRect.new()
	bg.color = COL_OBSIDIAN
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var p1_won := GameData.last_winner == 1
	AudioManager.play_sfx("victory_fanfare" if p1_won else "ko", 0.0, 0.92)
	var p1 := GameData.get_fighter(GameData.p1_id)
	var p2 := GameData.get_fighter(GameData.p2_id)
	var boss_cleared := GameData.mode == GameData.GameMode.BOSS_RUSH and p1_won and GameData.boss_stage >= GameData.BOSS_LADDER.size() - 1

	# Explosive diagonal collage backdrop shards
	_add_poly(PackedVector2Array([Vector2(-40, 260), Vector2(1320, 60), Vector2(1320, 280), Vector2(-40, 480)]), Color(COL_VERMILION.r, COL_VERMILION.g, COL_VERMILION.b, 0.16 if p1_won else 0.10))
	_add_poly(PackedVector2Array([Vector2(-40, 250), Vector2(1320, 50), Vector2(1320, 58), Vector2(-40, 258)]), COL_GOLD if p1_won else COL_VERMILION)
	if ResourceLoader.exists(TEX_COLLAGE):
		var col_l := TextureRect.new()
		col_l.texture = load(TEX_COLLAGE) as Texture2D
		col_l.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		col_l.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		col_l.position = Vector2(-120, -40)
		col_l.size = Vector2(460, 420)
		col_l.rotation_degrees = -14.0
		col_l.modulate.a = 0.28
		col_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(col_l)
		var col_r := TextureRect.new()
		col_r.texture = load(TEX_COLLAGE) as Texture2D
		col_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		col_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		col_r.position = Vector2(960, 320)
		col_r.size = Vector2(440, 400)
		col_r.flip_h = true
		col_r.rotation_degrees = 16.0
		col_r.modulate.a = 0.26
		col_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(col_r)

	# Giant subtle watermark typography behind everything
	var wm := Label.new()
	wm.text = "WIN!" if p1_won else "K.O."
	wm.position = Vector2(40, 120)
	wm.size = Vector2(1200, 300)
	wm.rotation_degrees = -8.0
	wm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wm.add_theme_font_size_override("font_size", 220)
	wm.add_theme_color_override("font_color", Color(COL_IVORY.r, COL_IVORY.g, COL_IVORY.b, 0.04))
	wm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wm)

	# Ripped Finale Banner PNG + Headline!
	var is_spec := GameData.mode == GameData.GameMode.AI_SPECTATOR
	var is_surv := GameData.mode == GameData.GameMode.SURVIVAL
	var is_tourney := GameData.mode == GameData.GameMode.TOURNAMENT
	var tourney_next := is_tourney and p1_won and not GameData.is_tourney_final()
	var tourney_champ := is_tourney and p1_won and GameData.is_tourney_final()

	if ResourceLoader.exists(TEX_TORN_BANNER):
		var tb := TextureRect.new()
		tb.texture = load(TEX_TORN_BANNER) as Texture2D
		tb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tb.position = Vector2(130, -34)
		tb.size = Vector2(1020, 210)
		tb.rotation_degrees = -1.6
		if not p1_won:
			tb.modulate = Color(0.68, 0.56, 0.62)
		tb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tb)

	var title := Label.new()
	if is_spec:
		title.text = ("MÁY 1 (%s) THẮNG!" % str(p1["name"]).to_upper()) if p1_won else ("MÁY 2 (%s) THẮNG!" % str(p2["name"]).to_upper())
	elif is_surv:
		title.text = ("SURVIVAL  •  CHUỖI %d!" % GameData.survival_streak) if p1_won else ("SURVIVAL OVER  •  CHUỖI %d" % GameData.survival_streak)
	elif tourney_champ:
		title.text = "CHAMPION  •  VÔ ĐỊCH!"
	elif tourney_next:
		title.text = "ADVANCE  •  VÀO %s!" % str(GameData.get_tourney_round_label(GameData.tourney_stage + 1)).to_upper()
	elif is_tourney:
		title.text = "RUNNER-UP  •  Á QUÂN" if GameData.is_tourney_final() else ("ELIMINATED  •  %s" % str(GameData.get_tourney_round_label()).to_upper())
	else:
		title.text = "BOSS CLEARED!" if boss_cleared else ("VICTORY  •  CHIẾN THẮNG" if p1_won else "DEFEAT  •  THẤT BẠI")
	title.position = Vector2(160, 34)
	title.size = Vector2(960, 72)
	title.rotation_degrees = -1.6
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", COL_IVORY if p1_won else Color(1.0, 0.78, 0.76))
	title.add_theme_color_override("font_outline_color", COL_OBSIDIAN)
	title.add_theme_constant_override("outline_size", 8)
	add_child(title)

	# Tilted slanted fighter portrait shards flanking center
	_add_result_shard(Vector2(80, 140), p1, "P1 - MÁY" if is_spec else "P1 - BẠN", COL_CYAN, p1_won, true)
	_add_result_shard(Vector2(862, 140), p2, "P2 - MÁY" if is_spec else "P2", COL_VERMILION, not p1_won, false)

	# Tilted Polaroid Ivory score sheet pinned by diagonal masking tape strips!
	var score_holder := Control.new()
	score_holder.position = Vector2(452, 134)
	score_holder.size = Vector2(376, 250)
	score_holder.pivot_offset = Vector2(188, 125)
	score_holder.rotation_degrees = -2.8 if p1_won else 2.2
	add_child(score_holder)

	# Jagged torn-bottom Polaroid dossier sheet (no 90-degree rectangle!)
	var ripped_pts := PackedVector2Array([
		Vector2(10, 0), Vector2(364, 0), Vector2(376, 14),
		Vector2(370, 236), Vector2(342, 248), Vector2(314, 239), Vector2(280, 250),
		Vector2(246, 240), Vector2(210, 252), Vector2(174, 241), Vector2(138, 250),
		Vector2(98, 238), Vector2(62, 250), Vector2(26, 240), Vector2(0, 246), Vector2(4, 16),
	])
	var score_sh := Polygon2D.new()
	score_sh.polygon = ripped_pts
	score_sh.position = Vector2(10, 12)
	score_sh.color = Color(0.0, 0.0, 0.0, 0.72)
	score_holder.add_child(score_sh)

	var score_poly := Polygon2D.new()
	score_poly.polygon = ripped_pts
	score_poly.color = COL_IVORY
	score_holder.add_child(score_poly)

	var score_top := Polygon2D.new()
	score_top.polygon = PackedVector2Array([Vector2(10, 0), Vector2(364, 0), Vector2(368, 9), Vector2(6, 9)])
	score_top.color = COL_VERMILION
	score_holder.add_child(score_top)

	var score_rim := Line2D.new()
	var rclosed := ripped_pts.duplicate()
	rclosed.append(ripped_pts[0])
	score_rim.points = rclosed
	score_rim.width = 2.5
	score_rim.default_color = COL_OBSIDIAN
	score_holder.add_child(score_rim)

	var score_panel := Control.new()
	score_panel.size = Vector2(376, 250)
	score_holder.add_child(score_panel)

	# Tape decals pinning top corners!
	var tape1 := ColorRect.new()
	tape1.position = Vector2(-20, -10)
	tape1.size = Vector2(74, 20)
	tape1.rotation_degrees = -28.0
	tape1.color = Color(COL_VERMILION.r, COL_VERMILION.g, COL_VERMILION.b, 0.90)
	score_holder.add_child(tape1)
	var tape2 := ColorRect.new()
	tape2.position = Vector2(326, -12)
	tape2.size = Vector2(74, 20)
	tape2.rotation_degrees = 26.0
	tape2.color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.90)
	score_holder.add_child(tape2)

	# Kinetic Polaroid slap-in entrance!
	score_holder.scale = Vector2(1.22, 1.22)
	score_holder.modulate.a = 0.0
	var stw := score_holder.create_tween().set_parallel(true)
	stw.tween_property(score_holder, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	stw.tween_property(score_holder, "modulate:a", 1.0, 0.22)

	var score_kicker := Label.new()
	score_kicker.text = "FINAL SCORE  •  ISSUE 03 REPORT"
	score_kicker.position = Vector2(0, 18)
	score_kicker.size = Vector2(376, 20)
	score_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_kicker.add_theme_font_size_override("font_size", 11)
	score_kicker.add_theme_color_override("font_color", COL_VERMILION)
	score_panel.add_child(score_kicker)

	var score_lbl := Label.new()
	score_lbl.text = "%d  —  %d" % [GameData.p1_rounds_won, GameData.p2_rounds_won]
	score_lbl.position = Vector2(0, 42)
	score_lbl.size = Vector2(376, 98)
	score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_lbl.add_theme_font_size_override("font_size", 78)
	score_lbl.add_theme_color_override("font_color", COL_OBSIDIAN)
	score_panel.add_child(score_lbl)

	var map_lbl := Label.new()
	if boss_cleared:
		var rec_tag := "  •  KỶ LỤC!" if GameData.last_boss_is_record else ""
		map_lbl.text = "Thời gian: %.1fs%s" % [GameData.last_boss_time, rec_tag]
	elif is_surv:
		var rec_s := "  •  KỶ LỤC!" if GameData.last_survival_is_record else ""
		map_lbl.text = "Chuỗi: %d (Cao nhất: %d)%s" % [GameData.survival_streak, GameData.survival_best, rec_s]
	elif tourney_next:
		var oa: String = str(GameData.get_fighter(GameData.tourney_other_a)["name"])
		var ob: String = str(GameData.get_fighter(GameData.tourney_other_b)["name"])
		var ow: String = str(GameData.get_fighter(GameData.tourney_other_winner)["name"])
		map_lbl.text = "Nhánh kia: %s vs %s → %s" % [oa, ob, ow]
	elif is_tourney:
		map_lbl.text = "Vô địch: %d  •  %s" % [GameData.tourney_wins, GameData.get_arena(GameData.arena_id)["name"]]
	else:
		map_lbl.text = "%s  •  %dT / %dB" % [str(GameData.get_arena(GameData.arena_id)["name"]).to_upper(), GameData.wins, GameData.losses]
	map_lbl.position = Vector2(12, 152)
	map_lbl.size = Vector2(352, 34)
	map_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	map_lbl.add_theme_font_size_override("font_size", 13)
	map_lbl.add_theme_color_override("font_color", Color(0.18, 0.16, 0.16))
	score_panel.add_child(map_lbl)

	_add_barcode(score_panel, Vector2(148, 206), 24.0, COL_OBSIDIAN)

	# Slanted Box-Score Telemetry Shard — OR Visual Tournament Bracket Tree in TOURNAMENT mode!
	var st: Dictionary = GameData.match_stats
	_add_poly(PackedVector2Array([
		Vector2(106, 408), Vector2(1204, 400), Vector2(1188, 508), Vector2(88, 516)
	]), COL_CARD)
	_add_poly(PackedVector2Array([
		Vector2(106, 408), Vector2(1204, 400), Vector2(1203, 403), Vector2(105, 411)
	]), COL_GOLD)

	if is_tourney:
		_build_tournament_bracket(p1, p2, p1_won, tourney_champ, st)
	else:
		var stats_box := Control.new()
		stats_box.position = Vector2(96, 406)
		stats_box.size = Vector2(1096, 106)
		add_child(stats_box)

		var col_x := [24.0, 214.0, 360.0, 508.0, 648.0, 788.0, 926.0]
		var col_w := [180.0, 136.0, 136.0, 128.0, 128.0, 128.0, 150.0]
		var headers := ["FIGHTER", "SÁT THƯƠNG", "MAX COMBO", "PHẢN ĐÒN", "THẾ THÂN", "PHÁ THỦ", "TIME / CLASH"]
		for i in headers.size():
			var h := Label.new()
			h.text = headers[i]
			h.position = Vector2(col_x[i], 8)
			h.size = Vector2(col_w[i], 20)
			h.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_CENTER
			h.add_theme_font_size_override("font_size", 10)
			h.add_theme_color_override("font_color", COL_GOLD)
			stats_box.add_child(h)

		var p1_vals := [
			"P1  " + str(p1["name"]).to_upper(),
			"%.0f" % float(st.get("p1_dmg", 0.0)),
			"%d" % int(st.get("p1_max_combo", 0)),
			"%d" % int(st.get("p1_parries", 0)),
			"%d" % int(st.get("p1_subs", 0)),
			"%d" % int(st.get("p1_breaks", 0)),
			"%.1fs" % float(st.get("duration", 0.0)),
		]
		var p2_vals := [
			"P2  " + str(p2["name"]).to_upper(),
			"%.0f" % float(st.get("p2_dmg", 0.0)),
			"%d" % int(st.get("p2_max_combo", 0)),
			"%d" % int(st.get("p2_parries", 0)),
			"%d" % int(st.get("p2_subs", 0)),
			"%d" % int(st.get("p2_breaks", 0)),
			"%d CLASH" % int(st.get("clashes", 0)),
		]
		_fill_boxscore_row(stats_box, 30.0, col_x, col_w, p1_vals, COL_CYAN)
		_fill_boxscore_row(stats_box, 68.0, col_x, col_w, p2_vals, COL_VERMILION)

	if GameData.newly_unlocked_achievements.size() > 0:
		var ach_bar := Panel.new()
		ach_bar.position = Vector2(96, 524)
		ach_bar.size = Vector2(1088, 38)
		ach_bar.rotation_degrees = -0.6
		ach_bar.add_theme_stylebox_override("panel", _style(Color(0.20, 0.14, 0.04, 0.96), COL_GOLD, 2, 8))
		add_child(ach_bar)
		var ach_lbl := Label.new()
		ach_lbl.text = "◆  MỞ KHÓA THÀNH TỰU:   " + "   •   ".join(GameData.newly_unlocked_achievements)
		ach_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ach_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ach_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ach_lbl.add_theme_font_size_override("font_size", 14)
		ach_lbl.add_theme_color_override("font_color", COL_GOLD)
		ach_bar.add_child(ach_lbl)

	# 3 skewed bespoke brush-slash bottom buttons!
	var primary_text := "ĐẤU LẠI"
	var primary_action := func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, 0.9)
		GameData.change_scene("res://scenes/battle.tscn")

	if tourney_next:
		primary_text = "VÀO %s" % str(GameData.get_tourney_round_label(GameData.tourney_stage + 1)).to_upper()
		primary_action = func() -> void:
			AudioManager.play_sfx("ui_click", 0.04, 0.9)
			GameData.advance_tournament_to_final()
			GameData.change_scene("res://scenes/battle.tscn")
	elif is_tourney:
		primary_text = "CHƠI LẠI ĐẤU GIẢI"
		primary_action = func() -> void:
			AudioManager.play_sfx("ui_click", 0.04, 0.9)
			GameData.start_tournament(GameData.p1_id)
			GameData.change_scene("res://scenes/battle.tscn")
	elif is_surv and p1_won:
		primary_text = "TRẬN TIẾP (+32% HP)"
		primary_action = func() -> void:
			AudioManager.play_sfx("ui_click", 0.04, 0.9)
			GameData.advance_survival_stage(GameData.survival_hp_ratio)
			GameData.change_scene("res://scenes/battle.tscn")
	elif is_surv and not p1_won:
		primary_text = "CHƠI LẠI SINH TỒN"
		primary_action = func() -> void:
			AudioManager.play_sfx("ui_click", 0.04, 0.9)
			GameData.start_survival(GameData.p1_id)
			GameData.change_scene("res://scenes/battle.tscn")
	elif GameData.mode == GameData.GameMode.BOSS_RUSH and p1_won and GameData.boss_stage < GameData.BOSS_LADDER.size() - 1:
		primary_text = "ẢI TIẾP THEO"
		primary_action = func() -> void:
			AudioManager.play_sfx("ui_click", 0.04, 0.9)
			GameData.advance_boss_stage()
			GameData.change_scene("res://scenes/battle.tscn")
	elif boss_cleared:
		primary_text = "CHƠI LẠI BOSS RUSH"
		primary_action = func() -> void:
			AudioManager.play_sfx("ui_click", 0.04, 0.9)
			GameData.start_boss_rush(GameData.p1_id)
			GameData.change_scene("res://scenes/battle.tscn")

	_add_slash_action_btn(primary_text, Vector2(92, 582), Vector2(340, 72), -1.8, true, primary_action)
	_add_slash_action_btn("ĐỔI NHÂN VẬT", Vector2(470, 586), Vector2(340, 68), 1.4, false, func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, 0.9)
		GameData.change_scene("res://scenes/select.tscn")
	)
	_add_slash_action_btn("VỀ MENU", Vector2(848, 582), Vector2(340, 68), -1.2, false, func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, 0.9)
		GameData.change_scene("res://scenes/menu.tscn")
	)


func _make_bracket_slot(pos: Vector2, sz: Vector2, text_val: String, bg: Color, border: Color, fg: Color) -> void:
	var p := Panel.new()
	p.position = pos
	p.size = sz
	p.rotation_degrees = -0.6
	p.add_theme_stylebox_override("panel", _style(bg, border, 2 if border == COL_GOLD else 1, 5))
	add_child(p)
	var l := Label.new()
	l.text = text_val
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", fg)
	p.add_child(l)


func _build_tournament_bracket(p1: Dictionary, p2: Dictionary, p1_won: bool, tourney_champ: bool, st: Dictionary) -> void:
	var oa_name: String = str(GameData.get_fighter(GameData.tourney_other_a)["name"]).to_upper()
	var ob_name: String = str(GameData.get_fighter(GameData.tourney_other_b)["name"]).to_upper()
	var ow_name: String = str(GameData.get_fighter(GameData.tourney_other_winner)["name"]).to_upper()
	var p1_name: String = str(p1["name"]).to_upper()
	var p2_name: String = str(p2["name"]).to_upper()
	var left_win: String = p1_name if p1_won else p2_name

	# Connector lines from Left/Right matches into center Final node
	for pts in [
		PackedVector2Array([Vector2(308, 431), Vector2(400, 431), Vector2(400, 449), Vector2(512, 449)]),
		PackedVector2Array([Vector2(308, 469), Vector2(400, 469), Vector2(400, 449)]),
		PackedVector2Array([Vector2(988, 431), Vector2(896, 431), Vector2(896, 449), Vector2(784, 449)]),
		PackedVector2Array([Vector2(988, 469), Vector2(896, 469), Vector2(896, 449)]),
	]:
		var ln := Line2D.new()
		ln.points = pts
		ln.width = 2.0
		ln.default_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.72)
		add_child(ln)

	_make_bracket_slot(Vector2(122, 417), Vector2(186, 28), "P1  " + p1_name, COL_OBSIDIAN if p1_won else COL_CARD, COL_GOLD if p1_won else COL_CYAN, COL_GOLD if p1_won else COL_IVORY)
	_make_bracket_slot(Vector2(122, 455), Vector2(186, 28), "P2  " + p2_name, COL_OBSIDIAN if not p1_won else COL_CARD, COL_GOLD if not p1_won else COL_VERMILION, COL_GOLD if not p1_won else Color(0.7, 0.7, 0.76))

	_make_bracket_slot(Vector2(988, 417), Vector2(186, 28), oa_name, COL_OBSIDIAN if oa_name == ow_name else COL_CARD, COL_GOLD if oa_name == ow_name else COL_RULE, COL_GOLD if oa_name == ow_name else Color(0.7, 0.7, 0.76))
	_make_bracket_slot(Vector2(988, 455), Vector2(186, 28), ob_name, COL_OBSIDIAN if ob_name == ow_name else COL_CARD, COL_GOLD if ob_name == ow_name else COL_RULE, COL_GOLD if ob_name == ow_name else Color(0.7, 0.7, 0.76))

	# Center stage / Final box with TRUE next-round label (fixes bug showing CHUNG KẾT after TỨ KẾT!)
	var next_label: String = str(GameData.get_tourney_round_label(GameData.tourney_stage + 1)).to_upper()
	var center_txt := ("◆ VÔ ĐỊCH: %s ◆" % left_win) if tourney_champ else (
		("Á QUÂN: %s" % p1_name) if (not p1_won and GameData.is_tourney_final()) else ("%s: %s vs %s" % [next_label, left_win, ow_name])
	)
	_make_bracket_slot(Vector2(502, 425), Vector2(292, 48), center_txt, COL_VERMILION if tourney_champ else COL_OBSIDIAN, COL_GOLD, COL_IVORY)

	var pips := ""
	for ri in GameData.tourney_total_rounds:
		pips += "● " if ri <= GameData.tourney_stage else "○ "
	var caption := Label.new()
	caption.text = "TOURNAMENT BRACKET   %s  |   P1: %.0f ST (%d HIT)  •  P2: %.0f ST (%d HIT)  •  %.1fs" % [
		pips.strip_edges(),
		float(st.get("p1_dmg", 0.0)), int(st.get("p1_max_combo", 0)),
		float(st.get("p2_dmg", 0.0)), int(st.get("p2_max_combo", 0)),
		float(st.get("duration", 0.0)),
	]
	caption.position = Vector2(110, 488)
	caption.size = Vector2(1076, 22)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 11)
	caption.add_theme_color_override("font_color", COL_GOLD)
	add_child(caption)


func _fill_boxscore_row(parent: Node, y: float, col_x: Array, col_w: Array, vals: Array, accent: Color) -> void:
	var bar := ColorRect.new()
	bar.position = Vector2(4, y + 4)
	bar.size = Vector2(5, 29)
	bar.color = accent
	parent.add_child(bar)
	for i in vals.size():
		var l := Label.new()
		l.text = str(vals[i])
		l.position = Vector2(col_x[i], y)
		l.size = Vector2(col_w[i], 37)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 15 if i == 0 else 17)
		l.add_theme_color_override("font_color", accent.lightened(0.28) if i == 0 else COL_IVORY)
		parent.add_child(l)


func _add_result_shard(pos: Vector2, f: Dictionary, badge: String, side_col: Color, is_winner: bool, is_left: bool) -> void:
	var holder := Control.new()
	holder.position = pos
	holder.size = Vector2(338, 254)
	holder.pivot_offset = Vector2(169, 127)
	holder.rotation_degrees = -3.4 if is_left else 3.4
	add_child(holder)

	var sl := 22.0
	var pts := PackedVector2Array([
		Vector2(sl, 0), Vector2(338, 0), Vector2(338 - sl, 254), Vector2(0, 254)
	]) if is_left else PackedVector2Array([
		Vector2(0, 0), Vector2(338 - sl, 0), Vector2(338, 254), Vector2(sl, 254)
	])
	# Drop shadow shard + border shard
	var sh := _add_poly(pts, Color(0, 0, 0, 0.72), holder)
	sh.position = Vector2(7, 8)
	var rim := _add_poly(pts, COL_GOLD if is_winner else side_col, holder)
	rim.scale = Vector2(1.02, 1.02)
	rim.position = Vector2(-3.0, -2.5)
	_add_poly(pts, COL_CARD, holder)

	var p_path: String = f["portrait"]
	if ResourceLoader.exists(p_path):
		var tex := load(p_path) as Texture2D
		if tex != null:
			var tint := Color(1, 1, 1) if is_winner else Color(0.62, 0.62, 0.70)
			holder.add_child(_make_slanted_portrait(tex, pts, Vector2(338, 254), tint))

	# Skewed bottom name ribbon cutting across portrait base
	var nm_bg := _add_poly(PackedVector2Array([
		Vector2(6, 206), Vector2(332, 198), Vector2(326, 242), Vector2(0, 248)
	]), Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.94), holder)
	nm_bg.z_index = 2
	var name_lbl := Label.new()
	name_lbl.text = str(f["name"]).to_upper()
	name_lbl.position = Vector2(16, 204)
	name_lbl.size = Vector2(306, 38)
	name_lbl.z_index = 3
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 22)
	name_lbl.add_theme_color_override("font_color", COL_IVORY if is_winner else Color(0.68, 0.68, 0.74))
	holder.add_child(name_lbl)

	# Player tag breaking out of corner!
	var tag := Panel.new()
	tag.position = Vector2(14 if is_left else 224, -10)
	tag.size = Vector2(102, 26)
	tag.rotation_degrees = -4.0 if is_left else 4.0
	tag.z_index = 3
	tag.add_theme_stylebox_override("panel", _style(side_col, COL_OBSIDIAN, 2))
	holder.add_child(tag)
	var tag_lbl := Label.new()
	tag_lbl.text = badge
	tag_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag_lbl.add_theme_font_size_override("font_size", 11)
	tag_lbl.add_theme_color_override("font_color", COL_OBSIDIAN)
	tag.add_child(tag_lbl)

	if is_winner:
		var win_tag := Panel.new()
		win_tag.position = Vector2(214 if is_left else 16, -14)
		win_tag.size = Vector2(108, 28)
		win_tag.rotation_degrees = 6.0 if is_left else -6.0
		win_tag.z_index = 4
		win_tag.add_theme_stylebox_override("panel", _style(COL_GOLD, COL_OBSIDIAN, 2))
		holder.add_child(win_tag)
		var win_lbl := Label.new()
		win_lbl.text = "◆ WINNER!"
		win_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		win_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		win_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		win_lbl.add_theme_font_size_override("font_size", 12)
		win_lbl.add_theme_color_override("font_color", COL_OBSIDIAN)
		win_tag.add_child(win_lbl)


func _add_slash_action_btn(text_val: String, pos: Vector2, sz: Vector2, rot_deg: float, is_hero: bool, on_press: Callable) -> void:
	var holder := Control.new()
	holder.position = pos
	holder.size = sz
	holder.pivot_offset = sz * 0.5
	holder.rotation_degrees = rot_deg
	add_child(holder)

	var tex_path := TEX_BTN_IVORY if is_hero else TEX_BTN_OBSIDIAN
	if ResourceLoader.exists(tex_path):
		var art := TextureRect.new()
		art.texture = load(tex_path) as Texture2D
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.position = Vector2(-18, -28 if is_hero else -18)
		art.size = Vector2(sz.x + 36, sz.y + (56 if is_hero else 36))
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(art)

	var btn := Button.new()
	btn.text = text_val
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 19 if is_hero else 17)
	btn.add_theme_color_override("font_color", COL_OBSIDIAN if is_hero else COL_IVORY)
	btn.pressed.connect(on_press)
	btn.mouse_entered.connect(func() -> void:
		holder.create_tween().tween_property(holder, "scale", Vector2(1.06, 1.06), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func() -> void:
		holder.create_tween().tween_property(holder, "scale", Vector2.ONE, 0.12)
	)
	holder.add_child(btn)
