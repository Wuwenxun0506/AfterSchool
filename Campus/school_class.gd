extends RefCounted

# Stable actor IDs, independent of display names and the roam roster.
const NINE=[5,21,9,4,1,6,20,14,11,10,2,29]
var places={}
var beds={}
var mates=[]
var books={}
var lanes={}
var joined=false
var screens=[]
var last_minute=-1
var nav_pos={}
var nav_path={}
var nav_goal={}
var profiles={}
var profile_day=-1
var dorm_centres={}
var rng=RandomNumberGenerator.new()

func prepare_day(day):
	if profile_day==day:return
	profile_day=day
	profiles.clear()
	for id in places:
		# Pick once a day. A fresh random offset every frame makes people jitter.
		profiles[id]=[rng.randf_range(3.0,10.0),rng.randf_range(5.15,6.45),rng.randf_range(-1.48,1.48),rng.randf_range(0,TAU),rng.randf_range(384.5,388.5),rng.randf_range(-.37,.37)]


const LANYUE_STAIRS=[
	Vector3(28.36,.06,32.0),
	Vector3(28.36,.06,29.32),
	Vector3(28.36,1.86,23.05),
	Vector3(28.36,1.86,22.07),
	Vector3(31.16,1.86,22.07),
	Vector3(31.16,1.86,23.05),
	Vector3(31.16,3.66,29.32),
	Vector3(31.16,3.66,32.0),
]

func _ground_road_waypoints(from_p:Vector3,to_p:Vector3,lane_off:float)->Array:
	var pts:Array=[]
	var cur:=Vector3(from_p.x,.012,from_p.z)
	var dst:=Vector3(to_p.x,.012,to_p.z)
	# 1. 从宿舍小院出来时，先走正规院门与主干道，绝不穿宿舍墙
	if cur.z<-68.0:
		if cur.x>78.0:
			pts.append(Vector3(82.0,.012,cur.z))
			pts.append(Vector3(82.0,.012,-66.0))
			cur=Vector3(60.0+lane_off,.012,-66.0)
			pts.append(cur)
		elif cur.x>-2.0:
			pts.append(Vector3(cur.x,.012,-95.5))
			pts.append(Vector3(60.0+lane_off,.012,-95.5))
			cur=Vector3(60.0+lane_off,.012,-66.0)
			pts.append(cur)
		else:
			pts.append(Vector3(-55.5+lane_off,.012,cur.z))
			cur=Vector3(-55.5+lane_off,.012,-66.0)
			pts.append(cur)
	# 2. 若目标是东餐厅内部，绕外围主干道从南北正门进（不穿西侧玻璃墙）
	if dst.x>68.0 and dst.z<-15.0 and dst.z>-64.0:
		var lane_x:=60.0+lane_off
		if cur.x<45.0:
			var cross_z:=41.0 if cur.z>26.0 else (13.0 if cur.z>0.0 else (-14.0 if cur.z>-40.0 else -66.0))
			pts.append(Vector3(cur.x,.012,cross_z))
			pts.append(Vector3(lane_x,.012,cross_z))
		else:
			pts.append(Vector3(lane_x,.012,cur.z))
		pts.append(Vector3(lane_x,.012,-14.0))
		pts.append(Vector3(92.0,.012,-14.0))
		pts.append(Vector3(92.0,.012,-21.0))
		pts.append(Vector3(92.0,to_p.y,-24.0))
		pts.append(to_p)
		return pts
	# 3. 若目标是西餐厅内部，从南正门进入
	if dst.x<-65.0 and dst.x>-104.0 and dst.z<-18.0 and dst.z>-60.0:
		var w_x:=-63.0+lane_off
		var cz:=41.0 if cur.z>26.0 else (13.0 if cur.z>0.0 else (-14.0 if cur.z>-40.0 else -66.0))
		if cur.x>-55.0:
			pts.append(Vector3(cur.x,.012,cz))
			pts.append(Vector3(w_x,.012,cz))
		pts.append(Vector3(w_x,.012,-14.0))
		pts.append(Vector3(-83.0,.012,-14.0))
		pts.append(Vector3(-83.0,.012,-21.0))
		pts.append(to_p)
		return pts
	# 4. 若目标是宿舍区，按小院大门进入
	if dst.z<-68.0:
		var sx:=60.0+lane_off if dst.x>=-2.0 else -55.5+lane_off
		var cz2:=41.0 if cur.z>26.0 else (13.0 if cur.z>0.0 else (-14.0 if cur.z>-40.0 else -66.0))
		pts.append(Vector3(cur.x,.012,cz2))
		pts.append(Vector3(sx,.012,cz2))
		pts.append(Vector3(sx,.012,-66.0))
		if dst.x>78.0:
			pts.append(Vector3(82.0,.012,-66.0))
			pts.append(Vector3(82.0,.012,-81.0))
		elif dst.x>=-2.0:
			pts.append(Vector3(sx,.012,-95.5))
			pts.append(Vector3(28.0,.012,-95.5))
		else:
			pts.append(Vector3(sx,.012,-96.0))
		pts.append(Vector3(dst.x,.06,dst.z))
		return pts
	# 5. 若目标是操场（x < -108），经东西主干道与操场东小门进入
	if dst.x<-108.0:
		var cz3:=41.0 if cur.z>26.0 else (13.0 if cur.z>0.0 else -14.0)
		pts.append(Vector3(cur.x,.012,cz3))
		pts.append(Vector3(-105.0,.012,cz3))
		pts.append(Vector3(-105.0,.012,-19.0))
		pts.append(Vector3(-125.0,.012,-19.0))
		pts.append(dst)
		return pts
	# 6. 若目标是求真楼/南门广场（z > 46），走求真楼中轴大厅通道或外侧干道，绝不穿求真楼实墙
	if dst.z>46.0 and cur.z<=46.0:
		pts.append(Vector3(cur.x,.012,41.0))
		if dst.x>38.0:
			pts.append(Vector3(0.0,.012,41.0))
			pts.append(Vector3(0.0,.012,66.5))
			pts.append(Vector3(37.6,.012,66.5))
		elif dst.x<-30.0:
			pts.append(Vector3(-63.0,.012,41.0))
			pts.append(Vector3(-63.0,.012,minf(dst.z,82.0)))
		else:
			pts.append(Vector3(0.0,.012,41.0))
			pts.append(Vector3(0.0,.69,58.0))
			pts.append(Vector3(0.0,.012,72.0))
		pts.append(dst)
		return pts
	# 7. 跨南北街区通用正交干道兜底，防止斜穿教学楼/博闻楼/湖池
	if absf(cur.z-dst.z)>18.0:
		var mid_x:=60.0+lane_off if (cur.x+dst.x)*0.5>=0.0 else -63.0+lane_off
		var start_z:=41.0 if cur.z>26.0 else (13.0 if cur.z>0.0 else (-14.0 if cur.z>-40.0 else -66.0))
		var end_z:=41.0 if dst.z>26.0 else (13.0 if dst.z>0.0 else (-14.0 if dst.z>-40.0 else -66.0))
		pts.append(Vector3(cur.x,.012,start_z))
		pts.append(Vector3(mid_x,.012,start_z))
		pts.append(Vector3(mid_x,.012,end_z))
		pts.append(Vector3(dst.x,.012,end_z))
	pts.append(dst)
	return pts

func build_commute_path(from_p:Vector3,to_p:Vector3,id:int)->Array:
	var pts:Array=[]
	var cur:=from_p
	var lane_off:float=profiles[id][2] if profiles.has(id) else 0.
	var drift:float=profiles[id][5] if profiles.has(id) else 0.
	# 若起点在宿舍床铺上（y=0.73 或上铺 1.885），先原地落回宿舍地面走廊，杜绝离床飘浮穿墙
	if cur.z<-68.0 and cur.y>0.25 and cur.y<2.5:
		cur=Vector3(cur.x,.06,cur.z)
		pts.append(cur)
	var from_lanyue_2f:=cur.y>2.5 and cur.y<5.5 and absf(cur.x)<48.0 and cur.z>18.0 and cur.z<35.0
	var to_lanyue_2f:=to_p.y>2.5 and to_p.y<5.5 and absf(to_p.x)<48.0 and to_p.z>18.0 and to_p.z<35.0
	# 1. 如果起点在揽月楼二楼，先沿二楼走廊下真实楼梯到一楼广场
	if from_lanyue_2f:
		if to_lanyue_2f:
			var from_door_x:=12.88 if cur.x>=10.5 else -4.42
			if cur.z<31.2:
				pts.append(Vector3(from_door_x,3.66,30.2))
				pts.append(Vector3(from_door_x,3.66,32.0))
			else:
				pts.append(Vector3(cur.x,3.66,32.0))
			var to_door_x:=12.88 if to_p.x>=10.5 else -4.42
			if to_p.z<31.2:
				pts.append(Vector3(to_door_x,3.66,32.0))
				pts.append(Vector3(to_door_x,3.66,30.2))
			else:
				pts.append(Vector3(to_p.x,3.66,32.0))
			pts.append(to_p)
			return pts
		if cur.z<31.2:
			var exit_door:=12.88 if cur.x>=10.5 else -4.42
			pts.append(Vector3(exit_door,3.66,30.2))
			pts.append(Vector3(exit_door,3.66,32.0))
		else:
			pts.append(Vector3(cur.x,3.66,32.0))
		for k in range(LANYUE_STAIRS.size()-1,-1,-1):
			pts.append(LANYUE_STAIRS[k])
		cur=Vector3(28.36,.012,38.0+lane_off)
		pts.append(cur)
	elif cur.y>2.5:
		# 食堂或其他二楼先落回同位置一楼通道口，杜绝空中斜飞
		cur=Vector3(cur.x,.06,cur.z)
		pts.append(cur)
	# 2. 目标在揽月楼二楼教室：先走地面干道到东楼梯再上楼进门洞
	if to_lanyue_2f:
		if cur.z< -68.0 and dorm_centres.has(id):
			# Walk down the room aisle to the door, then follow the dorm corridor.
			var centre:Vector3=dorm_centres[id]
			var east=centre.x>78
			var hall=-81. if east else -79.75
			pts.append(Vector3(centre.x,.06,cur.z))
			pts.append(Vector3(centre.x,.06,hall))
			if east:
				pts.append(Vector3(82.+drift,.06,hall))
				pts.append(Vector3(82.+drift,.012,-66.0))
			else:
				pts.append(Vector3(28.+drift,.06,hall))
				pts.append(Vector3(28.+drift,.012,-95.5))
				pts.append(Vector3(60.+lane_off,.012,-95.5))
			pts.append(Vector3(60.+lane_off,.012,-66.))
			pts.append(Vector3(60.+lane_off+drift,.012,-14.))
			pts.append(Vector3(60.+lane_off,.012,39.8+lane_off))
			pts.append(Vector3(28.36+drift,.012,39.8+lane_off))
		else:
			pts.append_array(_ground_road_waypoints(cur,Vector3(28.36,.012,38.0),lane_off))
		for st in LANYUE_STAIRS:
			pts.append(st+Vector3(drift,0,0))
		var door_x:float=(24.58 if to_p.x>18.75 else 12.88) if to_p.x>=10.5 else (8.92 if to_p.x>2.25 else -4.42)
		pts.append(Vector3(door_x,3.66,32.1+drift))
		if to_p.z<31.2:
			pts.append(Vector3(door_x,3.66,30.2))
			var aisle=29.9 if to_p.z>28.4 else (27.22 if to_p.z>26. else (24.79 if to_p.z>23.6 else 22.24))
			var lane=door_x+.85 if door_x<0 else door_x
			pts.append(Vector3(lane,3.66,29.95))
			pts.append(Vector3(lane,3.66,aisle))
			pts.append(Vector3(to_p.x,3.66,aisle))
		pts.append(to_p)
		return pts
	# 3. 其余非揽月楼 2F 的高层目标（如 3~5 楼逃课）：石主任/同学仅走到该楼下安全地面守候，绝不空中穿楼板飞行
	var safe_goal:=to_p
	if to_p.y>2.2 and not (to_p.x>68.0 and to_p.z<-15.0 and to_p.z>-64.0 and to_p.y<5.0):
		safe_goal=Vector3(to_p.x,.012,clampf(to_p.z,-120.0,112.0))
		if absf(safe_goal.x)<48.0 and safe_goal.z>18.0 and safe_goal.z<35.0:
			safe_goal=Vector3(28.36,.012,36.5)
	pts.append_array(_ground_road_waypoints(cur,safe_goal,lane_off))
	return pts

func step_commute(a,id:int,target_p:Vector3,dt:float,speed_scale:float,minute:float=-1.)->bool:
	# 返回 true 表示正在物理步行赶路途中；返回 false 表示已走到目的地
	if not nav_pos.has(id):
		nav_pos[id]=target_p
		nav_goal[id]=target_p
		nav_path[id]=[]
		return false
	var cur:Vector3=nav_pos[id]
	var start=cur
	var prev_g:Vector3=nav_goal[id]
	nav_goal[id]=target_p
	if prev_g.distance_to(target_p)>1.6:
		if cur.distance_to(target_p)>2.2:
			nav_path[id]=build_commute_path(cur,target_p,id)
		else:
			nav_path[id]=[target_p]
	var q:Array=nav_path[id]
	if not q.is_empty():q[-1]=target_p
	if q.is_empty():
		if cur.distance_to(target_p)>0.45:
			q=[target_p]
			nav_path[id]=q
		else:
			nav_pos[id]=target_p
			return false
	var profile=profiles.get(id,[0.,5.6,0.,0.,388.,0.])
	var pace:float=profile[1]*(1.+.055*sin(a.clock*1.4+profile[3]))
	var walk_spd=clampf(pace*maxf(1.,speed_scale*2.2),4.8,13.)
	if minute>=360. and minute<390.:
		# Re-evaluate when the player changes speed mid-walk, without skipping waypoints.
		var remaining=0.
		var prev:Vector3=cur
		for pt in q:
			remaining+=prev.distance_to(pt)
			prev=pt
		var budget=maxf(.1,(profile[4]-minute)/speed_scale)
		walk_spd=maxf(walk_spd,remaining/budget)
	var rem=walk_spd*dt
	while not q.is_empty() and rem>0.0:
		var nxt:Vector3=q[0]
		var diff=nxt-cur
		var d=diff.length()
		if d<=rem:
			cur=nxt
			rem-=d
			q.pop_front()
		else:
			cur+=diff/d*rem
			rem=0.0
	nav_pos[id]=cur
	a.position=cur
	if q.is_empty():return false
	var motion=cur-start
	motion.y=0.
	if motion.length_squared()>.000001:
		a.rotation.y=lerp_angle(a.rotation.y,atan2(-motion.x,-motion.z),1.-exp(-16.*dt))
	a.grade=clampf((cur.y-start.y)/maxf(.001,motion.length()),-.55,.55)
	a.school_walk(dt,motion.length()/maxf(dt,.0001))
	return true

func setup(g):
	g.school.lessons_today.install(g)
	var counts=[0,0]
	g.school.grade=9 if g.avatar.index in NINE else 8
	for group in 2:
		var seats=g.furniture.seats.filter(func(p):return (p.x<10.5)==(group==0))
		seats.sort_custom(func(a,b):return a.x<b.x if not is_equal_approx(a.x,b.x) else a.z<b.z)
		for id in g.Player.ORDER:
			if id in g.Player.TEACHERS or id==g.avatar.index or NINE.has(id)!=(group==1):continue
			var n=counts[group]
			var row=floori(n/3.)
			var seat_idx=(1+row*2)*6+(n%3)*2+row%2
			var seat:Vector3
			# 彩蛋：若涵涵(30)与牛牛(7)都在高三八班，直接把涵涵安排在牛牛身旁的同桌位置！
			if id==30 and places.has(7):
				var niu_idx=seats.find(places[7])
				var desk_mate=niu_idx+1 if niu_idx>=0 and niu_idx%2==0 and niu_idx+1<seats.size() else (niu_idx-1 if niu_idx>0 else 0)
				seat=seats[clampi(desk_mate,0,seats.size()-1)]
			else:
				if seat_idx>=seats.size():
					var alt_row=(row*2)%maxi(1,int(seats.size()/6))
					seat_idx=clampi(alt_row*6+((n%3)*2+1)%6,0,seats.size()-1)
				seat=seats[seat_idx]
			places[id]=seat
			g.furniture.reserved.append(seat)
			lanes[id]=[group,n]
			counts[group]+=1
		var screen=Label3D.new()
		g.add_child(screen)
		screen.position=Vector3((-6. if group==0 else 10.5)+.331,5.68,26.)
		screen.rotation.y=PI/2.
		screen.font=g.font
		screen.font_size=64
		screen.pixel_size=.004
		screen.outline_size=0
		screens.append(screen)
	g.furniture.last=Vector3.INF
	lanes[g.avatar.index]=[0,counts[0]]
	lanes[-1]=[1,counts[1]]

func assign_beds(g):
	var d=g.school
	var rooms=[[],[]]
	for room in g.furniture.dorms:
		if room[4]!=0 or room[3]< -80 or room[0]<0:continue
		var center=Vector3((room[0]+room[2])*.5,.73,(room[1]+room[3])*.5)
		if absf(center.x-28.)<2 or absf(center.x-112.)<2:continue
		rooms[int(center.x>80)].append(center)
	for gender in 2:
		var origin=Vector3(28,.73,-74.825) if gender==0 else Vector3(112,.73,-76.075)
		rooms[gender].sort_custom(func(a,b):return a.distance_to(origin)<b.distance_to(origin))
		for grade in [d.grade,17-d.grade]:
			var own=grade==d.grade and bool(gender)==d.female
			var center=origin if own else rooms[gender].pop_front()
			var k=1 if own else 0
			for id in places:
				if lanes[id][0]+8!=grade or int(id in g.Player.GIRLS)!=gender:continue
				if k==8:
					center=rooms[gender].pop_front()
					k=0
				if own and center==origin:mates.append(id)
				dorm_centres[id]=center
				beds[id]=center+Vector3(1.38 if k%2 else -1.38,1.155 if k>=4 else 0.,1.16 if k%4>1 else -1.16)
				g.furniture.reserved.append(beds[id]-Vector3.UP*.176)
				k+=1

func cleanup(g):
	if g.school.life.torch:g.school.life.torch.queue_free()
	for n in books.values()+screens+g.school.lessons_today.signs:
		if is_instance_valid(n):n.queue_free()
	g.furniture.reserved.clear()
	g.furniture.last=Vector3.INF
	g.furniture.choices.clear()
	nav_pos.clear()
	nav_path.clear()
	nav_goal.clear()

func clock_update(day):
	if last_minute==int(day.minute):return
	last_minute=int(day.minute)
	for i in screens.size():
		var course=day.lessons_today.subject(8+i,day.periods[day.slot][0])
		screens[i].text=day.clock(day.minute)+"   "+course
		if i==1 and course in day.lessons_today.NOTES:screens[i].text=day.lessons_today.NOTES[course]
		screens[i].pixel_size=.0021 if screens[i].text.length()>10 else .0035

# The road rectangle has two parallel lanes. Each runner follows the same arc
# length with a stagger so the line bends around corners without pivoting.
func track(lane,minute):
	var side=lane[0]*1.6-.8
	var x=60.+side
	var front=40.+side
	var back=-14.-side
	var depth=front-back
	var length=4.*x+2.*depth
	var u=clampf((minute-572.)/17.,0.,1.)
	var s=fposmod(u*length+10.-lane[1]*1.44+x,length)
	if s<2*x:return Vector3(s-x,.07,front)
	s-=2*x
	if s<depth:return Vector3(x,.07,front-s)
	s-=depth
	if s<2*x:return Vector3(x-s,.07,back)
	return Vector3(-x,.07,back+s-2*x)

func run(a,lane,d,dt):
	var p=track(lane,d.minute)
	var v=track(lane,d.minute+.04)-track(lane,d.minute-.04)
	a.position=p
	a.rotation.y=atan2(-v.x,-v.z) if v.length()>.001 else -PI/2.
	a.school_walk(dt,8.5 if d.minute>=572 and d.minute<589 else 0.)

func follow(g,dt):
	var d=g.school
	var lane=lanes[g.avatar.index if d.grade==8 else -1]
	var p=track(lane,d.minute)
	var v=track(lane,d.minute+.21)-track(lane,d.minute-.21)
	g.body.position=p
	g.body.velocity=Vector3.ZERO
	var angle=atan2(-v.x,-v.z) if v.length()>.001 else -PI/2.
	g.yaw=angle
	g.pitch=-.29
	g.avatar.rotation.y=angle
	g.avatar.school_walk(dt,8.5 if d.minute>=572 and d.minute<589 else 0.)
	g.camera_pos()

func student(a,g,dt):
	var d=g.school
	var id=a.index
	a.rotation.x=0.
	a.rotation.z=0.
	a.torso.rotation.z=0.
	if books.has(id):books[id].visible=false
	if d.food.trays.has(id):d.food.trays[id].visible=false
	if d.food.donor==id:
		d.food.delivery(a,g,dt)
		nav_pos[id]=a.position
		return
	var sp_scale:float=d.SPEEDS[d.speed]
	prepare_day(d.day)
	if d.title() in d.BREAKS:
		var cinfo=d.food.cafeteria_target(id,d)
		if step_commute(a,id,cinfo[0],dt,sp_scale):return
		d.food.cafeteria(a,d,dt)
		nav_pos[id]=a.position
		return
	if d.exercise():
		var rp=track(lanes[id],d.minute)
		if step_commute(a,id,rp,dt,sp_scale*1.5):return
		run(a,lanes[id],d,dt)
		nav_pos[id]=a.position
		return
	var n=d.food.numbers[id]
	var t=d.minute-d.periods[d.slot][0]
	if d.title()=="起床洗漱":
		if t<profiles[id][0]:
			var bed=beds[id]-Vector3(0,0,.89)
			nav_pos[id]=bed
			nav_goal[id]=bed
			nav_path[id]=[]
			a.position=bed
			a.rotation.y=0.
			a.rotation.x=PI*.5-.112
			a.animate(dt,0.,false)
			return
		var desk=places[id]+Vector3(.036,0,0)
		if step_commute(a,id,desk,dt,sp_scale,d.minute):return
		a.position=desk
		a.rotation.y=PI*.5+.09*sin(a.clock*.7+profiles[id][3])
		a.animate(dt,0.,false)
		return
	if d.title()=="课间休息" and (n+d.day+d.slot)%3!=0:
		var west=lanes[id][0]==0
		var u=lanes[id][1]
		var base=-4.42 if west else 12.88
		var dest=base+.4+u*.94+profiles[id][5]
		var ratio=clampf(minf(t-profiles[id][0]*.12,10.-t)*(.43+profiles[id][5]*.26),0.,1.)
		var bp=Vector3(lerpf(base,dest,ratio),3.66,32.16+profiles[id][5])
		if step_commute(a,id,bp,dt,sp_scale):return
		a.position=bp
		a.rotation.y=-PI/2. if t<2 else (PI/2. if t>8 else PI+.3*sin(a.clock))
		a.school_walk(dt,(dest-base)*.52*sp_scale if ratio<1. else 0.)
		return
	if d.minute>=1350:
		var sp_bed=beds[id]-Vector3(0,0,.89)
		if step_commute(a,id,sp_bed,dt,sp_scale):return
		a.position=sp_bed
		a.rotation.y=0.
		a.rotation.x=PI*.5-.112
		a.animate(dt,0.,false)
		if d.life.buddy==id:a.torso.rotation.x=-.32
		return
	if d.title() in ["午间自由活动","晚自习准备","下晚自习 · 回寝","午休"]:
		var noon=d.title()=="午间自由活动"
		var rest=d.title()=="午休"
		var bedtime=rest or t>(22. if noon else 19.)+n%5
		if bedtime:
			var bp2=beds[id]-Vector3(0,0,.89)
			if step_commute(a,id,bp2,dt,sp_scale):return
			a.position=bp2
			a.rotation.y=0.
			a.rotation.x=PI*.5-.112
			a.animate(dt,0.,false)
			return
		var side=1 if n%2 else -1
		var u=clampf(t/19.,0.,1.)
		var z=lerpf(-64.,37.,1.-u)
		if noon:
			z=lerpf(-36.,-64.,u)
			side=1 if d.food.counters[(n*7+d.day+d.slot-1)%d.food.counters.size()][4] else -1
		var wp=Vector3(side*(60.+1.22*(n%3-1)),.06,z-.85*floori(n/3.))
		if step_commute(a,id,wp,dt,sp_scale):return
		a.position=wp
		a.rotation.y=0.
		a.school_walk(dt,(28. if noon else 101.)/19.*sp_scale if u>0. and u<1. else 0.)
		return
	var seat_p=places[id]+Vector3(.036,0,0)
	if step_commute(a,id,seat_p,dt,sp_scale):return
	a.position=seat_p
	a.rotation.y=PI*.5
	a.animate(dt,0.,false)
	if d.recitation():
		if not books.has(id):books[id]=d.make_book(a)
		books[id].visible=true
		d.hold_book(a)
	else:
		a.seated_dress(true)
		a.position.y-=.233
		for arm in a.limbs:
			arm[0].rotation.x=1.20
			arm[1].rotation.x=-1.20
			arm[2].rotation.x=.59
			arm[3].rotation.x=1.03
		if id==d.life.buddy:
			var source=g.furniture.target if g.furniture.sitting() else g.body.position
			a.torso.rotation.y=.62 if source.z>a.position.z else -.62
			a.limbs[0][2].rotation.x=.79+.18*sin(a.clock*4.)
		elif d.title()=="课间休息" or d.self_study(8+lanes[id][0]):d.write(a)
