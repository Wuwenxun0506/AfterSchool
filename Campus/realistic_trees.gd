extends Node3D

# 1. 写实 3D 校园树木：共享树皮法线 + 中国校园标志性底部石灰刷白树干 + 个体树冠深浅/秋黄/粉樱自然色差 + 树底柔和圆荫
# 2. 按校园 4 个地理区块分片铺设 3D 动态微风草丛、野花与灌木（开启真实视锥剔除与距离裁剪）
# 3. PC 端附带零 CPU 开销飘落樱花瓣与金色光斑，以及湖心亭上空优雅盘旋滑翔的 5 只校园白鸟

var _shared_bark_albedo: ImageTexture = null
var _shared_bark_normal: ImageTexture = null
var _shared_bark_shader: Shader = null
var _shared_leaf_shader: Shader = null
var _shared_foliage_shader: Shader = null
var _shared_mote_shader: Shader = null

var leaf_mats: Array[ShaderMaterial] = []
var wind_foliage_mats: Array[ShaderMaterial] = []
var ambient_mote_mats: Array[ShaderMaterial] = []
var ambient_mote_nodes: Array[MultiMeshInstance3D] = []
var birds: Array = []

func setup(tree_list: Array, handheld: bool) -> void:
	setup_trees(tree_list, handheld)
	setup_lakeside_willows_and_cherries(handheld)
	setup_3d_flower_beds(handheld)
	setup_west_wc_signboard()
	setup_foliage(handheld)
	if not handheld:
		setup_ambient_motes()
		setup_lake_birds()

func _ensure_bark_textures() -> void:
	if _shared_bark_albedo != null:
		return
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.06
	noise.fractal_octaves = 4
	var albedo_img: Image = noise.get_seamless_image(256, 256, false, false)
	var normal_img: Image = albedo_img.duplicate()
	normal_img.bump_map_to_normal_map(5.5)
	albedo_img.generate_mipmaps()
	normal_img.generate_mipmaps()
	_shared_bark_albedo = ImageTexture.create_from_image(albedo_img)
	_shared_bark_normal = ImageTexture.create_from_image(normal_img)

func _get_bark_shader() -> Shader:
	if _shared_bark_shader != null:
		return _shared_bark_shader
	_shared_bark_shader = Shader.new()
	_shared_bark_shader.code = """
shader_type spatial;
uniform sampler2D bark_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bark_norm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 base_col : source_color = vec3(0.42, 0.31, 0.24);
varying float world_y;
void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	vec2 uv = UV * vec2(4.0, 1.3);
	vec3 btex = texture(bark_tex, uv).rgb;
	vec3 bark = base_col * (0.72 + 0.52 * btex.r);
	// 中国高中校园灵魂细节：树干底部 1.05m 自然刷白石灰漆（带自然斑驳边缘过渡）
	float lime_noise = (btex.r - 0.5) * 0.14;
	float lime_mask = 1.0 - smoothstep(0.95 + lime_noise, 1.16 + lime_noise, world_y);
	vec3 lime_col = vec3(0.86, 0.85, 0.81) * (0.86 + 0.22 * btex.r);
	// 树根接地处极轻自然泥土压暗
	float root_ao = mix(0.76, 1.0, smoothstep(0.0, 0.25, world_y));
	ALBEDO = mix(bark, lime_col, lime_mask * 0.92) * root_ao;
	NORMAL_MAP = texture(bark_norm, uv).rgb;
	NORMAL_MAP_DEPTH = 1.15;
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
}
"""
	return _shared_bark_shader

func make_bark_material(base_col: Color) -> ShaderMaterial:
	_ensure_bark_textures()
	var sm := ShaderMaterial.new()
	sm.shader = _get_bark_shader()
	sm.set_shader_parameter("bark_tex", _shared_bark_albedo)
	sm.set_shader_parameter("bark_norm", _shared_bark_normal)
	sm.set_shader_parameter("base_col", base_col)
	return sm

func _get_leaf_shader() -> Shader:
	if _shared_leaf_shader != null:
		return _shared_leaf_shader
	_shared_leaf_shader = Shader.new()
	_shared_leaf_shader.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap;
uniform vec3 col_top : source_color = vec3(0.48, 0.72, 0.28);
uniform vec3 col_bot : source_color = vec3(0.18, 0.34, 0.14);
uniform float wind_time = 0.0;
uniform float sunset = 0.0;
varying float h_grad;
varying vec3 inst_tint;
void vertex(){
 h_grad=clamp((VERTEX.y-1.6)*0.22,0.0,1.0);
 inst_tint=COLOR.rgb;
 vec3 w=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
 float gust=sin(wind_time*1.55+w.x*0.32+w.z*0.26+VERTEX.y*0.58);
 float flutter=sin(wind_time*3.4+w.x*1.1+VERTEX.z*2.3)*0.012;
 float sway=(gust*0.046+flutter)*h_grad;
 VERTEX.x+=sway;
 VERTEX.z+=sway*0.62;
}
void fragment(){
 vec4 t=texture(leaf_tex,UV);
 ALPHA=t.a;
 ALPHA_SCISSOR_THRESHOLD=0.45;
 float lum=dot(t.rgb,vec3(0.3,0.59,0.11));
 float up=clamp(NORMAL.y*0.5+0.5,0.0,1.0);
 float shade=clamp(mix(h_grad,up,0.45),0.0,1.0);
 vec3 tint=mix(col_bot,col_top,shade)*inst_tint;
 vec3 dusk_tint=mix(vec3(0.86,0.88,1.04),vec3(1.10,0.92,0.78),shade);
 tint*=mix(vec3(1.0),dusk_tint,sunset*0.70);
 ALBEDO=tint*(0.64+0.68*lum);
 ROUGHNESS=0.82;
 SPECULAR=0.16;
}
void light(){
 float ndl=dot(NORMAL,LIGHT);
 float wrap=clamp((ndl+0.45)/1.45,0.0,1.0);
 vec3 shade_col=mix(vec3(0.92,0.96,1.02),vec3(0.90,0.92,1.04),sunset);
 vec3 lit_col=mix(vec3(1.03,1.02,0.97),vec3(1.08,0.96,0.86),sunset);
 DIFFUSE_LIGHT+=LIGHT_COLOR*mix(shade_col,lit_col,wrap)*ATTENUATION*wrap/PI;
 float back=pow(clamp(dot(VIEW,-LIGHT),0.0,1.0),3.2)*clamp(0.45+0.55*h_grad,0.0,1.0);
 vec3 sss_tint=mix(col_top*vec3(1.12,1.15,0.82),col_top*vec3(1.22,0.96,0.72),sunset);
 DIFFUSE_LIGHT+=LIGHT_COLOR*sss_tint*ATTENUATION*back*0.28;
}
"""
	return _shared_leaf_shader

func _get_foliage_shader() -> Shader:
	if _shared_foliage_shader != null:
		return _shared_foliage_shader
	_shared_foliage_shader = Shader.new()
	_shared_foliage_shader.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec3 tint_col : source_color = vec3(0.58, 0.79, 0.40);
uniform float wind_time = 0.0;
uniform float sunset = 0.0;
varying float blade_h;
void vertex(){
 blade_h=clamp(VERTEX.y*1.25,0.0,1.0);
 vec3 w=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
 float wv=sin(wind_time*2.15+w.x*0.42+w.z*0.36)*0.048*blade_h*blade_h;
 VERTEX.x+=wv;
 VERTEX.z+=wv*0.55;
}
void fragment(){
 vec4 t=texture(albedo_tex,UV);
 ALPHA=t.a;
 ALPHA_SCISSOR_THRESHOLD=0.45;
 vec3 c=t.rgb*tint_col;
 c*=mix(0.76,1.08,blade_h);
 c*=mix(vec3(1.0),vec3(1.06,0.93,0.84),sunset*0.55);
 ALBEDO=c;
 ROUGHNESS=0.86;
 SPECULAR=0.12;
}
"""
	return _shared_foliage_shader

func make_leaf_material(tex_path: String, light_col: Color, shadow_col: Color) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _get_leaf_shader()
	sm.set_shader_parameter("leaf_tex", load(tex_path))
	sm.set_shader_parameter("col_top", light_col)
	sm.set_shader_parameter("col_bot", shadow_col)
	leaf_mats.append(sm)
	return sm

func _build_tree_shadow_tex() -> ImageTexture:
	# 柔和径向渐变树底接地树荫圆盘（1 次 Draw Call 渲染全校大树树荫，落地感拉满）
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var half := float(s) * 0.5
	for y in range(s):
		for x in range(s):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - smoothstep(0.15, 0.96, r), 0.0, 1.0)
			img.set_pixel(x, y, Color(0.08, 0.14, 0.07, a * a * 0.42))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func setup_trees(tree_list: Array, handheld: bool) -> void:
	if tree_list.is_empty():
		return
	var specs := [
		["res://assets/trees/NormalTree_1.fbx", 6.87, Color("6c503c"), "res://assets/trees/NormalTree_Leaves.png", Color("76b848"), Color("2f5a24")],
		["res://assets/trees/NormalTree_3.fbx", 5.28, Color("735640"), "res://assets/trees/NormalTree_Leaves.png", Color("64a640"), Color("274f20")],
		["res://assets/trees/MapleTree_1.fbx", 6.64, Color("684b3c"), "res://assets/trees/MapleTree_Leaves_BW.png", Color("ffb5ca"), Color("ae5672")],
		["res://assets/trees/PineTree_1.fbx", 4.50, Color("5c4434"), "res://assets/trees/PineTree_Leaves.png", Color("4e8c46"), Color("1d3f22")],
	]
	var buckets := [[], [], [], []]
	var color_buckets := [[], [], [], []]
	var shadow_xforms: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 202607

	for t in tree_list:
		var tx: float = float(t[0])
		var tz: float = float(t[1])
		var th: float = float(t[2]) if t.size() > 2 else 7.0
		var is_pink: bool = (int(t[3]) == 1) if t.size() > 3 else false
		var lift: float = float(t[5]) if t.size() > 5 else 0.0
		var idx: int = 0
		if is_pink:
			idx = 2
		elif tx < -125.0 or (absf(tx) > 85.0 and rng.randf() < 0.45):
			idx = 3
		else:
			idx = 0 if rng.randf() < 0.55 else 1
		var rot_y := rng.randf_range(0.0, TAU)
		var base_h: float = specs[idx][1]
		var sy := ((th + lift) * 1.06) / base_h
		var sxz := sy * rng.randf_range(0.92, 1.12)
		var b := Basis(Vector3.UP, rot_y).scaled(Vector3(sxz, sy, sxz))
		buckets[idx].append(Transform3D(b, Vector3(tx, -0.08, tz)))

		# 学习 swjtu-3d 给每棵树赋予丰富的自然个体色差（深翠、嫩绿、点缀暖秋金黄与浅深樱粉）
		var col := Color(1.0, 1.0, 1.0)
		if idx == 2:
			col = Color(rng.randf_range(0.94, 1.08), rng.randf_range(0.88, 1.06), rng.randf_range(0.92, 1.06))
		elif idx in [0, 1] and rng.randf() < 0.14:
			# 少量校园银杏金黄点缀，大幅提升远景校园色彩层次
			col = Color(1.38, 1.06, 0.42)
		else:
			var v := rng.randf_range(0.84, 1.14)
			col = Color(v * rng.randf_range(0.92, 1.06), v, v * rng.randf_range(0.90, 1.05))
		color_buckets[idx].append(col)

		# 收集树底柔和阴影圆盘位置（跳过湖水内部与悬挑区）
		var in_lake := tx > 30.0 and tx < 54.0 and tz > -56.0 and tz < -26.0
		if not in_lake:
			var rad := clampf(th * 0.56, 2.2, 5.2)
			shadow_xforms.append(Transform3D(Basis.from_scale(Vector3(rad, 1.0, rad)), Vector3(tx, 0.036, tz)))

	for idx in range(specs.size()):
		var xforms: Array = buckets[idx]
		if xforms.is_empty():
			continue
		var sp: Array = specs[idx]
		var packed: PackedScene = load(sp[0])
		if packed == null:
			continue
		var temp := packed.instantiate()
		var mesh := _find_mesh(temp)
		temp.free()
		if mesh == null:
			continue
		var dup: Mesh = mesh.duplicate()
		var bark_mat := make_bark_material(sp[2])
		var leaf_mat := make_leaf_material(sp[3], sp[4], sp[5])
		if dup.get_surface_count() > 0:
			dup.surface_set_material(0, bark_mat)
		if dup.get_surface_count() > 1:
			dup.surface_set_material(1, leaf_mat)

		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = dup
		mm.instance_count = xforms.size()
		var cols: Array = color_buckets[idx]
		for i in range(xforms.size()):
			mm.set_instance_transform(i, xforms[i])
			mm.set_instance_color(i, cols[i])

		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if handheld else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(inst)

	# 批量渲染全校树底柔和圆荫（1 Draw Call，免投影）
	if not shadow_xforms.is_empty():
		var sh_mat := StandardMaterial3D.new()
		sh_mat.albedo_texture = _build_tree_shadow_tex()
		sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sh_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var q := PlaneMesh.new()
		q.size = Vector2(2.0, 2.0)
		q.material = sh_mat
		var smm := MultiMesh.new()
		smm.transform_format = MultiMesh.TRANSFORM_3D
		smm.mesh = q
		smm.instance_count = shadow_xforms.size()
		for i in range(shadow_xforms.size()):
			smm.set_instance_transform(i, shadow_xforms[i])
		var sinst := MultiMeshInstance3D.new()
		sinst.multimesh = smm
		sinst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sinst.visibility_range_end = 70.0 if handheld else 120.0
		add_child(sinst)

func make_foliage_mat(tex_path: String, tint: Color, handheld: bool) -> Material:
	if handheld:
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(tex_path)
		m.albedo_color = tint
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.45
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.86
		m.metallic = 0.0
		return m
	var sm := ShaderMaterial.new()
	sm.shader = _get_foliage_shader()
	sm.set_shader_parameter("albedo_tex", load(tex_path))
	sm.set_shader_parameter("tint_col", tint)
	wind_foliage_mats.append(sm)
	return sm

func setup_foliage(handheld: bool) -> void:
	var regions := [
		[
			[-28.0, -10.2, -28.5, -19.5, 0.025, 2.2],
			[10.2, 28.0, -28.5, -19.5, 0.025, 2.2],
		],
		[
			[-44.8, -38.8, 83.5, 112.5, 0.025, 1.6],
		],
		[
			[29.8, 31.8, -59.5, -22.5, 0.026, 1.3],
			[52.2, 54.2, -59.5, -22.5, 0.026, 1.3],
			[30.2, 39.2, -59.6, -54.5, 0.026, 1.1],
			[44.8, 53.8, -59.6, -54.5, 0.026, 1.1],
			[30.2, 39.2, -27.5, -22.4, 0.026, 1.1],
			[44.8, 53.8, -27.5, -22.4, 0.026, 1.1],
		],
		[
			[-199.0, -190.5, -112.0, 26.0, 0.018, 1.8],
			[-189.0, -118.0, 27.2, 36.2, 0.018, 1.4],
			[-77.8, -68.2, 17.3, 22.1, 0.295, 1.1],
			[-77.8, -68.2, 28.9, 35.7, 0.295, 1.3],
		],
	]
	var region_weights: Array[float] = []
	var total_w := 0.0
	for reg in regions:
		var rw := 0.0
		for z in reg:
			rw += float(z[5])
		region_weights.append(rw)
		total_w += rw

	var rng := RandomNumberGenerator.new()
	rng.seed = 9527

	var grass_mat := make_foliage_mat("res://assets/foliage/Grass.png", Color("94c966"), handheld)
	var flower_mat := make_foliage_mat("res://assets/foliage/Flowers.png", Color("ffffff"), handheld)
	var bush_mat := make_foliage_mat("res://assets/foliage/Bush_Leaves.png", Color("7ab854"), handheld)

	var packs := [
		["res://assets/foliage/Grass_Large_Extruded.fbx", 380, 110, 0.85, 1.45, [grass_mat]],
		["res://assets/foliage/Grass_Small.fbx", 240, 70, 0.90, 1.45, [grass_mat]],
		["res://assets/foliage/Flower_1_Clump.fbx", 95, 28, 0.80, 1.30, [flower_mat]],
		["res://assets/foliage/Flower_2_Clump.fbx", 85, 24, 0.85, 1.30, [flower_mat]],
		["res://assets/foliage/Plant_1.fbx", 45, 16, 0.70, 1.15, [flower_mat]],
		["res://assets/foliage/Bush_Flowers.fbx", 40, 16, 0.85, 1.35, [bush_mat, flower_mat]],
	]
	var vis_range := 48.0 if handheld else 96.0

	for pk in packs:
		var total_count: int = int(pk[2]) if handheld else int(pk[1])*2
		if total_count <= 0:
			continue
		var packed: PackedScene = load(pk[0])
		if packed == null:
			continue
		var temp := packed.instantiate()
		var mesh := _find_mesh(temp)
		temp.free()
		if mesh == null:
			continue
		var dup: Mesh = mesh.duplicate()
		var mats: Array = pk[5]
		for si in range(min(dup.get_surface_count(), mats.size())):
			dup.surface_set_material(si, mats[si])

		for r_idx in range(regions.size()):
			var reg: Array = regions[r_idx]
			var rw: float = region_weights[r_idx]
			var count := maxi(1, int(round(float(total_count) * rw / total_w)))
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = dup
			mm.instance_count = count
			for i in range(count):
				var r := rng.randf() * rw
				var zn: Array = reg[0]
				for z in reg:
					r -= float(z[5])
					if r <= 0.0:
						zn = z
						break
				var px := rng.randf_range(float(zn[0]), float(zn[1]))
				var pz := rng.randf_range(float(zn[2]), float(zn[3]))
				var py := float(zn[4]) - 0.02
				var sc := rng.randf_range(float(pk[3]), float(pk[4]))
				var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc * rng.randf_range(0.85, 1.2), sc))
				mm.set_instance_transform(i, Transform3D(b, Vector3(px, py, pz)))
			var inst := MultiMeshInstance3D.new()
			inst.multimesh = mm
			inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			inst.extra_cull_margin = 2.0
			inst.visibility_range_end = vis_range
			add_child(inst)

func _get_mote_shader() -> Shader:
	if _shared_mote_shader != null:
		return _shared_mote_shader
	_shared_mote_shader = Shader.new()
	_shared_mote_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float wind_time = 0.0;
uniform vec3 day_col : source_color = vec3(1.0, 0.85, 0.90);
uniform vec3 dusk_col : source_color = vec3(1.0, 0.78, 0.65);
uniform float sunset = 0.0;
varying float alpha_v;
void vertex(){
 float seed = float(INSTANCE_ID) * 1.6180339;
 float cycle = fract(wind_time * 0.115 + fract(seed * 3.17));
 float fall_y = (0.5 - cycle) * 5.6;
 float drift_x = sin(wind_time * 0.85 + seed * 6.283) * 0.85 + cycle * 1.4;
 float drift_z = cos(wind_time * 0.72 + seed * 4.712) * 0.65;
 float ang = wind_time * 1.9 + seed * 6.283;
 float ca = cos(ang), sa = sin(ang);
 vec3 rv = vec3(VERTEX.x * ca - VERTEX.y * sa, VERTEX.x * sa + VERTEX.y * ca, VERTEX.z);
 VERTEX = rv + vec3(drift_x, fall_y, drift_z);
 alpha_v = sin(cycle * 3.1415926) * 0.68;
}
void fragment(){
 vec2 d = UV - vec2(0.5);
 float soft = 1.0 - smoothstep(0.18, 0.50, length(d));
 ALBEDO = mix(day_col, dusk_col, sunset);
 ALPHA = soft * alpha_v;
}
"""
	return _shared_mote_shader

func setup_ambient_motes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 202608
	var spots := [
		[Vector3(42.0, 3.8, -41.0), Vector3(14.0, 2.2, 15.0), Color("ffc2d8"), Color("ffbb8f"), 64, Vector2(0.15, 0.10)],
		[Vector3(0.0, 3.8, 38.0), Vector3(26.0, 2.2, 14.0), Color("fff4c8"), Color("ffd488"), 52, Vector2(0.13, 0.09)],
		[Vector3(0.0, 3.6, -24.0), Vector3(24.0, 2.0, 10.0), Color("ffd4e4"), Color("ffca99"), 48, Vector2(0.14, 0.095)],
		# 操场门口樱花广场专属漫天樱吹雪花瓣（覆盖 5 棵宽伞大樱花树区域）
		[Vector3(-84.0, 4.8, -0.75), Vector3(14.5, 2.4, 8.5), Color("ffd2e4"), Color("ffbe96"), 110, Vector2(0.14, 0.10)],
	]
	for sp in spots:
		var sm := ShaderMaterial.new()
		sm.shader = _get_mote_shader()
		sm.set_shader_parameter("day_col", sp[2])
		sm.set_shader_parameter("dusk_col", sp[3])
		ambient_mote_mats.append(sm)

		var quad := QuadMesh.new()
		quad.size = sp[5]
		quad.material = sm

		var cnt: int = int(sp[4])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = quad
		mm.instance_count = cnt
		var center: Vector3 = sp[0]
		var ext: Vector3 = sp[1]
		for i in range(cnt):
			var p := center + Vector3(
				rng.randf_range(-ext.x, ext.x),
				rng.randf_range(-ext.y, ext.y),
				rng.randf_range(-ext.z, ext.z)
			)
			var sc := rng.randf_range(0.85, 1.45)
			var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * sc)
			mm.set_instance_transform(i, Transform3D(b, p))

		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.extra_cull_margin = 4.0
		inst.visibility_range_end = 85.0
		add_child(inst)
		ambient_mote_nodes.append(inst)

func setup_lake_birds() -> void:
	# 湖心亭与校园中心上空 5 只优雅滑翔振翅的校园白鸟（极轻量节点，零性能负担）
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color("f4efe4")
	body_mat.roughness = 0.75
	var tip_mat := StandardMaterial3D.new()
	tip_mat.albedo_color = Color("464a50")
	tip_mat.roughness = 0.80
	var body_m := SphereMesh.new()
	body_m.radius = 0.08
	body_m.height = 0.34
	body_m.radial_segments = 8
	body_m.rings = 4
	var wing_m := BoxMesh.new()
	wing_m.size = Vector3(0.42, 0.022, 0.16)
	var rng := RandomNumberGenerator.new()
	rng.seed = 724
	for i in range(5):
		var root := Node3D.new()
		var bm := MeshInstance3D.new()
		bm.mesh = body_m
		bm.material_override = body_mat
		bm.rotation.x = PI * 0.5
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bm)
		var lwing := Node3D.new()
		var rwing := Node3D.new()
		for side in [-1.0, 1.0]:
			var piv := lwing if side < 0.0 else rwing
			var wm := MeshInstance3D.new()
			wm.mesh = wing_m
			wm.material_override = body_mat if i % 2 == 0 else tip_mat
			wm.position = Vector3(side * 0.22, 0.0, 0.0)
			wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piv.add_child(wm)
			root.add_child(piv)
		add_child(root)
		birds.append({
			"node": root,
			"lw": lwing,
			"rw": rwing,
			"cx": 42.0 if i < 3 else 4.0,
			"cz": -41.0 if i < 3 else 18.0,
			"rx": rng.randf_range(14.0, 26.0),
			"rz": rng.randf_range(16.0, 28.0),
			"alt": rng.randf_range(7.5, 13.5),
			"phase": rng.randf_range(0.0, TAU),
			"rate": rng.randf_range(0.14, 0.22),
		})

func set_enhanced(enabled: bool) -> void:
	for n in ambient_mote_nodes:
		if is_instance_valid(n):
			n.visible = enabled

func set_sunset(val: float) -> void:
	for m in leaf_mats:
		m.set_shader_parameter("sunset", val)
	for m in wind_foliage_mats:
		m.set_shader_parameter("sunset", val)
	for m in ambient_mote_mats:
		m.set_shader_parameter("sunset", val)

func update(t: float) -> void:
	for m in leaf_mats:
		m.set_shader_parameter("wind_time", t)
	for m in wind_foliage_mats:
		m.set_shader_parameter("wind_time", t)
	for m in ambient_mote_mats:
		m.set_shader_parameter("wind_time", t)
	for b in birds:
		var a: float = float(b["phase"]) + t * float(b["rate"])
		var rx: float = float(b["rx"])
		var rz: float = float(b["rz"])
		var px: float = float(b["cx"]) + rx * cos(a)
		var pz: float = float(b["cz"]) + rz * sin(a)
		var py: float = float(b["alt"]) + sin(t * 0.8 + float(b["phase"])) * 0.9
		var vx: float = -rx * sin(a)
		var vz: float = rz * cos(a)
		var node: Node3D = b["node"]
		node.position = Vector3(px, py, pz)
		node.rotation = Vector3(0.0, atan2(-vx, -vz), 0.16)
		var glide := maxf(0.0, sin(t * 1.15 + float(b["phase"])) * 1.5 + 0.2)
		var flap := sin(t * 10.5 + float(b["phase"])) * 0.42 * minf(1.0, glide) + 0.08
		(b["lw"] as Node3D).rotation.z = -flap
		(b["rw"] as Node3D).rotation.z = flap

func _add_tapered_branch(st: SurfaceTool, p0: Vector3, p1: Vector3, r0: float, r1: float, col0: Color, col1: Color, sides: int = 6) -> void:
	var seg_vec := p1 - p0
	var seg_len := seg_vec.length()
	if seg_len < 0.001:
		return
	var dir := seg_vec / seg_len
	var ref := Vector3.RIGHT if absf(dir.y) > 0.9 else Vector3.UP
	var u := dir.cross(ref).normalized()
	var v := dir.cross(u).normalized()
	var uv_v := seg_len * 0.65
	for i in range(sides):
		var a0 := float(i) * TAU / float(sides)
		var a1 := float(i + 1) * TAU / float(sides)
		var u0 := float(i) / float(sides)
		var u1 := float(i + 1) / float(sides)
		var n0 := (u * cos(a0) + v * sin(a0)).normalized()
		var n1 := (u * cos(a1) + v * sin(a1)).normalized()
		var v00 := p0 + n0 * r0
		var v10 := p0 + n1 * r0
		var v11 := p1 + n1 * r1
		var v01 := p1 + n0 * r1
		for tri in [
			[v00, n0, col0, Vector2(u0, 0.0)], [v10, n1, col0, Vector2(u1, 0.0)], [v11, n1, col1, Vector2(u1, uv_v)],
			[v00, n0, col0, Vector2(u0, 0.0)], [v11, n1, col1, Vector2(u1, uv_v)], [v01, n0, col1, Vector2(u0, uv_v)]
		]:
			st.set_normal(tri[1])
			st.set_color(tri[2])
			st.set_uv(tri[3])
			st.add_vertex(tri[0])

func _add_curved_curtain(st: SurfaceTool, anchor: Vector3, dir_xz: Vector3, side_xz: Vector3, cw: float, ch: float, bow_out: float) -> void:
	# 3 段纵向轻柔外拱垂落弧面，彻底消除死直平板感，微风吹过像真垂柳丝帘一样摇曳！
	var segs := 3
	var hw := cw * 0.5
	for k in range(segs):
		var t0 := float(k) / float(segs)
		var t1 := float(k + 1) / float(segs)
		var b0 := sin(t0 * PI) * bow_out + t0 * bow_out * 0.25
		var b1 := sin(t1 * PI) * bow_out + t1 * bow_out * 0.25
		var c0 := anchor + dir_xz * b0 - Vector3(0.0, ch * t0, 0.0)
		var c1 := anchor + dir_xz * b1 - Vector3(0.0, ch * t1, 0.0)
		var v0 := c0 - side_xz * hw
		var v1 := c0 + side_xz * hw
		var v2 := c1 + side_xz * hw
		var v3 := c1 - side_xz * hw
		var n := (dir_xz + Vector3(0.0, 0.28, 0.0)).normalized()
		for vu in [
			[v0, Vector2(0.0, t0)], [v1, Vector2(1.0, t0)], [v2, Vector2(1.0, t1)],
			[v0, Vector2(0.0, t0)], [v2, Vector2(1.0, t1)], [v3, Vector2(0.0, t1)]
		]:
			st.set_normal(n)
			st.set_uv(vu[1])
			st.add_vertex(vu[0])

func _build_3d_flower_mesh() -> ArrayMesh:
	# 真 3D 立体多瓣观赏花卉集群网格（弯曲茎叶 + 双层 10 瓣杯状立体花朵 + 花蕊，彻底取代假球棍/椭圆柱！）
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col_stem := Color("3b7a38")
	var col_leaf := Color("4f9442")
	var col_leaf_tip := Color("72b452")
	var col_core := Color("ffd642")

	# 一簇包含 3 朵高低错落、略微向外舒展的立体花卉（乘以 MultiMesh 实例颜色染色）
	var stalks := [
		[Vector3(0.0, 0.0, 0.0), Vector3(0.02, 0.44, 0.01), 0.145],
		[Vector3(0.04, 0.0, 0.03), Vector3(0.16, 0.34, 0.11), 0.120],
		[Vector3(-0.04, 0.0, -0.02), Vector3(-0.14, 0.37, -0.10), 0.125],
	]
	for si in range(stalks.size()):
		var p0: Vector3 = stalks[si][0]
		var p1: Vector3 = stalks[si][1]
		var fr: float = float(stalks[si][2])
		# 1. 细长微弯花茎
		var mid := p0.lerp(p1, 0.52) + Vector3(0.0, 0.03, 0.0)
		_add_tapered_branch(st, p0, mid, 0.015, 0.012, col_stem, col_stem, 4)
		_add_tapered_branch(st, mid, p1, 0.012, 0.009, col_stem, col_stem, 4)
		# 2. 2 片舒展弯曲的 3D 绿叶
		for li in range(2):
			var la := float(si) * 2.1 + float(li) * PI + 0.5
			var ldir := Vector3(cos(la), 0.25, sin(la)).normalized()
			var lside := Vector3(-sin(la), 0.0, cos(la))
			var lb := p0.lerp(p1, 0.30 + float(li) * 0.18)
			var lm := lb + ldir * 0.11 + Vector3(0.0, 0.03, 0.0)
			var lt := lb + ldir * 0.21 - Vector3(0.0, 0.02, 0.0)
			var ll := lm - lside * 0.042
			var lr := lm + lside * 0.042
			var ln := Vector3(cos(la) * 0.2, 0.96, sin(la) * 0.2).normalized()
			for vc in [[lb, col_leaf], [ll, col_leaf], [lr, col_leaf], [ll, col_leaf], [lt, col_leaf_tip], [lr, col_leaf]]:
				st.set_normal(ln)
				st.set_color(vc[1])
				st.set_uv(Vector2(0.5, 0.35))
				st.add_vertex(vc[0])
		# 3. 顶上双层共 10 片真实杯状斜展 3D 花瓣（外 6 瓣舒展 + 内 4 瓣微拢）
		for layer in range(2):
			var petals := 6 if layer == 0 else 4
			var tilt := 0.42 if layer == 0 else 0.88
			var plen := fr if layer == 0 else fr * 0.72
			var pwid := fr * 0.42 if layer == 0 else fr * 0.34
			var c_base := Color(0.92, 0.90, 0.92)
			var c_tip := Color(1.0, 1.0, 1.0)
			for p in range(petals):
				var a := float(p) * TAU / float(petals) + float(layer) * 0.52 + float(si) * 0.7
				var d := Vector3(cos(a), 0.0, sin(a))
				var s := Vector3(-sin(a), 0.0, cos(a))
				var b0 := p1 + d * 0.012 + Vector3(0.0, float(layer) * 0.012, 0.0)
				var ml := b0 + d * (plen * 0.56 * cos(tilt)) - s * pwid + Vector3(0.0, plen * 0.56 * sin(tilt), 0.0)
				var mr := b0 + d * (plen * 0.56 * cos(tilt)) + s * pwid + Vector3(0.0, plen * 0.56 * sin(tilt), 0.0)
				var tip := b0 + d * (plen * cos(tilt * 0.82)) + Vector3(0.0, plen * sin(tilt * 1.05), 0.0)
				var pn := (d * 0.35 + Vector3.UP * 0.92).normalized()
				for vc in [[b0, c_base], [ml, c_tip], [mr, c_tip], [ml, c_tip], [tip, c_tip], [mr, c_tip]]:
					st.set_normal(pn)
					st.set_color(vc[1])
					st.set_uv(Vector2(0.5, 1.0))
					st.add_vertex(vc[0])
		# 4. 立体金黄花蕊
		for i in range(5):
			var a0 := float(i) * TAU / 5.0
			var a1 := float(i + 1) * TAU / 5.0
			var ct := p1 + Vector3(0.0, 0.052, 0.0)
			var r0 := p1 + Vector3(cos(a0) * fr * 0.24, 0.025, sin(a0) * fr * 0.24)
			var r1 := p1 + Vector3(cos(a1) * fr * 0.24, 0.025, sin(a1) * fr * 0.24)
			for v in [ct, r0, r1]:
				st.set_normal(Vector3.UP)
				st.set_color(col_core)
				st.set_uv(Vector2(0.95, 1.0))
				st.add_vertex(v)
	return st.commit()

func setup_3d_flower_beds(handheld: bool) -> void:
	# 1. 湖东两排花池 + 西厕丁字口绿化带 + 操场口大樱花树池的真 3D 立体多瓣花卉集群（1 Draw Call！）
	var f_sh := Shader.new()
	f_sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform float wind_time = 0.0;
uniform float sunset = 0.0;
varying vec3 v_col;
varying float is_petal;
void vertex() {
	if (UV.x < -0.5) {
		// 红叶石楠：直接保留顶点绿底红顶渐变色
		v_col = COLOR.rgb;
		is_petal = 0.0;
	} else if (UV.y < 0.75) {
		// 茎与弯曲 3D 绿叶：保护翠绿色不被实例花色染偏
		float lh = clamp(VERTEX.y * 2.6, 0.0, 1.0);
		v_col = mix(vec3(0.22, 0.48, 0.20), vec3(0.42, 0.70, 0.30), lh);
		is_petal = 0.0;
	} else if (UV.x > 0.85) {
		// 立体金黄花蕊
		v_col = vec3(1.0, 0.84, 0.28);
		is_petal = 1.0;
	} else {
		// 10 瓣杯状立体花瓣：继承每株实例花色并带柔和根梢亮暗
		v_col = COLOR.rgb;
		is_petal = 1.0;
	}
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = clamp(VERTEX.y * 2.0, 0.0, 1.0);
	float sway = sin(wind_time * 2.2 + w.x * 0.65 + w.z * 0.55) * 0.036 * h * h;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.6;
}
void fragment() {
	vec3 col = v_col;
	col *= mix(vec3(1.0), vec3(1.08, 0.92, 0.82), sunset * 0.55);
	ALBEDO = col;
	ROUGHNESS = is_petal > 0.5 ? 0.56 : 0.84;
	SPECULAR = is_petal > 0.5 ? 0.26 : 0.12;
}
"""
	var f_mat := ShaderMaterial.new()
	f_mat.shader = f_sh
	wind_foliage_mats.append(f_mat)

	var f_mesh := _build_3d_flower_mesh()
	f_mesh.surface_set_material(0, f_mat)

	var xforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 202677
	var flower_palette := [
		Color("ff5c7c"), # 玫红月季
		Color("ff92aa"), # 柔樱粉
		Color("ffe26a"), # 鹅黄菊
		Color("fff4e2"), # 奶白花
		Color("f26b4e"), # 橘红花
		Color("d498f8"), # 浅薰衣草紫
	]

	# A. 湖东两排花坛（替代原来 64 根假椭圆柱/球棍花！饱满 3D 立体花带）
	var per_bed := 48 if handheld else 108
	for bz_v in [-51.0, -37.0]:
		var bz: float = float(bz_v)
		for _i in range(per_bed):
			var fx := rng.randf_range(55.22, 56.38)
			var fz: float = bz + rng.randf_range(-4.78, 4.78)
			var sc := rng.randf_range(0.82, 1.38)
			var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc * rng.randf_range(0.88, 1.22), sc))
			xforms.append(Transform3D(b, Vector3(fx, 0.455, fz)))
			colors.append(flower_palette[rng.randi() % flower_palette.size()])

	# B. 西厕所丁字口南北两片绿化带边缘点缀真 3D 立体鲜花
	var wc_cnt := 22 if handheld else 56
	for _i in range(wc_cnt):
		var north_bed := rng.randf() < 0.45
		var fx := rng.randf_range(-77.8, -68.2)
		var fz := rng.randf_range(17.5, 22.0) if north_bed else rng.randf_range(29.0, 35.5)
		var sc := rng.randf_range(0.85, 1.32)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc, sc))
		xforms.append(Transform3D(b, Vector3(fx, 0.28, fz)))
		colors.append(flower_palette[rng.randi() % flower_palette.size()])

	# C. 操场门口中央大樱花树池及四角樱花树池点缀粉白立体小花
	var ring_n := 14 if handheld else 28
	for i in range(ring_n):
		var a := float(i) * TAU / float(ring_n) + rng.randf_range(-0.1, 0.1)
		var r := rng.randf_range(1.25, 2.05)
		var sc := rng.randf_range(0.78, 1.15)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc, sc))
		xforms.append(Transform3D(b, Vector3(-84.0 + cos(a) * r, 0.395, -0.75 + sin(a) * r)))
		colors.append(flower_palette[rng.randi() % 4])
	var sub_n := 4 if handheld else 8
	for sp in [Vector2(-94.2, -5.2), Vector2(-94.2, 4.2), Vector2(-73.8, -5.0), Vector2(-73.8, 4.0)]:
		var sp_v: Vector2 = sp
		for i in range(sub_n):
			var a := float(i) * TAU / float(sub_n) + rng.randf_range(-0.15, 0.15)
			var r := rng.randf_range(0.55, 0.98)
			var sc := rng.randf_range(0.68, 0.98)
			var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc, sc))
			xforms.append(Transform3D(b, Vector3(sp_v.x + cos(a) * r, 0.045, sp_v.y + sin(a) * r)))
			colors.append(flower_palette[rng.randi() % 4])

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = f_mesh
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colors[i])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.visibility_range_end = 58.0 if handheld else 105.0
	add_child(inst)

	# 2. 在湖东两排花坛底部同步加一排真实 3D 立体灌木叶丛（让 3D 花朵像长在茂密绿叶花丛里！）
	var bush_packed: PackedScene = load("res://assets/foliage/Bush_Flowers.fbx")
	if bush_packed != null:
		var temp := bush_packed.instantiate()
		var bmesh := _find_mesh(temp)
		temp.free()
		if bmesh != null:
			var dup: Mesh = bmesh.duplicate()
			var bmat := make_foliage_mat("res://assets/foliage/Bush_Leaves.png", Color("6eb24c"), handheld)
			var fmat := make_foliage_mat("res://assets/foliage/Flowers.png", Color("ffffff"), handheld)
			if dup.get_surface_count() > 0:
				dup.surface_set_material(0, bmat)
			if dup.get_surface_count() > 1:
				dup.surface_set_material(1, fmat)
			var bmm := MultiMesh.new()
			bmm.transform_format = MultiMesh.TRANSFORM_3D
			bmm.mesh = dup
			var b_xforms: Array[Transform3D] = []
			for bz_v in [-51.0, -37.0]:
				var bz: float = float(bz_v)
				for k in range(11):
					var fz: float = bz - 4.4 + float(k) * 0.88
					var sc := rng.randf_range(0.75, 1.05)
					b_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc * 0.82, sc * 0.65, sc * 0.92)), Vector3(55.8 + rng.randf_range(-0.18, 0.18), 0.44, fz)))
			bmm.instance_count = b_xforms.size()
			for i in range(b_xforms.size()):
				bmm.set_instance_transform(i, b_xforms[i])
			var binst := MultiMeshInstance3D.new()
			binst.multimesh = bmm
			binst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			binst.visibility_range_end = 55.0 if handheld else 95.0
			add_child(binst)

	# 3. 湖心亭南北草坪前景细腻红叶石楠灌木丛（呼应图1左下角的红绿交映实景，细密柔叶无尖块感）
	var photinia_st := SurfaceTool.new()
	photinia_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var green_base := Color("3b6c30")
	var mid_green := Color("4f843a")
	var red_tip := Color("b83c24")
	var orange_tip := Color("d45d32")
	for l in range(32):
		var a := float(l) * TAU / 32.0 + rng.randf_range(-0.18, 0.18)
		var r := rng.randf_range(0.14, 0.52)
		var h := rng.randf_range(0.28, 0.62)
		var d := Vector3(cos(a), 0.0, sin(a))
		var s := Vector3(-sin(a), 0.0, cos(a))
		var p0 := d * (r * 0.25)
		var pm := d * (r * 0.78) + Vector3(0.0, h * 0.68, 0.0)
		var pt := d * (r * 1.05) + Vector3(0.0, h * 0.92, 0.0)
		var top_c: Color = red_tip if l % 3 == 0 else (orange_tip if l % 3 == 1 else mid_green)
		var n := (d * 0.45 + Vector3.UP * 0.88).normalized()
		for vc in [
			[p0, green_base], [pm - s * 0.055, green_base], [pm + s * 0.055, green_base],
			[pm - s * 0.055, green_base], [pt, top_c], [pm + s * 0.055, green_base]
		]:
			photinia_st.set_normal(n)
			photinia_st.set_color(vc[1])
			photinia_st.set_uv(Vector2(-1.0, 0.9))
			photinia_st.add_vertex(vc[0])
	var ph_mesh := photinia_st.commit()
	ph_mesh.surface_set_material(0, f_mat)
	var ph_spots: Array[Vector3] = []
	for px_v in [33.5, 35.0, 36.6, 38.2, 45.8, 47.4, 49.0, 50.6]:
		var px: float = float(px_v)
		ph_spots.append(Vector3(px, 0.03, -26.8 + rng.randf_range(-0.5, 0.5)))
		ph_spots.append(Vector3(px, 0.03, -55.2 + rng.randf_range(-0.5, 0.5)))
	var pmm := MultiMesh.new()
	pmm.transform_format = MultiMesh.TRANSFORM_3D
	pmm.mesh = ph_mesh
	pmm.instance_count = ph_spots.size()
	for i in range(ph_spots.size()):
		var sc := rng.randf_range(0.92, 1.38)
		pmm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc * rng.randf_range(0.85, 1.25), sc)), ph_spots[i]))
	var pinst := MultiMeshInstance3D.new()
	pinst.multimesh = pmm
	pinst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pinst.visibility_range_end = 55.0 if handheld else 95.0
	add_child(pinst)

func setup_west_wc_signboard() -> void:
	# 图3同款宝蓝双立柱钢架「社会主义核心价值观」宣传牌（位于西厕丁字口南侧花坛边，双面高清展示）
	var root := Node3D.new()
	root.position = Vector3(-73.4, 0.28, 29.15)
	root.rotation.y = deg_to_rad(-106.0)
	add_child(root)

	var blue_mat := StandardMaterial3D.new()
	blue_mat.albedo_color = Color("1664c0")
	blue_mat.roughness = 0.42
	blue_mat.metallic = 0.24

	# 左右宝蓝方立柱（高 2.38m，顶部略超出顶框还原实景造型）
	var post_m := BoxMesh.new()
	post_m.size = Vector3(0.085, 2.38, 0.085)
	for sx in [-0.72, 0.72]:
		var pm := MeshInstance3D.new()
		pm.mesh = post_m
		pm.material_override = blue_mat
		pm.position = Vector3(sx, 1.19, 0.0)
		root.add_child(pm)

	# 上下两条宝蓝横向方钢框梁（左右各出头 0.11m）
	var bar_m := BoxMesh.new()
	bar_m.size = Vector3(1.68, 0.082, 0.088)
	for sy in [0.64, 2.22]:
		var bm := MeshInstance3D.new()
		bm.mesh = bar_m
		bm.material_override = blue_mat
		bm.position = Vector3(0.0, sy, 0.0)
		root.add_child(bm)

	# 宣传牌板芯与双面高清「社会主义核心价值观」贴图（preload 确保打包导出全平台清晰不缺字）
	var backing_m := BoxMesh.new()
	backing_m.size = Vector3(1.36, 1.50, 0.042)
	var backing := MeshInstance3D.new()
	backing.mesh = backing_m
	backing.material_override = blue_mat
	backing.position = Vector3(0.0, 1.43, 0.0)
	root.add_child(backing)

	var poster_tex: Texture2D = preload("res://assets/signs/core_values.png")
	var poster_mat := StandardMaterial3D.new()
	poster_mat.albedo_texture = poster_tex
	poster_mat.roughness = 0.55
	poster_mat.emission_enabled = true
	poster_mat.emission_texture = poster_tex
	poster_mat.emission_energy_multiplier = 0.08

	var quad := QuadMesh.new()
	quad.size = Vector2(1.28, 1.46)
	for side in [-1.0, 1.0]:
		var face_mi := MeshInstance3D.new()
		face_mi.mesh = quad
		face_mi.material_override = poster_mat
		face_mi.position = Vector3(0.0, 1.43, side * 0.024)
		if side < 0.0:
			face_mi.rotation.y = PI
		face_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(face_mi)

func setup_lakeside_willows_and_cherries(handheld: bool) -> void:
	_ensure_bark_textures()
	var wood_mat := StandardMaterial3D.new()
	wood_mat.vertex_color_use_as_albedo = true
	wood_mat.vertex_color_is_srgb = true
	wood_mat.normal_enabled = true
	wood_mat.normal_texture = _shared_bark_normal
	wood_mat.normal_scale = 1.25
	wood_mat.roughness = 0.90

	# =========================================================================
	# 1. 图1同款湖心亭畔 4 棵参天 3D 写实大垂柳（高达 10~12.6m，苍劲多级弯曲古枝 + 512px 极细嫩绿垂丝帘 + 弧面摇曳 + 阳光透绿）
	# =========================================================================
	var willow_tex: Texture2D = preload("res://assets/trees/willow_frond_hd.png")
	var willow_sh := Shader.new()
	willow_sh.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D frond_tex : source_color, filter_linear_mipmap;
uniform float wind_time = 0.0;
uniform float sunset = 0.0;
varying float droop_t;
void vertex() {
	droop_t = UV.y;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(wind_time * 1.35 + w.x * 0.34 + w.z * 0.28 + droop_t * 2.2);
	float ripple = sin(wind_time * 2.8 + w.x * 0.9 - droop_t * 4.0) * 0.06;
	VERTEX.x += (gust * 0.28 + ripple) * droop_t * droop_t;
	VERTEX.z += (gust * 0.16 + ripple * 0.5) * droop_t * droop_t;
}
void fragment() {
	vec4 t = texture(frond_tex, UV);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.31;
	ALPHA_ANTIALIASING_EDGE = 0.24;
	ALPHA_TEXTURE_COORDINATE=UV*vec2(textureSize(frond_tex,0));
	float lum=dot(t.rgb,vec3(.30,.59,.11));
	vec3 col = mix(t.rgb,vec3(lum),.23)*vec3(.64,.73,.64)*mix(.77,1.,droop_t);
	col += vec3(.024,.053,.022);
	col *= mix(vec3(1.0), vec3(1.08, 0.91, 0.76), sunset * 0.65);
	ALBEDO = col;
	ROUGHNESS = 0.78;
	SPECULAR = 0.16;
}
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + 0.55) / 1.55, 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * wrap / PI;
	// 阳光穿过嫩绿垂柳的温暖透光次表面散射
	float back = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 2.8);
	DIFFUSE_LIGHT += LIGHT_COLOR * vec3(0.67, 0.86, 0.24) * ATTENUATION * back * 0.12;
}
"""
	var willow_mat := ShaderMaterial.new()
	willow_mat.shader = willow_sh
	willow_mat.set_shader_parameter("frond_tex", willow_tex)
	leaf_mats.append(willow_mat)

	# 缩湖后围绕湖心亭四畔错落布置 4 棵参天古垂柳（东南主垂柳高达 12.6m 盖映红亭，完全避开南北双桥 x=42！）
	var willow_spots := [
		[Vector3(49.2, -0.05, -26.5), 1.38, 0.45],
		[Vector3(34.2, -0.05, -55.0), 1.24, 2.15],
		[Vector3(30.8, -0.05, -33.8), 1.08, 3.60],
		[Vector3(53.0, -0.05, -51.5), 1.14, 5.10],
	]
	var w_wood_st := SurfaceTool.new()
	w_wood_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w_leaf_st := SurfaceTool.new()
	w_leaf_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var lime_c := Color("dcd8ce")
	var bark_c := Color("4f3c2e")
	var twig_c := Color("3e2f24")
	var rng := RandomNumberGenerator.new()
	rng.seed = 202633

	for ws in willow_spots:
		var base: Vector3 = ws[0]
		var sc: float = float(ws[1])
		var yaw0: float = float(ws[2])
		var lean_dir := Vector3(cos(yaw0 + 0.5), 0.0, sin(yaw0 + 0.5))
		var p_root := base + Vector3(0.0, 0.35 * sc, 0.0)
		var p_lime := base + lean_dir * (0.10 * sc) + Vector3(0.0, 1.15, 0.0)
		var p_mid := base + lean_dir * (0.28 * sc) + Vector3(0.0, 2.35 * sc, 0.0)
		var p_fork := base + lean_dir * (0.42 * sc) + Vector3(0.0, 3.45 * sc, 0.0)
		# 苍劲根部微扩 + 石灰刷白段 + 微微倾斜的古柳主干
		_add_tapered_branch(w_wood_st, base, p_root, 0.36 * sc, 0.27 * sc, lime_c, lime_c, 8)
		_add_tapered_branch(w_wood_st, p_root, p_lime, 0.27 * sc, 0.23 * sc, lime_c, lime_c, 8)
		_add_tapered_branch(w_wood_st, p_lime, p_mid, 0.23 * sc, 0.20 * sc, bark_c, bark_c, 7)
		_add_tapered_branch(w_wood_st, p_mid, p_fork, 0.20 * sc, 0.16 * sc, bark_c, bark_c, 7)

		# 3 级高拱弯曲分枝骨架（从柳丝缝隙中隐约露出真实深色大枝桠！）
		var limbs_n := 6 if handheld else 8
		for li in range(limbs_n):
			var a := yaw0 + float(li) * TAU / float(limbs_n) + rng.randf_range(-0.18, 0.18)
			var is_crown_top := (li % 3 == 0)
			var reach1 := rng.randf_range(1.6, 2.6) * sc if not is_crown_top else rng.randf_range(0.9, 1.6) * sc
			var rise1 := rng.randf_range(2.2, 3.3) * sc if not is_crown_top else rng.randf_range(3.2, 4.4) * sc
			var d1 := Vector3(cos(a), 0.0, sin(a))
			var b1_mid := p_fork + d1 * (reach1 * 0.52) + Vector3(0.0, rise1 * 0.58, 0.0)
			var b1_end := p_fork + d1 * reach1 + Vector3(0.0, rise1, 0.0)
			_add_tapered_branch(w_wood_st, p_fork, b1_mid, 0.125 * sc, 0.092 * sc, bark_c, bark_c, 6)
			_add_tapered_branch(w_wood_st, b1_mid, b1_end, 0.092 * sc, 0.065 * sc, bark_c, twig_c, 5)

			var sub_n := 2 if handheld else 3
			for sb in range(sub_n):
				var sa := a + (float(sb) - float(sub_n - 1) * 0.5) * 0.62 + rng.randf_range(-0.14, 0.14)
				var sd := Vector3(cos(sa), 0.0, sin(sa))
				var reach2 := rng.randf_range(1.4, 2.3) * sc
				var rise2 := rng.randf_range(1.1, 2.2) * sc if not is_crown_top else rng.randf_range(1.6, 2.6) * sc
				var b2_arch := b1_end + sd * (reach2 * 0.60) + Vector3(0.0, rise2 * 0.82, 0.0)
				var b2_tip := b1_end + sd * reach2 + Vector3(0.0, rise2 * 0.48, 0.0) # 末端自然向下垂拱！
				_add_tapered_branch(w_wood_st, b1_end, b2_arch, 0.056 * sc, 0.032 * sc, twig_c, twig_c, 4)
				_add_tapered_branch(w_wood_st, b2_arch, b2_tip, 0.032 * sc, 0.015 * sc, twig_c, twig_c, 4)

				# 沿每根拱枝垂挂多束立体弯曲长垂柳帘（顶部轻覆枝拱 +0.42m 呈现丰盈圆润古柳树冠，绝不露尖枝角！）
				var drapes := 2 if handheld else 3
				for di in range(drapes):
					var t_u := lerpf(0.10, 1.0, float(di) / float(max(1, drapes - 1)))
					var anc := b2_arch.lerp(b2_tip, t_u) + Vector3(rng.randf_range(-0.35, 0.35), (0.48 if di == 0 else 0.18) * sc + rng.randf_range(-0.1, 0.25), rng.randf_range(-0.35, 0.35))
					var max_drop := maxf(2.4, anc.y - rng.randf_range(1.85, 3.05))
					var ch := minf(max_drop, rng.randf_range(3.3, 5.8) * sc)
					var cw := rng.randf_range(1.75, 2.55) * sc
					for cross in range(2):
						var ca := sa + float(cross) * PI * 0.48 + rng.randf_range(-0.18, 0.18)
						var cdir := Vector3(cos(ca), 0.0, sin(ca))
						var cside := Vector3(-sin(ca), 0.0, cos(ca))
						_add_curved_curtain(w_leaf_st, anc, cdir, cside, cw, ch, 0.24 * sc)

	var w_wood_mi := MeshInstance3D.new()
	var w_wood_m := w_wood_st.commit()
	w_wood_m.surface_set_material(0, wood_mat)
	w_wood_mi.mesh = w_wood_m
	w_wood_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if handheld else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(w_wood_mi)

	var w_leaf_mi := MeshInstance3D.new()
	var w_leaf_m := w_leaf_st.commit()
	w_leaf_m.surface_set_material(0, willow_mat)
	w_leaf_mi.mesh = w_leaf_m
	w_leaf_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if handheld else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(w_leaf_mi)

	# =========================================================================
	# 2. 图4同款写实宽阔水平伞状大樱花树（操场口空地花坛中央树王冠幅 12m + 湖岸/博闻楼前 4 棵精致宽伞樱花）
	# =========================================================================
	var cherry_tex: Texture2D = preload("res://assets/trees/cherry_spray_hd.png")
	var cherry_sh := Shader.new()
	cherry_sh.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D spray_tex : source_color, filter_linear_mipmap;
uniform float wind_time = 0.0;
uniform float sunset = 0.0;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float flutter = sin(wind_time * 1.8 + w.x * 0.45 + w.z * 0.38) * 0.052 * (1.0 - UV.y);
	VERTEX.x += flutter;
	VERTEX.z += flutter * 0.6;
}
void fragment() {
	vec4 t = texture(spray_tex, UV);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.38;
	vec3 col = t.rgb * mix(vec3(.89,.84,.85), vec3(.98,.84,.78), sunset * 0.65);
	ALBEDO = col;
	ROUGHNESS = 0.72;
	SPECULAR = 0.18;
}
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + 0.58) / 1.58, 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * wrap / PI;
	// 阳光透射粉白樱花云霞的治愈柔光
	float back = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 2.6);
	DIFFUSE_LIGHT += LIGHT_COLOR * vec3(1.0, 0.80, 0.88) * ATTENUATION * back * 0.32;
}
"""
	var cherry_mat := ShaderMaterial.new()
	cherry_mat.shader = cherry_sh
	cherry_mat.set_shader_parameter("spray_tex", cherry_tex)
	leaf_mats.append(cherry_mat)

	# [位置, 缩放, 起始朝向, 是否刷白树干]
	var cherry_spots := [
		# 操场门口樱花广场：中央树王 + 四角 4 棵高低错落的图4宽阔水平伞状写实大樱花树（共 5 棵！）
		[Vector3(-84.0, 0.36, -0.75), 1.38, 0.35, false],
		[Vector3(-94.2, -0.02, -5.20), 1.08, 1.45, false],
		[Vector3(-94.2, -0.02, 4.20), 1.02, 2.80, false],
		[Vector3(-73.8, -0.02, -5.00), 1.06, 4.25, false],
		[Vector3(-73.8, -0.02, 4.00), 1.12, 5.60, false],
		# 湖心亭南岸东西两侧与博闻楼前广场的同款写实宽伞樱花树
		[Vector3(31.6, -0.04, -22.2), 0.92, 1.10, true],
		[Vector3(52.4, -0.04, -22.2), 0.94, 2.55, true],
		[Vector3(-15.5, -0.04, -24.0), 0.98, 0.85, true],
		[Vector3(15.5, -0.04, -24.0), 0.96, 3.70, true],
	]
	var c_wood_st := SurfaceTool.new()
	c_wood_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_leaf_st := SurfaceTool.new()
	c_leaf_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cherry_bark := Color("3d2927")
	var cherry_twig := Color("2e1f1e")

	for cs in cherry_spots:
		var base: Vector3 = cs[0]
		var sc: float = float(cs[1])
		var yaw0: float = float(cs[2])
		var use_lime: bool = bool(cs[3])
		var c_low: Color = lime_c if use_lime else cherry_bark

		# 优雅微弯挺拔深褐樱木主干（枝下净空宽阔，方便走到樱花伞下仰望！）
		var p_root := base + Vector3(0.0, 0.28 * sc, 0.0)
		var p_mid := base + Vector3(cos(yaw0) * 0.14 * sc, 1.15 * sc, sin(yaw0) * 0.14 * sc)
		var p_fork := base + Vector3(cos(yaw0 + 0.5) * 0.22 * sc, 2.15 * sc, sin(yaw0 + 0.5) * 0.22 * sc)
		_add_tapered_branch(c_wood_st, base, p_root, 0.26 * sc, 0.20 * sc, c_low, c_low, 8)
		_add_tapered_branch(c_wood_st, p_root, p_mid, 0.20 * sc, 0.17 * sc, c_low, cherry_bark, 8)
		_add_tapered_branch(c_wood_st, p_mid, p_fork, 0.17 * sc, 0.14 * sc, cherry_bark, cherry_bark, 7)

		# 图4标志性「极宽水平伞状」6 根大张角一级长主枝（水平伸展远大于高度！）
		var b_n := 5 if handheld else 6
		for bi in range(b_n):
			var a := yaw0 + float(bi) * TAU / float(b_n) + rng.randf_range(-0.18, 0.18)
			var bdir := Vector3(cos(a), 0.0, sin(a))
			var reach1 := rng.randf_range(2.35, 3.15) * sc # 宽阔水平张开！
			var rise1 := rng.randf_range(1.15, 1.75) * sc
			var b1_elbow := p_fork + bdir * (reach1 * 0.52) + Vector3(0.0, rise1 * 0.65, 0.0)
			var b1_end := p_fork + bdir * reach1 + Vector3(0.0, rise1, 0.0)
			_add_tapered_branch(c_wood_st, p_fork, b1_elbow, 0.105 * sc, 0.072 * sc, cherry_bark, cherry_bark, 6)
			_add_tapered_branch(c_wood_st, b1_elbow, b1_end, 0.072 * sc, 0.048 * sc, cherry_bark, cherry_twig, 5)

			# 每根主枝分出 3 根曲折宽展二级枝（向左右水平舒展与顶部微扬，撑开漫天水平云霞！）
			var sub_n := 2 if handheld else 3
			for sb in range(sub_n):
				var sa := a + (float(sb) - float(sub_n - 1) * 0.5) * 0.68 + rng.randf_range(-0.14, 0.14)
				var sdir := Vector3(cos(sa), 0.0, sin(sa))
				var reach2 := rng.randf_range(1.25, 1.95) * sc
				var rise2 := rng.randf_range(0.65, 1.45) * sc if sb == 1 else rng.randf_range(0.35, 0.95) * sc
				var b2_start := b1_elbow.lerp(b1_end, 0.55 if sb != 1 else 0.92)
				var b2_tip := b2_start + sdir * reach2 + Vector3(0.0, rise2, 0.0)
				_add_tapered_branch(c_wood_st, b2_start, b2_tip, 0.042 * sc, 0.020 * sc, cherry_twig, cherry_twig, 4)

				# 三级纤细末端枝桠 + 双片立体交叉轻盈樱花云霞簇（360° 饱满蓬松零侧片感，保留枝下优雅黑枝轮廓！）
				var sprays := 3 if handheld else 4
				for si in range(sprays):
					var tf := lerpf(0.32, 1.02, float(si) / float(max(1, sprays - 1)))
					var anc := b2_start.lerp(b2_tip, tf) + Vector3(rng.randf_range(-0.36, 0.36) * sc, rng.randf_range(-0.08, 0.28) * sc, rng.randf_range(-0.36, 0.36) * sc)
					var sz := rng.randf_range(1.42, 2.08) * sc
					for cr in range(2):
						var pa := sa + float(cr) * 1.15 + rng.randf_range(-0.35, 0.35)
						var side := Vector3(-sin(pa), 0.0, cos(pa)) * (sz * 0.52)
						var fwd_v := Vector3(cos(pa) * 0.52, rng.randf_range(0.76, 0.92), sin(pa) * 0.52).normalized() * sz
						var base_o := anc - Vector3(0.0, sz * 0.18, 0.0)
						var v0 := base_o - side
						var v1 := base_o + side
						var v2 := base_o + fwd_v + side
						var v3 := base_o + fwd_v - side
						var n := Vector3(cos(pa) * 0.28, 0.94, sin(pa) * 0.28).normalized()
						for vu in [
							[v0, Vector2(0.0, 1.0)], [v1, Vector2(1.0, 1.0)], [v2, Vector2(1.0, 0.0)],
							[v0, Vector2(0.0, 1.0)], [v2, Vector2(1.0, 0.0)], [v3, Vector2(0.0, 0.0)]
						]:
							c_leaf_st.set_normal(n)
							c_leaf_st.set_uv(vu[1])
							c_leaf_st.add_vertex(vu[0])

		# 树冠正顶补 1 根中央微斜上扬主梢，让伞顶圆润饱满无空洞
		var top_tip := p_fork + Vector3(cos(yaw0 + 2.1) * 0.55 * sc, 2.85 * sc, sin(yaw0 + 2.1) * 0.55 * sc)
		_add_tapered_branch(c_wood_st, p_fork, top_tip, 0.082 * sc, 0.028 * sc, cherry_bark, cherry_twig, 5)
		for ti in range(4 if handheld else 7):
			var ta := yaw0 + float(ti) * TAU / float(4 if handheld else 7)
			var anc := top_tip + Vector3(cos(ta) * 0.85 * sc, rng.randf_range(-0.25, 0.35) * sc, sin(ta) * 0.85 * sc)
			var sz := rng.randf_range(1.65, 2.35) * sc
			var side := Vector3(-sin(ta), 0.0, cos(ta)) * (sz * 0.54)
			var fwd_v := Vector3(cos(ta) * 0.76, 0.62, sin(ta) * 0.76).normalized() * sz
			var v0 := anc - side
			var v1 := anc + side
			var v2 := anc + fwd_v + side
			var v3 := anc + fwd_v - side
			var n := Vector3(cos(ta) * 0.2, 0.97, sin(ta) * 0.2).normalized()
			for vu in [
				[v0, Vector2(0.0, 1.0)], [v1, Vector2(1.0, 1.0)], [v2, Vector2(1.0, 0.0)],
				[v0, Vector2(0.0, 1.0)], [v2, Vector2(1.0, 0.0)], [v3, Vector2(0.0, 0.0)]
			]:
				c_leaf_st.set_normal(n)
				c_leaf_st.set_uv(vu[1])
				c_leaf_st.add_vertex(vu[0])

	var c_wood_mi := MeshInstance3D.new()
	var c_wood_m := c_wood_st.commit()
	c_wood_m.surface_set_material(0, wood_mat)
	c_wood_mi.mesh = c_wood_m
	c_wood_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if handheld else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(c_wood_mi)

	var c_leaf_mi := MeshInstance3D.new()
	var c_leaf_m := c_leaf_st.commit()
	c_leaf_m.surface_set_material(0, cherry_mat)
	c_leaf_mi.mesh = c_leaf_m
	c_leaf_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if handheld else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(c_leaf_mi)

func _find_mesh(n: Node) -> Mesh:
	if n is MeshInstance3D and n.mesh:
		return n.mesh
	for c in n.get_children():
		var m := _find_mesh(c)
		if m:
			return m
	return null
