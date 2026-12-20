extends StaticBody3D

# Share the panel geometry and materials across all rooms.
static var panels={}
var closed_at:Vector3
var fraction=0.0
var hold=0.0
var slide=1.
var width=1.31
var height=2.24
var access=0
var along_z=false

func dimensions(v):
	return Vector3(v.x*width/1.31,v.y*height/2.24,v.z)

func panel(at,size,tone):
	size=dimensions(size)
	var key=[size,tone]
	if not panels.has(key):
		var mesh=BoxMesh.new()
		mesh.size=size
		mesh.material=StandardMaterial3D.new()
		mesh.material.albedo_color=Color(tone)
		panels[key]=mesh
	var part=MeshInstance3D.new()
	part.mesh=panels[key]
	part.position=dimensions(at)
	part.visibility_range_end=32
	add_child(part)

func _ready():
	closed_at=position
	panel(Vector3(0,1.14,0),Vector3(1.31,2.24,.059),"8b4c2c")
	for h in [.53,1.61]:
		panel(Vector3(0,h,0),Vector3(1.061,.81,.071),"67351f")
		panel(Vector3(0,h,0),Vector3(1.002,.75,.081),"b97241")
		for x in [-.32,0,.32]:
			panel(Vector3(x,h,0),Vector3(.012,.737,.085),"99532e")
	panel(Vector3(-slide*.511,1.04,0),Vector3(.095,.31,.111),"453732")
	panel(Vector3(-slide*.511,1.04,0),Vector3(.044,.206,.175),"edbd74")
	var collider=CollisionShape3D.new()
	collider.shape=BoxShape3D.new()
	collider.shape.size=Vector3(width,height,.091)
	collider.position.y=height*.5+.02
	add_child(collider)

func advance(dt,actor,group=0):
	var d=actor-closed_at
	if fraction==0. and (absf(d.y)>1.8 or absf(d.x)>2.2 or absf(d.z)>2.2):return
	if along_z:d=Vector3(d.z,d.y,d.x)
	if (access==0 or access==group) and absf(d.y)<1.75 and absf(d.x)<width*.5+.38 and absf(d.z)<1.84:
		hold=.48
	elif fraction==0.:
		return
	else:
		hold=maxf(0.,hold-dt)
	fraction=move_toward(fraction,1. if hold>0 else 0.,dt*(6. if hold>0 else 2.25))
	var offset=slide*(width+.05)*smoothstep(0.,1.,fraction)
	if along_z:position.z=closed_at.z+offset
	else:position.x=closed_at.x+offset
