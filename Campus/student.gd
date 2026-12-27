extends Node3D

var limbs=[]
var knees=[]
var torso=Node3D.new()
var phase=0.0
var blend=0.0
var shared_cache: Dictionary = {}
var materials: Dictionary = {}
var _shadow_parts: Array[MeshInstance3D] = []
var _shadow_lod_on := true
var _box_mesh: BoxMesh = null
var _sphere_mesh: SphereMesh = null
var _contact_shadow: MeshInstance3D = null
var jacket="777864"
var hero=true
var bag="26425b"
const SHOE="fff6e7"
const INK="21283b"
const SKIN="ffbf8d"

func _get_shared_cache() -> Dictionary:
	return shared_cache

func _ensure_shared_cache() -> void:
	if _sphere_mesh != null:
		return
	if not shared_cache.is_empty():
		_sphere_mesh = shared_cache["sphere"]
		_box_mesh = shared_cache["box"]
		materials = shared_cache["materials"]
	else:
		_sphere_mesh = SphereMesh.new()
		_sphere_mesh.radial_segments = 12
		_sphere_mesh.rings = 7
		_box_mesh = BoxMesh.new()

func part(parent,pos,scale3,code,ball=false):
	_ensure_shared_cache()
	var n=MeshInstance3D.new()
	n.mesh=_sphere_mesh if ball else _box_mesh
	if not materials.has(code):
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(code)
		m.roughness=0.89
		materials[code]=m
	n.material_override=materials[code]
	# 微小装饰零件（眼球、眼镜框、纽扣、嘴角等）不投射太阳阴影，大幅降低阴影贴图 Draw Call
	var max_dim: float = maxf(scale3.x, maxf(scale3.y, scale3.z))
	if max_dim < 0.145:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		_shadow_parts.append(n)
	parent.add_child(n)
	n.position=pos
	n.scale=scale3
	return n

func set_shadow_lod(enable: bool) -> void:
	if _shadow_lod_on == enable:
		return
	_shadow_lod_on = enable
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enable else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for mi in _shadow_parts:
		if is_instance_valid(mi):
			mi.cast_shadow = mode

func pivot(p,pos):
	var n=Node3D.new()
	p.add_child(n)
	n.position=pos
	return n

func _ready():
	add_child(torso)
	part(torso,Vector3(0,1.02,0),Vector3(.48,.61,.32),jacket,true)
	part(torso,Vector3(0,.94,0),Vector3(.393,.35,.267),jacket)
	part(torso,Vector3(0,.78,0),Vector3(.412,.078,.29),INK)
	part(torso,Vector3(0,1.23,0),Vector3(.53,.205,.342),jacket,true)
	part(torso,Vector3(0,1.298,0),Vector3(.221,.16,.221),SKIN,true)
	part(torso,Vector3(0,1.519,-.02),Vector3(.54,.56,.49),SKIN,true)
	part(torso,Vector3(0,1.61,.031),Vector3(.61,.526,.585),INK,true)
	part(torso,Vector3(0,1.70,-.063),Vector3(.606,.311,.534),"302e38",true)
	for i in range(5):
		var a=part(torso,Vector3((i-2)*.104,1.652,-.227+abs(i-2)*.033),Vector3(.18,.22+.047*(i%2),.166),"302e38",true)
		a.rotation.z=.49
	for s in [-1,1]:
		part(torso,Vector3(.255*s,1.483,-.026),Vector3(.093,.139,.095),SKIN,true)
		part(torso,Vector3(.101*s,1.485,-.243),Vector3(.046,.075,.031),INK,true)
		part(torso,Vector3(.158*s,1.431,-.196),Vector3(.064,.025,.032),"ee846b",true)
		if hero:
			for y in [1.428,1.539]:
				part(torso,Vector3(.116*s,y,-.275),Vector3(.189,.011,.015),"584943")
			for k in [-1,1]:
				part(torso,Vector3(.116*s+k*.091,1.483,-.275),Vector3(.011,.115,.016),"63504a")
			part(torso,Vector3(.221*s,1.504,-.138),Vector3(.013,.015,.27),"614d44").rotation.y=.11*s
			part(torso,Vector3(.104*s,1.523,-.26),Vector3(.069,.012,.017),INK)
			part(torso,Vector3(.119*s,.868,-.162),Vector3(.17,.14,.065),"6b705f")
			part(torso,Vector3(.116*s,1.189,-.171),Vector3(.073,.288,.064),"555547",true).rotation.z=-s*.43
		else:
			part(torso,Vector3(.15*s,1.108,-.136),Vector3(.055,.31,.059),bag)
		var leg=pivot(self,Vector3(.114*s,.785,0))
		part(leg,Vector3(0,-.163,0),Vector3(.194,.44,.21),INK,true)
		part(leg,Vector3(0,-.163,0),Vector3(.17,.352,.176),INK)
		var shin=pivot(leg,Vector3(0,-.33,0))
		part(shin,Vector3(0,-.146,.01),Vector3(.173,.369,.186),INK)
		var ankle=pivot(shin,Vector3(0,-.33,0))
		part(ankle,Vector3(0,-.011,-.045),Vector3(.189,.163,.302),SHOE,true)
		part(ankle,Vector3(0,-.066,-.046),Vector3(.178,.052,.284),"d8dbe0")
		part(ankle,Vector3(0,.007,.06),Vector3(.16,.041,.089),jacket)
		var arm=pivot(torso,Vector3(.26*s,1.2,0))
		part(arm,Vector3(0,-.128,0),Vector3(.18,.36,.2),jacket,true)
		part(arm,Vector3(0,-.042,0),Vector3(.185,.172,.213),jacket,true)
		var elbow=pivot(arm,Vector3(0,-.243,0))
		elbow.rotation.x=.34
		part(elbow,Vector3(0,-.097,0),Vector3(.151,.312,.166),jacket,true)
		part(elbow,Vector3(0,-.192,0),Vector3(.135,.071,.137),SHOE)
		part(elbow,Vector3(0,-.262,0),Vector3(.119,.169,.132),SKIN,true)
		limbs.append([leg,shin,arm,elbow,s,ankle])
	if hero:
		part(torso,Vector3(0,1.49,-.275),Vector3(.058,.012,.016),"53463e")
		part(torso,Vector3(0,1.386,-.236),Vector3(.063,.011,.015),"964a44")
		part(torso,Vector3(0,1.195,-.147),Vector3(.197,.24,.077),SHOE,true)
		for j in range(5):
			part(torso,Vector3(0,.761+j*.106,0),Vector3(.537,.22,.369),jacket,true)
		part(torso,Vector3(0,1.215,.128),Vector3(.52,.28,.268),"575848",true)
		part(torso,Vector3(0,1.167,.166),Vector3(.457,.28,.222),jacket,true)
		part(torso,Vector3(0,.877,-.189),Vector3(.018,.395,.024),"44473d")
		return
	part(torso,Vector3(0,1.043,.184),Vector3(.434,.563,.257),bag,true)
	part(torso,Vector3(0,.991,.197),Vector3(.388,.356,.198),bag)
	part(torso,Vector3(0,.93,.305),Vector3(.305,.15,.083),"49748a")
	part(torso,Vector3(0,1.127,.316),Vector3(.109,.077,.016),"f4bf58")
	part(torso,Vector3(.139,.986,.35),Vector3(.023,.098,.012),"ffc764")

func _ensure_contact_shadow() -> void:
	if _contact_shadow != null:
		return
	var mesh: PlaneMesh = null
	var mat: StandardMaterial3D = null
	if not shared_cache.is_empty():
		if shared_cache.has("contact_mesh"):
			mesh = shared_cache["contact_mesh"]
			mat = shared_cache["contact_mat"]
	if mesh == null:
		mesh = PlaneMesh.new()
		mesh.size = Vector2(0.62, 0.56)
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in range(32):
			for x in range(32):
				var dx := (float(x) - 15.5) / 14.5
				var dy := (float(y) - 15.5) / 14.5
				var r := sqrt(dx * dx + dy * dy)
				var a := clampf(1.0 - smoothstep(0.15, 1.0, r), 0.0, 1.0)
				img.set_pixel(x, y, Color(0.08, 0.12, 0.18, a * a * 0.38))
		mat = StandardMaterial3D.new()
		mat.albedo_texture = ImageTexture.create_from_image(img)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_BACK
		mat.no_depth_test = false
		if not shared_cache.is_empty():
			shared_cache["contact_mesh"] = mesh
			shared_cache["contact_mat"] = mat
	_contact_shadow = MeshInstance3D.new()
	_contact_shadow.mesh = mesh
	_contact_shadow.material_override = mat
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_contact_shadow.position = Vector3(0.0, 0.032, -0.02)
	add_child(_contact_shadow)

# One cycle covers two footfalls. Stance moves the shoe back at ground speed.
var gait_scale=1.
var gait_offset=0.
var grade=0.
var crouch_weight=0.
var air_weight=0.
var landing=0.
var previous_air=false
var step_contact=false
var gait_pace=0.
var previous_heading=0.
var bank=0.
var stride_limit=1.

func animate(dt,speed,in_air):
	_ensure_contact_shadow()
	if _contact_shadow!=null:_contact_shadow.visible=not in_air and absf(rotation.x)<.25
	var pace=clampf(speed,0.,11.5)
	var response=1.-exp(-16.*dt)
	gait_pace=lerpf(gait_pace,pace,response)
	blend=lerpf(blend,smoothstep(.03,1.15,pace),1.-exp(-22.*dt))
	var turn=clampf(angle_difference(previous_heading,rotation.y)/maxf(dt,.001),-5.,5.)
	previous_heading=rotation.y
	bank=lerpf(bank,turn*.014*blend,1.-exp(-10.*dt))
	if previous_air and not in_air:landing=air_weight
	previous_air=in_air
	landing*=exp(-13.*dt)
	air_weight=lerpf(air_weight,1. if in_air else 0.,response)
	var run=smoothstep(4.5,8.,gait_pace)
	var stairs=clampf(absf(grade)*2.,0.,1.)
	var stride=lerpf(1.36,2.04,smoothstep(0.,4.48,gait_pace))+1.35*run
	stride*=gait_scale*lerpf(1.,stride_limit,.65)*(1.-.14*stairs-.22*crouch_weight)
	var old=phase
	phase+=TAU*dt*minf(2.85,pace/stride)*(1.-.84*air_weight)
	step_contact=not in_air and pace>.35 and floori(phase/PI)!=floori(old/PI)
	phase=fposmod(phase,TAU)
	var weight=blend*(1.-air_weight)
	var cycle=phase/TAU
	var support=minf(.52,.73*stride_limit*(1.-.36*stairs)/stride)
	var reach=minf(.365*stride_limit,stride*support*.5)*weight
	var swing=cos(phase+(.5-support)*PI)
	var dip=.5-.5*cos((cycle-support*.5)*TAU*2.)
	var breathe=sin(Time.get_ticks_msec()*.0026+gait_offset)
	var hip=.746-weight*(.014+.043*dip)+air_weight*.015-.093*landing-.265*crouch_weight
	# Lower the pelvis only as far as the longer leg needs. Both feet share this height.
	var targets=[]
	for joint in limbs:
		var t=fposmod(cycle+(.5 if joint[4]<0. else 0.),1.)
		var u=clampf((t-support)/(1.-support),0.,1.)
		var mid=sin(PI*u)
		var fore=reach*(1.-2.*t/support) if t<=support else reach*(2.*smoothstep(0.,1.,u)-1.)
		var lift=mid*mid*(.108+.147*run+.135*stairs)*weight
		var pitch=-mid*mid*(.29+.55*run)*weight*(1.-u)
		fore=lerpf(fore,.192*joint[4],air_weight)
		lift+=air_weight*(.16+.058*joint[4])+fore*grade
		var limit=.093+lift+sqrt(.656*.656-fore*fore)
		var smoothing=maxf(.035-absf(hip-limit),0.)
		hip=minf(hip,limit)-smoothing*smoothing/.14
		targets.append(Vector3(fore,lift,pitch))
	var lean=(.044+.115*run+.09*maxf(grade,0.))*weight+.23*crouch_weight+.11*landing
	var shift=sin(phase)*.021*weight
	torso.rotation=Vector3(-lean,-swing*.091*weight,bank+.019*weight*sin(phase))
	torso.position=Vector3(shift,hip+.006*breathe,0.)-torso.basis*Vector3(0,.785,0)
	for joint in limbs:
		var side:float=joint[4]
		var foot_target:Vector3=targets[0 if side<0. else 1]
		var fore=foot_target.x
		var lift=foot_target.y
		var pitch=foot_target.z
		# Two 33 cm segments, with the sole level during support.
		var down=hip-.093-lift
		var half_knee=acos(clampf(Vector2(fore,down).length()/.66,.12,.9999))
		var angle=atan2(fore,down)
		joint[0].position.x=.113*side+shift
		joint[0].position.y=hip
		joint[0].rotation=Vector3(angle+half_knee,0.,side*.09*crouch_weight)
		joint[1].rotation.x=-2.*half_knee
		joint[5].rotation.x=pitch-angle+half_knee
		var counter=-side*cos(phase+(.5-support)*PI-.16)
		var arm=counter*(.4+.31*run)*weight-.12*weight+.018*breathe
		joint[2].rotation=Vector3(arm+.39*crouch_weight,0.,side*(.095+.52*air_weight+.045*run))
		joint[3].rotation=Vector3(.26+(.16+.78*run+.11*counter)*weight+.39*crouch_weight+.26*air_weight,0.,0.)
	grade=0.
	crouch_weight=0.
