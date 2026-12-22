extends RefCounted
# Waypoints are at floor level. Distances include the two half flights.
var points=[]
var lengths=[]
var total=0.
var position:Vector3
var yaw=0.
var speed=0.
var task="办公室"
var at_desk=true
var delay=0.
var return_at=0
var sign_at:Vector3
var chair:Vector3
const ROUND=104.
const WALK=80.

func _init(id):
	delay=12. if id==23 else 18.
	chair=Vector3(36.74,.06,29.294 if id==23 else 26.784)
	sign_at=Vector3(35.28,.06,chair.z)
	position=chair
	var entry=[chair,sign_at,Vector3(34.11,.06,chair.z),Vector3(34.11,.06,32.)]
	points.append_array(entry)
	var turn=7. if id==23 else 49.
	for a in [[34.11,36,.012],[turn,36,.012],[turn,39,.012],[28.36,39,.012],[28.36,32,.06]]:
		points.append(Vector3(a[0],a[2],a[1]))
	var steps=[Vector3(28.36,.06,32),Vector3(28.36,.06,29.32),Vector3(28.36,1.86,23.05),Vector3(28.36,1.86,22.07),Vector3(31.16,1.86,22.07),Vector3(31.16,1.86,23.05),Vector3(31.16,3.66,29.32),Vector3(31.16,3.66,32)]
	points.append_array(steps)
	# Cross both classrooms via the window aisle and exit through the other door.
	for a in [[24.58,32],[24.58,21.94],[12.88,21.94],[12.88,32],[8.92,32],[8.92,21.94],[-3.64,21.94],[-3.64,30],[-4.42,30],[-4.42,32],[31.16,32]]:
		points.append(Vector3(a[0],3.66,a[1]))
	steps.reverse()
	entry.reverse()
	points.append_array(steps)
	points.append_array(entry)
	for i in range(1,points.size()):
		total+=points[i].distance_to(points[i-1])
		lengths.append(total)

func sample(minute):
	var t=fposmod(minute-360.-delay,ROUND)
	at_desk=t>=WALK
	if at_desk:
		position=chair
		yaw=0.
		speed=0.
		task="办公室"
		return
	return_at=ceili(minute+WALK-t)
	speed=total/WALK
	var travel=t*speed
	var i=lengths.bsearch(travel)
	while i<lengths.size()-1 and lengths[i]<=travel:i+=1
	var v=points[i+1]-points[i]
	position=points[i+1]-v.normalized()*(lengths[i]-travel)
	yaw=atan2(-v.x,-v.z)
	if position.y>3.5 and position.z<31 and position.x<27:task="八班" if position.x<10.5 else "九班"
	elif position.z>33:task="揽月楼前"
	else:task="巡视途中"

func display(actor,dt):
	actor.position=position
	actor.rotation.y=yaw
	actor.animate(dt,speed,false)
	if at_desk:
		actor.position.y-=.231
		for arm in actor.limbs:
			arm[0].rotation.x=1.20
			arm[1].rotation.x=-1.20
			arm[2].rotation.x=.45
			arm[3].rotation.x=1.05
