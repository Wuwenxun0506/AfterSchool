extends Node3D

# 4 个独立公厕（东男/东女、西男/西女）的 50% 随机 3D 卡通便便：
# 靠近时转头盯人，离得近会发出搞笑“咯咯咯”笑声并弹跳抖动。

var items=[]
var stalls=[]
var laugh_player:AudioStreamPlayer
var global_cd=0.0
var mat_cache={}
var sphere_mesh:SphereMesh
var tip_mesh:CylinderMesh

func _ready():
	sphere_mesh=SphereMesh.new()
	sphere_mesh.radius=1.0
	sphere_mesh.height=2.0
	sphere_mesh.radial_segments=12
	sphere_mesh.rings=6
	tip_mesh=CylinderMesh.new()
	tip_mesh.bottom_radius=0.034
	tip_mesh.top_radius=0.004
	tip_mesh.height=0.056
	tip_mesh.radial_segments=8
	tip_mesh.rings=1
	laugh_player=AudioStreamPlayer.new()
	laugh_player.stream=load("res://poop_laugh.wav")
	laugh_player.volume_db=-22.0
	add_child(laugh_player)
	spawn_all()

func mat(hex):
	if not mat_cache.has(hex):
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(hex)
		m.roughness=0.55
		mat_cache[hex]=m
	return mat_cache[hex]

func add_ellipsoid(parent,pos,rad,hex):
	var mi=MeshInstance3D.new()
	mi.mesh=sphere_mesh
	mi.material_override=mat(hex)
	mi.position=pos
	mi.scale=rad
	parent.add_child(mi)

func make_poop(sc):
	var root=Node3D.new()
	# 三层棕色螺旋圆润叠层
	add_ellipsoid(root,Vector3(0,0.038*sc,0),Vector3(0.120,0.044,0.114)*sc,"6b4226")
	add_ellipsoid(root,Vector3(0,0.088*sc,0),Vector3(0.090,0.040,0.086)*sc,"7a4b2a")
	add_ellipsoid(root,Vector3(0,0.132*sc,0),Vector3(0.058,0.033,0.056)*sc,"875330")
	# 顶部微微歪斜的小尖尖
	var tip=MeshInstance3D.new()
	tip.mesh=tip_mesh
	tip.material_override=mat("875330")
	tip.position=Vector3(0.008*sc,0.168*sc,-0.004*sc)
	tip.rotation=Vector3(-0.14,0.0,-0.24)
	tip.scale=Vector3.ONE*sc
	root.add_child(tip)
	# 经典搞笑大眼睛 + 露齿笑嘴（朝向本地 +Z）
	for ex in [-0.030,0.030]:
		add_ellipsoid(root,Vector3(ex*sc,0.100*sc,0.075*sc),Vector3(0.022,0.026,0.013)*sc,"fff9ee")
		add_ellipsoid(root,Vector3(ex*sc,0.100*sc,0.086*sc),Vector3(0.011,0.013,0.008)*sc,"1f1a18")
	add_ellipsoid(root,Vector3(0,0.060*sc,0.098*sc),Vector3(0.036,0.014,0.011)*sc,"2a1810")
	add_ellipsoid(root,Vector3(0,0.065*sc,0.103*sc),Vector3(0.028,0.006,0.008)*sc,"fff9ee")
	return root

func spawn_all():
	var rng=RandomNumberGenerator.new()
	rng.randomize()
	var half=8.5
	# 东厕所 (96, 12.5, axis=1) 与西厕所 (-85.8, 25.5, axis=-1)，各有男(s=1)女(s=-1)两间
	for cfg in [[96.0,12.5,1.0],[-85.8,25.5,-1.0]]:
		var bx:float=cfg[0]
		var bz:float=cfg[1]
		var axis:float=cfg[2]
		for s in [-1.0,1.0]:
			for row in [1.0,half-1.17]:
				var fz:float=axis*s*(1.0 if row<3.0 else -1.0)
				var base_yaw:float=0.0 if fz>0.0 else PI
				for i in range(12):
					var su=4.2+i*1.6
					var sv=s*row
					var stall_pos=Vector3(bx+axis*su,0.098,bz+axis*sv)
					var has_poop=rng.randf()<0.5
					stalls.append({
						"pos":stall_pos,
						"base_yaw":base_yaw,
						"axis":axis,
						"count":1 if has_poop else 0,
					})
					if not has_poop:continue
					var ppos=Vector3(bx+axis*(su+rng.randf_range(-0.12,0.12)),0.098,bz+axis*(sv+rng.randf_range(-0.025,0.025)))
					var sc=rng.randf_range(0.92,1.25)
					var node=make_poop(sc)
					node.position=ppos
					node.rotation.y=base_yaw
					add_child(node)
					items.append({
						"node":node,
						"pos":ppos,
						"base_yaw":base_yaw,
						"laugh_cd":rng.randf_range(0.0,1.5),
						"giggle":0.0,
					})

func in_public_toilet(player_pos:Vector3)->bool:
	if player_pos.y>2.0:return false
	var east=player_pos.x>=95.5 and player_pos.x<=120.5 and player_pos.z>=3.8 and player_pos.z<=21.2
	var west=player_pos.x>=-110.5 and player_pos.x<=-85.5 and player_pos.z>=16.8 and player_pos.z<=34.2
	return east or west

func get_stall_at(player_pos:Vector3)->int:
	var best=-1
	var best_d2=0.92*0.92
	for idx in range(stalls.size()):
		var p:Vector3=stalls[idx]["pos"]
		if absf(player_pos.y-p.y)>1.6:continue
		var dx=player_pos.x-p.x
		var dz=player_pos.z-p.z
		var d2=dx*dx+dz*dz
		if d2<best_d2:
			best_d2=d2
			best=idx
	return best

func spawn_fresh_poop(stall_idx:int):
	if stall_idx<0 or stall_idx>=stalls.size():return
	var st:Dictionary=stalls[stall_idx]
	var cnt:int=int(st["count"])
	st["count"]=cnt+1
	var base_p:Vector3=st["pos"]
	var axis:float=float(st["axis"])
	# 如果坑里原本已经有屎，新拉出来的稍微错开一点摆在旁边，绝不重叠穿模
	var off_u=0.0 if cnt==0 else (0.24 if cnt%2==1 else -0.24)*minf(1.5,1.0+0.15*float(cnt))
	var ppos=Vector3(base_p.x+axis*off_u,0.098,base_p.z+randf_range(-0.025,0.025))
	var sc=randf_range(0.95,1.18)
	var node=make_poop(sc)
	node.position=ppos
	node.rotation.y=float(st["base_yaw"])
	add_child(node)
	items.append({
		"node":node,
		"pos":ppos,
		"base_yaw":float(st["base_yaw"]),
		"laugh_cd":0.5,
		"giggle":1.0,
	})

func is_dirty_spot(player_pos:Vector3)->bool:
	for it in items:
		var p:Vector3=it["pos"]
		if absf(player_pos.y-p.y)>1.6:continue
		var dx=player_pos.x-p.x
		var dz=player_pos.z-p.z
		if dx*dx+dz*dz<1.15*1.15:
			return true
	return false

func trigger_laugh_near(player_pos:Vector3,muted:bool):
	var best=null
	var best_d2=2.4*2.4
	for it in items:
		var p:Vector3=it["pos"]
		if absf(player_pos.y-p.y)>1.6:continue
		var dx=player_pos.x-p.x
		var dz=player_pos.z-p.z
		var d2=dx*dx+dz*dz
		if d2<best_d2:
			best_d2=d2
			best=it
	if best:
		best["giggle"]=1.15
		best["laugh_cd"]=5.8
		if not muted and laugh_player:
			laugh_player.pitch_scale=randf_range(0.95,1.12)
			laugh_player.play()
			global_cd=2.4

func update(dt:float,player_pos:Vector3,muted:bool):
	global_cd=maxf(0.0,global_cd-dt)
	for it in items:
		var p:Vector3=it["pos"]
		if absf(player_pos.y-p.y)>2.5:continue
		var dx=player_pos.x-p.x
		var dz=player_pos.z-p.z
		var d2=dx*dx+dz*dz
		if d2>256.0:continue
		var node:Node3D=it["node"]
		it["laugh_cd"]=maxf(0.0,it["laugh_cd"]-dt)
		# 靠近 5.5m 内会转头盯着玩家并微微仰望
		if d2<5.5*5.5:
			var target_yaw=atan2(dx,dz)
			node.rotation.y=lerp_angle(node.rotation.y,target_yaw,minf(1.0,dt*7.5))
			node.rotation.x=lerpf(node.rotation.x,-0.18,minf(1.0,dt*6.0))
		else:
			node.rotation.y=lerp_angle(node.rotation.y,it["base_yaw"],minf(1.0,dt*3.5))
			node.rotation.x=lerpf(node.rotation.x,0.0,minf(1.0,dt*3.5))
		# 离得近（< 2.15m）触发“咯咯咯、哈哈哈”笑声和弹跳
		if d2<2.15*2.15 and it["laugh_cd"]<=0.0 and global_cd<=0.0:
			it["laugh_cd"]=6.8
			it["giggle"]=1.15
			global_cd=2.5
			if not muted and laugh_player:
				laugh_player.pitch_scale=randf_range(0.95,1.12)
				laugh_player.play()
		# 笑的时候弹跳抖动
		if it["giggle"]>0.0:
			it["giggle"]=maxf(0.0,it["giggle"]-dt)
			var g:float=it["giggle"]
			var bounce=absf(sin(g*28.0))*0.20*minf(1.0,g*3.0)
			node.scale=Vector3(1.0+bounce*0.55,1.0-bounce*0.45,1.0+bounce*0.55)
			node.position.y=p.y+bounce*0.14
			node.rotation.z=sin(g*36.0)*0.12*minf(1.0,g*3.0)
		else:
			node.scale=Vector3.ONE
			node.position.y=p.y
			node.rotation.z=0.0
