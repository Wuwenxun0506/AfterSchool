extends Node3D

# A single sliding steel leaf. The moving body and the visible panels share a transform.
var leaf=StaticBody3D.new()
var fraction=0.0
var hold=0.0
var finishes={}

func plate(at,size,colour):
	var part=MeshInstance3D.new()
	part.mesh=BoxMesh.new()
	part.mesh.size=size
	if not finishes.has(colour):
		var finish=StandardMaterial3D.new()
		finish.albedo_color=Color(colour)
		finish.metallic=.38
		finish.roughness=.39
		finishes[colour]=finish
	part.material_override=finishes[colour]
	part.position=at
	part.visibility_range_end=55
	leaf.add_child(part)

func _ready():
	add_child(leaf)
	var frame="475861"
	var silver="bac6cb"
	var paint="778c94"
	plate(Vector3(0,1.117,0),Vector3(1.165,2.202,.063),paint)
	for side in [-1,1]:
		plate(Vector3(side*.538,1.117,0),Vector3(.075,2.21,.094),frame)
		plate(Vector3(0,1.117+side*1.055,0),Vector3(1.16,.086,.098),frame)
		plate(Vector3(0,1.478,.044*side),Vector3(.864,.935,.04),silver)
		plate(Vector3(0,1.478,.066*side),Vector3(.785,.854,.018),paint)
		plate(Vector3(0,.52,.044*side),Vector3(.864,.634,.033),silver)
		for i in range(6):
			plate(Vector3(0,.356+.065*i,.067*side),Vector3(.626,.027,.029),frame)
		plate(Vector3(-.434,1.08,.093*side),Vector3(.043,.324,.052),"e2ebed")
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(1.16,2.21,.1)
	shape.position.y=1.117
	leaf.add_child(shape)

func advance(dt,actor):
	var offset=to_local(actor)
	if absf(offset.y)<1.72 and absf(offset.x)<1.6 and absf(offset.z)<2.55:
		hold=.85
	else:
		hold=maxf(0.,hold-dt)
	var next=move_toward(fraction,1. if hold>0. else 0.,dt*(4.8 if hold>0. else 1.95))
	if next!=fraction:
		fraction=next
		leaf.position.x=1.226*smoothstep(0.,1.,fraction)
