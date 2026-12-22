extends RefCounted

var seats=[]
var class_seats={}
var reserved=[]
var dorms=[]
var choices=[]
var index=0
var active=false
var target=Vector3.ZERO
var kind=""
var side=1
var angle=0.
var look=0.
var waist:Node3D
var pillow:Node3D
var last=Vector3.INF

func load_layout(data):
	for room in data[5]:
		if room[5]=="八人间":dorms.append(room)
	for groups in data[8].values():
		for group in groups:
			for p in group:
				if p[0]< -58 and p[2]>62 and p[2]<114:
					var level=roundi(p[1]/3.6)
					if not class_seats.has(level):class_seats[level]=[]
					var along=p.size()==4
					var seat=Vector3(p[0],p[1],p[2])+(Vector3.BACK if along else Vector3.RIGHT)*.493
					class_seats[level].append([seat,"坐下",2 if along else 1])
				if abs(p[1]-3.66)<.02 and -6<p[0] and p[0]<26.96 and 21<p[2] and p[2]<31:
					seats.append(Vector3(p[0]+.493,p[1],p[2]))

func nearby(p):
	if active or last.distance_squared_to(p)<.0025:return
	last=p
	index=0
	choices.clear()
	if 3.5<p.y and p.y<4.1 and p.z>21.15 and p.z<30.82 and p.x> -5.85 and p.x<26.81:
		for at in seats:
			if at in reserved:continue
			if (p.x<10.5)==(at.x<10.5) and at.distance_to(p)<2.15:
				choices.append([at,"坐下",1])
		choices.sort_custom(func(a,b):return p.distance_squared_to(a[0])<p.distance_squared_to(b[0]))
	elif p.x< -58 and p.z>62 and p.z<114:
		for option in class_seats.get(roundi(p.y/3.6),[]):
			var seat=option[0]
			if seat.distance_to(p)>2.15:continue
			if option[2]==2:
				if p.z<62.6 or p.z>92.4 or (p.x>-113.65 and p.x<-110.35) or (seat.x<-112)!=(p.x<-112):continue
			elif p.z<103.6 or (p.x<-104)!=(seat.x<-104) or (p.x<-83)!=(seat.x<-83) or p.x>-68:continue
			choices.append(option)
		choices.sort_custom(func(a,b):return p.distance_squared_to(a[0])<p.distance_squared_to(b[0]))
	elif p.z< -70 and p.x> -58:
		for r in dorms:
			if p.x<r[0] or p.x>r[2] or p.z<r[1]+.14 or p.z>r[3]-.14 or abs(p.y-(.06+r[4]*3.6))>.33:continue
			var x=(r[0]+r[2])*.5
			var z=(r[1]+r[3])*.5
			var near_side=1 if p.x>x else -1
			for s in [near_side,-near_side]:
				var at=Vector3(x+s*1.38,.06+r[4]*3.6,z+(1.16 if p.z>z else -1.16))
				if at.distance_to(p)>2.38:continue
				for height in [.494,1.649]:
					var bed=at+Vector3.UP*height
					if not reserved.any(func(other):return other.distance_to(bed)<.08):
						choices.append([bed,"下铺" if height<1 else "上铺",s])
			break

func cycle():
	if not active and choices.size()>1:index=(index+1)%choices.size()

func sitting():
	return active and kind=="坐下"

func use(g):
	if active:
		stand(g)
		return
	if choices.is_empty() or not g.body.is_on_floor():return
	var option=choices[index]
	target=option[0]
	kind=option[1]
	side=option[2]
	active=true
	angle=0.
	look=0.
	g.body.velocity=Vector3.ZERO
	g.clear_sprint()
	if g.school:
		g.school.reading=false
		g.school.pose(g.avatar)
	if not sitting():
		pillow=Node3D.new()
		g.add_child(pillow)
		pillow.position=target
		g.avatar.part(pillow,Vector3(0,.062,0),Vector3(.855,.124,1.88),"b9d5d6")
		g.avatar.part(pillow,Vector3(0,.157,.592),Vector3(.73,.108,.47),"fff6df",true)
	pose(g,0.)

func stand(g):
	if not active:return
	active=false
	if g.school:g.school.life.napping=false
	if waist:
		waist.queue_free()
		waist=null
	if pillow:
		pillow.queue_free()
		pillow=null
	g.avatar.torso.position=Vector3.ZERO
	g.avatar.transform=Transform3D(Basis(Vector3.UP,g.yaw),Vector3.ZERO)
	g.avatar.animate(0.,0.,false)
	last=Vector3.INF
	g.camera_pos()

func pose(g,dt):
	var a=g.avatar
	a.torso.position=Vector3.ZERO
	a.animate(dt,0.,false)
	var focus
	var eye
	if sitting():
		a.seated_dress(true)
		a.global_transform=Transform3D(Basis(Vector3.UP,0. if side==2 else PI*.5),target+(Vector3(0,-.233,.036) if side==2 else Vector3(.036,-.233,0)))
		for arm in a.limbs:
			arm[0].rotation.x=1.20
			arm[1].rotation.x=-1.20
			arm[2].rotation.x=.59
			arm[2].rotation.z=-arm[4]*.12
			arm[3].rotation.x=1.03
		if waist:waist.visible=g.school and g.school.life.napping
		if g.school and g.school.life.napping:
			if not waist:waist=a.dot(a,0,.908,.066,.432,.381,.328,g.Player.COAT[a.index])
			a.torso.rotation.x=-1.27
			a.torso.position=Vector3(0,1.064,.142)-a.torso.basis*Vector3(0,.77,0)
			for arm in a.limbs:
				arm[2].rotation.x=2.17
				arm[2].rotation.z=-arm[4]*.21
				arm[3].rotation.x=.68
		elif g.school and g.school.life.buddy>=0:
			a.torso.rotation.y=.49 if g.school.group.places[g.school.life.buddy].z>target.z else -.49
		elif g.school and g.school.studying and g.school.self_study():g.school.write(a)
		focus=target+(Vector3(0,.96,-.16) if side==2 else Vector3(-.16,.96,0))
		eye=target+Vector3(.0,1.27,0.)
	else:
		a.global_transform=Transform3D(Basis(Vector3.RIGHT,PI*.5-.112).scaled(Vector3.ONE*.93),target+Vector3(0,.177,-.89))
		for arm in a.limbs:
			arm[2].rotation.x=.06
			arm[2].rotation.z=arm[4]*.075
			arm[3].rotation.x=.13
		focus=target+Vector3.UP*.27
		eye=target+Vector3(0,.52,.55)
	a.visible=not g.first
	if g.first:
		if g.school and g.school.life.napping:
			g.camera.position=target+Vector3(-.43,1.16,0)
			g.camera.rotation=Vector3(-1.1,PI*.5+angle,0)
			return
		g.camera.position=eye
		g.camera.rotation=Vector3(look if sitting() else 1.32+look,(0. if side==2 else PI*.5)+angle if sitting() else angle,0)
		return
	var offset=Vector3(.52,.566,2.06 if target.z<28 else -2.06) if sitting() else Vector3(-side*1.98,.48 if kind=="下铺" else 1.03,0)
	offset=offset.rotated(Vector3.UP,angle-(PI*.5 if sitting() and side==2 else 0.))+Vector3.UP*look
	g.camera.position=focus+offset
	g.camera.look_at(focus)
