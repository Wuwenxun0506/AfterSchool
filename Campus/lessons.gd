extends RefCounted

const Player=preload("res://player.gd")
const STARTS=[480,530,590,640,820,870,920,970,1020,1120,1170,1220,1270]
const COURSES={
	8:["英语","数学","生物","语文","物理","化学","数学","英语","生物","物理","数学","自习","自习"],
	9:["数学","语文","物理","英语","生物","数学","化学","物理","英语","数学","生物","自习","自习"]
}
const NOTES={"数学":"函数与导数    f(x) = x² + 2x","语文":"古诗文阅读    归纳主旨","物理":"牛顿第二定律    F = ma","生物":"遗传与变异    DNA"}
var posted=0
var instructor=-1
var at=Vector3.ZERO
var facing=0.
var lecturing=false
var signs=[]

func subject(grade,start):
	var n=STARTS.find(start)
	return COURSES[grade][n] if n>=0 else ""

func teacher(grade,course):
	if grade==9:
		for id in Player.SUBJECTS:
			if Player.SUBJECTS[id]==course:return id
	return -1

func caption(grade,start):
	var course=subject(grade,start)
	var id=teacher(grade,course)
	if course=="" or course=="自习":return course
	return course+"  ·  "+(Player.NAMES[id] if id>=0 else "自主学习")

func door(p):
	if absf(p.y-3.66)>.85 or absf(p.z-31.)>2.1:return 0
	if -6.0<p.x and p.x< -1.26:return 8
	if 11.<p.x and p.x<16.05:return 9
	return 0

func day_time(t):
	return "%02d:%02d"%[floori(t/60.),t%60]

func install(g):
	for grade in [8,9]:
		var sign=Node3D.new()
		g.add_child(sign)
		signs.append(sign)
		sign.position=Vector3(-1.68 if grade==8 else 15.62,5.27,31.123)
		g.avatar.part(sign,Vector3.ZERO,Vector3(.67,.94,.055),"284355")
		g.avatar.part(sign,Vector3(0,-.061,.03),Vector3(.61,.761,.012),"fff8df")
		for i in STARTS.size():
			g.avatar.part(sign,Vector3(0,.277-i*.054,.041),Vector3(.54,.005,.005),"84a4a2")
		for i in STARTS.size():
			var cell=Label3D.new()
			sign.add_child(cell)
			cell.font=g.font
			cell.text="%02d    %s    %s"%[i+1,day_time(STARTS[i]),COURSES[grade][i]]
			cell.font_size=32
			cell.pixel_size=.00129
			cell.position=Vector3(0,.252-i*.054,.046)
			cell.modulate=Color("123042")
			cell.outline_size=0
		for x in [-.11,.11]:g.avatar.part(sign,Vector3(x,-.06,.041),Vector3(.005,.7,.005),"84a4a2")
		var label=Label3D.new()
		sign.add_child(label)
		label.font=g.font
		label.text=("八班" if grade==8 else "九班")+"课表"
		label.font_size=48
		label.pixel_size=.0025
		label.position=Vector3(0,.382,.04)
		label.outline_size=0

func update(minute):
	instructor=-1
	lecturing=false
	for start in STARTS:
		var t=minute-start
		if t< -5. or t>=45.:continue
		instructor=teacher(9,subject(9,start))
		if instructor<0:return
		lecturing=t>=0 and t<40
		if lecturing:
			at=Vector3(11.26,3.66,26.+.54*sin(t*.52))
			facing=-PI*.5+.19*sin(t*.52)
			return
		var path=[Vector3(18,3.66,32),Vector3(12.88,3.66,32),Vector3(12.88,3.66,28.4),Vector3(11.26,3.66,28.4),Vector3(11.26,3.66,26)]
		if t>=40:path.reverse()
		var progress=(t+5 if t<0 else t-40)*2.548
		for j in 4:
			var v=path[j+1]-path[j]
			if progress<=v.length() or j==3:
				at=path[j]+v.normalized()*minf(progress,v.length())
				facing=atan2(-v.x,-v.z)
				return
			progress-=v.length()
		return

func display(actor,dt):
	actor.visible=actor.index==instructor
	if not actor.visible:return
	actor.position=at
	actor.rotation.y=facing
	actor.animate(dt,.22 if lecturing else 2.3,false)
	if lecturing:
		var wave=sin(actor.clock*2.4)
		actor.limbs[0][2].rotation.x=1.05+.42*wave
		actor.limbs[0][2].rotation.z=-.44
		actor.limbs[0][3].rotation.x=.68+.27*cos(actor.clock*3.)
		actor.limbs[1][2].rotation.x=.31
		actor.limbs[1][3].rotation.x=1.14
		actor.torso.rotation.y=.22*wave
