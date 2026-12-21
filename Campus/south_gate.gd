extends Node3D

# Instance in the local frame of each gate. The rail runs along local X.
const STOP=0.0
const POST=4.913
const TRACK=0.0
const COUNT=5
const ALLOY="c7d5d6"
const RIM="34485a"
const TAPE="d33639"

var panels=[]
var motor=Node3D.new()
var signal_light=StandardMaterial3D.new()
var collider=CollisionShape3D.new()
var fraction=0.0
var hold=0.0
static var _shared_boxes := {}
static var _shared_roller: CylinderMesh = null
static var _shared_materials := {}
var materials: Dictionary = _shared_materials
var glass = StandardMaterial3D.new()

func block(parent,at,dimensions,code):
	var a=MeshInstance3D.new()
	var bkey := "%.3f_%.3f_%.3f" % [dimensions.x, dimensions.y, dimensions.z]
	if not _shared_boxes.has(bkey):
		var bm := BoxMesh.new()
		bm.size = dimensions
		_shared_boxes[bkey] = bm
	a.mesh = _shared_boxes[bkey]
	if code is Material:
		a.material_override=code
	else:
		if not materials.has(code):
			var mat=StandardMaterial3D.new()
			mat.albedo_color=Color(code)
			mat.roughness=.47
			materials[code]=mat
		a.material_override=materials[code]
	if maxf(dimensions.x, maxf(dimensions.y, dimensions.z)) < 0.30 or minf(dimensions.x, minf(dimensions.y, dimensions.z)) < 0.03:
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(a)
	a.position=at
	return a

func _ready():
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color("3897a351")
	glass.roughness=.27
	for i in range(COUNT):
		var p=Node3D.new()
		add_child(p)
		panels.append(p)
		# Offset the blades in depth so each can slide behind its neighbour.
		p.position=Vector3(0,0,TRACK+.26-.137*i)
		block(p,Vector3(0,.737,0),Vector3(.928,.94,.055),"e1e7de")
		for j in range(1,8):
			block(p,Vector3(j*.115-.46,.737,0),Vector3(.014,.94,.071),"a4b7bb")
		for side in [-1,1]:
			block(p,Vector3(side*.46,.739,0),Vector3(.045,1.126,.104),RIM)
			block(p,Vector3(side*.46,.736,0),Vector3(.014,1.08,.112),ALLOY)
		for y in [.22,1.255]:
			block(p,Vector3(0,y,0),Vector3(.953,.099,.089),ALLOY)
			for s in [-1,1]:
				block(p,Vector3(s*.223,y,0),Vector3(.237,.079,.099),TAPE)
		for j in [-1,1]:
			var roller=block(p,Vector3(j*.357,.115,0),Vector3(.14,.14,.10),RIM)
			if _shared_roller == null:
				_shared_roller = CylinderMesh.new()
				_shared_roller.top_radius = 0.087
				_shared_roller.bottom_radius = 0.087
				_shared_roller.height = 0.084
			roller.mesh = _shared_roller
			roller.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			roller.rotation.x=PI/2
	add_child(motor)
	motor.position.z=TRACK+.26
	block(motor,Vector3(0,.743,0),Vector3(.319,1.416,.357),RIM)
	block(motor,Vector3(0,.765,0),Vector3(.252,1.155,.38),"48657a")
	block(motor,Vector3(0,1.46,0),Vector3(.355,.077,.4),ALLOY)
	for j in range(3):
		block(motor,Vector3(0,.542+j*.16,0),Vector3(.178,.057,.39),"ffd062").rotation.z=.41
	signal_light.emission_enabled=true
	block(motor,Vector3(0,1.21,0),Vector3(.213,.093,.393),signal_light)
	var solid=StaticBody3D.new()
	solid.collision_layer=4
	add_child(solid)
	collider.shape=BoxShape3D.new()
	solid.add_child(collider)
	set_fraction(0.)

func set_fraction(value):
	fraction=clampf(value,0.,1.)
	var t=smoothstep(0.,1.,fraction)
	var edge=lerpf(STOP,POST-1.35,t)
	motor.position.x=edge+.16
	for i in range(COUNT):
		panels[i].position.x=lerpf(edge+.76,POST-.47,float(i)/(COUNT-1))
	collider.shape.size=Vector3(POST-edge,1.45,.75)
	collider.position=Vector3((POST+edge)*.5,.745,TRACK)
	var c=Color("4de694" if fraction>.64 else ("ffd558" if fraction>0. else "fb3832"))
	signal_light.albedo_color=c
	signal_light.emission=c

func advance(dt,world_pos):
	var at=to_local(world_pos)
	# Keep the passage clear even if the player stops under the lintel or reverses.
	var here=at.x>STOP-.6 and at.x<POST+.55 and abs(at.z-TRACK)<5.65
	if here:
		hold=1.05
	else:
		hold=max(0.,hold-dt)
	var next=move_toward(fraction,1. if hold>0. else 0.,dt*(1.5 if hold>0. else .82))
	if next!=fraction:set_fraction(next)

