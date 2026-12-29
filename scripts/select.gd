extends Control
## Character & Opponent Select (v3.5 Avant-Garde Edition) — Skewed Comic-Shard Collage Lookbook.
## True slanted Polygon2D cards & clipped portraits, staggered rhythm, masking tape focus pins, torn header banner.

const COL_OBSIDIAN := Color(0.04, 0.04, 0.055)
const COL_CARD := Color(0.068, 0.068, 0.088, 0.96)
const COL_IVORY := Color(0.957, 0.937, 0.902)
const COL_VERMILION := Color(0.902, 0.141, 0.180)
const COL_GOLD := Color(0.969, 0.776, 0.192)
const COL_CYAN := Color(0.122, 0.839, 1.0)
const COL_RULE := Color(0.957, 0.937, 0.902, 0.24)

const TEX_TORN_BANNER := "res://assets/ui/banner_ripped_finale.png"
const TEX_COLLAGE := "res://assets/ui/zine_collage.png"
const TEX_BTN_IVORY := "res://assets/ui/btn_slash_ivory.png"
const TEX_BTN_OBSIDIAN := "res://assets/ui/btn_slash_obsidian.png"

var _picking_p2: bool = false
var _bg_tex: TextureRect
var _header_lbl: Label
var _sub_lbl: Label
var _mode_pill: Label
var _arena_name_lbl: Label
var _arena_thumb: TextureRect
var _diff_btn: Button
var _skin_btn: Button
var _random_btn: Button
var _p1_badges: Dictionary = {}
var _p2_badges: Dictionary = {}
var _card_nodes: Array[Button] = []
var _card_holders: Array[Control] = []
var _card_base_y: Array[float] = []
var _card_base_rot: Array[float] = []
var _card_accents: Array[Color] = []
var _card_bgs: Array[Polygon2D] = []
var _card_rims: Array[Polygon2D] = []
var _card_tapes: Array[ColorRect] = []
var _focus_idx: int = 0
var _page: int = 0
var _page_btn: Button
var _skill_preview_bar: HBoxContainer
var _preview_accent_bar: Polygon2D
const GRID_COLS: int = 4
const PAGE_SIZE: int = 12

const FIGHTER_META: Dictionary = {
	"arashi": {"element": "PHONG", "elem_col": Color(0.24, 0.82, 1.0), "hp": 100, "hp_r": 0.84, "spd_r": 0.86, "atk_r": 0.84},
	"kuro": {"element": "LÔI", "elem_col": Color(0.46, 0.68, 1.0), "hp": 100, "hp_r": 0.84, "spd_r": 0.96, "atk_r": 0.88},
	"takeshi": {"element": "MỘC", "elem_col": Color(0.48, 0.88, 0.34), "hp": 115, "hp_r": 0.96, "spd_r": 0.74, "atk_r": 0.88},
	"enma": {"element": "HỎA", "elem_col": Color(0.98, 0.42, 0.24), "hp": 110, "hp_r": 0.92, "spd_r": 0.80, "atk_r": 0.96},
	"rei": {"element": "HƯ KHÔNG", "elem_col": Color(0.72, 0.42, 1.0), "hp": 100, "hp_r": 0.84, "spd_r": 0.88, "atk_r": 0.92},
	"kazan": {"element": "TRẢM", "elem_col": Color(0.98, 0.24, 0.30), "hp": 110, "hp_r": 0.92, "spd_r": 0.92, "atk_r": 0.96},
	"hinoko": {"element": "THỦY HỎA", "elem_col": Color(1.0, 0.52, 0.18), "hp": 105, "hp_r": 0.88, "spd_r": 0.88, "atk_r": 0.88},
	"raiden": {"element": "LÔI", "elem_col": Color(1.0, 0.86, 0.20), "hp": 95, "hp_r": 0.80, "spd_r": 1.00, "atk_r": 0.92},
	"kairo": {"element": "QUANG", "elem_col": Color(1.0, 0.90, 0.36), "hp": 112, "hp_r": 0.94, "spd_r": 0.88, "atk_r": 0.92},
	"kenjin": {"element": "PHONG", "elem_col": Color(0.28, 0.92, 0.54), "hp": 110, "hp_r": 0.92, "spd_r": 0.82, "atk_r": 0.96},
	"goken": {"element": "KHÍ", "elem_col": Color(0.58, 0.92, 1.0), "hp": 108, "hp_r": 0.90, "spd_r": 0.95, "atk_r": 0.96},
	"shiroi": {"element": "NGUYỆT", "elem_col": Color(0.98, 0.26, 0.32), "hp": 105, "hp_r": 0.88, "spd_r": 0.90, "atk_r": 0.92},
	"yamiro": {"element": "ÁM ẢNH", "elem_col": Color(0.62, 0.34, 1.0), "hp": 100, "hp_r": 0.84, "spd_r": 0.95, "atk_r": 0.92},
	"buzan": {"element": "HUYẾT CƯA", "elem_col": Color(0.98, 0.26, 0.22), "hp": 115, "hp_r": 0.96, "spd_r": 0.84, "atk_r": 0.96},
	"hayan": {"element": "PHONG", "elem_col": Color(0.30, 0.92, 0.76), "hp": 95, "hp_r": 0.80, "spd_r": 0.99, "atk_r": 0.90},
	"haruto": {"element": "LỰC LÔI", "elem_col": Color(0.20, 0.94, 0.64), "hp": 105, "hp_r": 0.88, "spd_r": 0.92, "atk_r": 0.94},
	"hanlin": {"element": "MỘC LÔI", "elem_col": Color(0.24, 0.94, 0.70), "hp": 100, "hp_r": 0.84, "spd_r": 0.88, "atk_r": 0.94},
	"tieulam": {"element": "LÔI HỒN", "elem_col": Color(0.94, 0.24, 0.34), "hp": 105, "hp_r": 0.88, "spd_r": 0.86, "atk_r": 0.96},
	"tangvu": {"element": "MỘC THÉP", "elem_col": Color(0.26, 0.68, 1.0), "hp": 108, "hp_r": 0.90, "spd_r": 0.88, "atk_r": 0.90},
	"kienton": {"element": "KIM KIẾM", "elem_col": Color(1.0, 0.86, 0.24), "hp": 112, "hp_r": 0.94, "spd_r": 0.86, "atk_r": 0.96},
	"hoshi": {"element": "LỰC THUẦN", "elem_col": Color(1.0, 0.84, 0.18), "hp": 120, "hp_r": 1.00, "spd_r": 0.74, "atk_r": 1.00},
	"ruka": {"element": "LÔI TỐC", "elem_col": Color(0.34, 0.88, 1.0), "hp": 95, "hp_r": 0.80, "spd_r": 0.99, "atk_r": 0.90},
	"seiro": {"element": "TINH LINH", "elem_col": Color(0.72, 0.36, 1.0), "hp": 115, "hp_r": 0.96, "spd_r": 0.78, "atk_r": 0.96},
	"aurelia": {"element": "QUANG KIẾM", "elem_col": Color(1.0, 0.88, 0.32), "hp": 108, "hp_r": 0.90, "spd_r": 0.88, "atk_r": 0.94},
}


func _style(bg: Color, border: Color, bw: int = 1, bw_left: int = -1, radius: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	if bw_left >= 0:
		sb.border_width_left = bw_left
	sb.set_corner_radius_all(radius)
	if radius == 0:
		sb.corner_radius_top_left = 10
		sb.corner_radius_bottom_right = 10
		sb.skew = Vector2(-0.18, 0.0)
	return sb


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


func _add_poly(pts: PackedVector2Array, col: Color, parent: Node) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = pts
	p.color = col
	parent.add_child(p)
	return p


func _ready() -> void:
	AudioManager.play_bgm("menu")
	_bg_tex = TextureRect.new()
	_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_tex.clip_contents = true
	_bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_tex)

	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.84)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)

	# Explosive diagonal collage shards slicing across the roster spread
	_add_poly(PackedVector2Array([Vector2(-40, 260), Vector2(1320, 40), Vector2(1320, 120), Vector2(-40, 340)]), Color(COL_VERMILION.r, COL_VERMILION.g, COL_VERMILION.b, 0.08), self)
	_add_poly(PackedVector2Array([Vector2(-40, 520), Vector2(1320, 340), Vector2(1320, 390), Vector2(-40, 570)]), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.06), self)
	if ResourceLoader.exists(TEX_COLLAGE):
		var c1 := TextureRect.new()
		c1.texture = load(TEX_COLLAGE) as Texture2D
		c1.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c1.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		c1.position = Vector2(960, -80)
		c1.size = Vector2(440, 400)
		c1.rotation_degrees = 18.0
		c1.modulate.a = 0.24
		c1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c1)
		var c2 := TextureRect.new()
		c2.texture = load(TEX_COLLAGE) as Texture2D
		c2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c2.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		c2.position = Vector2(-110, 420)
		c2.size = Vector2(420, 380)
		c2.rotation_degrees = -12.0
		c2.flip_h = true
		c2.modulate.a = 0.22
		c2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c2)

	# Tilted Back shard button
	var back := Button.new()
	back.text = "‹  QUAY LẠI"
	back.position = Vector2(36, 18)
	back.size = Vector2(154, 42)
	back.pivot_offset = Vector2(77, 21)
	back.rotation_degrees = -3.0
	back.focus_mode = Control.FOCUS_NONE
	back.add_theme_font_size_override("font_size", 13)
	back.add_theme_color_override("font_color", COL_OBSIDIAN)
	back.add_theme_stylebox_override("normal", _style(COL_IVORY, COL_OBSIDIAN, 2))
	back.add_theme_stylebox_override("hover", _style(COL_GOLD, COL_OBSIDIAN, 2))
	back.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, 0.85)
		if _picking_p2:
			_picking_p2 = false
			_refresh_header()
			_refresh_badges()
		else:
			GameData.change_scene("res://scenes/menu.tscn")
	)
	add_child(back)

	# Torn-paper editorial header banner (real bespoke PNG!)
	if ResourceLoader.exists(TEX_TORN_BANNER):
		var hb := TextureRect.new()
		hb.texture = load(TEX_TORN_BANNER) as Texture2D
		hb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.position = Vector2(276, -30)
		hb.size = Vector2(728, 138)
		hb.rotation_degrees = -1.2
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hb)

	_header_lbl = Label.new()
	_header_lbl.position = Vector2(320, 12)
	_header_lbl.size = Vector2(640, 48)
	_header_lbl.rotation_degrees = -1.2
	_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_header_lbl.add_theme_font_size_override("font_size", 28)
	_header_lbl.add_theme_color_override("font_color", COL_IVORY)
	_header_lbl.add_theme_color_override("font_outline_color", COL_OBSIDIAN)
	_header_lbl.add_theme_constant_override("outline_size", 6)
	add_child(_header_lbl)

	# Tilted acid-gold/vermilion Mode stamp
	var mode_panel := Panel.new()
	mode_panel.position = Vector2(1038, 12)
	mode_panel.size = Vector2(204, 42)
	mode_panel.rotation_degrees = 3.2
	mode_panel.add_theme_stylebox_override("panel", _style(COL_GOLD, COL_OBSIDIAN, 2))
	add_child(mode_panel)

	_mode_pill = Label.new()
	_mode_pill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mode_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mode_pill.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mode_pill.add_theme_font_size_override("font_size", 12)
	_mode_pill.add_theme_color_override("font_color", COL_OBSIDIAN)
	mode_panel.add_child(_mode_pill)

	_sub_lbl = Label.new()
	_sub_lbl.position = Vector2(220, 74)
	_sub_lbl.size = Vector2(840, 22)
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_size_override("font_size", 13)
	_sub_lbl.add_theme_color_override("font_color", COL_GOLD)
	_sub_lbl.add_theme_constant_override("outline_size", 3)
	add_child(_sub_lbl)

	# Dynamic 2-page skewed comic-shard poster grid (12 full-size cards per page -> crisp 24-fighter roster!)
	var total := GameData.FIGHTER_ORDER.size()
	var rows := maxi(1, int(ceil(float(mini(total, PAGE_SIZE)) / float(GRID_COLS))))
	var avail_h := 436.0
	var gap_y := 14.0 if rows <= 3 else 8.0
	var card_h := floorf((avail_h - float(rows - 1) * gap_y) / float(rows))
	var card_w := 284.0
	var gap_x := 22.0
	var start_x := (1280.0 - (GRID_COLS * card_w + (GRID_COLS - 1) * gap_x)) * 0.5
	var start_y := 104.0
	for i in total:
		var fid := GameData.FIGHTER_ORDER[i]
		var f := GameData.get_fighter(fid)
		var local_i := i % PAGE_SIZE
		var row := int(local_i / GRID_COLS)
		var col := local_i % GRID_COLS
		# Subtle magazine spread stagger: odd columns drop slightly for kinetic flow!
		var stagger_y := 7.0 if (col % 2 == 1) else -2.0
		_build_card(Vector2(start_x + col * (card_w + gap_x), start_y + row * (card_h + gap_y) + stagger_y), Vector2(card_w, card_h), fid, f, i)

	if total > PAGE_SIZE:
		_page_btn = Button.new()
		_page_btn.position = Vector2(1062, 71)
		_page_btn.size = Vector2(182, 30)
		_page_btn.rotation_degrees = -2.0
		_page_btn.focus_mode = Control.FOCUS_NONE
		_page_btn.add_theme_font_size_override("font_size", 11)
		_page_btn.add_theme_color_override("font_color", COL_OBSIDIAN)
		_page_btn.add_theme_stylebox_override("normal", _style(COL_GOLD, COL_OBSIDIAN, 2))
		_page_btn.add_theme_stylebox_override("hover", _style(COL_IVORY, COL_OBSIDIAN, 2))
		_page_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click", 0.05, 0.90)
			var pages := int(ceil(float(GameData.FIGHTER_ORDER.size()) / float(PAGE_SIZE)))
			_set_page((_page + 1) % pages, true)
		)
		add_child(_page_btn)
		_set_page(0, false)

	# Slanted Skill Preview Caption Shard
	_add_poly(PackedVector2Array([
		Vector2(48, 566), Vector2(1248, 558), Vector2(1234, 610), Vector2(34, 618)
	]), Color(COL_OBSIDIAN.r, COL_OBSIDIAN.g, COL_OBSIDIAN.b, 0.94), self)
	_preview_accent_bar = _add_poly(PackedVector2Array([
		Vector2(48, 566), Vector2(62, 565), Vector2(48, 617), Vector2(34, 618)
	]), COL_VERMILION, self)

	_skill_preview_bar = HBoxContainer.new()
	_skill_preview_bar.position = Vector2(66, 564)
	_skill_preview_bar.size = Vector2(1152, 48)
	_skill_preview_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_skill_preview_bar.add_theme_constant_override("separation", 24)
	add_child(_skill_preview_bar)

	# Bottom bar
	if GameData.mode == GameData.GameMode.BOSS_RUSH:
		_build_boss_ladder_strip()
	elif GameData.mode == GameData.GameMode.SURVIVAL:
		_build_survival_strip()
	elif GameData.mode == GameData.GameMode.TOURNAMENT:
		_build_tourney_strip()
	else:
		_build_arena_preview_btn()

	# Slanted bespoke brush-slash Random CTA (hero Ivory PNG!)
	var rand_holder := Control.new()
	rand_holder.position = Vector2(436, 626)
	rand_holder.size = Vector2(226, 64)
	rand_holder.rotation_degrees = -1.6
	add_child(rand_holder)
	if ResourceLoader.exists(TEX_BTN_IVORY):
		var r_art := TextureRect.new()
		r_art.texture = load(TEX_BTN_IVORY) as Texture2D
		r_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r_art.position = Vector2(-12, -16)
		r_art.size = Vector2(250, 96)
		r_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rand_holder.add_child(r_art)
	_random_btn = Button.new()
	_random_btn.text = "✦ NGẪU NHIÊN [R]"
	_random_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_random_btn.flat = true
	_random_btn.focus_mode = Control.FOCUS_NONE
	_random_btn.add_theme_font_size_override("font_size", 15)
	_random_btn.add_theme_color_override("font_color", COL_OBSIDIAN)
	_random_btn.pressed.connect(_pick_random)
	rand_holder.add_child(_random_btn)

	# Skewed Obsidian Slash SKIN button
	var skin_holder := Control.new()
	skin_holder.position = Vector2(674, 628)
	skin_holder.size = Vector2(246, 58)
	skin_holder.rotation_degrees = 1.2
	add_child(skin_holder)
	if ResourceLoader.exists(TEX_BTN_OBSIDIAN):
		var s_art := TextureRect.new()
		s_art.texture = load(TEX_BTN_OBSIDIAN) as Texture2D
		s_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		s_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		s_art.position = Vector2(-12, -12)
		s_art.size = Vector2(270, 82)
		s_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		skin_holder.add_child(s_art)
	_skin_btn = Button.new()
	_skin_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_skin_btn.flat = true
	_skin_btn.focus_mode = Control.FOCUS_NONE
	_skin_btn.add_theme_font_size_override("font_size", 13)
	_skin_btn.add_theme_color_override("font_color", COL_GOLD)
	_skin_btn.pressed.connect(_cycle_skin)
	skin_holder.add_child(_skin_btn)

	# Skewed Obsidian Slash DIFF button
	var diff_holder := Control.new()
	diff_holder.position = Vector2(936, 626)
	diff_holder.size = Vector2(302, 58)
	diff_holder.rotation_degrees = -1.4
	diff_holder.visible = GameData.mode == GameData.GameMode.VS_AI or GameData.mode == GameData.GameMode.AI_SPECTATOR
	add_child(diff_holder)
	if ResourceLoader.exists(TEX_BTN_OBSIDIAN):
		var d_art := TextureRect.new()
		d_art.texture = load(TEX_BTN_OBSIDIAN) as Texture2D
		d_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		d_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		d_art.position = Vector2(-14, -14)
		d_art.size = Vector2(330, 86)
		d_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		diff_holder.add_child(d_art)
	_diff_btn = Button.new()
	_diff_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_diff_btn.flat = true
	_diff_btn.focus_mode = Control.FOCUS_NONE
	_diff_btn.add_theme_font_size_override("font_size", 14)
	_diff_btn.add_theme_color_override("font_color", COL_VERMILION.lightened(0.28))
	_diff_btn.pressed.connect(_cycle_diff)
	diff_holder.add_child(_diff_btn)

	_refresh_mode_pill()
	_refresh_header()
	_refresh_bottom()
	_refresh_badges()
	_refresh_skill_preview(_focus_idx)
	_refresh_skin_btn()


func _build_arena_preview_btn() -> void:
	var btn := Button.new()
	btn.position = Vector2(40, 624)
	btn.size = Vector2(378, 66)
	btn.rotation_degrees = 1.0
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", _style(COL_CARD, COL_IVORY, 1, 5))
	btn.add_theme_stylebox_override("hover", _style(Color(0.14, 0.14, 0.20), COL_GOLD, 2, 6))
	btn.pressed.connect(_cycle_arena)
	add_child(btn)

	var thumb_clip := Panel.new()
	thumb_clip.position = Vector2(14, 6)
	thumb_clip.size = Vector2(98, 54)
	thumb_clip.clip_contents = true
	thumb_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t_sb := StyleBoxFlat.new()
	t_sb.bg_color = COL_OBSIDIAN
	t_sb.border_color = COL_VERMILION
	t_sb.set_border_width_all(2)
	t_sb.corner_radius_top_left = 10
	t_sb.corner_radius_bottom_right = 10
	t_sb.skew = Vector2(-0.18, 0.0)
	thumb_clip.add_theme_stylebox_override("panel", t_sb)
	btn.add_child(thumb_clip)

	_arena_thumb = TextureRect.new()
	_arena_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arena_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_arena_thumb.clip_contents = true
	_arena_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_clip.add_child(_arena_thumb)
	_arena_thumb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var cap := Label.new()
	cap.text = "ARENA  //  ĐẤU TRƯỜNG ↻"
	cap.position = Vector2(120, 11)
	cap.add_theme_font_size_override("font_size", 10)
	cap.add_theme_color_override("font_color", COL_GOLD)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(cap)

	_arena_name_lbl = Label.new()
	_arena_name_lbl.position = Vector2(120, 28)
	_arena_name_lbl.size = Vector2(246, 28)
	_arena_name_lbl.add_theme_font_size_override("font_size", 17)
	_arena_name_lbl.add_theme_color_override("font_color", COL_IVORY)
	_arena_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(_arena_name_lbl)


func _build_boss_ladder_strip() -> void:
	var strip := Panel.new()
	strip.position = Vector2(40, 626)
	strip.size = Vector2(384, 60)
	strip.rotation_degrees = 1.0
	strip.add_theme_stylebox_override("panel", _style(COL_CARD, COL_VERMILION, 2, 6))
	add_child(strip)
	var lbl := Label.new()
	lbl.text = "BOSS LADDER  •  3 ẢI LIÊN TIẾP\n01 Arashi (Dễ) → 02 Takeshi (Vừa) → 03 Enma (Khó)"
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", COL_IVORY)
	strip.add_child(lbl)


func _build_survival_strip() -> void:
	var strip := Panel.new()
	strip.position = Vector2(40, 626)
	strip.size = Vector2(384, 60)
	strip.rotation_degrees = 1.0
	strip.add_theme_stylebox_override("panel", _style(COL_CARD, Color(0.24, 0.88, 0.54), 2, 6))
	add_child(strip)
	var lbl := Label.new()
	lbl.text = "ENDLESS SURVIVAL  •  SINH TỒN VÔ HẠN\nKỷ lục: %d trận thắng • Hồi +32%% HP mỗi trận" % GameData.survival_best
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", COL_IVORY)
	strip.add_child(lbl)


func _build_tourney_strip() -> void:
	var strip := Panel.new()
	strip.position = Vector2(40, 626)
	strip.size = Vector2(384, 60)
	strip.rotation_degrees = 1.0
	strip.add_theme_stylebox_override("panel", _style(COL_CARD, COL_GOLD, 2, 6))
	add_child(strip)
	var lbl := Label.new()
	lbl.text = "TOURNAMENT  •  GIẢI %d VÕ SĨ  •  CÚP: %d\nTứ kết → Bán kết → Chung kết" % [GameData.FIGHTER_ORDER.size(), GameData.tourney_wins]
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", COL_GOLD)
	strip.add_child(lbl)


func _build_card(pos: Vector2, sz: Vector2, fid: String, f: Dictionary, idx: int) -> void:
	var accent: Color = f["accent"]
	var meta: Dictionary = FIGHTER_META.get(fid, FIGHTER_META["arashi"])
	var elem_col: Color = meta["elem_col"]
	var tilts: Array[float] = [-1.4, 1.1, -0.9, 1.5]
	var tilt: float = tilts[idx % 4]

	var holder := Control.new()
	holder.position = pos
	holder.size = sz
	holder.pivot_offset = sz * 0.5
	holder.rotation_degrees = tilt
	add_child(holder)
	_card_holders.append(holder)
	_card_base_y.append(pos.y)
	_card_base_rot.append(tilt)
	_card_accents.append(accent)

	# True slanted parallelogram shard geometry (cuts corners aggressively — NO boring 90° box!)
	var sl := 12.0
	_add_poly(PackedVector2Array([
		Vector2(sl + 5.0, 5.0), Vector2(sz.x + 5.0, 5.0),
		Vector2(sz.x - sl + 5.0, sz.y + 5.0), Vector2(5.0, sz.y + 5.0)
	]), Color(0.0, 0.0, 0.0, 0.68), holder)

	var rim := _add_poly(PackedVector2Array([
		Vector2(sl - 2.0, -2.0), Vector2(sz.x + 2.0, -2.0),
		Vector2(sz.x - sl + 2.0, sz.y + 2.0), Vector2(-2.0, sz.y + 2.0)
	]), Color(COL_IVORY.r, COL_IVORY.g, COL_IVORY.b, 0.30), holder)
	_card_rims.append(rim)

	var bg := _add_poly(PackedVector2Array([
		Vector2(sl, 0.0), Vector2(sz.x, 0.0),
		Vector2(sz.x - sl, sz.y), Vector2(0.0, sz.y)
	]), COL_CARD, holder)
	_card_bgs.append(bg)

	# Slanted fighter accent stripe on left edge
	_add_poly(PackedVector2Array([
		Vector2(sl, 0.0), Vector2(sl + 6.0, 0.0),
		Vector2(6.0, sz.y), Vector2(0.0, sz.y)
	]), accent, holder)

	# True slanted Polygon2D clipped portrait with exact cover-fit UVs!
	var compact := sz.y < 165.0
	var p_w := 106.0 if compact else 116.0
	var portrait_path: String = f["portrait"]
	if ResourceLoader.exists(portrait_path):
		var p_tex := load(portrait_path) as Texture2D
		if p_tex != null:
			var p_pts := PackedVector2Array([
				Vector2(sl + 6.0, 3.0),
				Vector2(p_w + sl + 4.0, 3.0),
				Vector2(p_w + 4.0, sz.y - 3.0),
				Vector2(6.0, sz.y - 3.0),
			])
			var p_poly := _make_slanted_portrait(p_tex, p_pts, Vector2(p_w + sl + 6.0, sz.y))
			holder.add_child(p_poly)

	# Diagonal slash divider right between portrait & info
	_add_poly(PackedVector2Array([
		Vector2(p_w + sl + 4.0, 0.0), Vector2(p_w + sl + 7.0, 0.0),
		Vector2(p_w + 7.0, sz.y), Vector2(p_w + 4.0, sz.y)
	]), accent, holder)

	# Tilted vermilion issue-number stamp breaking slightly out of top corner!
	var code_bg := Panel.new()
	code_bg.position = Vector2(sl - 4.0, -5.0)
	code_bg.size = Vector2(30, 21)
	code_bg.rotation_degrees = -6.0
	code_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	code_bg.add_theme_stylebox_override("panel", _style(COL_VERMILION, COL_OBSIDIAN, 1))
	holder.add_child(code_bg)
	var code_lbl := Label.new()
	code_lbl.text = f["code"]
	code_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	code_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	code_lbl.add_theme_font_size_override("font_size", 11)
	code_lbl.add_theme_color_override("font_color", COL_IVORY)
	code_bg.add_child(code_lbl)

	# Diagonal masking tape decal on top-right corner (shown when focused!)
	var tape := ColorRect.new()
	tape.position = Vector2(sz.x - 36.0, -6.0)
	tape.size = Vector2(46, 14)
	tape.rotation_degrees = 32.0
	tape.color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.92)
	tape.visible = false
	tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(tape)
	_card_tapes.append(tape)

	# P1 / P2 skewed pick badges
	_p1_badges[fid] = _make_pick_badge(holder, Vector2(8, sz.y - 30), "P1", COL_CYAN)
	_p2_badges[fid] = _make_pick_badge(holder, Vector2(56, sz.y - 30), "P2", COL_VERMILION)

	var info_x := p_w + sl + 10.0
	var info_w := sz.x - info_x - 14.0

	var elem_bg := Panel.new()
	elem_bg.position = Vector2(info_x, 8 if compact else 10)
	elem_bg.size = Vector2(78, 17 if compact else 19)
	elem_bg.rotation_degrees = -2.0
	elem_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	elem_bg.add_theme_stylebox_override("panel", _style(Color(elem_col.r, elem_col.g, elem_col.b, 0.16), elem_col, 1))
	holder.add_child(elem_bg)
	var elem_lbl := Label.new()
	elem_lbl.text = meta["element"]
	elem_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	elem_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	elem_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	elem_lbl.add_theme_font_size_override("font_size", 9 if compact else 10)
	elem_lbl.add_theme_color_override("font_color", elem_col.lightened(0.32))
	elem_bg.add_child(elem_lbl)

	var name_lbl := Label.new()
	name_lbl.text = str(f["name"]).to_upper()
	name_lbl.position = Vector2(info_x - 2.0, 26 if compact else 33)
	name_lbl.size = Vector2(info_w, 24 if compact else 28)
	name_lbl.add_theme_font_size_override("font_size", 17 if compact else 20)
	name_lbl.add_theme_color_override("font_color", COL_IVORY)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(name_lbl)

	var role_lbl := Label.new()
	role_lbl.text = f["role"]
	role_lbl.position = Vector2(info_x - 3.0, 48 if compact else 62)
	role_lbl.size = Vector2(info_w, 16 if compact else 18)
	role_lbl.add_theme_font_size_override("font_size", 10 if compact else 11)
	role_lbl.add_theme_color_override("font_color", Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.90))
	role_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(role_lbl)

	var sy0 := 67.0 if compact else 90.0
	var sstep := 16.0 if compact else 24.0
	_add_stat_bar(holder, info_x - 5.0, sy0, "HP", float(meta["hp_r"]), str(meta["hp"]), COL_VERMILION)
	_add_stat_bar(holder, info_x - 6.0, sy0 + sstep, "SPD", float(meta["spd_r"]), "%d" % int(round(float(meta["spd_r"]) * 100)), COL_CYAN)
	_add_stat_bar(holder, info_x - 7.0, sy0 + sstep * 2.0, "ATK", float(meta["atk_r"]), "%d" % int(round(float(meta["atk_r"]) * 100)), COL_GOLD)

	var ult_y := sz.y - (24.0 if compact else 34.0)
	var ult_lbl := Label.new()
	ult_lbl.text = "◆ %s" % str(f["ult_name"]).to_upper()
	ult_lbl.position = Vector2(info_x - 8.0, ult_y)
	ult_lbl.size = Vector2(info_w + 4.0, 20.0 if compact else 28.0)
	ult_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ult_lbl.add_theme_font_size_override("font_size", 9 if compact else 11)
	ult_lbl.add_theme_color_override("font_color", accent.lightened(0.32))
	ult_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(ult_lbl)

	var card := Button.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.flat = true
	card.focus_mode = Control.FOCUS_NONE
	card.pressed.connect(func() -> void: _on_fighter_picked(fid))
	card.mouse_entered.connect(func() -> void:
		AudioManager.play_sfx("ui_hover", 0.05, 0.65)
		_focus_idx = idx
		_refresh_skill_preview(idx)
	)
	holder.add_child(card)
	_card_nodes.append(card)
	# Snappy staggered editorial card cascade entrance!
	var final_y := pos.y
	holder.position.y = final_y + 26.0
	holder.modulate.a = 0.0
	var ctw := holder.create_tween().set_parallel(true)
	var anim_i := float(idx % PAGE_SIZE)
	ctw.tween_property(holder, "position:y", final_y, 0.24).set_delay(anim_i * 0.025).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ctw.tween_property(holder, "modulate:a", 1.0, 0.18).set_delay(anim_i * 0.025)


func _make_pick_badge(parent: Control, pos: Vector2, txt: String, col: Color) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = Vector2(46, 24)
	p.rotation_degrees = -4.0
	p.visible = false
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _style(col, COL_OBSIDIAN, 2))
	parent.add_child(p)
	var l := Label.new()
	l.text = txt
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", COL_OBSIDIAN)
	p.add_child(l)
	return p


func _add_stat_bar(card: Control, x0: float, y: float, label_txt: String, ratio: float, val_txt: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.position = Vector2(x0, y)
	lbl.size = Vector2(26, 14)
	lbl.add_theme_font_size_override("font_size", 9)
	lbl.add_theme_color_override("font_color", Color(COL_IVORY.r, COL_IVORY.g, COL_IVORY.b, 0.72))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(lbl)

	var bx := x0 + 28.0
	var bw := 82.0
	_add_poly(PackedVector2Array([
		Vector2(bx + 3.0, y + 4.0), Vector2(bx + bw + 3.0, y + 4.0),
		Vector2(bx + bw, y + 9.0), Vector2(bx, y + 9.0)
	]), Color(0.18, 0.18, 0.24), card)
	var fw := bw * clampf(ratio, 0.1, 1.0)
	_add_poly(PackedVector2Array([
		Vector2(bx + 3.0, y + 4.0), Vector2(bx + fw + 3.0, y + 4.0),
		Vector2(bx + fw, y + 9.0), Vector2(bx, y + 9.0)
	]), col, card)

	var val := Label.new()
	val.text = val_txt
	val.position = Vector2(bx + bw + 3.0, y)
	val.size = Vector2(26, 14)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.add_theme_font_size_override("font_size", 9)
	val.add_theme_color_override("font_color", col.lightened(0.24))
	val.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(val)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var n := GameData.FIGHTER_ORDER.size()
		if event.is_action_pressed("move_left"):
			_focus_idx = (_focus_idx + n - 1) % n
			_refresh_skill_preview(_focus_idx)
			AudioManager.play_sfx("ui_hover", 0.05, 0.65)
		elif event.is_action_pressed("move_right"):
			_focus_idx = (_focus_idx + 1) % n
			_refresh_skill_preview(_focus_idx)
			AudioManager.play_sfx("ui_hover", 0.05, 0.65)
		elif event.keycode == KEY_UP or event.keycode == KEY_W:
			_focus_idx = (_focus_idx + n - GRID_COLS) % n
			_refresh_skill_preview(_focus_idx)
			AudioManager.play_sfx("ui_hover", 0.05, 0.65)
		elif event.keycode == KEY_DOWN or event.keycode == KEY_S:
			_focus_idx = (_focus_idx + GRID_COLS) % n
			_refresh_skill_preview(_focus_idx)
			AudioManager.play_sfx("ui_hover", 0.05, 0.65)
		elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			_on_fighter_picked(GameData.FIGHTER_ORDER[_focus_idx])
		elif event.keycode == KEY_R:
			_pick_random()
		elif event.keycode == KEY_TAB:
			var pages := int(ceil(float(n) / float(PAGE_SIZE)))
			if pages > 1:
				AudioManager.play_sfx("ui_click", 0.05, 0.90)
				_set_page((_page + 1) % pages, true)
		elif event.is_action_pressed("pause"):
			AudioManager.play_sfx("ui_click", 0.04, 0.85)
			if _picking_p2:
				_picking_p2 = false
				_refresh_header()
				_refresh_badges()
			else:
				GameData.change_scene("res://scenes/menu.tscn")


func _set_page(p: int, move_focus: bool) -> void:
	var total := GameData.FIGHTER_ORDER.size()
	var pages := maxi(1, int(ceil(float(total) / float(PAGE_SIZE))))
	_page = (p + pages) % pages
	var p0 := _page * PAGE_SIZE
	var p1 := mini(total - 1, p0 + PAGE_SIZE - 1)
	for ci in _card_holders.size():
		var on_page := ci >= p0 and ci <= p1
		_card_holders[ci].visible = on_page
	if _page_btn != null:
		_page_btn.text = "TRANG %d/%d  [%02d–%02d]  ⇄" % [_page + 1, pages, p0 + 1, p1 + 1]
	if move_focus and (_focus_idx < p0 or _focus_idx > p1):
		_focus_idx = p0
		_refresh_skill_preview(_focus_idx)


func _refresh_skill_preview(idx: int) -> void:
	var clamped_idx := clampi(idx, 0, GameData.FIGHTER_ORDER.size() - 1)
	var target_page := int(clamped_idx / PAGE_SIZE)
	if target_page != _page and GameData.FIGHTER_ORDER.size() > PAGE_SIZE:
		_set_page(target_page, false)
	for ci in _card_holders.size():
		var h := _card_holders[ci]
		if is_instance_valid(h):
			var is_foc := ci == clamped_idx
			var acc: Color = _card_accents[ci]
			h.z_index = 6 if is_foc else 0
			var tw := h.create_tween().set_parallel(true)
			tw.tween_property(h, "position:y", _card_base_y[ci] - (9.0 if is_foc else 0.0), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(h, "rotation_degrees", 0.0 if is_foc else _card_base_rot[ci], 0.11)
			tw.tween_property(h, "scale", Vector2(1.05, 1.05) if is_foc else Vector2.ONE, 0.11)
			if ci < _card_rims.size():
				_card_rims[ci].color = acc.lightened(0.28) if is_foc else Color(COL_IVORY.r, COL_IVORY.g, COL_IVORY.b, 0.28)
			if ci < _card_bgs.size():
				_card_bgs[ci].color = Color(0.11, 0.11, 0.15, 1.0) if is_foc else COL_CARD
			if ci < _card_tapes.size():
				_card_tapes[ci].visible = is_foc

	if _skill_preview_bar == null:
		return
	for ch in _skill_preview_bar.get_children():
		ch.queue_free()
	var fid := GameData.FIGHTER_ORDER[clamped_idx]
	var f := GameData.get_fighter(fid)
	var f_acc: Color = f["accent"]
	if _preview_accent_bar:
		_preview_accent_bar.color = f_acc

	var title := Label.new()
	title.text = "%s // %s" % [f["code"], str(f["name"]).to_upper()]
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", f_acc.lightened(0.28))
	_skill_preview_bar.add_child(title)
	for i in range(1, 5):
		var sk: Dictionary = f["skills"][i]
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		_skill_preview_bar.add_child(box)
		var ipath := "res://assets/icons/%s_%d.png" % [fid, i]
		if ResourceLoader.exists(ipath):
			var ic := TextureRect.new()
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.custom_minimum_size = Vector2(30, 30)
			ic.texture = load(ipath) as Texture2D
			box.add_child(ic)
		var lbl := Label.new()
		var cost_txt := (" • %dNL" % int(sk["cost"])) if sk.has("cost") else " • 100% Nộ"
		lbl.text = "[%s] %s (%d ST%s)" % [sk["key"], sk["name"], int(sk.get("dmg", 0)), cost_txt]
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", COL_IVORY)
		box.add_child(lbl)


func _cycle_skin() -> void:
	AudioManager.play_sfx("ui_click", 0.05, 0.85)
	var next_s := (GameData.p1_skin + 1) % GameData.SKIN_DATA.size()
	for _try in GameData.SKIN_DATA.size():
		if GameData.is_skin_unlocked(next_s):
			GameData.p1_skin = next_s
			GameData.save_data()
			break
		next_s = (next_s + 1) % GameData.SKIN_DATA.size()
	_refresh_skin_btn()


func _refresh_skin_btn() -> void:
	if _skin_btn == null:
		return
	var unlocked_cnt := 0
	for s in GameData.SKIN_DATA.size():
		if GameData.is_skin_unlocked(s):
			unlocked_cnt += 1
	_skin_btn.text = "SKIN: %s (%d/%d) ↻" % [str(GameData.get_skin_label(GameData.p1_skin)).to_upper(), unlocked_cnt, GameData.SKIN_DATA.size()]
	if unlocked_cnt < GameData.SKIN_DATA.size():
		var next_locked := 1 if not GameData.is_skin_unlocked(1) else 2
		_skin_btn.tooltip_text = "Mở khóa tiếp: %s" % GameData.get_skin_unlock_hint(next_locked)
	else:
		_skin_btn.tooltip_text = "Đã mở khóa toàn bộ trang phục!"


func _on_fighter_picked(fid: String) -> void:
	AudioManager.play_sfx("ui_select", 0.04, 0.95)
	if not _picking_p2:
		GameData.p1_id = fid
		if GameData.mode == GameData.GameMode.BOSS_RUSH:
			GameData.start_boss_rush(fid)
			GameData.change_scene("res://scenes/battle.tscn")
		elif GameData.mode == GameData.GameMode.SURVIVAL:
			GameData.start_survival(fid)
			GameData.change_scene("res://scenes/battle.tscn")
		elif GameData.mode == GameData.GameMode.TOURNAMENT:
			GameData.start_tournament(fid)
			GameData.change_scene("res://scenes/battle.tscn")
		elif GameData.mode == GameData.GameMode.TRAINING:
			GameData.p2_id = GameData.FIGHTER_ORDER[(GameData.FIGHTER_ORDER.find(fid) + 1) % GameData.FIGHTER_ORDER.size()]
			GameData.change_scene("res://scenes/battle.tscn")
		else:
			_picking_p2 = true
			_refresh_header()
			_refresh_badges()
	else:
		GameData.p2_id = fid
		GameData.change_scene("res://scenes/battle.tscn")


func _pick_random() -> void:
	_on_fighter_picked(GameData.FIGHTER_ORDER[randi() % GameData.FIGHTER_ORDER.size()])


func _cycle_arena() -> void:
	AudioManager.play_sfx("ui_click", 0.05, 0.8)
	var idx := GameData.ARENA_ORDER.find(GameData.arena_id)
	GameData.arena_id = GameData.ARENA_ORDER[(idx + 1) % GameData.ARENA_ORDER.size()]
	_refresh_bottom()


func _cycle_diff() -> void:
	AudioManager.play_sfx("ui_click", 0.05, 0.8)
	GameData.ai_difficulty = (GameData.ai_difficulty + 1) % 3
	_refresh_bottom()


func _refresh_mode_pill() -> void:
	match GameData.mode:
		GameData.GameMode.VS_AI:
			_mode_pill.text = "VS AI  •  1V1"
		GameData.GameMode.BOSS_RUSH:
			_mode_pill.text = "BOSS RUSH  ◆◆◆"
		GameData.GameMode.VS_LOCAL:
			_mode_pill.text = "LOCAL VERSUS  2P"
		GameData.GameMode.TRAINING:
			_mode_pill.text = "TRAINING  •  THỬ CHIÊU"
		GameData.GameMode.AI_SPECTATOR:
			_mode_pill.text = "SPECTATOR  •  AI vs AI"
		GameData.GameMode.SURVIVAL:
			_mode_pill.text = "SURVIVAL  ∞"
		GameData.GameMode.TOURNAMENT:
			_mode_pill.text = "TOURNAMENT  •  %d" % GameData.FIGHTER_ORDER.size()


func _refresh_header() -> void:
	if not _picking_p2:
		_header_lbl.text = "ROSTER  /  CHỌN VÕ SĨ"
		_sub_lbl.text = "ISSUE 04  •  01 — %02d  •  [TAB] Đổi trang  •  [A/D/W/S] + [ENTER]" % GameData.FIGHTER_ORDER.size()
	else:
		_header_lbl.text = "VERSUS  /  CHỌN ĐỐI THỦ"
		_sub_lbl.text = "P1 ĐÃ CHỌN %s  —  CHỌN TIẾP ĐỐI THỦ!" % str(GameData.get_fighter(GameData.p1_id)["name"]).to_upper()


func _refresh_badges() -> void:
	for fid in GameData.FIGHTER_ORDER:
		(_p1_badges[fid] as Panel).visible = _picking_p2 and fid == GameData.p1_id
		(_p2_badges[fid] as Panel).visible = false


func _refresh_bottom() -> void:
	var arena := GameData.get_arena(GameData.arena_id)
	var bg_path: String = arena["bg"]
	if ResourceLoader.exists(bg_path):
		var tex := load(bg_path) as Texture2D
		_bg_tex.texture = tex
		if _arena_thumb:
			_arena_thumb.texture = tex
	if _arena_name_lbl:
		_arena_name_lbl.text = arena["name"]
	if _diff_btn:
		_diff_btn.text = "AI DIFFICULTY: %s  ↻" % str(GameData.get_difficulty_label(GameData.ai_difficulty)).to_upper()
