extends Area2D
class_name ShinobiProjectile
## 2D anime projectile with comet trail (shuriken, fireball, wood dragon, wind sphere).

var owner_fighter: Node2D
var velocity: Vector2 = Vector2(680.0, 0.0)
var damage: float = 10.0
var knockback: Vector2 = Vector2(220.0, -120.0)
var color: Color = Color(0.28, 0.82, 1.0)
var radius: float = 22.0
var lifetime: float = 1.6
var spin_speed: float = 0.0
var guard_break: bool = false
var frozen: bool = false
var vfx_prefix: String = ""
var vfx_scale: float = 0.72
var vfx_fps: float = 12.0
var vfx_additive: bool = true
var behavior: String = "linear" # linear, boomerang, wave_sine, hover_launch, pierce_slow, lob, trap
var hover_sec: float = 0.0
var wave_amp: float = 0.0
var wave_freq: float = 10.0
var gravity_y: float = 0.0
var max_hits: int = 1
var multi_hit_cd: float = 0.28
var pull_x: float = 0.0
var bind_sec: float = 0.0
var return_time: float = 0.44
var _elapsed: float = 0.0
var _base_y: float = 0.0
var _base_vel: Vector2 = Vector2.ZERO
var _returned: bool = false
var _hit_count: int = 0
var _last_hit_t: float = -10.0
var _hit_ids: Dictionary = {}
var _visual: Node2D


func set_vfx(prefix: String, sc: float = 0.72, fps: float = 12.0, additive: bool = true) -> void:
	vfx_prefix = prefix
	vfx_scale = sc
	vfx_fps = fps
	vfx_additive = additive


func set_behavior(mode: String, p_hover: float = 0.0, p_amp: float = 0.0, p_freq: float = 9.0, p_grav: float = 0.0, p_max_hits: int = 1, p_bind: float = 0.0, p_pull: float = 0.0) -> void:
	behavior = mode
	hover_sec = p_hover
	wave_amp = p_amp
	wave_freq = p_freq
	gravity_y = p_grav
	max_hits = maxi(1, p_max_hits)
	bind_sec = p_bind
	pull_x = p_pull
	if mode == "boomerang":
		lifetime = 1.65
		max_hits = maxi(2, p_max_hits)
	elif mode == "pierce_slow":
		lifetime = 2.1
		max_hits = maxi(3, p_max_hits)
		multi_hit_cd = 0.26
	elif mode == "trap":
		lifetime = 2.8
		max_hits = 1
	elif mode == "hover_launch":
		lifetime = 2.1 + p_hover
	elif mode == "lob":
		lifetime = 2.0


func setup(
	shooter: Node2D,
	start_pos: Vector2,
	vel: Vector2,
	dmg: float,
	kb: Vector2,
	col: Color,
	proj_radius: float = 22.0,
	spin: float = 14.0,
	breaks_guard: bool = false
) -> void:
	owner_fighter = shooter
	global_position = start_pos
	velocity = vel
	damage = dmg
	knockback = kb
	color = col
	radius = proj_radius
	spin_speed = spin
	guard_break = breaks_guard


func _ready() -> void:
	add_to_group("projectiles")
	collision_layer = 0
	collision_mask = 0
	_base_y = global_position.y
	_base_vel = velocity
	_visual = Node2D.new()
	add_child(_visual)
	# Crisp readable materialize ramp so projectiles never pop out of nowhere
	_visual.scale = Vector2(0.35, 0.35)
	var tw := create_tween()
	tw.tween_property(_visual, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var mat := ShinobiVFX._make_add_mat()
	var vmat := ShinobiVFX._make_vivid_mat()

	# Custom canon anime AI VFX sprite-strip projectile (cached SpriteFrames — 0ms stutter!)
	if vfx_prefix != "":
		var cached := ShinobiVFX.get_cached_frames(vfx_prefix, vfx_fps, true, 1, 6)
		var sf_c: SpriteFrames = cached["sf"] as SpriteFrames
		if sf_c != null:
			var auto_norm: float = float(cached["norm"])
			var c_anim := AnimatedSprite2D.new()
			c_anim.sprite_frames = sf_c
			c_anim.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			if vfx_additive:
				c_anim.material = vmat
			var dir_c := 1.0 if velocity.x >= 0.0 else -1.0
			c_anim.scale = Vector2(vfx_scale * auto_norm * dir_c, vfx_scale * auto_norm)
			c_anim.z_index = 34
			c_anim.play("fx")
			_visual.add_child(c_anim)
			return

	# Sleek spinning gunmetal ninja shuriken (NO glowing ball, NO halo!)
	if spin_speed > 0.0 and ResourceLoader.exists("res://assets/vfx/arashi/shuriken_steel_01.png"):
		var spr := Sprite2D.new()
		spr.texture = load("res://assets/vfx/arashi/shuriken_steel_01.png") as Texture2D
		spr.scale = Vector2(0.40, 0.40)
		_visual.add_child(spr)
		return

	# Real 6-frame blazing anime fireball for Enma's Hỏa Cầu (radius >= 28)!
	if spin_speed <= 0.0 and radius >= 28.0 and ResourceLoader.exists("res://assets/vfx/enma/fireball_01.png"):
		var cached_f := ShinobiVFX.get_cached_frames("res://assets/vfx/enma/fireball", 18.0, true, 2, 5)
		var sf_f: SpriteFrames = cached_f["sf"] as SpriteFrames
		if sf_f != null:
			var f_norm: float = float(cached_f["norm"])
			var f_anim := AnimatedSprite2D.new()
			f_anim.sprite_frames = sf_f
			f_anim.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			f_anim.material = vmat
			var dir_f := 1.0 if velocity.x >= 0.0 else -1.0
			f_anim.scale = Vector2(0.82 * f_norm * dir_f, 0.82 * f_norm)
			f_anim.play("fx")
			_visual.add_child(f_anim)
			return

	# Outer glow aura (3-layer blazing fireball for larger projectiles like Enma's Hỏa Cầu)
	var glow := Polygon2D.new()
	glow.material = mat
	var gpts := PackedVector2Array()
	for i in 16:
		var a := float(i) / 16.0 * TAU
		var wob := 1.0 + (0.18 if i % 2 == 0 else -0.06)
		gpts.append(Vector2(cos(a), sin(a)) * radius * 1.55 * wob)
	glow.polygon = gpts
	glow.color = Color(color.r, color.g, color.b, 0.72)
	_visual.add_child(glow)

	var mid := Polygon2D.new()
	mid.material = mat
	var mpts := PackedVector2Array()
	for i in 14:
		var a := float(i) / 14.0 * TAU
		mpts.append(Vector2(cos(a), sin(a)) * radius * 1.12)
	mid.polygon = mpts
	mid.color = color.lightened(0.28)
	_visual.add_child(mid)

	# Crisp core shape
	var core := Polygon2D.new()
	if spin_speed > 0.0:
		# 4-point star shuriken
		core.polygon = PackedVector2Array([
			Vector2(0, -radius), Vector2(radius * 0.28, -radius * 0.28),
			Vector2(radius, 0), Vector2(radius * 0.28, radius * 0.28),
			Vector2(0, radius), Vector2(-radius * 0.28, radius * 0.28),
			Vector2(-radius, 0), Vector2(-radius * 0.28, -radius * 0.28),
		])
	else:
		var cpts := PackedVector2Array()
		for i in 12:
			var a := float(i) / 12.0 * TAU
			cpts.append(Vector2(cos(a), sin(a)) * radius * 0.88)
		core.polygon = cpts
	core.color = Color(1, 1, 1, 0.96)
	_visual.add_child(core)

	# Comet trail
	var trail := Line2D.new()
	trail.material = mat
	trail.width = radius * 0.95
	trail.default_color = Color(color.r, color.g, color.b, 0.52)
	var dir_sign := -1.0 if velocity.x >= 0.0 else 1.0
	trail.points = PackedVector2Array([Vector2.ZERO, Vector2(dir_sign * radius * 3.8, 0.0)])
	add_child(trail)


func _physics_process(delta: float) -> void:
	if frozen:
		return
	_elapsed += delta
	match behavior:
		"hover_launch":
			if _elapsed < hover_sec:
				global_position.y = _base_y + sin(_elapsed * 18.0) * 6.0
				if spin_speed > 0.0:
					_visual.rotation += spin_speed * delta * 1.4
				return
			global_position += velocity * delta
		"boomerang":
			if _elapsed < return_time:
				var decel := maxf(0.15, 1.0 - (_elapsed / return_time) * 0.75)
				global_position += _base_vel * decel * delta
			elif _elapsed < return_time + 0.18:
				# Hang briefly spinning in midair so player clearly reads the turn!
				global_position.y = _base_y + sin(_elapsed * 26.0) * 4.0
			else:
				if not _returned:
					_returned = true
					_hit_ids.clear()
				var back_to := owner_fighter.global_position + Vector2(0.0, -78.0) if is_instance_valid(owner_fighter) else global_position - _base_vel * 0.3
				var dir_b := (back_to - global_position)
				if dir_b.length() < 46.0:
					queue_free()
					return
				global_position += dir_b.normalized() * maxf(520.0, _base_vel.length() * 1.05) * delta
		"wave_sine":
			global_position.x += velocity.x * delta
			global_position.y = _base_y + sin(_elapsed * wave_freq) * wave_amp
		"lob":
			velocity.y += gravity_y * delta
			global_position += velocity * delta
		"trap":
			global_position.y = _base_y + sin(_elapsed * 7.0) * 4.0
			# Gently slow-pulse armed trap until opponent steps near
		_:
			global_position += velocity * delta
	if spin_speed > 0.0:
		_visual.rotation += spin_speed * delta

	# Projectile-vs-Projectile Anime Clash! Piercing/guard-break shots cleave normal shots!
	if behavior != "trap":
		for other in get_tree().get_nodes_in_group("projectiles"):
			if other == self or not is_instance_valid(other) or other.owner_fighter == owner_fighter:
				continue
			if other.frozen or other.behavior == "trap":
				continue
			if global_position.distance_to(other.global_position) <= radius + other.radius:
				var mid: Vector2 = (global_position + other.global_position) * 0.5
				AudioManager.play_sfx("clash", 0.08, 0.92)
				ShinobiVFX.spawn_clash_burst(get_parent(), mid)
				ShinobiVFX.spawn_damage_number(get_parent(), mid + Vector2(0.0, -34.0), "TRIỆT TIÊU!", Color(1.0, 0.92, 0.38), true)
				if (guard_break or behavior == "pierce_slow") and not other.guard_break:
					other.queue_free()
				elif other.guard_break and not guard_break:
					queue_free()
					return
				else:
					other.queue_free()
					queue_free()
					return

	# Manual circle hit check against opposing fighter
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == owner_fighter or not is_instance_valid(node):
			continue
		var nid := node.get_instance_id()
		if behavior == "pierce_slow":
			if _elapsed - _last_hit_t < multi_hit_cd:
				continue
		elif _hit_ids.has(nid):
			continue
		var target_center: Vector2 = node.global_position + Vector2(0.0, -56.0)
		if global_position.distance_to(target_center) <= radius + 44.0:
			_hit_ids[nid] = true
			_last_hit_t = _elapsed
			_hit_count += 1
			if node.has_method("receive_hit"):
				var dir_x := -1.0 if _returned else (1.0 if velocity.x >= 0.0 else -1.0)
				if absf(pull_x) > 1.0 and is_instance_valid(owner_fighter):
					var to_caster := signf(owner_fighter.global_position.x - node.global_position.x)
					node.global_position.x = clampf(lerpf(node.global_position.x, owner_fighter.global_position.x - to_caster * 92.0, 0.62), -ShinobiFighter.GROUND_LIMIT_X, ShinobiFighter.GROUND_LIMIT_X)
				if bind_sec > 0.0 and "_bind_timer" in node:
					node._bind_timer = maxf(float(node._bind_timer), bind_sec)
				node.receive_hit(damage, Vector2(knockback.x * dir_x, knockback.y), color, owner_fighter, guard_break)
			ShinobiVFX.spawn_hit_sparks(get_parent(), global_position, color, 8)
			if behavior == "boomerang":
				if not _returned and _hit_count == 1:
					_returned = true
					_elapsed = maxf(_elapsed, return_time + 0.08)
					_hit_ids.clear()
				continue
			if behavior == "pierce_slow" and _hit_count < max_hits:
				continue
			queue_free()
			return

	if _elapsed >= lifetime or absf(global_position.x) > 1200.0:
		queue_free()
