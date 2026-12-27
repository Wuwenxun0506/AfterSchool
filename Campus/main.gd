extends Node3D

const Overlay=preload("res://overlay.gd")
const Player=preload("res://player.gd")
var avatar=Player.new()
var picker=preload("res://cast_menu.gd").new()
var rhythm=preload("res://toilet_rhythm.gd").new()
var body=CharacterBody3D.new()
var camera=Camera3D.new()
var hud=Overlay.new()
var sun=DirectionalLight3D.new()
var land=ShaderMaterial.new()
var env=Environment.new()
var font=SystemFont.new()
var kai=SystemFont.new()
var layout
var trees=[]
var round_beds=[]
var rooms=[]
var office_doors=[]
var dorm_doors=[]
var timber_doors=[]
var privacy_zones=[]
var restrooms=[]
var wash_left=0.
var wash_dirty=false
var wash_stall=-1
const WASH_DURATION=2.6
var toilet_poop:Node3D
var real_trees:Node3D
var lake_water:Node3D
var air_peak_y=0.0
var was_on_floor=true
var fall_lie_t=0.0
var rescue_t=0.0
var rescue_step=-1
var rescue_oyea_played=false
var rescue_teachers={} # teacher_id -> angle
var rescue_students={} # student_id -> angle
var sfx_aiya:AudioStreamPlayer
var sfx_oyea:AudioStreamPlayer
var sfx_shi_kick:AudioStreamPlayer
var sfx_xh=[]
var npc_taunt={} # 小黄专属欠揍挑衅状态
var xh_hit_idx=0
var xh_combo=0
var xh_fx_list=[]
var xh_fx_pool=[]
var xh_star_mesh:BoxMesh=null
var xh_orb_mesh:SphereMesh=null
var xh_ring_mesh:TorusMesh=null
var xh_mat_pink:StandardMaterial3D=null
var xh_mat_gold:StandardMaterial3D=null
const XH_LINES=[
	"没吃饭吗？就这点力气？",
	"哎呀！继续打呀，继续打！",
	"打得好爽呀！再来两拳！",
	"就这？给我挠痒痒呢！",
	"左边再来一拳！别停呀！",
	"嘿嘿嘿，根本打不动我！",
	"好舒服，用力点再打两下！",
	"打我呀打我呀，来打我呀！",
]
const RESCUE_LINES=[
	[23,"石主任","哎呀！同学千万冷静，别想不开啊，以后主任再也不踹你了！"],
	[4,"围观同学","哦耶，要放假了！！大家快看，学校要提前放假了！"],
	[27,"燕燕","哎呀！你们几个别瞎起哄！孩子别吓老师，我的教资还要不要了啊！！"],
	[25,"鸭梨","别跳别跳！这次数学卷子我不讲评了，全班都给及格行不行！"],
	[22,"刘主任","保教资要紧！都散开别喊放假了，快给同学顺顺气！"],
]
const SIT_KEY=-901
const NOTICE_KEY=-902
const DONATE_KEY=-903
const CLOSE_NOTICE_KEY=-904
var fun_mode=false
var notice_seen=false
var notice_wait=0.0
const HOUZI_ID=4
const NIUNIU_ID=7
const WANG_ID=29
const HANHAN_ID=30
var houzi_run=false
var houzi_dist=0.0
var houzi_chant_t=0.0
var houzi_chant=""
var houzi_last_beat=-1
var houzi_voice:AudioStreamPlayer

var crouching=false
var crouch_blend=0.0
var punch_t=0.0
var punch_hand=1
var shi_kick_t=0.0
var shi_kick_dir=Vector3.FORWARD
var shi_kicker:Node3D
var shi_kick_base_y=0.012
var chat=preload("res://campus_chat.gd").new()
var npc_ai=preload("res://npc_ai.gd").new()
var char_cache:={}
var door_grid={} # Vector2i -> Array of [kind, door] (0=office, 1=dorm, 2=timber)
var active_doors={} # door_id -> [kind, door]
var _door_seen_mark={}
var _door_tick_id=0
var _npc_frame_clock=0
var _npc_custom_tag={} # npc_id -> bool 标记是否临时覆盖了头顶名字标签
var enhanced_visuals=true # F2 可随时一键对比原版光影 / 焕新电影光影
var ai_debug=false # F3 可随时开关头顶实时 AI 状态透视
var npc_hits={}
var npc_recoil={}
var npc_flee={}
var npc_counter={}
var npc_hp={}
var player_hp=100.0
var player_hurt_t=0.0
var regen_delay=0.0
var cam_shake=0.0
var target_npc_id=-1
var target_npc_ttl=0.0
var hit_fx_list=[]
var hit_fx_pool=[]
var hit_fx_ring_mesh:TorusMesh=null
var hit_fx_spark_mesh:BoxMesh=null
var hit_fx_mat_normal:StandardMaterial3D=null
var hit_fx_mat_heavy:StandardMaterial3D=null
var home_panel=0 # 0=主页, 1=更新公告栏, 2=打赏收款码

func _ensure_hit_fx_assets():
	if hit_fx_ring_mesh!=null:return
	hit_fx_ring_mesh=TorusMesh.new()
	hit_fx_ring_mesh.inner_radius=0.08
	hit_fx_ring_mesh.outer_radius=0.14
	hit_fx_ring_mesh.rings=14
	hit_fx_ring_mesh.ring_segments=6
	hit_fx_spark_mesh=BoxMesh.new()
	hit_fx_spark_mesh.size=Vector3(0.032,0.22,0.032)
	for heavy in [false,true]:
		var m=StandardMaterial3D.new()
		m.albedo_color=Color("fff4b8")
		m.emission_enabled=true
		m.emission=Color("ffba3b" if heavy else "ffe169")
		m.emission_energy_multiplier=1.8
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		if heavy:hit_fx_mat_heavy=m
		else:hit_fx_mat_normal=m

func _create_hit_fx_node()->Node3D:
	_ensure_hit_fx_assets()
	var root=Node3D.new()
	var ring=MeshInstance3D.new()
	ring.mesh=hit_fx_ring_mesh
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.rotation.x=PI*0.5
	root.add_child(ring)
	for i in range(6):
		var sp=MeshInstance3D.new()
		sp.mesh=hit_fx_spark_mesh
		sp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a=float(i)*TAU/6.0+randf_range(-0.2,0.2)
		sp.rotation=Vector3(randf_range(-0.4,0.4),a,PI*0.35)
		root.add_child(sp)
	add_child(root)
	return root

func spawn_hit_fx(pos:Vector3,is_heavy:bool=false):
	var root:Node3D=hit_fx_pool.pop_back() if not hit_fx_pool.is_empty() else _create_hit_fx_node()
	var mat=hit_fx_mat_heavy if is_heavy else hit_fx_mat_normal
	for ci in range(root.get_child_count()):
		var mi=root.get_child(ci) as MeshInstance3D
		if mi:
			mi.material_override=mat
			if ci>0:mi.scale=Vector3(1.0,1.28 if is_heavy else 0.92,1.0)
	root.position=pos
	root.scale=Vector3.ONE*0.55
	root.rotation.y=randf_range(0.0,TAU)
	root.visible=true
	hit_fx_list.append({"node":root,"t":0.28,"dur":0.28})

func update_hit_fx(dt:float):
	for i in range(hit_fx_list.size()-1,-1,-1):
		var fx:Dictionary=hit_fx_list[i]
		fx["t"]=float(fx["t"])-dt
		var node:Node3D=fx["node"]
		if float(fx["t"])<=0.0:
			node.visible=false
			hit_fx_pool.append(node)
			hit_fx_list.remove_at(i)
		else:
			var p=1.0-float(fx["t"])/float(fx["dur"])
			var sc=0.55+p*2.1
			node.scale=Vector3.ONE*sc
			node.rotation.y+=dt*8.0
	update_xh_taunt_fx(dt)

func _ensure_xh_fx_assets():
	if xh_star_mesh!=null:return
	xh_star_mesh=BoxMesh.new()
	xh_star_mesh.size=Vector3(0.085,0.085,0.085)
	xh_orb_mesh=SphereMesh.new()
	xh_orb_mesh.radius=0.055
	xh_orb_mesh.height=0.11
	xh_ring_mesh=TorusMesh.new()
	xh_ring_mesh.inner_radius=0.38
	xh_ring_mesh.outer_radius=0.48
	xh_ring_mesh.rings=18
	xh_ring_mesh.ring_segments=6
	xh_mat_pink=StandardMaterial3D.new()
	xh_mat_pink.albedo_color=Color("ff6eb4")
	xh_mat_pink.emission_enabled=true
	xh_mat_pink.emission=Color("ff4fa3")
	xh_mat_pink.emission_energy_multiplier=1.9
	xh_mat_pink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	xh_mat_gold=StandardMaterial3D.new()
	xh_mat_gold.albedo_color=Color("ffe45e")
	xh_mat_gold.emission_enabled=true
	xh_mat_gold.emission=Color("ffbf2e")
	xh_mat_gold.emission_energy_multiplier=2.0
	xh_mat_gold.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED

func _create_xh_fx_node()->Node3D:
	_ensure_xh_fx_assets()
	var root=Node3D.new()
	var ring=MeshInstance3D.new()
	ring.mesh=xh_ring_mesh
	ring.material_override=xh_mat_gold
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.rotation.x=PI*0.5
	ring.position.y=0.14
	root.add_child(ring)
	for i in range(10):
		var mi=MeshInstance3D.new()
		mi.mesh=xh_orb_mesh if i%2==0 else xh_star_mesh
		mi.material_override=xh_mat_pink if i%2==0 else xh_mat_gold
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	add_child(root)
	return root

func spawn_xh_taunt_fx(pos:Vector3,combo:int):
	var root:Node3D=xh_fx_pool.pop_back() if not xh_fx_pool.is_empty() else _create_xh_fx_node()
	root.position=pos
	root.visible=true
	var heavy:bool=combo>=3
	var ring:=root.get_child(0) as MeshInstance3D
	if ring:
		ring.visible=true
		ring.material_override=xh_mat_pink if combo%2==0 else xh_mat_gold
		ring.scale=Vector3.ONE*(1.25 if heavy else 0.92)
	var dirs:Array=[]
	for i in range(1,root.get_child_count()):
		var ang:float=float(i-1)*TAU/10.0+randf_range(-0.18,0.18)
		var spd:float=randf_range(0.55,1.15)*(1.25 if heavy else 1.0)
		var up:float=randf_range(1.15,2.05)
		dirs.append(Vector3(cos(ang)*spd,up,sin(ang)*spd))
		var ch:=root.get_child(i) as MeshInstance3D
		if ch:
			ch.position=Vector3(cos(ang)*0.22,1.15+randf_range(-0.15,0.28),sin(ang)*0.22)
			ch.scale=Vector3.ONE*(1.28 if heavy else 1.0)
	xh_fx_list.append({"node":root,"t":0.95,"dur":0.95,"dirs":dirs})

func update_xh_taunt_fx(dt:float):
	for i in range(xh_fx_list.size()-1,-1,-1):
		var fx:Dictionary=xh_fx_list[i]
		fx["t"]=float(fx["t"])-dt
		var node:Node3D=fx["node"]
		if float(fx["t"])<=0.0:
			node.visible=false
			xh_fx_pool.append(node)
			xh_fx_list.remove_at(i)
		else:
			var p:float=1.0-float(fx["t"])/float(fx["dur"])
			var ring:=node.get_child(0) as MeshInstance3D
			if ring:
				ring.rotation.y+=dt*7.5
				var rs:float=0.85+p*1.15
				ring.scale=Vector3(rs,rs,rs)
				ring.position.y=0.14+p*0.45
			var dirs:Array=fx["dirs"]
			var shrink:float=maxf(0.05,1.0-p*0.85)
			for ci in range(1,node.get_child_count()):
				var ch:=node.get_child(ci) as MeshInstance3D
				if ch:
					var dv:Vector3=dirs[ci-1]
					ch.position+=dv*dt*(1.0-p*0.45)
					ch.rotation+=Vector3(dt*6.0,dt*9.0,dt*5.0)
					ch.scale=Vector3.ONE*shrink

func damage_player(amount:float,knock_dir:Vector3=Vector3.ZERO):
	player_hp=maxf(0.0,player_hp-amount)
	player_hurt_t=0.45
	regen_delay=5.0
	cam_shake=maxf(cam_shake,0.16)
	if knock_dir.length()>0.05:
		body.velocity.x=knock_dir.x*5.2
		body.velocity.z=knock_dir.z*5.2
	if player_hp<=0.0:
		player_hp=100.0
		toast="体力不支倒下了！稍作休息已恢复满血"
		timer=3.0
		body.velocity=Vector3.ZERO

func ensure_tears(actor)->Node3D:
	var tears=actor.torso.get_node_or_null("TearsFX")
	if tears==null:
		tears=Node3D.new()
		tears.name="TearsFX"
		actor.torso.add_child(tears)
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color("6ecbff")
		mat.emission_enabled=true
		mat.emission=Color("4db8ff")
		mat.emission_energy_multiplier=0.55
		mat.roughness=0.15
		var drop=SphereMesh.new()
		drop.radius=0.022
		drop.height=0.068
		for s in [-1.0,1.0]:
			for k in range(2):
				var mi=MeshInstance3D.new()
				mi.mesh=drop
				mi.material_override=mat
				mi.position=Vector3(s*0.105,1.43-k*0.085,-0.275)
				tears.add_child(mi)
	return tears

func toggle_crouch():
	if home or paused or map_on or furniture.active or wash_left>0 or houzi_run:return
	crouching=not crouching
	if crouching:clear_sprint()

var escape_capsule=CapsuleShape3D.new()

func clear_between(a:Vector3,b:Vector3)->bool:
	if absf(a.y-b.y)>1.25:return false
	var eye=Vector3.UP*1.05
	var ray=PhysicsRayQueryParameters3D.create(a+eye,b+eye,1|4)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

# Sweep a full body through short steps. Also check support so fleeing
# actors cannot cross the open side of a landing or float over stairs.
func escape_step(pos:Vector3,dir:Vector3,length:float)->Vector3:
	var space=get_world_3d().direct_space_state
	var q=PhysicsShapeQueryParameters3D.new()
	q.shape=escape_capsule
	q.collision_mask=1|4
	var left=length
	while left>.0001:
		var distance=minf(.16,left)
		var goal=pos+dir*distance
		var floor_ray=PhysicsRayQueryParameters3D.create(goal+Vector3.UP*.32,goal-Vector3.UP*.36,1)
		var ground=space.intersect_ray(floor_ray)
		if ground.is_empty() or ground.normal.y<.66:break
		goal.y=ground.position.y+.015
		if absf(goal.y-pos.y)>.245:break
		var center=Vector3.UP*.99
		q.transform=Transform3D(Basis.IDENTITY,pos+center)
		q.motion=goal-pos
		if space.cast_motion(q)[0]<.999:break
		q.motion=Vector3.ZERO
		q.transform=Transform3D(Basis.IDENTITY,goal+center)
		if not space.intersect_shape(q,1).is_empty():break
		pos=goal
		left-=distance
	return pos

# 统一地面贴合：室外大平地（碰撞面 ~0.057，视觉地砖 0.000~0.014）落到 0.012 紧贴视觉地砖，室内/楼梯/桥梁贴紧真实支撑面
func snap_ground_y(pos:Vector3,fallback_y:float=0.012)->float:
	if not is_inside_tree():return fallback_y
	var space=get_world_3d().direct_space_state
	var ray=PhysicsRayQueryParameters3D.create(Vector3(pos.x,pos.y+1.15,pos.z),Vector3(pos.x,pos.y-2.2,pos.z),1)
	var hit=space.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y<0.55:return fallback_y
	var gy:float=hit.position.y
	if absf(gy-0.057)<0.015:return 0.012
	return gy

# 在 origin 附近按优先方向寻找无墙遮挡且脚下有真实地面的安全站位（杜绝石主任/老师刷在栏杆外悬空）
func find_safe_actor_pos(origin:Vector3,pref_dir:Vector3,dist:float)->Vector3:
	var base_dir:=Vector3(pref_dir.x,0.0,pref_dir.z)
	if base_dir.length_squared()<0.001:base_dir=Vector3.FORWARD
	else:base_dir=base_dir.normalized()
	if not is_inside_tree():
		return Vector3(origin.x+base_dir.x*dist,snap_ground_y(origin,origin.y),origin.z+base_dir.z*dist)
	var space=get_world_3d().direct_space_state
	var base_y:float=snap_ground_y(origin,origin.y)
	for d_mul in [1.0,0.68,0.42]:
		var cur_d:float=dist*d_mul
		for ang in [0.0,0.55,-0.55,1.15,-1.15,2.0,-2.0,PI]:
			var dir:Vector3=base_dir.rotated(Vector3.UP,ang)
			var cand:Vector3=Vector3(origin.x+dir.x*cur_d,origin.y,origin.z+dir.z*cur_d)
			var wall_ray=PhysicsRayQueryParameters3D.create(origin+Vector3(0,1.05,0),cand+Vector3(0,1.05,0),1|4)
			if not space.intersect_ray(wall_ray).is_empty():continue
			var floor_ray=PhysicsRayQueryParameters3D.create(cand+Vector3(0,1.15,0),cand-Vector3(0,1.85,0),1)
			var ground=space.intersect_ray(floor_ray)
			if ground.is_empty() or ground.normal.y<0.65:continue
			if absf(ground.position.y-origin.y)>0.95:continue
			var gy:float=0.012 if absf(ground.position.y-0.057)<0.015 else ground.position.y
			return Vector3(cand.x,gy,cand.z)
	return Vector3(origin.x,base_y,origin.z)

func flee_move(actor,fd:Dictionary,dt:float)->float:
	var step=minf(.8,6.6*dt)
	var old=actor.position
	if fd["t"]>3.25:
		var dir:Vector3=fd["dir"]
		for turn in [0.,PI/4.,-PI/4.,PI/2.,-PI/2.,PI]:
			var heading=dir.rotated(Vector3.UP,turn)
			var dest=escape_step(old,heading,step)
			if dest.distance_squared_to(old)<.0000001:continue
			if turn!=0.:fd["path"].append(old)
			fd["dir"]=heading
			actor.position=dest
			break
	else:
		# Retrace corners instead of snapping across walls back to the route.
		var path:Array=fd["path"]
		if not path.is_empty():
			var v:Vector3=path.back()-old
			v.y=0.
			if v.length()<.03:path.pop_back()
			else:
				fd["dir"]=v.normalized()
				actor.position=escape_step(old,fd["dir"],minf(v.length(),step*1.2))
				if actor.position.distance_to(old)<.0001:path.clear()
	return actor.position.distance_to(old)/maxf(dt,.001)

func do_punch(hand_side:int=0):
	if not fun_mode:return
	if home or paused or map_on or furniture.active or wash_left>0 or punch_t>0.0:return
	if school and (school.sleeping or school.food.dining or school.group.joined):return
	punch_t=0.38
	punch_hand=hand_side if hand_side!=0 else -punch_hand
	# 检查是否真正击中前方 NPC（虚空挥拳不触发任何惩罚）
	var fwd=Vector3(-sin(avatar.rotation.y),0.0,-cos(avatar.rotation.y)).normalized()
	var hit_actor=null
	for p in students:
		var actor=p[0]
		if not actor.visible:continue
		var diff=actor.position-body.position
		diff.y=0.0
		if diff.length()<2.15 and diff.length()>0.1 and fwd.dot(diff.normalized())>0.25 and clear_between(body.position,actor.position):
			hit_actor=actor
			break
	if hit_actor==null:
		return
	sound(0)
	var hid:int=hit_actor.index
	var away=(hit_actor.position-body.position)
	away.y=0.0
	if away.length()<0.05:away=fwd
	else:away=away.normalized()
	# 隐藏彩蛋：打小黄（id == 12）触发专属超欠揍剧情，绝不逃跑、越打越爽、越打越贱！
	if hid==12:
		npc_hp[hid]=100.0
		target_npc_id=hid
		target_npc_ttl=4.5
		xh_combo=xh_combo+1 if npc_taunt.has(hid) else 1
		cam_shake=maxf(cam_shake,0.14 if xh_combo>=3 else 0.10)
		spawn_hit_fx(hit_actor.position+Vector3(0,1.22,0),xh_combo>=3)
		spawn_xh_taunt_fx(hit_actor.position,xh_combo)
		var line:String=XH_LINES[xh_hit_idx%XH_LINES.size()]
		if not muted and sfx_xh.size()==3:
			var xp:AudioStreamPlayer=sfx_xh[xh_hit_idx%3]
			xp.pitch_scale=clampf(0.98+float(xh_combo-1)*0.045,0.96,1.28)
			xp.play()
		var style:int=xh_hit_idx%4
		xh_hit_idx+=1
		var base_y:float=float(npc_taunt[hid]["base_y"]) if npc_taunt.has(hid) else snap_ground_y(hit_actor.position,hit_actor.position.y)
		npc_taunt[hid]={"t":2.8,"style":style,"hit_t":0.24,"combo":xh_combo,"line":line,"base_y":base_y}
		chat.say_from(hid,"小黄",line,3.4)
	else:
		var cur_hp:float=float(npc_hp.get(hid,100.0))
		cur_hp=maxf(0.0,cur_hp-35.0)
		npc_hp[hid]=cur_hp
		target_npc_id=hid
		target_npc_ttl=4.5
		cam_shake=maxf(cam_shake,0.11)
		spawn_hit_fx(hit_actor.position+Vector3(0,1.22,0),cur_hp<=5.0)
		var react:String=npc_ai.decide_combat_reaction(hid,Player.TEACHERS.has(hid),cur_hp,hit_actor.position.distance_to(body.position))
		if react=="flee":
			# 血量见底或胆小同学受重击：触发流泪特效并哭着被打跑，逃跑后恢复满血
			npc_hp[hid]=100.0
			npc_flee[hid]={"t":6.5,"dir":away,"path":[hit_actor.position]}
			npc_recoil.erase(hid)
			npc_counter.erase(hid)
			chat.on_cry(hid,Player.NAMES[hid])
		elif react=="counter":
			# 性格勇敢/中高血量反手还击一拳！
			npc_counter[hid]={"t":0.52,"hit_done":false}
			npc_recoil.erase(hid)
			chat.on_counter(hid,Player.NAMES[hid])
		else:
			# 受击后退并抬手格挡反制
			npc_recoil[hid]={"t":0.48,"dir":away}
			chat.on_hit(hid,Player.NAMES[hid])
	# 分层防穿墙感知目击：仅当老师在真实视野/近距无墙遮挡下看到打架时触发石主任飞踹；同时触发周围同学围观/惊呼反应
	var seen:bool=npc_ai.notify_fight_event(get_world_3d().direct_space_state,body.position,hid,students,Player.TEACHERS,school.staff if school else {},fun_mode)
	if seen:
		if school:
			school.director.catch_fight(self)
		else:
			trigger_shi_kick()

func trigger_shi_kick():
	if shi_kick_t>0.0:return
	shi_kick_t=0.95
	crouching=false
	clear_sprint()
	var fwd=Vector3(-sin(avatar.rotation.y),0.0,-cos(avatar.rotation.y)).normalized()
	shi_kick_dir=-fwd
	shi_kicker=null
	for p in students:
		if p[0].index==23:
			shi_kicker=p[0]
			break
	if shi_kicker==null:
		if not npc_ids.has(23):
			npc_ids.append(23)
			sync_students()
		for p in students:
			if p[0].index==23:
				shi_kicker=p[0]
				break
	if shi_kicker:
		shi_kicker.visible=true
		var safe_shi:Vector3=find_safe_actor_pos(body.position,fwd,1.55)
		shi_kicker.position=safe_shi
		shi_kick_base_y=safe_shi.y
		var face_v:Vector3=body.position-safe_shi
		face_v.y=0.0
		if face_v.length_squared()>0.01:
			shi_kicker.rotation.y=atan2(-face_v.x,-face_v.z)
		else:
			shi_kicker.rotation.y=atan2(fwd.x,fwd.z)
	chat.say_from(23,"石主任","敢在学校动手打架？吃我一脚！",3.5)
	toast="被老师看到了！石主任过来踹了你一脚（HP -25）"
	timer=3.0
	damage_player(25.0,shi_kick_dir)
	spawn_hit_fx(body.position+Vector3(0,1.1,0),true)
	if not muted and sfx_shi_kick:sfx_shi_kick.play()

func apply_punch_pose(actor):
	# 左勾拳 (punch_hand=-1) / 右勾拳 (punch_hand=1)：抬肘横扫上扬勾拳
	var p=clampf(1.0-punch_t/0.38,0.0,1.0)
	var thrust=sin(p*PI)
	var swing=sin(clampf(p*1.25,0.0,1.0)*PI)
	actor.torso.rotation.y=-punch_hand*0.46*thrust
	actor.torso.rotation.x=-0.10*thrust
	for arm in actor.limbs:
		var side:float=arm[4]
		if signf(side)==signf(punch_hand):
			arm[2].rotation.x=1.42*thrust
			arm[2].rotation.z=side*(0.38-0.85*swing)
			arm[3].rotation.x=1.18*thrust
		else:
			arm[2].rotation.x=0.35*thrust
			arm[3].rotation.x=1.25*thrust

func build_chant_wav()->AudioStreamWAV:
	# 清脆有节奏的操场“一-二-一”口令提示音（后续可一键替换为真人语音）
	var rate=22050
	var dur=0.52
	var total=int(rate*dur)
	var data=PackedByteArray()
	data.resize(total*2)
	var notes=[[0.01,0.11,660.0],[0.16,0.11,780.0],[0.31,0.16,880.0]]
	var ph=0.0
	for i in range(total):
		var t=float(i)/float(rate)
		var smp=0.0
		for n in notes:
			if t>=n[0] and t<n[0]+n[1]:
				var u=(t-n[0])/n[1]
				var env=sin(u*PI)*pow(1.0-u,0.25)
				ph+=TAU*n[2]/float(rate)
				smp+=sin(ph)*env*0.42
		var v=clampi(int(smp*32767.0),-32768,32767)
		data[i*2]=v&255
		data[i*2+1]=(v>>8)&255
	var w=AudioStreamWAV.new()
	w.format=AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate=rate
	w.stereo=false
	w.data=data
	return w

func in_playground():
	if not fun_mode:return false
	if not body or home or paused or map_on or furniture.active or wash_left>0:return false
	if avatar.index in [HOUZI_ID,WANG_ID]:return false
	if school and school.exercise():return false
	return body.position.x>-204.0 and body.position.x<-112.0 and body.position.z>-122.0 and body.position.z<14.0

func toggle_houzi_run():
	if houzi_run:
		stop_houzi_run(true)
		return
	if not in_playground():return
	var changed=false
	for rid in [HOUZI_ID,WANG_ID]:
		if not npc_ids.has(rid):
			npc_ids.append(rid)
			changed=true
	if changed:sync_students()
	houzi_run=true
	houzi_dist=0.0
	houzi_chant_t=0.0
	houzi_last_beat=-1
	houzi_chant="一二一！"
	crouching=false
	sprinting=true
	sound(1)

func stop_houzi_run(show_msg=false):
	if not houzi_run:return
	houzi_run=false
	houzi_chant=""
	clear_sprint()
	for p in students:
		if p[0].index in [HOUZI_ID,WANG_ID]:
			p[5].text=Player.NAMES[p[0].index]
			p[5].font_size=52
			p[5].modulate=Color("fff9e8")
	if show_msg:
		toast="猴子减肥结束！三人共跑 %d 米"%roundi(houzi_dist)
		timer=2.6

func apply_run_arms(actor):
	var sw=-cos(actor.phase+.5)
	for arm in actor.limbs:
		var side:float=arm[4]
		arm[2].rotation.x=sw*side*0.95+0.25
		arm[2].rotation.z=-side*0.18
		arm[3].rotation.x=1.35+sw*side*0.18

func near_water():
	if not body or home or paused or map_on or furniture.active:return false
	var p=body.position
	return p.x> -64.37 and p.x< -62.9 and (absf(p.z-106.7)<1.5 or absf(p.z-110.35)<1.5) and p.y<11.2

func drink_water():
	toast="已接水，喝了一口温水"
	timer=1.75
	sound(1)

func in_restroom():
	if not body or home or paused or map_on or furniture.active:return false
	for area in restrooms:
		if area.has_point(body.position):return true
	return false

func ensure_face_blood(actor)->Node3D:
	var b=actor.torso.get_node_or_null("FaceBloodFX")
	if b==null:
		b=Node3D.new()
		b.name="FaceBloodFX"
		actor.torso.add_child(b)
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color("d62828")
		mat.roughness=0.35
		var drop=SphereMesh.new()
		drop.radius=0.022
		drop.height=0.055
		# 额角擦伤 + 脸颊流血小痕迹（卡通风格）
		for cfg in [
			[Vector3(0.085,1.56,-0.255),Vector3(1.1,0.9,0.4)],
			[Vector3(0.095,1.49,-0.260),Vector3(0.65,1.6,0.35)],
			[Vector3(-0.045,1.39,-0.262),Vector3(0.75,1.4,0.35)],
		]:
			var mi=MeshInstance3D.new()
			mi.mesh=drop
			mi.material_override=mat
			mi.position=cfg[0]
			mi.scale=cfg[1]
			b.add_child(mi)
	return b

func start_teacher_rescue():
	if rescue_t>0.0:return
	rescue_t=9.5
	fall_lie_t=5.5
	rescue_step=-1
	rescue_oyea_played=false
	crouching=false
	clear_sprint()
	stop_houzi_run(false)
	body.velocity=Vector3.ZERO
	player_hp=100.0
	if school:
		school.life.mood=minf(100.0,school.life.mood+20.0)
		school.director.anger=0
		school.director.hunting=false
		school.director.truant_sec=0.0
	# 确保全校 6 位老师本人都在 students 列表中（绝不造分身！）
	var need_sync=false
	for tid in Player.TEACHERS:
		if not npc_ids.has(tid):
			npc_ids.append(tid)
			need_sync=true
	if need_sync:sync_students()
	rescue_teachers.clear()
	rescue_students.clear()
	var t_idx=0
	var cand_students=[]
	for p in students:
		var actor=p[0]
		var id:int=actor.index
		if id in Player.TEACHERS:
			var ang=float(t_idx)*TAU/float(Player.TEACHERS.size())+0.3
			rescue_teachers[id]=ang
			# 若老师本人太远则从附近安全地面位置快速冲刺进场（绝不悬空、绝不留分身）
			if actor.position.distance_to(body.position)>15.0 or absf(actor.position.y-body.position.y)>1.8:
				actor.position=find_safe_actor_pos(body.position,Vector3(cos(ang),0.0,sin(ang)),9.5)
			else:
				actor.position.y=snap_ground_y(actor.position,actor.position.y)
			t_idx+=1
		else:
			cand_students.append([actor.position.distance_to(body.position),id,actor])
	cand_students.sort_custom(func(a,b):return a[0]<b[0])
	# 挑离你最近的 4 位学生本人凑过来起哄“哦耶，要放假了！”
	var pick_n=mini(4,cand_students.size())
	for k in range(pick_n):
		var sid:int=cand_students[k][1]
		var sactor=cand_students[k][2]
		var sang=float(k)*TAU/float(max(1,pick_n))+0.75
		rescue_students[sid]=sang
		if sactor.position.distance_to(body.position)>18.0 or absf(sactor.position.y-body.position.y)>1.8:
			sactor.position=find_safe_actor_pos(body.position,Vector3(cos(sang),0.0,sin(sang)),10.5)
		else:
			sactor.position.y=snap_ground_y(sactor.position,sactor.position.y)
	ensure_face_blood(avatar).visible=true
	toast="从二楼摔下！老师们亲自飞奔护教资，旁边同学开始起哄放假！"
	timer=4.0
	if not muted and sfx_aiya:sfx_aiya.play()

func update_teacher_rescue(dt:float):
	if fall_lie_t>0.0:
		fall_lie_t=maxf(0.0,fall_lie_t-dt)
		if fall_lie_t<=0.0:
			avatar.rotation.x=0.0
			avatar.position.y=0.0
			ensure_face_blood(avatar).visible=false
	if rescue_t<=0.0:return
	rescue_t=maxf(0.0,rescue_t-dt)
	if not rescue_oyea_played and rescue_t<=7.4:
		rescue_oyea_played=true
		if not muted and sfx_oyea:sfx_oyea.play()
	var step=mini(RESCUE_LINES.size()-1,int(floor((9.5-rescue_t)/1.85)))
	if step!=rescue_step:
		rescue_step=step
		var ln=RESCUE_LINES[step]
		chat.say_from(ln[0],ln[1],ln[2],2.3)
	if rescue_t<=0.0:
		for p in students:
			var id:int=p[0].index
			if rescue_teachers.has(id) or rescue_students.has(id):
				p[5].text=Player.NAMES[id]
				p[5].font_size=52
				p[5].modulate=Color("fff9e8")
				if school:school.group.nav_pos[id]=p[0].position
		rescue_teachers.clear()
		rescue_students.clear()
		ensure_face_blood(avatar).visible=false
		toast="全体老师拼死保住了教资！情绪已安抚（心情 +20，石主任怒气清零）" if school else "全体老师拼死保住了教资！情绪已安抚，请珍爱生命"
		timer=4.0

func use_restroom():
	if not in_restroom() or wash_left>0:return
	wash_stall=-1
	if fun_mode and toilet_poop and toilet_poop.in_public_toilet(body.position):
		wash_stall=toilet_poop.get_stall_at(body.position)
		if wash_stall<0:
			toast="不能在过道乱拉！请走进蹲坑隔间站到坑位上再按 E"
			timer=2.6
			return
	wash_left=WASH_DURATION if fun_mode else 2.0
	wash_dirty=fun_mode and toilet_poop!=null and toilet_poop.is_dirty_spot(body.position)
	body.velocity=Vector3.ZERO
	clear_sprint()
	if fun_mode and wash_dirty and toilet_poop:
		toilet_poop.trigger_laugh_near(body.position,muted)

func pose_squat(dt):
	var p=clampf(1.0-wash_left/WASH_DURATION,0.0,1.0)
	var k=1.0
	if p<0.18:k=sin((p/0.18)*PI*0.5)
	elif p>0.82:k=sin(((1.0-p)/0.18)*PI*0.5)
	avatar.animate(dt,0.0,false)
	avatar.seated_dress(k>0.25)
	avatar.position.y=-0.34*k
	avatar.torso.rotation.x=-0.22*k
	for arm in avatar.limbs:
		arm[0].rotation.x=1.62*k
		arm[0].rotation.z=arm[4]*0.14*k
		arm[1].rotation.x=-2.02*k
		arm[2].rotation.x=0.78*k
		arm[2].rotation.z=-arm[4]*0.10*k
		arm[3].rotation.x=0.92*k

const BOYS=1
const GIRLS=2
var yaw=0.0
var pitch=-.09
var distance=5.2
var first=false
var evening=false
var map_on=false
var map_choice=0
const Gate=preload("res://south_gate.gd")
var front_gate=Gate.new()
var east_gate=Gate.new()
var paused=false
var clean=false
var started=false
var home=false
var home_choice=0
var home_time=0.
var senior_student=-1
var school=null
var counters=[]
var furniture=preload("res://furniture.gd").new()

func furniture_input(key):
	if paused or map_on:return false
	if key in [SIT_KEY,KEY_E,KEY_F]:furniture.nearby(body.position)
	if key==KEY_F:
		furniture.cycle()
		return true
	var want_sit=(key==SIT_KEY) or (key==KEY_E and Input.is_key_pressed(KEY_CTRL))
	if want_sit and (furniture.active or not furniture.choices.is_empty()):
		crouching=false
		if not furniture.active and school and school.recitation() and furniture.choices[furniture.index][1]=="坐下":
			toast=school.title()+"期间请站立朗读"
			timer=1.65
		else:furniture.use(self)
		return true
	return furniture.active and key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SPACE]

func commute_visitor(door):
	if school and school.minute<390. and door.access==0:
		var origin=door.closed_at
		if (origin.z< -70 and origin.y<1.) or (absf(origin.z-31.)<.4 and absf(origin.y-3.66)<.3):
			for id in school.group.nav_pos:
				var pos=school.group.nav_pos[id]
				if absf(pos.z-origin.z)<1.78 and absf(pos.x-origin.x)<.88 and absf(pos.y-origin.y)<1.:
					return pos
	return body.position

func door_visitor(door):
	if school and door.position.x>=-5 and door.position.x<35 and door.position.z>30 and door.position.z<32 and door.position.y<4:
		var course=school.lessons_today
		if course.instructor>=0 and door is StaticBody3D and absf(course.at.x-door.closed_at.x)<1. and absf(course.at.z-door.closed_at.z)<1.84 and absf(course.at.y-door.closed_at.y)<1.:return course.at
		for staff in school.staff.values():
			var offset=staff.position-door.position
			if absf(offset.x)<1. and absf(offset.y)<1. and absf(offset.z)<1.8:return staff.position
	if door is StaticBody3D and door.get_script()==preload("res://dorm_door.gd"):return commute_visitor(door)
	return body.position


func begin_school(id):
	if id not in picker.students:return
	chat.active_id=-1
	chat.active_ttl=0.0
	chat.engaged_id=-1
	shi_kick_t=0.0
	shi_kicker=null
	fun_mode=true
	if toilet_poop:toilet_poop.visible=true
	senior_student=id
	school=preload("res://school_day.gd").new(id in Player.GIRLS)
	school.restore={"id":avatar.index,"at":body.position,"yaw":yaw,"pitch":pitch,"first":first,"evening":evening,"clean":clean,"distance":distance,"rotation":avatar.rotation}
	home=false
	first=false
	clean=false
	evening=false
	set_sun()
	body.position=school.spawn
	change_player(id)
	sync_students()
	school.group.setup(self)
	school.food.setup(self)
	wake_up()
	menu(true)
	hud.queue_redraw()

func return_at_second_gate():
	school.life.away=false
	school.life.returning=true
	school.clear_pass()
	body.position=Vector3(35.1,.09,66.525)
	body.velocity=Vector3.ZERO
	clear_sprint()
	yaw=-PI*.5
	pitch=-.08
	avatar.rotation=Vector3(0,yaw,0)
	evening=school.minute>=1080
	east_gate.set_fraction(1.)
	set_sun()
	camera_pos()
	toast="已到二门，向前走即可返校"
	timer=3.

func wake_up():
	body.position=school.spawn
	body.velocity=Vector3.ZERO
	yaw=0.
	pitch=-.04
	avatar.rotation.y=yaw
	evening=false
	set_sun()
	timer=0.
	camera_pos()

func leave_school():
	if school.food.dining:school.food.leave(self)
	school.food.cleanup()
	school.group.cleanup(self)
	school.director.cleanup()
	var saved=school.restore
	if school.book:school.book.queue_free()
	body.position=school.spawn
	change_player(saved.id)
	school=null
	sync_students()
	body.position=saved.at
	body.velocity=Vector3.ZERO
	avatar.rotation=saved.rotation
	yaw=saved.yaw
	pitch=saved.pitch
	first=saved.first
	clean=saved.clean
	distance=saved.distance
	evening=saved.evening
	timer=0.
	set_sun()

func lights_out():
	furniture.stand(self)
	school.sleeping=true
	school.reading=false
	if not school.director.sent_home:body.position=school.spawn
	body.velocity=Vector3.ZERO
	menu(true)
	hud.queue_redraw()

func school_input(key):
	if school.picking:
		if key in [KEY_ESCAPE,KEY_H]:
			show_home()
			home_choice=1
			picker.open(false,true)
		elif key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_TAB]:school.grade=17-school.grade
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_8,KEY_9]:
			if key==KEY_8:school.grade=8
			if key==KEY_9:school.grade=9
			if school.choose(rooms):
				school.group.assign_beds(self)
				menu(false)
				sound(1)
		return true
	if school.sleeping:
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_E]:
			var from_home=school.director.sent_home
			school.next_day()
			if from_home:
				return_at_second_gate()
			else:
				wake_up()
				school.life.morning(self)
			menu(false)
		elif key in [KEY_ESCAPE,KEY_HOME]:show_home()
		return true
	if school.timetable:
		if key in [KEY_ESCAPE,KEY_H,KEY_C,KEY_G,KEY_ENTER,KEY_KP_ENTER]:
			school.timetable=false
			menu(false)
		return true
	if key in [KEY_C,KEY_G] and not map_on:
		var door=school.lessons_today.door(body.position)
		if key==KEY_G and (paused or door==0):return true
		school.lessons_today.posted=door if key==KEY_G else 0
		school.timetable=true
		menu(true)
		return true
	if key in [KEY_T,KEY_R,KEY_N,KEY_TAB]:return true
	if key==KEY_L and not paused and not map_on:
		if school.minute>=1320 and school.in_bedroom(body.position):lights_out()
		return true
	if key==KEY_E:
		if not paused and not map_on:
			var id=school.apply_for_leave(body.position)
			if id==-2:
				timer=0.
			elif id>=0:
				toast="两位老师已签字，获得一次性假条" if school.leave_pass else Player.NAMES[id]+"已签字，请再找"+Player.NAMES[22 if id==23 else 23]
				timer=3.
				sound(1)
		return true
	if map_on:
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_M,KEY_ESCAPE,KEY_H]:menu(false)
		return true
	if not paused and key in [KEY_MINUS,KEY_KP_SUBTRACT,KEY_EQUAL,KEY_PLUS,KEY_KP_ADD]:
		school.speed=clampi(school.speed+(-1 if key in [KEY_MINUS,KEY_KP_SUBTRACT] else 1),0,school.SPEEDS.size()-1)
		return true
	return false

func advance_school(dt):
	var standing=not furniture.active and school.in_class(body.position) and body.is_on_floor() and body.velocity.length()<.08
	var old_time=school.minute
	var changed=school.tick(dt,standing)
	if enhanced_visuals and absf(school.minute-last_solar_time)>.5:set_sun()
	school.food.tick(self,school.minute-old_time)
	school.life.advance(self,school.minute-old_time)
	school.studying=not school.life.dozing and school.lesson() and furniture.sitting() and school.in_class(furniture.target)
	if changed:
		if not school.exercise() and school.group.joined:
			school.group.joined=false
			body.position.y=.09
			yaw=0.
			pitch=-.04
		if school.exercise():furniture.stand(self)
		if school.recitation() and furniture.sitting():furniture.stand(self)
		if not school.title().ends_with("节"):sound(1)
		if school.minute>=1080 and not evening:
			evening=true
			set_sun()
		if school.minute>=1350 and old_time<1350 and not school.life.returning and school.director.until<=school.minute and not school.in_bedroom(body.position):
			furniture.stand(self)
			body.position=school.spawn
			body.velocity=Vector3.ZERO
			camera_pos()
		if school.minute>=1800:lights_out()

var checked_version=false

func show_home():
	wash_left=0.
	crouching=false
	stop_houzi_run(false)
	if not notice_seen and not testing:
		home_panel=1
		notice_wait=3.0
	else:
		home_panel=0
		notice_wait=0.0
	furniture.stand(self)
	if school:leave_school()
	home=true
	home_choice=0
	menu(true)
	avatar.hide()
	for marker in markers:marker.hide()
	for route in students:route[0].hide()
	home_camera()
	hud.queue_redraw()

func home_camera():
	camera.position=Vector3(48.+.45*sin(home_time*.16),3.1,-33.)
	camera.look_at(Vector3(36.,2.5,-42.))

func handle_notice_panel(key)->bool:
	if home_panel==0:return false
	if key==DONATE_KEY or (key==KEY_D and home_panel==1):
		home_panel=2
		hud.queue_redraw()
		return true
	if home_panel==2 and key in [KEY_BACKSPACE,KEY_ESCAPE,CLOSE_NOTICE_KEY]:
		home_panel=1
		hud.queue_redraw()
		return true
	if home_panel==1 and key in [CLOSE_NOTICE_KEY,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER]:
		if notice_wait>0.0:return true
		notice_seen=true
		home_panel=0
		hud.queue_redraw()
		return true
	return true

func on_rhythm_closed():
	home=true
	menu(true)
	hud.queue_redraw()

func home_input(key):
	if handle_notice_panel(key):return
	match key:
		NOTICE_KEY,KEY_N:
			home_panel=1
			notice_wait=0.0
			hud.queue_redraw()
			return
		KEY_UP:home_choice=(home_choice+3)%4
		KEY_DOWN,KEY_TAB:home_choice=(home_choice+1)%4
		KEY_1,KEY_2,KEY_3,KEY_4:home_choice=key-KEY_1
		KEY_ENTER,KEY_KP_ENTER:pass
		KEY_Q:get_tree().quit()
		_:return
	if key in [KEY_UP,KEY_DOWN,KEY_TAB,KEY_Q]:return
	if home_choice==3:
		if lake_water:lake_water.update(home_time,camera,true)
		rhythm.open()
	elif home_choice==2:
		picker.open(false,true)
	else:
		fun_mode=(home_choice==1)
		if toilet_poop:toilet_poop.visible=fun_mode
		home=false
		camera_pos()
		menu(false)
		if not checked_version and not OS.has_feature("editor") and not testing:
			checked_version=true
			check_update()
	hud.queue_redraw()

const W_TAP_MS=300
var last_w_down=-1
var sprinting=false
var testing=false
var slope_blend=0.0
var students=[]
var markers=[]
var sounds=[]
var current=-1
var nearest=-1
var toast=""
var timer=0.0
var visited=[]
var muted=false
const SENS_FILE="user://sensitivity.txt"
var mouse_sens=1.0
var sens_drag=false
var perf_time=0.0
var perf_frames=0
var perf_hold=0.0
var screen_hz=60.0
var hud_clock=0
var elapsed=0.0
# Label, landing position, view yaw, stamp position, subtitle
var sites=[
 ["南大门",0,125,0,0,120,"双地球与校名石"],
 ["求真楼",0,96,0,0,77,"旗帜下的拱窗"],
 ["揽月楼",0,43,0,0,34,"从底层穿过教学楼"],
 ["腾飞楼",0,15,0,0,6,"教学楼前的白色楼牌"],
 ["湖心亭",42,-21,0,42,-41,"走过小桥去看荷花"],
 ["笃行楼",30,66.525,-90,78,66.525,"穿过车闸直行进入内院"],
 ["高一教室",96.88,86.85,0,98,75.525,"新开始，新征程"],
 ["西餐厅",-83,-13,0,-83,-37,"沿中间过道去取餐"],
 ["运动场",-165,-20,-16,-155,-53,"绿茵场的中圈"],
 ["篮球场",-90,-60,0,-85,-80,"篮架下的午后"],
 ["东餐厅",92,-15,0,92,-20,"玻璃雨棚下"],
 ["博闻楼",0,-17,0,0,-25,"博闻楼正门前"],
 ["宿舍区",82,-87,0,60,-95.5,"北门道路两侧的男女生小院"],
 ["志远楼",-36,69.5,90,-81,90.5,"走过广场西边的铁栅栏门"]
]
# Additional views are independent of the numbered stamp collection.
var lookouts=[
 ["求真楼北侧",3.6,41.32,177,.071],
 ["求真楼东棚",16.3,47.73,-153,-.117],
 ["澡堂公厕",81,4,-90,-.031],
 ["男生小院",60,-95.5,90,-.071],
 ["操场小门",-105,-19,90,-.065],
 ["西厕所",-76,25.5,90,-.055]
]
const VERSION="0.5.19"
const REPO="Wuwenxun0506/AfterSchool"
const PACKAGES={"Windows":"AfterSchool-Windows.zip","macOS":"AfterSchool-macOS.zip","Android":"AfterSchool-Android.apk"}
var available=""
var updater

func update_package():
	return "AfterSchool-Android-Parallel.apk" if OS.has_feature("parallel") else PACKAGES[OS.get_name()]


func check_update(fallback=false):
	if not PACKAGES.has(OS.get_name()):return
	var req=HTTPRequest.new()
	add_child(req)
	req.timeout=10
	req.body_size_limit=512000
	var url="https://api.github.com/repos/"+REPO+"/releases/latest"
	if fallback:
		url="https://github.com/"+REPO+"/releases/latest"
		req.max_redirects=0
	req.request_completed.connect(func(result,status,headers,body):
		req.queue_free()
		var newer=""
		if fallback:
			newer=redirect_version(status,headers,VERSION)
		elif result==HTTPRequest.RESULT_SUCCESS and status==200:
			newer=release_version(JSON.parse_string(body.get_string_from_utf8()),VERSION,update_package())
		else:
			check_update(true)
			return
		if newer=="":return
		while home or school or picker.visible:await get_tree().process_frame
		available=newer
		clear_touch()
		clear_sprint()
		sync_mouse_mode()
		hud.queue_redraw()
	)
	if req.request(url,["User-Agent: AfterSchool/"+VERSION])!=OK:
		req.queue_free()
		if not fallback:check_update(true)

static func redirect_version(status,headers,current):
	if status not in [301,302,303,307,308]:return ""
	var prefix="https://github.com/"+REPO+"/releases/tag/"
	for header in headers:
		if header.to_lower().begins_with("location:"):
			var location=header.substr(9).strip_edges()
			if location.begins_with(prefix):return newer_tag(location.substr(prefix.length()),current)
	return ""

static func newer_tag(tag,current):
	if not tag is String or not tag.begins_with("v"):return ""
	var parts=tag.substr(1).split(".")
	if parts.size()!=3:return ""
	var delta=0
	var local=current.split(".")
	for i in 3:
		if str(int(parts[i]))!=parts[i] or int(parts[i])<0:return ""
		if delta==0:delta=int(parts[i])-int(local[i])
	return tag.substr(1) if delta>0 else ""

static func release_version(info,current,package):
	if not info is Dictionary or info.get("draft",true) or info.get("prerelease",true):return ""
	if not info.get("assets") is Array:return ""
	for asset in info.assets:
		if asset is Dictionary and asset.get("name")==package and asset.get("state")=="uploaded":return newer_tag(info.get("tag_name",""),current)
	return ""

func update_input(e):
	var accept=false
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode not in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE]:return
		accept=e.keycode!=KEY_ESCAPE
	elif (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
		if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
		accept=hud.DOWNLOAD.has_point(e.position)
		if not accept and not hud.LATER.has_point(e.position):return
	else:return
	if accept:
		if not updater:
			updater=preload("res://updater.gd").new()
			add_child(updater)
			updater.start_update("https://github.com/"+REPO+"/releases/download/v"+available+"/",update_package())
			return
		if updater.busy:return
		if updater.failed:
			if OS.shell_open(updater.url)!=OK:OS.shell_open("https://github.com/"+REPO+"/releases/latest")
		else:
			OS.shell_open(updater.path)
			return
	if updater:
		if updater.request:updater.request.cancel_request()
		updater.queue_free()
		updater=null
	available=""
	sync_mouse_mode(true)
	hud.queue_redraw()

func _init_char_cache():
	if not char_cache.is_empty():return
	var sph:=SphereMesh.new()
	sph.radial_segments=12
	sph.rings=7
	char_cache={
		"sphere":sph,
		"box":BoxMesh.new(),
		"materials":{},
		"plaids":{},
	}

func _exit_tree():
	if npc_ai:
		npc_ai.agents.clear()
	char_cache.clear()

func _ready():
	_init_char_cache()
	avatar.shared_cache=char_cache
	escape_capsule.radius=.29
	escape_capsule.height=1.56
	get_window().title="放学以后 · 新郑实验高中    "+VERSION
	testing=OS.get_cmdline_user_args().has("cast") or OS.get_cmdline_user_args().has("check") or OS.get_cmdline_user_args().has("walk")
	if not testing and not handheld and OS.get_name()=="Windows":
		var usable=DisplayServer.screen_get_usable_rect(get_window().current_screen)
		var w=mini(1920,mini(usable.size.x-64,int((usable.size.y-108)*16./9.)))
		if w>=1280:
			get_window().size=Vector2i(w,w*9/16)
			get_window().position=usable.position+(usable.size-get_window().size)/2
	var hz=DisplayServer.screen_get_refresh_rate()
	screen_hz=clampf(hz if hz>0. else 60.,60.,120.)
	Engine.max_fps=60 if IS_WEB else 120
	if not testing:
		if handheld:Engine.physics_ticks_per_second=int(round(screen_hz))
		elif not IS_WEB:Engine.physics_ticks_per_second=120
	if handheld:
		get_viewport().msaa_3d=Viewport.MSAA_DISABLED
		get_viewport().scaling_3d_scale=.95
		RenderingServer.directional_shadow_atlas_set_size(2048,true)
		get_tree().quit_on_go_back=false
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","DengXian","SimHei"])
	font.font_weight=600
	kai.font_names=PackedStringArray(["KaiTi","STKaiti","Microsoft YaHei"])
	if handheld:
		font=preload("res://campus.ttf")
		kai=font
	read_campus()
	front_gate.position=Vector3(14.074,0,114.64)
	east_gate.position=Vector3(37.60,0,64.0685)
	east_gate.rotation.y=-PI*.5
	add_child(front_gate)
	add_child(east_gate)
	front_gate.block(self,Vector3(19.544,1.785,113.47),Vector3(.01,1.71,4.085),front_gate.glass)
	front_gate.block(self,Vector3(21.76,1.785,116.138),Vector3(3.14,1.71,.01),front_gate.glass)
	east_gate.block(self,Vector3(36.39,1.69,62.33),Vector3(.01,1.59,2.66),east_gate.glass)
	east_gate.block(self,Vector3(37.26,1.69,63.77),Vector3(1.55,1.59,.01),east_gate.glass)
	for pos in [Vector3(21.25,2.84,114.08),Vector3(37.85,2.36,62.36)]:
		var lamp=OmniLight3D.new()
		lamp.omni_range=3.8
		lamp.light_energy=.78
		lamp.light_color=Color("ffe5bc")
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=22
		lamp.distance_fade_length=8
		add_child(lamp)
		lamp.position=pos
	daylight()
	spring()
	add_child(body)
	var capsule=CapsuleShape3D.new()
	capsule.radius=.30
	capsule.height=1.81
	var shape=CollisionShape3D.new()
	shape.shape=capsule
	body.add_child(shape)
	shape.position.y=.92
	body.floor_snap_length=.38
	body.collision_layer=2
	body.collision_mask=1|4
	avatar.index=load_player()
	mouse_sens=load_sensitivity()
	body.add_child(avatar)
	add_child(camera)
	camera.current=true
	camera.near=.38
	camera.far=450
	camera.fov=62
	get_viewport().msaa_3d=Viewport.MSAA_2X if handheld else Viewport.MSAA_4X
	for i in range(3):
		var a=AudioStreamPlayer.new()
		add_child(a)
		a.stream=load("res://tone"+str(i)+".wav")
		a.volume_db=[-31,-10,-16][i]
		sounds.append(a)
	load_stamps()
	houzi_voice=AudioStreamPlayer.new()
	houzi_voice.stream=load("res://assets/sfx/yier_yi.wav")
	houzi_voice.volume_db=-10.0
	add_child(houzi_voice)
	sfx_aiya=AudioStreamPlayer.new()
	sfx_aiya.stream=load("res://assets/sfx/aiya.wav")
	sfx_aiya.volume_db=-8.0
	add_child(sfx_aiya)
	sfx_oyea=AudioStreamPlayer.new()
	sfx_oyea.stream=load("res://assets/sfx/oyea.wav")
	sfx_oyea.volume_db=-9.0
	add_child(sfx_oyea)
	sfx_shi_kick=AudioStreamPlayer.new()
	sfx_shi_kick.stream=load("res://assets/sfx/shi_kick.wav")
	sfx_shi_kick.volume_db=-8.0
	add_child(sfx_shi_kick)
	sfx_xh.clear()
	for i in range(1,4):
		var xp=AudioStreamPlayer.new()
		xp.stream=load("res://assets/sfx/xh_%d.wav"%i)
		xp.volume_db=-8.0
		add_child(xp)
		sfx_xh.append(xp)
	toilet_poop=preload("res://toilet_poop.gd").new()
	toilet_poop.visible=false
	add_child(toilet_poop)
	real_trees=preload("res://realistic_trees.gd").new()
	add_child(real_trees)
	real_trees.setup(trees,handheld)
	real_trees.set_sunset(1.0 if evening else 0.0)
	lake_water=preload("res://lake_water.gd").new()
	add_child(lake_water)
	lake_water.setup(handheld,get_world_3d(),env)
	if not handheld and not IS_WEB:
		contacts=preload("res://contact.gd").new()
		camera.add_child(contacts)
	visual_quality()
	for i in range(sites.size()):
		var q=sites[i]
		var p=Node3D.new()
		add_child(p)
		p.position=Vector3(q[4],1.17,q[5])
		var m=MeshInstance3D.new()
		var t=TorusMesh.new()
		t.inner_radius=.203
		t.outer_radius=.259
		t.rings=20
		t.ring_segments=8
		m.mesh=t
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=Color("ffcb57")
		m.material_override=mat
		p.add_child(m)
		m.rotation.x=PI*.5
		var star=Label3D.new()
		star.font=font
		star.text="★"
		star.font_size=64
		star.outline_size=3
		star.modulate=Color("fff2b0")
		star.pixel_size=.0049
		star.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		p.add_child(star)
		markers.append(p)
	load_roster()
	sync_students()
	var canvas=CanvasLayer.new()
	add_child(canvas)
	hud.game=self
	canvas.add_child(hud)
	picker.game=self
	canvas.add_child(picker)
	rhythm.game=self
	canvas.add_child(rhythm)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	travel(5 if OS.get_cmdline_user_args().has("entrance") else 0)
	if OS.get_cmdline_user_args().has("walk"):walk_check()
	elif testing and OS.get_cmdline_user_args().has("gait"):check_gait()
	elif testing and OS.get_cmdline_user_args().has("views"):check_rendering()
	elif testing and OS.get_cmdline_user_args().has("rhythm"):check_rhythm()
	elif OS.get_cmdline_user_args().has("west"):check_west()
	elif OS.get_cmdline_user_args().has("cast"):check_cast()
	elif testing:verify()
	else:show_home()
	sync_mouse_mode()
	print("READY ",get_child_count()," nodes")

func add_glazing(panes):
	# All panes share one transparent material, separate from the opaque campus mesh.
	var glass=glazing
	glass.shader=preload("res://glass.gdshader")
	glass.set_shader_parameter("sky_day",DAY_SKY)
	glass.set_shader_parameter("sky_late",SUNSET_SKY)
	var panel=BoxMesh.new()
	panel.size=Vector3.ONE
	panel.material=glass
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=panel
	batch.instance_count=panes.size()
	for i in panes.size():
		var p=panes[i]
		batch.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(p[3],p[4],p[5])),Vector3(p[0],p[1],p[2])))
	var windows=MultiMeshInstance3D.new()
	windows.multimesh=batch
	windows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(windows)

func add_desk_rows(mesh,groups):
	# Keep each classroom independently cullable while sharing the furniture mesh.
	for group in groups:
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=mesh
		batch.instance_count=group.size()
		for i in group.size():
			var p=group[i]
			batch.set_instance_transform(i,Transform3D(Basis(Vector3.UP,-PI*.5) if p.size()==4 else Basis.IDENTITY,Vector3(p[0],p[1],p[2])))
		var desks=MultiMeshInstance3D.new()
		desks.multimesh=batch
		desks.material_override=land
		desks.visibility_range_end=42
		add_child(desks)

func add_win_letters(positions):
	var glyph=TextMesh.new()
	glyph.font=font
	glyph.font_size=160
	glyph.pixel_size=.013
	glyph.depth=.275
	glyph.text="赢"
	var bounds=glyph.get_aabb()
	var factor=1.91/maxf(.001,bounds.size.y)
	var surface=ShaderMaterial.new()
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded;
varying float face;
void vertex(){face=abs(NORMAL.z);}
void fragment(){
	vec3 side=vec3(.59,.055,.034);
	vec3 lit=vec3(1.,.185,.083);
	ALBEDO=mix(side,lit,step(.96,face));
	EMISSION=vec3(.48,.074,.028)*step(.96,face);
}
"""
	surface.shader=shader
	for p in positions:
		var letter=MeshInstance3D.new()
		letter.mesh=glyph
		letter.material_override=surface
		letter.rotation.y=PI
		letter.scale=Vector3(factor,factor,1.)
		letter.position=Vector3(p[0]+bounds.get_center().x*factor,p[1]-bounds.position.y*factor,p[2])
		add_child(letter)
		var light=OmniLight3D.new()
		light.position=Vector3(p[0],p[1]+.74,p[2]+.12)
		light.light_color=Color("ff4720")
		light.light_energy=2.6
		light.omni_range=3.3
		light.distance_fade_enabled=true
		light.distance_fade_begin=29
		light.distance_fade_length=9
		add_child(light)

func wood_at(at,along_z,slide,width,height,access=0):
	var panel=preload("res://dorm_door.gd").new()
	panel.position=at
	panel.slide=slide
	panel.width=width
	panel.height=height
	panel.along_z=along_z
	panel.access=access
	if along_z:panel.rotation.y=-PI*.5
	add_child(panel)
	timber_doors.append(panel)

func group_for(id):
	return GIRLS if id in Player.GIRLS else BOYS

func restricted_zone(x1,z1,x2,z2,base,high,group):
	privacy_zones.append([AABB(Vector3(minf(x1,x2),base-.12,minf(z1,z2)),Vector3(absf(x2-x1),high,absf(z2-z1))),group])

func required_group(p):
	for zone in privacy_zones:
		if zone[0].has_point(p):return zone[1]
	return 0

func access_notice(group):
	toast="仅限女生进入" if group==GIRLS else "仅限男生进入"
	timer=1.25

const PAVE_TEX=preload("res://assets/ground/pavement_03.webp")
const ASPHALT_TEX=preload("res://assets/ground/asphalt_02.webp")
const GRASS_TEX=preload("res://assets/ground/aerial_grass_rock.webp")

func read_campus():
	var f=FileAccess.open("res://data/world.bin",FileAccess.READ)
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/scene.json"))
	var mat=land
	mat.shader=load("res://land.gdshader")
	mat.set_shader_parameter("pave_tex",PAVE_TEX)
	mat.set_shader_parameter("sky_day",DAY_SKY)
	mat.set_shader_parameter("sky_late",SUNSET_SKY)
	mat.set_shader_parameter("asphalt_tex",ASPHALT_TEX)
	mat.set_shader_parameter("grass_tex",GRASS_TEX)
	var img=Image.create_from_data(2112,1656,false,Image.FORMAT_L8,FileAccess.get_file_as_bytes("res://data/shade.bin"))
	img.generate_mipmaps()
	mat.set_shader_parameter("shade",ImageTexture.create_from_image(img))
	for chunk in range(f.get_32()):
		var count=f.get_32()
		var icount=f.get_32()
		var array=[]
		array.resize(Mesh.ARRAY_MAX)
		for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
			var xyz=f.get_buffer(count*12).to_float32_array()
			var vectors=PackedVector3Array()
			vectors.resize(count)
			for j in range(count):
				vectors[j]=Vector3(xyz[3*j],xyz[3*j+1],xyz[3*j+2])
			array[channel]=vectors
		var bytes=f.get_buffer(count*3)
		var colors=PackedColorArray()
		colors.resize(count)
		for j in range(count):
			colors[j]=Color8(bytes[3*j],bytes[3*j+1],bytes[3*j+2])
		array[Mesh.ARRAY_COLOR]=colors
		array[Mesh.ARRAY_INDEX]=f.get_buffer(icount*4).to_int32_array()
		var mesh_chunk=ArrayMesh.new()
		mesh_chunk.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,array)
		if data[8].has(str(chunk)):
			add_desk_rows(mesh_chunk,data[8][str(chunk)])
			continue
		var m=MeshInstance3D.new()
		m.mesh=mesh_chunk
		if chunk==data[10]:
			var steel=StandardMaterial3D.new()
			steel.vertex_color_use_as_albedo=true
			steel.metallic=.47
			steel.roughness=.34
			steel.emission_enabled=true
			steel.emission=Color("252b2d")
			m.material_override=steel
		else:
			m.material_override=mat
		add_child(m)
	layout=data[2]
	trees=data[4]
	rooms=data[5]
	furniture.load_layout(data)
	counters=data[12]
	if data.size()>13 and not handheld:add_lanterns(data[13])
	if data.size()>14 and not handheld and not IS_WEB:
		for light_point in data[14]:
			var pos=Vector3(light_point[0],light_point[1],light_point[2])
			var cell=Vector3i(floori(pos.x/8.),floori(pos.y/3.6),floori(pos.z/8.))
			if not fixture_cells.has(cell):fixture_cells[cell]=[]
			fixture_cells[cell].append(pos)
		for slot in 6:
			var fixture=SpotLight3D.new()
			fixture.rotation_degrees.x=-90.
			fixture.light_color=Color("fff3df")
			fixture.light_specular=.18
			fixture.spot_angle=68.
			fixture.spot_range=4.55
			fixture.spot_attenuation=.83
			fixture.spot_angle_attenuation=.72
			fixture.shadow_enabled=true
			fixture.shadow_bias=.018
			fixture.shadow_normal_bias=.68
			fixture.shadow_blur=2.
			fixture.visible=false
			add_child(fixture)
			room_pool.append(fixture)
	for entry in data[11]:
		var axis=entry[2]
		var side=entry[3]
		var group=BOYS if side>0 else GIRLS
		wood_at(Vector3(entry[0]-.14*axis,.066,entry[1]),true,-axis*side,1.97,2.59,group)
		restricted_zone(entry[0],entry[4],entry[0]+axis*24,entry[4]+side*axis*entry[5],0,entry[6],group)
		if entry[5]>8:restrooms.append(privacy_zones.back()[0])
	for level in 4:
		var h=level*3.6+.06
		for side in [-1,1]:
			wood_at(Vector3(-66.25+side*.56,h,110.52),false,side,1.04,2.10)
		restrooms.append(AABB(Vector3(-67.9,h-.12,110.72),Vector3(3.3,3.45,2.5)))
	for room in rooms:
		var base=room[4]*3.6+.06
		if room[5]=="志远楼教室":
			for d in room[6]:
				var lateral=abs(d[0]-d[2])>1
				if lateral:
					var edge=room[2] if d[0]>d[2] else room[0]
					wood_at(Vector3(edge+(.135 if d[0]>d[2] else -.135),base,d[1]),true,1 if d[1]<77 else -1,1.45,2.36)
				else:wood_at(Vector3(d[0],base,room[1]-.134),false,1 if d[0]<(room[0]+room[2])*.5 else -1,1.45,2.36)
		if room[5] in ["教室","小教室","高三八班","高三九班"]:
			for d in room[6]:
				wood_at(Vector3(d[0],base,room[3]+.134),false,1 if d[0]<(room[0]+room[2])*.5 else -1,1.45,2.36)
		if room[5] in ["男卫生间","女卫生间","卫生间"]:
			var group=int(room[7]) if room[5]=="卫生间" else (GIRLS if room[5]=="女卫生间" else BOYS)
			restricted_zone(room[0],room[1],room[2],room[3],base,3.6,group)
			restrooms.append(privacy_zones.back()[0])
			if room[5]!="卫生间":
				wood_at(Vector3(room[0]-.185,base,room[6][0][1]),true,1 if group==BOYS else -1,1.77,2.46,group)
		if room[5]=="八人间":
			var wood=preload("res://dorm_door.gd").new()
			var facing=room[7]
			var edge=room[1] if facing>0 else room[3]
			wood.position=Vector3((room[0]+room[2])*.5,room[4]*3.6+.06,edge-facing*.157)
			wood.slide=facing
			add_child(wood)
			dorm_doors.append(wood)
		if room[5]=="年级办公室" and int(room[3]) in [31,2]:
			var panel=preload("res://office_door.gd").new()
			panel.position=Vector3(room[6][0][0],base,room[3]+.154)
			add_child(panel)
			office_doors.append(panel)
		if room[5]=="教师办公室":
			var door=preload("res://office_door.gd").new()
			var approach=room[6][0]
			var side=signf(approach[2]-approach[0])
			door.position=Vector3((approach[0]+approach[2])*.5+side*.084,room[4]*3.6+.06,approach[1])
			door.rotation.y=PI*.5
			add_child(door)
			office_doors.append(door)
	_build_door_grid()
	add_glazing(data[6])
	add_win_letters(data[9])
	var walls=StaticBody3D.new()
	add_child(walls)
	# 湖心亭南北双向对称石桥弧形斜坡碰撞（南岸 z=-29 与北岸 z=-53 均无缝重叠亭基座碰撞，双向丝滑穿亭！）
	for s_dir in [1.0, -1.0]:
		var ramp=CollisionShape3D.new()
		var hull=ConvexPolygonShape3D.new()
		var points=PackedVector3Array()
		for i in range(14):
			var t=float(i)/13.0
			var y=.08+.38*t+.24*sin(t*PI)
			var bz=-41.0+s_dir*(12.0-float(i)*.62)
			for x in [40.3,43.7]:points.append(Vector3(x,y,bz))
		for x in [40.3,43.7]:
			points.append(Vector3(x,-.2,-41.0+s_dir*12.7))
			points.append(Vector3(x,-.2,-41.0+s_dir*2.4))
			points.append(Vector3(x,.034,-41.0+s_dir*12.55))
			points.append(Vector3(x,.45,-41.0+s_dir*2.5))
		hull.points=points
		ramp.shape=hull
		walls.add_child(ramp)
	for v in data[0]:
		var n=CollisionShape3D.new()
		n.shape=BoxShape3D.new()
		n.shape.size=Vector3(v[3],v[4],v[5])
		walls.add_child(n)
		n.position=Vector3(v[0],v[1],v[2])
	round_beds=data[7]
	for bed in round_beds:
		var curb=CollisionShape3D.new()
		curb.shape=CylinderShape3D.new()
		curb.shape.radius=bed[2]
		curb.shape.height=bed[3]
		curb.position=Vector3(bed[0],bed[3]*.5,bed[1])
		walls.add_child(curb)
	# The same slope primitive serves the office steps, both academic buildings and north drive.
	for r in data[3]:
		var flight=CollisionShape3D.new()
		var mesh=ConvexPolygonShape3D.new()
		var pts=PackedVector3Array()
		for dx in [-r[1]*.5,r[1]*.5]:
			for dy in [-.30,.0]:
				var along_x=r.size()>6 and r[6]
				for i in 2:
					var across=r[0]+dx
					var along=r[2+i]
					# The north drive is solid down to the ground at both exposed edges.
					var height=r[4+i]+dy
					if r.size()>7 and r[7] and dy<0:height=-.12
					pts.append(Vector3(along,height,across) if along_x else Vector3(across,height,along))
		mesh.points=pts
		flight.shape=mesh
		walls.add_child(flight)
	for v in data[1]:
		var label=Label3D.new()
		label.font=font if v[7]==0 else kai
		label.font_size=100
		label.pixel_size=v[4]/100
		label.text=v[3]
		# 提亮建筑招牌文字，浅色字配深描边、深色烤漆红字用同色提亮加粗，微外推 1.2cm 杜绝贴墙闪烁
		var base_col:=Color(v[5])
		var bright_col:=base_col.lightened(0.26)
		label.modulate=bright_col
		label.shaded=false
		if base_col.get_luminance()>0.48:
			label.outline_size=3
			label.outline_modulate=Color("1c1816")
		else:
			label.outline_size=3 if v[7] else 2
			label.outline_modulate=bright_col.darkened(0.18)
		label.double_sided=false
		label.alpha_cut=Label3D.ALPHA_CUT_DISCARD
		label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		label.visibility_range_end=145
		add_child(label)
		var face_dir:=Vector3.BACK.rotated(Vector3.UP,deg_to_rad(float(v[6])))
		label.position=Vector3(v[0],v[1],v[2])+face_dir*0.012
		label.rotation_degrees.y=v[6]
		if v.size()>8 and v[8]=="honour":
			var portrait=Sprite3D.new()
			portrait.texture=preload("res://honour.png")
			var size=portrait.texture.get_size()
			portrait.pixel_size=min(1.21/size.x,2.41/size.y)
			portrait.position=label.position+Vector3(0,.416,-.018)
			portrait.double_sided=false
			portrait.transparent=false
			portrait.visibility_range_end=132
			add_child(portrait)

func spring():
	for spot in [Vector3(98,3,64),Vector3(98,3,70),Vector3(-82,3.4,-29),Vector3(-83,3.4,-47),Vector3(-94,3.5,-38),Vector3(-71,3.5,-38)]:
		var bulb=OmniLight3D.new()
		bulb.position=spot
		bulb.omni_range=5.5 if spot.x>0 else 9.0
		bulb.light_color=Color("fff2d3")
		bulb.light_energy=.414
		bulb.distance_fade_enabled=true
		bulb.distance_fade_begin=28
		bulb.distance_fade_length=8
		add_child(bulb)
func daylight():
	var we=WorldEnvironment.new()
	we.environment=env
	add_child(we)
	add_child(sun)
	sun.shadow_enabled=true
	if handheld:
		sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance=72
		sun.directional_shadow_blend_splits=false
		sun.shadow_blur=1.0
	else:
		sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sun.directional_shadow_max_distance=148
		sun.directional_shadow_split_1=0.08
		sun.directional_shadow_split_2=0.22
		sun.directional_shadow_split_3=0.52
		sun.directional_shadow_blend_splits=true
		sun.directional_shadow_fade_start=0.82
		sun.shadow_blur=1.85
	sun.shadow_bias=.035
	sun.shadow_normal_bias=.92
	sun.light_angular_distance=.55
	land.set_shader_parameter("high_detail",0.0 if handheld else 1.0)
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var pm=ShaderMaterial.new()
	pm.shader=Shader.new()
	pm.shader.code="""
shader_type sky;
uniform sampler2D panorama : source_color, filter_linear, repeat_disable;
uniform sampler2D late_sky : source_color, filter_linear, repeat_disable;
uniform vec3 sun_dir;
uniform float dusk;
uniform float night;
uniform float sun_power;
void sky(){
	vec2 uv=SKY_COORDS;
	float edge=min(uv.x,1.0-uv.x);
	float u=clamp(uv.x,0.003,0.997);
	vec3 sky_color=texture(panorama,vec2(u,uv.y)).rgb;
	if(edge<0.025){
		vec3 other=texture(panorama,vec2(1.0-u,uv.y)).rgb;
		sky_color=mix(sky_color,other,0.5*(1.0-smoothstep(0.0,0.025,edge)));
	}
	vec3 sunset_sky=texture(late_sky,vec2(u,uv.y)).rgb;
	if(edge<.025)sunset_sky=mix(sunset_sky,texture(late_sky,vec2(1.-u,uv.y)).rgb,.5*(1.-smoothstep(0.,.025,edge)));
	sky_color=mix(sky_color,sunset_sky,dusk);
	float sun_dot=clamp(dot(EYEDIR,sun_dir),0.,1.);
	float horizon=pow(1.-clamp(EYEDIR.y,0.,1.),5.);
	vec3 haze=mix(vec3(.84,.9,.98),vec3(1.,.71,.47),dusk);
	sky_color=mix(sky_color,haze,horizon*.36);
	sky_color+=sun_power*haze*(.14*pow(sun_dot,10.)+.39*pow(sun_dot,120.)+.57*pow(sun_dot,1650.)+.8*smoothstep(.99991,.99997,sun_dot));
	sky_color=mix(sky_color,sky_color*vec3(.12,.19,.32)+vec3(.015,.03,.075),night);
	COLOR=sky_color;
}
"""
	pm.set_shader_parameter("panorama",DAY_SKY)
	pm.set_shader_parameter("late_sky",SUNSET_SKY)
	env.sky.sky_material=pm
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled=true
	env.fog_sky_affect=0.0
	set_sun()
const DAY_SKY=preload("res://assets/sky/day_sky.png")
const SUNSET_SKY=preload("res://assets/sky/sunset_sky.png")
# Lighting shared by all campus modes. The reflection camera sees the world, not the contact pass.
var contacts
var glazing=ShaderMaterial.new()
var lanterns=[]
var last_solar_time=-1000.
var lamp_material=StandardMaterial3D.new()

func add_lanterns(positions):
	var glow_map=GradientTexture2D.new()
	var falloff=Gradient.new()
	falloff.offsets=PackedFloat32Array([0.,.16,.35,.64,1.])
	falloff.colors=PackedColorArray([Color(1.,.89,.62,.55),Color(1.,.74,.37,.29),Color(1.,.64,.24,.12),Color(1.,.56,.19,.038),Color(1.,.48,.12,0.)])
	glow_map.gradient=falloff
	glow_map.fill=GradientTexture2D.FILL_RADIAL
	glow_map.fill_from=Vector2(.5,.5)
	glow_map.fill_to=Vector2(1.,.5)
	glow_map.width=128
	glow_map.height=128
	lamp_material.albedo_texture=glow_map
	lamp_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	lamp_material.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	lamp_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp_material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	var halo=QuadMesh.new()
	halo.size=Vector2(3.35,3.35)
	halo.material=lamp_material
	for coords in positions:
		var bulb=OmniLight3D.new()
		bulb.position=Vector3(coords[0],4.82,coords[1])
		bulb.light_color=Color("ffbf74")
		bulb.omni_range=9.6
		bulb.omni_attenuation=1.16
		bulb.light_specular=.3
		bulb.distance_fade_enabled=true
		bulb.distance_fade_begin=23.
		bulb.distance_fade_length=14.
		add_child(bulb)
		lanterns.append(bulb)
		var glow=MeshInstance3D.new()
		glow.mesh=halo
		glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.position=Vector3.UP*.45
		glow.visibility_range_end=100.
		bulb.add_child(glow)

# Keep shadow maps local to the room in view. Cross-fade lamps at the edge of the pool.
var room_pool=[]
var fixture_cells={}
var previous_focus=Vector3.INF
func room_lighting(force=false):
	if room_pool.is_empty():return
	var eye=camera.global_position
	var focus=eye-camera.global_basis.z*2.8
	focus.y=eye.y
	if not force and focus.distance_squared_to(previous_focus)<.016:return
	previous_focus=focus
	var candidates=[]
	if enhanced_visuals:
		var cell=Vector3i(floori(focus.x/8.),floori(focus.y/3.6),floori(focus.z/8.))
		for dx in [-1,0,1]:
			for dz in [-1,0,1]:
				for pos in fixture_cells.get(cell+Vector3i(dx,0,dz),[]):
					if pos.distance_squared_to(focus)<36.:candidates.append(pos)
	candidates.sort_custom(func(a,b):return focus.distance_squared_to(a)<focus.distance_squared_to(b))
	var limit=focus.distance_to(candidates[6]) if candidates.size()>6 else 6.
	for i in room_pool.size():
		var light=room_pool[i]
		light.visible=i<candidates.size()
		if not light.visible:continue
		light.position=candidates[i]
		light.light_energy=(.225 if not evening else .235)*(1.-smoothstep(limit-1.8,limit,focus.distance_to(light.position)))

func visual_quality():
	var ultra=enhanced_visuals and not handheld and not IS_WEB
	if contacts:contacts.visible=ultra
	if rhythm.stage_built:rhythm.set_visual_quality(ultra)
	room_lighting(true)
	if not handheld and not IS_WEB:
		get_viewport().msaa_3d=Viewport.MSAA_8X if ultra else Viewport.MSAA_2X
		RenderingServer.directional_shadow_atlas_set_size(8192 if ultra else 4096,true)
		sun.directional_shadow_split_1=.075
		sun.directional_shadow_split_2=.205
		sun.directional_shadow_split_3=.49
		sun.directional_shadow_max_distance=156. if ultra else 105.
		sun.shadow_normal_bias=.48 if ultra else .9
		sun.shadow_bias=.024 if ultra else .035
		sun.shadow_blur=1.65 if ultra else 1.
		if lake_water:
			lake_water.reflect_vp.size=Vector2i(1536,864) if ultra else Vector2i(768,432)
			lake_water.reflect_vp.msaa_3d=Viewport.MSAA_2X if ultra else Viewport.MSAA_DISABLED
	land.set_shader_parameter("high_detail",1. if ultra else 0.)
	glazing.set_shader_parameter("quality",1. if ultra else 0.)
	if real_trees:real_trees.set_enhanced(enhanced_visuals)
	set_sun()

func set_sun():
	var ultra=enhanced_visuals and not handheld and not IS_WEB
	var dusk=1. if evening else 0.
	var night=0.
	var morning=0.
	var elevation=19. if evening else 40.
	var azimuth=55. if evening else -36.
	if school and ultra:
		var minute=float(school.minute)
		last_solar_time=minute
		var t=clampf((minute-350.)/790.,0.,1.)
		morning=1.-smoothstep(360.,515.,minute)
		dusk=smoothstep(959.,1110.,minute)
		night=smoothstep(1110.,1200.,minute)
		elevation=9.+49.*sin(t*PI)
		azimuth=lerpf(-82.,82.,t)
	# Keep the original two manual lighting presets outside the school timetable.
	var warm=maxf(dusk,morning*.74)
	var lit=maxf(dusk,morning*.33)
	sun.rotation_degrees=Vector3(-elevation,azimuth,0.)
	sun.light_color=Color("ffefd9").lerp(Color("ffad65"),warm).lerp(Color("b1ccff"),night)
	sun.light_energy=lerpf(.61,.585,warm)*(1.-.82*night)
	env.ambient_light_color=Color("d8e7ff").lerp(Color("b6c3ee"),warm).lerp(Color("92aae0"),night)
	env.ambient_light_energy=lerpf(.47,.415,warm)-.085*night
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure=1.
	env.adjustment_enabled=ultra
	env.adjustment_contrast=1.045
	env.adjustment_saturation=.96
	env.adjustment_brightness=1.018
	env.glow_enabled=false
	env.fog_mode=Environment.FOG_MODE_EXPONENTIAL
	env.fog_density=.00162+warm*.00073
	env.fog_light_color=Color("bcdaee").lerp(Color("ffcfaa"),warm).lerp(Color("7889b4"),night)
	env.fog_sun_scatter=.19
	if not ultra:
		sun.light_color=Color("ffb773" if evening else "fff1df")
		sun.light_energy=.474 if evening else .404
		env.ambient_light_energy=.52 if evening else .61
	var sun_to_sky=sun.basis.z.normalized()
	var m=env.sky.sky_material
	for mat in [land,glazing,m]:
		mat.set_shader_parameter("dusk",warm)
		mat.set_shader_parameter("night",night)
	land.set_shader_parameter("sunset",lit)
	land.set_shader_parameter("sun_dir",sun_to_sky)
	m.set_shader_parameter("sun_dir",sun_to_sky)
	m.set_shader_parameter("sun_power",1. if ultra else 0.)
	for lamp in lanterns:
		lamp.visible=ultra and lit>.015
		lamp.light_energy=lit*(1.93+night*.62)
	lamp_material.albedo_color=Color(1.,1.,1.,lit)
	if real_trees:real_trees.set_sunset(warm)
	if lake_water:
		lake_water.set_lighting(lit,sun_to_sky)
		lake_water.water_mat.set_shader_parameter("sunset",warm)
		lake_water.water_mat.set_shader_parameter("night",night)
# Indexed by the saved player ID, independently of display order.
# Each person has a fixed route, so filtering never moves anyone else.
const ROUTES=[
	["南门广场",-15,99,15,99],
	["揽月楼前",-46,41,-7,41],
	["腾飞楼前",21,13,51,13],
	["湖心亭东侧",59,-54,59,-18],
	["运动场",-164,-76,-164,-24],
	["求真楼东侧",28,99,31,73],
	["求真楼北侧",6,36,38,36],
	["腾飞楼前",-14,12.5,8,12.5],
	["西餐厅前",-82,-14,-104,-14],
	["篮球场南侧",-87,-61,-72,-61],
	["腾飞楼西侧",-42,11,-12,11],
	["笃行楼内院",68,73,87,73],
	["博闻楼前",-26,-14,23,-14],
	["宿舍区",5,-94.27,51,-94.27],
	["东餐厅附近",63,-56,63,-26],
	["揽月楼东侧",14,41,44,41],
	["腾飞楼前",-6,13,16,13],
	["揽月楼东侧",39,38,51,38],
	["揽月楼前",-25,39,-8,39],
	["湖心亭东侧",61,-51,61,-22],
	["南门广场",-14,97,14,97],
	["运动场",-162,-74,-162,-26],
	["腾飞楼前",22,11,49,11],
	["揽月楼前",8,36.4,35,36.4],
	["揽月楼前",3,38,23,38],
	["揽月楼前",10,39,34,39],
	["腾飞楼前",3,9,27,9],
	["揽月楼前",-36,38,-11,38],
	["教学区",60,15,60,32],
	["运动场",-156,-72,-156,-24],
	["牛牛身旁",-14,12.5,8,12.5],
	["志远楼前",-93,93,-68,93],
	["樱花广场",-94,13,-64,13]
]
const LEGACY_ROSTER_FILE="user://npc_roster.json"
const PREVIOUS_ROSTER="user://npc_roster_v2.json"
const V3_ROSTER="user://npc_roster_v3.json"
const V4_ROSTER="user://npc_roster_v4.json"
const V5_ROSTER="user://npc_roster_v5.json"
const ROSTER_FILE="user://npc_roster_v6.json"
var npc_ids=[]
func load_roster():
	npc_ids=Player.ORDER.duplicate()
	if testing:return
	var raw=""
	var v3=false
	var legacy=false
	var previous=false
	if OS.has_feature("web"):
		raw=JavaScriptBridge.eval("window.readRoster()",true)
		if raw=="":
			raw=JavaScriptBridge.eval("window.readV3Roster()",true)
			v3=raw!=""
		if raw=="":
			previous=true
			raw=JavaScriptBridge.eval("window.readPreviousRoster()",true)
		if raw=="":
			legacy=true
			raw=JavaScriptBridge.eval("window.readLegacyRoster()",true)
	elif FileAccess.file_exists(ROSTER_FILE):
		raw=FileAccess.get_file_as_string(ROSTER_FILE)
	elif FileAccess.file_exists(V5_ROSTER):
		raw=FileAccess.get_file_as_string(V5_ROSTER)
	elif FileAccess.file_exists(V4_ROSTER):
		raw=FileAccess.get_file_as_string(V4_ROSTER)
	elif FileAccess.file_exists(V3_ROSTER):
		v3=true
		raw=FileAccess.get_file_as_string(V3_ROSTER)
	elif FileAccess.file_exists(PREVIOUS_ROSTER):
		previous=true
		raw=FileAccess.get_file_as_string(PREVIOUS_ROSTER)
	elif FileAccess.file_exists(LEGACY_ROSTER_FILE):
		legacy=true
		raw=FileAccess.get_file_as_string(LEGACY_ROSTER_FILE)
	if not raw is String or raw=="":return
	var saved=JSON.parse_string(raw)
	if not saved is Array:return
	var valid=[]
	for id in saved:
		if typeof(id) not in [TYPE_INT,TYPE_FLOAT] or id!=int(id):return
		if int(id) in Player.ORDER and not valid.has(int(id)):valid.append(int(id))
	if not OS.has_feature("web") and not FileAccess.file_exists(V5_ROSTER) and not FileAccess.file_exists(ROSTER_FILE) and not valid.has(31):valid.append(31)
	if not valid.has(WANG_ID):valid.append(WANG_ID)
	if not valid.has(HANHAN_ID):valid.append(HANHAN_ID)
	if not FileAccess.file_exists(ROSTER_FILE) and not valid.has(32):valid.append(32)
	# Preserve custom selections. Only an old full list opts in to new arrivals.
	if legacy and valid.size()==15 and not valid.has(15) and not valid.has(16):return
	if previous and valid.size()==17 and not valid.has(17):return
	if previous and valid.size()==18 and not valid.has(18):return
	if v3 and valid.size()==19 and valid.all(func(id):return id<19):return
	npc_ids=valid

func set_roster(ids):
	npc_ids=ids.duplicate()
	sync_students()
	if testing:return true
	var data=JSON.stringify(npc_ids)
	if OS.has_feature("web"):
		return JavaScriptBridge.eval("window.writeRoster("+data+")",true)
	var file=FileAccess.open(ROSTER_FILE,FileAccess.WRITE)
	if not file:return false
	file.store_string(data)
	file.flush()
	var saved=file.get_error()==OK
	file.close()
	return saved

func sync_students():
	var active=[]
	for id in Player.ORDER:
		if id!=avatar.index and (npc_ids.has(id) or school!=null):active.append(id)
	for route in students.duplicate():
		var actor=route[0]
		if actor.index in active:
			active.erase(actor.index)
		else:
			students.erase(route)
			remove_child(actor)
			actor.queue_free()
	for id in active:
		var r=ROUTES[id]
		var src=Vector3(r[1],.012,r[2])
		var dst=Vector3(r[3],.012,r[4])
		var actor=Player.new()
		actor.shared_cache=char_cache
		actor.index=id
		actor.visible=false
		add_child(actor)
		var tag=Label3D.new()
		tag.font=font
		tag.text=Player.NAMES[id]
		tag.font_size=52
		tag.outline_size=12
		tag.modulate=Color("fff9e8")
		tag.outline_modulate=Color("112d41")
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		tag.position.y=2.16
		tag.double_sided=true
		tag.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		actor.add_child(tag)
		var length=src.distance_to(dst)
		var offset=length*(.5 if id==0 else fposmod(id*.618+.23,1.))
		students.append([actor,src,dst,length,offset,tag])


func load_player():
	var raw=""
	if not testing:
		if OS.has_feature("web"):
			raw=str(JavaScriptBridge.eval("window.readPlayer()",true))
		elif FileAccess.file_exists("user://player.txt"):
			raw=FileAccess.get_file_as_string("user://player.txt")
	if raw.is_valid_int() and int(raw)>=0 and int(raw)<Player.NAMES.size():return int(raw)
	return Player.ORIGINAL

func load_sensitivity():
	var raw=""
	if not testing:
		if IS_WEB:
			raw=str(JavaScriptBridge.eval("window.readSens()",true))
		elif FileAccess.file_exists(SENS_FILE):
			raw=FileAccess.get_file_as_string(SENS_FILE)
	if raw.is_valid_float():return clampf(snappedf(raw.to_float(),Overlay.SENS_STEP),Overlay.SENS_MIN,Overlay.SENS_MAX)
	return 1.0

func save_sensitivity():
	if testing:return
	if IS_WEB:
		JavaScriptBridge.eval("window.writeSens("+str(mouse_sens)+")",true)
	else:
		var f=FileAccess.open(SENS_FILE,FileAccess.WRITE)
		if f:f.store_string("%.2f"%mouse_sens)

func set_sensitivity(v):
	var next=clampf(snappedf(v,Overlay.SENS_STEP),Overlay.SENS_MIN,Overlay.SENS_MAX)
	if is_equal_approx(next,mouse_sens):return
	mouse_sens=next
	save_sensitivity()

func change_player(i):
	furniture.stand(self)
	var restriction=required_group(body.position)
	if restriction!=0 and restriction!=group_for(i):
		toast="请离开后切换角色"
		timer=1.8
		return false
	if i==avatar.index:return true
	var old=avatar
	avatar=Player.new()
	avatar.shared_cache=char_cache
	avatar.index=i
	avatar.rotation=old.rotation
	avatar.visible=old.visible
	body.remove_child(old)
	old.queue_free()
	body.add_child(avatar)
	avatar.phase=old.phase
	avatar.blend=old.blend
	avatar.gait_pace=old.gait_pace
	avatar.previous_heading=avatar.rotation.y
	sync_students()
	if not testing and not school:
		if OS.has_feature("web"):
			JavaScriptBridge.eval("window.writePlayer("+str(i)+")",true)
		else:
			var file=FileAccess.open("user://player.txt",FileAccess.WRITE)
			if file:file.store_string(str(i))
	return true

func load_stamps():
	if not testing and FileAccess.file_exists("user://tour.save"):
		var data=JSON.parse_string(FileAccess.get_file_as_string("user://tour.save"))
		if data is Array:
			for n in data:
				if int(n)>=0 and int(n)<sites.size() and not visited.has(int(n)):visited.append(int(n))
func sound(i):
	if not muted and not testing:
		sounds[i].pitch_scale=randf_range(.92,1.07)
		sounds[i].play()
func stamp():
	if nearest<0:return
	if not visited.has(nearest):
		visited.append(nearest)
		if not testing:
			var f=FileAccess.open("user://tour.save",FileAccess.WRITE)
			if f:f.store_string(JSON.stringify(visited))
		toast="已收集  ·  "+sites[nearest][0] if visited.size()<sites.size() else "实高纪念册已集齐！"
		timer=2.6
		sound(1)
func clear_sprint():
	last_w_down=-1
	sprinting=false

func travel(i):
	stop_houzi_run(false)
	furniture.stand(self)
	clear_sprint()
	var p=sites[i] if i<sites.size() else lookouts[i-sites.size()]
	body.position=Vector3(p[1],.085,p[2])
	body.velocity=Vector3.ZERO
	yaw=deg_to_rad(p[3])
	avatar.rotation.y=yaw
	pitch=-.035 if i==0 else -.16
	if i in [1,2,3,5]:pitch=.029
	if i==5:pitch=.016
	if i==13 or i==12:pitch=-.038
	if i>=sites.size():pitch=p[4]
	if i==6:pitch=-.13
	if i==0 and not first:distance=max(5.75,distance)
	timer=0
	camera_pos()
func menu(pause_now,show_map=false):
	clear_sprint()
	clear_touch()
	sens_drag=false
	paused=pause_now
	map_on=show_map
	if not paused and not map_on:started=true
	if show_map:map_choice=clampi(current,0,sites.size()-1)
	for a in sounds:a.stream_paused=paused or map_on
	sync_mouse_mode()

var handheld=OS.has_feature("android") or OS.has_feature("ios") or OS.get_cmdline_user_args().has("touch")
var IS_WEB=OS.has_feature("web")
const LOOK_SENS=.0024
var fingers={}
var move_pad=Vector2(300,526)
var stick=Vector2.ZERO
var jump_at=Vector2(887,537)
# True while Alt temporarily hands the cursor back to the HUD.
var alt_free=false
var focused=true

func clear_touch():
	fingers.clear()
	stick=Vector2.ZERO

func web_pointer_locked():
	return JavaScriptBridge.eval("document.pointerLockElement===document.getElementById('game')",true)==true

func mouse_captured():
	if IS_WEB:return web_pointer_locked()
	return Input.mouse_mode==Input.MOUSE_MODE_CAPTURED

func wants_capture():
	if testing or handheld or not focused or home:return false
	return not (alt_free or available!="" or paused or map_on or picker.visible or rhythm.visible)

func sync_mouse_mode(gesture=false):
	if testing or handheld:return
	var want=wants_capture()
	if not IS_WEB:
		var mode=Input.MOUSE_MODE_CAPTURED if want else Input.MOUSE_MODE_VISIBLE
		if Input.mouse_mode!=mode:Input.mouse_mode=mode
		return
	# Browsers only grant pointer lock from inside a fresh user gesture.
	if not want:
		if Input.mouse_mode!=Input.MOUSE_MODE_VISIBLE:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	elif gesture and not web_pointer_locked():
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func touch_input(e):
	if e is InputEventScreenTouch:
		if not e.pressed:
			if fingers.get(e.index)=="move":stick=Vector2.ZERO
			if fingers.get(e.index)=="sens":sens_drag=false
			fingers.erase(e.index)
			return
		if paused or map_on or picker.visible:
			if not home and not (school and (school.picking or school.sleeping or school.timetable)) and paused and not map_on and not picker.visible and Overlay.SENS_TOUCH.has_point(e.position):
				fingers[e.index]="sens"
				sens_drag=true
				set_sensitivity(Overlay.sens_at(e.position.x))
				return
			tap(e.position)
			return
		if e.position.distance_to(move_pad)<145:
			fingers[e.index]="move"
			started=true
		elif e.position.distance_to(jump_at)<56:
			started=true
			if body.is_on_floor() and not (school and (school.life.exhausted or school.director.until>school.minute)):body.velocity.y=7.2
			return
		elif hud.button_key(e.position)!=KEY_NONE:
			tap(e.position)
			return
		elif e.position.x>555:
			fingers[e.index]="look"
			started=true
	if fingers.get(e.index)=="move":
		stick=((e.position-move_pad)/100.).limit_length()
		if stick.length()<.12:stick=Vector2.ZERO
	elif fingers.get(e.index)=="look" and e is InputEventScreenDrag:
		yaw-=e.relative.x*.0048*mouse_sens
		pitch=clampf(pitch-e.relative.y*.004*mouse_sens,-1.05,.79)
	elif fingers.get(e.index)=="sens" and e is InputEventScreenDrag:
		set_sensitivity(Overlay.sens_at(e.position.x))

func tap(at):
	var click=InputEventMouseButton.new()
	click.position=at
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	handle_action(click)

func restore_desktop_window():
	if testing or OS.get_name()!="Windows" or not is_inside_tree():return
	var win=get_window()
	if not win.has_focus():return
	if win.mode==Window.MODE_MINIMIZED:
		win.mode=Window.MODE_WINDOWED
	if win.mode==Window.MODE_WINDOWED:
		var area=DisplayServer.screen_get_usable_rect(win.current_screen)
		if area.size.x<320 or area.size.y<240:return
		var bounds=Rect2i(win.position,win.size)
		var visible=area.intersection(bounds)
		if visible.size.x<160 or visible.size.y<90 or bounds.position.y<area.position.y:
			win.size=Vector2i(1280,720).min(area.size-Vector2i(32,80))
			win.position=area.position+(area.size-win.size)/2
	focused=true
	sync_mouse_mode()

func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and handheld:
		var back=InputEventKey.new()
		back.pressed=true
		back.keycode=KEY_ESCAPE
		if available!="":update_input(back)
		else:handle_action(back)
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused=false
		alt_free=false
		clear_touch()
		sync_mouse_mode()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not testing:
		if school and not paused and not map_on:menu(true)
		clear_sprint()
		started=false
	if what==NOTIFICATION_APPLICATION_FOCUS_IN or what==NOTIFICATION_WM_WINDOW_FOCUS_IN:
		focused=true
		if OS.get_name()=="Windows":restore_desktop_window.call_deferred()
		else:sync_mouse_mode()
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and OS.get_name()=="Windows":
		focused=false
		sync_mouse_mode()

func _input(e):
	if testing:return
	if available!="":
		var pick=(e is InputEventKey and e.pressed and not e.echo) or (e is InputEventMouseButton and e.pressed)
		update_input(e)
		if available=="":sync_mouse_mode(pick)
		return
	if rhythm.visible:
		rhythm.handle_input(e)
		return
	if handheld and (e is InputEventScreenTouch or e is InputEventScreenDrag):
		touch_input(e)
		return
	if handheld and e is InputEventMouseButton and e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:sens_drag=false
	if e is InputEventKey and (e.keycode==KEY_ALT or e.physical_keycode==KEY_ALT):
		alt_free=e.pressed
		sync_mouse_mode()
		return
	if e is InputEventMouseMotion:
		if home and not picker.visible:
			var hover=hud.button_key(e.position)
			if hover in [KEY_1,KEY_2,KEY_3,KEY_4]:home_choice=hover-KEY_1
			return
		if mouse_captured():
			var sens=LOOK_SENS*mouse_sens
			if furniture.active:
				furniture.angle=clampf(furniture.angle-e.relative.x*sens,-.35,.35)
				furniture.look=clampf(furniture.look+e.relative.y*sens,-.24,.24)
				return
			yaw-=e.relative.x*sens
			pitch=clampf(pitch-e.relative.y*sens,-1.05,.79)
		elif paused and not map_on and sens_drag and (e.button_mask&MOUSE_BUTTON_MASK_LEFT)!=0:
			set_sensitivity(Overlay.sens_at(e.position.x))
		return
	if e is InputEventMouseButton and mouse_captured():
		if e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			if near_water():drink_water()
			elif in_restroom():use_restroom()
			else:do_punch(-1)
		elif e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:
			do_punch(1)
		if e.pressed and e.button_index==MOUSE_BUTTON_WHEEL_UP:distance=clampf(distance-.42,3.2,8.4)
		elif e.pressed and e.button_index==MOUSE_BUTTON_WHEEL_DOWN:distance=clampf(distance+.42,3.2,8.4)
		return
	var gesture=(e is InputEventKey and e.pressed and not e.echo) or (e is InputEventMouseButton and e.pressed)
	handle_action(e)
	sync_mouse_mode(gesture)

func handle_action(e):
	var key=KEY_NONE
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		key=picker.hit(e.position) if picker.visible else hud.button_key(e.position)
		if key==KEY_NONE:return
		if map_on and key==KEY_ENTER:map_choice=hud.destination(e.position)
	elif e is InputEventKey and not e.echo:
		key=e.physical_keycode if e.physical_keycode!=0 else e.keycode
		if not e.pressed:
			if key==KEY_W:sprinting=false
			return
	else:return
	if picker.visible:
		picker.respond(key)
		return
	if home:
		home_input(key)
		return
	if home_panel!=0:
		handle_notice_panel(key)
		return
	if paused and not map_on and key==NOTICE_KEY:
		home_panel=1
		notice_wait=0.0
		hud.queue_redraw()
		return
	if school and school.life.home_seconds>0:return
	if paused and not map_on and key==KEY_HOME:
		show_home()
		return
	if wash_left>0 and key not in [KEY_ESCAPE,KEY_H]:return
	if key==SIT_KEY or (key==KEY_E and Input.is_key_pressed(KEY_CTRL) and (furniture.active or not furniture.choices.is_empty())):
		if furniture_input(SIT_KEY):return
	if key==KEY_E and near_water():
		drink_water()
		return
	if key==KEY_E and in_restroom():
		use_restroom()
		return
	if key==KEY_E and (houzi_run or in_playground()):
		toggle_houzi_run()
		return
	if key==KEY_E and chat.talk_nearest(Player.TEACHERS,school.title() if school else "",not fun_mode):
		sound(1)
		return
	if key==KEY_CTRL and not paused and not map_on and not home:
		if not Input.is_key_pressed(KEY_E):
			toggle_crouch()
		return
	if key==KEY_J and not paused and not map_on and not home:
		do_punch(0)
		return
	if school and school.life.input(self,key):return
	if school and not paused:
		if school.life.dozing and key in [KEY_E,KEY_F,KEY_SPACE,KEY_J]:return
		if school.director.until>school.minute and key in [KEY_E,KEY_F,KEY_SPACE,KEY_L]:return
		if school.life.exhausted and key==KEY_SPACE:return
	if school and not paused and not map_on:
		if school.food.dining:
			if key==KEY_E:school.food.leave(self)
			if key in [KEY_E,KEY_F,KEY_SPACE]:return
		elif key==KEY_E and school.title() in school.BREAKS and not furniture.active:
			var counter=school.food.counter(body.position)
			if not counter.is_empty():
				school.food.order(self,counter)
				return
	if school and not paused and not map_on and school.exercise():
		if key==KEY_E:
			if school.life.fatigue>=80:return
			furniture.stand(self)
			school.group.joined=true
			clear_sprint()
			return
		if school.group.joined and key in [KEY_F,KEY_SPACE]:return
	if furniture_input(key):return
	if school and school_input(key):return
	if key in [KEY_C,KEY_N] and not map_on:
		picker.open(key==KEY_N)
		return
	if key==Overlay.SENS_DOWN:set_sensitivity(mouse_sens-Overlay.SENS_STEP)
	elif key==Overlay.SENS_UP:set_sensitivity(mouse_sens+Overlay.SENS_STEP)
	elif key==Overlay.SENS_DRAG:
		sens_drag=true
		set_sensitivity(Overlay.sens_at(e.position.x))
	match key:
		KEY_H:
			menu(not paused)
			return
		KEY_ESCAPE:
			menu(false if map_on else not paused)
			return
		KEY_ENTER,KEY_KP_ENTER:
			if map_on:travel(map_choice)
			menu(false)
			return
		KEY_F11:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
			return
		KEY_F2:
			enhanced_visuals=not enhanced_visuals
			visual_quality()
			toast="极致画质已开启" if enhanced_visuals else "已切换至流畅画质"
			timer=2.4
			return
		KEY_F3:
			ai_debug=not ai_debug
			toast="已开启 NPC AI 实时决策透视（再按 F3 关闭）" if ai_debug else "已关闭 NPC AI 实时决策透视"
			timer=2.4
			return
		KEY_Q:
			if paused:get_tree().quit()
			return
	if paused:
		if key==KEY_R:menu(false)
		elif key in [KEY_LEFT,KEY_MINUS,KEY_KP_SUBTRACT]:set_sensitivity(mouse_sens-Overlay.SENS_STEP)
		elif key in [KEY_RIGHT,KEY_EQUAL,KEY_KP_ADD]:set_sensitivity(mouse_sens+Overlay.SENS_STEP)
		elif key not in [KEY_M,KEY_V,KEY_T,KEY_B]:return
	if key==KEY_M:
		menu(false,not map_on)
		return
	if map_on:
		var total=sites.size()+lookouts.size()
		match key:
			KEY_UP:map_choice=posmod(map_choice-1,total)
			KEY_DOWN:map_choice=(map_choice+1)%total
			KEY_LEFT:map_choice=sites.size()
			KEY_RIGHT:map_choice=0
		return
	if not started and key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		started=true
	match key:
		KEY_W:
			var now=Time.get_ticks_msec()
			sprinting=last_w_down>=0 and now-last_w_down<=W_TAP_MS
			last_w_down=-1 if sprinting else now
		KEY_V:first=not first
		KEY_TAB:clean=not clean
		KEY_T:
			evening=not evening
			set_sun()
		KEY_B:muted=not muted
		KEY_R:travel(0)
		KEY_E:stamp()
		KEY_SPACE:
			if body.is_on_floor() and not (school and (school.life.exhausted or school.director.until>school.minute)):body.velocity.y=7.2


func _door_cell(pos:Vector3)->Vector2i:
	return Vector2i(floori(pos.x/8.0),floori(pos.z/8.0))

func _build_door_grid():
	door_grid.clear()
	active_doors.clear()
	for d in office_doors:
		var k=_door_cell(d.position)
		if not door_grid.has(k):door_grid[k]=[]
		door_grid[k].append([0,d])
	for d in dorm_doors:
		var k=_door_cell(d.position)
		if not door_grid.has(k):door_grid[k]=[]
		door_grid[k].append([1,d])
	for d in timber_doors:
		var k=_door_cell(d.position)
		if not door_grid.has(k):door_grid[k]=[]
		door_grid[k].append([2,d])

func _step_door_item(item:Array,dt:float,group:int):
	var kind:int=int(item[0])
	var door=item[1]
	var did:int=door.get_instance_id()
	if _door_seen_mark.get(did,-1)==_door_tick_id:
		return
	_door_seen_mark[did]=_door_tick_id
	if kind==0:
		door.advance(dt,door_visitor(door))
	elif kind==1:
		door.advance(dt,commute_visitor(door))
	else:
		door.advance(dt,door_visitor(door),group)
		if door.access and door.access!=group:
			var d=body.position-door.closed_at
			if absf(d.y)<1.8 and absf(d.x)<.82 and absf(d.z)<door.width*.5:access_notice(door.access)
	if door.fraction>0.0 or door.hold>0.0:
		active_doors[did]=item
	elif active_doors.has(did):
		active_doors.erase(did)

func _advance_nearby_doors(dt:float,group:int):
	_door_tick_id+=1
	# 1. 推进所有当前正处于开合/等待状态的活跃门
	if not active_doors.is_empty():
		for item in active_doors.values():
			_step_door_item(item,dt,group)
	# 2. 推进玩家周围 3x3 空间网格内的门（将 500+ 扇门遍历砍至 ~5 扇）
	var pc=_door_cell(body.position)
	for dx in range(-1,2):
		for dz in range(-1,2):
			var cell=door_grid.get(Vector2i(pc.x+dx,pc.y+dz))
			if cell:
				for item in cell:
					_step_door_item(item,dt,group)
	# 3. 高三模式下同时唤醒巡逻老师与任课老师身边的门
	if school:
		var course=school.lessons_today
		if course.instructor>=0:
			var tc=_door_cell(course.at)
			var tcell=door_grid.get(tc)
			if tcell:
				for item in tcell:
					_step_door_item(item,dt,group)
		for st in school.staff.values():
			if not st.at_desk:
				var sc=_door_cell(st.position)
				var scell=door_grid.get(sc)
				if scell:
					for item in scell:
						_step_door_item(item,dt,group)

func pressed(key):return float(Input.is_physical_key_pressed(key))
func _physics_process(dt):
	if available!="":return
	if map_on or paused:return
	if testing and not simulate:return
	if wash_left>0:
		wash_left=maxf(0.,wash_left-dt)
		if fun_mode and toilet_poop:toilet_poop.update(dt,body.position,muted)
		if wash_left>0:
			if fun_mode:
				pose_squat(dt)
				camera_pos()
		else:
			avatar.position.y=0.0
			avatar.torso.rotation.x=0.0
			avatar.animate(0.0,0.0,false)
			if fun_mode and toilet_poop and wash_stall>=0:
				toilet_poop.spawn_fresh_poop(wash_stall)
			if school:
				school.life.fatigue=maxf(0.0,school.life.fatigue-1.0)
				if wash_dirty:
					school.life.mood=maxf(0.0,school.life.mood-1.0)
					toast="太臭了……心情 -1，疲劳 -1（坑里又多了一坨！）"
				else:
					school.life.mood=minf(100.0,school.life.mood+1.0)
					toast="干净舒畅！心情 +1，疲劳 -1（坑里多了一坨！）"
			elif fun_mode:
				toast="太臭了……坑里又多了一坨！" if wash_dirty else "已如厕，坑里多了一坨！"
			else:
				toast="已如厕，洗好了手"
			wash_dirty=false
			wash_stall=-1
			timer=2.6
			camera_pos()
		return
	if fun_mode and toilet_poop:toilet_poop.update(dt,body.position,muted)
	elapsed+=dt
	front_gate.advance(dt,body.position)
	east_gate.advance(dt,body.position)
	var group=group_for(avatar.index)
	_advance_nearby_doors(dt,group)
	if school:
		school.director.watch(self,dt)
		school.life.watch(self,dt)
		if school.life.visit<=0:school.food.assist(self,dt)
		if school.food.dining:
			school.food.player(self,dt)
			return
		if school.group.joined:
			school.group.follow(self,dt)
			return
		if school.sleeping:return
		if school.director.until>school.minute or ((school.life.choosing or school.life.calming) and not furniture.active):
			body.velocity=Vector3.ZERO
			avatar.animate(dt,0.,false)
			camera_pos()
			return
	if furniture.active:
		furniture.pose(self,dt)
		return
	furniture.nearby(body.position)
	yaw+=dt*2.0*(pressed(KEY_LEFT)-pressed(KEY_RIGHT))
	pitch=clamp(pitch+dt*1.29*(pressed(KEY_UP)-pressed(KEY_DOWN)),-1.05,.79)
	var axis=Vector3(pressed(KEY_D)-pressed(KEY_A),0,pressed(KEY_S)-pressed(KEY_W)).normalized()
	if stick.length()>.1:axis=Vector3(stick.x,0,stick.y).normalized()
	if testing:axis=test_axis
	if fall_lie_t>0.0:
		axis=Vector3.ZERO
	elif houzi_run and axis.length()<.05:
		axis=Vector3(0,0,-1)
	var v=axis.rotated(Vector3.UP,yaw)
	var speed=2.45 if crouching else (7.6 if houzi_run else (8.55 if testing or stick.length()>.86 or pressed(KEY_SHIFT)>0 or (sprinting and axis.z<0) else 4.48))
	if shi_kick_t>0.0:
		shi_kick_t=maxf(0.0,shi_kick_t-dt)
		var kt=1.0-shi_kick_t/0.95
		var lift=sin(PI*kt)
		if shi_kicker:
			shi_kicker.position.y=shi_kick_base_y+0.42*lift
			shi_kicker.torso.rotation.x=0.24*lift
			shi_kicker.limbs[0][0].rotation.x=1.55*lift
			shi_kicker.limbs[1][1].rotation.x=-1.25*lift
			if shi_kick_t<=0.0:
				shi_kicker.torso.rotation.x=0.0
				shi_kicker.position.y=snap_ground_y(shi_kicker.position,shi_kick_base_y)
				shi_kicker.animate(0.0,0.0,false)
				shi_kicker=null
		if kt>0.35 and kt<0.65:
			body.velocity.x=shi_kick_dir.x*6.8
			body.velocity.z=shi_kick_dir.z*6.8
			v=Vector3.ZERO
	if school and school.life.fatigue>=80:
		clear_sprint()
		speed=2.1
		if school.life.exhausted:
			speed=0.
			body.velocity.x=0.
			body.velocity.z=0.
	body.velocity.x=move_toward(body.velocity.x,v.x*speed,dt*35)
	body.velocity.z=move_toward(body.velocity.z,v.z*speed,dt*35)
	body.velocity.y=max(-24.,body.velocity.y-21*dt)
	var before=body.position
	body.move_and_slide()
	# NPC 实体碰撞阻挡：不能穿过同学身体，必须从旁边绕过去（平方距离快速过滤）
	if not testing and not furniture.active:
		var px:float=body.position.x
		var py:float=body.position.y
		var pz:float=body.position.z
		for p in students:
			var actor=p[0]
			if not actor.visible:continue
			if absf(py-actor.position.y)>1.6:continue
			var sx:float=px-actor.position.x
			var sz:float=pz-actor.position.z
			var d2:float=sx*sx+sz*sz
			if d2<0.5776:
				var d:float=sqrt(d2)
				var push_x:float=sx/d if d>0.001 else 1.0
				var push_z:float=sz/d if d>0.001 else 0.0
				var pen:float=0.76-d
				body.move_and_collide(Vector3(push_x*pen,0.0,push_z*pen))
	# Also protect open dorm wash areas and recently opened doors after a cast change.
	var restriction=required_group(body.position)
	if restriction!=0 and restriction!=group:
		body.position=before
		body.velocity=Vector3.ZERO
		access_notice(restriction)
	if school and school.outbound(before,body.position):
		if school.leave_pass:
			school.clear_pass()
			school.life.away=true
			toast="已交假条，请从南大门出校"
		else:
			body.position=before
			body.velocity.x=0.
			toast="出二门须到揽月楼年级办公室申请假条"
		timer=2.4
	if school and (school.life.away or school.life.returning):
		if before.x<37.6 and body.position.x>=37.6 and absf(body.position.z-66.525)<3.:
			school.life.away=false
			school.life.returning=false
			toast="已进入校园"
			timer=1.5
		elif school.life.away and before.z<=114.9 and body.position.z>114.9 and absf(body.position.x)<21:
			school.life.depart(self)
			return
	if body.position.y< -3:
		if school:
			body.position=school.spawn
			body.velocity=Vector3.ZERO
		else:travel(0)
	var delta_pos=body.position-before
	var travel_y=delta_pos.y
	delta_pos.y=0.
	var move=minf(Vector2(body.velocity.x,body.velocity.z).length(),delta_pos.length()/maxf(dt,.0001))
	var slope=0.
	if body.is_on_floor() and move>.2:
		slope=clampf(travel_y/maxf(delta_pos.length(),.001),-.55,.55)
	slope_blend=lerpf(slope_blend,slope,1.-exp(-17.*dt))
	if move>.08 and v.length()>.01:v=delta_pos.normalized()
	if school and (school.food.donor>=0 or school.life.visit>0) and v.length()<.01:
		var dir=school.food.approach if school.food.donor>=0 else school.life.visit_dir
		avatar.rotation.y=lerp_angle(avatar.rotation.y,atan2(-dir.x,-dir.z),dt*9)
	if first:
		avatar.rotation.y=yaw
	elif v.length()>.01:
		avatar.rotation.y=lerp_angle(avatar.rotation.y,atan2(-v.x,-v.z),1.-exp(-15.*dt))
	crouch_blend=move_toward(crouch_blend,1.0 if crouching else 0.0,dt*7.5)
	var visual_ground_off:float=-0.042 if (body.is_on_floor() and absf(body.position.y-0.057)<0.025) else 0.0
	avatar.position.y=visual_ground_off
	avatar.rotation.x=0.0
	avatar.grade=slope_blend
	avatar.crouch_weight=crouch_blend
	if school and body.is_on_floor() and fall_lie_t<=0.:
		avatar.school_walk(dt,move)
	else:
		avatar.animate(dt,move,not body.is_on_floor())
	if fall_lie_t>0.0:
		# 从二楼摔落后仰面躺地一会儿（脸上带卡通血迹）
		avatar.rotation.x=-PI*0.5
		avatar.position.y=0.22
		for arm in avatar.limbs:
			arm[2].rotation.z=arm[4]*0.55
			arm[3].rotation.x=0.3
	elif crouching:
		avatar.seated_dress(true)
	if punch_t>0.0:
		punch_t=maxf(0.0,punch_t-dt)
		apply_punch_pose(avatar)
	if player_hurt_t>0.0:player_hurt_t=maxf(0.0,player_hurt_t-dt)
	if cam_shake>0.0:cam_shake=maxf(0.0,cam_shake-dt*0.7)
	if target_npc_ttl>0.0:target_npc_ttl=maxf(0.0,target_npc_ttl-dt)
	if regen_delay>0.0:regen_delay=maxf(0.0,regen_delay-dt)
	elif player_hp<100.0:player_hp=minf(100.0,player_hp+dt*6.0)
	update_hit_fx(dt)
	update_teacher_rescue(dt)
	# 监测是否从教学楼二楼及以上（>= 3.25m）跳落到地面（落差 >= 2.75m）
	if not body.is_on_floor():
		if was_on_floor:air_peak_y=body.position.y
		else:air_peak_y=maxf(air_peak_y,body.position.y)
		was_on_floor=false
	else:
		if fun_mode and not was_on_floor and not testing and not furniture.active:
			if air_peak_y>=3.25 and (air_peak_y-body.position.y)>=2.75:
				start_teacher_rescue()
		air_peak_y=body.position.y
		was_on_floor=true
	if houzi_run:
		if not in_playground():
			stop_houzi_run(true)
		else:
			houzi_dist+=move*dt
			houzi_chant_t+=dt
			var beat=int(floor(houzi_chant_t/1.15))
			houzi_chant=["一二一！","一二一！","一二一！","一二一，跟上！"][beat%4]
			if beat!=houzi_last_beat:
				houzi_last_beat=beat
				if not muted and houzi_voice:
					houzi_voice.pitch_scale=randf_range(0.96,1.06)
					houzi_voice.play()
			if move>1.0:
				apply_run_arms(avatar)
	if school:school.pose(avatar)
	if avatar.step_contact and body.is_on_floor() and not crouching:
		sound(0)
	if randf()<dt*.13:sound(2)
	camera_pos()
func camera_pos():
	var focus=body.position+Vector3(0,1.94,0)
	var dir=Basis.from_euler(Vector3(pitch,yaw,0)).z
	var l=distance
	if school and school.office(body.position):l=1.
	if body.position.x>69 and body.position.x<115 and body.position.z> -61 and body.position.z< -21:
		l=minf(l,4.15)
	if not first and is_inside_tree() and body.position.z<122:
		var query=PhysicsRayQueryParameters3D.create(focus,focus+dir*(l+.18),1)
		var result=get_world_3d().direct_space_state.intersect_ray(query)
		if not result.is_empty():l=max(.08,focus.distance_to(result.position)-.42)
	avatar.visible=(fall_lie_t>0.0) or (not first and l>2.95)
	if fall_lie_t>0.0:
		var lie_dir=Basis.from_euler(Vector3(-0.48,yaw,0)).z
		camera.position=body.position+Vector3(0,1.2,0)+lie_dir*4.2
		camera.look_at(body.position+Vector3(0,0.45,0))
	elif not avatar.visible:
		camera.position=body.position+Vector3.UP*lerpf(1.58,1.10,crouch_blend)
		camera.rotation=Vector3(pitch,yaw,0)
	else:
		camera.position=focus+dir*l
		camera.rotation=Vector3(pitch+.088-min(.16,max(0.,5.35-l)*.058),yaw,0)
	if cam_shake>0.0:
		camera.position+=Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))*cam_shake*0.65
func tune_resolution(dt):
	if paused or map_on or picker.visible:return
	perf_time+=dt
	perf_frames+=1
	if perf_time<1.25:return
	var fps=perf_frames/perf_time
	perf_time=0.0
	perf_frames=0
	var target=clampf(screen_hz,60.,120.)
	var vp=get_viewport()
	var scale=vp.scaling_3d_scale
	if fps<target*.875:
		scale=maxf(.65,scale-.08)
		perf_hold=8.0
	elif fps>target*.98 and perf_hold<=0.:
		scale=minf(1.0,scale+.03)
	perf_hold=maxf(0.,perf_hold-1.25)
	if not is_equal_approx(scale,vp.scaling_3d_scale):vp.scaling_3d_scale=scale

func _process(dt):
	room_lighting()
	if available!="":return
	if home:
		if not picker.visible and not rhythm.visible:
			home_time+=dt
			land.set_shader_parameter("campus_time",home_time)
			if real_trees:real_trees.update(home_time)
			if lake_water:lake_water.update(home_time,camera,false)
			if notice_wait>0.0:notice_wait=maxf(0.0,notice_wait-dt)
			home_camera()
			hud.queue_redraw()
		return
	if not (map_on or paused):
		land.set_shader_parameter("campus_time",elapsed)
		if real_trees:real_trees.update(elapsed)
		if lake_water:lake_water.update(elapsed,camera,false)
	elif lake_water:
		lake_water.update(elapsed,camera,true)
	if handheld:tune_resolution(dt)
	# Browsers grant and drop pointer lock on their own; mirror the real state.
	if IS_WEB and not testing and not handheld:
		var locked=web_pointer_locked()
		if locked and wants_capture():
			if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		elif locked or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if school and school.life.home_seconds>0:
		school.life.return_home(self,dt)
		hud.queue_redraw()
		return
	if school and not (map_on or paused) and wash_left<=0:advance_school(dt)
	if not (map_on or paused):
		_npc_frame_clock+=1
		var look_fwd=Vector3(-sin(yaw),0.0,-cos(yaw))
		chat.update(dt,body.position,students,Player.NAMES,Player.TEACHERS,houzi_run,HOUZI_ID,look_fwd,school.title() if school else "",not fun_mode)
		if not testing:
			npc_ai.step_frame(dt,body.position,students,Player.TEACHERS,fun_mode,school!=null,get_world_3d().direct_space_state)
		timer=max(0.,timer-dt)
		var best=10000.
		nearest=-1
		for i in range(sites.size()):
			var p=markers[i]
			var d=Vector2(body.position.x-p.position.x,body.position.z-p.position.z).length()
			if d<best:
				current=i
				best=d
			if d<5.7 and body.position.y<2.5:nearest=i
			p.visible=not school and not clean and not visited.has(i) and d<39 and not (i==0 and body.position.z>121)
			p.position.y=1.28+.12*sin(3*elapsed+i)
			p.rotation.y=elapsed*1.77
		for p in students:
			if shi_kick_t>0.0 and p[0]==shi_kicker:
				p[0].visible=true
				p[5].visible=not clean
				continue
			if rescue_t>0.0 and rescue_teachers.has(p[0].index):
				# 老师本人亲自狂奔围住安抚（绝无分身、严格贴地防悬空！）
				var ang:float=rescue_teachers[p[0].index]
				var tp=body.position+Vector3(cos(ang)*1.95,0.0,sin(ang)*1.95)
				var diff=tp-p[0].position
				diff.y=0.0
				var d=diff.length()
				p[0].visible=true
				p[0].rotation.x=0.0
				if d>0.18:
					var rdir:Vector3=diff.normalized()
					var rstep:Vector3=escape_step(p[0].position,rdir,minf(d,8.0*dt))
					p[0].position=rstep if rstep.distance_squared_to(p[0].position)>0.0001 else p[0].position+rdir*minf(d,4.0*dt)
					p[0].rotation.y=lerp_angle(p[0].rotation.y,atan2(-diff.x,-diff.z),minf(1.0,dt*12.0))
					p[0].animate(dt,7.8,false)
				else:
					var lv=body.position-p[0].position
					p[0].rotation.y=lerp_angle(p[0].rotation.y,atan2(-lv.x,-lv.z),minf(1.0,dt*10.0))
					p[0].animate(dt,0.0,false)
					var wv=sin(elapsed*9.5+ang)*0.32
					for arm in p[0].limbs:
						arm[2].rotation.x=1.55+wv*arm[4]
						arm[2].rotation.z=-arm[4]*0.25
						arm[3].rotation.x=0.45
				p[0].position.y=snap_ground_y(p[0].position,body.position.y)
				p[5].text=Player.NAMES[p[0].index]+"：哎呀，别想不开！"
				p[5].font_size=26
				p[5].modulate=Color("ffe074")
				p[5].visible=not clean
				continue
			if rescue_t>0.0 and rescue_students.has(p[0].index):
				# 周围学生本人凑过来外圈起哄：“哦耶，要放假了！”
				var sang:float=rescue_students[p[0].index]
				var sp=body.position+Vector3(cos(sang)*3.45,0.0,sin(sang)*3.45)
				var sdiff=sp-p[0].position
				sdiff.y=0.0
				var sd=sdiff.length()
				p[0].visible=true
				p[0].rotation.x=0.0
				if sd>0.22:
					var sdir:Vector3=sdiff.normalized()
					var sstep:Vector3=escape_step(p[0].position,sdir,minf(sd,6.8*dt))
					p[0].position=sstep if sstep.distance_squared_to(p[0].position)>0.0001 else p[0].position+sdir*minf(sd,3.5*dt)
					p[0].rotation.y=lerp_angle(p[0].rotation.y,atan2(-sdiff.x,-sdiff.z),minf(1.0,dt*10.0))
					p[0].animate(dt,6.5,false)
					p[0].position.y=snap_ground_y(p[0].position,body.position.y)
				else:
					var slv=body.position-p[0].position
					p[0].rotation.y=lerp_angle(p[0].rotation.y,atan2(-slv.x,-slv.z),minf(1.0,dt*10.0))
					p[0].animate(dt,0.0,false)
					# 欢呼跳跃 + 双手高举
					var s_ground_y:float=snap_ground_y(p[0].position,body.position.y)
					p[0].position.y=s_ground_y+absf(sin(elapsed*7.0+sang))*0.24
					for arm in p[0].limbs:
						arm[2].rotation.x=2.65+sin(elapsed*11.0+sang)*0.18
						arm[2].rotation.z=-arm[4]*0.22
						arm[3].rotation.x=0.22
				p[5].text="哦耶，要放假了！"
				p[5].font_size=26
				p[5].modulate=Color("8ff2a2")
				p[5].visible=not clean
				continue
			if houzi_run and p[0].index in [HOUZI_ID,WANG_ID]:
				p[0].visible=true
				var is_wang:bool=(p[0].index==WANG_ID)
				var back_dir=Vector3(sin(avatar.rotation.y),0.0,cos(avatar.rotation.y)).normalized()
				# 王九日跑在玩家正前方 1.75m 领跑喊口号，猴子跑在玩家正后方 1.45m 紧跟不喊口号
				var target_pos=body.position+(-back_dir*1.75 if is_wang else back_dir*1.45)
				target_pos.y=body.position.y
				var diff=target_pos-p[0].position
				diff.y=0.0
				var dist=diff.length()
				var step=minf(dist,11.5*dt)
				if dist>0.06:
					p[0].position+=diff.normalized()*step
					p[0].rotation.y=lerp_angle(p[0].rotation.y,atan2(-diff.x,-diff.z),minf(1.0,dt*10.0))
				else:
					p[0].rotation.y=lerp_angle(p[0].rotation.y,avatar.rotation.y,minf(1.0,dt*10.0))
				p[0].position.y=body.position.y
				var h_speed=maxf(Vector2(body.velocity.x,body.velocity.z).length(),step/maxf(dt,0.001))
				p[0].animate(dt,h_speed,false)
				if h_speed>1.0:
					apply_run_arms(p[0])
				if is_wang:
					p[5].text="张旭："+houzi_chant
					p[5].font_size=26
					p[5].modulate=Color("ffe074")
				else:
					p[5].text=Player.NAMES[HOUZI_ID]
					p[5].font_size=40
					p[5].modulate=Color("fff9e8")
				p[5].visible=not clean
				continue
			if npc_flee.has(p[0].index):
				var fd:Dictionary=npc_flee[p[0].index]
				fd["t"]=maxf(0.0,float(fd["t"])-dt)
				var running_speed=flee_move(p[0],fd,dt)
				var fdir:Vector3=fd["dir"]
				p[0].rotation.y=lerp_angle(p[0].rotation.y,atan2(-fdir.x,-fdir.z),minf(1.0,dt*10.0))
				p[0].rotation.x=0.0
				p[0].animate(dt,running_speed,false)
				# 哭着逃跑时高举双手挥舞 + 流泪泪珠下落动画
				for arm in p[0].limbs:
					arm[2].rotation.x=1.95+sin(elapsed*16.0)*arm[4]*0.35
					arm[3].rotation.x=0.45
				var tears=ensure_tears(p[0])
				tears.visible=true
				for ti in range(tears.get_child_count()):
					var drop=tears.get_child(ti)
					var cycle=fposmod(elapsed*2.6+float(ti)*0.45,1.0)
					drop.position.y=1.45-cycle*0.24
				p[0].visible=p[0].position.distance_to(body.position)<88
				p[5].visible=not clean and p[0].visible
				if float(fd["t"])<=0.0:
					tears.visible=false
					npc_flee.erase(p[0].index)
				continue
			if npc_taunt.has(p[0].index):
				# 小黄专属超欠揍挑衅动作（4 套轮换 + Q弹橡皮糖受击形变 + 头顶粉金连击嘲讽弹幕）
				var td:Dictionary=npc_taunt[p[0].index]
				td["t"]=maxf(0.0,float(td["t"])-dt)
				td["hit_t"]=maxf(0.0,float(td.get("hit_t",0.0))-dt)
				var style:int=int(td.get("style",0))
				var combo:int=int(td.get("combo",1))
				var base_y:float=float(td.get("base_y",p[0].position.y))
				var lp=body.position-p[0].position
				lp.y=0.0
				var face_yaw:float=atan2(-lp.x,-lp.z) if lp.length_squared()>0.01 else p[0].rotation.y
				p[0].animate(dt,0.0,false)
				# 刚挨拳瞬间 Q 弹挤压回弹（越打越像快乐橡皮糖）
				var ht:float=float(td["hit_t"])
				if ht>0.0:
					var sq:float=sin((ht/0.24)*PI)
					p[0].scale=Vector3(1.0+0.24*sq,1.0-0.22*sq,1.0+0.24*sq)
				else:
					p[0].scale=Vector3.ONE
				var wig:float=sin(elapsed*15.0)
				var hop:float=absf(sin(elapsed*9.5))
				if style==0:
					# 招式 0：双手叉腰大幅度扭胯抖肩 + 原地嘚瑟小蹦跶
					p[0].rotation.y=lerp_angle(p[0].rotation.y,face_yaw+wig*0.22,minf(1.0,dt*14.0))
					p[0].position.y=base_y+hop*0.13
					p[0].torso.rotation=Vector3(0.24,wig*0.26,wig*0.36)
					for arm in p[0].limbs:
						arm[0].rotation.x=sin(elapsed*15.0)*arm[4]*0.32
						arm[2].rotation.x=0.35
						arm[2].rotation.z=arm[4]*(0.72+wig*0.18)
						arm[3].rotation.x=1.55
				elif style==1:
					# 招式 1：斜身耸肩，右手冲玩家疯狂勾手指挑衅“来打我呀”
					p[0].rotation.y=lerp_angle(p[0].rotation.y,face_yaw+0.36,minf(1.0,dt*12.0))
					p[0].position.y=base_y+absf(sin(elapsed*7.5))*0.06
					p[0].torso.rotation=Vector3(0.14,-0.25,sin(elapsed*11.0)*0.24)
					var beckon:float=0.5+0.5*sin(elapsed*18.0)
					for arm in p[0].limbs:
						if arm[4]>0:
							arm[2].rotation.x=1.42
							arm[2].rotation.z=0.14
							arm[3].rotation.x=0.55+beckon*1.15
						else:
							arm[2].rotation.x=0.32
							arm[2].rotation.z=-0.72
							arm[3].rotation.x=1.55
				elif style==2:
					# 招式 2：原地 360° 嘚瑟转圈蹦迪 + 双手拍胸炫耀
					p[0].rotation.y+=dt*7.8
					p[0].position.y=base_y+absf(sin(elapsed*11.0))*0.22
					p[0].torso.rotation=Vector3(0.18,0.0,sin(elapsed*14.0)*0.28)
					for arm in p[0].limbs:
						var flap:float=sin(elapsed*16.0+arm[4]*1.5)
						arm[2].rotation.x=0.95+flap*0.35
						arm[2].rotation.z=arm[4]*(0.28-flap*0.35)
						arm[3].rotation.x=1.45
				else:
					# 招式 3：原地高举双手鬼畜左右摇摆嘲讽舞
					p[0].rotation.y=lerp_angle(p[0].rotation.y,face_yaw,minf(1.0,dt*12.0))
					p[0].position.y=base_y+absf(sin(elapsed*10.5))*0.18
					p[0].torso.rotation=Vector3(-0.10,wig*0.30,wig*0.42)
					for arm in p[0].limbs:
						arm[0].rotation.x=sin(elapsed*10.5)*arm[4]*0.42
						arm[2].rotation.x=2.55+wig*arm[4]*0.32
						arm[2].rotation.z=arm[4]*(0.35+wig*0.25)
						arm[3].rotation.x=0.35+absf(wig)*0.45
				p[0].visible=true
				p[5].text="小黄 ×%d：%s"%[combo,str(td.get("line",""))]
				p[5].font_size=30 if combo>=3 else 27
				p[5].modulate=Color("ff8cd3") if combo%2==0 else Color("ffe066")
				p[5].visible=not clean
				_npc_custom_tag[p[0].index]=true
				if float(td["t"])<=0.0:
					p[0].torso.rotation=Vector3.ZERO
					p[0].scale=Vector3.ONE
					p[0].position.y=base_y
					p[5].text=Player.NAMES[p[0].index]
					p[5].font_size=52
					p[5].modulate=Color("fff9e8")
					_npc_custom_tag[p[0].index]=false
					npc_taunt.erase(p[0].index)
				continue
			if npc_counter.has(p[0].index):
				var cd:Dictionary=npc_counter[p[0].index]
				cd["t"]=maxf(0.0,float(cd["t"])-dt)
				var look_p=body.position-p[0].position
				look_p.y=0.0
				p[0].rotation.y=lerp_angle(p[0].rotation.y,atan2(-look_p.x,-look_p.z),minf(1.0,dt*14.0))
				p[0].animate(dt,0.0,false)
				var cp=clampf(1.0-float(cd["t"])/0.52,0.0,1.0)
				var th=sin(cp*PI)
				p[0].torso.rotation.y=-0.45*th
				for arm in p[0].limbs:
					if arm[4]>0:
						arm[2].rotation.x=1.50*th
						arm[2].rotation.z=0.32-0.75*th
						arm[3].rotation.x=1.10*th
				if not bool(cd["hit_done"]) and cp>=0.45:
					cd["hit_done"]=true
					if look_p.length()<2.5 and clear_between(p[0].position,body.position):
						var kdir=look_p.normalized() if look_p.length()>0.05 else Vector3.FORWARD
						damage_player(15.0,kdir)
						spawn_hit_fx(body.position+Vector3(0,1.15,0),false)
						sound(0)
				p[0].visible=true
				p[5].visible=not clean
				if float(cd["t"])<=0.0:
					p[0].torso.rotation.y=0.0
					npc_counter.erase(p[0].index)
				continue
			if npc_recoil.has(p[0].index):
				var rd:Dictionary=npc_recoil[p[0].index]
				rd["t"]=maxf(0.0,float(rd["t"])-dt)
				var rdir:Vector3=rd["dir"]
				p[0].position=escape_step(p[0].position,rdir,minf(.6,2.2*dt))
				var look_back=body.position-p[0].position
				p[0].rotation.y=lerp_angle(p[0].rotation.y,atan2(-look_back.x,-look_back.z),minf(1.0,dt*12.0))
				p[0].animate(dt,0.0,false)
				# 被打反制动作：双手抬起格挡推拒
				for arm in p[0].limbs:
					arm[2].rotation.x=1.28
					arm[3].rotation.x=0.95
				p[0].visible=true
				p[5].visible=not clean
				if float(rd["t"])<=0.0:
					npc_recoil.erase(p[0].index)
				continue
			if not school and chat.is_talking_with(p[0].index) and p[0].index!=HANHAN_ID:
				if _npc_custom_tag.get(p[0].index,false):
					p[5].text=Player.NAMES[p[0].index]
					p[5].font_size=52
					p[5].modulate=Color("fff9e8")
					_npc_custom_tag[p[0].index]=false
				# 对话时 NPC 停下来转头面向玩家说话
				var look_v=body.position-p[0].position
				p[0].rotation.y=lerp_angle(p[0].rotation.y,atan2(-look_v.x,-look_v.z),minf(1.0,dt*8.0))
				p[0].rotation.x=0.0
				p[0].animate(dt,0.0,false)
				p[0].visible=true
				p[5].visible=not clean
				continue
			if not school:
				var npc_id:int=p[0].index
				# 专属情侣相随设定：涵涵（30）在校园里始终温柔陪伴并跟着牛牛（7）同行！
				if npc_id==HANHAN_ID:
					var has_niu:bool=false
					var niu_pos:Vector3=Vector3.ZERO
					var niu_yaw:float=0.0
					if avatar.index==NIUNIU_ID:
						has_niu=true
						niu_pos=body.position
						niu_yaw=avatar.rotation.y
					else:
						for other in students:
							if other[0].index==NIUNIU_ID:
								var opos:Vector3=other[0].position
								if opos.length_squared()>0.01:
									has_niu=true
									niu_pos=opos
									niu_yaw=other[0].rotation.y
								break
					if has_niu:
						var right_v:=Vector3(cos(niu_yaw),0.0,-sin(niu_yaw))
						var back_v:=Vector3(sin(niu_yaw),0.0,cos(niu_yaw))
						var goal_p:Vector3=niu_pos+right_v*0.80+back_v*0.42
						goal_p.y=snap_ground_y(goal_p,niu_pos.y)
						var cur_hp:Vector3=p[0].position
						var diff_n:Vector3=goal_p-cur_hp
						var flat_d:float=Vector2(diff_n.x,diff_n.z).length()
						if flat_d>18.0 or absf(goal_p.y-cur_hp.y)>2.2:
							p[0].position=goal_p
							p[0].rotation.y=niu_yaw
							p[0].animate(dt,0.0,false)
						elif flat_d>0.32:
							var fspd:float=clampf(flat_d*2.5,1.55,6.8)
							var fdir:Vector3=Vector3(diff_n.x,0.0,diff_n.z).normalized()
							var next_p:Vector3=escape_step(cur_hp,fdir,minf(flat_d,fspd*dt))
							next_p.y=lerpf(cur_hp.y,snap_ground_y(next_p,goal_p.y),minf(1.0,dt*10.0))
							p[0].position=next_p
							p[0].rotation.y=lerp_angle(p[0].rotation.y,atan2(-fdir.x,-fdir.z),minf(1.0,dt*9.0))
							p[0].animate(dt,fspd,false)
						else:
							p[0].position.y=lerpf(cur_hp.y,goal_p.y,minf(1.0,dt*10.0))
							p[0].rotation.y=lerp_angle(p[0].rotation.y,niu_yaw-0.18,minf(1.0,dt*6.0))
							p[0].animate(dt,0.0,false)
						var cam_d_h:float=(p[0].position as Vector3).distance_to(body.position)
						p[0].visible=cam_d_h<92.0
						p[0].set_shadow_lod((not handheld) and cam_d_h<34.0)
						p[5].visible=not clean and p[0].visible and cam_d_h<42.0
						continue
				var bb=npc_ai.get_blackboard(npc_id) if not testing else null
				var intent:String=bb.intent if bb!=null else "patrol"
				var start_step:Vector3=p[0].position
				var npc_speed:float=2.22
				var want_tag_text:String=""
				var want_tag_col:Color=Color("fff9e8")
				if intent=="witness_scared" or intent=="witness_brave":
					var fdiff:Vector3=bb.intent_target-p[0].position
					fdiff.y=0.0
					if intent=="witness_scared":
						var away_dir:Vector3=(-fdiff).normalized() if fdiff.length_squared()>0.01 else Vector3.FORWARD
						if fdiff.length()<8.5:
							var esc_p:Vector3=escape_step(p[0].position,away_dir,minf(0.35,3.2*dt))
							esc_p.y=snap_ground_y(esc_p,p[0].position.y)
							p[0].position=esc_p
							npc_speed=3.4
							# 正向奔跑远离冲突点，彻底杜绝倒着跑
							p[0].rotation.y=lerp_angle(p[0].rotation.y,atan2(-away_dir.x,-away_dir.z),minf(1.0,dt*10.0))
						else:
							npc_speed=0.0
							p[0].rotation.y=lerp_angle(p[0].rotation.y,atan2(-fdiff.x,-fdiff.z),minf(1.0,dt*8.0))
						want_tag_col=Color("ffd080")
					else:
						npc_speed=0.0
						p[0].rotation.y=lerp_angle(p[0].rotation.y,atan2(-fdiff.x,-fdiff.z),minf(1.0,dt*10.0))
						want_tag_col=Color("9be8ff")
					want_tag_text=bb.intent_label
				elif intent=="socialize":
					# 仅在原地转身与同路近邻校友温和寒暄，绝不偏离安全路径、绝不卡墙卡花坛
					var sdiff:Vector3=bb.intent_target-p[0].position
					sdiff.y=0.0
					if sdiff.length_squared()>0.04:
						p[0].rotation.y=lerp_angle(p[0].rotation.y,atan2(-sdiff.x,-sdiff.z),minf(1.0,dt*7.0))
					npc_speed=0.0
					want_tag_text=bb.intent_label
					want_tag_col=Color("aef7d0")
				elif intent=="admire":
					var base_s=chat.advance_route(npc_id,0.0,p[4],p[1],p[2],p[3],0.0)
					var base_d:Vector3=base_s[1]
					var base_yaw:float=atan2(-base_d.x,-base_d.z)
					var scan_yaw:float=base_yaw+bb.look_offset+sin(elapsed*1.0+float(npc_id))*0.28
					p[0].rotation.y=lerp_angle(p[0].rotation.y,scan_yaw,minf(1.0,dt*3.8))
					npc_speed=0.0
				elif intent=="greet_player":
					# 玩家从前方自然路过时原地驻足转身轻招手致意，杜绝一边往前走一边扭头倒走/横走
					var to_pl:Vector3=body.position-p[0].position
					to_pl.y=0.0
					if to_pl.length_squared()>0.04:
						p[0].rotation.y=lerp_angle(p[0].rotation.y,atan2(-to_pl.x,-to_pl.z),minf(1.0,dt*7.5))
					npc_speed=0.0
					want_tag_text=bb.intent_label
					want_tag_col=Color("ffeaa0")
				else:
					var sampled=chat.advance_route(npc_id,dt,p[4],p[1],p[2],p[3],1.0)
					var base_pos:Vector3=sampled[0]
					var d:Vector3=sampled[1]
					# 物理安全避让：仅当玩家近距离挡路时才做物理胶囊防穿墙校验后的微侧移，遇墙立即保持在安全主干道上，彻底杜绝卡建筑
					var safe_pos:Vector3=base_pos
					if not testing and absf(base_pos.y-body.position.y)<1.4:
						var fp:Vector3=base_pos-body.position
						fp.y=0.0
						if fp.length_squared()<1.69:
							var steer_off:Vector3=npc_ai.compute_steering_offset(npc_id,base_pos,d,body.position,dt)
							var off_len:float=minf(0.45,steer_off.length())
							if off_len>0.02:
								var cand:Vector3=escape_step(base_pos,steer_off.normalized(),off_len)
								if cand.distance_squared_to(base_pos)>0.0004:
									cand.y=snap_ground_y(cand,base_pos.y)
									safe_pos=cand
					p[0].position=safe_pos
					var target_yaw:float=atan2(-d.x,-d.z)
					p[0].rotation.y=lerp_angle(p[0].rotation.y,target_yaw,minf(1.0,dt*9.0))
				# 临时情绪/寒暄标语 & F3 AI 调试状态透视管理
				if ai_debug and bb!=null:
					var state_cn:String={"patrol":"校园漫步","socialize":"校友寒暄","admire":"停步赏景","greet_player":"招手致意","witness_brave":"劝架围观","witness_scared":"惊慌退避"}.get(intent,intent)
					p[5].text="%s [%s]"%[Player.NAMES[npc_id],state_cn]
					p[5].font_size=30
					p[5].modulate=Color("80f5ff")
					_npc_custom_tag[npc_id]=true
				elif want_tag_text!="":
					p[5].text=Player.NAMES[npc_id]+"："+want_tag_text
					p[5].font_size=28
					p[5].modulate=want_tag_col
					_npc_custom_tag[npc_id]=true
				elif _npc_custom_tag.get(npc_id,false):
					p[5].text=Player.NAMES[npc_id]
					p[5].font_size=52
					p[5].modulate=Color("fff9e8")
					_npc_custom_tag[npc_id]=false
				var vis_limit:float=62.0 if handheld else 88.0
				var dist_player:float=p[0].position.distance_to(body.position)
				p[0].visible=dist_player<vis_limit
				if p[0].visible:
					var shadow_limit:float=22.0 if handheld else 38.0
					p[0].set_shadow_lod(dist_player<shadow_limit)
					p[0].rotation.x=0.0
					# 远距 NPC（>42m）每 2 帧步进一次骨骼动画，降 CPU 且肉眼顺滑
					if dist_player<42.0 or ((_npc_frame_clock+npc_id)&1)==0:
						var anim_dt:float=dt if dist_player<42.0 else dt*2.0
						var actual:Vector3=p[0].position-start_step
						var traveled=Vector2(actual.x,actual.z).length()
						if traveled<.8:npc_speed=traveled/maxf(dt,.001)
						p[0].grade=clampf(actual.y/maxf(.015,traveled),-.55,.55)
						p[0].animate(anim_dt,npc_speed,false)
						if intent=="witness_scared":
							for arm in p[0].limbs:
								arm[2].rotation.x=1.25
								arm[3].rotation.x=0.95
						elif intent=="witness_brave":
							p[0].limbs[0][2].rotation.x=1.05+0.18*sin(elapsed*6.5)
							p[0].limbs[0][3].rotation.x=0.58
						elif intent=="greet_player":
							# 自然符合人体工学的胸前平抬轻招手（绝不过头反折）
							var wave:float=sin(elapsed*7.5+float(npc_id))
							p[0].limbs[1][2].rotation.x=0.98
							p[0].limbs[1][2].rotation.z=0.22+wave*0.14
							p[0].limbs[1][3].rotation.x=1.12+wave*0.12
						elif intent=="socialize":
							# 自然停步闲聊：微点头 + 单手胸前小幅示意
							var talk_g:float=sin(elapsed*4.2+float(npc_id)*1.7)
							p[0].limbs[0][2].rotation.x=0.46+0.12*talk_g
							p[0].limbs[0][3].rotation.x=0.78
							p[0].torso.rotation.x=0.035*sin(elapsed*3.2+float(npc_id))
					var dist=camera.global_position.distance_to(p[0].global_position)
					var tag=p[5]
					tag.visible=not clean and dist<32.
					if tag.visible:
						tag.pixel_size=clampf(dist*.00059,.002,.013)
						tag.position.y=2.04+tag.pixel_size*34.
				continue
			if school and p[0].index in Player.SUBJECTS:
				if p[0].index==27 and school.life.visit>0:
					school.life.mentor(p[0],self,dt)
					p[5].visible=not clean
					p[5].pixel_size=.0024
					continue
				school.lessons_today.display(p[0],dt)
				p[5].visible=not clean and p[0].position.distance_to(body.position)<11 and absf(body.position.y-3.66)<1.6 and body.position.x>10.5
				p[5].pixel_size=.0022
				continue
			var on_duty=school and p[0].index in school.staff
			if school and not on_duty:school.group.student(p[0],self,dt)
			if on_duty:
				school.staff[p[0].index].display(p[0],dt)
				if p[0].index==23:
					school.director.display(p[0])
					if school.minute>=1350 and school.staff[23].speed==0.:
						p[0].limbs[0][2].rotation.x=2.3
						p[0].limbs[0][3].rotation.x=.35
					if school.life.dozing:
						var reach=clampf(2.-school.life.wake_timer,0.,1.)
						p[0].torso.rotation.x=-.29*reach
						p[0].limbs[0][2].rotation.x=1.42*reach
						p[0].limbs[0][3].rotation.x=.36*reach
			var s_vis_limit:float=62.0 if handheld else 88.0
			var s_dist_player:float=p[0].position.distance_to(body.position)
			p[0].visible=s_dist_player<s_vis_limit
			if p[0].visible:
				p[0].set_shadow_lod(s_dist_player<(22.0 if handheld else 38.0))
				var dist=camera.global_position.distance_to(p[0].global_position)
				var tag=p[5]
				tag.visible=not clean and dist<32.
				if school and tag.visible:
					var same_level=absf(body.position.y-p[0].position.y)<2.3
					if on_duty:
						tag.visible=same_level and dist<10 and (not school.staff[p[0].index].at_desk or school.office(body.position))
					else:
						tag.visible=not school.exercise() and same_level and dist<6.5 and body.position.z<31 and body.position.z>21 and (body.position.x<10.5)==(p[0].position.x<10.5)
				if school and school.minute>=1350 and p[0].index in school.group.mates:tag.visible=not clean and school.in_bedroom(body.position)
				if school and p[0].index==school.food.donor:tag.visible=not clean
				if tag.visible:
					tag.pixel_size=clampf(dist*.00059,.002,.013)
					tag.position.y=2.04+tag.pixel_size*34.
	# Redrawing the 2D HUD at 30 Hz leaves more CPU time for the 3D scene on phones.
	hud_clock+=1
	if not handheld or hud_clock%2==0:hud.queue_redraw()
var simulate=false
var test_axis=Vector3.ZERO
func walk_to(x,z):
	for frame in range(620):
		var offset=Vector3(x-body.position.x,0,z-body.position.z)
		if offset.length()<.086:break
		test_axis=offset.normalized()*min(.63,offset.length()*1.47)
		await get_tree().physics_frame
	test_axis=Vector3.ZERO
	for frame in range(10):await get_tree().physics_frame
	var ok=Vector2(x-body.position.x,z-body.position.z).length()<.22
	if not ok:print("BLOCKED ",body.position," -> ",x,",",z)
	return ok

func check_switchback(name_label,across,entrance,landing,half_width,along_x,floors=5):
	# Walk up and back down with actual player movement. Visit each storey and half-landing.
	yaw=0.
	test_axis=Vector3.ZERO
	body.velocity=Vector3.ZERO
	body.position=Vector3(entrance,.096,across-half_width) if along_x else Vector3(across-half_width,.096,entrance)
	for frame in 4:await get_tree().physics_frame
	for direction in [1,-1]:
		for j in range(floors-1):
			var level=j if direction==1 else floors-1-j
			var side=half_width*direction
			for target in [[across-side,entrance,level],[across-side,landing,level+direction*.5],[across+side,landing,level+direction*.5],[across+side,entrance,level+direction]]:
				var ok=await walk_to(target[1],target[0]) if along_x else await walk_to(target[0],target[1])
				if not ok or abs(body.position.y-(target[2]*3.6+.06))>.15:
					print("BAD STAIR ",name_label," ",target," ",body.position)
					return false
			print(name_label," FLOOR ",level+direction+1," ",body.position)
	return true

func check_teaching(name_label,z,axis,floors):
	# Walk from the road into the new stair west of the hall, then test every storey.
	var ok=true
	if not await check_route([[-10.5,z+11],[-10.5,z+5.97],[-10.5,z+4],[-10.5,z+5.97]]):ok=false
	if not await check_switchback(name_label+" HALL WEST",-9,z+5.97,z-3.93,1.5,false,floors):ok=false
	for side in [-1,1]:
		if not await check_switchback(name_label+str(side),axis*side,z+5.97,z-3.93,1.4,false,floors):ok=false
	for j in range(floors):
		var h=3.6*j+.06
		body.position=Vector3(-axis,h+.04,z+5.97)
		body.velocity=Vector3.ZERO
		test_axis=Vector3.ZERO
		for frame in 5:await get_tree().physics_frame
		for x in [0,axis]:
			if not await walk_to(x,z+5.97) or abs(body.position.y-h)>.14:
				print("BAD GALLERY ",name_label," ",j+1," ",body.position)
				ok=false
	var path=[[0,z+10],[0,z-7],[0,z+5.97]]
	for side in [-1,1]:
		var x=axis*side-1.4
		path.append_array([[x,z+5.97],[x,z+9],[x,z+4],[x,z+5.97],[0,z+5.97]])
	if not await check_route(path):ok=false
	print("TEACHING ",name_label," HALL STAIRS GALLERIES ",ok)
	return ok

func check_stairs():
	body.position=Vector3(76.25,.09,54.02)
	body.velocity=Vector3.ZERO
	yaw=0.
	for story in range(4):
		for target in [[76.25,45.57],[79.75,45.57],[79.75,54.02],[76.25,54.02]]:
			if not await walk_to(target[0],target[1]):return false
		print("STAIRS ",story+2," ",body.position)
		if abs(body.position.y-3.6*(story+1))>.15:return false
	for target in [[64.5,54.02],[64.5,79.02],[91.5,79.02],[91.5,54.02],[76.25,54.02]]:
		if not await walk_to(target[0],target[1]) or abs(body.position.y-14.4)>.15:return false
	for story in range(4):
		for target in [[79.75,54.02],[79.75,45.57],[76.25,45.57],[76.25,54.02]]:
			if not await walk_to(target[0],target[1]):return false
		if abs(body.position.y-3.6*(3-story))>.15:return false
	return true

func check_pause():
	travel(5)
	test_axis=Vector3.FORWARD
	for frame in range(29):await get_tree().physics_frame
	var key=InputEventKey.new()
	key.pressed=true
	key.physical_keycode=KEY_H
	handle_action(key)
	var snapshot=[body.position,elapsed,yaw,pitch,camera.transform,east_gate.fraction,students[0][0].position]
	for i in range(8):
		await get_tree().physics_frame
	var ok=paused and not map_on and snapshot==[body.position,elapsed,yaw,pitch,camera.transform,east_gate.fraction,students[0][0].position]
	handle_action(key)
	ok=ok and not paused and started and camera.transform==snapshot[4]
	for frame in range(14):await get_tree().physics_frame
	test_axis=Vector3.ZERO
	ok=ok and body.position.x>snapshot[0].x+.5 and elapsed>snapshot[1]
	handle_action(key)
	key.physical_keycode=KEY_ENTER
	handle_action(key)
	return ok and not paused and started

# Route tests use the same physics, gates and world geometry as normal play.
func check_route(points):
	yaw=0.
	test_axis=Vector3.ZERO
	body.velocity=Vector3.ZERO
	body.position=Vector3(points[0][0],.099,points[0][1])
	for idx in range(1,points.size()):
		var p=points[idx]
		if not await walk_to(p[0],p[1]):return false
		var expected=p[2] if p.size()>2 else .04
		if abs(body.position.y-expected)>.17:
			print("BAD HEIGHT ",body.position," -> ",p)
			return false
	return true

func check_changes():
	var failed=0
	var paths={
		"Duxing south paving": [[40,72],[40,112],[51,112],[51,92],[40,92],[40,82],[51,82],[51,69]],
		"grade office":[[64.5,72.665],[61.9,72.665],[61.9,76.545],[64.5,76.545]],
		"screen approach":[[86,65.175],[91.6,65.175],[93.96,65.175],[91.6,65.175],[86,65.175]],
		"west stair and next classroom":[[64.73,79.41],[64.73,81.35],[64.73,79.41],[70.28,79.41],[70.28,81.66]],
		"east classroom":[[91.5,75.525],[98,75.525],[96.88,75.525],[96.88,86.85]],
		"office to Lanyue": [[0,93],[0,58,.69],[0,41],[0,31],[0,20]],
		"west phone booths": [[0,40],[-14.76,40],[-14.76,48.75],[-14.76,47.5],[-18,47.5],[-18,48.75]],
		"phones": [[0,40],[20,40],[20,48.68],[29,48.68],[12,48.68]],
		"west gate to both stairs": [[-35,69.5],[-59,69.5],[-61,71.6],[-64,72],[-64,92.3],[-81,92.3],[-81,90.5],[-81,101.4],[-60.1,101.4],[-101,101.4]],
		"track gate and table aisle": [[-104,-19],[-125,-19],[-125,27],[-155,27],[-155,8],[-155,-8],[-165,-8],[-165,-53],[-155,-53]],
		"gym and gate exit": [[-187,29],[-175,27],[-125,27],[-125,-19],[-104,-19]],
		"rostrum lectern":[[-137,-46],[-126.8,-46],[-121.3,-46,1.62],[-119.53,-46,1.81],[-119.53,-47.93,1.81],[-119.53,-43,1.81],[-118.18,-43,1.81],[-119.53,-43,1.81],[-119.53,-40,1.81],[-121.19,-40,1.62],[-126.8,-40],[-136,-40]],
		"track past stands":[[-128.4,-78],[-128.4,-43],[-128.4,-23]],
		"open A boundary": [[-121,-96],[-101,-96],[-121,-96],[-121,-80],[-101,-80],[-121,-80]],
		"basketball entrances": [[-90,-60],[-90,-80],[-57.9,-80]],
		"north grade and return": [[28,-95.5],[82,-95.5],[82,-104,.517],[82,-111,1.054],[82,-118,1.59],[82,-124,1.82],[82,-111,1.054],[82,-88]],
		"boys gate from ramp": [[82,-98],[82,-95.5],[60,-95.5],[51,-95.5],[28,-95.5],[60,-95.5]],
		"both dorms": [[28,-92],[28,-99.5],[28,-91.5],[59,-95.5]],
		"bath-1": [[91,-8.48],[97.8,-8.48],[97.8,-6.4],[118,-6.4]],
		"bath1": [[91,2.48],[97.8,2.48],[97.8,.4],[118,.4]],
		"east WC-1": [[91,5.52],[97.8,5.52],[97.8,8.25],[118,8.25]],
		"east WC1": [[91,19.48],[97.8,19.48],[97.8,16.75],[118,16.75]],
		"west WC-1": [[-80,32.48],[-87.6,32.48],[-87.6,29.75],[-107.8,29.75]],
		"west WC1": [[-80,18.52],[-87.6,18.52],[-87.6,21.25],[-107.8,21.25]],
		"grove north to south": [[82,-20],[82,-12],[81,4],[81,13],[81,20]],
		"grove crossings": [[65,3.1],[91,3.1],[91,2.48],[91,5.52],[93.7,5.52],[93.7,19.48],[91,19.48]],
		"flowerbed perimeter": [[81,4],[74,4],[74,-3.5],[81,-3.5],[81,4]],
		"east dining NS": [[92,-18],[92,-63],[92,-41],[80,-41],[80,-34],[65,-34]],
		"east dining west": [[65,-48],[92,-48],[92,-34],[65,-34]],
		"canteen gap": [[82,-14],[122,-14],[122,24.5],[86,24.5],[86,13],[64,13]],
		"gate to west WC": [[-105,-19],[-105,13],[-80,13],[-80,25.5],[-80,41]]
	}
	# Enter and back out of each booth, then continue past the corner into the plaza.
	var frontage=[[63.2,41.8]]
	for j in range(5):
		var bay=58+(2-j)*1.62
		frontage.append_array([[bay,41.8],[bay,43.12],[bay,41.8]])
	frontage.append_array([[52,41.8],[52,47.8]])
	paths["Duxing phone booths"]=frontage
	for side in [-1,1]:
		var entry=-43+3*side
		var aisle=-43+8.15*side
		paths["grandstand "+str(side)]=[[-127,entry],[-120.98,entry,1.62],[-120.98,aisle,1.62],[-112.97,aisle,4.14],[-112.97,-43+17*side,4.14],[-112.97,aisle,4.14],[-120.98,aisle,1.62],[-120.98,entry,1.62],[-127,entry]]
	for x in [-60.1,-101]:
		var half=0.95 if x>-70 else 1.5
		var points=[[x,101]]
		for f in range(3):
			points.append_array([[x+half,101,3.6*f],[x+half,111,3.6*f+1.8],[x-half,111,3.6*f+1.8],[x-half,101,3.6*f+3.6]])
		for f in [2,1,0]:
			points.append_array([[x-half,101,3.6*f+3.6],[x-half,111,3.6*f+1.8],[x+half,111,3.6*f+1.8],[x+half,101,3.6*f]])
		paths["Zhiyuan staircase "+str(x)]=points
	for name in paths:
		if name.begins_with("bath") or name.contains(" WC"):
			body.position=Vector3(0,.1,40)
			change_player(Player.GIRLS[0] if name.ends_with("-1") else Player.ORIGINAL)
		var ok=await check_route(paths[name])
		if not ok:failed+=1
		print("PATH ",name," ",ok)
	return failed


func check_school_classes():
	var errors=0
	var counts=[0,0]
	var named=[]
	for room in rooms:
		if (room[3]!=31 and room[3]!=2) or room[5] in ["楼梯间","教师办公室"]:continue
		if room[5] in ["年级办公室","小教室"]:
			if room[6].size()!=1 or room[4]!=0:errors+=1
			var probe=Transform3D(Basis.IDENTITY,Vector3(room[6][0][0],.1,room[3]-1.))
			if body.test_move(probe,Vector3.FORWARD*7.8):errors+=1
			var pane=Transform3D(Basis.IDENTITY,Vector3(room[2]-1.65 if room[5]=="年级办公室" else room[0]+1.5,.1,room[3]+.96))
			if not body.test_move(pane,Vector3.FORWARD*1.67):errors+=1
			continue
		counts[0 if room[3]==31 else 1]+=1
		if room[6].size()!=2:
			errors+=1
			continue
		var left=room[6][0][0]
		var right=room[6][1][0]
		var height=room[4]*3.6+.10
		var z=room[3]
		if z==31 and room[4]==1 and room[0]>=-6 and room[2]<=27:
			named.append(room[5])
		# Sweep the player's capsule from each doorway to the window bank and across each aisle.
		var lane=maxf(left,room[0]+2.36)
		for x in [lane,right]:
			if body.test_move(Transform3D(Basis.IDENTITY,Vector3(x,height,z-1.0)),Vector3.FORWARD*8.16):
				print("BLOCKED DOOR LANE ",room)
				errors+=1
		for b in [1.0,3.78,6.21,8.59,9.13]:
			if body.test_move(Transform3D(Basis.IDENTITY,Vector3(left,height,z-b)),Vector3.RIGHT*(right-left)):
				print("BLOCKED AISLE ",room," ",b)
				errors+=1
		var window=Transform3D(Basis.IDENTITY,Vector3((left+right)*.5,height,z+.96))
		if not body.test_move(window,Vector3.FORWARD*1.67):
			print("OPEN WINDOW ",room)
			errors+=1
	if counts!=[15,22] or named!=["高三八班","高三九班"]:errors+=1
	print("CLASSROOMS ",counts," TWO DOORS EACH ",named," ERRORS ",errors)
	return errors

func walk_named_classes():
	yaw=0.
	body.position=Vector3(1.8,3.70,31.96)
	body.velocity=Vector3.ZERO
	test_axis=Vector3.ZERO
	for frame in 4:await get_tree().physics_frame
	for room in rooms:
		if room[5] not in ["高三八班","高三九班"]:continue
		var front=room[6][0][0]
		var back=room[6][1][0]
		var lane=maxf(front,room[0]+2.36)
		for target in [[front,31.96],[front,30],[lane,30],[lane,21.94],[back,21.94],[back,31.96]]:
			if not await walk_to(target[0],target[1]) or abs(body.position.y-3.66)>.13:
				print("BAD CLASS ROUTE ",room[5]," ",target," ",body.position)
				return false
		print("FRONT DOOR TO WINDOWS TO BACK DOOR ",room[5]," ",body.position)
	return true

func walk_dorms():
	var failed=0
	for block in [[28,-111.25,1,22.8],[28,-79.75,-1,22.8],[-32,-110,1,19.6],[-32,-81,1,19.6],[112,-81,1,5.]]:
		var x=block[0]
		var z=block[1]
		var face=block[2]
		var axis=block[3]
		var east=x==112
		change_player(Player.ORIGINAL if x==28 else Player.GIRLS[0])
		var reach=axis+3.8
		var start=z+face*11.
		var path=[[x,start],[x,z],[x-reach,z],[x+reach,z],[x,z],[x,start]]
		if east:path=[[82,z],[94.5,z],[101.4,z],[x+reach,z],[x,z],[82,z]]
		if not await check_route(path):
			print("BAD DORM ENTRY ",block)
			failed+=1
		for side in [-1,1]:
			var a=x+side*reach
			if not await check_route([[a,z],[a,z-6.4],[a,z+6.4],[a,z]]):failed+=1
			if not await check_switchback("DORM "+str([x,z,side]),x+side*axis,z-face*.68,z-face*7.31,.85*side,false):failed+=1
		var wc=x if east else x-9.4
		if not await check_route([[wc,z],[wc,z-4.5],[wc-2.3,z-4.5],[wc,z-4.5],[wc+2.3,z-4.5],[wc,z-4.5],[wc,z]]):failed+=1
		if not body.test_move(Transform3D(Basis.IDENTITY,Vector3(x,.105,z-face*6.95)),Vector3(0,0,-face*2.6)):
			print("OPEN DORM REAR ",block)
			failed+=1
	change_player(Player.ORIGINAL)
	print("DORMITORIES 5 STAIRCASES 10 ERRORS ",failed)
	return failed

func walk_offices():
	var failed=0
	yaw=0.
	for door in office_doors:
		var p=door.position
		if is_zero_approx(door.rotation.y):
			body.position=p+Vector3(0,.04,1.12)
			body.velocity=Vector3.ZERO
			test_axis=Vector3.ZERO
			for frame in 15:await get_tree().physics_frame
			if door.fraction<.99:failed+=1
			for dz in [-8.4,1.12]:
				if not await walk_to(p.x,p.z+dz):failed+=1
				if dz<0:
					for frame in 36:
						if door.fraction<.01:break
						await get_tree().physics_frame
					print("GRADE OFFICE CLOSED ",p," fraction ",door.fraction)
					if door.fraction>.01:failed+=1
			continue
		var side=signf(p.x)
		body.position=p+Vector3(-side*1.29,.04,0)
		body.velocity=Vector3.ZERO
		test_axis=Vector3.ZERO
		for frame in 15:await get_tree().physics_frame
		if door.fraction<.99:failed+=1
		# Enter, reach the window aisle, and let the leaf shut before walking out.
		for t in [[side*.85,0],[side*3.916,0],[side*3.916,-9.41],[side*3.916,0],[-side*1.29,0]]:
			if not await walk_to(p.x+t[0],p.z+t[1]) or abs(body.position.y-p.y)>.15:
				print("OFFICE BLOCKED ",p," ",t," ",body.position)
				failed+=1
				break
			if t[1]<-8:
				# A fast arrival may precede the end of the hold and closing animation.
				for frame in 36:
					if door.fraction<.01:break
					await get_tree().physics_frame
				if door.fraction>.01:
					print("OFFICE DID NOT CLOSE ",p)
					failed+=1
	print("OFFICE ENTRY EXIT ",office_doors.size()," ERRORS ",failed)
	return failed if office_doors.size()==16 else failed+1

func check_rooms():
	var errors=0
	var count=0
	yaw=0
	for level in range(5):
		var floor_y=level*3.6+.06
		# The old passage is now a wall even on the office floor.
		body.position=Vector3(64.6,floor_y+.04,79.41)
		body.velocity=Vector3.ZERO
		test_axis=Vector3.LEFT
		for frame in 28:await get_tree().physics_frame
		test_axis=Vector3.ZERO
		if abs(body.position.x-63.30)>.08 or abs(body.position.y-floor_y)>.14:
			print("BAD CORNER WALL ",level+1," ",body.position)
			errors+=1
		if not await walk_to(64.73,79.41) or not await walk_to(64.73,81.5):
			print("BLOCKED CORNER DOOR ",level+1)
			errors+=1
		body.position=Vector3(101.8,floor_y+.04,75.4)
		body.velocity=Vector3.ZERO
		test_axis=Vector3.RIGHT
		for frame in 28:await get_tree().physics_frame
		test_axis=Vector3.ZERO
		if body.position.x>102.8 or body.position.x<102.25 or abs(body.position.y-floor_y)>.14:
			print("BAD WINDOW ",level+1," ",body.position)
			errors+=1
	print("SEALED CORNERS 5 ADJACENT DOORS 5 WINDOWS 5 ERRORS ",errors)
	for floor_index in range(5):
		for side in [-1,1]:
			var h=floor_index*3.6+.06
			body.position=Vector3(91.64,h+.05,66.525)
			change_player(Player.GIRLS[0] if side>0 else Player.ORIGINAL)
			var door_z=66.525+side*5.5
			var sink_z=66.525+side*3.94
			body.position=Vector3(91.64,h+.05,door_z)
			body.velocity=Vector3.ZERO
			test_axis=Vector3.ZERO
			for frame in 4:await get_tree().physics_frame
			for target in [[94.45,door_z],[94.45,sink_z],[95.82,sink_z],[95.82,door_z],[99.42,door_z]]:
				if not await walk_to(target[0],target[1]) or abs(body.position.y-h)>.14:
					print("WC BLOCKED ",floor_index+1," ",side)
					errors+=1
					break
	print("WC ROUTES 10 ERRORS ",errors)
	for room in rooms:
		var h=room[4]*3.6+.06
		for door in room[6]:
			body.position=Vector3(door[0],h+.04,door[1])
			if room[5] in ["男卫生间","女卫生间"]:change_player(Player.GIRLS[0] if room[5]=="女卫生间" else Player.ORIGINAL)
			body.velocity=Vector3.ZERO
			test_axis=Vector3.ZERO
			for frame in 3:await get_tree().physics_frame
			var delta=Vector3(door[2]-door[0],0,door[3]-door[1])
			test_axis=delta.normalized()
			for frame in 24:await get_tree().physics_frame
			count+=1
			if (body.position-Vector3(door[0],h,door[1])).dot(test_axis)<1.77 or abs(body.position.y-h)>.13:
				print("BAD DOOR ",room[5]," ",room[4]+1," ",door," ",body.position)
				errors+=1
	test_axis=Vector3.ZERO
	print("ROOMS ",rooms.size()," DOORS ",count," ERRORS ",errors)
	return errors

func walk_check():
	await get_tree().physics_frame
	await get_tree().physics_frame
	simulate=true
	var fail=0
	for r in [[45,99,1,0,99,52.67,99],[45,110,1,0,99,52.67,110],[-104,10,-1,0,85,-109.55,10],[-106,22.1,-1,0,55,-109.14,22.1],[-106,28.9,-1,0,55,-109.14,28.9],[-119,36,0,1,72,-119,40.1],[-158,25,0,-1,70,-158,19.74],[-40,73,0,-1,140,-40,63.15],[-46,72,0,-1,140,-46,63.15],[16,125,0,-1,180,16,100],[0,45,0,-1,428,0,-15],[42,-21,0,-1,176,42,-45],[30,66.525,1,0,346,78.35,66.525],[25,94,1,0,142,37,94],[25,88,1,0,142,37,88],[45,66,0,1,390,45,114.46],[45,121,0,-1,92,45,115.54],[45,66,0,-1,188,45,40],[51,66.525,-1,0,160,29.27,66.525],[16,103,0,1,160,16,124.9],[22,123,0,-1,57,22,116.53],[-83,-13,0,-1,206,-83,-42],[96.88,86.85,0,-1,80,96.88,75.85],[0,125,0,-1,120,0,118],[90.97,61.025,1,0,49,95.13,61.025],[60,-20,0,-1,620,60,-107],[-38,76,-1,0,110,-47.56,76],[-81,-59,0,-1,84,-81,-63.5],[82,-93,0,-1,295,82,-126.44]]:
		body.position=Vector3(0,.1,40)
		change_player(Player.GIRLS[0] if required_group(Vector3(r[0],.09,r[1]))==GIRLS else Player.ORIGINAL)
		body.position=Vector3(r[0],.09,r[1])
		body.velocity=Vector3.ZERO
		test_axis=Vector3(r[2],0,r[3])
		for frame in range(r[4]):await get_tree().physics_frame
		var ok=Vector2(body.position.x-r[5],body.position.z-r[6]).length()<1.65
		if not ok:fail+=1
		print("ROUTE ",r," ",body.position," ",ok)
	for side in [-1,1]:
		if not await check_switchback("DINING"+str(side),-41+side*11.6,88.69,80.56,1.4,true,3):fail+=1
		var stair_x=-83+side*16.25
		var path=[[stair_x,-18],[stair_x,-26.62,1.86],[stair_x,-33,3.66],[stair_x+side*.85,-33,3.66],[stair_x+side*.85,-51,3.66],[-83,-51,3.66],[stair_x+side*.85,-51,3.66],[stair_x+side*.85,-33,3.66],[stair_x,-33,3.66],[stair_x,-26.62,1.86],[stair_x,-18]]
		var ok=await check_route(path)
		print("WEST DINING OUTDOOR ",side," ",ok)
		if not ok:fail+=1
	fail+=await walk_dorms()
	fail+=await check_changes()
	fail+=check_school_classes()
	fail+=await walk_offices()
	if not await walk_named_classes():fail+=1
	fail+=await check_rooms()
	if not await check_switchback("CORNER",65.8,79.37,87.48,1.4,false):fail+=1
	if not await check_switchback("SCREEN",66.525,91.6,101.91,1.35,true):fail+=1
	if not await check_teaching("LANYUE",26,29.76,3):fail+=1
	if not await check_teaching("TENGFEI",-3,34.72,4):fail+=1
	var stairs_ok=await check_stairs()
	print("STAIRS AND GALLERY ",stairs_ok)
	if not stairs_ok:fail+=1
	var pause_ok=await check_pause()
	print("H PAUSE AND ENTER RESUME ",pause_ok)
	if not pause_ok:fail+=1
	test_axis=Vector3.ZERO
	for j in range(lookouts.size()):
		menu(false,true)
		var key=InputEventKey.new()
		key.pressed=true
		key.physical_keycode=KEY_LEFT
		handle_action(key)
		key.physical_keycode=KEY_DOWN
		for step in range(j):handle_action(key)
		key.physical_keycode=KEY_ENTER
		handle_action(key)
		if map_on or map_choice!=sites.size()+j:fail+=1
		for frame in range(16):await get_tree().physics_frame
		var target=Vector3(lookouts[j][1],.04,lookouts[j][2])
		if target.distance_to(body.position)>.14:
			print("JUMP ERROR ",j,body.position)
			fail+=1
	for i in range(sites.size()):
		travel(i)
		test_axis=Vector3.ZERO
		for frame in range(14):await get_tree().physics_frame
		var v=body.position
		if abs(v.x-sites[i][1])+abs(v.z-sites[i][2])>.1 or abs(v.y)>.18:print("LAND ERROR ",i,v);fail+=1
		body.position=Vector3(sites[i][4],.1,sites[i][5])
		await get_tree().process_frame
		await get_tree().process_frame
		stamp()
	if visited.size()!=sites.size():fail+=1
	print("STAMPS ",visited.size()," ERRORS ",fail)
	get_tree().quit(1 if fail>0 else 0)
func check_cast():
	for dusk in [true,false]:
		evening=dusk
		set_sun()
		camera.position=Vector3(0,5,100)
		camera.rotation=Vector3(.42,0,0)
		for frame in 3:await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://sunset-check.png" if dusk else "user://sky-check.png")
	home=true
	home_panel=2
	hud.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://donation-check.png")
	home_panel=0
	home=false
	await get_tree().physics_frame
	await get_tree().process_frame
	started=true
	travel(0)
	var old_pos=body.position
	var failed=0
	for i in range(Player.NAMES.size()):
		picker.open()
		var tab=picker.TEACHER_TAB if Player.ORDER[i] in Player.TEACHERS else picker.STUDENT_TAB
		picker.respond(picker.hit(tab.get_center()))
		picker.respond(picker.hit(picker.slot(Player.ORDER[i]).get_center()))
		if picker.choice!=Player.ORDER[i] or picker.preview.index!=Player.ORDER[i]:failed+=1
		for k in range(4):await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://cast"+str(i)+".png")
		if Player.ORDER[i] in Player.TEACHERS:
			picker.angle=PI*.5
			picker.target_angle=picker.angle
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://side"+str(i)+".png")
		picker.target_angle=PI
		picker.angle=PI
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://back"+str(i)+".png")
		picker.respond(KEY_ENTER)
		if avatar.index!=Player.ORDER[i] or paused or picker.visible or body.position!=old_pos:failed+=1
		avatar.animate(.1,8.55,false)
		avatar.animate(.1,3.,true)
		await get_tree().process_frame
	menu(true)
	picker.open()
	picker.respond(KEY_DOWN)
	if picker.choice!=Player.TEACHERS[0]:failed+=1
	picker.respond(KEY_UP)
	if picker.choice!=Player.ORDER.back():failed+=1
	picker.respond(KEY_1)
	picker.respond(KEY_ESCAPE)
	if not paused or picker.visible or avatar.index!=Player.ORDER.back():failed+=1
	picker.open(true)
	picker.respond(KEY_A)
	for n in Player.ORDER.size():
		if Player.ORDER[n]==avatar.index:continue
		var key=picker.hit(picker.npc_card(n).get_center())
		if key!=picker.PICK+n:failed+=1
		picker.respond(key)
		if Player.ORDER[n] in picker.draft:failed+=1
		picker.respond(key)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://npc36.png")
	picker.respond(KEY_ENTER)
	if students.size()!=Player.ORDER.size()-1:failed+=1
	print("CAST CHECK ",failed," errors")
	get_tree().quit(failed)

func verify():
	await get_tree().physics_frame
	await get_tree().physics_frame
	for i in range(134 if OS.get_cmdline_user_args().has("service") else 0,142):
		if OS.get_cmdline_user_args().has("preview") and i<61 and i not in [12,13,14,47,49]:continue
		if i<13:travel(i)
		started=i>0
		if i==13:map_on=true
		if i==14:
			map_on=false
			body.position=Vector3(68,.07,66.525)
			yaw=-PI/2
			avatar.rotation.y=yaw
			pitch=.07
			camera_pos()
		if i==15:
			yaw=0.
			avatar.rotation.y=yaw
			body.position=Vector3(-83,.06,-32)
			pitch=-.059
			camera_pos()
		if i==16:
			body.position=Vector3(0,.06,12)
			yaw=PI
			pitch=.08
			camera_pos()
		if i==17:
			evening=true
			set_sun()
			travel(4)
		if i==18:
			travel(1)
		if i==19:
			clean=true
			camera.near=5.0
			evening=false
			set_sun()
			env.fog_density=.00052
			camera.position=Vector3(92,176,191)
			camera.look_at(Vector3(-26,0,0))
		if i==20:
			camera.near=.195
			env.fog_density=.00195
			body.position=Vector3(-83,.042,-38)
			camera.position=Vector3(-83.76,1.45,-40.97)
			camera.look_at(Vector3(-83,.99,-38))
		if i==21:
			clean=false
			menu(true)
		if i==22:
			menu(false)
			clean=true
			camera.position=Vector3(19,7.7,103)
			camera.look_at(Vector3(0,7,60))
		if i==23:
			evening=true
			set_sun()
			camera.position=Vector3(48,2.57,-27)
			camera.look_at(Vector3(41.25,2.6,-44))
		if i>=24 and i<61:
			evening=false
			set_sun()
			camera.fov=42.0 if i==33 else 62.0
			clean=true
			avatar.visible=false
			var views=[
			 [Vector3(14.7,2.18,123.8),Vector3(18.7,1.74,114.4)],
			 [Vector3(19,2.30,89.4),Vector3(37.6,1.64,81.54)],
			 [Vector3(26.6,2,66.525),Vector3(53,5,66.525)],
			 [Vector3(39.92,2.23,66.525),Vector3(53,5.6,66.525)],
			 [Vector3(61.51,1.82,66.525),Vector3(89,3.07,66.525)],
			 [Vector3(65.57,12.49,58.08),Vector3(85.6,8.65,68)],
			 [Vector3(78,51,66.625),Vector3(78,0,66.525)],
			 [Vector3(16.1,2.03,121.71),Vector3(16.13,1.82,114.64)],
			 [Vector3(76.25,1.68,55.0),Vector3(76.25,2.41,45.5)],
			 [Vector3(14.6,29.0,66.525),Vector3(53,4.62,66.525)],
			 [Vector3(44.5,2.24,69.6),Vector3(45,2.07,45)],
			 [Vector3(45.77,2.45,64.5),Vector3(46.36,1.81,80)],
			 [Vector3(33.75,1.947,66.525),Vector3(53.5,4.75,66.525)],
			 [Vector3(78,1.84,66.525),Vector3(58,7.67,66.525)],
			 [Vector3(39,7.85,63.87),Vector3(53.5,5.93,69.57)],
			 [Vector3(85.7,2.65,-4.5),Vector3(99.7,2.46,-1.8)],
			 [Vector3(10.8,2.86,35.95),Vector3(.57,5.34,48.6)],
			 [Vector3(0,2.25,60.65),Vector3(0,2.06,32)],
			 [Vector3(12.56,1.73,46.78),Vector3(16.37,1.52,49.92)],
			 [Vector3(25,1.95,40.2),Vector3(-5,3.56,41.9)],
			 [Vector3(-57.89,2.18,65.3),Vector3(-47.4,1.81,70.4)],
			 [Vector3(-69.34,2.14,88.15),Vector3(-82,2.32,95.9)],
			 [Vector3(-81.5,1.8,98.75),Vector3(-64,1.96,99)],
			 [Vector3(-65.55,1.68,99.73),Vector3(-65,1.7,104)],
			 [Vector3(-61.11,3.27,-59.15),Vector3(-85,1.966,-87)],
			 [Vector3(-83.71,26.11,-51.59),Vector3(-85,0,-91)],
			 [Vector3(82,1.86,-91),Vector3(82,4.6,-123)],
			 [Vector3(82,4.24,-116.7),Vector3(82,5.01,-126.54)],
			 [Vector3(61,2.61,-95.5),Vector3(23,4.49,-95.5)],
			 [Vector3(28,59,-95.499),Vector3(28,0,-95.5)],
			 [Vector3(-81,2.02,87.3),Vector3(-81,2.97,96.44)],
			 [Vector3(-101,1.68,99.73),Vector3(-101,1.74,107)],
			 [Vector3(91,2.3,3.5),Vector3(99.6,2.36,1.66)],
			 [Vector3(-90,1.92,-58.69),Vector3(-90,2.19,-80)],
			 [Vector3(10.2,2.42,39.4),Vector3(18.36,2.14,49.72)],
			 [Vector3(98,14.52,-78),Vector3(57,3.56,-100)],
			 [Vector3(-53.6,1.842,69.58),Vector3(-73,2.43,72.27)]
			]
			var view=views[i-24]
			if i>=39:body.position=view[0]
			camera.position=view[0]
			camera.look_at(view[1])
			if i==31:front_gate.set_fraction(1.)
			if i==36:east_gate.set_fraction(1.)
		if i>=134:
			clean=true
			avatar.visible=false
			var view=[
			 [Vector3(74,3.2,9),Vector3(96,2,-1)],
			 [Vector3(87,2.1,14),Vector3(96,1.9,12.5)],
			 [Vector3(107,1.73,16.2),Vector3(107,1.08,20.85)],
			 [Vector3(-73,2.32,26.5),Vector3(-85.8,2,25.5)],
			 [Vector3(-100,2.16,-19),Vector3(-111,1.8,-19)],
			 [Vector3(99,2,1),Vector3(118,1.42,0)],
			 [Vector3(-128,64,49),Vector3(-128,0,23)],
			 [Vector3(83,2,-14),Vector3(114,2,-14)]][i-134]
			body.position=view[0]
			camera.position=view[0]
			camera.look_at(view[1])
		elif i>=73:
			clean=true
			avatar.visible=false
			var extra=[[Vector3(-40,2.15,74.8),Vector3(-40,3.78,62.75)],[Vector3(-14.79,1.78,44.3),Vector3(-14.79,1.55,49.7)],[Vector3(-12.19,1.72,46.97),Vector3(-13.45,1.62,49.6)],[Vector3(-155,150,-42.45),Vector3(-155,0,-42.5)],[Vector3(-101,2.03,28.8),Vector3(-110,1.63,27)],[Vector3(-134,3.4,25.4),Vector3(-156,1.1,21)],[Vector3(-177.7,2.51,35.6),Vector3(-187,1.35,26)],[Vector3(-119,3.6,-88),Vector3(-98,1.4,-91)],[Vector3(45.7,2.7,65.4),Vector3(45.2,1.18,98)],[Vector3(45,2.35,105),Vector3(45.2,1.6,115)],[Vector3(39.6,4.7,75),Vector3(52.8,6.34,99)],[Vector3(66,44,146),Vector3(48,0,97)],[Vector3(84.15,1.54,66.525),Vector3(93,1.77,66.525)],[Vector3(96.35,1.79,61.28),Vector3(100.3,1.38,62.88)],[Vector3(69,1.86,74.53),Vector3(62,1.72,74.53)],[Vector3(62.32,1.92,72.32),Vector3(57,1.45,74.5)],[Vector3(97.9,2.12,87.86),Vector3(98,1.38,78)],[Vector3(86.87,16.51,87.9),Vector3(79.8,15.62,84.5)],[Vector3(91.22,16.2,57.5),Vector3(93.2,16.05,66.4)],[Vector3(64.41,8.84,73.7),Vector3(63.60,8.82,80.5)],[Vector3(61.86,8.84,77.57),Vector3(57.6,8.63,71.2)],[Vector3(70,8.84,47.04),Vector3(68,8.31,44.525)],[Vector3(56.1,12.44,56.8),Vector3(53,11.5,58.1)],[Vector3(70.2,5.24,83.3),Vector3(69.2,5.01,80.5)],[Vector3(38,8.5,82),Vector3(54,8.9,73)],[Vector3(100.6,1.64,82.65),Vector3(103,1.65,81.4)],[Vector3(85.4,16.04,85.6),Vector3(86.24,15.38,88.52)],[Vector3(39,2.85,87),Vector3(53,4.1,85.75)],[Vector3(38.65,6.6,78),Vector3(53,7.95,89.25)],[Vector3(67.4,5.24,79.32),Vector3(63,5.23,79.28)],[Vector3(65.7,1.64,80.13),Vector3(65.7,2.07,85.4)],[Vector3(71,8.84,78.16),Vector3(70.65,8.94,80.525)],[Vector3(64.8,16.04,74.28),Vector3(62.77,16.10,80.48)],[Vector3(67.64,2.22,75.9),Vector3(64.8,2.22,80.525)],[Vector3(85.61,1.89,66.525),Vector3(93,2.61,66.525)],[Vector3(91.12,1.77,66.525),Vector3(98,2.34,66.525)],[Vector3(65.8,8.96,79.11),Vector3(65.8,9.10,85.4)],[Vector3(91.6,16.04,66.525),Vector3(97,15.67,66.525)],[Vector3(101.9,7.04,65.65),Vector3(94.6,9.02,68.4)],[Vector3(51.13,2.96,36.8),Vector3(55.34,1.26,44.5)],[Vector3(58,1.69,37.56),Vector3(58,1.54,44.13)],[Vector3(59.72,1.61,41.15),Vector3(59.62,1.50,44.13)],[Vector3(21,1.98,41.5),Vector3(21,1.57,49.81)],[Vector3(29.76,2.56,41.2),Vector3(29.76,4.08,31.0)],[Vector3(-29.76,2.44,40.82),Vector3(-29.76,4,31.0)],[Vector3(0,1.83,36),Vector3(0,1.68,24)],[Vector3(34.72,2.87,14.5),Vector3(34.72,5.19,2)],[Vector3(-34.72,2.64,14.1),Vector3(-34.72,5.12,2)],[Vector3(0,1.85,7),Vector3(0,1.56,-4)],[Vector3(29.58,1.74,33.8),Vector3(29.76,2.07,26)],[Vector3(-34.72,5.31,4.15),Vector3(-34.72,5.32,-5)],[Vector3(34.5,12.44,2.96),Vector3(4,12.2,2.86)],[Vector3(1.15,1.75,29.35),Vector3(-1,1.61,20)],[Vector3(-148,2.47,-43),Vector3(-116,2.75,-43)],[Vector3(-144,5.6,-57),Vector3(-117,2.74,-42.7)],[Vector3(-135,2.03,-39),Vector3(-116,3.61,-43)],[Vector3(-119.6,3.42,-45.3),Vector3(-113.5,3.56,-43)],[Vector3(-113.4,5.93,-57),Vector3(-153,1,-48)],[Vector3(-155,125,-49),Vector3(-155,0,-49.12)],[Vector3(-172,4.92,-112),Vector3(-143,.88,-87)],[Vector3(-145.3,2.19,-39.71),Vector3(-119,2.72,-44)]][i-73]
			body.position=extra[0]
			camera.position=extra[0]
			camera.look_at(extra[1])
		elif i>=61:
			clean=false
			avatar.visible=true
			distance=5.2
			if i<69:
				var poses=[
				 [87.5,2.8,-134],[0,41.55,180],[-56.5,69.4,-115],[-69.5,88.5,128],
				 [-65,-61,48],[82,-91,0],[32,-95.5,151],[32,-95.5,42]]
				var pose=poses[i-61]
				body.position=Vector3(pose[0],.05,pose[1])
				yaw=deg_to_rad(pose[2])
				avatar.rotation.y=yaw
				pitch=-.066
				camera_pos()
			else:travel(sites.size()+i-69)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img=get_viewport().get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path("user://shot"+str(i)+".png"))
		print("SHOT ",i," ",OS.get_user_data_dir())
	print("TEST FINISHED")
	get_tree().quit()


func check_mornings():
	var group=school.group
	var ok=true
	for rate in range(school.SPEEDS.size()):
		school.speed=rate
		school.day=rate+1
		school.slot=0
		school.minute=360.
		var arrivals={}
		var last=360.
		var first=390.
		var dt=.18
		while school.minute<389.95:
			for p in students:
				var id=p[0].index
				if not group.places.has(id) or arrivals.has(id):continue
				group.student(p[0],self,dt)
				if group.nav_pos.has(id) and group.nav_pos[id].distance_to(group.places[id])<.1:
					arrivals[id]=school.minute
					first=minf(first,school.minute)
					last=maxf(last,school.minute)
			school.minute+=dt*school.SPEEDS[rate]
		print("MORNING ",school.SPEEDS[rate]," ",arrivals.size(),"/",group.places.size()," arrival minutes ",first," to ",last)
		if arrivals.size()!=group.places.size() or first>=last:ok=false
	return ok

func check_east_services():
	var valid=true
	for j in 4:
		var y=j*3.6+.1
		body.position=Vector3(-63.25,y,102)
		body.velocity=Vector3.ZERO
		for frame in 5:await get_tree().physics_frame
		if not await walk_to(-63.25,106.7) or not near_water() or in_restroom():valid=false
		if not body.test_move(body.global_transform,Vector3(-2,0,0)):valid=false
		for q in [[-63.25,102],[-66.25,102],[-66.25,104.8],[-65.25,104.8],[-65.25,109.4]]:
			if not await walk_to(q[0],q[1]):valid=false
		for x in [-65.69,-66.81]:
			if not await walk_to(x,109.4) or not await walk_to(x,112) or not in_restroom() or near_water():valid=false
			if not await walk_to(x,109.4):valid=false
		if abs(body.position.y-y)>.15:valid=false
		print("EAST SERVICES ",j+1," ",valid)
	return valid

func check_west():
	await get_tree().physics_frame
	await get_tree().physics_frame
	simulate=true
	var ok=await check_switchback("WEST",95.5,-110.4,-118.25,1.5,true,4)
	for level in range(4):
		body.position=Vector3(-111.2,3.6*level+.09,97)
		if not await walk_to(-111.2,85) or not await walk_to(-111.2,96) or not await walk_to(-105.5,96):ok=false
		body.velocity=Vector3.ZERO
		if not await walk_to(-105.5,101) or not await walk_to(-98,101) or abs(body.position.y-level*3.6)>.16:ok=false
	for x in [-60.1,-101]:
		var half=0.95 if x>-70 else 1.5
		if not await check_switchback("INSIDE",x,101,111,-half,false,4):ok=false
	if not await check_east_services():ok=false
	var checked=0
	for room in rooms:
		if room[5]!="志远楼教室":continue
		var y=room[4]*3.6+.1
		for d in room[6]:
			body.position=Vector3(d[0],y,d[1])
			body.velocity=Vector3.ZERO
			for frame in 5:await get_tree().physics_frame
			if not await walk_to(d[2],d[3]) or not await walk_to(d[0],d[1]) or abs(body.position.y-y)>.17:ok=false
			else:checked+=1
	print("ZHIYUAN DOORS ",checked)
	if checked!=40:ok=false
	for route in [[[-121.6,78.35],[-114.6,78.35]],[[-109.4,78.35],[-102.3,78.35]],[[-113,91],[-113,64],[-111,64],[-111,91]],[[-98,94],[-111.2,94],[-111.2,90.25],[-116,90.25],[-106,90.25],[-111.2,90.25],[-111.2,96]],[[-63,73],[-63,97],[-64,97],[-64,88]],[[-97,69.9],[-97,80]],[[-17.9,48.6],[-11.6,48.6]],[[55,43],[61,43]],[[-42,69.5],[-59,69.5],[-61,71.6],[-64,72],[-64,90],[-81,90],[-81,101]],[[-58,69.5],[-61,67.6],[-66,67.6],[-68,69.5]],[[-98,68],[-98,82]],[[-51,48],[-45,48]],[[-64,88],[-81,88],[-81,101],[-102,101]],[[-64,92.4],[-81,92.4],[-81,101],[-65,101]],[[-100,65],[-100,86],[-98,86],[-62,86]]]:
		if not await check_route(route):ok=false
	if check_school_classes()!=0:ok=false
	picker.open()
	picker.respond(picker.hit(picker.STUDENT_TAB.get_center()))
	picker.respond(picker.hit(picker.slot(31).get_center()))
	if picker.choice!=31 or picker.preview.index!=31:ok=false
	picker.respond(KEY_ENTER)
	if avatar.index!=31:ok=false
	print("CAST 31 ",Player.NAMES[avatar.index])
	change_player(Player.ORIGINAL)
	for mode in range(3):
		home_panel=0
		if mode<2:home_input(KEY_1 if mode==0 else KEY_2)
		else:
			begin_school(picker.students[0])
			school_input(KEY_8)
		var valid=(fun_mode==(mode!=0) and (school!=null)==(mode==2))
		if not await check_route([[-98,94],[-111.2,94],[-111.2,90.25],[-116,90.25],[-107,90.25]]):valid=false
		for floor_id in range(4):
			var groups=furniture.class_seats.get(floor_id,[])
			if groups.size()!=390:valid=false
			for at in [Vector3(-118.15,3.6*floor_id+.06,75),Vector3(-105.85,3.6*floor_id+.06,75)]:
				furniture.nearby(at)
				if furniture.choices.is_empty():valid=false
		print("ZHIYUAN MODE ",mode," ",valid)
		if not valid:ok=false
	if school:
		if not check_mornings():ok=false
		leave_school()
	print("WEST CHECK ",ok)
	get_tree().quit(0 if ok else 1)




func rhythm_key(key):
	var event=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	rhythm.handle_input(event)

func capture_test(label):
	for f in range(4):await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://test519_"+label+".png")

func check_rhythm():
	await get_tree().process_frame
	home=true
	home_panel=0
	hud.visible=true
	hud.queue_redraw()
	await capture_test("home")
	picker.open()
	picker.respond(picker.hit(picker.STUDENT_TAB.get_center()))
	picker.respond(picker.hit(picker.slot(32).get_center()))
	await capture_test("ming")
	picker.respond(KEY_ENTER)
	var ok=avatar.index==32 and picker.students.size()==27
	print("CAST 32 ",Player.NAMES[avatar.index]," ",ok)
	home_input(KEY_4)
	await capture_test("choose")
	for r in 3:
		rhythm_key(KEY_1+r)
		ok=ok and rhythm.visible and rhythm.state=="intro" and rhythm.role==r
		rhythm_key(KEY_ENTER)
		await capture_test("play"+str(r))
		ok=ok and rhythm.state=="play" and rhythm.stage_vp!=null
		var fp=rhythm.pl_first_person
		rhythm_key(KEY_V)
		ok=ok and fp!=rhythm.pl_first_person
		rhythm_key(KEY_SPACE)
		rhythm_key(KEY_ESCAPE)
		ok=ok and rhythm.state=="select"
		print("ROLE ",r," ",ok)
	rhythm_key(KEY_ESCAPE)
	print("RHYTHM CHECK ",ok and home and not rhythm.visible)
	print(OS.get_user_data_dir())
	get_tree().quit()


func check_rendering():
	set_physics_process(false)
	set_process(false)
	await get_tree().process_frame
	hud.visible=false
	avatar.visible=false
	var views=[
		[Vector3(49.5,2.1,-28.1),Vector3(41.7,2.3,-42)],
		[Vector3(19,3.2,102),Vector3(0,6,60)],
		[Vector3(-61,2,83),Vector3(-84,4.6,102)],
		[Vector3(2.1,5.5,29.2),Vector3(6,5,22)],
		[Vector3(-58,2,13),Vector3(-92,4,14)],
		[Vector3(40,2,-17),Vector3(46,3,-46)],
		[Vector3(33,2,88),Vector3(38,3.8,66)]]
	var suffix=OS.get_cmdline_user_args()[-1].validate_filename()
	views.append(views[3])
	views.append(views[6])
	views.append(views[0])
	for idx in views.size():
		evening=idx>=5
		if idx==8:
			school=preload("res://school_day.gd").new(false)
			school.minute=1240.
		if idx==9:
			evening=false
			school.minute=391.
		set_sun()
		camera.position=views[idx][0]
		camera.look_at(views[idx][1])
		room_lighting(true)
		lake_water.update(2.,camera,false)
		real_trees.update(2.)
		land.set_shader_parameter("campus_time",2.)
		for frame in range(6):await RenderingServer.frame_post_draw
		var dest=ProjectSettings.globalize_path("res://../output/") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir()+"/"
		get_viewport().get_texture().get_image().save_png(dest+suffix+str(idx)+".png")
	school=null
	enhanced_visuals=false
	visual_quality()
	for frame in 3:await RenderingServer.frame_post_draw
	enhanced_visuals=true
	visual_quality()
	for frame in 3:await RenderingServer.frame_post_draw
	print("RENDER CHECK ",suffix)
	await get_tree().process_frame
	get_tree().quit()


func check_gait():
	set_physics_process(false)
	set_process(false)
	if OS.get_cmdline_user_args().has("poses"):
		hud.visible=false
		change_player(31)
		body.position=Vector3(24,.06,89)
		avatar.visible=true
		avatar.rotation.y=0.
		camera.position=body.position+Vector3(3.5,1.15,-1.3)
		camera.look_at(body.position+Vector3(0,.95,0))
		for k in range(4):
			avatar.phase=k*PI*.5
			avatar.blend=1.
			avatar.gait_pace=4.48
			avatar.animate(0.,4.48,false)
			await capture_test("step"+str(k))
	var failures=0
	var worst=0.
	for id in Player.ORDER:
		change_player(id)
		for rate in [30,60,120]:
			var dt=1./rate
			for speed in [0.,2.,4.48,8.55,0.]:
				for frame in rate:
					avatar.animate(dt,speed,false)
					var floor_error=10.
					for joint in avatar.limbs:
						var loc=joint[0].transform*joint[1].transform*joint[5].transform
						if not loc.is_finite() or loc.origin.y<.089:failures+=1
						floor_error=minf(floor_error,absf(loc.origin.y-.093))
					if speed<=2. and frame>rate*.5:worst=maxf(worst,floor_error)
			for frame in rate:
				avatar.rotation.y+=dt*3.
				avatar.grade=.4 if frame<rate*.5 else -.4
				avatar.animate(dt,3.,false)
			for frame in rate:
				avatar.animate(dt,2.,frame<rate*.5)
				if not avatar.torso.transform.is_finite():failures+=1
	print("GAIT CHECK ",Player.ORDER.size()," actors, errors ",failures," sole deviation ",worst)
	get_tree().quit()
