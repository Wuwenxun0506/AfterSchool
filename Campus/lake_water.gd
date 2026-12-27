extends Node3D

# 湖心亭「治愈系 3D 清澈活水池塘 × 实时平面镜面反射」一体化模块：
# 1. 真 3D 凹陷水底（-1.25m）+ 青石砌壁 + 游动金色阳光焦散光网
# 2. 200 颗带焦散光斑的 3D 圆润鹅卵石 + 130 丛水流摇曳水草 + 岸边芦苇
# 3. 20 条 3D 动态 S 形摆尾游动锦鲤（红白丹顶 / 黄金鲤 / 三色锦鲤）
# 4. 110 片真实 V 型缺口叶脉荷叶 + 32 朵双层花瓣盛开立体莲花（带水下莲茎）
# 5. 一艘随波轻轻起伏的红白治愈系小木船（黄昏自动亮起暖黄船头小灯）
# 6. 半透明物理光学水面（俯视清澈透底见石见鱼，平视真实镜面倒映亭桥红砖楼与晚霞）

const WATER_CENTER := Vector3(42.0, 0.072, -41.0)
const WATER_SIZE := Vector2(18.0, 24.0)
const POND_DEPTH := 1.28

var water_mesh: MeshInstance3D = null
var water_mat: ShaderMaterial = null
var reflect_vp: SubViewport = null
var reflect_cam: Camera3D = null
var _normal_tex: ImageTexture = null
var _active: bool = false
var _handheld: bool = false

var _caustics_mats: Array[ShaderMaterial] = []
var _sway_mats: Array[ShaderMaterial] = []
var _koi_mm: MultiMesh = null
var _koi_mat: ShaderMaterial = null
var _koi_data: Array = []
var _boat_node: Node3D = null
var _boat_lamp_mat: StandardMaterial3D = null
var _boat_light: OmniLight3D = null

func setup(handheld: bool, main_world: World3D, env_res: Environment) -> void:
	_handheld = handheld
	_normal_tex = _build_ripple_normal_map()

	# 1. 构建深 1.28m 的 3D 池底、焦散光网、青石池壁与水下生态
	_build_pond_basin()
	_build_pebbles(handheld)
	_build_underwater_weeds_and_reeds(handheld)
	_build_koi_fish(handheld)
	_build_lotuses(handheld)
	_build_wooden_boat()

	# 2. 构建实时平面镜面反射 SubViewport 相机（只看第 1 层景物，跳过水面与水底）
	reflect_vp = SubViewport.new()
	reflect_vp.size = Vector2i(320, 240) if handheld else Vector2i(768, 512)
	reflect_vp.world_3d = main_world
	reflect_vp.transparent_bg = false
	reflect_vp.msaa_3d = Viewport.MSAA_DISABLED
	reflect_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	reflect_vp.use_occlusion_culling = false
	add_child(reflect_vp)

	reflect_cam = Camera3D.new()
	reflect_cam.current = true
	reflect_cam.cull_mask = 1 # 第 1 层为水上建筑/亭子/桥/荷叶/大树/天空；第 2 层为水面；第 4 层为水下物体（无需镜像）
	reflect_cam.near = 0.35
	reflect_cam.far = 400.0
	reflect_cam.fov = 62.0
	reflect_cam.environment = env_res
	reflect_vp.add_child(reflect_cam)

	# 3. 铺设光学折射 + 平面反射半透明水面（layers = 2，不自反射）
	water_mat = ShaderMaterial.new()
	water_mat.shader = preload("res://lake_water.gdshader")
	water_mat.set_shader_parameter("reflect_tex", reflect_vp.get_texture())
	water_mat.set_shader_parameter("normal_map", _normal_tex)
	water_mat.set_shader_parameter("has_reflection", 1.0)

	var plane := PlaneMesh.new()
	plane.size = WATER_SIZE
	plane.subdivide_width = 8
	plane.subdivide_depth = 10

	water_mesh = MeshInstance3D.new()
	water_mesh.mesh = plane
	water_mesh.material_override = water_mat
	water_mesh.position = WATER_CENTER
	water_mesh.layers = 2
	water_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_mesh)

func _make_caustics_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform float water_time = 0.0;
uniform float sunset = 0.0;
uniform vec3 base_tint : source_color = vec3(1.0);
varying vec3 wp;
varying vec3 vc;

float hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
	           mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float caustics_net(vec2 xz, float t) {
	vec2 p1 = xz * 1.15 + vec2(t * 0.28, -t * 0.21);
	vec2 p2 = xz * 1.52 + vec2(-t * 0.24, t * 0.30);
	float a = abs(noise2(p1) - 0.5);
	float b = abs(noise2(p2) - 0.5);
	float web = 1.0 - smoothstep(0.0, 0.16, min(a, b));
	float web2 = 1.0 - smoothstep(0.0, 0.14, abs(noise2(xz * 2.1 + vec2(t * 0.19, t * 0.14)) - 0.5));
	return clamp(web * web * 0.78 + web2 * web2 * 0.42, 0.0, 1.0);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vc = COLOR.rgb;
}
void fragment() {
	float grain = noise2(wp.xz * 3.8) * 0.16 + noise2(wp.xz * 0.85) * 0.14;
	float depth_f = clamp((0.08 - wp.y) / 1.35, 0.0, 1.0);
	vec3 col = vc * base_tint * (0.86 + grain);
	// 水下自然青绿水深衰减
	vec3 water_abs = mix(vec3(0.45, 0.78, 0.76), vec3(0.38, 0.48, 0.64), sunset);
	col *= mix(vec3(1.0), water_abs, depth_f * 0.62);
	// 游动阳光焦散光网洒在池底与每一颗鹅卵石顶面
	float cnet = caustics_net(wp.xz, water_time) * clamp(NORMAL.y * 0.7 + 0.45, 0.0, 1.0);
	vec3 caust_col = mix(vec3(0.88, 1.0, 0.86), vec3(1.0, 0.76, 0.48), sunset);
	col += caust_col * cnet * (0.34 - 0.10 * sunset) * (1.0 - depth_f * 0.28);
	ALBEDO = col;
	EMISSION = caust_col * cnet * 0.14;
	ROUGHNESS = 0.88;
}
"""
	return sh

func _build_pond_basin() -> void:
	var caust_sh := _make_caustics_shader()
	var mat := ShaderMaterial.new()
	mat.shader = caust_sh
	mat.set_shader_parameter("base_tint", Color(1.0, 1.0, 1.0))
	_caustics_mats.append(mat)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := WATER_SIZE.x * 0.5
	var hd := WATER_SIZE.y * 0.5
	var y_top := WATER_CENTER.y + 0.005
	var y_bot := WATER_CENTER.y - POND_DEPTH

	# 1. 细腻缓坡锅底状池底（岸边浅 -0.42m，湖心深 -1.28m，呈现自然浅滩深水过渡！）
	var gx := 14
	var gz := 18
	for j in range(gz):
		for i in range(gx):
			var u0 := float(i) / float(gx)
			var u1 := float(i + 1) / float(gx)
			var v0 := float(j) / float(gz)
			var v1 := float(j + 1) / float(gz)
			var pts := [
				_pond_bed_pt(u0, v0, hw, hd, y_bot),
				_pond_bed_pt(u1, v0, hw, hd, y_bot),
				_pond_bed_pt(u1, v1, hw, hd, y_bot),
				_pond_bed_pt(u0, v1, hw, hd, y_bot),
			]
			var cols := [
				_pond_bed_col(pts[0].y, y_bot),
				_pond_bed_col(pts[1].y, y_bot),
				_pond_bed_col(pts[2].y, y_bot),
				_pond_bed_col(pts[3].y, y_bot),
			]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.UP)
				st.set_color(cols[idx])
				st.add_vertex(pts[idx])

	# 2. 四周青石砌筑池壁（直抵水底，严丝合缝无漏缝）
	var wall_col_top := Color("8b8778")
	var wall_col_bot := Color("4f5b55")
	var wall_y0 := WATER_CENTER.y - 0.52
	var corners := [
		Vector3(-hw, 0, -hd),
		Vector3(hw, 0, -hd),
		Vector3(hw, 0, hd),
		Vector3(-hw, 0, hd),
	]
	var norms := [Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(1, 0, 0)]
	for s in range(4):
		var a: Vector3 = corners[s]
		var b: Vector3 = corners[(s + 1) % 4]
		var n: Vector3 = norms[s]
		var v0 := Vector3(a.x, y_top, a.z)
		var v1 := Vector3(b.x, y_top, b.z)
		var v2 := Vector3(b.x, wall_y0, b.z)
		var v3 := Vector3(a.x, wall_y0, a.z)
		var wv := [v0, v1, v2, v3]
		var wc := [wall_col_top, wall_col_top, wall_col_bot, wall_col_bot]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_color(wc[idx])
			st.add_vertex(wv[idx])

	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.position = Vector3(WATER_CENTER.x, 0.0, WATER_CENTER.z)
	inst.layers = 4 # 放第 4 层（主相机可见、镜像相机不需重复渲染水底）
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)

func _pond_bed_pt(u: float, v: float, hw: float, hd: float, y_bot: float) -> Vector3:
	var lx := lerpf(-hw, hw, u)
	var lz := lerpf(-hd, hd, v)
	var edge_d := minf(minf(u, 1.0 - u), minf(v, 1.0 - v))
	var bowl := smoothstep(0.0, 0.24, edge_d)
	var y := lerpf(WATER_CENTER.y - 0.38, y_bot, bowl)
	return Vector3(lx, y, lz)

func _pond_bed_col(y: float, y_bot: float) -> Color:
	var t := clampf((y - y_bot) / maxf(0.01, (WATER_CENTER.y - 0.38) - y_bot), 0.0, 1.0)
	return Color("36524b").lerp(Color("7b856e"), t)

func _is_clear_of_structures(wx: float, wz: float, margin: float = 0.0) -> bool:
	# 避开南北贯通双石桥与居中六角亭基座
	if absf(wx - 42.0) < 2.1 + margin and wz > -53.3 and wz < -28.7:
		return false
	if Vector2(wx - 42.0, wz + 41.0).length() < 4.5 + margin:
		return false
	return true

func _bed_height_at(wx: float, wz: float) -> float:
	var u := clampf((wx - (WATER_CENTER.x - WATER_SIZE.x * 0.5)) / WATER_SIZE.x, 0.0, 1.0)
	var v := clampf((wz - (WATER_CENTER.z - WATER_SIZE.y * 0.5)) / WATER_SIZE.y, 0.0, 1.0)
	var edge_d := minf(minf(u, 1.0 - u), minf(v, 1.0 - v))
	var bowl := smoothstep(0.0, 0.24, edge_d)
	return lerpf(WATER_CENTER.y - 0.38, WATER_CENTER.y - POND_DEPTH, bowl)

func _build_pebbles(handheld: bool) -> void:
	# 200 颗带焦散光斑的 3D 圆润鹅卵石，成簇分布在浅水岸边与清澈池底
	var count := 85 if handheld else 210
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 6

	var mat := ShaderMaterial.new()
	mat.shader = _caustics_mats[0].shader
	mat.set_shader_parameter("base_tint", Color(1.0, 1.0, 1.0))
	_caustics_mats.append(mat)
	sphere.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = sphere
	mm.instance_count = count

	var rng := RandomNumberGenerator.new()
	rng.seed = 8842
	var palette := [Color("88928d"), Color("788381"), Color("9d9684"), Color("6c7874"), Color("a9a495"), Color("5d6a66")]

	var placed := 0
	var attempts := 0
	while placed < count and attempts < count * 6:
		attempts += 1
		var wx: float
		var wz: float
		if placed < int(count * 0.55):
			# 55% 沿池岸浅水带自然成簇，俯视一眼就能看到晶莹水下的圆润鹅卵石！
			var side := rng.randi() % 4
			if side == 0:
				wx = rng.randf_range(33.4, 36.8)
				wz = rng.randf_range(-52.5, -29.5)
			elif side == 1:
				wx = rng.randf_range(47.2, 50.6)
				wz = rng.randf_range(-52.5, -29.5)
			elif side == 2:
				wx = rng.randf_range(33.5, 50.5)
				wz = rng.randf_range(-52.5, -49.2)
			else:
				wx = rng.randf_range(33.5, 50.5)
				wz = rng.randf_range(-32.8, -29.5)
		else:
			wx = rng.randf_range(33.6, 50.4)
			wz = rng.randf_range(-52.4, -29.6)
		if not _is_clear_of_structures(wx, wz, 0.2):
			continue
		var by := _bed_height_at(wx, wz)
		var sx := rng.randf_range(0.32, 1.05)
		var sz := sx * rng.randf_range(0.68, 1.25)
		var sy := sx * rng.randf_range(0.28, 0.56)
		var rot := Basis.from_euler(Vector3(rng.randf_range(-0.18, 0.18), rng.randf_range(0.0, TAU), rng.randf_range(-0.18, 0.18))).scaled(Vector3(sx, sy, sz))
		mm.set_instance_transform(placed, Transform3D(rot, Vector3(wx, by + sy * 0.22, wz)))
		mm.set_instance_color(placed, palette[rng.randi() % palette.size()])
		placed += 1
	mm.visible_instance_count = placed

	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.layers = 4
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.visibility_range_end = 75.0
	add_child(inst)

func _build_underwater_weeds_and_reeds(handheld: bool) -> void:
	# 1. 水下随波摇曳的翠绿柔软水草 + 2. 池岸四角自然细长芦苇丛
	var sway_sh := Shader.new()
	sway_sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform float water_time = 0.0;
uniform float sunset = 0.0;
varying vec3 vc;
varying float h_f;
void vertex() {
	h_f = clamp(VERTEX.y * 1.4, 0.0, 1.0);
	vc = COLOR.rgb;
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float wave = sin(water_time * 1.85 + w.x * 0.7 + w.z * 0.6 + VERTEX.y * 2.5) * 0.095 * h_f * h_f;
	VERTEX.x += wave;
	VERTEX.z += wave * 0.65;
}
void fragment() {
	vec3 col = vc * mix(0.72, 1.15, h_f);
	col *= mix(vec3(1.0), vec3(1.04, 0.90, 0.80), sunset * 0.55);
	ALBEDO = col;
	ROUGHNESS = 0.85;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sway_sh
	_sway_mats.append(mat)

	# 制作一簇 5 片弯曲交错的细长水草网格
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in range(5):
		var ang := float(b) * TAU / 5.0 + 0.3
		var dx := cos(ang)
		var dz := sin(ang)
		var sx := -dz * 0.045
		var sz := dx * 0.045
		var h := 0.55 + float(b % 3) * 0.14
		var lean := 0.12
		var p0 := Vector3(-sx, 0.0, -sz)
		var p1 := Vector3(sx, 0.0, sz)
		var p2 := Vector3(dx * lean * 0.5 + sx * 0.7, h * 0.55, dz * lean * 0.5 + sz * 0.7)
		var p3 := Vector3(dx * lean * 0.5 - sx * 0.7, h * 0.55, dz * lean * 0.5 - sz * 0.7)
		var tip := Vector3(dx * lean, h, dz * lean)
		var n := Vector3(dx, 0.35, dz).normalized()
		for tri in [[p0, p1, p2], [p0, p2, p3], [p3, p2, tip]]:
			for v in tri:
				st.set_normal(n)
				st.set_color(Color.WHITE)
				st.add_vertex(v)
	var tuft_mesh := st.commit()
	tuft_mesh.surface_set_material(0, mat)

	# 水下水草（放第 4 层）
	var weed_count := 60 if handheld else 135
	var wmm := MultiMesh.new()
	wmm.transform_format = MultiMesh.TRANSFORM_3D
	wmm.use_colors = true
	wmm.mesh = tuft_mesh
	wmm.instance_count = weed_count
	var rng := RandomNumberGenerator.new()
	rng.seed = 4419
	var weed_cols := [Color("3a8052"), Color("48965d"), Color("2c6d48"), Color("5ea864")]
	var w_placed := 0
	for _i in range(weed_count * 3):
		if w_placed >= weed_count:
			break
		var wx := rng.randf_range(33.5, 50.5)
		var wz := rng.randf_range(-52.5, -29.5)
		if not _is_clear_of_structures(wx, wz, 0.4):
			continue
		var by := _bed_height_at(wx, wz)
		var max_h := maxf(0.25, (WATER_CENTER.y - 0.14) - by)
		var sc_y := minf(max_h / 0.75, rng.randf_range(0.65, 1.35))
		var sc_xz := rng.randf_range(0.75, 1.45)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc_xz, sc_y, sc_xz))
		wmm.set_instance_transform(w_placed, Transform3D(b, Vector3(wx, by - 0.03, wz)))
		wmm.set_instance_color(w_placed, weed_cols[rng.randi() % weed_cols.size()])
		w_placed += 1
	wmm.visible_instance_count = w_placed
	var winst := MultiMeshInstance3D.new()
	winst.multimesh = wmm
	winst.layers = 4
	winst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	winst.visibility_range_end = 68.0
	add_child(winst)

	# 池岸边破水而出的优雅细长芦苇（放第 1 层，也能倒映在水面！）
	var reed_count := 18 if handheld else 44
	var rmm := MultiMesh.new()
	rmm.transform_format = MultiMesh.TRANSFORM_3D
	rmm.use_colors = true
	rmm.mesh = tuft_mesh
	rmm.instance_count = reed_count
	var reed_cols := [Color("648c44"), Color("789e4c"), Color("a49658")]
	var r_placed := 0
	for _i in range(reed_count * 3):
		if r_placed >= reed_count:
			break
		var side := rng.randi() % 4
		var wx: float
		var wz: float
		if side == 0:
			wx = rng.randf_range(33.2, 33.9)
			wz = rng.randf_range(-52.5, -29.5)
		elif side == 1:
			wx = rng.randf_range(50.1, 50.8)
			wz = rng.randf_range(-52.5, -29.5)
		elif side == 2:
			wx = rng.randf_range(33.5, 50.5)
			wz = rng.randf_range(-52.8, -52.0)
		else:
			wx = rng.randf_range(33.5, 50.5)
			wz = rng.randf_range(-29.9, -29.2)
		if not _is_clear_of_structures(wx, wz, 0.5):
			continue
		var sc := rng.randf_range(1.1, 1.85)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc * 0.85, sc, sc * 0.85))
		rmm.set_instance_transform(r_placed, Transform3D(b, Vector3(wx, WATER_CENTER.y - 0.25, wz)))
		rmm.set_instance_color(r_placed, reed_cols[rng.randi() % reed_cols.size()])
		r_placed += 1
	rmm.visible_instance_count = r_placed
	var rinst := MultiMeshInstance3D.new()
	rinst.multimesh = rmm
	rinst.layers = 1
	rinst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rinst.visibility_range_end = 78.0
	add_child(rinst)

func _build_koi_mesh() -> ArrayMesh:
	# 精致 3D 锦鲤网格（流线纺锤体 + 背鳍 + 舒展飘逸双叉尾鳍，本地 -Z 为鱼头、+Z 为鱼尾）
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [
		[-0.32, 0.004, 0.004],
		[-0.24, 0.056, 0.052],
		[-0.12, 0.078, 0.074],
		[0.02, 0.068, 0.066],
		[0.16, 0.042, 0.046],
		[0.26, 0.016, 0.024],
		[0.32, 0.003, 0.008],
	]
	var segs := 10
	for j in range(rings.size() - 1):
		var r0: Array = rings[j]
		var r1: Array = rings[j + 1]
		for i in range(segs):
			var a0 := float(i) * TAU / float(segs)
			var a1 := float(i + 1) * TAU / float(segs)
			var p00 := Vector3(cos(a0) * r0[1], sin(a0) * r0[2], r0[0])
			var p10 := Vector3(cos(a1) * r0[1], sin(a1) * r0[2], r0[0])
			var p11 := Vector3(cos(a1) * r1[1], sin(a1) * r1[2], r1[0])
			var p01 := Vector3(cos(a0) * r1[1], sin(a0) * r1[2], r1[0])
			for v in [p00, p10, p11, p00, p11, p01]:
				st.set_color(Color.WHITE)
				st.add_vertex(v)
	# 舒展飘逸尾鳍（沿 +Z 伸展）
	var tail_tris := [
		[Vector3(0, 0.01, 0.28), Vector3(0.01, 0.095, 0.46), Vector3(-0.01, 0.0, 0.41)],
		[Vector3(0, -0.01, 0.28), Vector3(-0.01, 0.0, 0.41), Vector3(0.01, -0.09, 0.46)],
		# 背鳍与胸鳍
		[Vector3(0, 0.068, -0.08), Vector3(0, 0.135, 0.08), Vector3(0, 0.045, 0.14)],
		[Vector3(0.065, -0.02, -0.10), Vector3(0.165, -0.035, 0.02), Vector3(0.055, -0.02, 0.04)],
		[Vector3(-0.065, -0.02, -0.10), Vector3(-0.055, -0.02, 0.04), Vector3(-0.165, -0.035, 0.02)],
	]
	for tri in tail_tris:
		for v in tri:
			st.set_color(Color(1.0, 0.96, 0.90))
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func _build_koi_fish(handheld: bool) -> void:
	# 20 条 3D 锦鲤（顶点着色器做真实 S 形摆尾游动 + 斑纹花色！）
	var koi_sh := Shader.new()
	koi_sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform float water_time = 0.0;
varying vec3 base_c;
varying float body_z;
void vertex() {
	base_c = COLOR.rgb;
	body_z = VERTEX.z;
	float phase = float(INSTANCE_ID) * 2.17;
	float tail_w = clamp((VERTEX.z + 0.28) * 1.45, 0.0, 1.0);
	VERTEX.x += sin(water_time * 7.2 + phase - VERTEX.z * 8.5) * 0.075 * tail_w * tail_w;
}
void fragment() {
	// 红白锦鲤斑纹点缀
	float spot = smoothstep(0.15, 0.35, sin(body_z * 14.0 + 0.8) * cos(NORMAL.x * 3.0));
	vec3 col = mix(base_c, vec3(0.98, 0.96, 0.92), spot * 0.35);
	ALBEDO = col;
	EMISSION = col * 0.18;
	ROUGHNESS = 0.35;
}
"""
	_koi_mat = ShaderMaterial.new()
	_koi_mat.shader = koi_sh

	var mesh := _build_koi_mesh()
	mesh.surface_set_material(0, _koi_mat)

	var count := 10 if handheld else 22
	_koi_mm = MultiMesh.new()
	_koi_mm.transform_format = MultiMesh.TRANSFORM_3D
	_koi_mm.use_colors = true
	_koi_mm.mesh = mesh
	_koi_mm.instance_count = count

	var rng := RandomNumberGenerator.new()
	rng.seed = 202699
	var koi_colors := [
		Color("ff5a2a"), # 丹顶红鲤
		Color("ff8c24"), # 橘红锦鲤
		Color("ffd248"), # 黄金鲤
		Color("ff6c3e"), # 朱砂锦鲤
		Color("fff4e4"), # 白金鲤
	]
	# 避开南北双桥和居中亭子，在池塘四象限自然分配游动轨道
	var zones := [
		[36.5, -34.5, 2.4, 4.0],
		[36.5, -47.5, 2.4, 4.0],
		[47.5, -34.5, 2.4, 4.0],
		[47.5, -47.5, 2.4, 4.0],
	]
	_koi_data.clear()
	for i in range(count):
		var zn: Array = zones[i % zones.size()]
		var sc := rng.randf_range(0.95, 1.55)
		_koi_data.append({
			"cx": float(zn[0]) + rng.randf_range(-0.6, 0.6),
			"cz": float(zn[1]) + rng.randf_range(-0.6, 0.6),
			"rx": float(zn[2]) * rng.randf_range(0.55, 0.95),
			"rz": float(zn[3]) * rng.randf_range(0.55, 0.95),
			"y": WATER_CENTER.y - rng.randf_range(0.24, 0.56),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.28, 0.48) * (1.0 if i % 2 == 0 else -1.0),
			"scale": sc,
			"wobble": rng.randf_range(0.3, 0.8),
		})
		_koi_mm.set_instance_color(i, koi_colors[i % koi_colors.size()])

	var inst := MultiMeshInstance3D.new()
	inst.multimesh = _koi_mm
	inst.layers = 4
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.visibility_range_end = 68.0
	add_child(inst)
	_update_koi(0.0)

func _update_koi(t: float) -> void:
	if _koi_mm == null:
		return
	for i in range(_koi_data.size()):
		var k: Dictionary = _koi_data[i]
		var a: float = float(k["phase"]) + t * float(k["speed"])
		var rx: float = float(k["rx"])
		var rz: float = float(k["rz"])
		var w: float = float(k["wobble"])
		var px: float = float(k["cx"]) + rx * cos(a) + sin(a * 2.0) * w * 0.35
		var pz: float = float(k["cz"]) + rz * sin(a)
		var vx: float = (-rx * sin(a) + cos(a * 2.0) * w * 0.7) * float(k["speed"])
		var vz: float = (rz * cos(a)) * float(k["speed"])
		var py: float = float(k["y"]) + sin(t * 1.1 + float(k["phase"])) * 0.04
		var yaw := atan2(-vx, -vz)
		var b := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * float(k["scale"]))
		_koi_mm.set_instance_transform(i, Transform3D(b, Vector3(px, py, pz)))

func _build_lilypad_mesh() -> ArrayMesh:
	# 精致 3D 写实荷叶：真实 V 型缺口 + 24 边圆润轮廓 + 叶心微凹 + 轻微波浪叶缘 + 放射状叶脉色差
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 48
	var start_a := 0.24 # 留出自然 V 型缺口（约 27 度）
	var end_a := TAU - 0.24
	var center_pt := Vector3(0.0, -0.012, 0.0)
	var col_center := Color("75994e")
	var col_mid := Color("478244")
	var col_edge := Color("2c6435")

	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a0 := lerpf(start_a, end_a, t0)
		var a1 := lerpf(start_a, end_a, t1)
		var r0 := 0.44 + 0.025 * sin(a0 * 5.0)
		var r1 := 0.44 + 0.025 * sin(a1 * 5.0)
		var y0 := 0.018 + 0.010 * sin(a0 * 6.0)
		var y1 := 0.018 + 0.010 * sin(a1 * 6.0)
		var m0 := Vector3(cos(a0) * r0 * 0.55, 0.002, sin(a0) * r0 * 0.55)
		var m1 := Vector3(cos(a1) * r1 * 0.55, 0.002, sin(a1) * r1 * 0.55)
		var e0 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
		var e1 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
		# 内圈（叶心到叶中）
		for v_c in [[center_pt, col_center], [m0, col_mid], [m1, col_mid]]:
			var local: Vector3 = v_c[0]
			var azimuth := atan2(local.z,local.x)
			var slope := sin(azimuth*16.)*.12
			st.set_normal(Vector3(-local.x*.27+slope*sin(azimuth),1.,-local.z*.27-slope*cos(azimuth)).normalized())
			st.set_uv(Vector2(local.x,local.z))
			st.set_color(v_c[1])
			st.add_vertex(v_c[0])
		# 外圈（叶中到微翘叶缘）
		for v_c in [[m0, col_mid], [e0, col_edge], [e1, col_edge], [m0, col_mid], [e1, col_edge], [m1, col_mid]]:
			var local: Vector3 = v_c[0]
			var azimuth := atan2(local.z,local.x)
			var slope := sin(azimuth*16.)*.12
			st.set_normal(Vector3(-local.x*.27+slope*sin(azimuth),1.,-local.z*.27-slope*cos(azimuth)).normalized())
			st.set_uv(Vector2(local.x,local.z))
			st.set_color(v_c[1])
			st.add_vertex(v_c[0])
	return st.commit()

func _build_lotus_flower_mesh() -> ArrayMesh:
	# 精致 3D 双层 14 瓣盛开莲花 + 金黄莲蓬花蕊 + 水下嫩绿细长莲茎
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col_base := Color("fff5f8")
	var col_tip := Color("ff8ab4")
	var col_core := Color("ffd654")
	var col_stem := Color("428044")

	# 外层 8 片舒展花瓣 + 内层 6 片微拢花瓣
	for layer in range(2):
		var petals := 8 if layer == 0 else 6
		var tilt := 0.52 if layer == 0 else 0.96
		var plen := 0.24 if layer == 0 else 0.18
		var pwid := 0.085 if layer == 0 else 0.068
		var y_off := 0.02 if layer == 0 else 0.04
		for p in range(petals):
			var a := float(p) * TAU / float(petals) + float(layer) * 0.38
			var dir := Vector3(cos(a), 0.0, sin(a))
			var side := Vector3(-sin(a), 0.0, cos(a))
			var b0 := dir * 0.03 + Vector3(0, y_off, 0)
			var mid_l := dir * (plen * 0.55 * cos(tilt)) - side * pwid + Vector3(0, y_off + plen * 0.55 * sin(tilt), 0)
			var mid_r := dir * (plen * 0.55 * cos(tilt)) + side * pwid + Vector3(0, y_off + plen * 0.55 * sin(tilt), 0)
			var tip := dir * (plen * cos(tilt * 0.85)) + Vector3(0, y_off + plen * sin(tilt * 1.05), 0)
			var n := (dir * 0.35 + Vector3.UP * 0.9).normalized()
			for vc in [[b0, col_base], [mid_l, col_base.lerp(col_tip, 0.45)], [mid_r, col_base.lerp(col_tip, 0.45)],
			           [mid_l, col_base.lerp(col_tip, 0.45)], [tip, col_tip], [mid_r, col_base.lerp(col_tip, 0.45)]]:
				st.set_normal(n)
				st.set_color(vc[1])
				st.add_vertex(vc[0])

	# 金黄花蕊中心（八棱台）
	for i in range(8):
		var a0 := float(i) * TAU / 8.0
		var a1 := float(i + 1) * TAU / 8.0
		var c_top := Vector3(0, 0.095, 0)
		var r0 := Vector3(cos(a0) * 0.055, 0.068, sin(a0) * 0.055)
		var r1 := Vector3(cos(a1) * 0.055, 0.068, sin(a1) * 0.055)
		for v in [c_top, r0, r1]:
			st.set_normal(Vector3.UP)
			st.set_color(col_core)
			st.add_vertex(v)

	# 细长水下莲茎（直伸入水下 0.7m）
	for i in range(4):
		var a0 := float(i) * TAU / 4.0
		var a1 := float(i + 1) * TAU / 4.0
		var p0 := Vector3(cos(a0) * 0.016, 0.02, sin(a0) * 0.016)
		var p1 := Vector3(cos(a1) * 0.016, 0.02, sin(a1) * 0.016)
		var p2 := Vector3(cos(a1) * 0.016, -0.68, sin(a1) * 0.016)
		var p3 := Vector3(cos(a0) * 0.016, -0.68, sin(a0) * 0.016)
		var n := Vector3(cos(a0 + 0.78), 0.0, sin(a0 + 0.78))
		for v in [p0, p1, p2, p0, p2, p3]:
			st.set_normal(n)
			st.set_color(col_stem)
			st.add_vertex(v)

	return st.commit()

func _build_lotuses(handheld: bool) -> void:
	var pad_mat := ShaderMaterial.new()
	var vein_shader := Shader.new()
	vein_shader.code = """
shader_type spatial;
render_mode cull_disabled;
void fragment(){
	float d=length(UV);
	float a=atan(UV.y,UV.x)*2.54648;
	float v=abs(fract(a+.5)-.5)*d;
	float rib=1.-smoothstep(.0008,.003+fwidth(v),v);
	float branch=sin(d*231.+abs(fract(a+.5)-.5)*18.);
	float fade=1.-smoothstep(3.,11.,length(VERTEX));
	ALBEDO=COLOR.rgb*(1.+.035*branch*fade)+vec3(.071,.081,.018)*rib*fade;
	ROUGHNESS=.54;
	SPECULAR=.27;
}
"""
	pad_mat.shader=vein_shader

	var flower_mat := StandardMaterial3D.new()
	flower_mat.vertex_color_use_as_albedo = true
	flower_mat.vertex_color_is_srgb = true
	flower_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	flower_mat.roughness = 0.55

	var pad_mesh := _build_lilypad_mesh()
	pad_mesh.surface_set_material(0, pad_mat)
	var flower_mesh := _build_lotus_flower_mesh()
	flower_mesh.surface_set_material(0, flower_mat)

	var pad_count := 55 if handheld else 110
	var flower_count := 18 if handheld else 34

	var pmm := MultiMesh.new()
	pmm.transform_format = MultiMesh.TRANSFORM_3D
	pmm.use_colors = true
	pmm.mesh = pad_mesh
	pmm.instance_count = pad_count

	var fmm := MultiMesh.new()
	fmm.transform_format = MultiMesh.TRANSFORM_3D
	fmm.mesh = flower_mesh
	fmm.instance_count = flower_count

	var rng := RandomNumberGenerator.new()
	rng.seed = 202655
	var pad_tints := [Color("e6f8d2"), Color("c8eea8"), Color("b2e298"), Color("f0fae0")]

	# 沿缩湖后的荷塘四象限自然形成 8 组荷叶簇（避开南北双桥、居中亭基座和小木船停泊位）
	var clusters := [
		Vector2(35.8, -32.2), Vector2(35.6, -41.0), Vector2(36.0, -49.5),
		Vector2(48.0, -32.2), Vector2(48.2, -41.0), Vector2(47.8, -49.5),
		Vector2(37.6, -46.8), Vector2(46.6, -35.8),
	]
	var p_idx := 0
	var f_idx := 0
	for _i in range(pad_count * 4):
		if p_idx >= pad_count:
			break
		var cl: Vector2 = clusters[rng.randi() % clusters.size()]
		var wx := cl.x + rng.randf_range(-2.8, 2.8)
		var wz := cl.y + rng.randf_range(-2.8, 2.8)
		if wx < 33.5 or wx > 50.5 or wz < -52.4 or wz > -29.6:
			continue
		if not _is_clear_of_structures(wx, wz, 0.55):
			continue
		# 给治愈系小木船留出开阔水面
		if Vector2(wx - 36.6, wz + 35.0).length() < 2.4:
			continue
		var sc := rng.randf_range(0.68, 1.38)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, 1.0, sc))
		pmm.set_instance_transform(p_idx, Transform3D(b, Vector3(wx, WATER_CENTER.y + 0.018, wz)))
		pmm.set_instance_color(p_idx, pad_tints[rng.randi() % pad_tints.size()])
		p_idx += 1
		if f_idx < flower_count and rng.randf() < 0.34:
			var fsc := rng.randf_range(0.85, 1.35)
			var fb := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * fsc)
			fmm.set_instance_transform(f_idx, Transform3D(fb, Vector3(wx + rng.randf_range(-0.18, 0.18), WATER_CENTER.y + 0.025, wz + rng.randf_range(-0.18, 0.18))))
			f_idx += 1

	pmm.visible_instance_count = p_idx
	fmm.visible_instance_count = f_idx

	var pinst := MultiMeshInstance3D.new()
	pinst.multimesh = pmm
	pinst.layers = 1
	pinst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pinst.visibility_range_end = 90.0
	add_child(pinst)

	var finst := MultiMeshInstance3D.new()
	finst.multimesh = fmm
	finst.layers = 1
	finst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	finst.visibility_range_end = 90.0
	add_child(finst)

func _build_wooden_boat() -> void:
	# 治愈系红白小木船彩蛋：轻漂在湖心亭小桥西侧水面（完全不挡小桥通行，黄昏自动亮起船头暖灯）
	_boat_node = Node3D.new()
	_boat_node.position = Vector3(36.6, WATER_CENTER.y + 0.02, -35.0)
	_boat_node.rotation.y = 0.58
	add_child(_boat_node)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var red_wood := Color("b84436")
	var white_trim := Color("f5efe2")
	var warm_oak := Color("c68c58")
	var dark_oak := Color("8b5a34")

	# 船体分段截面（从船尾 -1.15 到船头 +1.25）
	var secs := [
		[-1.15, 0.42, 0.52, 0.24],
		[-0.65, 0.58, 0.72, 0.28],
		[0.05, 0.62, 0.76, 0.30],
		[0.72, 0.44, 0.58, 0.32],
		[1.25, 0.03, 0.06, 0.38],
	]
	for i in range(secs.size() - 1):
		var s0: Array = secs[i]
		var s1: Array = secs[i + 1]
		# 船底板
		var b00 := Vector3(-s0[1], -0.05, s0[0])
		var b10 := Vector3(s0[1], -0.05, s0[0])
		var b11 := Vector3(s1[1], -0.05, s1[0])
		var b01 := Vector3(-s1[1], -0.05, s1[0])
		for v in [b00, b10, b11, b00, b11, b01]:
			st.set_color(dark_oak)
			st.add_vertex(v)
		# 左右船舷（红白拼接）
		for side in [-1.0, 1.0]:
			var p_b0 := Vector3(side * s0[1], -0.05, s0[0])
			var p_b1 := Vector3(side * s1[1], -0.05, s1[0])
			var p_m0 := Vector3(side * lerpf(s0[1], s0[2], 0.65), s0[3] * 0.62, s0[0])
			var p_m1 := Vector3(side * lerpf(s1[1], s1[2], 0.65), s1[3] * 0.62, s1[0])
			var p_t0 := Vector3(side * s0[2], s0[3], s0[0])
			var p_t1 := Vector3(side * s1[2], s1[3], s1[0])
			var tris_low := [p_b0, p_b1, p_m1, p_b0, p_m1, p_m0] if side > 0 else [p_b0, p_m1, p_b1, p_b0, p_m0, p_m1]
			var tris_hi := [p_m0, p_m1, p_t1, p_m0, p_t1, p_t0] if side > 0 else [p_m0, p_t1, p_m1, p_m0, p_t0, p_t1]
			for v in tris_low:
				st.set_color(red_wood)
				st.add_vertex(v)
			for v in tris_hi:
				st.set_color(white_trim)
				st.add_vertex(v)
	# 船尾封板
	var sb0 := Vector3(-0.42, -0.05, -1.15)
	var sb1 := Vector3(0.42, -0.05, -1.15)
	var st1 := Vector3(0.52, 0.24, -1.15)
	var st0 := Vector3(-0.52, 0.24, -1.15)
	for v in [sb0, st1, sb1, sb0, st0, st1]:
		st.set_color(red_wood)
		st.add_vertex(v)
	st.generate_normals()

	var hull_mat := StandardMaterial3D.new()
	hull_mat.vertex_color_use_as_albedo = true
	hull_mat.vertex_color_is_srgb = true
	hull_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	hull_mat.roughness = 0.78

	var hull_mi := MeshInstance3D.new()
	hull_mi.mesh = st.commit()
	hull_mi.material_override = hull_mat
	hull_mi.layers = 1
	_boat_node.add_child(hull_mi)

	# 两条木座板 + 斜放船桨
	var oak_mat := StandardMaterial3D.new()
	oak_mat.albedo_color = warm_oak
	oak_mat.roughness = 0.80
	for seat_z in [-0.48, 0.28]:
		var sbox := BoxMesh.new()
		sbox.size = Vector3(1.18 if seat_z > 0.0 else 1.06, 0.045, 0.24)
		var smi := MeshInstance3D.new()
		smi.mesh = sbox
		smi.material_override = oak_mat
		smi.position = Vector3(0, 0.16, seat_z)
		smi.layers = 1
		_boat_node.add_child(smi)
	var oar := BoxMesh.new()
	oar.size = Vector3(0.05, 0.035, 1.75)
	var omi := MeshInstance3D.new()
	omi.mesh = oar
	omi.material_override = oak_mat
	omi.position = Vector3(0.24, 0.22, -0.05)
	omi.rotation = Vector3(0.04, 0.18, 0.0)
	omi.layers = 1
	_boat_node.add_child(omi)

	# 船头治愈暖黄小提灯（黄昏自动亮起并照亮水面！）
	var lamp := MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = 0.065
	lm.bottom_radius = 0.075
	lm.height = 0.16
	lamp.mesh = lm
	_boat_lamp_mat = StandardMaterial3D.new()
	_boat_lamp_mat.albedo_color = Color("fff0c2")
	_boat_lamp_mat.emission_enabled = true
	_boat_lamp_mat.emission = Color("ffba52")
	_boat_lamp_mat.emission_energy_multiplier = 0.35
	lamp.material_override = _boat_lamp_mat
	lamp.position = Vector3(0.0, 0.44, 1.08)
	lamp.layers = 1
	_boat_node.add_child(lamp)

	if not _handheld:
		_boat_light = OmniLight3D.new()
		_boat_light.position = Vector3(0.0, 0.56, 1.08)
		_boat_light.light_color = Color("ffc466")
		_boat_light.light_energy = 0.0
		_boat_light.omni_range = 6.5
		_boat_light.distance_fade_enabled = true
		_boat_light.distance_fade_begin = 28.0
		_boat_light.distance_fade_length = 8.0
		_boat_node.add_child(_boat_light)

func _build_ripple_normal_map() -> ImageTexture:
	var n := 128
	var raw := PackedByteArray()
	raw.resize(n * n * 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 202603
	var w_px := PackedFloat32Array()
	var w_qy := PackedFloat32Array()
	var w_ph := PackedFloat32Array()
	for _i in range(12):
		w_px.append(float(rng.randi_range(1, 18)))
		w_qy.append(float(rng.randi_range(1, 24)))
		w_ph.append(rng.randf() * TAU)
	var w_step := TAU / float(n)
	var idx := 0
	for y in range(n):
		var fy := float(y) * w_step
		for x in range(n):
			var fx := float(x) * w_step
			var u := 0.0
			var v := 0.0
			for k in range(12):
				var px := w_px[k]
				var qy := w_qy[k]
				var ph := w_ph[k]
				u += sin(fx * px + fy * qy + ph)
				v += cos(fx * qy - fy * px + ph)
			raw[idx] = clampi(int(128.0 + u * 6.8), 0, 255)
			raw[idx + 1] = clampi(int(128.0 + v * 7.6), 0, 255)
			raw[idx + 2] = 252
			idx += 3
	var img := Image.create_from_data(n, n, false, Image.FORMAT_RGB8, raw)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func set_lighting(sv: float, sun_to_sky: Vector3) -> void:
	if water_mat:
		water_mat.set_shader_parameter("sunset", sv)
		water_mat.set_shader_parameter("sun_dir", sun_to_sky)
	for m in _caustics_mats:
		m.set_shader_parameter("sunset", sv)
	for m in _sway_mats:
		m.set_shader_parameter("sunset", sv)
	if _boat_lamp_mat:
		_boat_lamp_mat.emission_energy_multiplier = lerpf(.35,2.4,sv)
	if _boat_light:
		_boat_light.light_energy = 1.65*sv

func update(t: float, main_cam: Camera3D, is_paused: bool = false) -> void:
	if water_mat == null or main_cam == null:
		return
	water_mat.set_shader_parameter("water_time", t)
	for m in _caustics_mats:
		m.set_shader_parameter("water_time", t)
	for m in _sway_mats:
		m.set_shader_parameter("water_time", t)
	if _koi_mat:
		_koi_mat.set_shader_parameter("water_time", t)

	var cam_pos := main_cam.global_position
	var flat_dist := Vector2(cam_pos.x - WATER_CENTER.x, cam_pos.z - WATER_CENTER.z).length()
	if not is_paused and flat_dist < 85.0:
		_update_koi(t)
		if _boat_node:
			_boat_node.position.y = WATER_CENTER.y + 0.02 + sin(t * 1.45) * 0.022
			_boat_node.rotation.x = sin(t * 1.15) * 0.028
			_boat_node.rotation.z = cos(t * 1.32) * 0.035

	var max_dist := 62.0 if _handheld else 108.0
	var need_reflect := (not is_paused) and flat_dist < max_dist and cam_pos.y > WATER_CENTER.y + 0.05
	if not need_reflect:
		if _active:
			_active = false
			reflect_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			water_mat.set_shader_parameter("has_reflection", 0.0)
		return
	if not _active:
		_active = true
		reflect_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		water_mat.set_shader_parameter("has_reflection", 1.0)

	var wy := WATER_CENTER.y
	var rpos := Vector3(cam_pos.x, 2.0 * wy - cam_pos.y, cam_pos.z)
	var fwd := -main_cam.global_basis.z
	var rfwd := Vector3(fwd.x, -fwd.y, fwd.z).normalized()
	if absf(rfwd.y) > 0.98:
		rfwd = Vector3(rfwd.x, signf(rfwd.y) * 0.98, rfwd.z).normalized()
	reflect_cam.fov = main_cam.fov
	reflect_cam.look_at_from_position(rpos, rpos + rfwd * 10.0, Vector3.UP)

	var vp_mat: Projection = reflect_cam.get_camera_projection() * Projection(reflect_cam.global_transform.affine_inverse())
	water_mat.set_shader_parameter("reflect_vp", vp_mat)
