extends Node
class_name ShinobiVFX
## Signature 2D anime VFX per fighter, with heavily invested Arashi (wind ninja) skill kit:
## - Q: Wind Dash burst + speed streaks
## - Z: 3-way spinning shuriken barrage
## - X: Shadow Clone smoke puff + 2 rushing clone fighters striking forward
## - C: Multi-ring spiraling wind orb + shockwave detonation
## - R: Rising tornado pillar + giant 4-blade wind shuriken sphere + mega explosion


static var _add_mat: CanvasItemMaterial = null
static var _vivid_mat: ShaderMaterial = null
static var _sf_cache: Dictionary = {}
static var _norm_cache: Dictionary = {}
static var _ground_decals: Array[Node2D] = []


static func _make_add_mat() -> CanvasItemMaterial:
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add_mat


static func _make_vivid_mat() -> Material:
	if _vivid_mat == null:
		var sp := "res://assets/shaders/vfx_vivid.gdshader"
		if ResourceLoader.exists(sp):
			_vivid_mat = ShaderMaterial.new()
			_vivid_mat.shader = load(sp) as Shader
		else:
			return _make_add_mat()
	return _vivid_mat


static func get_cached_frames(folder_prefix: String, fps: float, loop_anim: bool, start_idx: int = 1, end_idx: int = 6) -> Dictionary:
	var key := "%s|%d|%d|%.1f|%s" % [folder_prefix, start_idx, end_idx, fps, str(loop_anim)]
	if _sf_cache.has(key):
		return {"sf": _sf_cache[key], "norm": float(_norm_cache.get(key, 1.0))}
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	sf.add_animation("fx")
	sf.set_animation_speed("fx", fps)
	sf.set_animation_loop("fx", loop_anim)
	var count := 0
	var first_tex: Texture2D = null
	for i in range(start_idx, end_idx + 1):
		var path := "%s_%02d.png" % [folder_prefix, i]
		if ResourceLoader.exists(path):
			var tx := load(path) as Texture2D
			if first_tex == null:
				first_tex = tx
			sf.add_frame("fx", tx)
			count += 1
	if count == 0:
		return {"sf": null, "norm": 1.0}
	var auto_norm := 1.0
	if first_tex != null and first_tex.get_height() > 0:
		var ref_h := 300.0 if first_tex.get_width() > first_tex.get_height() else 240.0
		auto_norm = ref_h / float(first_tex.get_height())
	_sf_cache[key] = sf
	_norm_cache[key] = auto_norm
	return {"sf": sf, "norm": auto_norm}


static func prewarm_fighters(fighter_ids: Array) -> void:
	# Preload active fighters' VFX strips once at match start so 1st skill has 0ms stutter!
	var dash_set := {}
	for fid in fighter_ids:
		var s_id := str(fid)
		var elem := str(DASH_ELEMENT_MAP.get(s_id, "wind"))
		if not dash_set.has(elem):
			dash_set[elem] = true
			get_cached_frames("res://assets/vfx/dash/%s" % elem, 24.0, false)
		var vfx_map := {
			"arashi": ["smoke", "explosion", "rasengan", "rasenshuriken", "kyuubi"],
			"kuro": ["blink", "slash", "chidori", "eye_vortex", "amaterasu", "kirin"],
			"takeshi": ["wood_bind", "wood_dragon", "gold_fist", "thousand_arms", "rashomon"],
			"enma": ["fireball", "susanoo", "meteor", "susanoo_wave"],
			"rei": ["blue", "red", "purple", "infinity"],
			"kazan": ["dismantle", "fuga", "shrine", "bow"],
			"hinoko": ["wheel", "sundragon", "clearblue"],
			"raiden": ["dragon", "flash", "sixfold_slash"],
			"kairo": ["bajrang", "gatling", "pistol", "whip"],
			"kenjin": ["twister", "asura", "onigiri", "oni_cross"],
			"goken": ["kame", "kame_beam", "uiburst"],
			"shiroi": ["getsuga", "mugetsu", "mugetsu_slash"],
			"yamiro": ["shadow_bolt", "shadow_portal", "shadow_slash", "monarch"],
			"buzan": ["chain_hook", "rip_claw", "saw_wheel", "chainsaw"],
			"hayan": ["wire_hook", "blade_cyclone", "nape_guillotine", "odm_slash"],
			"haruto": ["air_force", "blackwhip", "shoot_kick", "smash100"],
			"hanlin": ["bamboo_dart", "sword_circle", "thunder_bamboo", "bamboo_swords"],
			"tieulam": ["seal_rune", "blood_bolt_arc", "slaughter_wave", "blood_thunder"],
			"tangvu": ["hidden_darts", "bluesilver_vine", "clear_hammer", "soul_rings"],
			"kienton": ["gold_qi_blade", "gold_lotus_shield", "sky_gold_rain", "myriad_swords"],
			"hoshi": ["wind_cone", "hop_afterimage", "normal_consec", "serious_punch"],
			"ruka": ["yoyo_spin", "rhythm_ghost", "thunder_palm", "godspeed"],
			"seiro": ["star_finger", "ora_flurry", "time_stop_clock", "star_breaker"],
			"aurelia": ["invisible_air", "mana_burst_ring", "avalon_shield", "excalibur"],
		}
		var names: Array = vfx_map.get(s_id, [])
		for n in names:
			get_cached_frames("res://assets/vfx/%s/%s" % [s_id, str(n)], 18.0, false)


static func spawn_impact_flare(parent: Node, pos: Vector2, color: Color, size: float = 92.0) -> void:
	var root := Node2D.new()
	root.global_position = pos
	root.z_index = 35
	parent.add_child(root)

	var mat := _make_add_mat()
	for rot_deg in [0.0, 90.0, 45.0]:
		var spike := Polygon2D.new()
		var len_s := size if rot_deg != 45.0 else size * 0.58
		var wid_s := 10.0 if rot_deg != 45.0 else 6.0
		spike.polygon = PackedVector2Array([
			Vector2(-len_s, 0), Vector2(0, -wid_s),
			Vector2(len_s, 0), Vector2(0, wid_s),
		])
		spike.color = Color(1, 1, 1, 0.96) if rot_deg != 45.0 else Color(color.r, color.g, color.b, 0.85)
		spike.rotation_degrees = rot_deg
		spike.material = mat
		root.add_child(spike)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector2(1.45, 1.45), 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "modulate:a", 0.0, 0.16)
	tw.chain().tween_callback(root.queue_free)


static func spawn_hit_sparks(parent: Node, pos: Vector2, color: Color, count: int = 12) -> void:
	# Clean anime impact flare + sharp flying spark needles (NO blue explosion bomb dome!).
	var flare_sz := clampf(44.0 + float(count) * 2.8, 48.0, 96.0)
	spawn_impact_flare(parent, pos, color, flare_sz)
	var mat := _make_add_mat()
	var n := clampi(int(count * 0.7), 5, 10)
	for i in n:
		var ang := (float(i) / float(n)) * TAU + randf_range(-0.28, 0.28)
		var len_s := randf_range(24.0, 56.0)
		var wid_s := randf_range(2.2, 4.4)
		var spark := Polygon2D.new()
		spark.polygon = PackedVector2Array([
			Vector2(0.0, -wid_s * 0.5),
			Vector2(len_s, 0.0),
			Vector2(0.0, wid_s * 0.5),
			Vector2(-len_s * 0.22, 0.0),
		])
		spark.rotation = ang
		spark.global_position = pos + Vector2(cos(ang), sin(ang)) * randf_range(6.0, 18.0)
		spark.color = Color(1, 1, 1, 0.96) if i % 3 == 0 else Color(color.r, color.g, color.b, 0.92).lightened(0.22)
		spark.material = mat
		spark.z_index = 36
		parent.add_child(spark)
		var dist := randf_range(38.0, 88.0)
		var target := spark.global_position + Vector2(cos(ang), sin(ang)) * dist
		var tw := spark.create_tween().set_parallel(true)
		tw.tween_property(spark, "global_position", target, 0.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(spark, "scale", Vector2(0.25, 0.55), 0.19)
		tw.tween_property(spark, "modulate:a", 0.0, 0.20)
		tw.chain().tween_callback(spark.queue_free)


static func spawn_dust_puff(parent: Node, pos: Vector2, facing: float, count: int = 5) -> void:
	for i in count:
		var puff := Polygon2D.new()
		var r := randf_range(9.0, 18.0)
		var pts := PackedVector2Array()
		for k in 8:
			var a := float(k) / 8.0 * TAU
			pts.append(Vector2(cos(a), sin(a)) * r)
		puff.polygon = pts
		puff.color = Color(0.92, 0.88, 0.78, 0.42)
		puff.global_position = pos + Vector2(randf_range(-16, 16), randf_range(-6, 2))
		puff.z_index = 5
		parent.add_child(puff)

		var target := puff.global_position + Vector2(-facing * randf_range(24, 68), -randf_range(10, 32))
		var tw := puff.create_tween()
		tw.set_parallel(true)
		tw.tween_property(puff, "global_position", target, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(puff, "scale", Vector2(1.75, 1.35), 0.32)
		tw.tween_property(puff, "modulate:a", 0.0, 0.32)
		tw.chain().tween_callback(puff.queue_free)


static func _spawn_vfx_anim(
	parent: Node,
	folder_prefix: String,
	pos: Vector2,
	fps: float,
	additive: bool,
	anim_scale: Vector2 = Vector2.ONE,
	loop_anim: bool = false,
	z: int = 34,
	travel_x: float = 0.0,
	duration_override: float = -1.0
) -> AnimatedSprite2D:
	var cached := get_cached_frames(folder_prefix, fps, loop_anim, 1, 6)
	var sf: SpriteFrames = cached["sf"] as SpriteFrames
	if sf == null:
		return null
	var count := sf.get_frame_count("fx")
	var auto_norm: float = float(cached["norm"])

	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = sf
	spr.global_position = pos
	spr.scale = anim_scale * auto_norm
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	spr.z_index = z
	if additive:
		spr.material = _make_vivid_mat()
	parent.add_child(spr)
	spr.play("fx")

	var life := duration_override if duration_override > 0.0 else (float(count) / maxf(1.0, fps))
	if absf(travel_x) > 1.0:
		var tw := spr.create_tween()
		tw.tween_property(spr, "global_position:x", pos.x + travel_x, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(spr.queue_free)
	elif not loop_anim:
		spr.animation_finished.connect(spr.queue_free)
	else:
		get_tree_safe_free(parent, spr, life)
	return spr


static func get_tree_safe_free(parent: Node, node: Node, delay: float) -> void:
	if is_instance_valid(parent) and parent.get_tree():
		var n_ref: WeakRef = weakref(node)
		parent.get_tree().create_timer(delay).timeout.connect(func() -> void:
			var n: Variant = n_ref.get_ref()
			if n != null and is_instance_valid(n):
				(n as Node).queue_free()
		)


static func spawn_smoke_poof(parent: Node, pos: Vector2, scale_mult: float = 1.0) -> void:
	# Use real anime smoke sheet if present!
	var spr := _spawn_vfx_anim(parent, "res://assets/vfx/arashi/smoke", pos, 18.0, false, Vector2(0.85, 0.85) * scale_mult, false, 33)
	if spr != null:
		return
	# Fallback procedural cloud burst
	for i in 9:
		var puff := Polygon2D.new()
		var r := randf_range(18.0, 34.0) * scale_mult
		var pts := PackedVector2Array()
		for k in 10:
			var a := float(k) / 10.0 * TAU
			pts.append(Vector2(cos(a), sin(a)) * r)
		puff.polygon = pts
		puff.color = Color(0.96, 0.97, 1.0, 0.88) if i % 2 == 0 else Color(0.78, 0.84, 0.92, 0.78)
		puff.global_position = pos + Vector2(randf_range(-28, 28) * scale_mult, randf_range(-52, 12) * scale_mult)
		puff.z_index = 31
		parent.add_child(puff)

		var target := puff.global_position + Vector2(randf_range(-42, 42) * scale_mult, randf_range(-48, -8) * scale_mult)
		var tw := puff.create_tween()
		tw.set_parallel(true)
		tw.tween_property(puff, "global_position", target, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(puff, "scale", Vector2(1.7, 1.55), 0.42)
		tw.tween_property(puff, "modulate:a", 0.0, 0.44).set_delay(0.08)
		tw.chain().tween_callback(puff.queue_free)


static func spawn_speed_streaks(parent: Node, pos: Vector2, facing: float, color: Color, count: int = 7) -> void:
	var mat := _make_add_mat()
	for i in count:
		var line := Line2D.new()
		line.material = mat
		line.width = randf_range(3.0, 7.0)
		line.default_color = Color(color.r, color.g, color.b, 0.75) if i % 2 == 0 else Color(1, 1, 1, 0.88)
		var y_off := randf_range(-130.0, -16.0)
		var ln := randf_range(80.0, 175.0)
		line.points = PackedVector2Array([Vector2(0, y_off), Vector2(-facing * ln, y_off)])
		line.global_position = pos + Vector2(randf_range(-20, 20), 0)
		line.z_index = 26
		parent.add_child(line)

		var tw := line.create_tween()
		tw.set_parallel(true)
		tw.tween_property(line, "global_position:x", line.global_position.x - facing * 120.0, 0.22)
		tw.tween_property(line, "modulate:a", 0.0, 0.22)
		tw.chain().tween_callback(line.queue_free)


static func spawn_shadow_clone_rush(parent: Node, pos: Vector2, facing: float, tex: Texture2D, base_scale: Vector2, col: Color) -> void:
	# Upgraded Arashi Shadow Clones: real punching frames + pure anime smoke poof + explosion hit!
	var clone_paths := [
		"res://assets/sprites/arashi_frames/atk_08.png",
		"res://assets/sprites/arashi_frames/atk_25.png",
	]
	for idx in 2:
		var offset_x := -facing * (68.0 + idx * 54.0)
		var start := Vector2(pos.x + offset_x, pos.y - idx * 10.0)
		spawn_smoke_poof(parent, start + Vector2(0, -64), 0.85)
		var c_tex := load(clone_paths[idx]) as Texture2D if ResourceLoader.exists(clone_paths[idx]) else tex
		if c_tex == null:
			spawn_afterimage(parent, start, col, facing)
			continue
		var clone := Sprite2D.new()
		clone.texture = c_tex
		var sc := 180.0 / maxf(1.0, float(c_tex.get_height()))
		clone.scale = Vector2(sc, sc)
		clone.flip_h = facing < 0.0
		clone.global_position = start + Vector2(0.0, -90.0)
		clone.modulate = Color(1.08, 1.02, 0.94, 0.96)
		clone.z_index = 18 - idx
		parent.add_child(clone)

		var target_x := start.x + facing * (295.0 + idx * 42.0)
		var tw := clone.create_tween()
		tw.tween_interval(0.08 * idx)
		tw.tween_property(clone, "global_position:x", target_x, 0.25).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void:
			if is_instance_valid(clone):
				var hit_pos := clone.global_position + Vector2(facing * 52.0, 12.0)
				if ResourceLoader.exists("res://assets/vfx/arashi/explosion_01.png"):
					_spawn_vfx_anim(parent, "res://assets/vfx/arashi/explosion", hit_pos, 24.0, true, Vector2(0.68, 0.68), false, 35)
				else:
					spawn_impact_flare(parent, hit_pos, col, 78.0)
				spawn_smoke_poof(parent, clone.global_position + Vector2(0, 12), 0.78)
				clone.queue_free()
		)


static func spawn_slash_arc(parent: Node, pos: Vector2, facing: float, color: Color, radius: float = 78.0, tilt_deg: float = -18.0, duration: float = 0.18) -> void:
	var root := Node2D.new()
	root.global_position = pos
	root.rotation_degrees = tilt_deg * facing
	root.scale = Vector2(facing, 1.0)
	root.z_index = 32
	parent.add_child(root)

	var mat := _make_add_mat()
	var halo := Line2D.new()
	halo.antialiased = true
	var outer := Line2D.new()
	outer.antialiased = true
	var inner := Line2D.new()
	inner.antialiased = true
	halo.width = 44.0
	halo.default_color = Color(color.r, color.g, color.b, 0.34)
	halo.material = mat
	outer.width = 22.0
	outer.default_color = Color(color.r, color.g, color.b, 0.92)
	outer.material = mat
	inner.width = 8.0
	inner.default_color = Color(1, 1, 1, 1.0)
	inner.material = mat

	var pts := PackedVector2Array()
	for i in 17:
		var a := lerpf(-1.28, 1.28, float(i) / 16.0)
		pts.append(Vector2(cos(a) * radius, sin(a) * radius * 0.72))
	halo.points = pts
	outer.points = pts
	inner.points = pts
	root.add_child(halo)
	root.add_child(outer)
	root.add_child(inner)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector2(facing * 1.38, 1.26), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "modulate:a", 0.0, duration)
	tw.chain().tween_callback(root.queue_free)


static func spawn_ring_burst(parent: Node, pos: Vector2, color: Color, target_radius: float = 100.0, duration: float = 0.28) -> void:
	var mat := _make_add_mat()
	for layer in 2:
		var ring := Line2D.new()
		ring.material = mat
		ring.width = 10.0 if layer == 0 else 4.0
		ring.default_color = Color(color.r, color.g, color.b, 0.9) if layer == 0 else Color(1, 1, 1, 0.95)
		ring.global_position = pos
		ring.z_index = 28
		var pts := PackedVector2Array()
		for i in 29:
			var a := float(i) / 28.0 * TAU
			pts.append(Vector2(cos(a), sin(a)) * 22.0)
		ring.points = pts
		parent.add_child(ring)

		var sc := (target_radius / 22.0) * (1.0 if layer == 0 else 1.22)
		var tw := ring.create_tween()
		tw.set_parallel(true)
		tw.tween_property(ring, "scale", Vector2(sc, sc * 0.52), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(ring, "modulate:a", 0.0, duration)
		tw.chain().tween_callback(ring.queue_free)


static func spawn_afterimage(parent: Node, pos: Vector2, color: Color, facing: float, tex: Texture2D = null, spr_scale: Vector2 = Vector2.ONE) -> void:
	var mat := _make_add_mat()
	if tex != null:
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.scale = Vector2(spr_scale.x * facing, spr_scale.y)
		spr.offset = Vector2(0, -tex.get_height() * 0.5)
		spr.modulate = Color(color.r, color.g, color.b, 0.58)
		spr.material = mat
		spr.global_position = pos
		spr.z_index = 8
		parent.add_child(spr)
		var tw := spr.create_tween()
		tw.tween_property(spr, "modulate:a", 0.0, 0.24)
		tw.chain().tween_callback(spr.queue_free)
		return

	var ghost := Polygon2D.new()
	ghost.polygon = PackedVector2Array([
		Vector2(-18, -120), Vector2(18, -120),
		Vector2(24, -60), Vector2(18, 0),
		Vector2(-18, 0), Vector2(-24, -60),
	])
	ghost.color = Color(color.r, color.g, color.b, 0.42)
	ghost.material = mat
	ghost.global_position = pos
	ghost.scale = Vector2(facing, 1.0)
	parent.add_child(ghost)
	var tw2 := ghost.create_tween()
	tw2.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tw2.chain().tween_callback(ghost.queue_free)


static func spawn_damage_number(parent: Node, pos: Vector2, text_val: String, color: Color, big: bool = false) -> void:
	# Clean crisp floating combat callout / damage number (no dark box backdrop).
	var root := Node2D.new()
	var jitter_x := randf_range(-24.0, 24.0)
	root.global_position = pos + Vector2(jitter_x, randf_range(-18.0, -6.0))
	root.z_index = 45
	root.scale = Vector2(1.42, 1.42) if big else Vector2(1.24, 1.24)
	parent.add_child(root)

	var lbl := Label.new()
	lbl.text = text_val
	lbl.position = Vector2(-180.0, -28.0)
	lbl.size = Vector2(360.0, 56.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 32 if big else 26)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.06, 0.96))
	lbl.add_theme_constant_override("outline_size", 7)
	root.add_child(lbl)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "global_position:y", root.global_position.y - (82.0 if big else 68.0), 0.54).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "modulate:a", 0.0, 0.36).set_delay(0.22)
	tw.chain().tween_callback(root.queue_free)


static func spawn_tornado_pillar(parent: Node, pos: Vector2, col: Color, height: float = 340.0) -> void:
	var mat := _make_add_mat()
	for i in 6:
		var ring := Line2D.new()
		ring.material = mat
		ring.width = 14.0 - i * 1.5
		ring.default_color = col if i % 2 == 0 else Color(1, 1, 1, 0.88)
		var r := 52.0 + i * 24.0
		var pts := PackedVector2Array()
		for k in 25:
			var a := float(k) / 24.0 * TAU
			pts.append(Vector2(cos(a) * r, sin(a) * r * 0.24))
		ring.points = pts
		ring.global_position = pos + Vector2(0, -i * (height / 6.0))
		ring.z_index = 26
		parent.add_child(ring)

		var tw := ring.create_tween()
		tw.set_parallel(true)
		tw.tween_property(ring, "scale", Vector2(1.48, 1.25), 0.52).set_delay(i * 0.04)
		tw.tween_property(ring, "modulate:a", 0.0, 0.42).set_delay(0.16 + i * 0.04)
		tw.chain().tween_callback(ring.queue_free)


static func spawn_wind_shuriken_sphere(parent: Node, pos: Vector2, facing: float, radius: float = 112.0, col: Color = Color(0.24, 0.78, 1.0), is_ultimate: bool = false) -> void:
	# Use real anime Rasengan / Rasenshuriken & Explosion dome sheets!
	var prefix := "res://assets/vfx/arashi/rasenshuriken" if is_ultimate else "res://assets/vfx/arashi/rasengan"
	var sc := 1.48 if is_ultimate else 0.92
	var travel_dx := (390.0 if is_ultimate else 270.0) * facing
	var life := 0.56 if is_ultimate else 0.44
	var spr := _spawn_vfx_anim(parent, prefix, pos, 22.0, true, Vector2(sc, sc), true, 35, travel_dx, life)
	if spr != null:
		var tw := spr.create_tween()
		tw.tween_property(spr, "rotation", (14.0 if is_ultimate else 10.0) * facing, life)
		if is_instance_valid(parent) and parent.get_tree():
			var end_pos := pos + Vector2(travel_dx, 0.0)
			var p_ref: WeakRef = weakref(parent)
			parent.get_tree().create_timer(life).timeout.connect(func() -> void:
				var p: Node = p_ref.get_ref() as Node
				if p != null and is_instance_valid(p):
					var esc := 1.85 if is_ultimate else 1.25
					_spawn_vfx_anim(p, "res://assets/vfx/arashi/explosion", end_pos + Vector2(0, 12), 18.0, true, Vector2(esc, esc), false, 36)
					spawn_ring_burst(p, end_pos, col, 240.0 if is_ultimate else 145.0, 0.34)
			)
		return
	var root := Node2D.new()
	root.global_position = pos
	root.z_index = 34
	parent.add_child(root)
	var mat := _make_add_mat()

	# 4 giant crescent spinning wind blades (Rasenshuriken vibe!)
	for b in 4:
		var blade := Polygon2D.new()
		var l := radius * (1.75 if is_ultimate else 1.35)
		var w := radius * 0.34
		blade.polygon = PackedVector2Array([
			Vector2(0, -w * 0.5),
			Vector2(l * 0.72, -w),
			Vector2(l, 0),
			Vector2(l * 0.65, w * 0.85),
			Vector2(0, w * 0.3),
		])
		blade.rotation = b * PI * 0.5
		blade.color = Color(col.r, col.g, col.b, 0.62)
		blade.material = mat
		root.add_child(blade)

		var b_core := Polygon2D.new()
		b_core.polygon = blade.polygon
		b_core.scale = Vector2(0.84, 0.48)
		b_core.rotation = blade.rotation
		b_core.color = Color(1, 1, 1, 0.88)
		b_core.material = mat
		root.add_child(b_core)

	# 4 spiraling concentric energy rings
	for r_idx in 4:
		var ring := Line2D.new()
		ring.material = mat
		ring.width = 12.0 - r_idx * 2.2
		ring.default_color = col if r_idx < 2 else Color(1, 1, 1, 0.96)
		var pts := PackedVector2Array()
		var rr := radius * (1.0 - r_idx * 0.18)
		for k in 25:
			var a := float(k) / 24.0 * TAU
			pts.append(Vector2(cos(a) * rr, sin(a) * rr * (0.38 if r_idx % 2 == 1 else 0.92)))
		ring.points = pts
		ring.rotation_degrees = r_idx * 44.0
		root.add_child(ring)

	var core := Polygon2D.new()
	core.material = mat
	var cpts := PackedVector2Array()
	for k in 14:
		var a := float(k) / 14.0 * TAU
		cpts.append(Vector2(cos(a), sin(a)) * radius * 0.48)
	core.polygon = cpts
	core.color = Color(0.92, 0.98, 1.0, 0.98)
	root.add_child(core)

	var travel := 380.0 if is_ultimate else 255.0
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "rotation", (16.0 if is_ultimate else 12.0) * facing, 0.52)
	tw.tween_property(root, "global_position:x", pos.x + facing * travel, 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "scale", Vector2(1.42, 1.42) if is_ultimate else Vector2(1.22, 1.22), 0.52)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(root):
			var end_pos := root.global_position
			spawn_impact_flare(parent, end_pos, col, 185.0 if is_ultimate else 120.0)
			spawn_ring_burst(parent, end_pos, col, 240.0 if is_ultimate else 145.0, 0.36)
			spawn_ring_burst(parent, end_pos, Color(1.0, 0.9, 0.35), 180.0 if is_ultimate else 110.0, 0.3)
			spawn_hit_sparks(parent, end_pos, col, 20 if is_ultimate else 12)
			root.queue_free()
	)


static func spawn_cyclone_sphere(parent: Node, pos: Vector2, facing: float, radius: float = 82.0, col: Color = Color(0.24, 0.78, 1.0)) -> void:
	spawn_wind_shuriken_sphere(parent, pos, facing, radius, col, false)


static func spawn_lightning_pillar(parent: Node, pos: Vector2, color: Color, height: float = 480.0) -> void:
	var root := Node2D.new()
	root.global_position = pos
	root.z_index = 30
	parent.add_child(root)

	var mat := _make_add_mat()
	var halo := Line2D.new()
	halo.material = mat
	halo.width = 64.0
	halo.default_color = Color(color.r, color.g, color.b, 0.35)
	var beam := Line2D.new()
	beam.material = mat
	beam.width = 24.0
	beam.default_color = Color(color.r, color.g, color.b, 0.96)
	var core := Line2D.new()
	core.material = mat
	core.width = 9.0
	core.default_color = Color(1, 1, 1, 1.0)

	var pts := PackedVector2Array()
	for i in 12:
		var t := float(i) / 11.0
		var x_off := 0.0 if i == 0 or i == 11 else randf_range(-34.0, 34.0)
		pts.append(Vector2(x_off, -height * (1.0 - t)))
	halo.points = pts
	beam.points = pts
	core.points = pts
	root.add_child(halo)
	root.add_child(beam)
	root.add_child(core)

	for b in 3:
		var branch := Line2D.new()
		branch.material = mat
		branch.width = 6.0
		branch.default_color = Color(color.r, color.g, color.b, 0.85)
		var origin := pts[randi_range(2, 8)]
		branch.points = PackedVector2Array([
			origin,
			origin + Vector2(randf_range(-58, 58), randf_range(26, 62)),
			origin + Vector2(randf_range(-95, 95), randf_range(68, 120)),
		])
		root.add_child(branch)

	spawn_ring_burst(parent, pos, color, 145.0, 0.36)
	spawn_impact_flare(parent, pos + Vector2(0, -32), color, 115.0)
	spawn_dust_puff(parent, pos, 1.0, 6)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(halo, "width", 4.0, 0.3)
	tw.tween_property(beam, "width", 1.0, 0.3)
	tw.tween_property(root, "modulate:a", 0.0, 0.34)
	tw.chain().tween_callback(root.queue_free)


static func spawn_wood_stakes(parent: Node, pos: Vector2, count: int = 5) -> void:
	for i in count:
		var stake := Polygon2D.new()
		var h := randf_range(85.0, 145.0)
		stake.polygon = PackedVector2Array([Vector2(-14, 0), Vector2(-6, -h), Vector2(0, -h - 18), Vector2(10, -h + 8), Vector2(14, 0)])
		stake.color = Color(0.46, 0.28, 0.14) if i % 2 == 0 else Color(0.32, 0.52, 0.2)
		stake.global_position = pos + Vector2((i - count * 0.5) * 30.0, 0.0)
		stake.scale = Vector2(1.0, 0.05)
		stake.z_index = 22
		parent.add_child(stake)
		var tw := stake.create_tween()
		tw.tween_property(stake, "scale:y", 1.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.48)
		tw.tween_property(stake, "modulate:a", 0.0, 0.28)
		tw.chain().tween_callback(stake.queue_free)


static func spawn_takeshi_bind(parent: Node, pos: Vector2, scale_mult: float = 1.0) -> void:
	# Solid RGBA wood roots (additive=false so rich brown bark & emerald aura pop clearly on daylight arenas!)
	var spr := _spawn_vfx_anim(parent, "res://assets/vfx/takeshi/wood_bind", pos + Vector2(0, -82), 14.0, false, Vector2(1.02, 1.08) * scale_mult, false, 34)
	if spr == null:
		spawn_wood_stakes(parent, pos, 5)
		spawn_ring_burst(parent, pos + Vector2(0, -18), Color(0.42, 0.84, 0.32), 95.0, 0.4)


static func spawn_takeshi_dragon(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	# Solid RGBA carved wooden dragon head with feathered neck & leaves!
	var start_pos := pos + Vector2(facing * 98.0, -84.0)
	var spr := _spawn_vfx_anim(parent, "res://assets/vfx/takeshi/wood_dragon", start_pos, 15.0, false, Vector2(1.08 * facing, 1.08) * scale_mult, false, 35, facing * 280.0, 0.50)
	if spr == null:
		spawn_wood_stakes(parent, pos + Vector2(facing * 120.0, 0.0), 5)


static func spawn_takeshi_fist(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	var start_pos := pos + Vector2(facing * 112.0, -84.0)
	var spr := _spawn_vfx_anim(parent, "res://assets/vfx/takeshi/gold_fist", start_pos, 15.0, true, Vector2(1.26 * facing, 1.26) * scale_mult, false, 36, facing * 155.0, 0.48)
	if spr == null:
		spawn_summon_strike(parent, pos, facing, Color(1.0, 0.84, 0.24), Color(0.62, 0.42, 0.16))


static func spawn_takeshi_thousand_arms(parent: Node, pos: Vector2, facing: float) -> void:
	# Radial-feathered golden lotus halo behind Takeshi + giant wood fist + wood bind on enemy!
	var spr := _spawn_vfx_anim(parent, "res://assets/vfx/takeshi/thousand_arms", pos + Vector2(facing * 32.0, -138.0), 10.0, true, Vector2(1.92, 1.92), false, 30)
	spawn_takeshi_fist(parent, pos + Vector2(facing * 30.0, 0.0), facing, 1.42)
	spawn_takeshi_bind(parent, pos + Vector2(facing * 195.0, 0.0), 1.18)
	if spr == null:
		spawn_summon_strike(parent, pos, facing, Color(1.0, 0.84, 0.24), Color(0.62, 0.42, 0.16))


static func spawn_enma_susanoo(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	# Real 6-frame violet armored samurai spirit erupting and slashing downward!
	var spr := _spawn_vfx_anim(parent, "res://assets/vfx/enma/susanoo", pos + Vector2(facing * 115.0, -132.0), 11.0, true, Vector2(1.68 * facing, 1.68) * scale_mult, false, 35)
	if spr == null:
		spawn_summon_strike(parent, pos, facing, Color(0.76, 0.34, 1.0), Color(0.24, 0.08, 0.42))


static func spawn_enma_fireburst(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	var spr := _spawn_vfx_anim(parent, "res://assets/vfx/enma/fireball", pos + Vector2(facing * 72.0, -82.0), 18.0, true, Vector2(1.05 * facing, 1.05) * scale_mult, false, 35, facing * 260.0, 0.46)
	if spr == null:
		spawn_impact_flare(parent, pos + Vector2(facing * 64.0, -76.0), Color(1.0, 0.42, 0.14), 88.0)


static func spawn_kuro_blink(parent: Node, pos: Vector2, scale_mult: float = 1.0) -> void:
	var spr := _spawn_vfx_anim(parent, "res://assets/vfx/kuro/blink", pos + Vector2(0, -78), 22.0, true, Vector2(1.05, 1.15) * scale_mult, false, 35)
	if spr == null:
		spawn_ring_burst(parent, pos + Vector2(0, -56), Color(0.24, 0.84, 1.0), 82.0, 0.26)


static func spawn_kuro_slash(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0, flip_y: bool = false) -> void:
	var spr := _spawn_vfx_anim(parent, "res://assets/vfx/kuro/slash", pos + Vector2(facing * 68.0, -78.0), 22.0, true, Vector2(1.15 * facing, -1.15 if flip_y else 1.15) * scale_mult, false, 35)
	if spr == null:
		spawn_slash_arc(parent, pos + Vector2(facing * 64.0, -72.0), facing, Color(1.0, 0.46, 0.18), 86.0, -24.0, 0.24)


static func spawn_kuro_chidori(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	var start_pos := pos + Vector2(facing * 64.0, -78.0)
	var spr := _spawn_vfx_anim(parent, "res://assets/vfx/kuro/chidori", start_pos, 22.0, true, Vector2(0.88, 0.88) * scale_mult, true, 36, facing * 210.0, 0.42)
	if spr != null:
		if is_instance_valid(parent) and parent.get_tree():
			var end_pos := start_pos + Vector2(facing * 210.0, 0.0)
			var p_ref: WeakRef = weakref(parent)
			parent.get_tree().create_timer(0.36).timeout.connect(func() -> void:
				var p: Node = p_ref.get_ref() as Node
				if p != null and is_instance_valid(p):
					_spawn_vfx_anim(p, "res://assets/vfx/kuro/blink", end_pos + Vector2(0, 12), 20.0, true, Vector2(1.25, 1.25) * scale_mult, false, 36)
					spawn_impact_flare(p, end_pos, Color(0.36, 0.78, 1.0), 135.0)
			)
		return
	spawn_lightning_pillar(parent, pos + Vector2(facing * 140.0, 0.0), Color(0.42, 0.62, 1.0), 460.0)


static func spawn_crimson_eye_flash(parent: Node, pos: Vector2) -> void:
	# Use real anime Sharingan crimson eye vortex sheet if present!
	var spr := _spawn_vfx_anim(parent, "res://assets/vfx/kuro/eye_vortex", pos + Vector2(0, -108), 12.0, true, Vector2(1.55, 1.55), false, 36)
	if spr != null:
		return
	var root := Node2D.new()
	root.global_position = pos + Vector2(0, -110)
	root.z_index = 36
	parent.add_child(root)
	var mat := _make_add_mat()
	for i in 2:
		var ring := Line2D.new()
		ring.material = mat
		ring.width = 6.0 if i == 0 else 4.0
		ring.default_color = Color(0.98, 0.16, 0.24, 0.95)
		var pts := PackedVector2Array()
		var r := 68.0 if i == 0 else 38.0
		for k in 25:
			var a := float(k) / 24.0 * TAU
			pts.append(Vector2(cos(a), sin(a)) * r)
		ring.points = pts
		root.add_child(ring)
	for t in 3:
		var dot := Polygon2D.new()
		var a := t * TAU / 3.0
		dot.polygon = PackedVector2Array([Vector2(-6, -6), Vector2(6, -6), Vector2(6, 6), Vector2(-6, 6)])
		dot.color = Color(0.06, 0.02, 0.04)
		dot.position = Vector2(cos(a), sin(a)) * 38.0
		root.add_child(dot)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "rotation", 4.5, 0.55)
	tw.tween_property(root, "scale", Vector2(1.8, 1.8), 0.55)
	tw.tween_property(root, "modulate:a", 0.0, 0.35).set_delay(0.22)
	tw.chain().tween_callback(root.queue_free)


const DASH_ELEMENT_MAP: Dictionary = {
	"arashi": "wind",
	"kenjin": "wind",
	"hayan": "wind",
	"kuro": "lightning",
	"raiden": "lightning",
	"ruka": "lightning",
	"haruto": "lightning",
	"takeshi": "leaf",
	"hanlin": "leaf",
	"tangvu": "leaf",
	"enma": "fire",
	"rei": "void",
	"yamiro": "void",
	"seiro": "void",
	"kazan": "blood",
	"shiroi": "blood",
	"buzan": "blood",
	"tieulam": "blood",
	"hinoko": "water",
	"kairo": "cloud",
	"goken": "silver",
	"kienton": "silver",
	"hoshi": "cloud",
	"aurelia": "silver",
}


static func spawn_element_dash(parent: Node, fighter_id: String, pos: Vector2, facing: float, fallback_col: Color) -> void:
	var elem: String = str(DASH_ELEMENT_MAP.get(fighter_id, "wind"))
	var prefix := "res://assets/vfx/dash/%s" % elem
	var spr := _spawn_vfx_anim(
		parent,
		prefix,
		pos + Vector2(-facing * 20.0, -76.0),
		24.0,
		true,
		Vector2(facing * 0.72, 0.72),
		false,
		34,
		facing * 120.0,
		0.28
	)
	if spr == null:
		spawn_speed_streaks(parent, pos, facing, fallback_col, 7)


static func spawn_dash_burst(parent: Node, elem: String, pos: Vector2, facing: float, scale_mult: float = 0.85, rot_deg: float = 0.0, travel_x: float = 0.0, fps: float = 20.0, duration_override: float = -1.0) -> void:
	var spr := _spawn_vfx_anim(
		parent,
		"res://assets/vfx/dash/%s" % elem,
		pos,
		fps,
		true,
		Vector2(facing * scale_mult, scale_mult),
		false,
		35,
		travel_x,
		duration_override
	)
	if spr != null and absf(rot_deg) > 0.1:
		spr.rotation_degrees = rot_deg


static func spawn_rei_blue(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/rei/blue", pos + Vector2(facing * 72.0, -80.0), 18.0, true, Vector2(0.95 * facing, 0.95) * scale_mult, false, 35, facing * 240.0, 0.42)


static func spawn_rei_red(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/rei/red", pos + Vector2(facing * 92.0, -82.0), 18.0, true, Vector2(1.12 * facing, 1.12) * scale_mult, false, 35, facing * 150.0, 0.44)


static func spawn_rei_purple(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/rei/purple", pos + Vector2(facing * 116.0, -90.0), 16.0, true, Vector2(1.48 * facing, 1.48) * scale_mult, false, 36, facing * 340.0, 0.58)


static func spawn_kazan_dismantle(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/kazan/dismantle", pos + Vector2(facing * 96.0, -80.0), 20.0, true, Vector2(1.08 * facing, 1.08) * scale_mult, false, 35, facing * 210.0, 0.36)


static func spawn_kazan_fuga(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/kazan/fuga", pos + Vector2(facing * 118.0, -92.0), 16.0, true, Vector2(1.24 * facing, 1.24) * scale_mult, false, 36, facing * 220.0, 0.52)


static func spawn_kazan_shrine(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/kazan/shrine", pos + Vector2(facing * 110.0, -138.0), 11.0, true, Vector2(1.62 * facing, 1.62) * scale_mult, false, 34)


static func spawn_hinoko_wheel(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/hinoko/wheel", pos + Vector2(facing * 88.0, -78.0), 18.0, true, Vector2(1.05 * facing, 1.05) * scale_mult, false, 35, facing * 250.0, 0.44)


static func spawn_hinoko_sundragon(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/hinoko/sundragon", pos + Vector2(facing * 124.0, -94.0), 14.0, true, Vector2(1.36 * facing, 1.36) * scale_mult, false, 36, facing * 260.0, 0.56)


static func spawn_raiden_dragon(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/raiden/dragon", pos + Vector2(facing * 126.0, -86.0), 16.0, true, Vector2(1.34 * facing, 1.34) * scale_mult, false, 36, facing * 340.0, 0.52)


static func spawn_kairo_bajrang(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/kairo/bajrang", pos + Vector2(facing * 116.0, -92.0), 14.0, true, Vector2(1.32 * facing, 1.32) * scale_mult, false, 36, facing * 190.0, 0.54)


static func spawn_kenjin_twister(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/kenjin/twister", pos + Vector2(facing * 138.0, -108.0), 14.0, true, Vector2(1.36 * facing, 1.36) * scale_mult, false, 35, facing * 210.0, 0.56)


static func spawn_kenjin_asura(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/kenjin/asura", pos + Vector2(facing * 116.0, -86.0), 18.0, true, Vector2(1.28 * facing, 1.28) * scale_mult, false, 36, facing * 180.0, 0.44)


static func spawn_goken_kame(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/goken/kame", pos + Vector2(facing * 124.0, -82.0), 16.0, true, Vector2(1.34 * facing, 1.34) * scale_mult, false, 36, facing * 300.0, 0.52)


static func spawn_goken_uiburst(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/goken/uiburst", pos + Vector2(facing * 42.0, -126.0), 12.0, true, Vector2(1.62 * facing, 1.62) * scale_mult, false, 35)


static func spawn_shiroi_getsuga(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/shiroi/getsuga", pos + Vector2(facing * 102.0, -82.0), 18.0, true, Vector2(1.08 * facing, 1.08) * scale_mult, false, 35, facing * 280.0, 0.42)


static func spawn_shiroi_mugetsu(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/shiroi/mugetsu", pos + Vector2(facing * 116.0, -86.0), 16.0, true, Vector2(1.38 * facing, 1.38) * scale_mult, false, 36, facing * 310.0, 0.52)


static func spawn_arashi_kyuubi(parent: Node, pos: Vector2, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/arashi/kyuubi", pos + Vector2(0.0, -76.0), 16.0, true, Vector2(1.42, 1.42) * scale_mult, false, 36)


static func spawn_kuro_amaterasu(parent: Node, pos: Vector2, dur: float = 3.2) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/kuro/amaterasu", pos + Vector2(0.0, -68.0), 12.0, true, Vector2(1.18, 1.18), true, 30, 0.0, dur)


static func spawn_kuro_kirin(parent: Node, pos: Vector2, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/kuro/kirin", pos + Vector2(0.0, -110.0), 14.0, true, Vector2(1.62, 1.62) * scale_mult, false, 37)


static func spawn_takeshi_rashomon(parent: Node, pos: Vector2, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/takeshi/rashomon", pos + Vector2(0.0, -112.0), 10.0, true, Vector2(1.48, 1.56) * scale_mult, false, 34, 0.0, 1.35)


static func spawn_enma_meteor(parent: Node, pos: Vector2, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/enma/meteor", pos + Vector2(0.0, -82.0), 14.0, true, Vector2(1.52, 1.52) * scale_mult, false, 37)


static func spawn_rei_infinity(parent: Node, pos: Vector2, dur: float = 1.35) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/rei/infinity", pos + Vector2(0.0, -82.0), 14.0, true, Vector2(1.18, 1.18), true, 35, 0.0, dur)


static func spawn_kazan_bow(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/kazan/bow", pos + Vector2(facing * 86.0, -86.0), 16.0, true, Vector2(1.18 * facing, 1.18) * scale_mult, false, 36)


static func spawn_hinoko_clearblue(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/hinoko/clearblue", pos + Vector2(facing * 54.0, -110.0), 18.0, true, Vector2(1.32 * facing, 1.32) * scale_mult, false, 36)


static func spawn_kenjin_onigiri(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/kenjin/onigiri", pos + Vector2(0.0, -76.0), 20.0, true, Vector2(1.16 * facing, 1.16) * scale_mult, false, 37)


static func spawn_kairo_gatling(parent: Node, pos: Vector2, facing: float, scale_mult: float = 1.0) -> void:
	_spawn_vfx_anim(parent, "res://assets/vfx/kairo/gatling", pos + Vector2(facing * 155.0, -82.0), 18.0, true, Vector2(1.24 * facing, 1.24) * scale_mult, false, 35)


static func spawn_fighter_ultimate(parent: Node, fighter_id: String, pos: Vector2, facing: float, color: Color, secondary: Color) -> void:
	spawn_dust_puff(parent, pos, -facing, 10)
	var p_ref: WeakRef = weakref(parent)
	match fighter_id:
		"arashi":
			spawn_tornado_pillar(parent, pos, Color(0.32, 0.86, 1.0), 360.0)
			spawn_speed_streaks(parent, pos, facing, Color(1.0, 0.88, 0.34), 10)
			spawn_wind_shuriken_sphere(parent, pos + Vector2(facing * 86.0, -88.0), facing, 118.0, Color(0.26, 0.84, 1.0), true)
		"kuro":
			spawn_crimson_eye_flash(parent, pos)
			if ResourceLoader.exists("res://assets/vfx/kuro/blink_01.png"):
				for k in 3:
					var sx := pos.x + facing * (110.0 + k * 95.0)
					if is_instance_valid(parent) and parent.get_tree():
						parent.get_tree().create_timer(0.08 * k).timeout.connect(func() -> void:
							var p: Node = p_ref.get_ref() as Node
							if p != null and is_instance_valid(p):
								spawn_kuro_blink(p, Vector2(sx, pos.y), 1.35)
						)
				spawn_kuro_slash(parent, pos + Vector2(facing * 90.0, 0.0), facing, 1.55, false)
				spawn_kuro_slash(parent, pos + Vector2(facing * 165.0, -24.0), facing, 1.45, true)
				spawn_kuro_chidori(parent, pos + Vector2(facing * 45.0, 0.0), facing, 1.38)
			else:
				for k in 4:
					var sx := pos.x + facing * (100.0 + k * 78.0)
					spawn_lightning_pillar(parent, Vector2(sx, pos.y), Color(0.32, 0.68, 1.0) if k % 2 == 0 else Color(0.95, 0.24, 0.34), 520.0)
		"takeshi":
			spawn_takeshi_thousand_arms(parent, pos, facing)
		"enma":
			if ResourceLoader.exists("res://assets/vfx/enma/susanoo_01.png"):
				spawn_enma_susanoo(parent, pos, facing, 1.28)
				spawn_enma_fireburst(parent, pos + Vector2(facing * 28.0, 0.0), facing, 1.25)
				spawn_crimson_eye_flash(parent, pos)
			else:
				spawn_summon_strike(parent, pos, facing, Color(0.76, 0.34, 1.0), Color(0.24, 0.08, 0.42))
		"rei":
			spawn_element_dash(parent, "rei", pos, facing, color)
			spawn_rei_purple(parent, pos, facing, 1.18)
			spawn_impact_flare(parent, pos + Vector2(facing * 150.0, -88.0), Color(0.76, 0.28, 1.0), 145.0)
		"kazan":
			spawn_kazan_shrine(parent, pos, facing, 1.06)
			spawn_kazan_dismantle(parent, pos + Vector2(facing * 24.0, 0.0), facing, 1.32)
			if is_instance_valid(parent) and parent.get_tree():
				parent.get_tree().create_timer(0.14).timeout.connect(func() -> void:
					var p: Node = p_ref.get_ref() as Node
					if p != null and is_instance_valid(p):
						spawn_kazan_dismantle(p, pos + Vector2(facing * 112.0, -24.0), facing, 1.42)
						spawn_kazan_fuga(p, pos + Vector2(facing * 26.0, 0.0), facing, 1.0)
				)
		"hinoko":
			spawn_hinoko_wheel(parent, pos, facing, 0.96)
			spawn_hinoko_sundragon(parent, pos, facing, 1.22)
			spawn_impact_flare(parent, pos + Vector2(facing * 145.0, -84.0), Color(1.0, 0.56, 0.16), 135.0)
		"raiden":
			spawn_element_dash(parent, "raiden", pos, facing, color)
			spawn_raiden_dragon(parent, pos, facing, 1.28)
			if is_instance_valid(parent) and parent.get_tree():
				parent.get_tree().create_timer(0.12).timeout.connect(func() -> void:
					var p: Node = p_ref.get_ref() as Node
					if p != null and is_instance_valid(p):
						spawn_dash_burst(p, "lightning", pos + Vector2(facing * 195.0, -82.0), facing, 1.25)
				)
		"kairo":
			spawn_element_dash(parent, "kairo", pos, facing, color)
			spawn_kairo_bajrang(parent, pos, facing, 1.36)
			spawn_impact_flare(parent, pos + Vector2(facing * 165.0, -90.0), Color(1.0, 0.92, 0.36), 165.0)
		"kenjin":
			spawn_kenjin_twister(parent, pos, facing, 1.08)
			spawn_kenjin_asura(parent, pos, facing, 1.32)
			if is_instance_valid(parent) and parent.get_tree():
				parent.get_tree().create_timer(0.14).timeout.connect(func() -> void:
					var p: Node = p_ref.get_ref() as Node
					if p != null and is_instance_valid(p):
						spawn_kenjin_asura(p, pos + Vector2(facing * 108.0, -14.0), facing, 1.42)
				)
		"goken":
			spawn_goken_uiburst(parent, pos, facing, 1.08)
			spawn_goken_kame(parent, pos + Vector2(facing * 26.0, 0.0), facing, 1.18)
			spawn_impact_flare(parent, pos + Vector2(facing * 145.0, -84.0), Color(0.76, 0.94, 1.0), 145.0)
		"shiroi":
			spawn_element_dash(parent, "shiroi", pos, facing, color)
			spawn_shiroi_mugetsu(parent, pos, facing, 1.28)
			if is_instance_valid(parent) and parent.get_tree():
				parent.get_tree().create_timer(0.12).timeout.connect(func() -> void:
					var p: Node = p_ref.get_ref() as Node
					if p != null and is_instance_valid(p):
						spawn_dash_burst(p, "blood", pos + Vector2(facing * 145.0, -82.0), facing, 1.15)
				)
		_:
			spawn_summon_strike(parent, pos, facing, color, secondary)


static func spawn_summon_strike(parent: Node, pos: Vector2, facing: float, color: Color, secondary: Color) -> void:
	var root := Node2D.new()
	root.global_position = pos + Vector2(-facing * 140.0, -150.0)
	root.scale = Vector2(facing, 1.0)
	root.z_index = 29
	parent.add_child(root)

	var mat := _make_add_mat()
	var halo := Line2D.new()
	halo.width = 24.0
	halo.default_color = Color(color.r, color.g, color.b, 0.92)
	halo.material = mat
	var hpts := PackedVector2Array()
	for i in 29:
		var a := float(i) / 28.0 * TAU
		hpts.append(Vector2(-46.0 + cos(a) * 116.0, sin(a) * 116.0))
	halo.points = hpts
	root.add_child(halo)

	var fist := Polygon2D.new()
	fist.polygon = PackedVector2Array([
		Vector2(-38, -42), Vector2(198, -56),
		Vector2(276, -34), Vector2(286, 26),
		Vector2(204, 52), Vector2(-38, 38),
	])
	fist.color = Color(secondary.r, secondary.g, secondary.b, 0.94)
	root.add_child(fist)

	var aura := Polygon2D.new()
	aura.polygon = fist.polygon
	aura.scale = Vector2(1.08, 1.22)
	aura.color = Color(color.r, color.g, color.b, 0.42)
	aura.material = mat
	root.add_child(aura)

	var outline := Line2D.new()
	outline.closed = true
	outline.width = 6.0
	outline.default_color = color
	outline.points = fist.polygon
	root.add_child(outline)

	var target := pos + Vector2(facing * 165.0, -48.0)
	var tw := root.create_tween()
	tw.tween_property(root, "global_position", target, 0.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(root, "scale", Vector2(facing * 1.25, 1.25), 0.2)
	tw.tween_interval(0.32)
	tw.tween_property(root, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(root.queue_free)


static func spawn_clash_burst(parent: Node, pos: Vector2) -> void:
	spawn_impact_flare(parent, pos, Color(1.0, 0.92, 0.38), 124.0)
	spawn_ring_burst(parent, pos, Color(1.0, 0.92, 0.42), 118.0, 0.26)
	spawn_ring_burst(parent, pos, Color(0.58, 0.92, 1.0), 86.0, 0.2)
	spawn_hit_sparks(parent, pos, Color(1.0, 0.92, 0.44), 14)


static func spawn_guard_shatter(parent: Node, pos: Vector2, facing: float) -> void:
	spawn_ring_burst(parent, pos, Color(0.42, 0.92, 1.0), 96.0, 0.26)
	spawn_impact_flare(parent, pos, Color(1.0, 0.82, 0.24), 108.0)
	var mat := _make_add_mat()
	for i in 10:
		var shard := Polygon2D.new()
		shard.polygon = PackedVector2Array([Vector2(-10, -4), Vector2(12, 0), Vector2(-6, 7)])
		shard.color = Color(0.56, 0.94, 1.0, 0.95) if i % 2 == 0 else Color(1.0, 0.88, 0.38, 0.95)
		shard.material = mat
		shard.global_position = pos + Vector2(randf_range(-16, 16), randf_range(-32, 32))
		shard.rotation = randf() * TAU
		shard.z_index = 35
		parent.add_child(shard)
		var ang := randf_range(-1.4, 1.4) + (0.0 if facing >= 0.0 else PI)
		var target := shard.global_position + Vector2(cos(ang), sin(ang)) * randf_range(70.0, 165.0)
		var tw := shard.create_tween()
		tw.set_parallel(true)
		tw.tween_property(shard, "global_position", target, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(shard, "rotation", shard.rotation + randf_range(-6.0, 6.0), 0.32)
		tw.tween_property(shard, "modulate:a", 0.0, 0.32)
		tw.chain().tween_callback(shard.queue_free)


static func spawn_corner_spark(parent: Node, pos: Vector2, wall_sign: float) -> void:
	spawn_ring_burst(parent, pos, Color(1.0, 0.86, 0.42), 78.0, 0.22)
	var mat := _make_add_mat()
	for i in 8:
		var spark := Line2D.new()
		spark.material = mat
		spark.width = randf_range(3.0, 5.5)
		spark.default_color = Color(1.0, 0.9, 0.48, 0.92) if i % 2 == 0 else Color(1, 1, 1, 0.95)
		spark.points = PackedVector2Array([Vector2.ZERO, Vector2(-wall_sign * randf_range(28, 62), randf_range(-28, 28))])
		spark.global_position = pos + Vector2(0, randf_range(-38, 28))
		spark.z_index = 30
		parent.add_child(spark)
		var tw := spark.create_tween()
		tw.set_parallel(true)
		tw.tween_property(spark, "global_position:x", spark.global_position.x - wall_sign * randf_range(24, 58), 0.2)
		tw.tween_property(spark, "modulate:a", 0.0, 0.2)
		tw.chain().tween_callback(spark.queue_free)


static func spawn_arena_atmosphere(parent: Node, arena_id: String, ground_y: float) -> void:
	var mat := _make_add_mat()
	match arena_id:
		"valley":
			# Soft rising waterfall mist clouds + sparkling water droplets
			for i in 10:
				var mist := Polygon2D.new()
				var r := randf_range(36.0, 72.0)
				var pts := PackedVector2Array()
				for k in 10:
					var a := float(k) / 10.0 * TAU
					pts.append(Vector2(cos(a) * r * 1.4, sin(a) * r * 0.55))
				mist.polygon = pts
				mist.color = Color(0.84, 0.95, 1.0, randf_range(0.08, 0.16))
				mist.position = Vector2(randf_range(-240, 240), ground_y - randf_range(12, 56))
				mist.z_index = -3
				parent.add_child(mist)
				var tw := mist.create_tween().set_loops()
				var dur := randf_range(3.4, 5.8)
				var base_y := mist.position.y
				tw.tween_property(mist, "position:y", base_y - randf_range(24, 58), dur)
				tw.parallel().tween_property(mist, "modulate:a", 0.0, dur)
				tw.tween_property(mist, "position:y", base_y, 0.01)
				tw.parallel().tween_property(mist, "modulate:a", 1.0, 0.6)
			for i in 16:
				var drop := Polygon2D.new()
				var pts2 := PackedVector2Array()
				for k in 6:
					var a := float(k) / 6.0 * TAU
					pts2.append(Vector2(cos(a), sin(a)) * randf_range(2.2, 4.0))
				drop.polygon = pts2
				drop.material = mat
				drop.color = Color(0.65, 0.94, 1.0, randf_range(0.28, 0.52))
				drop.position = Vector2(randf_range(-560, 560), randf_range(140, ground_y - 20))
				drop.z_index = -2
				parent.add_child(drop)
				var tw2 := drop.create_tween().set_loops()
				var d2 := randf_range(2.4, 4.2)
				var by2 := drop.position.y
				tw2.tween_property(drop, "position:y", by2 - randf_range(34, 80), d2)
				tw2.parallel().tween_property(drop, "modulate:a", 0.0, d2)
				tw2.tween_property(drop, "position:y", by2, 0.01)
				tw2.parallel().tween_property(drop, "modulate:a", 1.0, 0.4)
		"chunin":
			# Wind-swept golden dust & drifting leaves crossing the duel arena
			for i in 14:
				var leaf := Polygon2D.new()
				leaf.polygon = PackedVector2Array([Vector2(-7, 0), Vector2(0, -3.5), Vector2(8, 0), Vector2(0, 3.5)])
				leaf.color = Color(0.68, 0.72, 0.34, 0.62) if i % 2 == 0 else Color(0.92, 0.78, 0.46, 0.48)
				leaf.position = Vector2(randf_range(-720, 420), randf_range(160, ground_y - 16))
				leaf.z_index = -2
				parent.add_child(leaf)
				var tw := leaf.create_tween().set_loops()
				var dur := randf_range(4.2, 6.8)
				var bx := leaf.position.x
				var by := leaf.position.y
				tw.tween_property(leaf, "position", Vector2(bx + randf_range(260, 520), by + randf_range(-34, 52)), dur)
				tw.parallel().tween_property(leaf, "rotation", randf_range(3.0, 7.0), dur)
				tw.parallel().tween_property(leaf, "modulate:a", 0.0, dur * 0.4).set_delay(dur * 0.6)
				tw.tween_property(leaf, "position", Vector2(bx, by), 0.01)
				tw.parallel().tween_property(leaf, "modulate:a", 1.0, 0.4)
		_:
			# Torii shrine sunset rising embers & warm lantern dust
			for i in 22:
				var ember := Polygon2D.new()
				var r := randf_range(2.2, 4.8)
				var pts := PackedVector2Array()
				for k in 6:
					var a := float(k) / 6.0 * TAU
					pts.append(Vector2(cos(a), sin(a)) * r)
				ember.polygon = pts
				ember.material = mat
				ember.color = Color(1.0, randf_range(0.46, 0.78), 0.16, randf_range(0.38, 0.72))
				ember.position = Vector2(randf_range(-640, 640), randf_range(200, ground_y + 10))
				ember.z_index = -2
				parent.add_child(ember)
				var tw := ember.create_tween().set_loops()
				var dur := randf_range(2.6, 4.8)
				var bx := ember.position.x
				var by := ember.position.y
				tw.tween_property(ember, "position", Vector2(bx + randf_range(-42, 42), by - randf_range(85, 175)), dur)
				tw.parallel().tween_property(ember, "modulate:a", 0.0, dur)
				tw.tween_property(ember, "position", Vector2(bx, by), 0.01)
				tw.parallel().tween_property(ember, "modulate:a", 1.0, 0.4)
		"tokyo_neon":
			# Slanted cyan/ivory rain streaks + neon puddle shimmer dots
			for i in 24:
				var drop := ColorRect.new()
				drop.size = Vector2(2.0, randf_range(26.0, 48.0))
				drop.rotation_degrees = 14.0
				drop.color = Color(0.58, 0.92, 1.0, randf_range(0.18, 0.42)) if i % 4 != 0 else Color(1.0, 0.34, 0.38, randf_range(0.16, 0.34))
				drop.position = Vector2(randf_range(-740, 740), randf_range(-80, ground_y - 40))
				drop.z_index = 26
				drop.mouse_filter = Control.MOUSE_FILTER_IGNORE
				parent.add_child(drop)
				var dur := randf_range(0.65, 1.15)
				var bx := drop.position.x
				var by := drop.position.y
				var tw := drop.create_tween().set_loops()
				tw.tween_property(drop, "position", Vector2(bx - 120.0, ground_y + 40.0), dur)
				tw.tween_property(drop, "position", Vector2(bx, -60.0), 0.01)
		"crimson_snow":
			# Drifting crisp snowflakes + crimson moonlit dust
			for i in 26:
				var fl := Polygon2D.new()
				var r := randf_range(2.2, 4.8)
				var pts := PackedVector2Array()
				for k in 6:
					var a := float(k) / 6.0 * TAU
					pts.append(Vector2(cos(a), sin(a)) * r)
				fl.polygon = pts
				fl.color = Color(0.96, 0.96, 1.0, randf_range(0.45, 0.80)) if i % 4 != 0 else Color(1.0, 0.32, 0.36, randf_range(0.35, 0.62))
				fl.position = Vector2(randf_range(-720, 720), randf_range(-40, ground_y - 10))
				fl.z_index = 24
				parent.add_child(fl)
				var dur := randf_range(3.8, 6.8)
				var bx := fl.position.x
				var tw := fl.create_tween().set_loops()
				tw.tween_property(fl, "position", Vector2(bx + randf_range(-90, 90), ground_y + 20.0), dur)
				tw.parallel().tween_property(fl, "modulate:a", 0.0, dur * 0.25).set_delay(dur * 0.75)
				tw.tween_property(fl, "position", Vector2(bx, -30.0), 0.01)
				tw.parallel().tween_property(fl, "modulate:a", 1.0, 0.4)
		"sky_temple":
			# Rising golden divine motes & drifting cloud wisps
			for i in 18:
				var mote := Polygon2D.new()
				var r := randf_range(2.6, 5.2)
				var pts := PackedVector2Array()
				for k in 6:
					var a := float(k) / 6.0 * TAU
					pts.append(Vector2(cos(a), sin(a)) * r)
				mote.polygon = pts
				mote.material = mat
				mote.color = Color(1.0, 0.90, 0.48, randf_range(0.34, 0.68))
				mote.position = Vector2(randf_range(-680, 680), randf_range(120, ground_y + 20))
				mote.z_index = -2
				parent.add_child(mote)
				var dur := randf_range(3.0, 5.6)
				var bx := mote.position.x
				var by := mote.position.y
				var tw := mote.create_tween().set_loops()
				tw.tween_property(mote, "position", Vector2(bx + randf_range(-34, 34), by - randf_range(90, 190)), dur)
				tw.parallel().tween_property(mote, "modulate:a", 0.0, dur)
				tw.tween_property(mote, "position", Vector2(bx, by), 0.01)
				tw.parallel().tween_property(mote, "modulate:a", 1.0, 0.5)


static func spawn_foreground_parallax(parent: Node, arena_id: String, ground_y: float) -> Node2D:
	# Subtle edge-framing foreground silhouettes (|x| >= 640 so the fighting zone stays 100% clear!).
	var fg := Node2D.new()
	fg.z_index = 28
	parent.add_child(fg)

	var col_dark := Color(0.05, 0.06, 0.08, 0.82)
	var col_acc := Color(0.24, 0.30, 0.28, 0.72)
	match arena_id:
		"torii":
			col_dark = Color(0.14, 0.04, 0.05, 0.84)
			col_acc = Color(0.76, 0.14, 0.14, 0.78)
		"tokyo_neon":
			col_dark = Color(0.04, 0.05, 0.09, 0.88)
			col_acc = Color(0.12, 0.84, 1.0, 0.65)
		"crimson_snow":
			col_dark = Color(0.05, 0.04, 0.08, 0.88)
			col_acc = Color(0.90, 0.16, 0.22, 0.65)
		"sky_temple":
			col_dark = Color(0.18, 0.17, 0.16, 0.78)
			col_acc = Color(0.98, 0.80, 0.32, 0.72)
		"chunin":
			col_dark = Color(0.12, 0.10, 0.07, 0.82)
			col_acc = Color(0.76, 0.62, 0.34, 0.65)

	# Left & right asymmetrical framing shards/pillars
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var base_x: float = side * 735.0
		var pillar := Polygon2D.new()
		pillar.polygon = PackedVector2Array([
			Vector2(base_x - side * 52.0, -40.0),
			Vector2(base_x + side * 80.0, -40.0),
			Vector2(base_x + side * 80.0, 780.0),
			Vector2(base_x - side * 34.0, 780.0),
			Vector2(base_x - side * 72.0, ground_y + 18.0),
			Vector2(base_x - side * 40.0, ground_y - 120.0),
		])
		pillar.color = col_dark
		fg.add_child(pillar)

		# Accent rim strip along the inner silhouette edge facing the fighters
		var rim := Polygon2D.new()
		rim.polygon = PackedVector2Array([
			Vector2(base_x - side * 52.0, -40.0),
			Vector2(base_x - side * 45.0, -40.0),
			Vector2(base_x - side * 33.0, ground_y - 120.0),
			Vector2(base_x - side * 64.0, ground_y + 18.0),
			Vector2(base_x - side * 72.0, ground_y + 18.0),
			Vector2(base_x - side * 40.0, ground_y - 120.0),
		])
		rim.color = col_acc
		fg.add_child(rim)

		# Low corner stone/ledge anchoring the floor depth
		var rock := Polygon2D.new()
		rock.polygon = PackedVector2Array([
			Vector2(side * 560.0, 780.0),
			Vector2(side * 860.0, 780.0),
			Vector2(side * 860.0, ground_y + 62.0),
			Vector2(side * 640.0, ground_y + 38.0),
			Vector2(side * 590.0, ground_y + 92.0),
		])
		rock.color = Color(col_dark.r * 0.8, col_dark.g * 0.8, col_dark.b * 0.8, 0.90)
		fg.add_child(rock)
	return fg


static func spawn_ground_decal(parent: Node, pos: Vector2, accent: Color, scale_mult: float = 1.0) -> void:
	# Persistent battle ground crack + scorch mark under heavy hits / guard-breaks / ults (capped at 10!)
	var alive: Array[Node2D] = []
	for d in _ground_decals:
		if is_instance_valid(d):
			alive.append(d)
	_ground_decals = alive
	if _ground_decals.size() >= 10:
		var old: Node2D = _ground_decals.pop_front()
		if is_instance_valid(old):
			old.queue_free()

	var root := Node2D.new()
	root.global_position = pos + Vector2(0.0, 3.0)
	root.z_index = -1
	root.scale = Vector2(scale_mult, scale_mult)
	parent.add_child(root)
	_ground_decals.append(root)

	# Dark flat scorch ellipse
	var scorch := Polygon2D.new()
	var spts := PackedVector2Array()
	for k in 12:
		var a := float(k) / 12.0 * TAU
		spts.append(Vector2(cos(a) * 58.0, sin(a) * 14.0))
	scorch.polygon = spts
	scorch.color = Color(0.04, 0.03, 0.04, 0.56)
	root.add_child(scorch)

	# Subtle glowing fracture lines radiating outward
	for r_i in 6:
		var ang := (float(r_i) / 6.0) * TAU + randf_range(-0.22, 0.22)
		var len_r := randf_range(34.0, 68.0)
		var crack := Line2D.new()
		crack.points = PackedVector2Array([
			Vector2(cos(ang) * 6.0, sin(ang) * 2.0),
			Vector2(cos(ang) * len_r * 0.52 + randf_range(-8.0, 8.0), sin(ang) * len_r * 0.14 + randf_range(-4.0, 4.0)),
			Vector2(cos(ang) * len_r, sin(ang) * len_r * 0.22),
		])
		crack.width = 2.4
		crack.default_color = Color(0.03, 0.03, 0.04, 0.85)
		root.add_child(crack)
		var glow := Line2D.new()
		glow.points = crack.points
		glow.width = 1.2
		glow.default_color = Color(accent.r, accent.g, accent.b, 0.52)
		root.add_child(glow)

	var tw := root.create_tween()
	tw.tween_interval(4.2)
	tw.tween_property(root, "modulate:a", 0.0, 1.3)
	tw.chain().tween_callback(root.queue_free)


static func spawn_substitution_log(parent: Node, pos: Vector2, facing: float) -> void:
	# Iconic Kawarimi wooden decoy log popping up in a smoke cloud
	spawn_smoke_poof(parent, pos + Vector2(0, -56), 1.05)
	var log_root := Node2D.new()
	log_root.global_position = pos + Vector2(0, -48)
	log_root.z_index = 24
	parent.add_child(log_root)

	var bark := Polygon2D.new()
	bark.polygon = PackedVector2Array([Vector2(-15, -36), Vector2(15, -36), Vector2(17, 36), Vector2(-17, 36)])
	bark.color = Color(0.46, 0.28, 0.14)
	log_root.add_child(bark)

	var outline := Line2D.new()
	outline.closed = true
	outline.width = 3.0
	outline.default_color = Color(0.16, 0.08, 0.04)
	outline.points = bark.polygon
	log_root.add_child(outline)

	var top_ring := Polygon2D.new()
	var pts := PackedVector2Array()
	for k in 10:
		var a := float(k) / 10.0 * TAU
		pts.append(Vector2(cos(a) * 15.0, -36.0 + sin(a) * 6.0))
	top_ring.polygon = pts
	top_ring.color = Color(0.82, 0.68, 0.44)
	log_root.add_child(top_ring)

	var leaf := Polygon2D.new()
	leaf.polygon = PackedVector2Array([Vector2(14, -18), Vector2(30, -26), Vector2(22, -10)])
	leaf.color = Color(0.36, 0.72, 0.24)
	log_root.add_child(leaf)

	var tw := log_root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(log_root, "global_position", pos + Vector2(-facing * 26.0, -108.0), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(log_root, "rotation", -facing * 1.4, 0.56)
	tw.tween_property(log_root, "modulate:a", 0.0, 0.28).set_delay(0.32)
	tw.chain().tween_callback(log_root.queue_free)


static func spawn_awakening_burst(parent: Node, pos: Vector2, aura_col: Color) -> void:
	spawn_impact_flare(parent, pos + Vector2(0, -86), aura_col, 155.0)
	spawn_ring_burst(parent, pos + Vector2(0, -18), aura_col, 170.0, 0.42)
	spawn_ring_burst(parent, pos + Vector2(0, -68), Color(1, 1, 1, 0.92), 130.0, 0.34)
	var mat := _make_add_mat()
	var pillar := Polygon2D.new()
	pillar.polygon = PackedVector2Array([Vector2(-54, 10), Vector2(-38, -560), Vector2(38, -560), Vector2(54, 10)])
	pillar.color = Color(aura_col.r, aura_col.g, aura_col.b, 0.52)
	pillar.material = mat
	pillar.global_position = pos
	pillar.z_index = 27
	parent.add_child(pillar)

	var core := Polygon2D.new()
	core.polygon = PackedVector2Array([Vector2(-24, 10), Vector2(-14, -560), Vector2(14, -560), Vector2(24, 10)])
	core.color = Color(1, 1, 1, 0.72)
	core.material = mat
	core.global_position = pos
	core.z_index = 28
	parent.add_child(core)

	var tw := pillar.create_tween()
	tw.set_parallel(true)
	tw.tween_property(pillar, "scale:x", 1.9, 0.44).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(pillar, "modulate:a", 0.0, 0.46)
	tw.chain().tween_callback(pillar.queue_free)

	var tw2 := core.create_tween()
	tw2.set_parallel(true)
	tw2.tween_property(core, "scale:x", 0.25, 0.38)
	tw2.tween_property(core, "modulate:a", 0.0, 0.4)
	tw2.chain().tween_callback(core.queue_free)


static func spawn_telegraph_flash(parent: Node, pos: Vector2, col: Color = Color(1.0, 0.28, 0.22)) -> void:
	# Crisp 4-point danger glint above fighter before heavy/guard-break attacks!
	var root := Node2D.new()
	root.global_position = pos
	root.z_index = 40
	parent.add_child(root)
	var mat := _make_add_mat()
	for ang_deg in [0.0, 90.0]:
		var sp := Polygon2D.new()
		sp.polygon = PackedVector2Array([Vector2(-32, 0), Vector2(0, -5), Vector2(32, 0), Vector2(0, 5)])
		sp.rotation_degrees = ang_deg
		sp.color = col if ang_deg == 90.0 else Color(1, 1, 1, 0.96)
		sp.material = mat
		root.add_child(sp)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector2(1.45, 1.45), 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "modulate:a", 0.0, 0.20)
	tw.chain().tween_callback(root.queue_free)
