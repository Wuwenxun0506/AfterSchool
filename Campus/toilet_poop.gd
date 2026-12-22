extends Node3D

# 4 个独立公厕（东男/东女、西男/西女）的 50% 随机 3D 卡通便便：
# 靠近时转头盯人，离得近会发出搞笑“咯咯咯”笑声并弹跳抖动。
# 性能优化：将单坨 10 个子网格合并为单一共享 ArrayMesh，关闭不必要阴影并按区域距离裁剪更新。

static var shared_poop_mesh: ArrayMesh = null
static var shared_poop_mat: StandardMaterial3D = null

var items = []
var stalls = []
var laugh_player: AudioStreamPlayer
var global_cd = 0.0

static func _append_primitive(st: SurfaceTool, prim: Mesh, xform: Transform3D, col: Color) -> void:
	var arr := prim.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var normal_basis := xform.basis.inverse().transposed()
	if indices.is_empty():
		for i in range(verts.size()):
			st.set_normal((normal_basis * norms[i]).normalized())
			st.set_color(col)
			st.add_vertex(xform * verts[i])
	else:
		for idx in indices:
			st.set_normal((normal_basis * norms[idx]).normalized())
			st.set_color(col)
			st.add_vertex(xform * verts[idx])

static func _get_poop_mesh() -> ArrayMesh:
	if shared_poop_mesh != null:
		return shared_poop_mesh
	shared_poop_mat = StandardMaterial3D.new()
	shared_poop_mat.vertex_color_use_as_albedo = true
	shared_poop_mat.vertex_color_is_srgb = true
	shared_poop_mat.roughness = 0.55

	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	var tip := CylinderMesh.new()
	tip.bottom_radius = 0.034
	tip.top_radius = 0.004
	tip.height = 0.056
	tip.radial_segments = 8
	tip.rings = 1

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 三层棕色螺旋圆润叠层
	_append_primitive(st, sphere, Transform3D(Basis.from_scale(Vector3(0.120, 0.044, 0.114)), Vector3(0, 0.038, 0)), Color("6b4226"))
	_append_primitive(st, sphere, Transform3D(Basis.from_scale(Vector3(0.090, 0.040, 0.086)), Vector3(0, 0.088, 0)), Color("7a4b2a"))
	_append_primitive(st, sphere, Transform3D(Basis.from_scale(Vector3(0.058, 0.033, 0.056)), Vector3(0, 0.132, 0)), Color("875330"))
	# 顶部微微歪斜的小尖尖
	var tip_basis := Basis.from_euler(Vector3(-0.14, 0.0, -0.24))
	_append_primitive(st, tip, Transform3D(tip_basis, Vector3(0.008, 0.168, -0.004)), Color("875330"))
	# 经典搞笑大眼睛 + 露齿笑嘴（朝向本地 +Z）
	for ex in [-0.030, 0.030]:
		_append_primitive(st, sphere, Transform3D(Basis.from_scale(Vector3(0.022, 0.026, 0.013)), Vector3(ex, 0.100, 0.075)), Color("fff9ee"))
		_append_primitive(st, sphere, Transform3D(Basis.from_scale(Vector3(0.011, 0.013, 0.008)), Vector3(ex, 0.100, 0.086)), Color("1f1a18"))
	_append_primitive(st, sphere, Transform3D(Basis.from_scale(Vector3(0.036, 0.014, 0.011)), Vector3(0, 0.060, 0.098)), Color("2a1810"))
	_append_primitive(st, sphere, Transform3D(Basis.from_scale(Vector3(0.028, 0.006, 0.008)), Vector3(0, 0.065, 0.103)), Color("fff9ee"))

	shared_poop_mesh = st.commit()
	shared_poop_mesh.surface_set_material(0, shared_poop_mat)
	return shared_poop_mesh

func _ready():
	laugh_player = AudioStreamPlayer.new()
	laugh_player.stream = load("res://poop_laugh.wav")
	laugh_player.volume_db = -22.0
	add_child(laugh_player)
	spawn_all()

func make_poop(sc: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _get_poop_mesh()
	mi.scale = Vector3.ONE * sc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 26.0
	return mi

func spawn_all():
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	var half = 8.5
	# 东厕所 (96, 12.5, axis=1) 与西厕所 (-85.8, 25.5, axis=-1)，各有男(s=1)女(s=-1)两间
	for cfg in [[96.0, 12.5, 1.0], [-85.8, 25.5, -1.0]]:
		var bx: float = cfg[0]
		var bz: float = cfg[1]
		var axis: float = cfg[2]
		for s in [-1.0, 1.0]:
			for row in [1.0, half - 1.17]:
				var fz: float = axis * s * (1.0 if row < 3.0 else -1.0)
				var base_yaw: float = 0.0 if fz > 0.0 else PI
				for i in range(12):
					var su = 4.2 + i * 1.6
					var sv = s * row
					var stall_pos = Vector3(bx + axis * su, 0.098, bz + axis * sv)
					var has_poop = rng.randf() < 0.5
					stalls.append({
						"pos": stall_pos,
						"base_yaw": base_yaw,
						"axis": axis,
						"count": 1 if has_poop else 0,
					})
					if not has_poop:
						continue
					var ppos = Vector3(bx + axis * (su + rng.randf_range(-0.12, 0.12)), 0.098, bz + axis * (sv + rng.randf_range(-0.025, 0.025)))
					var sc = rng.randf_range(0.92, 1.25)
					var node = make_poop(sc)
					node.position = ppos
					node.rotation.y = base_yaw
					add_child(node)
					items.append({
						"node": node,
						"pos": ppos,
						"base_yaw": base_yaw,
						"base_scale": sc,
						"laugh_cd": rng.randf_range(0.0, 1.5),
						"giggle": 0.0,
					})

func in_public_toilet(player_pos: Vector3) -> bool:
	if player_pos.y > 2.0:
		return false
	var east = player_pos.x >= 95.5 and player_pos.x <= 120.5 and player_pos.z >= 3.8 and player_pos.z <= 21.2
	var west = player_pos.x >= -110.5 and player_pos.x <= -85.5 and player_pos.z >= 16.8 and player_pos.z <= 34.2
	return east or west

func get_stall_at(player_pos: Vector3) -> int:
	var best = -1
	var best_d2 = 0.92 * 0.92
	for idx in range(stalls.size()):
		var p: Vector3 = stalls[idx]["pos"]
		if absf(player_pos.y - p.y) > 1.6:
			continue
		var dx = player_pos.x - p.x
		var dz = player_pos.z - p.z
		var d2 = dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best = idx
	return best

func spawn_fresh_poop(stall_idx: int):
	if stall_idx < 0 or stall_idx >= stalls.size():
		return
	var st: Dictionary = stalls[stall_idx]
	var cnt: int = int(st["count"])
	st["count"] = cnt + 1
	var base_p: Vector3 = st["pos"]
	var axis: float = float(st["axis"])
	# 如果坑里原本已经有屎，新拉出来的稍微错开一点摆在旁边，绝不重叠穿模
	var off_u = 0.0 if cnt == 0 else (0.24 if cnt % 2 == 1 else -0.24) * minf(1.5, 1.0 + 0.15 * float(cnt))
	var ppos = Vector3(base_p.x + axis * off_u, 0.098, base_p.z + randf_range(-0.025, 0.025))
	var sc = randf_range(0.95, 1.18)
	var node = make_poop(sc)
	node.position = ppos
	node.rotation.y = float(st["base_yaw"])
	add_child(node)
	items.append({
		"node": node,
		"pos": ppos,
		"base_yaw": float(st["base_yaw"]),
		"base_scale": sc,
		"laugh_cd": 0.5,
		"giggle": 1.0,
	})

func is_dirty_spot(player_pos: Vector3) -> bool:
	for it in items:
		var p: Vector3 = it["pos"]
		if absf(player_pos.y - p.y) > 1.6:
			continue
		var dx = player_pos.x - p.x
		var dz = player_pos.z - p.z
		if dx * dx + dz * dz < 1.15 * 1.15:
			return true
	return false

func trigger_laugh_near(player_pos: Vector3, muted: bool):
	var best = null
	var best_d2 = 2.4 * 2.4
	for it in items:
		var p: Vector3 = it["pos"]
		if absf(player_pos.y - p.y) > 1.6:
			continue
		var dx = player_pos.x - p.x
		var dz = player_pos.z - p.z
		var d2 = dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best = it
	if best:
		best["giggle"] = 1.15
		best["laugh_cd"] = 5.8
		if not muted and laugh_player:
			laugh_player.pitch_scale = randf_range(0.95, 1.12)
			laugh_player.play()
			global_cd = 2.4

func _near_any_toilet(player_pos: Vector3) -> bool:
	if player_pos.y > 2.6:
		return false
	var near_east := player_pos.x >= 78.0 and player_pos.x <= 136.0 and player_pos.z >= -12.0 and player_pos.z <= 36.0
	if near_east:
		return true
	return player_pos.x >= -126.0 and player_pos.x <= -68.0 and player_pos.z >= 2.0 and player_pos.z <= 48.0

func update(dt: float, player_pos: Vector3, muted: bool):
	if global_cd > 0.0:
		global_cd = maxf(0.0, global_cd - dt)
	if not _near_any_toilet(player_pos):
		return
	for it in items:
		var p: Vector3 = it["pos"]
		var dx = player_pos.x - p.x
		var dz = player_pos.z - p.z
		var d2 = dx * dx + dz * dz
		if d2 > 256.0:
			continue
		var node: Node3D = it["node"]
		var bs: float = float(it["base_scale"])
		it["laugh_cd"] = maxf(0.0, it["laugh_cd"] - dt)
		# 靠近 5.5m 内会转头盯着玩家并微微仰望
		if d2 < 5.5 * 5.5:
			var target_yaw = atan2(dx, dz)
			node.rotation.y = lerp_angle(node.rotation.y, target_yaw, minf(1.0, dt * 7.5))
			node.rotation.x = lerpf(node.rotation.x, -0.18, minf(1.0, dt * 6.0))
		else:
			node.rotation.y = lerp_angle(node.rotation.y, it["base_yaw"], minf(1.0, dt * 3.5))
			node.rotation.x = lerpf(node.rotation.x, 0.0, minf(1.0, dt * 3.5))
		# 离得近（< 2.15m）触发“咯咯咯、哈哈哈”笑声和弹跳
		if d2 < 2.15 * 2.15 and it["laugh_cd"] <= 0.0 and global_cd <= 0.0:
			it["laugh_cd"] = 6.8
			it["giggle"] = 1.15
			global_cd = 2.5
			if not muted and laugh_player:
				laugh_player.pitch_scale = randf_range(0.95, 1.12)
				laugh_player.play()
		# 笑的时候弹跳抖动
		if it["giggle"] > 0.0:
			it["giggle"] = maxf(0.0, it["giggle"] - dt)
			var g: float = it["giggle"]
			var bounce = absf(sin(g * 28.0)) * 0.20 * minf(1.0, g * 3.0)
			node.scale = Vector3(1.0 + bounce * 0.55, 1.0 - bounce * 0.45, 1.0 + bounce * 0.55) * bs
			node.position.y = p.y + bounce * 0.14
			node.rotation.z = sin(g * 36.0) * 0.12 * minf(1.0, g * 3.0)
		else:
			node.scale = Vector3.ONE * bs
			node.position.y = p.y
			node.rotation.z = 0.0
