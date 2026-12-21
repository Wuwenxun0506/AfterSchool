extends Node3D

# 1. 用 Quaternius CC0 写实 3D 树木替换全校原球团树（树根稳踩地面绝不悬空，带树皮纵纹法线与树冠光影层次）
# 2. 在校园真实草坪和湖岸铺设真正有实体的 3D 草丛、野花与带花灌木（电脑茂密，手机轻量保流畅）

var leaf_mats=[]

func setup(tree_list:Array,handheld:bool):
	setup_trees(tree_list,handheld)
	setup_foliage(handheld)

func make_bark_material(base_col:Color)->StandardMaterial3D:
	var noise=FastNoiseLite.new()
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX
	noise.frequency=0.06
	noise.fractal_octaves=4
	var tex=NoiseTexture2D.new()
	tex.width=256
	tex.height=256
	tex.seamless=true
	tex.noise=noise
	var norm=NoiseTexture2D.new()
	norm.width=256
	norm.height=256
	norm.seamless=true
	norm.as_normal_map=true
	norm.bump_strength=5.5
	norm.noise=noise
	var m=StandardMaterial3D.new()
	m.albedo_color=base_col
	m.albedo_texture=tex
	m.normal_enabled=true
	m.normal_texture=norm
	m.normal_scale=1.15
	m.uv1_scale=Vector3(4.0,1.2,1.0)
	m.roughness=0.92
	m.metallic=0.0
	return m

func make_leaf_material(tex_path:String,light_col:Color,shadow_col:Color)->ShaderMaterial:
	var sh=Shader.new()
	sh.code="""
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap;
uniform vec3 col_top : source_color = vec3(0.48, 0.72, 0.28);
uniform vec3 col_bot : source_color = vec3(0.18, 0.34, 0.14);
uniform float wind_time = 0.0;
varying float h_grad;
void vertex(){
 h_grad=clamp((VERTEX.y-1.6)*0.22,0.0,1.0);
 vec3 w=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
 float sway=sin(wind_time*1.6+w.x*0.35+w.z*0.28+VERTEX.y*0.6)*0.045*h_grad;
 VERTEX.x+=sway;
 VERTEX.z+=sway*0.6;
}
void fragment(){
 vec4 t=texture(leaf_tex,UV);
 if(t.a<0.45)discard;
 float lum=dot(t.rgb,vec3(0.3,0.59,0.11));
 float up=clamp(NORMAL.y*0.5+0.5,0.0,1.0);
 float shade=clamp(mix(h_grad,up,0.45),0.0,1.0);
 vec3 tint=mix(col_bot,col_top,shade);
 // 保留原贴图叶脉明暗细节，并叠加树冠顶底层次
 ALBEDO=tint*(0.62+0.68*lum);
 ROUGHNESS=0.84;
 SPECULAR=0.18;
}
"""
	var sm=ShaderMaterial.new()
	sm.shader=sh
	sm.set_shader_parameter("leaf_tex",load(tex_path))
	sm.set_shader_parameter("col_top",light_col)
	sm.set_shader_parameter("col_bot",shadow_col)
	leaf_mats.append(sm)
	return sm

func setup_trees(tree_list:Array,handheld:bool):
	if tree_list.is_empty():return
	# [模型路径, 原高度, 树皮基色, 树叶贴图, 树冠亮部色, 树冠暗部色]
	var specs=[
		["res://assets/trees/NormalTree_1.fbx",6.87,Color("6c503c"),"res://assets/trees/NormalTree_Leaves.png",Color("76b848"),Color("2f5a24")],
		["res://assets/trees/NormalTree_3.fbx",5.28,Color("735640"),"res://assets/trees/NormalTree_Leaves.png",Color("64a640"),Color("274f20")],
		["res://assets/trees/MapleTree_1.fbx",6.64,Color("684b3c"),"res://assets/trees/MapleTree_Leaves_BW.png",Color("ffadc4"),Color("a8516c")],
		["res://assets/trees/PineTree_1.fbx",4.50,Color("5c4434"),"res://assets/trees/PineTree_Leaves.png",Color("4e8c46"),Color("1d3f22")],
	]
	var buckets=[[],[],[],[]]
	var rng=RandomNumberGenerator.new()
	rng.seed=202607
	for t in tree_list:
		var tx:float=float(t[0])
		var tz:float=float(t[1])
		var th:float=float(t[2]) if t.size()>2 else 7.0
		var is_pink:bool=(int(t[3])==1) if t.size()>3 else false
		var lift:float=float(t[5]) if t.size()>5 else 0.0
		var idx:int=0
		if is_pink:
			idx=2
		elif tx<-125.0 or (absf(tx)>85.0 and rng.randf()<0.45):
			idx=3
		else:
			idx=0 if rng.randf()<0.55 else 1
		var rot_y=rng.randf_range(0.0,TAU)
		var base_h:float=specs[idx][1]
		# lift 只增加树高，树根始终稳稳埋入地面 y = -0.08，彻底杜绝悬空
		var sy=((th+lift)*1.06)/base_h
		var sxz=sy*rng.randf_range(0.92,1.12)
		var b=Basis(Vector3.UP,rot_y).scaled(Vector3(sxz,sy,sxz))
		buckets[idx].append(Transform3D(b,Vector3(tx,-0.08,tz)))

	for idx in range(specs.size()):
		var xforms:Array=buckets[idx]
		if xforms.is_empty():continue
		var sp=specs[idx]
		var packed:PackedScene=load(sp[0])
		if packed==null:continue
		var temp=packed.instantiate()
		var mesh:=_find_mesh(temp)
		temp.free()
		if mesh==null:continue
		var dup:Mesh=mesh.duplicate()
		var bark_mat=make_bark_material(sp[2])
		var leaf_mat=make_leaf_material(sp[3],sp[4],sp[5])
		if dup.get_surface_count()>0:dup.surface_set_material(0,bark_mat)
		if dup.get_surface_count()>1:dup.surface_set_material(1,leaf_mat)

		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=dup
		mm.instance_count=xforms.size()
		for i in range(xforms.size()):
			mm.set_instance_transform(i,xforms[i])

		var inst=MultiMeshInstance3D.new()
		inst.multimesh=mm
		inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if handheld else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(inst)

func make_foliage_mat(tex_path:String,tint:Color)->StandardMaterial3D:
	var m=StandardMaterial3D.new()
	m.albedo_texture=load(tex_path)
	m.albedo_color=tint
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold=0.45
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.roughness=0.86
	m.metallic=0.0
	return m

func setup_foliage(handheld:bool):
	# 严格限定在校园真实绿地与湖岸草坪内，绝不侵占水泥路、教学楼和操场跑道
	# [x_min, x_max, z_min, z_max, y_base, weight]
	var zones=[
		[-28.0,-10.2,-28.5,-19.5,0.025,2.2],
		[10.2,28.0,-28.5,-19.5,0.025,2.2],
		[-44.8,-38.8,83.5,112.5,0.025,1.6],
		[28.8,29.9,-61.8,-20.2,0.026,1.3],
		[54.1,55.2,-61.8,-20.2,0.026,1.3],
		[29.5,54.5,-62.0,-56.6,0.026,1.4],
		[29.5,54.5,-25.4,-19.8,0.026,1.4],
		[-199.0,-190.5,-112.0,26.0,0.018,1.8],
		[-189.0,-118.0,27.2,36.2,0.018,1.4],
	]
	var total_w=0.0
	for z in zones:total_w+=z[5]
	var rng=RandomNumberGenerator.new()
	rng.seed=9527

	var grass_mat=make_foliage_mat("res://assets/foliage/Grass.png",Color("94c966"))
	var flower_mat=make_foliage_mat("res://assets/foliage/Flowers.png",Color("ffffff"))
	var bush_mat=make_foliage_mat("res://assets/foliage/Bush_Leaves.png",Color("7ab854"))

	# [模型路径, 电脑数量, 手机数量, 最小缩放, 最大缩放, 材质数组]
	var packs=[
		["res://assets/foliage/Grass_Large_Extruded.fbx",380,110,0.85,1.45,[grass_mat]],
		["res://assets/foliage/Grass_Small.fbx",240,70,0.90,1.45,[grass_mat]],
		["res://assets/foliage/Flower_1_Clump.fbx",95,28,0.80,1.30,[flower_mat]],
		["res://assets/foliage/Flower_2_Clump.fbx",85,24,0.85,1.30,[flower_mat]],
		["res://assets/foliage/Plant_1.fbx",45,16,0.70,1.15,[flower_mat]],
		["res://assets/foliage/Bush_Flowers.fbx",40,16,0.85,1.35,[bush_mat,flower_mat]],
	]

	for pk in packs:
		var count:int=pk[2] if handheld else pk[1]
		if count<=0:continue
		var packed:PackedScene=load(pk[0])
		if packed==null:continue
		var temp=packed.instantiate()
		var mesh:=_find_mesh(temp)
		temp.free()
		if mesh==null:continue
		var dup:Mesh=mesh.duplicate()
		var mats:Array=pk[5]
		for si in range(min(dup.get_surface_count(),mats.size())):
			dup.surface_set_material(si,mats[si])
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=dup
		mm.instance_count=count
		for i in range(count):
			var r=rng.randf()*total_w
			var zn=zones[0]
			for z in zones:
				r-=z[5]
				if r<=0.0:
					zn=z
					break
			var px=rng.randf_range(zn[0],zn[1])
			var pz=rng.randf_range(zn[2],zn[3])
			var py:float=zn[4]-0.02
			var sc=rng.randf_range(pk[3],pk[4])
			var b=Basis(Vector3.UP,rng.randf_range(0.0,TAU)).scaled(Vector3(sc,sc*rng.randf_range(0.85,1.2),sc))
			mm.set_instance_transform(i,Transform3D(b,Vector3(px,py,pz)))
		var inst=MultiMeshInstance3D.new()
		inst.multimesh=mm
		inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.extra_cull_margin=220.0
		add_child(inst)

func update(t:float):
	for m in leaf_mats:
		m.set_shader_parameter("wind_time",t)

func _find_mesh(n:Node)->Mesh:
	if n is MeshInstance3D and n.mesh:return n.mesh
	for c in n.get_children():
		var m=_find_mesh(c)
		if m:return m
	return null
