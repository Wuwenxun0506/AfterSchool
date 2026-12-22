extends RefCounted
const Player=preload("res://player.gd")
var hunger=20.
var eaten=""
var dish=""
var trays={}
var dining=false
var chair=Vector3.ZERO
var exit_at=Vector3.ZERO
var donor=-1
var bread:Node3D
var progress=0.
var approach=Vector3.ZERO
var counters=[]
var numbers={}

func setup(g):
	counters=g.counters
	for id in g.school.group.places:numbers[id]=numbers.size()

func clear_delivery():
	if is_instance_valid(bread):bread.queue_free()
	bread=null
	donor=-1
	progress=0.

func cleanup():
	clear_delivery()
	for n in trays.values():
		if is_instance_valid(n):n.queue_free()
	trays.clear()

func next_day():
	eaten=""
	dish=""
	hunger=clampf(hunger+10.,20.,80.)
	clear_delivery()

func counter(p):
	for c in counters:
		if absf(c[1]-p.y)>.42:continue
		var x=absf(c[0]-p.x)
		var z=absf(c[2]-p.z)
		if (x<1.28 and z<1.69) if c[4] else (x<2.95 and z<1.28):return c
	return []

func order(g,c):
	var d=g.school
	if d.title() not in d.BREAKS or d.title()==eaten:return
	clear_delivery()
	eaten=d.title()
	dish=c[3]
	hunger=maxf(0.,hunger-58.)
	dining=true
	g.clear_sprint()
	g.body.velocity=Vector3.ZERO
	var floor_y=c[1]
	if c[4]:
		chair=Vector3(102.55,floor_y,-37.97)
		exit_at=Vector3(101.23,floor_y,-38.7)
	else:
		chair=Vector3(-78.87,floor_y,-40.67)
		exit_at=Vector3(-79.97,floor_y,-41.41)
	g.body.position=exit_at
	g.toast="已取餐   ·   "+dish
	g.timer=1.4

func leave(g):
	dining=false
	if trays.has(g.avatar.index):trays[g.avatar.index].hide()
	g.avatar.transform=Transform3D(Basis(Vector3.UP,g.yaw),Vector3.ZERO)
	g.avatar.animate(0.,0.,false)
	g.camera_pos()

func tick(g,minutes):
	var d=g.school
	if dining and eaten!=d.title():leave(g)
	if not dining:hunger=minf(100.,hunger+minutes*.18)

func eat(a,at,dt,kind):
	a.global_transform=Transform3D(Basis.IDENTITY,at-Vector3.UP*.237)
	a.animate(dt,0.,false)
	a.seated_dress(true)
	for arm in a.limbs:
		arm[0].rotation.x=1.2
		arm[1].rotation.x=-1.2
		arm[2].rotation.x=.65
		arm[3].rotation.x=1.1
	var bite=(1.+sin(a.clock*3.))/2.
	a.limbs[0][2].rotation.x+=.32*bite
	a.limbs[0][3].rotation.x+=.72*bite
	if not trays.has(a.index):
		var tray=Node3D.new()
		a.add_child(tray)
		trays[a.index]=tray
		a.part(tray,Vector3.ZERO,Vector3(.53,.027,.31),"72959a")
		a.dot(tray,-.093,.036,0,.26,.094,.245,"fff7df")
		a.dot(tray,.125,.047,-.054,.159,.093,.118,"6fa745")
		a.dot(tray,.13,.044,.074,.167,.089,.123,"ee9845")
	var meal=trays[a.index]
	meal.visible=true
	meal.position=Vector3(0,1.08 if at.x>0 else 1.045,-.62)
	meal.get_child(1).material_override=a.materials["ee9845" if kind in ["水果","炒菜","小炒","家常菜"] else "fff7df"]

func player(g,dt):
	eat(g.avatar,chair,dt,dish)
	g.avatar.visible=not g.first
	if g.first:
		g.camera.position=chair+Vector3(0,1.25,-.06)
		g.camera.rotation=Vector3(-.54,0,0)
	else:
		g.camera.position=chair+Vector3(-1.38,1.96,-1.52)
		g.camera.look_at(chair+Vector3(0,.89,-.25))

func cafeteria_target(id:int,d)->Array:
	var i=numbers[id]
	var c=counters[(i*7+d.day+d.slot)%counters.size()]
	var y=c[1]
	var t=d.minute-d.periods[d.slot][0]
	if t<2.+i%5:
		var qpos=Vector3(c[0],y,c[2])+(Vector3.BACK if c[4] else Vector3.RIGHT)*.85
		return [qpos,-PI/2 if c[4] else 0.,false,c[3]]
	var row=floori(i/3.)
	var seat=Vector3(0,y,0)
	if c[4]:
		seat.x=98.+((i%3)-1.5)*.98
		var z_rows=[-57.6,-52.8,-50.6,-45.5,-43.3,-38.7,-36.5,-31.4]
		seat.z=z_rows[row%z_rows.size()]+.73
	else:
		seat.x=(-92. if row<4 else -74.)+((i%3)-1)*.87
		seat.z=-27.65-(3+row%4)*3.44+.74
	return [seat,0.,true,c[3]]

func cafeteria(a,d,dt):
	var info=cafeteria_target(a.index,d)
	if not info[2]:
		a.position=info[0]
		a.rotation.y=info[1]
		a.animate(dt,0.,false)
		a.limbs[1][2].rotation.x=.78
		return
	eat(a,info[0],dt,info[3])

func find_helper(g):
	var ids=[]
	for id in numbers:
		if (id in Player.GIRLS)==g.school.female:ids.append(id)
	if ids.is_empty():return
	var from=g.body.position+Vector3.UP*.96
	var space=g.get_world_3d().direct_space_state
	for angle in [.94,-.94,1.57,-1.57,0.,PI]:
		var dir=Vector3.FORWARD.rotated(Vector3.UP,g.yaw+angle)
		var end=from+dir*2.8
		var wall=PhysicsRayQueryParameters3D.create(from,end,1|4)
		if not space.intersect_ray(wall).is_empty():continue
		var ground=space.intersect_ray(PhysicsRayQueryParameters3D.create(end,end-Vector3.UP*1.32,1))
		if ground.is_empty() or absf(ground.position.y-g.body.position.y)>.32:continue
		approach=dir
		donor=ids.pick_random()
		return

func assist(g,dt):
	var d=g.school
	if d.minute>=1350 or d.life.dozing or d.exercise() or d.sleeping or dining or (g.furniture.active and not g.furniture.sitting()):
		if donor>=0:clear_delivery()
		return
	if hunger>=85 and donor<0:find_helper(g)
	if donor<0:return
	progress+=dt
	if progress>=2.5:
		hunger=maxf(0.,hunger-38.)
		g.toast=Player.NAMES[donor]+"送来面包，饥饿度下降了"
		g.timer=4.
		clear_delivery()

func delivery(a,g,dt):
	a.position=g.body.position+approach*lerpf(2.8,1.12,minf(1.,progress/1.45))
	a.rotation.y=atan2(approach.x,approach.z)
	a.animate(dt,2. if progress<1.45 else 0.,false)
	for arm in a.limbs:
		arm[2].rotation.x=.96
		arm[3].rotation.x=.68
	if not bread:
		bread=Node3D.new()
		a.add_child(bread)
		a.dot(bread,0,0,0,.49,.218,.243,"dd8a32")
		for i in [-1,0,1]:a.dot(bread,.119*i,.074,-.037,.043,.064,.164,"ffe5a3",.41)
	bread.position=Vector3(0,1.08,-.48-.36*maxf(0.,progress-1.5))
