extends RefCounted

const Player=preload("res://player.gd")
var mood=100.
var sleep=100.
var fatigue=0.
var exhausted=false
var reported=false
var dozing=false
var waker=Vector3.ZERO
var facing=0.
var wake_timer=0.
var next_doze=0.
var playing=false
var puzzle=0
var wins=0
var invitation=false
var night_chat=false
var choosing=false
var play_time=0.
var calming=false
var torch:SpotLight3D
var beam:MeshInstance3D
var illuminated=false
var sleep_at={}
var silent=0.
var napping=false
var nearby=-1
var buddy=-1
var talking=0.
var chat_after=0.
var visit=0.
var visit_dir=Vector3.ZERO
var away=false
var home_seconds=0.
var overnight=false
var return_at=0.
var urge_after=0.
var line=""
var answer=""
const CHATS=[
	["这道题你怎么想的？","把图画出来，一下就明白了。"],
	["下次跑操一起走吧。","好，我在楼梯口等你。"],
	["今天有点累。","慢慢来，咱俩一起加油。"],
	["这页的笔记借我看看？","给你，重点我都标好了。"]
]

func can_nap(g):
	return g.furniture.sitting() and g.school.title() in ["课间休息","午休"] and visit<=0.

func can_chat(g):
	var d=g.school
	if d.minute>=1350:return d.in_bedroom(g.body.position) and not playing and not calming and silent<=0 and d.minute>=chat_after
	return not dozing and d.self_study() and d.in_class(g.body.position) and d.minute>=chat_after and visit<=0 and d.director.action!="踢" and d.food.donor<0

func input(g,key):
	if home_seconds>0:return true
	if g.paused or g.map_on:return false
	var d=g.school
	if d.minute>=1320 and d.in_bedroom(g.body.position):
		if key==KEY_L and mood<25:
			calming=not calming
			playing=false
			choosing=false
			interrupt(d)
			chat_after=0.
			g.toast="心情太低，先静一静，心情到 25 就能睡了" if calming else "已停止静心"
			g.timer=3.
			return true
		if calming and key in [KEY_J,KEY_P]:calming=false
	if choosing:
		if key in [KEY_ESCAPE,KEY_J]:
			choosing=false
			return true
		if key>=KEY_1 and key<KEY_1+d.group.mates.size():
			nearby=d.group.mates[key-KEY_1]
			choosing=false
			if d.minute>=sleep_at[nearby]:
				silent=2.6
				g.toast="你轻轻喊了"+Player.NAMES[nearby]+"，没有回应……"
				g.timer=silent
				return true
			key=KEY_J
		else:return true
	elif key==KEY_J and d.minute>=1350 and buddy<0 and can_chat(g) and not d.group.mates.is_empty():
		choosing=true
		return true
	if d.minute>=1350 and d.in_bedroom(g.body.position) and buddy<0:
		if key==KEY_P:
			playing=not playing
			play_time=0.
			wins=0
			puzzle=randi_range(1,3)
			return true
		if playing and key in [KEY_1,KEY_2,KEY_3]:
			play_time=1.7
			if key-KEY_1+1==puzzle:
				wins+=1
				if wins%5==0:mood=minf(100.,mood+3.)
			else:wins=0
			puzzle=randi_range(1,3)
			return true
	if invitation and buddy>=0 and key in [KEY_1,KEY_2]:
		answer="我想去东餐厅，一起吧。" if key==KEY_1 else "去西餐厅吧，我想吃烩面。"
		invitation=false
		talking=1.85
		return true
	if key==KEY_Z and can_nap(g):
		napping=not napping
		return true
	if key==KEY_J and nearby>=0 and buddy<0 and can_chat(g):
		buddy=nearby
		talking=3.6
		night_chat=d.minute>=1350
		invitation=((buddy in Player.GIRLS)==d.female and randf()<.4)
		if night_chat:chat_after=0.
		if invitation:
			line="明天去哪吃饭？" if night_chat else "等会儿去哪吃饭？"
			answer="我还没想好，待会儿再说吧。"
			talking=4.8
			return true
		if night_chat:
			line="睡了吗？明早记得叫我。"
			answer="好，别熬太晚啊。"
			return true
		var pair=CHATS.pick_random()
		line=pair[0]
		answer=pair[1]
		return true
	return false

func interrupt(d):
	if buddy>=0:chat_after=d.minute+5.
	invitation=false
	night_chat=false
	buddy=-1
	talking=0.

func next_day(minute):
	sleep_at.clear()
	choosing=false
	calming=false
	silent=0.
	play_time=0.
	if torch:torch.visible=false
	var rest=clampf(1800.-minute,0.,480.)
	sleep=clampf(sleep+rest*.22,0.,100.)
	fatigue=maxf(0.,fatigue-rest*.24)
	playing=false
	dozing=false
	next_doze=0.
	exhausted=false

	night_chat=false
	invitation=false
	talking=0.
	mood=minf(100.,mood+15.)
	napping=false
	buddy=-1
	nearby=-1
	chat_after=0.
	visit=0.
	urge_after=0.
	away=false

func advance(g,delta):
	var d=g.school
	if not d.in_bedroom(g.body.position):
		choosing=false
		calming=false
	if calming:
		mood=minf(100.,mood+delta*.65)
		if mood>=25:calming=false
	if d.minute>=1350 and sleep_at.is_empty() and not d.group.mates.is_empty():
		var order=d.group.mates.duplicate()
		order.shuffle()
		for i in order.size():sleep_at[order[i]]=1350. if i==0 and order.size()>1 else 1358.+i*8.+randf()*12.
	update_energy(g,delta)
	if not can_nap(g) and not dozing:napping=false
	if napping:mood=minf(100.,mood+.28*delta)
	elif d.lesson() and not away and visit<=0:mood=maxf(0.,mood-.08*delta)
	if d.minute<390 and d.minute>=urge_after and g.body.position.distance_to(d.staff[23].position)<17.:
		d.director.say("快点，进班早读！")
		urge_after=d.minute+6

func watch(g,dt):
	var d=g.school
	var pos=g.furniture.target if g.furniture.sitting() else g.body.position
	nearby=-1
	play_time=maxf(0.,play_time-dt)
	silent=maxf(0.,silent-dt)
	if d.minute>=1350:
		shine(g)
		night_watch(g)
		if can_chat(g) and not d.group.mates.is_empty():nearby=d.group.mates[0]
	elif can_chat(g):
		var best=2.2
		for id in d.group.places:
			var seat=d.group.places[id]
			if not d.in_class(seat):continue
			var dist=pos.distance_to(seat)
			if dist<best:
				best=dist
				nearby=id
	if buddy>=0:
		var liu=d.staff[22]
		var offset=pos-liu.position
		if not night_chat and not liu.at_desk and offset.length()<4 and absf(offset.y)<.6 and Vector3.FORWARD.rotated(Vector3.UP,liu.yaw).dot(offset.normalized())>.25:
			var eye=liu.position+Vector3.UP*1.46
			var ray=PhysicsRayQueryParameters3D.create(eye,eye+offset,1|4)
			if g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				interrupt(d)
				nearby=-1
				g.toast="刘主任发现了，先专心自习吧"
				g.timer=2.4
				return
		if not can_chat(g) or (not night_chat and pos.distance_to(d.group.places[buddy])>2.5):
			interrupt(d)
		else:
			talking-=dt
			if invitation and talking<=1.7:invitation=false
			if talking<=0:
				mood=minf(100.,mood+10.)
				g.toast="和"+Player.NAMES[buddy]+"聊了几句，心情好些了"
				g.timer=2.
				interrupt(d)
				chat_after=d.minute+(2. if d.minute>=1350 else 12.)
				nearby=-1
	if visit>0:
		if d.lessons_today.instructor==27 or d.exercise():visit=minf(visit,dt)
		visit=maxf(0.,visit-dt)
		if visit<=0:
			mood=minf(100.,mood+30.)
			g.toast="燕燕陪你聊了一会儿，心情好些了"
			g.timer=2.8
		return
	if d.minute>=1350 or dozing or mood>=25 or d.director.action!="" or d.director.until>d.minute or d.food.donor>=0 or d.food.dining or d.exercise() or away or napping or d.lessons_today.instructor==27 or buddy>=0:return
	if d.title() in d.BREAKS or d.minute>=1320 or d.minute<390 or g.body.position.z< -70:return
	var space=g.get_world_3d().direct_space_state
	for angle in [.92,-.92,1.57,-1.57,0.,PI]:
		var dir=Vector3.FORWARD.rotated(Vector3.UP,g.yaw+angle)
		var eye=g.body.position+Vector3.UP*1.15
		var end=eye+dir*2.05
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,end,1|4)).is_empty():continue
		var floor_hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(end,end-Vector3.UP*1.47,1))
		if floor_hit.is_empty() or absf(floor_hit.position.y-g.body.position.y)>.32:continue
		visit_dir=dir
		visit=7.
		nearby=-1
		break

func mentor(a,g,dt):
	a.visible=true
	a.position=g.body.position+visit_dir*(1.28+maxf(0.,visit-6.)*.77)
	a.rotation.y=atan2(visit_dir.x,visit_dir.z)
	a.animate(dt,1.6 if visit>6. else 0.,false)
	a.limbs[1][2].rotation.x=.38
	a.limbs[1][3].rotation.x=1.18+.15*sin(a.clock*3)

func depart(g):
	var d=g.school
	away=false
	home_seconds=3.
	return_at=d.minute+180.
	overnight=return_at>1350.
	if overnight:return_at=360.
	d.food.clear_delivery()
	interrupt(d)
	visit=0.
	g.body.velocity=Vector3.ZERO
	g.menu(true)

func return_home(g,dt):
	var d=g.school
	home_seconds=maxf(0.,home_seconds-dt)
	if home_seconds>0:return
	if overnight:
		d.next_day()
		sleep=100.
		fatigue=0.
	else:
		sleep=minf(100.,sleep+38.)
		fatigue=maxf(0.,fatigue-45.)
	if not overnight:d.tick((return_at-d.minute)/d.SPEEDS[d.speed],false)
	d.director.ttl=0.
	mood=100.
	g.body.position=Vector3(40.1,.09,66.525)
	g.body.velocity=Vector3.ZERO
	g.yaw=0.
	g.pitch=-.08
	g.avatar.rotation.y=0.
	g.evening=d.minute>=1080
	g.set_sun()
	g.camera_pos()
	g.menu(false)
	g.toast="已从二门返校，心情已回满"
	g.timer=3.

func morning(g):
	if reported:
		reported=false
		g.school.director.punish(g)
		g.toast="昨夜离寝被点名，石主任罚站半小时"
		g.timer=5.

func night_watch(g):
	var d=g.school
	if d.in_bedroom(g.body.position):
		if illuminated and ((playing and play_time>0) or buddy>=0 or silent>1.8):
			reported=true
			playing=false
			interrupt(d)
			silent=0.
			mood=maxf(0.,mood-5.)
			d.director.say("熄灯了！别玩了，安静！",4.)
			g.toast="手电照到了你，明早去办公室"
			g.timer=4.
		return
	playing=false
	if d.minute>=1440 or reported:return
	var guard=d.staff[23]
	var offset=g.body.position-guard.position
	if offset.length()>5.5 or absf(offset.y)>.85:return
	if offset.length()>1.65 and Vector3.FORWARD.rotated(Vector3.UP,guard.yaw).dot(offset.normalized())<.28:return
	var eye=guard.position+Vector3.UP*1.35
	if not g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye,eye+offset,1|4)).is_empty():return
	reported=true
	mood=maxf(0.,mood-5.)
	d.director.say("没到零点，谁让你出来的！",5.)
	g.toast="被巡夜老师发现，明早去办公室"
	g.timer=5.

func update_energy(g,delta):
	var d=g.school
	var lying=g.furniture.active and not g.furniture.sitting()
	var standing=d.director.until>d.minute-delta
	var velocity=Vector2(g.body.velocity.x,g.body.velocity.z).length()
	if standing:
		var penalty=minf(delta,d.director.until-d.minute+delta)
		mood=maxf(0.,mood-.5*penalty)
		fatigue+=penalty
	elif napping or (lying and not playing and buddy<0 and d.minute<1350):
		sleep+=.45*delta
		fatigue-=1.6*delta
	elif playing or d.group.joined or velocity>5.:
		fatigue+=delta*(.18 if playing else .55)
	elif velocity>.1:fatigue+=delta*.12
	elif exhausted or (fatigue>=80 and not g.furniture.active):fatigue-=delta*1.2
	elif not d.lesson() and not d.recitation():fatigue-=delta*.10
	else:fatigue+=.047*delta
	if not napping:
		var loss=.073
		if d.minute>=1350:loss=.24 if playing else .19
		elif lying:loss=0.
		sleep-=delta*loss
	fatigue=clampf(fatigue,0.,100.)
	sleep=clampf(sleep,0.,100.)
	exhausted=fatigue>=98. or (exhausted and fatigue>85.)
	if exhausted or fatigue>=80:d.group.joined=false
	if dozing:
		wake_timer-=delta
		if wake_timer<=0 or not d.lesson():
			dozing=false
			napping=false
			next_doze=d.minute+65.
			d.director.say("起来！上课还敢睡觉？",4.)
			mood=maxf(0.,mood-8.)
			d.director.anger=mini(100,d.director.anger+20)
			g.furniture.stand(g)
			if d.director.anger>=100:d.director.punish(g)
		return
	if sleep<20 and d.lesson() and g.furniture.sitting() and d.in_class(g.furniture.target) and d.minute>=next_doze and visit<=0 and d.director.action=="":
		interrupt(d)
		dozing=true
		napping=true
		wake_timer=4.
		var seat=g.furniture.target
		waker=seat+Vector3(0,0,1.07 if seat.z<26 else -1.07)
		facing=0. if seat.z<26 else PI

func shine(g):
	var d=g.school
	var t=fposmod(d.minute-1350.,36.)-9.
	illuminated=false
	if t<0 or t>=6:
		if torch:torch.visible=false
		return
	if not torch:
		torch=SpotLight3D.new()
		g.add_child(torch)
		torch.light_color=Color("fff2c7")
		torch.light_energy=21.
		torch.spot_range=7.
		torch.spot_angle=17.
		torch.spot_attenuation=.62
		var lens=MeshInstance3D.new()
		lens.mesh=SphereMesh.new()
		lens.scale=Vector3.ONE*.16
		var lamp=StandardMaterial3D.new()
		lamp.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		lamp.albedo_color=Color("fffae1")
		lens.material_override=lamp
		torch.add_child(lens)
		beam=MeshInstance3D.new()
		var cone=CylinderMesh.new()
		cone.height=5.7
		cone.top_radius=.08
		cone.bottom_radius=tan(deg_to_rad(torch.spot_angle))*cone.height
		cone.cap_bottom=false
		cone.cap_top=false
		beam.mesh=cone
		var mat=StandardMaterial3D.new()
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.albedo_color=Color(1.,.89,.53,.22)
		beam.material_override=mat
		torch.add_child(beam)
		beam.rotation.x=PI*.5
		beam.position.z=-cone.height*.5
	torch.visible=true
	torch.position=Vector3(d.spawn.x+.14,2.69,-79.19 if d.female else -77.94)
	var aim=Vector3(d.spawn.x-1.7*cos(t*PI/3.),.96,d.spawn.z)
	torch.look_at(aim)
	var head=g.furniture.target+Vector3(0,.39,.48) if g.furniture.active else g.body.position+Vector3.UP*1.36
	var offset=head-torch.position
	illuminated=offset.length()<torch.spot_range and offset.normalized().dot(-torch.global_basis.z)>cos(deg_to_rad(torch.spot_angle))
