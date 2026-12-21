extends RefCounted

const SPEEDS=[.12,.25,.35,.5,1.,2.,4.]
const LABELS=["0.12×","0.25×","0.35×","0.5×","1×","2×","4×"]
const BREAKS=["早餐","午餐","晚餐"]
const Director=preload("res://director.gd")
var director=Director.new()
var grants=[]
var day=1
var minute=360.
var speed=1
var grade=8
var picking=true
var timetable=false
var sleeping=false
var staff={23:preload("res://patrol.gd").new(23),22:preload("res://patrol.gd").new(22)}
var signed_by=[]
var leave_pass=false

func office(p):
	return p.x>32.69 and p.x<38.15 and p.z>21.2 and p.z<30.8 and p.y>=-.1 and p.y<3.4

func signer(p):
	if leave_pass or life.away or not office(p):return -1
	var best=2.18
	var candidate=-1
	for id in staff:
		if not staff[id].at_desk:continue
		var dist=p.distance_to(staff[id].chair)
		if not signed_by.has(id) and dist<best:
			candidate=id
			best=dist
	return candidate

func apply_for_leave(p):
	var id=signer(p)
	if id<0:return -1
	if grants.size()>=3 and id==23:
		director.say("你那球事咋真多",4.)
		return -2
	signed_by.append(id)
	leave_pass=signed_by.size()==staff.size()
	if leave_pass:grants.append(day)
	return id

func clear_pass():
	signed_by.clear()
	leave_pass=false

var read_time=0.
var reading=false
var studying=false
var evening_read=0.
var lessons_today=preload("res://lessons.gd").new()
var life=preload("res://campus_life.gd").new()
var food=preload("res://dining.gd").new()
var group=preload("res://school_class.gd").new()

func recitation():
	return title() in ["早读","晚读"]

func exercise():
	return title()=="大课间跑操"

func self_study(room=0):
	var number=grade if room==0 else room
	return lesson() and lessons_today.teacher(number,lessons_today.subject(number,periods[slot][0]))<0

func display_title():
	var course=lessons_today.subject(grade,periods[slot][0])
	if course=="":return title()
	var id=lessons_today.teacher(grade,course)
	return course+"  ·  "+lessons_today.Player.NAMES[id] if id>=0 else course

func lesson():
	return title().ends_with("节") or title().contains("自习")

var spawn:Vector3
var classroom:Array
var female=false
var periods=[]
var slot=0
var book:Node3D
var restore={}

func _init(girl):
	female=girl
	spawn=Vector3(112,.105,-76.25) if girl else Vector3(28,.105,-75.)
	periods=[[360,"起床洗漱"],[390,"早读"],[430,"早餐"],[450,"早自习"]]
	lessons(480,570,"上午")
	periods.append([570,"大课间跑操"])
	lessons(590,720,"上午",3)
	periods.append_array([[720,"午餐"],[740,"午间自由活动"],[780,"午休"]])
	lessons(820,1080,"下午")
	periods.append_array([[1080,"晚餐"],[1100,"晚读"]])
	lessons(1120,1320,"晚自习")
	periods.append_array([[1320,"下晚自习 · 回寝"],[1350,"熄灯后"],[1440,"深夜"],[1800,"起床"]])

func lessons(start,stop,title,n=1):
	while start+40<=stop:
		periods.append([start,title+"第%d节"%n])
		start+=40
		n+=1
		if start==stop:break
		if start+10<stop:
			periods.append([start,"课间休息"])
			start+=10
	if start<stop:periods.append([start,"自习"])

func clock(t):
	return "%02d:%02d"%[floori(t/60.)%24,int(t)%60]

func class_name_text():
	return "高三八班" if grade==8 else "高三九班"

func choose(rooms):
	for r in rooms:
		if r[5]==class_name_text():
			classroom=r
			picking=false
			return true
	return false

func in_class(p):
	return not classroom.is_empty() and p.y>=3.5 and p.y<7.1 and p.x>classroom[0]+.12 and p.x<classroom[2]-.12 and p.z>classroom[1]+.2 and p.z<classroom[3]-.2

func in_bedroom(p):
	return p.y>=-.1 and p.y<3.4 and absf(p.x-spawn.x)<2.02 and absf(p.z-spawn.z)<3.0

func outbound(a,b):
	return a.x>=37.6 and b.x<37.6 and b.z>=63.7 and b.z<=69.45

func title():
	return periods[slot][1]

func tick(dt,standing):
	var old=minute
	minute=minf(1800.,minute+dt*SPEEDS[speed])
	if standing:read_time+=maxf(0.,minf(minute,430.)-maxf(old,390.))
	if standing:evening_read+=maxf(0.,minf(minute,1120.)-maxf(old,1100.))
	reading=standing and ((minute>=390 and minute<430) or (minute>=1100 and minute<1120))
	lessons_today.update(minute)
	staff[22].sample(minute)
	director.update(self,minute-old)
	var prev=slot
	while slot+1<periods.size() and minute>=periods[slot+1][0]:slot+=1
	group.clock_update(self)
	if prev!=slot and title().ends_with("节"):director.say("快点，会不会")
	return prev!=slot

func next_day():
	day+=1
	food.next_day()
	life.next_day(minute)
	director.cleanup()
	director=Director.new()
	grants=grants.filter(func(n):return day-n<7)
	for teacher in staff.values():teacher.sample(360.)
	minute=360.
	slot=0
	sleeping=false
	clear_pass()
	read_time=0.
	evening_read=0.
	studying=false
	reading=false

func hint(p):
	if life.returning:return "通过二门返校，进校无需假条"
	if life.calming:return "心情太低睡不着，正在静心，按 L 停止"
	if life.choosing:return "按数字选舍友，按 J 取消"
	if life.playing:return "熬夜玩游戏会更困，按 P 收起"
	if life.dozing:return "太困了，趴在桌上睡着了……"
	if minute>=1350:
		if in_bedroom(p) and life.illuminated:return "手电照过来了，保持安静"
		if in_bedroom(p):return "L 睡觉    P 偷偷玩    J 找舍友聊天" if group.mates.size()>0 else "L 睡觉    P 偷偷玩"
		return "午夜前禁止离寝，当心巡夜老师" if minute<1440 else "可以去洗手间了，记得早点睡"
	if life.away:return "请从南大门出校，回家休息三小时"
	if life.napping:return "趴桌休息中，按 Z 抬头"
	if life.buddy>=0:return "正在小声说话"
	if life.visit>0:return "班主任燕燕来找你谈心"
	if director.until>minute:return "处理你！办公室门口罚站至 "+clock(ceili(director.until))
	if minute<390:return "06:30 前到揽月楼二楼，进本班站定" if not in_class(p) else "已到本班，06:30 站立早读"
	if exercise():return "正在跟随本班跑操，09:50 回班" if group.joined else "按 E 自动加入本班队伍，绕两栋教学楼一圈"
	if recitation():
		if not in_class(p):return "请进揽月楼二楼的"+class_name_text()+"站立"+title()
		if reading and title()=="晚读":return "手持课本晚读中   ·   已读 %d / 20 分钟"%int(evening_read)
		if not reading:return "请站定，自动开始朗读"
		return "站立朗读中   ·   已读 %d / 40 分钟"%int(read_time)
	if title() in BREAKS:
		if food.eaten==title():return "正在吃"+food.dish+"   ·   按 E 起身" if food.dining else "已吃过"+title()+"   ·   "+food.dish
		return "到东、西餐厅窗口按 E 选餐   ·   剩 %d 分钟"%ceili(periods[slot+1][0]-minute)
	if minute>=1320:return "按 L 熄灯休息" if in_bedroom(p) else "请在 22:30 前回到自己的寝室"
	if title()=="午休":return "13:40 开始下午第一节"
	if title() in ["午间自由活动","课间休息","晚读"]:return "接下来   ·   "+periods[slot+1][1]
	if studying:return "正在自主学习   ·   伏案学习" if self_study() else "正在听讲   ·   面向黑板"
	return "靠近空凳按 Ctrl+E 坐下学习（单按 E 与同学聊天）" if in_class(p) else "请回揽月楼二楼的"+class_name_text()

func pose(actor):
	if reading and not book:book=make_book(actor)
	if book:book.visible=reading
	if reading:hold_book(actor)

func write(actor):
	actor.torso.rotation.x=-.10
	actor.limbs[0][2].rotation.x=.81+.055*sin(actor.phase*2.5)
	actor.limbs[0][3].rotation.x=.94

func make_book(actor):
	var prop=Node3D.new()
	actor.torso.add_child(prop)
	prop.position=Vector3(0,1.06,-.37)
	prop.rotation.x=.75
	for side in [-1,1]:
		var page=Node3D.new()
		prop.add_child(page)
		page.rotation.y=side*.21
		actor.part(page,Vector3(side*.102,0,0),Vector3(.204,.252,.017),"236b72")
		actor.part(page,Vector3(side*.1,0,.014),Vector3(.195,.238,.014),"fff2d5")
		for i in 6:actor.part(page,Vector3(side*.1,.081-i*.029,.023),Vector3(.141,.006,.003),"788f9a")
	return prop

func hold_book(actor):
	for arm in actor.limbs:
		arm[2].rotation.x=.72
		arm[2].rotation.z=-arm[4]*.14
		arm[3].rotation.x=1.25
