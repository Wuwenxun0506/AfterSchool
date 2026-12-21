extends RefCounted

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
		patrol.position=Vector3(28.4,.06,36.)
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
			if not hunting:
				hunting=true
				patrol.at_desk=false
				patrol.task="全校搜寻逃课学生"
				say("迟到逃课了！全校给我找出来！",3.5)
			truant_anger_t+=dt
			if truant_anger_t>=6.0:
				truant_anger_t=0.0
				anger=mini(100,anger+6)
				say("还不回班上课？怒气 +6%",2.6)
			# 石主任主动朝玩家所在位置一路追寻过来
			var goal=g.body.position
			var diff=goal-patrol.position
			if absf(diff.y)>1.5:
				# 跨楼层时引导走揽月楼楼梯口
				var stair_pt=Vector3(28.36,.06,32.0) if patrol.position.y<2.0 else Vector3(31.16,3.66,32.0)
				if patrol.position.distance_to(stair_pt)<1.5:
					patrol.position.y=move_toward(patrol.position.y,goal.y,dt*3.2)
				else:
					var sd=(stair_pt-patrol.position)
					sd.y=0.0
					if sd.length()>0.05:
						patrol.position+=sd.normalized()*5.2*dt
						patrol.yaw=atan2(-sd.x,-sd.z)
			else:
				var flat=Vector3(diff.x,0.0,diff.z)
				if flat.length()>1.35:
					patrol.position+=flat.normalized()*5.4*dt
					patrol.yaw=atan2(-flat.x,-flat.z)
					patrol.speed=5.4
			if diff.length()<3.8 and absf(diff.y)<1.0 and d.minute>=cooldown:
				target=Vector3(diff.x,0.0,diff.z)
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
		patrol.position=g.body.position-dir*1.45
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
