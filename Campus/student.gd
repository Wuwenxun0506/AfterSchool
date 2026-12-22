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
		part(shin,Vector3(0,-.341,-.045),Vector3(.189,.163,.302),SHOE,true)
		part(shin,Vector3(0,-.396,-.046),Vector3(.178,.052,.284),"d8dbe0")
		part(shin,Vector3(0,-.323,.06),Vector3(.16,.041,.089),jacket)
		var arm=pivot(torso,Vector3(.26*s,1.2,0))
		part(arm,Vector3(0,-.128,0),Vector3(.18,.36,.2),jacket,true)
		part(arm,Vector3(0,-.042,0),Vector3(.185,.172,.213),jacket,true)
		var elbow=pivot(arm,Vector3(0,-.243,0))
		elbow.rotation.x=.34
		part(elbow,Vector3(0,-.097,0),Vector3(.151,.312,.166),jacket,true)
		part(elbow,Vector3(0,-.192,0),Vector3(.135,.071,.137),SHOE)
		part(elbow,Vector3(0,-.262,0),Vector3(.119,.169,.132),SKIN,true)
		limbs.append([leg,shin,arm,elbow,s])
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

func animate(dt,speed,in_air):
	_ensure_contact_shadow()
	if _contact_shadow != null:
		_contact_shadow.visible = (not in_air) and absf(rotation.x) < 0.25
	blend=move_toward(blend,clamp(speed/3.4,0,1),dt*7)
	phase+=dt*(5.1+speed*.95)
	var run=clamp(speed/8.5,0,1)
	torso.position.y=abs(sin(phase))*.049*blend+.009*sin(Time.get_ticks_msec()*.0029)
	torso.rotation.x=-.10*run
	torso.rotation.y=sin(phase)*.12*blend
	for p in limbs:
		var a=sin(phase)*blend*p[4]
		p[0].rotation.x=a*(.54+.42*run)+.12*blend if not in_air else p[4]*.36
		p[1].rotation.x=-max(0,cos(phase)*p[4])*(.41+.83*run)*blend if not in_air else -.61
		p[2].rotation.x=-a*.78-.18*blend
		p[2].rotation.z=p[4]*(.095 if not in_air else .94)
		p[3].rotation.x=.28+run*.64

