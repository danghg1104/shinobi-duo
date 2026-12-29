extends Node
class_name SignatureSkills
## Bespoke v4.0 anime moveset engine for ALL 24 fighters (96 distinct skills: 72 Z/X/C + 24 R).
## Enforces 3-phase cinematic pacing:
##   1. Startup / Windup (0.18–0.46s anticipation pose + telegraph glint + SFX cue)
##   2. Active / Climax (readable 6–12 fps VFX, 420–620 px/s projectiles, unique behaviors)
##   3. Recovery / Hold (lingering pose, ground decal, aftermath embers)
## Uses pure AnimatedSprite2D AI-animated VFX sheets for combat effects.


static func _make_add_mat() -> CanvasItemMaterial:
	return ShinobiVFX._make_add_mat()


static func _pick_vfx(dedicated: String, fallback: String) -> String:
	return dedicated if ResourceLoader.exists(dedicated + "_01.png") else fallback


static func _safe_parent(f: ShinobiFighter) -> Node:
	if not is_instance_valid(f):
		return null
	return f.get_parent()


static func _safe_delayed(f: ShinobiFighter, delay: float, cb: Callable) -> void:
	if not is_instance_valid(f) or f.get_tree() == null:
		return
	var f_ref: WeakRef = weakref(f)
	var seq: int = f._delayed_hit_seq
	f.get_tree().create_timer(delay, false, false, true).timeout.connect(func() -> void:
		var actor: ShinobiFighter = f_ref.get_ref() as ShinobiFighter
		if actor != null and is_instance_valid(actor) and not actor.is_ko and not actor.cutin_frozen and actor._delayed_hit_seq == seq:
			cb.call(actor)
	)


static func _hit_box_check(f: ShinobiFighter, center: Vector2, half_ext: Vector2, dmg: float, kb: Vector2, col: Color, breaks_guard: bool = false) -> bool:
	if not is_instance_valid(f) or not is_instance_valid(f.opponent):
		return false
	var opp: ShinobiFighter = f.opponent
	if opp.is_ko or opp.cutin_frozen:
		return false
	var oc: Vector2 = opp.global_position + Vector2(0.0, -68.0)
	if absf(oc.x - center.x) <= half_ext.x + 36.0 and absf(oc.y - center.y) <= half_ext.y + 62.0:
		opp.receive_hit(dmg, kb, col, f, breaks_guard)
		f.emit_signal("request_shake", 7.5 if breaks_guard else 4.5, 0.16)
		return true
	return false


static func _clear_enemy_projectiles(f: ShinobiFighter, center: Vector2, radius: float) -> int:
	var cleared: int = 0
	if not is_instance_valid(f) or f.get_tree() == null:
		return 0
	for node in f.get_tree().get_nodes_in_group("projectiles"):
		if not is_instance_valid(node) or node.owner_fighter == f:
			continue
		if node.global_position.distance_to(center) <= radius:
			ShinobiVFX.spawn_hit_sparks(f.get_parent(), node.global_position, Color(1.0, 0.92, 0.42), 8)
			node.queue_free()
			cleared += 1
	return cleared


static func _freeze_time_globally(f: ShinobiFighter, dur: float) -> void:
	if not is_instance_valid(f) or f.get_tree() == null:
		return
	if is_instance_valid(f.opponent) and not f.opponent.is_ko:
		f.opponent._time_stop_timer = maxf(f.opponent._time_stop_timer, dur)
	for node in f.get_tree().get_nodes_in_group("projectiles"):
		if is_instance_valid(node) and node.owner_fighter != f:
			node.frozen = true
			var nref: WeakRef = weakref(node)
			f.get_tree().create_timer(dur, false, false, true).timeout.connect(func() -> void:
				var pr: Node = nref.get_ref() as Node
				if pr != null and is_instance_valid(pr):
					pr.frozen = false
			)


static func _spawn_screen_tint(parent: Node, tint_col: Color, fade_in: float, hold: float, fade_out: float) -> void:
	var rect := ColorRect.new()
	rect.color = Color(tint_col.r, tint_col.g, tint_col.b, 0.0)
	rect.position = Vector2(-1200.0, -320.0)
	rect.size = Vector2(2400.0, 1400.0)
	rect.z_index = -5
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	var tw: Tween = rect.create_tween()
	tw.tween_property(rect, "color:a", tint_col.a, fade_in)
	tw.tween_interval(hold)
	tw.tween_property(rect, "color:a", 0.0, fade_out)
	tw.tween_callback(rect.queue_free)


static func _charge_windup(f: ShinobiFighter, pose_file: String, windup_sec: float, total_lock: float, col: Color, sfx: String, zoom_bonus: float = 0.0, callout: String = "", extra_y: float = 0.0) -> void:
	var p: Node = _safe_parent(f)
	if p == null:
		return
	f.set_skill_pose(pose_file, windup_sec + 0.14, 1.0, extra_y)
	f._action_lock = maxf(f._action_lock, total_lock)
	if sfx != "":
		AudioManager.play_sfx(sfx, 0.04, 1.02)
	ShinobiVFX.spawn_telegraph_flash(p, f.global_position + Vector2(f.facing * 20.0, -108.0 + extra_y), col)
	if zoom_bonus > 0.0:
		f.emit_signal("request_camera_zoom", zoom_bonus, windup_sec + 0.45)
	if callout != "":
		ShinobiVFX.spawn_damage_number(p, f.global_position + Vector2(0.0, -148.0), callout, col.lightened(0.24), true)


static func _ground_warning(parent: Node, x: float, gy: float, col: Color, dur: float, half_w: float) -> void:
	var ring := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 24:
		var a: float = (float(i) / 24.0) * TAU
		pts.append(Vector2(cos(a) * half_w, sin(a) * 16.0))
	ring.polygon = pts
	ring.color = Color(col.r, col.g, col.b, 0.42)
	ring.material = _make_add_mat()
	ring.global_position = Vector2(clampf(x, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X), gy - 6.0)
	ring.z_index = 12
	ring.scale = Vector2(0.35, 0.35)
	parent.add_child(ring)
	var tw: Tween = ring.create_tween()
	tw.tween_property(ring, "scale", Vector2(1.05, 1.05), maxf(0.16, dur * 0.85)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, maxf(0.08, dur * 0.25))
	tw.tween_callback(ring.queue_free)


static func _spawn_sprite_runner(parent: Node, fid: String, frame_file: String, start_pos: Vector2, target_x: float, cdir: float, tint: Color, delay: float, travel_dur: float, arrive_fx: String = "") -> void:
	var cpth: String = "res://assets/sprites/%s_frames/%s" % [fid, frame_file]
	if not ResourceLoader.exists(cpth):
		return
	var ctex: Texture2D = load(cpth) as Texture2D
	if ctex == null:
		return
	var cl := Sprite2D.new()
	cl.texture = ctex
	var sc: float = 180.0 / maxf(1.0, float(ctex.get_height()))
	cl.scale = Vector2(sc, sc)
	cl.flip_h = cdir < 0.0
	cl.modulate = tint
	cl.global_position = start_pos + Vector2(0.0, -90.0)
	cl.z_index = 22
	parent.add_child(cl)
	var tw: Tween = cl.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_property(cl, "global_position:x", target_x, travel_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.08)
	tw.tween_callback(func() -> void:
		if is_instance_valid(cl):
			if arrive_fx != "":
				ShinobiVFX._spawn_vfx_anim(parent, arrive_fx, cl.global_position, 12.0, true, Vector2(0.85, 0.85), false, 34)
			cl.queue_free()
	)


static func spawn_impact_frame(parent: Node, accent: Color = Color.WHITE) -> void:
	var cl := CanvasLayer.new()
	cl.layer = 19
	parent.add_child(cl)

	var bg := ColorRect.new()
	bg.color = Color(0.98, 0.96, 0.92, 0.90)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(bg)

	var shard_root := Node2D.new()
	shard_root.position = Vector2(640.0, 360.0)
	cl.add_child(shard_root)
	var shards: Array[Polygon2D] = []
	for i in 14:
		var ang: float = (float(i) / 14.0) * TAU + randf_range(-0.14, 0.14)
		var r_in: float = randf_range(150.0, 290.0)
		var r_out: float = 920.0
		var half_w: float = randf_range(0.035, 0.095)
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([
			Vector2(cos(ang) * r_in, sin(ang) * r_in),
			Vector2(cos(ang - half_w) * r_out, sin(ang - half_w) * r_out),
			Vector2(cos(ang + half_w) * r_out, sin(ang + half_w) * r_out),
		])
		poly.color = Color(0.03, 0.03, 0.05, 0.95)
		shard_root.add_child(poly)
		shards.append(poly)

	var tw: Tween = cl.create_tween()
	tw.tween_interval(0.045)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(bg):
			return
		bg.color = Color(0.03, 0.03, 0.05, 0.88)
		var inv_col: Color = accent.lightened(0.45) if accent != Color.WHITE else Color(0.96, 0.94, 0.90)
		for si in shards.size():
			if is_instance_valid(shards[si]):
				shards[si].color = inv_col if (si % 3 == 0) else Color(0.98, 0.96, 0.92, 0.95)
		shard_root.rotation_degrees = 14.0
	)
	tw.tween_interval(0.055)
	tw.tween_callback(cl.queue_free)


static func _spawn_tinted_anim(
	parent: Node,
	prefix: String,
	pos: Vector2,
	fps: float,
	scale_xy: Vector2,
	tint: Color,
	rot_deg: float = 0.0,
	loop_anim: bool = false,
	z: int = 36,
	travel_x: float = 0.0,
	dur: float = -1.0
) -> AnimatedSprite2D:
	var spr: AnimatedSprite2D = ShinobiVFX._spawn_vfx_anim(parent, prefix, pos, fps, true, scale_xy, loop_anim, z, travel_x, dur)
	if spr != null:
		spr.modulate = tint
		if absf(rot_deg) > 0.1:
			spr.rotation_degrees = rot_deg
	return spr


# ==============================================================================
# READABLE, WEIGHTY AI-ANIMATED SKILL HELPERS (6–12 FPS, CLEAR TELEGRAPH)
# ==============================================================================

static func spawn_ai_beam(f: ShinobiFighter, ai_vfx_prefix: String, length_px: float, half_w: float, col: Color, hold_sec: float, ticks: int, dmg_per_tick: float, charge_sec: float, breaks_guard: bool, scale_xy: Vector2 = Vector2(2.1, 1.45), tint: Color = Color.WHITE) -> void:
	var parent: Node = _safe_parent(f)
	if parent == null:
		return
	var dir_f: float = f.facing
	_safe_delayed(f, charge_sec, func(actor: ShinobiFighter) -> void:
		var p: Node = _safe_parent(actor)
		if p == null:
			return
		AudioManager.play_sfx("ult_boom", 0.04, 1.02)
		var origin: Vector2 = actor.global_position + Vector2(dir_f * 200.0, -84.0)
		var fps: float = clampf(6.0 / maxf(0.45, hold_sec), 5.5, 11.0)
		_spawn_tinted_anim(p, ai_vfx_prefix, origin, fps, Vector2(dir_f * scale_xy.x, scale_xy.y), tint, 0.0, true, 36, dir_f * 130.0, hold_sec)
		actor.emit_signal("request_shake", 10.0, hold_sec)
		var step: float = hold_sec / maxf(1.0, float(ticks))
		for t in ticks:
			_safe_delayed(actor, step * float(t), func(a2: ShinobiFighter) -> void:
				var c: Vector2 = a2.global_position + Vector2(dir_f * length_px * 0.48, -82.0)
				_clear_enemy_projectiles(a2, c, length_px * 0.52)
				_hit_box_check(a2, c, Vector2(length_px * 0.48, half_w + 26.0), dmg_per_tick, Vector2(dir_f * 290.0, -110.0), col, breaks_guard and t == ticks - 1)
			)
	)


static func spawn_ai_slash_streak(f: ShinobiFighter, p_from: Vector2, p_to: Vector2, ai_vfx_prefix: String, tint: Color, snap_delay: float, dmg: float, breaks_guard: bool, scale_xy: Vector2 = Vector2(1.45, 1.15), impact_prefix: String = "") -> void:
	var parent: Node = _safe_parent(f)
	if parent == null:
		return
	var mid: Vector2 = (p_from + p_to) * 0.5
	var dir_f: float = 1.0 if p_to.x >= p_from.x else -1.0
	var ang: float = rad_to_deg((p_to - p_from).angle())
	_spawn_tinted_anim(parent, ai_vfx_prefix, mid, 10.5, Vector2(scale_xy.x, scale_xy.y), tint, ang, false, 36)

	_safe_delayed(f, snap_delay, func(actor: ShinobiFighter) -> void:
		var p: Node = _safe_parent(actor)
		if p == null:
			return
		AudioManager.play_sfx("hit_heavy", 0.05, 1.04)
		actor.emit_signal("request_hitstop", 0.065)
		actor.emit_signal("request_shake", 9.5, 0.22)
		if impact_prefix != "":
			_spawn_tinted_anim(p, impact_prefix, mid, 11.0, Vector2(dir_f * 1.25, 1.25), Color.WHITE, 0.0, false, 37)
		var half_x: float = maxf(84.0, absf(p_to.x - p_from.x) * 0.56)
		var half_y: float = maxf(58.0, absf(p_to.y - p_from.y) * 0.56)
		_hit_box_check(actor, mid, Vector2(half_x, half_y), dmg, Vector2(dir_f * 360.0, -240.0), tint, breaks_guard)
	)


static func spawn_ground_burn_zone(f: ShinobiFighter, center_x: float, half_w: float, dur: float, tick_dmg: float, ai_vfx_prefix: String, col: Color) -> void:
	var parent: Node = _safe_parent(f)
	if parent == null:
		return
	var gy: float = f.ground_y
	ShinobiVFX._spawn_vfx_anim(parent, ai_vfx_prefix, Vector2(center_x, gy - 68.0), 8.5, true, Vector2(1.28, 1.28), true, 30, 0.0, dur)
	var ticks: int = maxi(1, int(floor(dur / 0.65)))
	for t in ticks:
		_safe_delayed(f, 0.38 + float(t) * 0.65, func(actor: ShinobiFighter) -> void:
			if is_instance_valid(actor.opponent) and not actor.opponent.is_ko:
				if absf(actor.opponent.global_position.x - center_x) <= half_w and actor.opponent.global_position.y >= gy - 115.0:
					actor.opponent.receive_hit(tick_dmg, Vector2(0.0, -60.0), col, actor, false)
		)


static func spawn_pull_vortex(f: ShinobiFighter, center: Vector2, pull_radius: float, dur: float, ticks: int, dmg_per_tick: float, ai_vfx_prefix: String, col: Color, lift_vy: float = 0.0, travel_x: float = 0.0) -> void:
	var parent: Node = _safe_parent(f)
	if parent == null:
		return
	ShinobiVFX._spawn_vfx_anim(parent, ai_vfx_prefix, center, 8.5, true, Vector2(f.facing * 1.38, 1.38), true, 35, travel_x, dur)
	var step: float = dur / maxf(1.0, float(ticks))
	for t in ticks:
		_safe_delayed(f, 0.10 + step * float(t), func(actor: ShinobiFighter) -> void:
			if not is_instance_valid(actor.opponent) or actor.opponent.is_ko or actor.opponent.cutin_frozen:
				return
			var frac: float = float(t) / maxf(1.0, float(ticks))
			var cur_c: Vector2 = center + Vector2(travel_x * frac, 0.0)
			var dx: float = actor.opponent.global_position.x - cur_c.x
			if absf(dx) <= pull_radius:
				var pull_dir: float = -signf(dx) if absf(dx) > 12.0 else 0.0
				var kb := Vector2(pull_dir * 200.0, lift_vy if lift_vy < -10.0 else -80.0)
				actor.opponent.receive_hit(dmg_per_tick, kb, col, actor, t == ticks - 1 and absf(lift_vy) > 10.0)
				actor.opponent.global_position.x = clampf(lerpf(actor.opponent.global_position.x, cur_c.x, 0.30), -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
		)


static func spawn_sky_drop(f: ShinobiFighter, target_x: float, start_offset: Vector2, ai_vfx_prefix: String, scale_mult: float, drop_time: float, dmg: float, col: Color, radius: float, warn_first: bool = true) -> void:
	var parent: Node = _safe_parent(f)
	if parent == null:
		return
	var clamped_x: float = clampf(target_x, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
	var land_pos := Vector2(clamped_x, f.ground_y - 68.0)
	var start_pos: Vector2 = land_pos + start_offset
	if warn_first:
		_ground_warning(parent, clamped_x, f.ground_y, col, drop_time, radius * 0.72)

	var cached_s: Dictionary = ShinobiVFX.get_cached_frames(ai_vfx_prefix, 8.0, true, 1, 3)
	var sf_s: SpriteFrames = cached_s["sf"] as SpriteFrames
	if sf_s != null:
		var s_norm: float = float(cached_s["norm"])
		var spr := AnimatedSprite2D.new()
		spr.sprite_frames = sf_s
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		spr.material = ShinobiVFX._make_vivid_mat()
		spr.global_position = start_pos
		spr.scale = Vector2(scale_mult * s_norm, scale_mult * s_norm)
		spr.z_index = 36
		parent.add_child(spr)
		spr.play("fx")
		var tw: Tween = spr.create_tween()
		tw.tween_property(spr, "global_position", land_pos, drop_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(spr.queue_free)

	_safe_delayed(f, drop_time, func(actor: ShinobiFighter) -> void:
		var p: Node = _safe_parent(actor)
		if p == null:
			return
		AudioManager.play_sfx("ult_boom", 0.05, 1.05)
		actor.emit_signal("request_shake", 15.0, 0.36)
		actor.emit_signal("request_hitstop", 0.075)
		ShinobiVFX.spawn_ground_decal(p, Vector2(clamped_x, actor.ground_y), col, 1.35)
		var cached_b: Dictionary = ShinobiVFX.get_cached_frames(ai_vfx_prefix, 7.0, false, 4, 6)
		var sf_imp: SpriteFrames = cached_b["sf"] as SpriteFrames
		if sf_imp != null:
			var b_norm: float = float(cached_b["norm"])
			var imp_spr := AnimatedSprite2D.new()
			imp_spr.sprite_frames = sf_imp
			imp_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			imp_spr.material = ShinobiVFX._make_vivid_mat()
			imp_spr.global_position = land_pos + Vector2(0.0, -18.0)
			imp_spr.scale = Vector2(scale_mult * 1.52 * b_norm, scale_mult * 1.52 * b_norm)
			imp_spr.z_index = 37
			p.add_child(imp_spr)
			imp_spr.play("fx")
			imp_spr.animation_finished.connect(imp_spr.queue_free)
		_hit_box_check(actor, land_pos, Vector2(radius * 0.80, 134.0), dmg, Vector2(actor.facing * 360.0, -390.0), col, true)
	)


# ==============================================================================
# MASTER DISPATCH — ALL 24 UNIQUE FIGHTER KITS (72 Z/X/C SKILLS)
# ==============================================================================

static func execute_skill(f: ShinobiFighter, sk_type: String, dmg: float, col: Color) -> bool:
	var p: Node = _safe_parent(f)
	if p == null:
		return false
	var dir_f: float = f.facing
	var pos: Vector2 = f.global_position
	var opp_x: float = f.opponent.global_position.x if is_instance_valid(f.opponent) else pos.x + dir_f * 240.0

	match sk_type:
		# ── 01. ARASHI (Naruto): Triple Staggered Clone Ambush / Charging Drill / Nine-Tails Aura ──
		"arashi_clones":
			_charge_windup(f, "atk_23.png", 0.22, 0.72, col, "smoke")
			_safe_delayed(f, 0.20, func(a: ShinobiFighter) -> void:
				var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				var spots: Array[Dictionary] = [
					{"x": clampf(ox - dir_f * 175.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X), "d": dir_f, "f": "atk_04.png", "t": 0.00},
					{"x": clampf(ox + dir_f * 175.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X), "d": -dir_f, "f": "atk_08.png", "t": 0.16},
					{"x": clampf(ox - dir_f * 120.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X), "d": dir_f, "f": "atk_25.png", "t": 0.34},
				]
				for sp in spots:
					var sx: float = float(sp["x"])
					var sd: float = float(sp["d"])
					var st: float = float(sp["t"])
					_safe_delayed(a, st, func(a2: ShinobiFighter) -> void:
						AudioManager.play_sfx("smoke", 0.06, 1.05)
						var cpos := Vector2(sx, a2.ground_y)
						ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/arashi/smoke", cpos + Vector2(0.0, -64.0), 11.0, false, Vector2(0.92, 0.92), false, 33)
						_spawn_sprite_runner(p, "arashi", str(sp["f"]), cpos, ox - sd * 24.0, sd, Color.WHITE, 0.08, 0.26, "res://assets/vfx/arashi/smoke")
						_safe_delayed(a2, 0.30, func(a3: ShinobiFighter) -> void:
							_hit_box_check(a3, Vector2(ox, a3.ground_y - 68.0), Vector2(108.0, 82.0), dmg * 0.42, Vector2(sd * 190.0, -120.0), col, st > 0.3)
						)
					)
			)
			return true

		"arashi_rasengan":
			_charge_windup(f, "atk_23.png", 0.28, 0.88, col, "wind_orb")
			ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/arashi/rasengan", pos + Vector2(dir_f * 36.0, -82.0), 12.0, true, Vector2(0.68, 0.68), false, 36)
			_safe_delayed(f, 0.26, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_25.png", 0.62)
				a.velocity.x = dir_f * 490.0
				ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/arashi/rasengan", a.global_position + Vector2(dir_f * 64.0, -78.0), 12.0, true, Vector2(1.06, 1.06), true, 36, dir_f * 260.0, 0.56)
				for t in 3:
					_safe_delayed(a, 0.10 + float(t) * 0.16, func(a2: ShinobiFighter) -> void:
						_hit_box_check(a2, a2.global_position + Vector2(dir_f * 84.0, -74.0), Vector2(92.0, 78.0), dmg * (0.48 if t == 2 else 0.30), Vector2(dir_f * (380.0 if t == 2 else 170.0), -240.0 if t == 2 else -50.0), col, t == 2)
					)
			)
			return true

		"arashi_kyuubi":
			_charge_windup(f, "atk_26.png", 0.34, 0.90, Color(1.0, 0.42, 0.14), "awaken", 0.09, "CỬU VĨ!")
			_spawn_screen_tint(p, Color(0.24, 0.05, 0.02, 0.46), 0.14, 0.64, 0.34)
			_safe_delayed(f, 0.32, func(a: ShinobiFighter) -> void:
				spawn_impact_frame(p, Color(1.0, 0.42, 0.14))
				_clear_enemy_projectiles(a, a.global_position + Vector2(0.0, -68.0), 275.0)
				ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/arashi/kyuubi", a.global_position + Vector2(0.0, -86.0), 8.5, true, Vector2(1.22, 1.22), false, 35)
				_hit_box_check(a, a.global_position + Vector2(0.0, -68.0), Vector2(215.0, 126.0), dmg, Vector2(dir_f * 410.0, -250.0), Color(1.0, 0.42, 0.14), true)
				spawn_ground_burn_zone(a, a.global_position.x, 155.0, 2.2, 2.0, "res://assets/vfx/dash/fire", Color(1.0, 0.42, 0.14))
			)
			return true

		# ── 02. KURO (Sasuke): Bilateral Floor Arcs / Delayed Amaterasu / Rinnegan Swap ──
		"kuro_chidori_stream":
			_charge_windup(f, "atk_23.png", 0.24, 0.80, col, "lightning")
			_spawn_screen_tint(p, Color(0.04, 0.08, 0.22, 0.38), 0.10, 0.56, 0.28)
			_safe_delayed(f, 0.24, func(a: ShinobiFighter) -> void:
				ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/kuro/chidori", a.global_position + Vector2(0.0, -56.0), 9.0, true, Vector2(1.38, 1.0), false, 35)
				for w in 3:
					_safe_delayed(a, float(w) * 0.18, func(a2: ShinobiFighter) -> void:
						var off: float = 88.0 + float(w) * 78.0
						ShinobiVFX.spawn_dash_burst(p, "lightning", a2.global_position + Vector2(off, -46.0), 1.0, 0.92)
						ShinobiVFX.spawn_dash_burst(p, "lightning", a2.global_position + Vector2(-off, -46.0), -1.0, 0.92)
						_hit_box_check(a2, a2.global_position + Vector2(0.0, -52.0), Vector2(off + 58.0, 92.0), dmg * 0.38, Vector2(signf(opp_x - a2.global_position.x) * 210.0, -180.0), col, w == 2)
					)
			)
			return true

		"kuro_amaterasu":
			_charge_windup(f, "atk_04.png", 0.32, 0.84, Color(0.92, 0.16, 0.36), "fire", 0.08, "THIÊN CHIẾU!")
			ShinobiVFX.spawn_crimson_eye_flash(p, pos)
			_ground_warning(p, opp_x, f.ground_y, Color(0.92, 0.14, 0.36), 0.38, 108.0)
			_spawn_screen_tint(p, Color(0.14, 0.02, 0.06, 0.56), 0.14, 1.15, 0.45)
			_safe_delayed(f, 0.34, func(a: ShinobiFighter) -> void:
				var tx: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				spawn_impact_frame(p, Color(0.92, 0.14, 0.28))
				spawn_ground_burn_zone(a, tx, 106.0, 3.6, dmg * 0.28, "res://assets/vfx/kuro/amaterasu", Color(0.88, 0.14, 0.38))
				_hit_box_check(a, Vector2(tx, a.ground_y - 72.0), Vector2(106.0, 96.0), dmg * 0.48, Vector2(0.0, -140.0), Color(0.88, 0.14, 0.38), false)
			)
			return true

		"kuro_rinne_swap":
			_charge_windup(f, "atk_25.png", 0.26, 0.72, Color(0.76, 0.34, 1.0), "void_hum", 0.07, "THIÊN THỦ LỰC!")
			_safe_delayed(f, 0.24, func(a: ShinobiFighter) -> void:
				if is_instance_valid(a.opponent) and not a.opponent.is_ko:
					var p1_old: Vector2 = a.global_position
					var p2_old: Vector2 = a.opponent.global_position
					spawn_impact_frame(p, Color(0.76, 0.34, 1.0))
					ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/kuro/blink", p1_old + Vector2(0.0, -80.0), 10.0, true, Vector2(1.25, 1.25), false, 36)
					ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/kuro/blink", p2_old + Vector2(0.0, -80.0), 10.0, true, Vector2(1.25, 1.25), false, 36)
					a.global_position.x = clampf(p2_old.x, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
					a.opponent.global_position.x = clampf(p1_old.x, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
					a.facing = 1.0 if a.opponent.global_position.x >= a.global_position.x else -1.0
					_safe_delayed(a, 0.20, func(a2: ShinobiFighter) -> void:
						ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/kuro/slash", a2.opponent.global_position + Vector2(0.0, -80.0), 11.0, true, Vector2(a2.facing * 1.15, 1.15), false, 36)
						a2.opponent.receive_hit(dmg, Vector2(a2.facing * 240.0, -190.0), Color(0.76, 0.34, 1.0), a2, true)
					)
			)
			return true

		# ── 03. TAKESHI (Hashirama): Marching Root Pillars / Sweeping Wood Dragon / Gate Shield ──
		"takeshi_root_wave":
			_charge_windup(f, "atk_23.png", 0.24, 0.88, col, "wood")
			for w in 3:
				_safe_delayed(f, 0.22 + float(w) * 0.22, func(a: ShinobiFighter) -> void:
					var wx: float = clampf(pos.x + dir_f * (128.0 + float(w) * 124.0), -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
					AudioManager.play_sfx("wood", 0.06, 0.96 + float(w) * 0.06)
					ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/takeshi/wood_bind", Vector2(wx, a.ground_y - 78.0), 9.0, true, Vector2(1.04 + float(w) * 0.1, 1.12), false, 35)
					if _hit_box_check(a, Vector2(wx, a.ground_y - 72.0), Vector2(82.0, 102.0), dmg * 0.44, Vector2(0.0, -110.0), col, false):
						a.opponent._bind_timer = 0.95
						a.energy = minf(a.max_energy, a.energy + 10.0)
				)
			return true

		"takeshi_wood_dragon":
			_charge_windup(f, "atk_21.png", 0.30, 0.88, col, "wood")
			_safe_delayed(f, 0.28, func(a: ShinobiFighter) -> void:
				var proj := ShinobiProjectile.new()
				proj.setup(a, a.global_position + Vector2(dir_f * 72.0, -82.0), Vector2(dir_f * 450.0, 0.0), dmg, Vector2(-dir_f * 130.0, -160.0), col, 44.0, 0.0, false)
				proj.set_vfx("res://assets/vfx/takeshi/wood_dragon", 1.18, 10.0, true)
				proj.set_behavior("wave_sine", 0.0, 26.0, 8.5, 0.0, 1, 0.65, 140.0)
				p.add_child(proj)
				a.hp = minf(a.max_hp, a.hp + 5.0)
				a.energy = minf(a.max_energy, a.energy + 12.0)
				a._emit_stats()
			)
			return true

		"takeshi_rashomon":
			_charge_windup(f, "atk_24.png", 0.34, 0.92, col, "guard_break", 0.08, "LA SINH MÔN!")
			_safe_delayed(f, 0.30, func(a: ShinobiFighter) -> void:
				var gx: float = clampf(a.global_position.x + dir_f * 116.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
				var gpos := Vector2(gx, a.ground_y)
				ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/takeshi/rashomon", gpos + Vector2(0.0, -110.0), 7.0, true, Vector2(1.22, 1.25), false, 30, 0.0, 2.2)
				ShinobiVFX.spawn_ground_decal(p, gpos, col, 1.35)
				for t in 6:
					_safe_delayed(a, float(t) * 0.32, func(a2: ShinobiFighter) -> void:
						_clear_enemy_projectiles(a2, gpos + Vector2(0.0, -100.0), 190.0)
						if t == 0:
							_hit_box_check(a2, gpos + Vector2(0.0, -100.0), Vector2(118.0, 126.0), dmg, Vector2(dir_f * 360.0, -240.0), col, true)
					)
			)
			return true

		# ── 04. ENMA (Madara): Slow Marching Fire Wall / Gunbai Counter / Giant Meteor ──
		"enma_fire_wall":
			_charge_windup(f, "atk_23.png", 0.28, 0.80, Color(1.0, 0.42, 0.14), "fire")
			_spawn_screen_tint(p, Color(0.24, 0.06, 0.02, 0.40), 0.12, 0.72, 0.35)
			_safe_delayed(f, 0.26, func(a: ShinobiFighter) -> void:
				var proj := ShinobiProjectile.new()
				proj.setup(a, a.global_position + Vector2(dir_f * 78.0, -90.0), Vector2(dir_f * 340.0, 0.0), dmg * 0.45, Vector2(dir_f * 240.0, -110.0), Color(1.0, 0.42, 0.12), 56.0, 0.0, true)
				proj.set_vfx("res://assets/vfx/enma/fireball", 1.48, 9.5, true)
				proj.set_behavior("pierce_slow", 0.0, 0.0, 0.0, 0.0, 4)
				p.add_child(proj)
			)
			return true

		"enma_gunbai_counter":
			f._counter_style = "enma"
			f._counter_timer = 1.05
			_charge_windup(f, "atk_20.png", 0.90, 0.82, Color(0.78, 0.34, 1.0), "block", 0.0, "VŨ ĐIỆP!")
			ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/dash/void", pos + Vector2(dir_f * 24.0, -82.0), 8.0, true, Vector2(dir_f * 0.85, 0.85), true, 34, 0.0, 0.95)
			return true

		"enma_meteor":
			_charge_windup(f, "atk_21.png", 0.38, 1.05, Color(1.0, 0.44, 0.12), "cutin", 0.12, "THIÊN NGẠI!")
			_spawn_screen_tint(p, Color(0.20, 0.05, 0.02, 0.58), 0.18, 0.96, 0.40)
			_safe_delayed(f, 0.32, func(a: ShinobiFighter) -> void:
				var tx: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				spawn_sky_drop(a, tx, Vector2(-dir_f * 240.0, -500.0), "res://assets/vfx/enma/meteor", 1.56, 0.78, dmg, Color(1.0, 0.44, 0.12), 196.0, true)
			)
			return true

		# ── 05. REI (Gojo): Sustained Blue Gravity / Red Cannon / Infinity Field ──
		"rei_blue_pull":
			_charge_windup(f, "atk_14.png", 0.24, 0.76, Color(0.22, 0.80, 1.0), "void_hum")
			_safe_delayed(f, 0.22, func(a: ShinobiFighter) -> void:
				var bx: float = clampf(a.global_position.x + dir_f * 250.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
				spawn_pull_vortex(a, Vector2(bx, a.ground_y - 96.0), 275.0, 1.08, 4, dmg * 0.30, "res://assets/vfx/rei/blue", Color(0.22, 0.80, 1.0), 0.0, 0.0)
			)
			return true

		"rei_red_repulse":
			_charge_windup(f, "atk_03.png", 0.30, 0.82, Color(1.0, 0.24, 0.30), "ki_charge", 0.07, "HÁCH!")
			_safe_delayed(f, 0.28, func(a: ShinobiFighter) -> void:
				AudioManager.play_sfx("ult_boom", 0.05, 1.04)
				spawn_impact_frame(p, Color(1.0, 0.24, 0.30))
				ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/rei/red", a.global_position + Vector2(dir_f * 150.0, -86.0), 9.0, true, Vector2(dir_f * 1.38, 1.38), false, 36)
				_clear_enemy_projectiles(a, a.global_position + Vector2(dir_f * 150.0, -76.0), 240.0)
				_hit_box_check(a, a.global_position + Vector2(dir_f * 150.0, -76.0), Vector2(168.0, 118.0), dmg, Vector2(dir_f * 720.0, -250.0), Color(1.0, 0.24, 0.30), true)
			)
			return true

		"rei_infinity":
			f._infinity_timer = 1.90
			_charge_windup(f, "atk_26.png", 0.42, 0.60, Color(0.46, 0.88, 1.0), "void_hum", 0.06, "VÔ HẠ HẠN!")
			ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/rei/infinity", pos + Vector2(0.0, -84.0), 6.5, true, Vector2(1.24, 1.24), true, 34, 0.0, 1.85)
			for t in 6:
				_safe_delayed(f, float(t) * 0.30, func(a: ShinobiFighter) -> void:
					_clear_enemy_projectiles(a, a.global_position + Vector2(0.0, -80.0), 165.0)
					if t == 0:
						_hit_box_check(a, a.global_position + Vector2(0.0, -80.0), Vector2(148.0, 112.0), dmg, Vector2(signf(opp_x - a.global_position.x) * 320.0, -140.0), Color(0.46, 0.88, 1.0), false)
				)
			return true

		# ── 06. KAZAN (Sukuna): Staggered Dismantle Fan / Midair Cleave Pin / Fuga Fire Arrow ──
		"kazan_dismantle_fan":
			_charge_windup(f, "atk_28.png", 0.22, 0.72, col, "katana_slash")
			for i in 4:
				_safe_delayed(f, 0.20 + float(i) * 0.11, func(a: ShinobiFighter) -> void:
					var vy: float = -120.0 + float(i) * 80.0
					AudioManager.play_sfx("katana_slash", 0.04, 1.08 + float(i) * 0.04)
					var proj := ShinobiProjectile.new()
					proj.setup(a, a.global_position + Vector2(dir_f * 64.0, -82.0 + vy * 0.18), Vector2(dir_f * 560.0, vy * 0.65), dmg * 0.34, Vector2(dir_f * 180.0, -80.0), col, 30.0, 0.0, false)
					proj.set_vfx("res://assets/vfx/kazan/dismantle", 0.82, 12.0, true)
					p.add_child(proj)
				)
			return true

		"kazan_cleave_grab":
			_charge_windup(f, "atk_21.png", 0.24, 0.90, col, "dash")
			_safe_delayed(f, 0.22, func(a: ShinobiFighter) -> void:
				var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				a.global_position.x = clampf(ox - dir_f * 84.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
				if is_instance_valid(a.opponent):
					a.opponent._bind_timer = 0.56
				for s in 4:
					_safe_delayed(a, float(s) * 0.15, func(a2: ShinobiFighter) -> void:
						AudioManager.play_sfx("katana_slash", 0.05, 0.98 + float(s) * 0.06)
						_spawn_tinted_anim(p, "res://assets/vfx/kazan/dismantle", Vector2(ox, a2.ground_y - 78.0 + float(s - 1) * 14.0), 11.0, Vector2(dir_f * (1.12 if s % 2 == 0 else -1.12), 1.08), Color.WHITE, float(s * 30 - 30), false, 36)
						_hit_box_check(a2, Vector2(ox, a2.ground_y - 78.0), Vector2(118.0, 92.0), dmg * 0.30, Vector2(dir_f * (380.0 if s == 3 else 40.0), -220.0 if s == 3 else -30.0), col, s == 3)
					)
			)
			return true

		"kazan_fuga_bow":
			_charge_windup(f, "atk_21.png", 0.42, 1.02, Color(1.0, 0.48, 0.14), "fire", 0.09, "KHAI: TÁO!")
			_spawn_screen_tint(p, Color(0.24, 0.05, 0.02, 0.48), 0.14, 0.62, 0.32)
			ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/kazan/bow", pos + Vector2(dir_f * 36.0, -90.0), 8.5, true, Vector2(dir_f * 1.15, 1.15), false, 36)
			_safe_delayed(f, 0.40, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_28.png", 0.42)
				AudioManager.play_sfx("ult_boom", 0.05, 1.04)
				var proj := ShinobiProjectile.new()
				proj.setup(a, a.global_position + Vector2(dir_f * 84.0, -86.0), Vector2(dir_f * 590.0, 0.0), dmg, Vector2(dir_f * 360.0, -240.0), Color(1.0, 0.48, 0.14), 42.0, 0.0, true)
				proj.set_vfx("res://assets/vfx/kazan/fuga", 1.02, 11.0, true)
				p.add_child(proj)
			)
			return true

		# ── 07. HINOKO (Tanjiro): Somersault Wheel / Undulating Dragon / Rising Solar Dragon ──
		"hinoko_water_wheel":
			_charge_windup(f, "atk_08.png", 0.20, 0.86, Color(0.22, 0.86, 1.0), "water_whoosh")
			_safe_delayed(f, 0.18, func(a: ShinobiFighter) -> void:
				a.velocity = Vector2(dir_f * 390.0, -450.0)
				a.set_skill_pose("atk_19.png", 0.64)
				a.play_skill_spin(0.62, 1.0)
				ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/hinoko/wheel", a.global_position + Vector2(dir_f * 46.0, -86.0), 10.0, true, Vector2(dir_f * 1.24, 1.24), false, 36, dir_f * 240.0, 0.64)
				for t in 3:
					_safe_delayed(a, 0.10 + float(t) * 0.18, func(a2: ShinobiFighter) -> void:
						_hit_box_check(a2, a2.global_position + Vector2(dir_f * 52.0, -78.0), Vector2(98.0, 92.0), dmg * 0.40, Vector2(dir_f * 210.0, -180.0), Color(0.22, 0.86, 1.0), false)
					)
			)
			return true

		"hinoko_water_dragon":
			_charge_windup(f, "atk_08.png", 0.24, 0.82, Color(0.22, 0.86, 1.0), "water_whoosh")
			_safe_delayed(f, 0.22, func(a: ShinobiFighter) -> void:
				var proj := ShinobiProjectile.new()
				proj.setup(a, a.global_position + Vector2(dir_f * 68.0, -86.0), Vector2(dir_f * 470.0, 0.0), dmg, Vector2(dir_f * 280.0, -190.0), Color(0.22, 0.86, 1.0), 42.0, 0.0, false)
				proj.set_vfx("res://assets/vfx/hinoko/wheel", 1.12, 10.0, true)
				proj.set_behavior("wave_sine", 0.0, 44.0, 9.5, 0.0, 2)
				p.add_child(proj)
			)
			return true

		"hinoko_clear_blue":
			_charge_windup(f, "atk_18.png", 0.30, 0.92, Color(1.0, 0.56, 0.16), "fire", 0.08, "BÍCH LA!")
			_safe_delayed(f, 0.28, func(a: ShinobiFighter) -> void:
				a.velocity.y = -340.0
				a.play_skill_spin(0.58, 1.0)
				spawn_impact_frame(p, Color(1.0, 0.56, 0.16))
				ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/hinoko/clearblue", a.global_position + Vector2(dir_f * 54.0, -110.0), 8.5, true, Vector2(dir_f * 1.24, 1.24), false, 36)
				_hit_box_check(a, a.global_position + Vector2(dir_f * 64.0, -112.0), Vector2(148.0, 134.0), dmg, Vector2(dir_f * 180.0, -500.0), Color(1.0, 0.56, 0.16), true)
			)
			return true

		# ── 08. RAIDEN (Zenitsu): Silence Draw -> Pop / Wall-Bounce Zigzag / Pentagram Cage ──
		"raiden_flash":
			_charge_windup(f, "atk_25.png", 0.34, 0.94, Color(1.0, 0.90, 0.22), "thunder_charge", 0.07, "", 8.0)
			ShinobiVFX.spawn_dash_burst(p, "lightning", pos + Vector2(0.0, -72.0), dir_f, 0.85)
			_safe_delayed(f, 0.32, func(a: ShinobiFighter) -> void:
				var from_p: Vector2 = a.global_position + Vector2(0.0, -76.0)
				var dest_x: float = clampf(opp_x + dir_f * 145.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
				a.global_position.x = dest_x
				a.facing = -dir_f
				a.set_skill_pose("atk_26.png", 0.52, 1.0, 4.0)
				spawn_impact_frame(p, Color(1.0, 0.90, 0.22))
				spawn_ai_slash_streak(a, from_p, a.global_position + Vector2(0.0, -76.0), "res://assets/vfx/raiden/flash", Color.WHITE, 0.26, dmg, true, Vector2(1.56, 1.24))
			)
			return true

		"raiden_sixfold":
			_charge_windup(f, "atk_25.png", 0.24, 1.02, Color(1.0, 0.88, 0.20), "thunder_charge", 0.06, "", 8.0)
			f._invuln_timer = 0.92
			for b in 4:
				_safe_delayed(f, 0.22 + float(b) * 0.20, func(a: ShinobiFighter) -> void:
					var from_p: Vector2 = a.global_position + Vector2(0.0, -78.0)
					var side: float = 1.0 if b % 2 == 0 else -1.0
					var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
					a.global_position.x = clampf(ox + side * 148.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
					a.facing = -side
					var to_p: Vector2 = a.global_position + Vector2(0.0, -78.0 - float((b % 2) * 34))
					spawn_ai_slash_streak(a, from_p, to_p, "res://assets/vfx/raiden/sixfold_slash", Color.WHITE, 0.14, dmg * 0.30, b == 3, Vector2(1.32, 1.00))
					if b == 3:
						spawn_impact_frame(p, Color(1.0, 0.88, 0.22))
						a.set_skill_pose("atk_28.png", 0.42, 1.0)
				)
			return true

		"raiden_eightfold":
			_charge_windup(f, "atk_25.png", 0.26, 1.08, Color(0.42, 0.90, 1.0), "thunder_charge", 0.08, "BÁT LIÊN!")
			f._invuln_timer = 0.96
			var cx: float = opp_x
			for b in 5:
				_safe_delayed(f, 0.24 + float(b) * 0.16, func(a: ShinobiFighter) -> void:
					var ang: float = float(b) * 36.0
					_spawn_tinted_anim(p, "res://assets/vfx/raiden/sixfold_slash", Vector2(cx, a.ground_y - 84.0), 10.5, Vector2(1.34, 1.06), Color.WHITE, ang, false, 36)
					_hit_box_check(a, Vector2(cx, a.ground_y - 82.0), Vector2(138.0, 114.0), dmg * 0.26, Vector2(dir_f * 90.0, -340.0 if b == 4 else -70.0), Color(1.0, 0.90, 0.22), b == 4)
				)
			return true

		# ── 09. KAIRO (Luffy Gear 5): Windup Elastic Pistol / 6-Beat Gatling / Wide Whip Sweep ──
		"kairo_stretch_pistol":
			_charge_windup(f, "atk_01.png", 0.28, 0.78, Color(1.0, 0.92, 0.48), "ki_charge")
			_safe_delayed(f, 0.26, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_03.png", 0.50)
				AudioManager.play_sfx("woosh", 0.05, 1.05)
				ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/kairo/pistol", a.global_position + Vector2(dir_f * 144.0, -86.0), 9.5, true, Vector2(dir_f * 1.48, 1.48), false, 36)
				_safe_delayed(a, 0.18, func(a2: ShinobiFighter) -> void:
					_hit_box_check(a2, a2.global_position + Vector2(dir_f * 238.0, -82.0), Vector2(190.0, 78.0), dmg, Vector2(dir_f * 420.0, -190.0), Color(1.0, 0.92, 0.42), false)
				)
			)
			return true

		"kairo_gatling":
			_charge_windup(f, "atk_27.png", 0.22, 1.04, Color(0.96, 0.84, 0.32), "ki_charge")
			_safe_delayed(f, 0.20, func(a: ShinobiFighter) -> void:
				ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/kairo/gatling", a.global_position + Vector2(dir_f * 130.0, -86.0), 9.0, true, Vector2(dir_f * 1.28, 1.28), true, 36, 0.0, 0.82)
				for g in 6:
					_safe_delayed(a, float(g) * 0.13, func(a2: ShinobiFighter) -> void:
						AudioManager.play_sfx("hit_heavy", 0.06, 1.15)
						_hit_box_check(a2, a2.global_position + Vector2(dir_f * 185.0, -82.0), Vector2(148.0, 92.0), dmg * 0.21, Vector2(dir_f * (380.0 if g == 5 else 95.0), -220.0 if g == 5 else -45.0), Color(1.0, 0.94, 0.54), g == 5)
					)
			)
			return true

		"kairo_whip_slam":
			_charge_windup(f, "atk_19.png", 0.32, 0.92, Color(1.0, 0.86, 0.26), "woosh", 0.07, "BẠCH TIÊN!")
			_safe_delayed(f, 0.30, func(a: ShinobiFighter) -> void:
				a.velocity.y = -240.0
				ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/kairo/whip", a.global_position + Vector2(dir_f * 155.0, -96.0), 8.5, true, Vector2(dir_f * 1.48, 1.48), false, 36)
				_safe_delayed(a, 0.24, func(a2: ShinobiFighter) -> void:
					_hit_box_check(a2, a2.global_position + Vector2(dir_f * 185.0, -68.0), Vector2(174.0, 102.0), dmg, Vector2(dir_f * 380.0, -260.0), Color(1.0, 0.88, 0.34), true)
					a2.emit_signal("request_shake", 11.0, 0.24)
				)
			)
			return true

		# ── 10. KENJIN (Zoro): Crossing Oni Giri / Delayed-Pop Iaijutsu / Advancing Twister ──
		"kenjin_onigiri":
			_charge_windup(f, "atk_09.png", 0.26, 0.82, Color(0.32, 0.94, 0.56), "katana_slash")
			_safe_delayed(f, 0.24, func(a: ShinobiFighter) -> void:
				var from_p: Vector2 = a.global_position + Vector2(0.0, -76.0)
				a.velocity.x = dir_f * 620.0
				_safe_delayed(a, 0.20, func(a2: ShinobiFighter) -> void:
					a2.set_skill_pose("atk_28.png", 0.38)
					spawn_ai_slash_streak(a2, from_p, a2.global_position + Vector2(0.0, -76.0), "res://assets/vfx/kenjin/onigiri", Color.WHITE, 0.20, dmg, false, Vector2(1.36, 1.06))
				)
			)
			return true

		"kenjin_iaijutsu":
			_charge_windup(f, "atk_25.png", 0.38, 1.02, Color(0.96, 0.24, 0.34), "tick", 0.08, "SƯ TỬ CA!", 6.0)
			ShinobiVFX.spawn_dash_burst(p, "wind", pos + Vector2(dir_f * 18.0, -82.0), dir_f, 0.72)
			_safe_delayed(f, 0.36, func(a: ShinobiFighter) -> void:
				var from_p: Vector2 = a.global_position + Vector2(0.0, -76.0)
				var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				a.global_position.x = clampf(ox + dir_f * 145.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
				a.facing = -dir_f
				a.set_skill_pose("atk_27.png", 0.48)
				spawn_impact_frame(p, Color(0.28, 1.0, 0.56))
				spawn_ai_slash_streak(a, from_p, a.global_position + Vector2(0.0, -76.0), "res://assets/vfx/kenjin/oni_cross", Color.WHITE, 0.28, dmg, true, Vector2(1.48, 1.18))
			)
			return true

		"kenjin_tatsumaki":
			_charge_windup(f, "atk_14.png", 0.28, 0.88, Color(0.18, 0.96, 0.64), "wind_orb")
			_safe_delayed(f, 0.26, func(a: ShinobiFighter) -> void:
				spawn_pull_vortex(a, a.global_position + Vector2(dir_f * 145.0, -108.0), 195.0, 1.15, 5, dmg * 0.26, "res://assets/vfx/kenjin/twister", Color(0.28, 0.96, 0.56), -490.0, dir_f * 260.0)
			)
			return true

		# ── 11. GOKEN (Goku UI): Staggered Hover Orbs / Forehead Teleport / Sustained Kamehameha ──
		"goken_ki_barrage":
			_charge_windup(f, "atk_08.png", 0.18, 0.86, Color(0.36, 0.86, 1.0), "ki_charge")
			for i in 5:
				_safe_delayed(f, 0.16 + float(i) * 0.13, func(a: ShinobiFighter) -> void:
					AudioManager.play_sfx("shuriken", 0.06, 1.05 + float(i) * 0.04)
					var y_off: float = -66.0 - float((i % 3) * 26)
					var proj := ShinobiProjectile.new()
					proj.setup(a, a.global_position + Vector2(dir_f * 52.0, y_off), Vector2(dir_f * 560.0, 0.0), dmg * 0.26, Vector2(dir_f * 170.0, -70.0), Color(0.46, 0.90, 1.0), 24.0, 0.0, false)
					proj.set_vfx("res://assets/vfx/dash/silver", 0.62, 13.0, true)
					proj.set_behavior("hover_launch", 0.20)
					p.add_child(proj)
				)
			return true

		"goken_instant_gut":
			_charge_windup(f, "atk_01.png", 0.28, 0.78, Color(0.84, 0.94, 1.0), "smoke")
			_safe_delayed(f, 0.26, func(a: ShinobiFighter) -> void:
				ShinobiVFX.spawn_dash_burst(p, "silver", a.global_position + Vector2(0.0, -78.0), dir_f, 0.88)
				if is_instance_valid(a.opponent):
					a.global_position.x = clampf(a.opponent.global_position.x - dir_f * 88.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
					a.facing = 1.0 if a.opponent.global_position.x >= a.global_position.x else -1.0
				ShinobiVFX.spawn_dash_burst(p, "silver", a.global_position + Vector2(0.0, -78.0), a.facing, 1.08)
				a.set_skill_pose("atk_12.png", 0.44)
				_safe_delayed(a, 0.16, func(a2: ShinobiFighter) -> void:
					spawn_impact_frame(p, Color(0.84, 0.96, 1.0))
					_hit_box_check(a2, a2.global_position + Vector2(a2.facing * 82.0, -78.0), Vector2(102.0, 86.0), dmg, Vector2(a2.facing * 490.0, -210.0), Color(0.84, 0.96, 1.0), true)
				)
			)
			return true

		"goken_kamehameha":
			_charge_windup(f, "atk_26.png", 0.42, 1.32, Color(0.28, 0.74, 1.0), "ki_charge", 0.10, "KAMEHAMEHA!")
			_spawn_screen_tint(p, Color(0.02, 0.08, 0.24, 0.48), 0.16, 1.02, 0.34)
			var kame_fx: String = _pick_vfx("res://assets/vfx/goken/kame_beam", "res://assets/vfx/goken/kame")
			_safe_delayed(f, 0.40, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_28.png", 0.88)
				a.velocity.x = -dir_f * 90.0
				spawn_impact_frame(p, Color(0.28, 0.84, 1.0))
			)
			spawn_ai_beam(f, kame_fx, 760.0, 62.0, Color(0.24, 0.78, 1.0), 0.86, 5, dmg * 0.24, 0.40, true, Vector2(2.40, 1.46))
			return true

		# ── 12. SHIROI (Ichigo): Crescent Wave / Back-Turn Twin Cross / Slow Black Wall ──
		"shiroi_getsuga_wave":
			_charge_windup(f, "atk_19.png", 0.24, 0.68, Color(0.32, 0.76, 1.0), "katana_slash")
			_safe_delayed(f, 0.22, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_23.png", 0.42)
				var proj := ShinobiProjectile.new()
				proj.setup(a, a.global_position + Vector2(dir_f * 70.0, -96.0), Vector2(dir_f * 490.0, 0.0), dmg, Vector2(dir_f * 320.0, -170.0), Color(0.28, 0.86, 1.0), 48.0, 0.0, false)
				proj.set_vfx("res://assets/vfx/shiroi/getsuga", 1.16, 11.0, true)
				p.add_child(proj)
				_clear_enemy_projectiles(a, a.global_position + Vector2(dir_f * 96.0, -96.0), 125.0)
			)
			return true

		"shiroi_flash_cross":
			_charge_windup(f, "atk_19.png", 0.20, 0.90, Color(0.96, 0.26, 0.32), "dash")
			f._invuln_timer = 0.66
			var orig_x: float = pos.x
			_safe_delayed(f, 0.18, func(a: ShinobiFighter) -> void:
				ShinobiVFX.spawn_element_dash(p, "shiroi", a.global_position, dir_f, Color(0.96, 0.20, 0.28))
				if is_instance_valid(a.opponent):
					a.global_position.x = clampf(a.opponent.global_position.x + dir_f * 108.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
					a.facing = -dir_f
				_hit_box_check(a, Vector2(opp_x, a.ground_y - 78.0), Vector2(134.0, 96.0), dmg * 0.50, Vector2(dir_f * 120.0, -110.0), Color(0.96, 0.20, 0.28), false)
				_safe_delayed(a, 0.36, func(a2: ShinobiFighter) -> void:
					ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/shiroi/getsuga", Vector2(opp_x, a2.ground_y - 84.0), 10.0, true, Vector2(a2.facing * 1.18, 1.18), false, 36)
					a2.global_position.x = orig_x
					a2.facing = dir_f
					_hit_box_check(a2, Vector2(opp_x, a2.ground_y - 78.0), Vector2(134.0, 96.0), dmg * 0.60, Vector2(dir_f * 320.0, -210.0), Color(0.96, 0.20, 0.28), true)
				)
			)
			return true

		"shiroi_black_getsuga":
			_charge_windup(f, "atk_19.png", 0.34, 0.92, Color(0.96, 0.16, 0.26), "ult_boom", 0.09, "HẮC NGUYỆT!")
			_spawn_screen_tint(p, Color(0.20, 0.02, 0.05, 0.52), 0.14, 0.68, 0.32)
			_safe_delayed(f, 0.32, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_22.png", 0.52)
				spawn_impact_frame(p, Color(0.96, 0.16, 0.26))
				var proj := ShinobiProjectile.new()
				proj.setup(a, a.global_position + Vector2(dir_f * 78.0, -96.0), Vector2(dir_f * 365.0, 0.0), dmg * 0.42, Vector2(dir_f * 320.0, -200.0), Color(0.96, 0.16, 0.26), 54.0, 0.0, true)
				proj.set_vfx("res://assets/vfx/shiroi/mugetsu", 1.28, 9.5, true)
				proj.set_behavior("pierce_slow", 0.0, 0.0, 0.0, 0.0, 4)
				p.add_child(proj)
			)
			return true

		# ── 13. YAMIRO (Sung Jin-Woo) — REAL poses: 06/13/15/19/22/23/26/27/28 ──
		"yamiro_shadow_bolt":
			_charge_windup(f, "atk_13.png", 0.24, 0.78, Color(0.62, 0.34, 1.0), "void_hum")
			_safe_delayed(f, 0.18, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_26.png", 0.48)
				for k in 3:
					var y_off: float = -126.0 + float(k) * 30.0
					var x_off: float = dir_f * (20.0 + float(k) * 28.0)
					var proj := ShinobiProjectile.new()
					proj.setup(a, a.global_position + Vector2(x_off, y_off), Vector2(dir_f * 580.0, 0.0), dmg * 0.40, Vector2(dir_f * 180.0, -95.0), Color(0.62, 0.30, 1.0), 26.0, 0.0, false)
					proj.set_vfx("res://assets/vfx/yamiro/shadow_bolt", 0.78, 11.5, true)
					proj.set_behavior("hover_launch", 0.30 + float(k) * 0.15)
					p.add_child(proj)
			)
			return true

		"yamiro_shadow_step":
			_charge_windup(f, "atk_15.png", 0.26, 0.88, Color(0.46, 0.32, 1.0), "void_hum")
			f._invuln_timer = 0.56
			_safe_delayed(f, 0.22, func(a: ShinobiFighter) -> void:
				ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/yamiro/shadow_portal", a.global_position + Vector2(0.0, -28.0), 9.0, true, Vector2(1.08, 0.84), false, 33)
				a.set_skill_alpha(0.0)
				var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				var dest_x: float = clampf(ox + dir_f * 96.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
				_ground_warning(p, dest_x, a.ground_y, Color(0.62, 0.30, 1.0), 0.28, 72.0)
				_safe_delayed(a, 0.26, func(a2: ShinobiFighter) -> void:
					a2.global_position.x = dest_x
					a2.facing = -dir_f
					a2.set_skill_pose("atk_23.png", 0.42, 1.0)
					_spawn_tinted_anim(p, "res://assets/vfx/yamiro/shadow_slash", Vector2(ox, a2.ground_y - 84.0), 11.0, Vector2(-dir_f * 1.08, 1.08), Color.WHITE, 0.0, false, 36)
					_hit_box_check(a2, Vector2(ox, a2.ground_y - 84.0), Vector2(132.0, 96.0), dmg, Vector2(-dir_f * 260.0, -170.0), Color(0.62, 0.30, 1.0), true)
				)
			)
			return true

		"yamiro_shadow_flurry":
			_charge_windup(f, "atk_28.png", 0.30, 0.96, Color(0.58, 0.28, 1.0), "void_hum", 0.08, "HẮC ẢNH!")
			_spawn_screen_tint(p, Color(0.06, 0.02, 0.14, 0.44), 0.14, 0.68, 0.30)
			_safe_delayed(f, 0.28, func(a: ShinobiFighter) -> void:
				var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				var left_x: float = clampf(ox - 190.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
				var right_x: float = clampf(ox + 190.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
				ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/yamiro/shadow_portal", Vector2(left_x, a.ground_y - 68.0), 9.0, true, Vector2(1.02, 0.96), false, 33)
				ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/yamiro/shadow_portal", Vector2(right_x, a.ground_y - 68.0), 9.0, true, Vector2(-1.02, 0.96), false, 33)
				_spawn_sprite_runner(p, "yamiro", "atk_22.png", Vector2(left_x, a.ground_y), ox - 20.0, 1.0, Color(0.28, 0.12, 0.56, 0.92), 0.04, 0.28, "res://assets/vfx/yamiro/shadow_slash")
				_spawn_sprite_runner(p, "yamiro", "atk_27.png", Vector2(right_x, a.ground_y), ox + 20.0, -1.0, Color(0.22, 0.10, 0.48, 0.92), 0.22, 0.28, "res://assets/vfx/yamiro/shadow_slash")
				_safe_delayed(a, 0.30, func(a2: ShinobiFighter) -> void:
					_hit_box_check(a2, Vector2(ox, a2.ground_y - 80.0), Vector2(142.0, 96.0), dmg * 0.52, Vector2(dir_f * 80.0, -120.0), Color(0.62, 0.28, 1.0), false)
				)
				_safe_delayed(a, 0.48, func(a2: ShinobiFighter) -> void:
					_hit_box_check(a2, Vector2(ox, a2.ground_y - 80.0), Vector2(142.0, 96.0), dmg * 0.62, Vector2(dir_f * 320.0, -230.0), Color(0.62, 0.28, 1.0), true)
				)
			)
			return true

		# ── 14. BUZAN (Denji / Chainsaw Man) — REAL poses: 02/04/07/10/13/21/27/29 ──
		"buzan_chain_pull":
			_charge_windup(f, "atk_02.png", 0.22, 0.78, Color(1.0, 0.36, 0.18), "katana_slash")
			_safe_delayed(f, 0.20, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_21.png", 0.48)
				var proj := ShinobiProjectile.new()
				proj.setup(a, a.global_position + Vector2(dir_f * 68.0, -82.0), Vector2(dir_f * 540.0, 0.0), dmg, Vector2(-dir_f * 160.0, -110.0), Color(1.0, 0.30, 0.18), 32.0, 0.0, false)
				proj.set_vfx("res://assets/vfx/buzan/chain_hook", 0.88, 12.0, true)
				proj.set_behavior("boomerang", 0.0, 0.0, 0.0, 0.0, 2, 0.25, 220.0)
				p.add_child(proj)
			)
			return true

		"buzan_rip_rush":
			_charge_windup(f, "atk_14.png", 0.26, 1.02, Color(1.0, 0.22, 0.20), "fire")
			_safe_delayed(f, 0.24, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_29.png", 0.72)
				a.velocity.x = dir_f * 360.0
				a._invuln_timer = 0.24
				for i in 4:
					_safe_delayed(a, float(i) * 0.17, func(a2: ShinobiFighter) -> void:
						AudioManager.play_sfx("hit_heavy", 0.05, 0.96 + float(i) * 0.08)
						_spawn_tinted_anim(p, "res://assets/vfx/buzan/rip_claw", a2.global_position + Vector2(dir_f * 84.0, -78.0), 12.0, Vector2(dir_f * 0.98, 0.94), Color.WHITE, float(i * 18 - 27), false, 36)
						_hit_box_check(a2, a2.global_position + Vector2(dir_f * 88.0, -78.0), Vector2(124.0, 92.0), dmg * 0.30, Vector2(dir_f * (300.0 if i == 3 else 130.0), -180.0 if i == 3 else -50.0), Color(1.0, 0.26, 0.18), i == 3)
					)
			)
			return true

		"buzan_spin_saw":
			_charge_windup(f, "atk_13.png", 0.30, 0.96, Color(1.0, 0.48, 0.16), "fire", 0.08, "CƯA XOÁY!")
			_safe_delayed(f, 0.28, func(a: ShinobiFighter) -> void:
				a.velocity = Vector2(dir_f * 310.0, -340.0)
				a.set_skill_pose("atk_27.png", 0.62)
				a.play_skill_spin(0.60, 1.5)
				_spawn_tinted_anim(p, "res://assets/vfx/buzan/saw_wheel", a.global_position + Vector2(dir_f * 48.0, -86.0), 9.0, Vector2(dir_f * 1.32, 1.24), Color.WHITE, 0.0, false, 36, dir_f * 180.0, 0.60)
				for t in 3:
					_safe_delayed(a, 0.12 + float(t) * 0.18, func(a2: ShinobiFighter) -> void:
						_hit_box_check(a2, a2.global_position + Vector2(dir_f * 74.0, -78.0), Vector2(138.0, 112.0), dmg * 0.38, Vector2(dir_f * 340.0, -240.0), Color(1.0, 0.26, 0.18), t == 2)
					)
				_safe_delayed(a, 0.56, func(a2: ShinobiFighter) -> void:
					ShinobiVFX.spawn_ground_decal(p, a2.global_position, Color(1.0, 0.26, 0.18), 1.18)
				)
			)
			return true

		# ── 15. HAYAN (Levi) — REAL poses: 04/10/11/15/16/17/21/26/27/28 ──
		"hayan_wire_pull":
			_charge_windup(f, "atk_04.png", 0.20, 0.72, Color(0.42, 0.96, 0.82), "woosh")
			_safe_delayed(f, 0.18, func(a: ShinobiFighter) -> void:
				var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				var dest_x: float = clampf(ox + dir_f * 92.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
				a._invuln_timer = 0.42
				a.set_skill_pose("atk_21.png", 0.46)
				a.velocity.y = -360.0
				spawn_ai_slash_streak(a, a.global_position + Vector2(0.0, -86.0), Vector2(dest_x, a.ground_y - 160.0), "res://assets/vfx/hayan/wire_hook", Color.WHITE, 0.20, dmg, false, Vector2(1.16, 0.88))
				a.global_position.x = dest_x
				a.facing = -dir_f
			)
			return true

		"hayan_spin_blade":
			_charge_windup(f, "atk_15.png", 0.22, 0.96, Color(0.28, 0.92, 0.74), "katana_slash")
			_safe_delayed(f, 0.20, func(a: ShinobiFighter) -> void:
				a.velocity = Vector2(dir_f * 340.0, -290.0)
				a.set_skill_pose("atk_16.png", 0.72)
				a.play_skill_spin(0.68, 2.5)
				_spawn_tinted_anim(p, "res://assets/vfx/hayan/blade_cyclone", a.global_position + Vector2(dir_f * 48.0, -96.0), 9.0, Vector2(dir_f * 1.28, 1.12), Color.WHITE, 0.0, true, 36, dir_f * 240.0, 0.70)
				for t in 3:
					_safe_delayed(a, 0.12 + float(t) * 0.20, func(a2: ShinobiFighter) -> void:
						AudioManager.play_sfx("katana_slash", 0.04, 1.18 + float(t) * 0.06)
						_hit_box_check(a2, a2.global_position + Vector2(dir_f * 58.0, -96.0), Vector2(138.0, 108.0), dmg * 0.38, Vector2(dir_f * 220.0, -220.0), Color(0.38, 0.96, 0.82), t == 2)
					)
			)
			return true

		"hayan_nape_dive":
			_charge_windup(f, "atk_17.png", 0.32, 0.94, Color(0.88, 0.98, 1.0), "katana_slash", 0.08, "TRẢM GÁY!", -48.0)
			_safe_delayed(f, 0.30, func(a: ShinobiFighter) -> void:
				var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				var dive_to := Vector2(clampf(ox + dir_f * 78.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X), a.ground_y)
				a.set_skill_pose("atk_28.png", 0.48)
				spawn_impact_frame(p, Color(0.38, 0.98, 0.84))
				spawn_ai_slash_streak(a, a.global_position + Vector2(0.0, -180.0), dive_to + Vector2(0.0, -64.0), "res://assets/vfx/hayan/nape_guillotine", Color.WHITE, 0.22, dmg, true, Vector2(1.36, 1.18))
				a.global_position.x = dive_to.x
				a.facing = -dir_f
			)
			return true

		# ── 16. HARUTO (Deku) — REAL poses: 04/08/15/16/21/25/27/28 ──
		"haruto_air_force":
			_charge_windup(f, "atk_25.png", 0.22, 0.78, Color(0.38, 0.96, 0.78), "ki_charge")
			for b in 2:
				_safe_delayed(f, 0.20 + float(b) * 0.26, func(a: ShinobiFighter) -> void:
					AudioManager.play_sfx("woosh", 0.04, 1.08 - float(b) * 0.14)
					var proj := ShinobiProjectile.new()
					proj.setup(a, a.global_position + Vector2(dir_f * 72.0, -86.0), Vector2(dir_f * (560.0 if b == 0 else 440.0), 0.0), dmg * (0.48 if b == 0 else 0.64), Vector2(dir_f * (240.0 if b == 0 else 360.0), -110.0), Color(0.24, 0.96, 0.68), 30.0 if b == 0 else 44.0, 0.0, b == 1)
					proj.set_vfx("res://assets/vfx/haruto/air_force", 0.78 if b == 0 else 1.08, 11.0, true)
					p.add_child(proj)
				)
			return true

		"haruto_blackwhip":
			_charge_windup(f, "atk_04.png", 0.24, 0.80, Color(0.16, 0.86, 0.56), "wood")
			_safe_delayed(f, 0.22, func(a: ShinobiFighter) -> void:
				var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				var proj := ShinobiProjectile.new()
				proj.setup(a, a.global_position + Vector2(dir_f * 58.0, -78.0), Vector2(dir_f * 560.0, 0.0), dmg, Vector2(-dir_f * 140.0, -340.0), Color(0.16, 0.86, 0.56), 30.0, 0.0, false)
				proj.set_vfx("res://assets/vfx/haruto/blackwhip", 0.98, 11.0, true)
				proj.set_behavior("boomerang", 0.0, 0.0, 0.0, 0.0, 1, 0.55, 190.0)
				p.add_child(proj)
				_ground_warning(p, ox, a.ground_y, Color(0.18, 0.92, 0.62), 0.26, 68.0)
			)
			return true

		"haruto_shoot_style":
			_charge_windup(f, "atk_08.png", 0.28, 0.96, Color(0.98, 0.32, 0.28), "lightning", 0.08, "ĐÁ BÃO TỐC!")
			_safe_delayed(f, 0.26, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_15.png", 0.32)
				a.velocity = Vector2(dir_f * 360.0, -280.0)
				ShinobiVFX.spawn_dash_burst(p, "lightning", a.global_position + Vector2(dir_f * 40.0, -78.0), dir_f, 1.06)
				_hit_box_check(a, a.global_position + Vector2(dir_f * 124.0, -86.0), Vector2(138.0, 102.0), dmg * 0.48, Vector2(dir_f * 120.0, -400.0), Color(0.24, 0.96, 0.68), false)
				_safe_delayed(a, 0.30, func(a2: ShinobiFighter) -> void:
					a2.set_skill_pose("atk_21.png", 0.42)
					spawn_impact_frame(p, Color(0.24, 0.96, 0.68))
					_spawn_tinted_anim(p, "res://assets/vfx/haruto/shoot_kick", a2.global_position + Vector2(dir_f * 116.0, -84.0), 10.0, Vector2(dir_f * 1.22, 1.12), Color.WHITE, 12.0, false, 36)
					_hit_box_check(a2, a2.global_position + Vector2(dir_f * 136.0, -82.0), Vector2(148.0, 108.0), dmg * 0.62, Vector2(dir_f * 420.0, -180.0), Color(0.98, 0.32, 0.28), true)
				)
			)
			return true

		# ── 17. HANLIN (Hàn Lập) — REAL poses: 05/06/07/11/14/20/21/26/27 ──
		"hanlin_bamboo_sword":
			_charge_windup(f, "atk_14.png", 0.24, 0.88, Color(0.24, 0.96, 0.68), "katana_slash")
			for k in 3:
				_safe_delayed(f, 0.22 + float(k) * 0.17, func(a: ShinobiFighter) -> void:
					AudioManager.play_sfx("katana_slash", 0.04, 1.15 + float(k) * 0.06)
					var proj := ShinobiProjectile.new()
					proj.setup(a, a.global_position + Vector2(dir_f * 64.0, -96.0 + float(k - 1) * 26.0), Vector2(dir_f * 500.0, 0.0), dmg * 0.38, Vector2(dir_f * 170.0, -90.0), Color(0.24, 0.96, 0.68), 28.0, 0.0, false)
					proj.set_vfx("res://assets/vfx/hanlin/bamboo_dart", 0.88, 11.0, true)
					proj.set_behavior("wave_sine", 0.0, 28.0 + float(k) * 10.0, 10.0)
					p.add_child(proj)
				)
			return true

		"hanlin_sword_cage":
			_charge_windup(f, "atk_26.png", 0.32, 0.96, Color(0.28, 0.96, 0.72), "ki_charge", 0.07, "KIẾM TRẬN!")
			_safe_delayed(f, 0.28, func(a: ShinobiFighter) -> void:
				var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				_spawn_tinted_anim(p, "res://assets/vfx/hanlin/sword_circle", Vector2(ox, a.ground_y - 98.0), 7.5, Vector2(1.22, 1.22), Color.WHITE, 0.0, true, 35, 0.0, 1.08)
				for t in 3:
					_safe_delayed(a, 0.14 + float(t) * 0.30, func(a2: ShinobiFighter) -> void:
						AudioManager.play_sfx("katana_slash", 0.04, 1.22)
						if _hit_box_check(a2, Vector2(ox, a2.ground_y - 84.0), Vector2(146.0, 108.0), dmg * 0.38, Vector2(0.0, -90.0), Color(0.26, 0.96, 0.72), t == 2):
							if t == 0 and is_instance_valid(a2.opponent):
								a2.opponent._bind_timer = 0.85
					)
			)
			return true

		"hanlin_thunder_rain":
			_charge_windup(f, "atk_27.png", 0.34, 1.08, Color(1.0, 0.86, 0.26), "thunder_charge", 0.08, "LÔI TRÚC!")
			for i in 5:
				_safe_delayed(f, 0.26 + float(i) * 0.20, func(a: ShinobiFighter) -> void:
					var tx: float = a.global_position.x + dir_f * (120.0 + float(i) * 92.0)
					spawn_sky_drop(a, tx, Vector2(0.0, -460.0), "res://assets/vfx/hanlin/thunder_bamboo", 0.96, 0.42, dmg * 0.30, Color(1.0, 0.88, 0.28), 112.0, true)
				)
			return true

		# ── 18. TIEULAM (Vương Lâm) — REAL poses: 04/08/12/16/17/22/23/26/27 ──
		"tieulam_seal_bind":
			_charge_windup(f, "atk_12.png", 0.26, 0.76, Color(0.94, 0.24, 0.34), "void_hum")
			_safe_delayed(f, 0.24, func(a: ShinobiFighter) -> void:
				var ox: float = clampf(a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
				_ground_warning(p, ox, a.ground_y, Color(0.94, 0.24, 0.34), 2.2, 82.0)
				var trap := ShinobiProjectile.new()
				trap.setup(a, Vector2(ox, a.ground_y - 46.0), Vector2.ZERO, dmg, Vector2(0.0, -90.0), Color(0.94, 0.24, 0.34), 48.0, 4.0, false)
				trap.set_vfx("res://assets/vfx/tieulam/seal_rune", 1.12, 8.5, true)
				trap.set_behavior("trap", 0.0, 0.0, 0.0, 0.0, 1, 1.05)
				p.add_child(trap)
			)
			return true

		"tieulam_blood_bolt":
			_charge_windup(f, "atk_08.png", 0.32, 0.92, Color(0.98, 0.22, 0.30), "thunder_charge", 0.08, "HUYẾT LÔI!")
			_safe_delayed(f, 0.26, func(a: ShinobiFighter) -> void:
				var tx: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				spawn_sky_drop(a, tx, Vector2(0.0, -500.0), "res://assets/vfx/tieulam/blood_bolt_arc", 1.24, 0.44, dmg, Color(0.98, 0.22, 0.30), 148.0, true)
				a.velocity.x = -dir_f * 260.0
			)
			return true

		"tieulam_slaughter_slash":
			_charge_windup(f, "atk_26.png", 0.36, 0.96, Color(0.98, 0.20, 0.32), "katana_slash", 0.09, "SÁT LỤC!")
			_spawn_screen_tint(p, Color(0.18, 0.02, 0.06, 0.46), 0.14, 0.68, 0.30)
			_safe_delayed(f, 0.34, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_16.png", 0.48)
				var proj := ShinobiProjectile.new()
				proj.setup(a, a.global_position + Vector2(dir_f * 72.0, -86.0), Vector2(dir_f * 390.0, 0.0), dmg * 0.45, Vector2(dir_f * 360.0, -240.0), Color(0.98, 0.20, 0.32), 54.0, 0.0, true)
				proj.set_vfx("res://assets/vfx/tieulam/slaughter_wave", 1.26, 9.5, true)
				proj.set_behavior("pierce_slow", 0.0, 0.0, 0.0, 0.0, 3)
				p.add_child(proj)
				ShinobiVFX.spawn_ground_decal(p, a.global_position + Vector2(dir_f * 140.0, 0.0), Color(0.98, 0.18, 0.28), 1.24)
			)
			return true

		# ── 19. TANGVU (Đường Tam) — REAL poses: 02/03/08/10/14/15/22/23/25/26 ──
		"tangvu_hidden_dagger":
			_charge_windup(f, "atk_03.png", 0.20, 0.70, Color(0.76, 0.90, 1.0), "shuriken")
			_safe_delayed(f, 0.18, func(a: ShinobiFighter) -> void:
				for i in 4:
					var vx: float = dir_f * (420.0 + float(i) * 65.0)
					var vy: float = -240.0 - float(i) * 28.0
					var proj := ShinobiProjectile.new()
					proj.setup(a, a.global_position + Vector2(dir_f * 58.0, -86.0), Vector2(vx, vy), dmg * 0.32, Vector2(dir_f * 140.0, -70.0), Color(0.76, 0.90, 1.0), 22.0, 18.0, false)
					proj.set_vfx("res://assets/vfx/tangvu/hidden_darts", 0.72, 13.0, true)
					proj.set_behavior("lob", 0.0, 0.0, 0.0, 680.0)
					p.add_child(proj)
			)
			return true

		"tangvu_bluesilver_bind":
			_charge_windup(f, "atk_08.png", 0.26, 0.90, Color(0.24, 0.78, 1.0), "wood")
			for w in 3:
				_safe_delayed(f, 0.24 + float(w) * 0.20, func(a: ShinobiFighter) -> void:
					var wx: float = clampf(pos.x + dir_f * (120.0 + float(w) * 116.0), -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
					_spawn_tinted_anim(p, "res://assets/vfx/tangvu/bluesilver_vine", Vector2(wx, a.ground_y - 68.0), 9.5, Vector2(0.86 + float(w) * 0.08, 0.92), Color.WHITE, 0.0, false, 35)
					if _hit_box_check(a, Vector2(wx, a.ground_y - 72.0), Vector2(92.0, 96.0), dmg * 0.40, Vector2(0.0, -90.0), Color(0.24, 0.78, 1.0), false):
						a.opponent._bind_timer = 0.85
						a.energy = minf(a.max_energy, a.energy + 10.0)
				)
			return true

		"tangvu_hammer_slam":
			_charge_windup(f, "atk_15.png", 0.42, 1.08, Color(0.98, 0.78, 0.24), "ki_charge", 0.10, "HẠO THIÊN!")
			_safe_delayed(f, 0.36, func(a: ShinobiFighter) -> void:
				var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				var land_x: float = clampf(lerpf(a.global_position.x, ox, 0.58), -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
				a.set_skill_pose("atk_23.png", 0.54)
				a.global_position.x = land_x
				AudioManager.play_sfx("ult_boom", 0.05, 0.80)
				spawn_impact_frame(p, Color(1.0, 0.82, 0.22))
				ShinobiVFX.spawn_ground_decal(p, Vector2(land_x, a.ground_y), Color(0.98, 0.78, 0.24), 1.56)
				_spawn_tinted_anim(p, "res://assets/vfx/tangvu/clear_hammer", Vector2(land_x, a.ground_y - 76.0), 8.5, Vector2(1.28, 1.16), Color.WHITE, 0.0, false, 36)
				_hit_box_check(a, Vector2(land_x, a.ground_y - 78.0), Vector2(178.0, 118.0), dmg, Vector2(dir_f * 360.0, -340.0), Color(0.98, 0.78, 0.24), true)
			)
			return true

		# ── 20. KIENTON (Từ Dương) — REAL poses: 05/10/14/22/26/27/28 ──
		"kienton_gold_wave":
			_charge_windup(f, "atk_05.png", 0.24, 0.78, Color(1.0, 0.86, 0.26), "katana_slash")
			_safe_delayed(f, 0.20, func(a: ShinobiFighter) -> void:
				for k in 2:
					var proj := ShinobiProjectile.new()
					proj.setup(a, a.global_position + Vector2(dir_f * (38.0 + float(k) * 28.0), -118.0 + float(k) * 44.0), Vector2(dir_f * 610.0, 0.0), dmg * 0.56, Vector2(dir_f * 240.0, -110.0), Color(1.0, 0.86, 0.26), 34.0, 0.0, false)
					proj.set_vfx("res://assets/vfx/kienton/gold_qi_blade", 0.78, 11.0, true)
					proj.set_behavior("hover_launch", 0.26 + float(k) * 0.16)
					p.add_child(proj)
			)
			return true

		"kienton_gold_shield":
			f._counter_style = "kienton"
			f._counter_timer = 1.05
			_charge_windup(f, "atk_14.png", 0.88, 0.80, Color(1.0, 0.90, 0.36), "ki_charge", 0.0, "KIM THUẪN!")
			_clear_enemy_projectiles(f, pos + Vector2(0.0, -80.0), 195.0)
			_spawn_tinted_anim(p, "res://assets/vfx/kienton/gold_lotus_shield", pos + Vector2(0.0, -84.0), 7.5, Vector2(1.12, 1.12), Color.WHITE, 0.0, true, 34, 0.0, 0.98)
			return true

		"kienton_sky_swords":
			_charge_windup(f, "atk_27.png", 0.34, 1.02, Color(1.0, 0.84, 0.22), "katana_slash", 0.09, "THIÊN KIẾM!")
			for i in 4:
				_safe_delayed(f, 0.26 + float(i) * 0.22, func(a: ShinobiFighter) -> void:
					var tx: float = (a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x) + float(i - 2) * 64.0
					spawn_sky_drop(a, tx, Vector2(0.0, -500.0), "res://assets/vfx/kienton/sky_gold_rain", 1.08, 0.42, dmg * 0.34, Color(1.0, 0.86, 0.26), 124.0, true)
				)
			return true

		# ── 21. HOSHI (Saitama) — REAL poses: 01/03/11/18/26/27 ──
		"hoshi_wind_punch":
			_charge_windup(f, "atk_11.png", 0.28, 0.82, Color(1.0, 0.94, 0.82), "woosh")
			_safe_delayed(f, 0.26, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_03.png", 0.44)
				var proj := ShinobiProjectile.new()
				proj.setup(a, a.global_position + Vector2(dir_f * 76.0, -86.0), Vector2(dir_f * 460.0, 0.0), dmg, Vector2(dir_f * 680.0, -180.0), Color(1.0, 0.92, 0.78), 48.0, 0.0, false)
				proj.set_vfx("res://assets/vfx/hoshi/wind_cone", 1.28, 10.0, true)
				p.add_child(proj)
			)
			return true

		"hoshi_side_hops":
			_charge_windup(f, "atk_18.png", 0.22, 1.06, Color(1.0, 0.78, 0.22), "dash")
			f._invuln_timer = 0.88
			for i in 5:
				_safe_delayed(f, 0.20 + float(i) * 0.16, func(a: ShinobiFighter) -> void:
					var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
					var side: float = -1.0 if i % 2 == 0 else 1.0
					_spawn_tinted_anim(p, "res://assets/vfx/hoshi/hop_afterimage", a.global_position + Vector2(0.0, -76.0), 12.0, Vector2(side * 0.94, 0.94), Color.WHITE, 0.0, false, 35)
					a.global_position.x = clampf(ox + side * 105.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
					a.facing = -side
					if i == 4:
						a.set_skill_pose("atk_03.png", 0.36)
						_hit_box_check(a, Vector2(ox, a.ground_y - 80.0), Vector2(138.0, 96.0), dmg, Vector2(-side * 340.0, -180.0), Color(1.0, 0.78, 0.22), true)
				)
			return true

		"hoshi_serious_punch":
			_charge_windup(f, "atk_26.png", 0.48, 1.26, Color(1.0, 0.38, 0.14), "ki_charge", 0.12, "NGHIÊM TÚC!")
			_spawn_screen_tint(p, Color(0.24, 0.06, 0.02, 0.56), 0.18, 0.86, 0.34)
			_safe_delayed(f, 0.46, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_27.png", 0.68)
				spawn_impact_frame(p, Color(1.0, 0.38, 0.14))
			)
			spawn_ai_beam(f, "res://assets/vfx/hoshi/normal_consec", 580.0, 92.0, Color(1.0, 0.46, 0.16), 0.72, 3, dmg * 0.36, 0.46, true, Vector2(2.05, 1.38))
			return true

		# ── 22. RUKA (Killua) — REAL poses: 04/08/12/15/21/26/27/29 ──
		"ruka_yoyo_zap":
			_charge_windup(f, "atk_08.png", 0.20, 0.72, Color(0.32, 0.86, 1.0), "lightning")
			_safe_delayed(f, 0.18, func(a: ShinobiFighter) -> void:
				var proj := ShinobiProjectile.new()
				proj.setup(a, a.global_position + Vector2(dir_f * 66.0, -84.0), Vector2(dir_f * 520.0, 0.0), dmg * 0.56, Vector2(dir_f * 180.0, -100.0), Color(0.36, 0.90, 1.0), 30.0, 22.0, false)
				proj.set_vfx("res://assets/vfx/ruka/yoyo_spin", 0.72, 12.0, true)
				proj.set_behavior("boomerang", 0.0, 0.0, 0.0, 0.0, 2)
				p.add_child(proj)
			)
			return true

		"ruka_rhythm_back":
			_charge_windup(f, "atk_21.png", 0.24, 0.86, Color(0.42, 0.94, 1.0), "thunder_charge")
			f._invuln_timer = 0.52
			_safe_delayed(f, 0.22, func(a: ShinobiFighter) -> void:
				var start_p: Vector2 = a.global_position
				_spawn_sprite_runner(p, "ruka", "atk_21.png", start_p, start_p.x + dir_f * 40.0, dir_f, Color(0.56, 0.90, 1.0, 0.70), 0.0, 0.42)
				_spawn_sprite_runner(p, "ruka", "atk_22.png", start_p + Vector2(dir_f * 36.0, 0.0), start_p.x + dir_f * 90.0, dir_f, Color(0.56, 0.90, 1.0, 0.50), 0.08, 0.42)
				var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				a.global_position.x = clampf(ox + dir_f * 96.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
				a.facing = -dir_f
				_safe_delayed(a, 0.24, func(a2: ShinobiFighter) -> void:
					a2.set_skill_pose("atk_15.png", 0.36)
					_spawn_tinted_anim(p, "res://assets/vfx/ruka/rhythm_ghost", Vector2(ox, a2.ground_y - 82.0), 11.0, Vector2(0.98, 0.98), Color.WHITE, 0.0, false, 36)
					_hit_box_check(a2, Vector2(ox, a2.ground_y - 80.0), Vector2(132.0, 96.0), dmg, Vector2(-dir_f * 300.0, -170.0), Color(0.38, 0.92, 1.0), false)
				)
			)
			return true

		"ruka_thunderbolt":
			_charge_windup(f, "atk_29.png", 0.32, 1.02, Color(0.38, 0.92, 1.0), "thunder_charge", 0.08, "LÔI CHƯỞNG!")
			_safe_delayed(f, 0.30, func(a: ShinobiFighter) -> void:
				var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				a.global_position.x = clampf(ox - dir_f * 84.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
				for j in 3:
					_safe_delayed(a, float(j) * 0.18, func(a2: ShinobiFighter) -> void:
						AudioManager.play_sfx("lightning", 0.04, 1.15 + float(j) * 0.08)
						_spawn_tinted_anim(p, "res://assets/vfx/ruka/thunder_palm", Vector2(ox, a2.ground_y - 82.0), 11.0, Vector2(1.06 + float(j) * 0.10, 1.06), Color.WHITE, 0.0, false, 36)
						if _hit_box_check(a2, Vector2(ox, a2.ground_y - 82.0), Vector2(142.0, 102.0), dmg * 0.38, Vector2(dir_f * (280.0 if j == 2 else 30.0), -180.0 if j == 2 else -20.0), Color(0.38, 0.92, 1.0), j == 2):
							if j == 0 and is_instance_valid(a2.opponent):
								a2.opponent._bind_timer = 0.72
					)
			)
			return true

		# ── 23. SEIRO (Jotaro Kujo) — REAL poses: 04/08/12/15/19/20/25/27 ──
		"seiro_star_finger":
			_charge_windup(f, "atk_08.png", 0.28, 0.84, Color(0.76, 0.38, 1.0), "void_hum")
			spawn_ai_beam(f, "res://assets/vfx/seiro/star_finger", 460.0, 48.0, Color(0.76, 0.38, 1.0), 0.46, 2, dmg * 0.52, 0.26, false, Vector2(1.56, 0.92), Color.WHITE)
			return true

		"seiro_ora_barrage":
			_charge_windup(f, "atk_15.png", 0.22, 1.12, Color(0.82, 0.34, 1.0), "ki_charge")
			_safe_delayed(f, 0.20, func(a: ShinobiFighter) -> void:
				a.velocity.x = dir_f * 180.0
				a.set_skill_pose("atk_19.png", 0.86)
				_spawn_tinted_anim(p, "res://assets/vfx/seiro/ora_flurry", a.global_position + Vector2(dir_f * 118.0, -86.0), 9.0, Vector2(dir_f * 1.18, 1.14), Color.WHITE, 0.0, true, 36, dir_f * 110.0, 0.84)
				for i in 6:
					_safe_delayed(a, float(i) * 0.13, func(a2: ShinobiFighter) -> void:
						AudioManager.play_sfx("hit_heavy", 0.05, 1.05 + float(i) * 0.05)
						_hit_box_check(a2, a2.global_position + Vector2(dir_f * 126.0, -86.0), Vector2(146.0, 98.0), dmg * 0.21, Vector2(dir_f * (340.0 if i == 5 else 60.0), -200.0 if i == 5 else -35.0), Color(0.76, 0.36, 1.0), i == 5)
					)
			)
			return true

		"seiro_time_stop":
			_charge_windup(f, "atk_12.png", 0.34, 0.54, Color(1.0, 0.86, 0.28), "void_hum", 0.10, "NGƯNG ĐỌNG!")
			_spawn_screen_tint(p, Color(0.18, 0.10, 0.34, 0.62), 0.12, 1.25, 0.32)
			_safe_delayed(f, 0.30, func(a: ShinobiFighter) -> void:
				_freeze_time_globally(a, 1.25)
				spawn_impact_frame(p, Color(1.0, 0.86, 0.28))
				ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/seiro/time_stop_clock", a.global_position + Vector2(0.0, -84.0), 8.0, true, Vector2(1.36, 1.36), false, 35)
			)
			return true

		# ── 24. AURELIA (Saber Artoria) — REAL poses: 04/05/08/15/21/25/26/28 ──
		"aurelia_wind_slash":
			_charge_windup(f, "atk_05.png", 0.24, 0.72, Color(0.68, 0.92, 1.0), "katana_slash")
			_safe_delayed(f, 0.22, func(a: ShinobiFighter) -> void:
				var proj := ShinobiProjectile.new()
				proj.setup(a, a.global_position + Vector2(dir_f * 70.0, -86.0), Vector2(dir_f * 485.0, 0.0), dmg, Vector2(dir_f * 260.0, -110.0), Color(0.72, 0.94, 1.0), 38.0, 0.0, false)
				proj.set_vfx("res://assets/vfx/aurelia/invisible_air", 1.16, 10.5, true)
				p.add_child(proj)
			)
			return true

		"aurelia_mana_burst":
			_charge_windup(f, "atk_15.png", 0.28, 0.92, Color(1.0, 0.86, 0.32), "ki_charge", 0.07, "BẠO PHÁT!")
			_safe_delayed(f, 0.26, func(a: ShinobiFighter) -> void:
				_clear_enemy_projectiles(a, a.global_position + Vector2(0.0, -80.0), 210.0)
				_spawn_tinted_anim(p, "res://assets/vfx/aurelia/mana_burst_ring", a.global_position + Vector2(0.0, -86.0), 9.0, Vector2(dir_f * 1.24, 1.24), Color.WHITE, 0.0, false, 36)
				_hit_box_check(a, a.global_position + Vector2(0.0, -84.0), Vector2(168.0, 118.0), dmg * 0.52, Vector2(dir_f * 160.0, -240.0), Color(1.0, 0.88, 0.32), false)
				_safe_delayed(a, 0.26, func(a2: ShinobiFighter) -> void:
					a2.set_skill_pose("atk_08.png", 0.38)
					a2.velocity.x = dir_f * 420.0
					_hit_box_check(a2, a2.global_position + Vector2(dir_f * 124.0, -82.0), Vector2(142.0, 96.0), dmg * 0.58, Vector2(dir_f * 360.0, -180.0), Color(1.0, 0.88, 0.32), true)
				)
			)
			return true

		"aurelia_avalon_guard":
			f._counter_style = "aurelia"
			f._counter_timer = 1.25
			_charge_windup(f, "atk_28.png", 0.95, 0.84, Color(0.56, 0.88, 1.0), "ki_charge", 0.0, "AVALON!")
			f.hp = minf(f.max_hp, f.hp + 10.0)
			f._emit_stats()
			_clear_enemy_projectiles(f, pos + Vector2(0.0, -80.0), 210.0)
			ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/aurelia/avalon_shield", pos + Vector2(0.0, -84.0), 7.0, true, Vector2(1.18, 1.24), true, 34, 0.0, 1.20)
			return true

	return false


# ==============================================================================
# MASTER DISPATCH — ALL 24 UNIQUE CINEMATIC ULTIMATES (R)
# ==============================================================================

static func execute_ultimate(f: ShinobiFighter, ult_type: String, ult_dmg: float, col: Color, sec: Color) -> bool:
	var p: Node = _safe_parent(f)
	if p == null:
		return false
	var dir_f: float = f.facing
	var pos: Vector2 = f.global_position
	var opp_x: float = f.opponent.global_position.x if is_instance_valid(f.opponent) else pos.x + dir_f * 260.0

	match ult_type:
		"arashi_big_shuriken":
			f.set_skill_pose("atk_24.png", 0.38)
			_spawn_screen_tint(p, Color(0.04, 0.10, 0.24, 0.52), 0.14, 1.08, 0.36)
			_safe_delayed(f, 0.34, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_25.png", 0.72)
				spawn_impact_frame(p, Color(0.26, 0.86, 1.0))
				spawn_pull_vortex(a, a.global_position + Vector2(dir_f * 135.0, -92.0), 300.0, 0.96, 5, ult_dmg * 0.20, "res://assets/vfx/arashi/rasenshuriken", Color(0.26, 0.86, 1.0), -110.0, dir_f * 240.0)
				_safe_delayed(a, 0.96, func(a2: ShinobiFighter) -> void:
					ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/arashi/explosion", a2.global_position + Vector2(dir_f * 340.0, -78.0), 10.0, true, Vector2(2.10, 2.10), false, 37)
					_hit_box_check(a2, a2.global_position + Vector2(dir_f * 340.0, -78.0), Vector2(220.0, 160.0), ult_dmg * 0.30, Vector2(dir_f * 460.0, -390.0), Color(1.0, 0.86, 0.22), true)
				)
			)
			return true

		"kuro_kirin":
			f.set_skill_pose("atk_05.png", 0.92)
			_spawn_screen_tint(p, Color(0.03, 0.06, 0.22, 0.70), 0.16, 0.92, 0.36)
			spawn_impact_frame(p, Color(0.32, 0.78, 1.0))
			_safe_delayed(f, 0.36, func(a: ShinobiFighter) -> void:
				var tx: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				spawn_sky_drop(a, tx, Vector2(0.0, -520.0), "res://assets/vfx/kuro/kirin", 1.66, 0.56, ult_dmg, Color(0.32, 0.78, 1.0), 215.0, true)
			)
			return true

		"takeshi_senju":
			f.set_skill_pose("atk_21.png", 0.36)
			_spawn_screen_tint(p, Color(0.14, 0.10, 0.02, 0.48), 0.14, 1.12, 0.36)
			_safe_delayed(f, 0.32, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_27.png", 0.96)
				ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/takeshi/thousand_arms", a.global_position + Vector2(dir_f * 32.0, -148.0), 6.5, true, Vector2(2.12, 2.12), false, 30)
				for i in 6:
					_safe_delayed(a, float(i) * 0.18, func(a2: ShinobiFighter) -> void:
						var fx: float = pos.x + dir_f * (120.0 + float(i % 3) * 92.0)
						ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/takeshi/gold_fist", Vector2(fx - dir_f * 45.0, a2.ground_y - 82.0), 10.0, true, Vector2(dir_f * 1.24, 1.24), false, 36)
						_hit_box_check(a2, Vector2(fx, a2.ground_y - 78.0), Vector2(150.0, 122.0), ult_dmg * 0.20, Vector2(dir_f * (420.0 if i == 5 else 80.0), -360.0 if i == 5 else -40.0), Color(1.0, 0.84, 0.24), i == 5)
					)
			)
			return true

		"enma_susanoo_wave":
			f.set_skill_pose("atk_28.png", 1.05)
			_spawn_screen_tint(p, Color(0.10, 0.02, 0.24, 0.68), 0.16, 1.02, 0.36)
			spawn_impact_frame(p, Color(0.76, 0.32, 1.0))
			ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/enma/susanoo", pos + Vector2(dir_f * 26.0, -140.0), 6.5, true, Vector2(dir_f * 1.56, 1.56), false, 30)
			var susanoo_fx: String = _pick_vfx("res://assets/vfx/enma/susanoo_wave", "res://assets/vfx/shiroi/getsuga")
			var susanoo_tint: Color = Color.WHITE if susanoo_fx.ends_with("susanoo_wave") else Color(0.78, 0.36, 1.0)
			spawn_ai_beam(f, susanoo_fx, 840.0, 76.0, Color(0.76, 0.32, 1.0), 0.88, 4, ult_dmg * 0.28, 0.36, true, Vector2(2.40, 1.88), susanoo_tint)
			return true

		"rei_purple_beam":
			f.set_skill_pose("atk_25.png", 0.44)
			_spawn_screen_tint(p, Color(0.08, 0.01, 0.18, 0.74), 0.16, 1.12, 0.36)
			var blue_orb: AnimatedSprite2D = _spawn_tinted_anim(p, "res://assets/vfx/rei/blue", pos + Vector2(dir_f * 90.0 - 48.0, -104.0), 9.0, Vector2(0.76, 0.76), Color.WHITE, 0.0, true, 36, 0.0, 0.46)
			var red_orb: AnimatedSprite2D = _spawn_tinted_anim(p, "res://assets/vfx/rei/red", pos + Vector2(dir_f * 90.0 + 48.0, -104.0), 9.0, Vector2(0.76, 0.76), Color.WHITE, 0.0, true, 36, 0.0, 0.46)
			if blue_orb != null:
				blue_orb.create_tween().tween_property(blue_orb, "global_position:x", pos.x + dir_f * 90.0, 0.42)
			if red_orb != null:
				red_orb.create_tween().tween_property(red_orb, "global_position:x", pos.x + dir_f * 90.0, 0.42)
			_safe_delayed(f, 0.42, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_15.png", 0.92)
				spawn_impact_frame(p, Color(0.78, 0.22, 1.0))
			)
			spawn_ai_beam(f, "res://assets/vfx/rei/purple", 860.0, 82.0, Color(0.78, 0.22, 1.0), 0.92, 5, ult_dmg * 0.22, 0.42, true, Vector2(2.32, 1.88))
			return true

		"kazan_shrine_domain":
			f.set_skill_pose("atk_27.png", 1.38)
			_spawn_screen_tint(p, Color(0.24, 0.01, 0.03, 0.74), 0.16, 1.38, 0.38)
			spawn_impact_frame(p, Color(0.98, 0.16, 0.24))
			ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/kazan/shrine", pos + Vector2(0.0, -142.0), 6.0, true, Vector2(1.28, 1.28), false, 30, 0.0, 1.48)
			for c in 8:
				_safe_delayed(f, 0.26 + float(c) * 0.15, func(a: ShinobiFighter) -> void:
					var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
					var sx: float = ox + randf_range(-132.0, 132.0)
					var sy: float = a.ground_y - randf_range(38.0, 160.0)
					ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/kazan/dismantle", Vector2(sx, sy), 12.0, true, Vector2(1.18 if c % 2 == 0 else -1.18, 1.18), false, 36)
					_hit_box_check(a, Vector2(ox, a.ground_y - 78.0), Vector2(205.0, 144.0), ult_dmg * 0.14, Vector2(dir_f * (420.0 if c == 7 else 40.0), -340.0 if c == 7 else -30.0), Color(0.98, 0.16, 0.24), c == 7)
				)
			return true

		"hinoko_sun_dragon":
			_spawn_screen_tint(p, Color(0.28, 0.08, 0.02, 0.48), 0.14, 1.05, 0.34)
			f.set_skill_pose("atk_18.png", 1.15)
			for d in 5:
				_safe_delayed(f, 0.22 + float(d) * 0.20, func(a: ShinobiFighter) -> void:
					var dx_pos: float = pos.x + dir_f * (90.0 + float(d) * 108.0)
					var dy_off: float = -76.0 - float((d % 2) * 38)
					ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/hinoko/sundragon", Vector2(dx_pos, a.ground_y + dy_off), 9.0, true, Vector2(dir_f * 1.24, 1.24), false, 36)
					_hit_box_check(a, Vector2(dx_pos + dir_f * 42.0, a.ground_y - 84.0), Vector2(142.0, 122.0), ult_dmg * 0.22, Vector2(dir_f * 360.0, -320.0 if d == 4 else -90.0), Color(1.0, 0.56, 0.14), d == 4)
				)
			return true

		"raiden_thunder_god":
			f.set_skill_pose("atk_25.png", 0.38, 1.0, 8.0)
			_spawn_screen_tint(p, Color(0.14, 0.10, 0.01, 0.68), 0.14, 0.88, 0.36)
			_safe_delayed(f, 0.34, func(a: ShinobiFighter) -> void:
				var from_p: Vector2 = a.global_position + Vector2(0.0, -82.0)
				var dest_x: float = clampf(opp_x + dir_f * 190.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
				a.global_position.x = dest_x
				a.facing = -dir_f
				a.set_skill_pose("atk_26.png", 0.58)
				spawn_impact_frame(p, Color(1.0, 0.90, 0.20))
				ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/raiden/dragon", from_p + Vector2(dir_f * 140.0, 0.0), 7.5, true, Vector2(dir_f * 1.62, 1.56), false, 35)
				spawn_ai_slash_streak(a, from_p, a.global_position + Vector2(0.0, -82.0), "res://assets/vfx/raiden/flash", Color.WHITE, 0.34, ult_dmg, true, Vector2(1.88, 1.52))
			)
			return true

		"kairo_bajrang_slam":
			f.set_skill_pose("atk_06.png", 0.94)
			_spawn_screen_tint(p, Color(0.14, 0.10, 0.02, 0.52), 0.14, 0.96, 0.36)
			f.velocity.y = -520.0
			_safe_delayed(f, 0.32, func(a: ShinobiFighter) -> void:
				var tx: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				spawn_sky_drop(a, tx, Vector2(0.0, -450.0), "res://assets/vfx/kairo/bajrang", 1.78, 0.66, ult_dmg, Color(1.0, 0.92, 0.36), 232.0, true)
			)
			return true

		"kenjin_asura_nine":
			f.set_skill_pose("atk_18.png", 1.06)
			_spawn_screen_tint(p, Color(0.08, 0.02, 0.16, 0.68), 0.14, 1.02, 0.34)
			spawn_impact_frame(p, Color(0.76, 0.32, 0.98))
			ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/kenjin/twister", pos + Vector2(dir_f * 45.0, -98.0), 8.0, true, Vector2(dir_f * 1.12, 1.12), false, 34)
			for k in 3:
				_safe_delayed(f, 0.28 + float(k) * 0.28, func(a: ShinobiFighter) -> void:
					var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
					ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/kenjin/asura", Vector2(ox - dir_f * float(k - 1) * 58.0, a.ground_y - 96.0), 8.0, true, Vector2(dir_f * 1.44, 1.44), false, 36)
					_hit_box_check(a, Vector2(ox, a.ground_y - 82.0), Vector2(192.0, 134.0), ult_dmg * 0.36, Vector2(dir_f * (440.0 if k == 2 else 90.0), -340.0 if k == 2 else -70.0), Color(0.76, 0.32, 0.98), k == 2)
				)
			return true

		"goken_ui_rush":
			_spawn_screen_tint(p, Color(0.04, 0.08, 0.20, 0.56), 0.14, 1.08, 0.34)
			ShinobiVFX._spawn_vfx_anim(p, "res://assets/vfx/goken/uiburst", pos + Vector2(0.0, -92.0), 8.0, true, Vector2(1.36, 1.36), false, 34)
			for k in 4:
				_safe_delayed(f, 0.22 + float(k) * 0.22, func(a: ShinobiFighter) -> void:
					var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
					var side: float = 1.0 if k % 2 == 0 else -1.0
					a.global_position.x = clampf(ox + side * 96.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
					a.facing = -side
					a.set_skill_pose("atk_12.png" if k < 3 else "atk_28.png", 0.28)
					ShinobiVFX.spawn_dash_burst(p, "silver", Vector2(ox, a.ground_y - 84.0), -side, 1.24)
					_hit_box_check(a, Vector2(ox, a.ground_y - 84.0), Vector2(170.0, 132.0), ult_dmg * 0.26, Vector2(dir_f * (460.0 if k == 3 else 70.0), -420.0 if k == 3 else -60.0), Color(0.84, 0.96, 1.0), k == 3)
				)
			return true

		"shiroi_mugetsu":
			f.set_skill_pose("atk_19.png", 0.44)
			_spawn_screen_tint(p, Color(0.0, 0.0, 0.0, 0.94), 0.18, 1.08, 0.40)
			_safe_delayed(f, 0.40, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_23.png", 0.86)
				spawn_impact_frame(p, Color(0.98, 0.12, 0.22))
				var cut_x: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				var mugetsu_fx: String = _pick_vfx("res://assets/vfx/shiroi/mugetsu_slash", "res://assets/vfx/raiden/flash")
				if mugetsu_fx.ends_with("mugetsu_slash"):
					_spawn_tinted_anim(p, mugetsu_fx, Vector2(cut_x, a.ground_y - 165.0), 7.5, Vector2(1.88, 1.98), Color.WHITE, 0.0, false, 37)
					_safe_delayed(a, 0.26, func(a2: ShinobiFighter) -> void:
						AudioManager.play_sfx("hit_heavy", 0.06, 1.04)
						ShinobiVFX.spawn_ground_decal(p, Vector2(cut_x, a2.ground_y), Color(0.98, 0.16, 0.24), 1.75)
						a2.emit_signal("request_hitstop", 0.09)
						a2.emit_signal("request_shake", 16.0, 0.34)
						_hit_box_check(a2, Vector2(cut_x, a2.ground_y - 170.0), Vector2(158.0, 238.0), ult_dmg, Vector2(dir_f * 420.0, -280.0), Color(0.98, 0.16, 0.24), true)
					)
				else:
					spawn_ai_slash_streak(a, Vector2(cut_x, a.ground_y - 480.0), Vector2(cut_x, a.ground_y + 10.0), mugetsu_fx, Color(1.0, 0.16, 0.24), 0.28, ult_dmg, true, Vector2(1.92, 1.44), "res://assets/vfx/shiroi/mugetsu")
			)
			return true

		# ── 13–24: BESPOKE CINEMATIC ULTIMATES (6–8 FPS, HAND-VERIFIED POSES) ──
		"yamiro_monarch":
			f.set_skill_pose("atk_28.png", 1.18)
			_spawn_screen_tint(p, Color(0.06, 0.02, 0.14, 0.78), 0.16, 1.15, 0.38)
			_safe_delayed(f, 0.36, func(a: ShinobiFighter) -> void:
				var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				spawn_impact_frame(p, Color(0.62, 0.30, 1.0))
				spawn_pull_vortex(a, Vector2(ox, a.ground_y - 102.0), 295.0, 1.06, 4, ult_dmg * 0.26, "res://assets/vfx/yamiro/monarch", Color(0.68, 0.36, 1.0), -110.0, 0.0)
				_spawn_sprite_runner(p, "yamiro", "atk_22.png", Vector2(ox - 240.0, a.ground_y), ox - 18.0, 1.0, Color(0.24, 0.10, 0.56, 0.92), 0.06, 0.34)
				_spawn_sprite_runner(p, "yamiro", "atk_27.png", Vector2(ox + 240.0, a.ground_y), ox + 18.0, -1.0, Color(0.24, 0.10, 0.56, 0.92), 0.18, 0.34)
				_spawn_sprite_runner(p, "yamiro", "atk_15.png", Vector2(ox, a.ground_y - 180.0), ox, dir_f, Color(0.32, 0.12, 0.68, 0.90), 0.32, 0.38)
			)
			return true

		"buzan_blood_frenzy":
			f.set_skill_pose("atk_27.png", 1.16)
			_spawn_screen_tint(p, Color(0.24, 0.02, 0.02, 0.66), 0.16, 1.02, 0.34)
			_safe_delayed(f, 0.30, func(a: ShinobiFighter) -> void:
				spawn_impact_frame(p, Color(1.0, 0.20, 0.18))
				for k in 3:
					_safe_delayed(a, float(k) * 0.30, func(a2: ShinobiFighter) -> void:
						var ox: float = a2.opponent.global_position.x if is_instance_valid(a2.opponent) else opp_x
						a2.global_position.x = clampf(ox - dir_f * 94.0, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
						a2.set_skill_pose("atk_29.png" if k < 2 else "atk_10.png", 0.34)
						var sc_k: float = 1.12 + float(k) * 0.28
						AudioManager.play_sfx("hit_heavy", 0.04, 0.92 + float(k) * 0.10)
						_spawn_tinted_anim(p, "res://assets/vfx/buzan/chainsaw", Vector2(ox, a2.ground_y - 88.0), 8.0, Vector2(dir_f * sc_k, sc_k), Color.WHITE, float(k * 20 - 20), false, 37)
						_hit_box_check(a2, Vector2(ox, a2.ground_y - 88.0), Vector2(168.0, 128.0), ult_dmg * 0.36, Vector2(dir_f * (440.0 if k == 2 else 75.0), -340.0 if k == 2 else -60.0), Color(1.0, 0.22, 0.18), k == 2)
					)
			)
			return true

		"hayan_wings_dance":
			f.set_skill_pose("atk_28.png", 0.36)
			_spawn_screen_tint(p, Color(0.02, 0.12, 0.10, 0.62), 0.14, 1.12, 0.34)
			_safe_delayed(f, 0.32, func(a: ShinobiFighter) -> void:
				spawn_impact_frame(p, Color(0.36, 0.96, 0.82))
				var offsets: Array[Vector2] = [Vector2(-115, -145), Vector2(115, -55), Vector2(115, -145), Vector2(0, -88)]
				for k in 4:
					_safe_delayed(a, float(k) * 0.25, func(a2: ShinobiFighter) -> void:
						var ox: float = a2.opponent.global_position.x if is_instance_valid(a2.opponent) else opp_x
						var off: Vector2 = offsets[k]
						a2.global_position.x = clampf(ox + off.x, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
						a2.facing = -1.0 if off.x > 0.0 else 1.0
						a2.set_skill_pose("atk_16.png" if k < 3 else "atk_27.png", 0.32, 1.0, off.y + 88.0)
						AudioManager.play_sfx("katana_slash", 0.04, 1.16 + float(k) * 0.06)
						_spawn_tinted_anim(p, "res://assets/vfx/hayan/odm_slash", Vector2(ox, a2.ground_y - 90.0), 8.5, Vector2(a2.facing * (1.18 + float(k) * 0.10), 1.08), Color.WHITE, float(k * 28 - 42), false, 37)
						_hit_box_check(a2, Vector2(ox, a2.ground_y - 90.0), Vector2(168.0, 132.0), ult_dmg * 0.27, Vector2(dir_f * (420.0 if k == 3 else 60.0), -340.0 if k == 3 else -60.0), Color(0.36, 0.98, 0.84), k == 3)
					)
			)
			return true

		"haruto_full_100":
			f.set_skill_pose("atk_27.png", 0.44)
			_spawn_screen_tint(p, Color(0.02, 0.14, 0.10, 0.62), 0.16, 1.10, 0.36)
			_safe_delayed(f, 0.40, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_28.png", 0.92)
				spawn_impact_frame(p, Color(0.24, 1.0, 0.72))
			)
			spawn_ai_beam(f, "res://assets/vfx/haruto/smash100", 640.0, 98.0, Color(0.24, 1.0, 0.72), 0.92, 4, ult_dmg * 0.26, 0.40, true, Vector2(2.22, 1.54))
			return true

		"hanlin_sword_formation":
			f.set_skill_pose("atk_27.png", 1.24, 1.0, -44.0)
			_spawn_screen_tint(p, Color(0.02, 0.14, 0.12, 0.68), 0.16, 1.18, 0.36)
			_safe_delayed(f, 0.38, func(a: ShinobiFighter) -> void:
				spawn_impact_frame(p, Color(0.28, 1.0, 0.74))
				var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				_spawn_tinted_anim(p, "res://assets/vfx/hanlin/bamboo_swords", Vector2(ox, a.ground_y - 122.0), 6.0, Vector2(1.56, 1.56), Color.WHITE, 0.0, false, 36)
				for i in 4:
					_safe_delayed(a, float(i) * 0.22, func(a2: ShinobiFighter) -> void:
						var tx: float = ox + float(i - 2) * 52.0
						spawn_sky_drop(a2, tx, Vector2(0.0, -500.0), "res://assets/vfx/hanlin/bamboo_swords", 1.15, 0.38, ult_dmg * 0.27, Color(0.28, 1.0, 0.74), 156.0, true)
					)
			)
			return true

		"tieulam_heaven_thunder":
			f.set_skill_pose("atk_22.png", 1.12, 1.0, -34.0)
			_spawn_screen_tint(p, Color(0.16, 0.02, 0.06, 0.76), 0.16, 1.08, 0.38)
			_safe_delayed(f, 0.40, func(a: ShinobiFighter) -> void:
				spawn_impact_frame(p, Color(0.98, 0.20, 0.30))
				var tx: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				spawn_sky_drop(a, tx, Vector2(0.0, -540.0), "res://assets/vfx/tieulam/blood_thunder", 1.78, 0.54, ult_dmg * 0.76, Color(0.98, 0.20, 0.30), 220.0, true)
				_safe_delayed(a, 0.58, func(a2: ShinobiFighter) -> void:
					for sgn in [-1.0, 1.0]:
						spawn_sky_drop(a2, tx + sgn * 165.0, Vector2(0.0, -480.0), "res://assets/vfx/tieulam/blood_thunder", 1.02, 0.28, ult_dmg * 0.22, Color(0.98, 0.20, 0.30), 120.0, false)
				)
			)
			return true

		"tangvu_soul_rings":
			f.set_skill_pose("atk_26.png", 1.24)
			_spawn_screen_tint(p, Color(0.04, 0.08, 0.24, 0.68), 0.16, 1.16, 0.36)
			_safe_delayed(f, 0.42, func(a: ShinobiFighter) -> void:
				spawn_impact_frame(p, Color(1.0, 0.84, 0.22))
				var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				spawn_pull_vortex(a, Vector2(ox, a.ground_y - 96.0), 300.0, 1.06, 4, ult_dmg * 0.26, "res://assets/vfx/tangvu/soul_rings", Color(1.0, 0.88, 0.26), -110.0, 0.0)
			)
			return true

		"kienton_myriad_swords":
			f.set_skill_pose("atk_28.png", 1.28, 1.0, -38.0)
			_spawn_screen_tint(p, Color(0.18, 0.12, 0.02, 0.68), 0.16, 1.18, 0.36)
			_safe_delayed(f, 0.42, func(a: ShinobiFighter) -> void:
				spawn_impact_frame(p, Color(1.0, 0.88, 0.28))
				var ox: float = a.opponent.global_position.x if is_instance_valid(a.opponent) else opp_x
				spawn_sky_drop(a, ox, Vector2(0.0, -520.0), "res://assets/vfx/kienton/myriad_swords", 1.66, 0.56, ult_dmg * 0.68, Color(1.0, 0.88, 0.28), 210.0, true)
				for sgn in [-1.0, 1.0]:
					_safe_delayed(a, 0.28, func(a2: ShinobiFighter) -> void:
						spawn_sky_drop(a2, ox + sgn * 155.0, Vector2(0.0, -480.0), "res://assets/vfx/kienton/myriad_swords", 1.14, 0.36, ult_dmg * 0.22, Color(1.0, 0.88, 0.28), 130.0, false)
					)
			)
			return true

		"hoshi_one_punch":
			f.set_skill_pose("atk_26.png", 0.52)
			_spawn_screen_tint(p, Color(0.24, 0.06, 0.02, 0.74), 0.18, 1.18, 0.38)
			_safe_delayed(f, 0.48, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_27.png", 0.96)
				spawn_impact_frame(p, Color(1.0, 0.42, 0.14))
				a.emit_signal("request_hitstop", 0.11)
			)
			spawn_ai_beam(f, "res://assets/vfx/hoshi/serious_punch", 680.0, 114.0, Color(1.0, 0.46, 0.14), 0.96, 4, ult_dmg * 0.27, 0.48, true, Vector2(2.42, 1.66))
			return true

		"ruka_godspeed":
			f.set_skill_pose("atk_26.png", 0.38)
			_spawn_screen_tint(p, Color(0.02, 0.10, 0.24, 0.64), 0.14, 1.08, 0.34)
			_safe_delayed(f, 0.34, func(a: ShinobiFighter) -> void:
				spawn_impact_frame(p, Color(0.42, 0.94, 1.0))
				var tri: Array[Vector2] = [Vector2(-120, 0), Vector2(120, 0), Vector2(0, -140)]
				for k in 3:
					_safe_delayed(a, float(k) * 0.28, func(a2: ShinobiFighter) -> void:
						var ox: float = a2.opponent.global_position.x if is_instance_valid(a2.opponent) else opp_x
						a2.global_position.x = clampf(ox + tri[k].x, -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
						a2.facing = -1.0 if tri[k].x > 0.0 else 1.0
						a2.set_skill_pose("atk_22.png" if k < 2 else "atk_29.png", 0.32, 1.0, tri[k].y)
						AudioManager.play_sfx("thunder_charge", 0.04, 1.15 + float(k) * 0.08)
						_spawn_tinted_anim(p, "res://assets/vfx/ruka/godspeed", Vector2(ox, a2.ground_y - 86.0), 8.5, Vector2(1.26 + float(k) * 0.14, 1.18), Color.WHITE, 0.0, false, 37)
						_hit_box_check(a2, Vector2(ox, a2.ground_y - 86.0), Vector2(170.0, 134.0), ult_dmg * 0.36, Vector2(dir_f * (420.0 if k == 2 else 70.0), -340.0 if k == 2 else -60.0), Color(0.42, 0.94, 1.0), k == 2)
					)
			)
			return true

		"seiro_star_breaker":
			f.set_skill_pose("atk_12.png", 0.42)
			_spawn_screen_tint(p, Color(0.14, 0.04, 0.28, 0.74), 0.16, 1.24, 0.36)
			_freeze_time_globally(f, 0.44)
			_safe_delayed(f, 0.40, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_20.png", 0.96)
				spawn_impact_frame(p, Color(0.84, 0.36, 1.0))
				_spawn_tinted_anim(p, "res://assets/vfx/seiro/star_breaker", a.global_position + Vector2(dir_f * 138.0, -88.0), 7.5, Vector2(dir_f * 1.44, 1.34), Color.WHITE, 0.0, true, 37, 0.0, 0.98)
				for k in 5:
					_safe_delayed(a, float(k) * 0.18, func(a2: ShinobiFighter) -> void:
						AudioManager.play_sfx("hit_heavy", 0.05, 1.02 + float(k) * 0.06)
						_hit_box_check(a2, a2.global_position + Vector2(dir_f * 148.0, -88.0), Vector2(178.0, 134.0), ult_dmg * 0.22, Vector2(dir_f * (460.0 if k == 4 else 55.0), -380.0 if k == 4 else -35.0), Color(0.84, 0.36, 1.0), k == 4)
					)
			)
			return true

		"aurelia_excalibur":
			f.set_skill_pose("atk_25.png", 0.48)
			_spawn_screen_tint(p, Color(0.16, 0.14, 0.02, 0.70), 0.18, 1.24, 0.38)
			_safe_delayed(f, 0.44, func(a: ShinobiFighter) -> void:
				a.set_skill_pose("atk_26.png", 1.06)
				spawn_impact_frame(p, Color(1.0, 0.90, 0.34))
			)
			spawn_ai_beam(f, "res://assets/vfx/aurelia/excalibur", 720.0, 108.0, Color(1.0, 0.90, 0.34), 1.08, 6, ult_dmg * 0.18, 0.44, true, Vector2(2.44, 1.62))
			return true

	ShinobiVFX.spawn_fighter_ultimate(p, f.fighter_id, pos, dir_f, col, sec)
	return false
