extends RefCounted

const NpcAI = preload("res://npc_ai.gd")

var anger=0
var penalties=0
var sent_home=false
var until=0.
var cooldown=0.
var delay=0.
var action=""
var remaining=0.
var duration=0.
var target=Vector3.ZERO
var bubble=""
var ttl=0.
var drink_at=INF
var last_round=-1
var habit=""
var props={}
var hunting=false
var truant_sec=0.0
var truant_anger_t=0.0
var hunt_warn_t=0.0
var hunt_last_known=Vector3.ZERO
var hunt_path=[]
var hunt_repath_t=0.0
var hunt_stuck_pos=Vector3.ZERO
var hunt_stuck_t=0.0
var hunt_search_t=0.0

func _init():
	if randf()<.5:drink_at=randi_range(1120,1290)

func say(words,seconds=3.):
	bubble=words
	ttl=seconds

func start(kind,seconds):
	action=kind
	duration=seconds
	remaining=seconds

func update(d,delta):
	if action!="":delay+=delta
	var patrol=d.staff[23]
	if d.minute>=1350:
		var t=fposmod(d.minute-1350.,36.)
		var x=clampf(t-9.,0.,6.)
		var walk=(t-x)*1.6-2.4
		walk=fposmod(walk,48.)
		patrol.position=Vector3(d.spawn.x+12.-absf(walk-24.),.06,-81. if d.female else -79.75)
		patrol.yaw=-PI*.5 if walk<24. else PI*.5
		if t>=9. and t<15.:
			patrol.position.x=d.spawn.x
			patrol.yaw=PI
		patrol.task="夜巡"
		patrol.at_desk=false
		patrol.speed=0. if t>=9. and t<15. else 1.6
		return
	if d.life.dozing:
		patrol.at_desk=false
		patrol.position=d.life.waker
		patrol.yaw=d.life.facing
		patrol.speed=0.
		return
	if d.minute<390.:
		patrol.at_desk=false
		patrol.task="揽月楼前"
		patrol.position=Vector3(28.4,.012,36.)
		patrol.speed=0.
		patrol.yaw=PI+.42*sin(d.minute*.54)
		return
	if hunting:
		return
	if delay==0.:delay=390.-360.-patrol.delay-(patrol.lengths[3]+5.71)*patrol.WALK/patrol.total
	patrol.sample(d.minute-delay)
	if d.minute>=drink_at and action=="":
		drink_at=INF
		start("酒",2.)
	if patrol.task=="揽月楼前" and action=="":
		var lap=floori((d.minute-delay-360.-patrol.delay)/patrol.ROUND)
		if lap!=last_round:
			last_round=lap
			habit="烟" if randf()<.45 else ""
		if habit!="" and patrol.position.x<29:
			start(habit,2.3)
			habit=""

func violation(g):
	var d=g.school
	var p=g.body.position
	if d.life.returning or d.minute>=1350 or d.life.dozing or d.life.visit>0 or d.life.away:return ""
	if d.life.buddy>=0 and not d.life.night_chat:return "自习说话"
	if d.leave_pass or d.office(p) or d.minute<until or d.minute<390:return ""
	if d.recitation():
		if not d.in_class(p) or not d.reading:return "未站立"+d.title()
	elif d.lesson():
		if not d.in_class(p):return "上课离班"
		if not d.studying:return "没有在学习"
	return ""

func watch(g,dt):
	var d=g.school
	var patrol=d.staff[23]
	ttl=maxf(0.,ttl-dt)
	if remaining>0:
		remaining-=dt
		if remaining<=0:
			if action=="踢" and anger>=100:punish(g)
			if action=="酒":
				anger=mini(100,anger+20)
				say("喝完酒，怒气 +20%")
			action=""
		return
	if until>0 and d.minute>=until:
		until=0.
		say("罚站结束，回班吧")
		cooldown=d.minute+5
	# 迟到/逃课检测：早读、晚读、正课、自习超过 1.5 分钟仍未进班（且无假条）-> 石主任全校追踪 + 持续涨怒气
	var since_slot=d.minute-d.periods[d.slot][0]
	var must_attend=(d.recitation() or d.lesson()) and since_slot>=1.5
	var is_truant=must_attend and not d.in_class(g.body.position) and not d.leave_pass and not d.office(g.body.position) and d.minute>=until and not d.life.away and not d.life.returning and not d.life.dozing and d.minute<1350 and g.rescue_t<=0.0
	if is_truant:
		truant_sec+=dt
		if truant_sec>=2.5:
			var space=g.get_world_3d().direct_space_state
			if not hunting:
				hunting=true
				patrol.at_desk=false
				patrol.task="全校搜寻逃课学生"
				hunt_last_known=g.body.position
				hunt_path=d.group.build_commute_path(patrol.position,hunt_last_known,23)
				hunt_repath_t=0.0
				hunt_stuck_pos=patrol.position
				hunt_stuck_t=0.0
				hunt_search_t=0.0
				say("迟到逃课了！全校给我找出来！",3.5)
			truant_anger_t+=dt
			if truant_anger_t>=6.0:
				truant_anger_t=0.0
				anger=mini(100,anger+6)
				say("还不回班上课？怒气 +6%",2.6)
			# 分层感知：先查视线与听觉，看见则更新最后目击点；看不见则按最后目击点与主干道搜寻
			var can_see=NpcAI.has_line_of_sight(space,patrol.position,patrol.yaw,g.body.position,28.0,0.05,6.5)
			if can_see:
				hunt_last_known=g.body.position
				hunt_search_t=0.0
			else:
				hunt_search_t+=dt
				# 搜寻一段时间后通过保安/同学汇报更新大致区域
				if hunt_search_t>=4.5 and hunt_path.is_empty():
					hunt_last_known=g.body.position
					hunt_path=d.group.build_commute_path(patrol.position,hunt_last_known,23)
					hunt_search_t=0.0
			hunt_repath_t+=dt
			if hunt_repath_t>=1.2:
				hunt_repath_t=0.0
				if hunt_path.is_empty() or (hunt_path.back() as Vector3).distance_to(hunt_last_known)>2.5:
					hunt_path=d.group.build_commute_path(patrol.position,hunt_last_known,23)
			var goal:Vector3=hunt_last_known
			var diff=g.body.position-patrol.position
			var moved_ok=false
			# 同楼层且视野畅通时采用物理胶囊防穿墙步进直追；否则沿楼梯与校园主干道分段移动
			if can_see and absf(diff.y)<1.2:
				var flat=Vector3(diff.x,0.0,diff.z)
				if flat.length()>1.35:
					var base_dir=flat.normalized()
					var step_len=minf(0.45,5.3*dt)
					for turn in [0.0,0.55,-0.55,1.15,-1.15]:
						var try_dir=base_dir.rotated(Vector3.UP,turn)
						var next_p=g.escape_step(patrol.position,try_dir,step_len)
						if next_p.distance_squared_to(patrol.position)>0.0001:
							patrol.position=next_p
							patrol.yaw=lerp_angle(patrol.yaw,atan2(-try_dir.x,-try_dir.z),minf(1.0,dt*10.0))
							patrol.speed=5.3
							moved_ok=true
							break
			if not moved_ok:
				if not hunt_path.is_empty():
					var wp:Vector3=hunt_path[0]
					var wdiff=wp-patrol.position
					var wd=wdiff.length()
					var wstep=5.0*dt
					if wd<=maxf(0.45,wstep):
						patrol.position=wp
						hunt_path.pop_front()
					else:
						# 水平段严格做防穿墙步进与贴地，绝不强行穿墙飞出走廊悬空；跨楼层楼梯段沿真实楼梯折线走
						if absf(wdiff.y)<0.25:
							var wdir=Vector3(wdiff.x,0.0,wdiff.z).normalized()
							var step_ok=false
							for turn in [0.0,0.48,-0.48,0.95,-0.95]:
								var td=wdir.rotated(Vector3.UP,turn)
								var stepped=g.escape_step(patrol.position,td,minf(0.42,wstep))
								if stepped.distance_squared_to(patrol.position)>0.00005:
									stepped.y=g.snap_ground_y(stepped,patrol.position.y)
									patrol.position=stepped
									patrol.yaw=lerp_angle(patrol.yaw,atan2(-td.x,-td.z),minf(1.0,dt*10.0))
									step_ok=true
									break
							if not step_ok:
								# 遇到实墙阻挡时立即丢弃卡住航点重寻路，绝不穿墙悬空
								hunt_path.clear()
								patrol.speed=0.0
							else:
								patrol.speed=5.0
						else:
							patrol.position+=wdiff/wd*wstep
							var hd=Vector3(wdiff.x,0.0,wdiff.z)
							if hd.length()>0.05:
								patrol.yaw=lerp_angle(patrol.yaw,atan2(-hd.x,-hd.z),minf(1.0,dt*10.0))
							patrol.speed=5.0
				else:
					# 到达最后目击点附近左右张望搜寻
					patrol.speed=0.0
					patrol.yaw+=sin(hunt_search_t*2.4)*dt*1.2
			# 卡死自脱困保护（game-ai 规则：2 秒进展 < 0.5m 自动重寻路）
			hunt_stuck_t+=dt
			if hunt_stuck_t>=2.0:
				if patrol.position.distance_to(hunt_stuck_pos)<0.5 and patrol.speed>0.5:
					hunt_last_known=g.body.position
					hunt_path=d.group.build_commute_path(patrol.position,hunt_last_known,23)
				hunt_stuck_pos=patrol.position
				hunt_stuck_t=0.0
			var final_diff=g.body.position-patrol.position
			if final_diff.length()<3.4 and absf(final_diff.y)<1.0 and d.minute>=cooldown and NpcAI.has_line_of_sight(space,patrol.position,patrol.yaw,g.body.position,4.2,-0.5,4.2):
				target=Vector3(final_diff.x,0.0,final_diff.z)
				d.life.interrupt(d)
				d.life.mood=maxf(0.,d.life.mood-15.)
				anger=mini(100,anger+22)
				cooldown=d.minute+12
				say("抓到你逃课迟到了！怒气 +22%",3.4)
				start("踢",.88)
				return
	else:
		if hunting:
			hunting=false
			truant_sec=0.0
			truant_anger_t=0.0
			hunt_path.clear()
			hunt_stuck_t=0.0
			hunt_search_t=0.0
			say("算你回班快，专心上课！",2.6)
		else:
			truant_sec=0.0
	if patrol.at_desk or d.minute<cooldown:return
	var v=(g.furniture.target if g.furniture.sitting() else g.body.position)-patrol.position
	if absf(v.y)>.65 or v.length()>4. or v.length()<.15:return
	if Vector3.FORWARD.rotated(Vector3.UP,patrol.yaw).dot(v.normalized())<.25:return
	var reason=violation(g)
	if reason=="":return
	var eye=patrol.position+Vector3.UP*1.48
	var ray=PhysicsRayQueryParameters3D.create(eye,eye+v,1|4)
	if not g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():return
	target=Vector3(v.x,0,v.z)
	d.life.interrupt(d)
	d.life.mood=maxf(0.,d.life.mood-15.)
	anger=mini(100,anger+20)
	cooldown=d.minute+15
	say(reason+"！怒气 +20%")
	start("踢",.88)

func catch_fight(g):
	var d=g.school
	var patrol=d.staff[23]
	var v=g.body.position-patrol.position
	if v.length()>3.2:
		var dir=Vector3(v.x,0,v.z).normalized()
		if dir.length()<0.1:dir=Vector3.FORWARD
		patrol.position=g.find_safe_actor_pos(g.body.position,-dir,1.45)
		v=g.body.position-patrol.position
	target=Vector3(v.x,0,v.z)
	patrol.yaw=atan2(-target.x,-target.z)
	d.life.interrupt(d)
	d.life.mood=maxf(0.,d.life.mood-15.)
	anger=mini(100,anger+25)
	cooldown=d.minute+10
	say("敢在学校打架？石主任来踹你！怒气 +25%",3.6)
	start("踢",.92)

func punish(g):
	var d=g.school
	penalties+=1
	anger=0
	g.furniture.stand(g)
	if penalties>=2:
		sent_home=true
		g.lights_out()
		return
	until=d.minute+30.
	g.body.position=Vector3(35.65,.08,32.05)
	g.body.velocity=Vector3.ZERO
	g.yaw=-.30
	g.avatar.rotation.y=0.
	g.camera_pos()
	say("处理你！去办公室门口罚站",4.)

func display(a):
	for prop in props.values():prop.visible=false
	if action=="":return
	var t=clampf(1.-remaining/duration,0.,1.)
	var lift=sin(PI*t)
	if action=="踢":
		a.rotation.y=lerp_angle(a.rotation.y,atan2(-target.x,-target.z),minf(1.,lift*3))
		a.position+=target.normalized()*maxf(0.,target.length()-.94)*lift
		a.position.y+=.43*lift
		a.torso.rotation.x=.24*lift
		a.limbs[0][0].rotation.x=1.55*lift
		a.limbs[0][1].rotation.x=-.85*absf(sin(TAU*t))
		a.limbs[1][1].rotation.x=-1.25*lift
		for arm in a.limbs:arm[2].rotation.z=arm[4]*lift
		return
	if not props.has(action):
		var prop=Node3D.new()
		a.add_child(prop)
		props[action]=prop
		if action=="酒":
			a.part(prop,Vector3.ZERO,Vector3(.091,.19,.091),"784728")
			a.part(prop,Vector3.ZERO,Vector3(.094,.09,.094),"ffe6af")
			a.part(prop,Vector3(0,.12,0),Vector3(.045,.075,.045),"653321")
		elif action=="烟":
			a.part(prop,Vector3.ZERO,Vector3(.019,.019,.17),"fff1db")
			a.part(prop,Vector3(0,0,-.09),Vector3(.021,.021,.022),"ff7035")
	var item=props[action]
	item.visible=true
	a.limbs[0][2].rotation.x=.95*lift
	a.limbs[0][3].rotation.x=1.47*lift
	item.position=Vector3(-.3+.23*lift,.85+.51*lift,-.4-.07*lift)
	if action=="酒":item.rotation.x=1.65*lift

func cleanup():
	for prop in props.values():
		if is_instance_valid(prop):prop.queue_free()
	props.clear()
