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

func build_commute_path(from_p:Vector3,to_p:Vector3,id:int)->Array:
	var pts:Array=[]
	var cur=from_p
	var lane_off=(float(id%5)-2.0)*0.45
	# 1. 如果起点在揽月楼二楼，先沿二楼走廊下真实楼梯到一楼广场
	if cur.y>2.5 and absf(cur.x)<48.0 and cur.z>18.0 and cur.z<35.0:
		if to_p.y>2.5 and absf(to_p.x)<48.0 and to_p.z>18.0 and to_p.z<35.0:
			pts.append(Vector3(cur.x,3.66,31.8))
			pts.append(Vector3(to_p.x,3.66,31.8))
			pts.append(to_p)
			return pts
		pts.append(Vector3(cur.x,3.66,32.0))
		for k in range(LANYUE_STAIRS.size()-1,-1,-1):
			pts.append(LANYUE_STAIRS[k])
		cur=Vector3(28.36,.06,38.0+lane_off)
		pts.append(cur)
	elif cur.y>2.5:
		# 食堂二楼先走到一楼通道口
		cur=Vector3(cur.x,.06,cur.z)
		pts.append(cur)
	# 2. 地面校园主干道衔接（教室 <-> 东/西餐厅 <-> 宿舍 <-> 操场）
	if to_p.y>2.5 and absf(to_p.x)<48.0 and to_p.z>18.0 and to_p.z<35.0:
		# 目标在揽月楼二楼教室
		if cur.x>65.0:
			pts.append(Vector3(62.0+lane_off,.06,cur.z))
			pts.append(Vector3(62.0+lane_off,.06,38.0))
		elif cur.x<-60.0:
			pts.append(Vector3(-60.0+lane_off,.06,cur.z))
			pts.append(Vector3(-60.0+lane_off,.06,38.0))
		elif cur.z<-60.0:
			var side_x=60.0+lane_off if cur.x>=0.0 else -58.0+lane_off
			pts.append(Vector3(side_x,.06,-65.0))
			pts.append(Vector3(side_x,.06,38.0))
		pts.append(Vector3(28.36,.06,38.0))
		for st in LANYUE_STAIRS:
			pts.append(st)
		var door_x=12.88 if to_p.x>=10.5 else -4.42
		pts.append(Vector3(door_x,3.66,32.0))
		pts.append(to_p)
		return pts
	if to_p.x>68.0 and to_p.z<-15.0:
		# 前往东餐厅
		pts.append(Vector3(62.0+lane_off,.06,maxf(-22.0,cur.z)))
		pts.append(Vector3(62.0+lane_off,.06,-24.0))
		pts.append(Vector3(82.0,.06,-34.0))
		pts.append(to_p)
		return pts
	if to_p.x<-65.0 and to_p.z<-12.0:
		# 前往西餐厅
		pts.append(Vector3(-58.0+lane_off,.06,maxf(-14.0,cur.z)))
		pts.append(Vector3(-62.0+lane_off,.06,-14.0))
		pts.append(Vector3(-82.0,.06,-20.0))
		pts.append(to_p)
		return pts
	if to_p.z<-68.0:
		# 回宿舍区
		var sx=60.0+lane_off if to_p.x>=0.0 else -58.0+lane_off
		pts.append(Vector3(sx,.06,minf(38.0,cur.z)))
		pts.append(Vector3(sx,.06,-66.0))
		pts.append(Vector3(to_p.x,.06,-66.0))
		pts.append(to_p)
		return pts
	pts.append(to_p)
	return pts

func step_commute(a,id:int,target_p:Vector3,dt:float,speed_scale:float)->bool:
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
	var walk_spd=clampf(4.6*maxf(1.,speed_scale*2.2),4.2,11.5)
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
	if d.title()=="课间休息" and (n+d.day+d.slot)%3!=0:
		var west=lanes[id][0]==0
		var u=lanes[id][1]
		var base=-4.42 if west else 12.88
		var dest=base+.28+u*.965
		var ratio=clampf(minf(t,10.-t)*.52,0.,1.)
		var bp=Vector3(lerpf(base,dest,ratio),3.66,31.96+.34*(u%2))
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
	if d.title() in ["起床洗漱","午间自由活动","晚自习准备","下晚自习 · 回寝","午休"]:
		var waking=d.title()=="起床洗漱"
		var noon=d.title()=="午间自由活动"
		var rest=d.title()=="午休"
		var bedtime=rest or (not waking and t>(22. if noon else 19.)+n%5)
		if bedtime or (waking and t<5+n%5):
			var bp2=beds[id]-Vector3(0,0,.89)
			if step_commute(a,id,bp2,dt,sp_scale):return
			a.position=bp2
			a.rotation.y=0.
			a.rotation.x=PI*.5-.112
			a.animate(dt,0.,false)
			return
		var side=1 if n%2 else -1
		var turn=waking
		var u=clampf((t-(4+n%5 if waking else 0.))/19.,0.,1.)
		var z=lerpf(-64.,37.,u if turn else 1.-u)
		if noon:
			z=lerpf(-36.,-64.,u)
			side=1 if d.food.counters[(n*7+d.day+d.slot-1)%d.food.counters.size()][4] else -1
		var wp=Vector3(side*(60.+1.22*(n%3-1)),.06,z-.85*floori(n/3.))
		if step_commute(a,id,wp,dt,sp_scale):return
		a.position=wp
		a.rotation.y=PI if turn else 0.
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
