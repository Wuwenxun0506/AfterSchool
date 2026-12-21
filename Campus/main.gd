extends Node3D

const Overlay=preload("res://overlay.gd")
const Player=preload("res://player.gd")
var avatar=Player.new()
var picker=preload("res://cast_menu.gd").new()
var body=CharacterBody3D.new()
var camera=Camera3D.new()
var hud=Overlay.new()
var sun=DirectionalLight3D.new()
var land=ShaderMaterial.new()
var env=Environment.new()
var font=SystemFont.new()
var kai=SystemFont.new()
var layout
var trees=[]
var round_beds=[]
var rooms=[]
var office_doors=[]
var dorm_doors=[]
var timber_doors=[]
var privacy_zones=[]
var restrooms=[]
var wash_left=0.

func in_restroom():
	if not body or home or paused or map_on or furniture.active:return false
	for area in restrooms:
		if area.has_point(body.position):return true
	return false

func use_restroom():
	if not in_restroom() or wash_left>0:return
	wash_left=2.
	body.velocity=Vector3.ZERO
	clear_sprint()

const BOYS=1
const GIRLS=2
var yaw=0.0
var pitch=-.09
var distance=5.2
var first=false
var evening=false
var map_on=false
var map_choice=0
const Gate=preload("res://south_gate.gd")
var front_gate=Gate.new()
var east_gate=Gate.new()
var paused=false
var clean=false
var started=false
var home=false
var home_choice=0
var home_time=0.
var senior_student=-1
var school=null
var counters=[]
var furniture=preload("res://furniture.gd").new()

func furniture_input(key):
	if paused or map_on:return false
	if key in [KEY_E,KEY_F]:furniture.nearby(body.position)
	if key==KEY_F:
		furniture.cycle()
		return true
	if key==KEY_E and (furniture.active or not furniture.choices.is_empty()):
		if not furniture.active and school and school.recitation() and furniture.choices[furniture.index][1]=="坐下":
			toast=school.title()+"期间请站立朗读"
			timer=1.65
		else:furniture.use(self)
		return true
	return furniture.active and key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SPACE]

func door_visitor(door):
	if school and door.position.x>=-5 and door.position.x<35 and door.position.z>30 and door.position.z<32 and door.position.y<4:
		var course=school.lessons_today
		if course.instructor>=0 and door is StaticBody3D and absf(course.at.x-door.closed_at.x)<1. and absf(course.at.z-door.closed_at.z)<1.84 and absf(course.at.y-door.closed_at.y)<1.:return course.at
		for staff in school.staff.values():
			var offset=staff.position-door.position
			if absf(offset.x)<1. and absf(offset.y)<1. and absf(offset.z)<1.8:return staff.position
	return body.position


func begin_school(id):
	if id not in picker.students:return
	senior_student=id
	school=preload("res://school_day.gd").new(id in Player.GIRLS)
	school.restore={"id":avatar.index,"at":body.position,"yaw":yaw,"pitch":pitch,"first":first,"evening":evening,"clean":clean,"distance":distance,"rotation":avatar.rotation}
	home=false
	first=false
	clean=false
	evening=false
	set_sun()
	body.position=school.spawn
	change_player(id)
	sync_students()
	school.group.setup(self)
	school.food.setup(self)
	wake_up()
	menu(true)
	hud.queue_redraw()

func wake_up():
	body.position=school.spawn
	body.velocity=Vector3.ZERO
	yaw=0.
	pitch=-.04
	avatar.rotation.y=yaw
	evening=false
	set_sun()
	timer=0.
	camera_pos()

func leave_school():
	if school.food.dining:school.food.leave(self)
	school.food.cleanup()
	school.group.cleanup(self)
	school.director.cleanup()
	var saved=school.restore
	if school.book:school.book.queue_free()
	body.position=school.spawn
	change_player(saved.id)
	school=null
	sync_students()
	body.position=saved.at
	body.velocity=Vector3.ZERO
	avatar.rotation=saved.rotation
	yaw=saved.yaw
	pitch=saved.pitch
	first=saved.first
	clean=saved.clean
	distance=saved.distance
	evening=saved.evening
	timer=0.
	set_sun()

func lights_out():
	furniture.stand(self)
	school.sleeping=true
	school.reading=false
	body.position=school.spawn
	body.velocity=Vector3.ZERO
	menu(true)
	hud.queue_redraw()

func school_input(key):
	if school.picking:
		if key in [KEY_ESCAPE,KEY_H]:
			show_home()
			home_choice=1
			picker.open(false,true)
		elif key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_TAB]:school.grade=17-school.grade
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_8,KEY_9]:
			if key==KEY_8:school.grade=8
			if key==KEY_9:school.grade=9
			if school.choose(rooms):
				school.group.assign_beds(self)
				menu(false)
				sound(1)
		return true
	if school.sleeping:
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_E]:
			school.next_day()
			wake_up()
			school.life.morning(self)
			menu(false)
		elif key in [KEY_ESCAPE,KEY_HOME]:show_home()
		return true
	if school.timetable:
		if key in [KEY_ESCAPE,KEY_H,KEY_C,KEY_G,KEY_ENTER,KEY_KP_ENTER]:
			school.timetable=false
			menu(false)
		return true
	if key in [KEY_C,KEY_G] and not map_on:
		var door=school.lessons_today.door(body.position)
		if key==KEY_G and (paused or door==0):return true
		school.lessons_today.posted=door if key==KEY_G else 0
		school.timetable=true
		menu(true)
		return true
	if key in [KEY_T,KEY_R,KEY_N,KEY_TAB]:return true
	if key==KEY_L and not paused and not map_on:
		if school.minute>=1320 and school.in_bedroom(body.position):lights_out()
		return true
	if key==KEY_E:
		if not paused and not map_on:
			var id=school.apply_for_leave(body.position)
			if id==-2:
				timer=0.
			elif id>=0:
				toast="两位老师已签字，获得一次性假条" if school.leave_pass else Player.NAMES[id]+"已签字，请再找"+Player.NAMES[22 if id==23 else 23]
				timer=3.
				sound(1)
		return true
	if map_on:
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_M,KEY_ESCAPE,KEY_H]:menu(false)
		return true
	if not paused and key in [KEY_MINUS,KEY_KP_SUBTRACT,KEY_EQUAL,KEY_PLUS,KEY_KP_ADD]:
		school.speed=clampi(school.speed+(-1 if key in [KEY_MINUS,KEY_KP_SUBTRACT] else 1),0,school.SPEEDS.size()-1)
		return true
	return false

func advance_school(dt):
	var standing=not furniture.active and school.in_class(body.position) and body.is_on_floor() and body.velocity.length()<.08
	var old_time=school.minute
	var changed=school.tick(dt,standing)
	school.food.tick(self,school.minute-old_time)
	school.life.advance(self,school.minute-old_time)
	school.studying=not school.life.dozing and school.lesson() and furniture.sitting() and school.in_class(furniture.target)
	if changed:
		if not school.exercise() and school.group.joined:
			school.group.joined=false
			body.position.y=.09
			yaw=0.
			pitch=-.04
		if school.exercise():furniture.stand(self)
		if school.recitation() and furniture.sitting():furniture.stand(self)
		if not school.title().ends_with("节"):sound(1)
		if school.minute>=1080 and not evening:
			evening=true
			set_sun()
		if school.minute>=1350 and old_time<1350 and school.director.until<=school.minute and not school.in_bedroom(body.position):
			furniture.stand(self)
			body.position=school.spawn
			body.velocity=Vector3.ZERO
			camera_pos()
		if school.minute>=1800:lights_out()

var checked_version=false

func show_home():
	wash_left=0.
	furniture.stand(self)
	if school:leave_school()
	home=true
	home_choice=0
	menu(true)
	avatar.hide()
	for marker in markers:marker.hide()
	for route in students:route[0].hide()
	home_camera()
	hud.queue_redraw()

func home_camera():
	camera.position=Vector3(48.+.45*sin(home_time*.16),3.1,-33.)
	camera.look_at(Vector3(36.,2.5,-42.))

func home_input(key):
	match key:
		KEY_UP,KEY_DOWN,KEY_TAB:home_choice=1-home_choice
		KEY_1,KEY_2:home_choice=key-KEY_1
		KEY_ENTER,KEY_KP_ENTER:pass
		KEY_Q:get_tree().quit()
		_:return
	if key in [KEY_UP,KEY_DOWN,KEY_TAB,KEY_Q]:return
	if home_choice==1:
		picker.open(false,true)
	else:
		home=false
		camera_pos()
		menu(false)
		if not checked_version and not OS.has_feature("editor") and not testing:
			checked_version=true
			check_update()
	hud.queue_redraw()

const W_TAP_MS=300
var last_w_down=-1
var sprinting=false
var testing=false
var foot=0.0
var students=[]
var markers=[]
var sounds=[]
var current=-1
var nearest=-1
var toast=""
var timer=0.0
var visited=[]
var muted=false
const SENS_FILE="user://sensitivity.txt"
var mouse_sens=1.0
var sens_drag=false
var perf_time=0.0
var perf_frames=0
var perf_hold=0.0
var screen_hz=60.0
var hud_clock=0
var elapsed=0.0
# Label, landing position, view yaw, stamp position, subtitle
var sites=[
 ["南大门",0,125,0,0,120,"双地球与校名石"],
 ["办公楼",0,96,0,0,77,"旗帜下的拱窗"],
 ["揽月楼",0,43,0,0,34,"从底层穿过教学楼"],
 ["腾飞楼",0,15,0,0,6,"教学楼前的白色楼牌"],
 ["湖心亭",42,-21,0,42,-43,"走过小桥去看荷花"],
 ["笃行楼",30,66.525,-90,78,66.525,"穿过车闸直行进入内院"],
 ["高一教室",96.88,86.85,0,98,75.525,"新开始，新征程"],
 ["西餐厅",-83,-13,0,-83,-37,"沿中间过道去取餐"],
 ["运动场",-165,-20,-16,-155,-53,"绿茵场的中圈"],
 ["篮球场",-90,-60,0,-85,-80,"篮架下的午后"],
 ["东餐厅",92,-15,0,92,-20,"玻璃雨棚下"],
 ["博闻楼",0,-17,0,0,-25,"博闻楼正门前"],
 ["宿舍区",82,-87,0,60,-95.5,"北门道路两侧的男女生小院"],
 ["求真楼",-36,69.5,90,-81,90.5,"走过广场西边的铁栅栏门"]
]
# Additional views are independent of the numbered stamp collection.
var lookouts=[
 ["办公楼北侧",3.6,41.32,177,.071],
 ["办公楼东棚",16.3,47.73,-153,-.117],
 ["澡堂公厕",81,4,-90,-.031],
 ["男生小院",60,-95.5,90,-.071],
 ["操场小门",-105,-19,90,-.065],
 ["西厕所",-76,25.5,90,-.055]
]
const VERSION="0.5.0"
const REPO="Wuwenxun0506/AfterSchool"
const PACKAGES={"Windows":"AfterSchool-Windows.zip","macOS":"AfterSchool-macOS.zip","Android":"AfterSchool-Android.apk"}
var available=""
var updater

func update_package():
	return "AfterSchool-Android-Parallel.apk" if OS.has_feature("parallel") else PACKAGES[OS.get_name()]


func check_update(fallback=false):
	if not PACKAGES.has(OS.get_name()):return
	var req=HTTPRequest.new()
	add_child(req)
	req.timeout=10
	req.body_size_limit=512000
	var url="https://api.github.com/repos/"+REPO+"/releases/latest"
	if fallback:
		url="https://github.com/"+REPO+"/releases/latest"
		req.max_redirects=0
	req.request_completed.connect(func(result,status,headers,body):
		req.queue_free()
		var newer=""
		if fallback:
			newer=redirect_version(status,headers,VERSION)
		elif result==HTTPRequest.RESULT_SUCCESS and status==200:
			newer=release_version(JSON.parse_string(body.get_string_from_utf8()),VERSION,update_package())
		else:
			check_update(true)
			return
		if newer=="":return
		while home or school or picker.visible:await get_tree().process_frame
		available=newer
		clear_touch()
		clear_sprint()
		sync_mouse_mode()
		hud.queue_redraw()
	)
	if req.request(url,["User-Agent: AfterSchool/"+VERSION])!=OK:
		req.queue_free()
		if not fallback:check_update(true)

static func redirect_version(status,headers,current):
	if status not in [301,302,303,307,308]:return ""
	var prefix="https://github.com/"+REPO+"/releases/tag/"
	for header in headers:
		if header.to_lower().begins_with("location:"):
			var location=header.substr(9).strip_edges()
			if location.begins_with(prefix):return newer_tag(location.substr(prefix.length()),current)
	return ""

static func newer_tag(tag,current):
	if not tag is String or not tag.begins_with("v"):return ""
	var parts=tag.substr(1).split(".")
	if parts.size()!=3:return ""
	var delta=0
	var local=current.split(".")
	for i in 3:
		if str(int(parts[i]))!=parts[i] or int(parts[i])<0:return ""
		if delta==0:delta=int(parts[i])-int(local[i])
	return tag.substr(1) if delta>0 else ""

static func release_version(info,current,package):
	if not info is Dictionary or info.get("draft",true) or info.get("prerelease",true):return ""
	if not info.get("assets") is Array:return ""
	for asset in info.assets:
		if asset is Dictionary and asset.get("name")==package and asset.get("state")=="uploaded":return newer_tag(info.get("tag_name",""),current)
	return ""

func update_input(e):
	var accept=false
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode not in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE]:return
		accept=e.keycode!=KEY_ESCAPE
	elif (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
		if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
		accept=hud.DOWNLOAD.has_point(e.position)
		if not accept and not hud.LATER.has_point(e.position):return
	else:return
	if accept:
		if not updater:
			updater=preload("res://updater.gd").new()
			add_child(updater)
			updater.start_update("https://github.com/"+REPO+"/releases/download/v"+available+"/",update_package())
			return
		if updater.busy:return
		if updater.failed:
			if OS.shell_open(updater.url)!=OK:OS.shell_open("https://github.com/"+REPO+"/releases/latest")
		else:
			OS.shell_open(updater.path)
			return
	if updater:
		if updater.request:updater.request.cancel_request()
		updater.queue_free()
		updater=null
	available=""
	sync_mouse_mode(true)
	hud.queue_redraw()

func _ready():
	get_window().title="放学以后 · 新郑实验高中    "+VERSION
	testing=OS.get_cmdline_user_args().has("cast") or OS.get_cmdline_user_args().has("check") or OS.get_cmdline_user_args().has("walk")
	var hz=DisplayServer.screen_get_refresh_rate()
	screen_hz=clampf(hz if hz>0. else 60.,60.,120.)
	Engine.max_fps=60 if IS_WEB else 120
	if not testing:
		if handheld:Engine.physics_ticks_per_second=int(round(screen_hz))
		elif not IS_WEB:Engine.physics_ticks_per_second=120
	if handheld:
		get_viewport().msaa_3d=Viewport.MSAA_DISABLED
		get_viewport().scaling_3d_scale=.95
		RenderingServer.directional_shadow_atlas_set_size(2048,true)
		get_tree().quit_on_go_back=false
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","DengXian","SimHei"])
	font.font_weight=600
	kai.font_names=PackedStringArray(["KaiTi","STKaiti","Microsoft YaHei"])
	if handheld:
		font=preload("res://campus.ttf")
		kai=font
	read_campus()
	front_gate.position=Vector3(14.074,0,114.64)
	east_gate.position=Vector3(37.60,0,64.0685)
	east_gate.rotation.y=-PI*.5
	add_child(front_gate)
	add_child(east_gate)
	front_gate.block(self,Vector3(19.544,1.785,113.47),Vector3(.01,1.71,4.085),front_gate.glass)
	front_gate.block(self,Vector3(21.76,1.785,116.138),Vector3(3.14,1.71,.01),front_gate.glass)
	east_gate.block(self,Vector3(36.39,1.69,62.33),Vector3(.01,1.59,2.66),east_gate.glass)
	east_gate.block(self,Vector3(37.26,1.69,63.77),Vector3(1.55,1.59,.01),east_gate.glass)
	for pos in [Vector3(21.25,2.84,114.08),Vector3(37.85,2.36,62.36)]:
		var lamp=OmniLight3D.new()
		lamp.omni_range=3.8
		lamp.light_energy=.78
		lamp.light_color=Color("ffe5bc")
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=22
		lamp.distance_fade_length=8
		add_child(lamp)
		lamp.position=pos
	daylight()
	spring()
	add_child(body)
	var capsule=CapsuleShape3D.new()
	capsule.radius=.30
	capsule.height=1.81
	var shape=CollisionShape3D.new()
	shape.shape=capsule
	body.add_child(shape)
	shape.position.y=.92
	body.floor_snap_length=.38
	body.collision_layer=2
	body.collision_mask=1|4
	avatar.index=load_player()
	mouse_sens=load_sensitivity()
	body.add_child(avatar)
	add_child(camera)
	camera.current=true
	camera.near=.195
	camera.far=535
	camera.fov=62
	for i in range(3):
		var a=AudioStreamPlayer.new()
		add_child(a)
		a.stream=load("res://tone"+str(i)+".wav")
		a.volume_db=[-13,-10,-16][i]
		sounds.append(a)
	load_stamps()
	for i in range(sites.size()):
		var q=sites[i]
		var p=Node3D.new()
		add_child(p)
		p.position=Vector3(q[4],1.17,q[5])
		var m=MeshInstance3D.new()
		var t=TorusMesh.new()
		t.inner_radius=.203
		t.outer_radius=.259
		t.rings=20
		t.ring_segments=8
		m.mesh=t
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=Color("ffcb57")
		m.material_override=mat
		p.add_child(m)
		m.rotation.x=PI*.5
		var star=Label3D.new()
		star.font=font
		star.text="★"
		star.font_size=64
		star.outline_size=3
		star.modulate=Color("fff2b0")
		star.pixel_size=.0049
		star.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		p.add_child(star)
		markers.append(p)
	load_roster()
	sync_students()
	var canvas=CanvasLayer.new()
	add_child(canvas)
	hud.game=self
	canvas.add_child(hud)
	picker.game=self
	canvas.add_child(picker)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	travel(5 if OS.get_cmdline_user_args().has("entrance") else 0)
	if OS.get_cmdline_user_args().has("walk"):walk_check()
	elif OS.get_cmdline_user_args().has("cast"):check_cast()
	elif testing:verify()
	else:show_home()
	sync_mouse_mode()
	print("READY ",get_child_count()," nodes")

func add_glazing(panes):
	# All panes share one transparent material, separate from the opaque campus mesh.
	var glass=StandardMaterial3D.new()
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color=Color(.56,.81,.94,.105)
	var panel=BoxMesh.new()
	panel.size=Vector3.ONE
	panel.material=glass
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=panel
	batch.instance_count=panes.size()
	for i in panes.size():
		var p=panes[i]
		batch.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(p[3],p[4],p[5])),Vector3(p[0],p[1],p[2])))
	var windows=MultiMeshInstance3D.new()
	windows.multimesh=batch
	windows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(windows)

func add_desk_rows(mesh,groups):
	# Keep each classroom independently cullable while sharing the furniture mesh.
	for group in groups:
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=mesh
		batch.instance_count=group.size()
		for i in group.size():
			var p=group[i]
			batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(p[0],p[1],p[2])))
		var desks=MultiMeshInstance3D.new()
		desks.multimesh=batch
		desks.material_override=land
		desks.visibility_range_end=42
		add_child(desks)

func add_win_letters(positions):
	var glyph=TextMesh.new()
	glyph.font=font
	glyph.font_size=160
	glyph.pixel_size=.013
	glyph.depth=.275
	glyph.text="赢"
	var bounds=glyph.get_aabb()
	var factor=1.91/maxf(.001,bounds.size.y)
	var surface=ShaderMaterial.new()
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded;
varying float face;
void vertex(){face=abs(NORMAL.z);}
void fragment(){
	vec3 side=vec3(.59,.055,.034);
	vec3 lit=vec3(1.,.185,.083);
	ALBEDO=mix(side,lit,step(.96,face));
	EMISSION=vec3(.48,.074,.028)*step(.96,face);
}
"""
	surface.shader=shader
	for p in positions:
		var letter=MeshInstance3D.new()
		letter.mesh=glyph
		letter.material_override=surface
		letter.rotation.y=PI
		letter.scale=Vector3(factor,factor,1.)
		letter.position=Vector3(p[0]+bounds.get_center().x*factor,p[1]-bounds.position.y*factor,p[2])
		add_child(letter)
		var light=OmniLight3D.new()
		light.position=Vector3(p[0],p[1]+.74,p[2]+.12)
		light.light_color=Color("ff4720")
		light.light_energy=2.6
		light.omni_range=3.3
		light.distance_fade_enabled=true
		light.distance_fade_begin=29
		light.distance_fade_length=9
		add_child(light)

func wood_at(at,along_z,slide,width,height,access=0):
	var panel=preload("res://dorm_door.gd").new()
	panel.position=at
	panel.slide=slide
	panel.width=width
	panel.height=height
	panel.along_z=along_z
	panel.access=access
	if along_z:panel.rotation.y=-PI*.5
	add_child(panel)
	timber_doors.append(panel)

func group_for(id):
	return GIRLS if id in Player.GIRLS else BOYS

func restricted_zone(x1,z1,x2,z2,base,high,group):
	privacy_zones.append([AABB(Vector3(minf(x1,x2),base-.12,minf(z1,z2)),Vector3(absf(x2-x1),high,absf(z2-z1))),group])

func required_group(p):
	for zone in privacy_zones:
		if zone[0].has_point(p):return zone[1]
	return 0

func access_notice(group):
	toast="仅限女生进入" if group==GIRLS else "仅限男生进入"
	timer=1.25

func read_campus():
	var f=FileAccess.open("res://data/world.bin",FileAccess.READ)
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/scene.json"))
	var mat=land
	mat.shader=load("res://land.gdshader")
	var img=Image.create_from_data(2112,1656,false,Image.FORMAT_L8,FileAccess.get_file_as_bytes("res://data/shade.bin"))
	img.generate_mipmaps()
	mat.set_shader_parameter("shade",ImageTexture.create_from_image(img))
	for chunk in range(f.get_32()):
		var count=f.get_32()
		var icount=f.get_32()
		var array=[]
		array.resize(Mesh.ARRAY_MAX)
		for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
			var xyz=f.get_buffer(count*12).to_float32_array()
			var vectors=PackedVector3Array()
			vectors.resize(count)
			for j in range(count):
				vectors[j]=Vector3(xyz[3*j],xyz[3*j+1],xyz[3*j+2])
			array[channel]=vectors
		var bytes=f.get_buffer(count*3)
		var colors=PackedColorArray()
		colors.resize(count)
		for j in range(count):
			colors[j]=Color8(bytes[3*j],bytes[3*j+1],bytes[3*j+2])
		array[Mesh.ARRAY_COLOR]=colors
		array[Mesh.ARRAY_INDEX]=f.get_buffer(icount*4).to_int32_array()
		var mesh_chunk=ArrayMesh.new()
		mesh_chunk.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,array)
		if data[8].has(str(chunk)):
			add_desk_rows(mesh_chunk,data[8][str(chunk)])
			continue
		var m=MeshInstance3D.new()
		m.mesh=mesh_chunk
		if chunk==data[10]:
			var steel=StandardMaterial3D.new()
			steel.vertex_color_use_as_albedo=true
			steel.metallic=.47
			steel.roughness=.34
			steel.emission_enabled=true
			steel.emission=Color("252b2d")
			m.material_override=steel
		else:
			m.material_override=mat
		add_child(m)
	layout=data[2]
	trees=data[4]
	rooms=data[5]
	furniture.load_layout(data)
	counters=data[12]
	for entry in data[11]:
		var axis=entry[2]
		var side=entry[3]
		var group=BOYS if side>0 else GIRLS
		wood_at(Vector3(entry[0]-.14*axis,.066,entry[1]),true,-axis*side,1.97,2.59,group)
		restricted_zone(entry[0],entry[4],entry[0]+axis*24,entry[4]+side*axis*entry[5],0,entry[6],group)
		if entry[5]>8:restrooms.append(privacy_zones.back()[0])
	for room in rooms:
		var base=room[4]*3.6+.06
		if room[5] in ["教室","小教室","高三八班","高三九班"]:
			for d in room[6]:
				wood_at(Vector3(d[0],base,room[3]+.134),false,1 if d[0]<(room[0]+room[2])*.5 else -1,1.45,2.36)
		if room[5] in ["男卫生间","女卫生间","卫生间"]:
			var group=int(room[7]) if room[5]=="卫生间" else (GIRLS if room[5]=="女卫生间" else BOYS)
			restricted_zone(room[0],room[1],room[2],room[3],base,3.6,group)
			restrooms.append(privacy_zones.back()[0])
			if room[5]!="卫生间":
				wood_at(Vector3(room[0]-.185,base,room[6][0][1]),true,1 if group==BOYS else -1,1.77,2.46,group)
		if room[5]=="八人间":
			var wood=preload("res://dorm_door.gd").new()
			var facing=room[7]
			var edge=room[1] if facing>0 else room[3]
			wood.position=Vector3((room[0]+room[2])*.5,room[4]*3.6+.06,edge-facing*.157)
			wood.slide=facing
			add_child(wood)
			dorm_doors.append(wood)
		if room[5]=="年级办公室" and int(room[3]) in [31,2]:
			var panel=preload("res://office_door.gd").new()
			panel.position=Vector3(room[6][0][0],base,room[3]+.154)
			add_child(panel)
			office_doors.append(panel)
		if room[5]=="教师办公室":
			var door=preload("res://office_door.gd").new()
			var approach=room[6][0]
			var side=signf(approach[2]-approach[0])
			door.position=Vector3((approach[0]+approach[2])*.5+side*.084,room[4]*3.6+.06,approach[1])
			door.rotation.y=PI*.5
			add_child(door)
			office_doors.append(door)
	add_glazing(data[6])
	add_win_letters(data[9])
	var walls=StaticBody3D.new()
	add_child(walls)
	var ramp=CollisionShape3D.new()
	var hull=ConvexPolygonShape3D.new()
	var points=PackedVector3Array()
	for i in range(26):
		var y=.09+.45*sin(i*PI/25)+.35*i/25.0
		for x in [40.3,43.7]:points.append(Vector3(x,y,-26.5-i*.69))
	for x in [40.3,43.7]:
		points.append(Vector3(x,-.2,-25.3))
		points.append(Vector3(x,-.2,-44))
		points.append(Vector3(x,.034,-25.5))
	hull.points=points
	ramp.shape=hull
	walls.add_child(ramp)
	for v in data[0]:
		var n=CollisionShape3D.new()
		n.shape=BoxShape3D.new()
		n.shape.size=Vector3(v[3],v[4],v[5])
		walls.add_child(n)
		n.position=Vector3(v[0],v[1],v[2])
	round_beds=data[7]
	for bed in round_beds:
		var curb=CollisionShape3D.new()
		curb.shape=CylinderShape3D.new()
		curb.shape.radius=bed[2]
		curb.shape.height=bed[3]
		curb.position=Vector3(bed[0],bed[3]*.5,bed[1])
		walls.add_child(curb)
	# The same slope primitive serves the office steps, both academic buildings and north drive.
	for r in data[3]:
		var flight=CollisionShape3D.new()
		var mesh=ConvexPolygonShape3D.new()
		var pts=PackedVector3Array()
		for dx in [-r[1]*.5,r[1]*.5]:
			for dy in [-.30,.0]:
				var along_x=r.size()>6 and r[6]
				for i in 2:
					var across=r[0]+dx
					var along=r[2+i]
					# The north drive is solid down to the ground at both exposed edges.
					var height=r[4+i]+dy
					if r.size()>7 and r[7] and dy<0:height=-.12
					pts.append(Vector3(along,height,across) if along_x else Vector3(across,height,along))
		mesh.points=pts
		flight.shape=mesh
		walls.add_child(flight)
	for v in data[1]:
		var label=Label3D.new()
		label.font=font if v[7]==0 else kai
		label.font_size=100
		label.pixel_size=v[4]/100
		label.text=v[3]
		label.outline_size=2 if v[7] else 0
		label.outline_modulate=Color(v[5])
		label.modulate=Color(v[5])
		label.double_sided=false
		label.alpha_cut=Label3D.ALPHA_CUT_DISCARD
		label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		label.visibility_range_end=132
		add_child(label)
		label.position=Vector3(v[0],v[1],v[2])
		label.rotation_degrees.y=v[6]
		if v.size()>8 and v[8]=="honour":
			var portrait=Sprite3D.new()
			portrait.texture=preload("res://honour.png")
			var size=portrait.texture.get_size()
			portrait.pixel_size=min(1.21/size.x,2.41/size.y)
			portrait.position=label.position+Vector3(0,.416,-.018)
			portrait.double_sided=false
			portrait.transparent=false
			portrait.visibility_range_end=132
			add_child(portrait)

func spring():
	for spot in [Vector3(98,3,64),Vector3(98,3,70),Vector3(-82,3.4,-29),Vector3(-83,3.4,-47),Vector3(-94,3.5,-38),Vector3(-71,3.5,-38)]:
		var bulb=OmniLight3D.new()
		bulb.position=spot
		bulb.omni_range=5.5 if spot.x>0 else 9.0
		bulb.light_color=Color("fff2d3")
		bulb.light_energy=.414
		bulb.distance_fade_enabled=true
		bulb.distance_fade_begin=28
		bulb.distance_fade_length=8
		add_child(bulb)
func daylight():
	var we=WorldEnvironment.new()
	we.environment=env
	add_child(we)
	add_child(sun)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=96
	if handheld:
		sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance=72
	sun.shadow_bias=.034
	sun.shadow_normal_bias=1.13
	sun.light_angular_distance=.55
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var s=Shader.new()
	s.code="""
shader_type sky;
uniform vec3 high : source_color = vec3(0.16,0.55,0.86);
uniform vec3 low : source_color = vec3(0.81,0.93,1.0);
uniform vec3 puff : source_color = vec3(1.0);
float hsh(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7))) * 43758.5453123);}
float val(vec2 p){
 vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(hsh(i),hsh(i+vec2(1.,0.)),f.x),mix(hsh(i+vec2(0.,1.)),hsh(i+vec2(1.)),f.x),f.y);
}
void sky(){
 vec3 d=EYEDIR;
 vec2 p=d.xz/(max(d.y,0.)+.085)*1.55;
 float n=val(p)*.61+val(p*2.4)*.24+val(p*5.)*.1+val(p*11.)*.05;
 float cloud=smoothstep(.538,.572,n)*smoothstep(.015,.17,d.y);
 vec3 plain=mix(low,high,pow(max(d.y,0.),.66));
 vec3 edge=puff*mix(vec3(.80,.87,.95),vec3(1.),smoothstep(.545,.632,n));
 COLOR=mix(plain,edge,cloud*.95);
}
"""
	var sm=ShaderMaterial.new()
	sm.shader=s
	env.sky.sky_material=sm
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled=true
	env.fog_density=.00225
	env.fog_sky_affect=0.0
	set_sun()
func set_sun():
	sun.rotation_degrees=Vector3(-22 if evening else -48,55 if evening else -36,0)
	sun.light_color=Color("ffb873" if evening else "fff0d8")
	sun.light_energy=.474 if evening else .404
	env.ambient_light_color=Color("c6bce0" if evening else "e3edff")
	env.ambient_light_energy=.54 if evening else .635
	land.set_shader_parameter("sunset",1.0 if evening else 0.0)
	env.fog_light_color=Color("ffd6ae" if evening else "c4def3")
	var m=env.sky.sky_material
	m.set_shader_parameter("high",Color("585999" if evening else "197ad1"))
	m.set_shader_parameter("low",Color("ffc79d" if evening else "c4eafb"))
	m.set_shader_parameter("puff",Color("ffdfbc" if evening else "fffdf5"))
# Indexed by the saved player ID, independently of display order.
# Each person has a fixed route, so filtering never moves anyone else.
const ROUTES=[
	["南门广场",-15,99,15,99],
	["揽月楼前",-46,41,-7,41],
	["腾飞楼前",21,13,51,13],
	["湖心亭东侧",59,-54,59,-18],
	["运动场",-164,-76,-164,-24],
	["办公楼东侧",28,99,31,73],
	["办公楼北侧",6,36,38,36],
	["求真楼前",-64,88.9,-64,72.3],
	["西餐厅前",-82,-14,-104,-14],
	["篮球场南侧",-87,-61,-72,-61],
	["腾飞楼西侧",-42,11,-12,11],
	["笃行楼内院",68,73,87,73],
	["博闻楼前",-26,-14,23,-14],
	["宿舍区",5,-94.27,51,-94.27],
	["东餐厅附近",63,-56,63,-26],
	["揽月楼东侧",14,41,44,41],
	["腾飞楼前",-6,13,16,13],
	["揽月楼东侧",39,38,51,38],
	["揽月楼前",-25,39,-8,39],
	["湖心亭东侧",61,-51,61,-22],
	["南门广场",-14,97,14,97],
	["运动场",-162,-74,-162,-26],
	["腾飞楼前",22,11,49,11],
	["办公楼北侧",7,34,36,34],
	["揽月楼前",3,38,23,38],
	["揽月楼前",10,39,34,39],
	["腾飞楼前",3,9,27,9],
	["揽月楼前",-36,38,-11,38],
	["教学区",60,15,60,32]
]
const LEGACY_ROSTER_FILE="user://npc_roster.json"
const PREVIOUS_ROSTER="user://npc_roster_v2.json"
const V3_ROSTER="user://npc_roster_v3.json"
const ROSTER_FILE="user://npc_roster_v4.json"
var npc_ids=[]
func load_roster():
	npc_ids=Player.ORDER.duplicate()
	if testing:return
	var raw=""
	var v3=false
	var legacy=false
	var previous=false
	if OS.has_feature("web"):
		raw=JavaScriptBridge.eval("window.readRoster()",true)
		if raw=="":
			raw=JavaScriptBridge.eval("window.readV3Roster()",true)
			v3=raw!=""
		if raw=="":
			previous=true
			raw=JavaScriptBridge.eval("window.readPreviousRoster()",true)
		if raw=="":
			legacy=true
			raw=JavaScriptBridge.eval("window.readLegacyRoster()",true)
	elif FileAccess.file_exists(ROSTER_FILE):
		raw=FileAccess.get_file_as_string(ROSTER_FILE)
	elif FileAccess.file_exists(V3_ROSTER):
		v3=true
		raw=FileAccess.get_file_as_string(V3_ROSTER)
	elif FileAccess.file_exists(PREVIOUS_ROSTER):
		previous=true
		raw=FileAccess.get_file_as_string(PREVIOUS_ROSTER)
	elif FileAccess.file_exists(LEGACY_ROSTER_FILE):
		legacy=true
		raw=FileAccess.get_file_as_string(LEGACY_ROSTER_FILE)
	if not raw is String or raw=="":return
	var saved=JSON.parse_string(raw)
	if not saved is Array:return
	var valid=[]
	for id in saved:
		if typeof(id) not in [TYPE_INT,TYPE_FLOAT] or id!=int(id):return
		if int(id) in Player.ORDER and not valid.has(int(id)):valid.append(int(id))
	# Preserve custom selections. Only an old full list opts in to new arrivals.
	if legacy and valid.size()==15 and not valid.has(15) and not valid.has(16):return
	if previous and valid.size()==17 and not valid.has(17):return
	if previous and valid.size()==18 and not valid.has(18):return
	if v3 and valid.size()==19 and valid.all(func(id):return id<19):return
	npc_ids=valid

func set_roster(ids):
	npc_ids=ids.duplicate()
	sync_students()
	if testing:return true
	var data=JSON.stringify(npc_ids)
	if OS.has_feature("web"):
		return JavaScriptBridge.eval("window.writeRoster("+data+")",true)
	var file=FileAccess.open(ROSTER_FILE,FileAccess.WRITE)
	if not file:return false
	file.store_string(data)
	file.flush()
	var saved=file.get_error()==OK
	file.close()
	return saved

func sync_students():
	var active=[]
	for id in Player.ORDER:
		if id!=avatar.index and (npc_ids.has(id) or school!=null):active.append(id)
	for route in students.duplicate():
		var actor=route[0]
		if actor.index in active:
			active.erase(actor.index)
		else:
			students.erase(route)
			remove_child(actor)
			actor.queue_free()
	for id in active:
		var r=ROUTES[id]
		var src=Vector3(r[1],.055,r[2])
		var dst=Vector3(r[3],.055,r[4])
		var actor=Player.new()
		actor.index=id
		actor.visible=false
		add_child(actor)
		var tag=Label3D.new()
		tag.font=font
		tag.text=Player.NAMES[id]
		tag.font_size=52
		tag.outline_size=12
		tag.modulate=Color("fff9e8")
		tag.outline_modulate=Color("112d41")
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		tag.position.y=2.16
		tag.double_sided=true
		tag.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		actor.add_child(tag)
		var length=src.distance_to(dst)
		var offset=length*(.5 if id==0 else fposmod(id*.618+.23,1.))
		students.append([actor,src,dst,length,offset,tag])


func load_player():
	var raw=""
	if not testing:
		if OS.has_feature("web"):
			raw=str(JavaScriptBridge.eval("window.readPlayer()",true))
		elif FileAccess.file_exists("user://player.txt"):
			raw=FileAccess.get_file_as_string("user://player.txt")
	if raw.is_valid_int() and int(raw)>=0 and int(raw)<Player.NAMES.size():return int(raw)
	return Player.ORIGINAL

func load_sensitivity():
	var raw=""
	if not testing:
		if IS_WEB:
			raw=str(JavaScriptBridge.eval("window.readSens()",true))
		elif FileAccess.file_exists(SENS_FILE):
			raw=FileAccess.get_file_as_string(SENS_FILE)
	if raw.is_valid_float():return clampf(snappedf(raw.to_float(),Overlay.SENS_STEP),Overlay.SENS_MIN,Overlay.SENS_MAX)
	return 1.0

func save_sensitivity():
	if testing:return
	if IS_WEB:
		JavaScriptBridge.eval("window.writeSens("+str(mouse_sens)+")",true)
	else:
		var f=FileAccess.open(SENS_FILE,FileAccess.WRITE)
		if f:f.store_string("%.2f"%mouse_sens)

func set_sensitivity(v):
	var next=clampf(snappedf(v,Overlay.SENS_STEP),Overlay.SENS_MIN,Overlay.SENS_MAX)
	if is_equal_approx(next,mouse_sens):return
	mouse_sens=next
	save_sensitivity()

func change_player(i):
	furniture.stand(self)
	var restriction=required_group(body.position)
	if restriction!=0 and restriction!=group_for(i):
		toast="请离开后切换角色"
		timer=1.8
		return false
	if i==avatar.index:return true
	var old=avatar
	avatar=Player.new()
	avatar.index=i
	avatar.rotation=old.rotation
	avatar.visible=old.visible
	avatar.phase=old.phase
	avatar.blend=old.blend
	body.remove_child(old)
	old.queue_free()
	body.add_child(avatar)
	sync_students()
	if not testing and not school:
		if OS.has_feature("web"):
			JavaScriptBridge.eval("window.writePlayer("+str(i)+")",true)
		else:
			var file=FileAccess.open("user://player.txt",FileAccess.WRITE)
			if file:file.store_string(str(i))
	return true

func load_stamps():
	if not testing and FileAccess.file_exists("user://tour.save"):
		var data=JSON.parse_string(FileAccess.get_file_as_string("user://tour.save"))
		if data is Array:
			for n in data:
				if int(n)>=0 and int(n)<sites.size() and not visited.has(int(n)):visited.append(int(n))
func sound(i):
	if not muted and not testing:
		sounds[i].pitch_scale=randf_range(.92,1.07)
		sounds[i].play()
func stamp():
	if nearest<0:return
	if not visited.has(nearest):
		visited.append(nearest)
		if not testing:
			var f=FileAccess.open("user://tour.save",FileAccess.WRITE)
			if f:f.store_string(JSON.stringify(visited))
		toast="已收集  ·  "+sites[nearest][0] if visited.size()<sites.size() else "实高纪念册已集齐！"
		timer=2.6
		sound(1)
func clear_sprint():
	last_w_down=-1
	sprinting=false

func travel(i):
	furniture.stand(self)
	clear_sprint()
	var p=sites[i] if i<sites.size() else lookouts[i-sites.size()]
	body.position=Vector3(p[1],.085,p[2])
	body.velocity=Vector3.ZERO
	yaw=deg_to_rad(p[3])
	avatar.rotation.y=yaw
	pitch=-.035 if i==0 else -.16
	if i in [1,2,3,5]:pitch=.029
	if i==5:pitch=.016
	if i==13 or i==12:pitch=-.038
	if i>=sites.size():pitch=p[4]
	if i==6:pitch=-.13
	if i==0 and not first:distance=max(5.75,distance)
	timer=0
	camera_pos()
func menu(pause_now,show_map=false):
	clear_sprint()
	clear_touch()
	sens_drag=false
	paused=pause_now
	map_on=show_map
	if not paused and not map_on:started=true
	if show_map:map_choice=clampi(current,0,sites.size()-1)
	for a in sounds:a.stream_paused=paused or map_on
	sync_mouse_mode()

var handheld=OS.has_feature("android") or OS.has_feature("ios") or OS.get_cmdline_user_args().has("touch")
var IS_WEB=OS.has_feature("web")
const LOOK_SENS=.0024
var fingers={}
var move_pad=Vector2(300,526)
var stick=Vector2.ZERO
var jump_at=Vector2(887,537)
# True while Alt temporarily hands the cursor back to the HUD.
var alt_free=false
var focused=true

func clear_touch():
	fingers.clear()
	stick=Vector2.ZERO

func web_pointer_locked():
	return JavaScriptBridge.eval("document.pointerLockElement===document.getElementById('game')",true)==true

func mouse_captured():
	if IS_WEB:return web_pointer_locked()
	return Input.mouse_mode==Input.MOUSE_MODE_CAPTURED

func wants_capture():
	if testing or handheld or not focused:return false
	return not (alt_free or available!="" or paused or map_on or picker.visible)

func sync_mouse_mode(gesture=false):
	if testing or handheld:return
	var want=wants_capture()
	if not IS_WEB:
		var mode=Input.MOUSE_MODE_CAPTURED if want else Input.MOUSE_MODE_VISIBLE
		if Input.mouse_mode!=mode:Input.mouse_mode=mode
		return
	# Browsers only grant pointer lock from inside a fresh user gesture.
	if not want:
		if Input.mouse_mode!=Input.MOUSE_MODE_VISIBLE:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	elif gesture and not web_pointer_locked():
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func touch_input(e):
	if e is InputEventScreenTouch:
		if not e.pressed:
			if fingers.get(e.index)=="move":stick=Vector2.ZERO
			if fingers.get(e.index)=="sens":sens_drag=false
			fingers.erase(e.index)
			return
		if paused or map_on or picker.visible:
			if not home and not (school and (school.picking or school.sleeping or school.timetable)) and paused and not map_on and not picker.visible and Overlay.SENS_TOUCH.has_point(e.position):
				fingers[e.index]="sens"
				sens_drag=true
				set_sensitivity(Overlay.sens_at(e.position.x))
				return
			tap(e.position)
			return
		if e.position.distance_to(move_pad)<145:
			fingers[e.index]="move"
			started=true
		elif e.position.distance_to(jump_at)<56:
			started=true
			if body.is_on_floor() and not (school and (school.life.exhausted or school.director.until>school.minute)):body.velocity.y=7.2
			return
		elif hud.button_key(e.position)!=KEY_NONE:
			tap(e.position)
			return
		elif e.position.x>555:
			fingers[e.index]="look"
			started=true
	if fingers.get(e.index)=="move":
		stick=((e.position-move_pad)/100.).limit_length()
		if stick.length()<.12:stick=Vector2.ZERO
	elif fingers.get(e.index)=="look" and e is InputEventScreenDrag:
		yaw-=e.relative.x*.0048*mouse_sens
		pitch=clampf(pitch-e.relative.y*.004*mouse_sens,-1.05,.79)
	elif fingers.get(e.index)=="sens" and e is InputEventScreenDrag:
		set_sensitivity(Overlay.sens_at(e.position.x))

func tap(at):
	var click=InputEventMouseButton.new()
	click.position=at
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	handle_action(click)

func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and handheld:
		var back=InputEventKey.new()
		back.pressed=true
		back.keycode=KEY_ESCAPE
		if available!="":update_input(back)
		else:handle_action(back)
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused=false
		alt_free=false
		clear_touch()
		sync_mouse_mode()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not testing:
		if school and not paused and not map_on:menu(true)
		clear_sprint()
		started=false
	if what==NOTIFICATION_APPLICATION_FOCUS_IN:
		focused=true
		sync_mouse_mode()

func _input(e):
	if testing:return
	if available!="":
		var pick=(e is InputEventKey and e.pressed and not e.echo) or (e is InputEventMouseButton and e.pressed)
		update_input(e)
		if available=="":sync_mouse_mode(pick)
		return
	if handheld and (e is InputEventScreenTouch or e is InputEventScreenDrag):
		touch_input(e)
		return
	if handheld and e is InputEventMouseButton and e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:sens_drag=false
	if e is InputEventKey and (e.keycode==KEY_ALT or e.physical_keycode==KEY_ALT):
		alt_free=e.pressed
		sync_mouse_mode()
		return
	if e is InputEventMouseMotion:
		if home and not picker.visible:
			var hover=hud.button_key(e.position)
			if hover in [KEY_1,KEY_2]:home_choice=hover-KEY_1
			return
		if mouse_captured():
			var sens=LOOK_SENS*mouse_sens
			if furniture.active:
				furniture.angle=clampf(furniture.angle-e.relative.x*sens,-.35,.35)
				furniture.look=clampf(furniture.look+e.relative.y*sens,-.24,.24)
				return
			yaw-=e.relative.x*sens
			pitch=clampf(pitch-e.relative.y*sens,-1.05,.79)
		elif paused and not map_on and sens_drag and (e.button_mask&MOUSE_BUTTON_MASK_LEFT)!=0:
			set_sensitivity(Overlay.sens_at(e.position.x))
		return
	if e is InputEventMouseButton and mouse_captured():
		if e.pressed and e.button_index==MOUSE_BUTTON_LEFT:use_restroom()
		if e.pressed and e.button_index==MOUSE_BUTTON_WHEEL_UP:distance=clampf(distance-.42,3.2,8.4)
		elif e.pressed and e.button_index==MOUSE_BUTTON_WHEEL_DOWN:distance=clampf(distance+.42,3.2,8.4)
		return
	var gesture=(e is InputEventKey and e.pressed and not e.echo) or (e is InputEventMouseButton and e.pressed)
	handle_action(e)
	sync_mouse_mode(gesture)

func handle_action(e):
	var key=KEY_NONE
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		key=picker.hit(e.position) if picker.visible else hud.button_key(e.position)
		if key==KEY_NONE:return
		if map_on and key==KEY_ENTER:map_choice=hud.destination(e.position)
	elif e is InputEventKey and not e.echo:
		key=e.physical_keycode if e.physical_keycode!=0 else e.keycode
		if not e.pressed:
			if key==KEY_W:sprinting=false
			return
	else:return
	if picker.visible:
		picker.respond(key)
		return
	if home:
		home_input(key)
		return
	if school and school.life.home_seconds>0:return
	if paused and not map_on and key==KEY_HOME:
		show_home()
		return
	if wash_left>0 and key not in [KEY_ESCAPE,KEY_H]:return
	if key==KEY_E and in_restroom():
		use_restroom()
		return
	if school and school.life.input(self,key):return
	if school and not paused:
		if school.life.dozing and key in [KEY_E,KEY_F,KEY_SPACE,KEY_J]:return
		if school.director.until>school.minute and key in [KEY_E,KEY_F,KEY_SPACE,KEY_L]:return
		if school.life.exhausted and key==KEY_SPACE:return
	if school and not paused and not map_on:
		if school.food.dining:
			if key==KEY_E:school.food.leave(self)
			if key in [KEY_E,KEY_F,KEY_SPACE]:return
		elif key==KEY_E and school.title() in school.BREAKS and not furniture.active:
			var counter=school.food.counter(body.position)
			if not counter.is_empty():
				school.food.order(self,counter)
				return
	if school and not paused and not map_on and school.exercise():
		if key==KEY_E:
			if school.life.fatigue>=80:return
			furniture.stand(self)
			school.group.joined=true
			clear_sprint()
			return
		if school.group.joined and key in [KEY_F,KEY_SPACE]:return
	if furniture_input(key):return
	if school and school_input(key):return
	if key in [KEY_C,KEY_N] and not map_on:
		picker.open(key==KEY_N)
		return
	if key==Overlay.SENS_DOWN:set_sensitivity(mouse_sens-Overlay.SENS_STEP)
	elif key==Overlay.SENS_UP:set_sensitivity(mouse_sens+Overlay.SENS_STEP)
	elif key==Overlay.SENS_DRAG:
		sens_drag=true
		set_sensitivity(Overlay.sens_at(e.position.x))
	match key:
		KEY_H:
			menu(not paused)
			return
		KEY_ESCAPE:
			menu(false if map_on else not paused)
			return
		KEY_ENTER,KEY_KP_ENTER:
			if map_on:travel(map_choice)
			menu(false)
			return
		KEY_F11:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
			return
		KEY_Q:
			if paused:get_tree().quit()
			return
	if paused:
		if key==KEY_R:menu(false)
		elif key in [KEY_LEFT,KEY_MINUS,KEY_KP_SUBTRACT]:set_sensitivity(mouse_sens-Overlay.SENS_STEP)
		elif key in [KEY_RIGHT,KEY_EQUAL,KEY_KP_ADD]:set_sensitivity(mouse_sens+Overlay.SENS_STEP)
		elif key not in [KEY_M,KEY_V,KEY_T,KEY_B]:return
	if key==KEY_M:
		menu(false,not map_on)
		return
	if map_on:
		var total=sites.size()+lookouts.size()
		match key:
			KEY_UP:map_choice=posmod(map_choice-1,total)
			KEY_DOWN:map_choice=(map_choice+1)%total
			KEY_LEFT:map_choice=sites.size()
			KEY_RIGHT:map_choice=0
		return
	if not started and key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		started=true
	match key:
		KEY_W:
			var now=Time.get_ticks_msec()
			sprinting=last_w_down>=0 and now-last_w_down<=W_TAP_MS
			last_w_down=-1 if sprinting else now
		KEY_V:first=not first
		KEY_TAB:clean=not clean
		KEY_T:
			evening=not evening
			set_sun()
		KEY_B:muted=not muted
		KEY_R:travel(0)
		KEY_E:stamp()
		KEY_SPACE:
			if body.is_on_floor() and not (school and (school.life.exhausted or school.director.until>school.minute)):body.velocity.y=7.2


func pressed(key):return float(Input.is_physical_key_pressed(key))
func _physics_process(dt):
	if available!="":return
	if map_on or paused:return
	if testing and not simulate:return
	if wash_left>0:
		wash_left=maxf(0.,wash_left-dt)
		if wash_left<=0:
			toast="已如厕，洗好了手"
			timer=2.
		return
	elapsed+=dt
	land.set_shader_parameter("campus_time",elapsed)
	front_gate.advance(dt,body.position)
	east_gate.advance(dt,body.position)
	for door in office_doors:door.advance(dt,door_visitor(door))
	for door in dorm_doors:door.advance(dt,body.position)
	var group=group_for(avatar.index)
	for door in timber_doors:
		door.advance(dt,door_visitor(door),group)
		if door.access and door.access!=group:
			var d=body.position-door.closed_at
			if absf(d.y)<1.8 and absf(d.x)<.82 and absf(d.z)<door.width*.5:access_notice(door.access)
	if school:
		school.director.watch(self,dt)
		school.life.watch(self,dt)
		if school.life.visit<=0:school.food.assist(self,dt)
		if school.food.dining:
			school.food.player(self,dt)
			return
		if school.group.joined:
			school.group.follow(self,dt)
			return
		if school.sleeping:return
		if school.director.until>school.minute or ((school.life.choosing or school.life.calming) and not furniture.active):
			body.velocity=Vector3.ZERO
			avatar.animate(dt,0.,false)
			camera_pos()
			return
	if furniture.active:
		furniture.pose(self,dt)
		return
	furniture.nearby(body.position)
	yaw+=dt*2.0*(pressed(KEY_LEFT)-pressed(KEY_RIGHT))
	pitch=clamp(pitch+dt*1.29*(pressed(KEY_UP)-pressed(KEY_DOWN)),-1.05,.79)
	var axis=Vector3(pressed(KEY_D)-pressed(KEY_A),0,pressed(KEY_S)-pressed(KEY_W)).normalized()
	if stick.length()>.1:axis=Vector3(stick.x,0,stick.y).normalized()
	if testing:axis=test_axis
	var v=axis.rotated(Vector3.UP,yaw)
	var speed=8.55 if testing or stick.length()>.86 or pressed(KEY_SHIFT)>0 or (sprinting and axis.z<0) else 4.48
	if school and school.life.fatigue>=80:
		clear_sprint()
		speed=2.1
		if school.life.exhausted:
			speed=0.
			body.velocity.x=0.
			body.velocity.z=0.
	body.velocity.x=move_toward(body.velocity.x,v.x*speed,dt*35)
	body.velocity.z=move_toward(body.velocity.z,v.z*speed,dt*35)
	body.velocity.y=max(-24.,body.velocity.y-21*dt)
	var before=body.position
	body.move_and_slide()
	# Also protect open dorm wash areas and recently opened doors after a cast change.
	var restriction=required_group(body.position)
	if restriction!=0 and restriction!=group:
		body.position=before
		body.velocity=Vector3.ZERO
		access_notice(restriction)
	if school and school.outbound(before,body.position):
		if school.leave_pass:
			school.clear_pass()
			school.life.away=true
			toast="已交假条，请从南大门出校"
		else:
			body.position=before
			body.velocity.x=0.
			toast="出二门须到揽月楼年级办公室申请假条"
		timer=2.4
	if school and school.life.away:
		if before.x<37.6 and body.position.x>=37.6 and absf(body.position.z-66.525)<3.:
			school.life.away=false
		elif before.z<=114.9 and body.position.z>114.9 and absf(body.position.x)<21:
			school.life.depart(self)
			return
	if body.position.y< -3:
		if school:
			body.position=school.spawn
			body.velocity=Vector3.ZERO
		else:travel(0)
	var move=Vector2(body.velocity.x,body.velocity.z).length()
	if school and (school.food.donor>=0 or school.life.visit>0) and v.length()<.01:
		var dir=school.food.approach if school.food.donor>=0 else school.life.visit_dir
		avatar.rotation.y=lerp_angle(avatar.rotation.y,atan2(-dir.x,-dir.z),dt*9)
	if v.length()>.01:avatar.rotation.y=lerp_angle(avatar.rotation.y,atan2(-v.x,-v.z),dt*13)
	avatar.animate(dt,move,not body.is_on_floor())
	if school:school.pose(avatar)
	foot+=move*dt
	if foot>1.65 and body.is_on_floor():
		foot=0
		sound(0)
	if randf()<dt*.13:sound(2)
	camera_pos()
func camera_pos():
	var focus=body.position+Vector3(0,1.94,0)
	var dir=Basis.from_euler(Vector3(pitch,yaw,0)).z
	var l=distance
	if school and school.office(body.position):l=1.
	if body.position.x>69 and body.position.x<115 and body.position.z> -61 and body.position.z< -21:
		l=minf(l,4.15)
	if not first and is_inside_tree() and body.position.z<122:
		var query=PhysicsRayQueryParameters3D.create(focus,focus+dir*(l+.18),1)
		var result=get_world_3d().direct_space_state.intersect_ray(query)
		if not result.is_empty():l=max(.08,focus.distance_to(result.position)-.42)
	avatar.visible=not first and l>2.95
	if not avatar.visible:
		camera.position=body.position+Vector3.UP*1.58
		camera.rotation=Vector3(pitch,yaw,0)
	else:
		camera.position=focus+dir*l
		camera.rotation=Vector3(pitch+.088-min(.16,max(0.,5.35-l)*.058),yaw,0)
func tune_resolution(dt):
	if paused or map_on or picker.visible:return
	perf_time+=dt
	perf_frames+=1
	if perf_time<1.25:return
	var fps=perf_frames/perf_time
	perf_time=0.0
	perf_frames=0
	var target=clampf(screen_hz,60.,120.)
	var vp=get_viewport()
	var scale=vp.scaling_3d_scale
	if fps<target*.875:
		scale=maxf(.65,scale-.08)
		perf_hold=8.0
	elif fps>target*.98 and perf_hold<=0.:
		scale=minf(1.0,scale+.03)
	perf_hold=maxf(0.,perf_hold-1.25)
	if not is_equal_approx(scale,vp.scaling_3d_scale):vp.scaling_3d_scale=scale

func _process(dt):
	if available!="":return
	if home:
		if not picker.visible:
			home_time+=dt
			home_camera()
			hud.queue_redraw()
		return
	if handheld:tune_resolution(dt)
	# Browsers grant and drop pointer lock on their own; mirror the real state.
	if IS_WEB and not testing and not handheld:
		var locked=web_pointer_locked()
		if locked and wants_capture():
			if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		elif locked or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if school and school.life.home_seconds>0:
		school.life.return_home(self,dt)
		hud.queue_redraw()
		return
	if school and not (map_on or paused) and wash_left<=0:advance_school(dt)
	if not (map_on or paused):
		timer=max(0.,timer-dt)
		var best=10000.
		nearest=-1
		for i in range(sites.size()):
			var p=markers[i]
			var d=Vector2(body.position.x-p.position.x,body.position.z-p.position.z).length()
			if d<best:
				current=i
				best=d
			if d<5.7 and body.position.y<2.5:nearest=i
			p.visible=not school and not clean and not visited.has(i) and d<39 and not (i==0 and body.position.z>121)
			p.position.y=1.28+.12*sin(3*elapsed+i)
			p.rotation.y=elapsed*1.77
		for p in students:
			var t=fposmod(elapsed*1.43+p[4],2*p[3])
			var back=t>=p[3]
			var ratio=1-abs(1-t/p[3])
			p[0].position=p[1].lerp(p[2],ratio)
			var d=p[1]-p[2] if back else p[2]-p[1]
			p[0].rotation.y=atan2(-d.x,-d.z)
			if school and p[0].index in Player.SUBJECTS:
				if p[0].index==27 and school.life.visit>0:
					school.life.mentor(p[0],self,dt)
					p[5].visible=not clean
					p[5].pixel_size=.0024
					continue
				school.lessons_today.display(p[0],dt)
				p[5].visible=not clean and p[0].position.distance_to(body.position)<11 and absf(body.position.y-3.66)<1.6 and body.position.x>10.5
				p[5].pixel_size=.0022
				continue
			var on_duty=school and p[0].index in school.staff
			if school and not on_duty:school.group.student(p[0],self,dt)
			if on_duty:
				school.staff[p[0].index].display(p[0],dt)
				if p[0].index==23:
					school.director.display(p[0])
					if school.minute>=1350 and school.staff[23].speed==0.:
						p[0].limbs[0][2].rotation.x=2.3
						p[0].limbs[0][3].rotation.x=.35
					if school.life.dozing:
						var reach=clampf(2.-school.life.wake_timer,0.,1.)
						p[0].torso.rotation.x=-.29*reach
						p[0].limbs[0][2].rotation.x=1.42*reach
						p[0].limbs[0][3].rotation.x=.36*reach
			p[0].visible=p[0].position.distance_to(body.position)>(.65 if on_duty else .88) and p[0].position.distance_to(body.position)<88
			if p[0].visible:
				if not school:
					p[0].rotation.x=0.
					p[0].animate(dt,2.22,false)
				var dist=camera.global_position.distance_to(p[0].global_position)
				var tag=p[5]
				tag.visible=not clean and dist<32.
				if school and tag.visible:
					var same_level=absf(body.position.y-p[0].position.y)<2.3
					if on_duty:
						tag.visible=same_level and dist<10 and (not school.staff[p[0].index].at_desk or school.office(body.position))
					else:
						tag.visible=not school.exercise() and same_level and dist<6.5 and body.position.z<31 and body.position.z>21 and (body.position.x<10.5)==(p[0].position.x<10.5)
				if school and school.minute>=1350 and p[0].index in school.group.mates:tag.visible=not clean and school.in_bedroom(body.position)
				if school and p[0].index==school.food.donor:tag.visible=not clean
				if tag.visible:
					tag.pixel_size=clampf(dist*.00059,.002,.013)
					tag.position.y=2.04+tag.pixel_size*34.
	# Redrawing the 2D HUD at 30 Hz leaves more CPU time for the 3D scene on phones.
	hud_clock+=1
	if not handheld or hud_clock%2==0:hud.queue_redraw()
var simulate=false
var test_axis=Vector3.ZERO
func walk_to(x,z):
	for frame in range(620):
		var offset=Vector3(x-body.position.x,0,z-body.position.z)
		if offset.length()<.086:break
		test_axis=offset.normalized()*min(.63,offset.length()*1.47)
		await get_tree().physics_frame
	test_axis=Vector3.ZERO
	for frame in range(10):await get_tree().physics_frame
	var ok=Vector2(x-body.position.x,z-body.position.z).length()<.22
	if not ok:print("BLOCKED ",body.position," -> ",x,",",z)
	return ok

func check_switchback(name_label,across,entrance,landing,half_width,along_x,floors=5):
	# Walk up and back down with actual player movement. Visit each storey and half-landing.
	yaw=0.
	test_axis=Vector3.ZERO
	body.velocity=Vector3.ZERO
	body.position=Vector3(entrance,.096,across-half_width) if along_x else Vector3(across-half_width,.096,entrance)
	for frame in 4:await get_tree().physics_frame
	for direction in [1,-1]:
		for j in range(floors-1):
			var level=j if direction==1 else floors-1-j
			var side=half_width*direction
			for target in [[across-side,entrance,level],[across-side,landing,level+direction*.5],[across+side,landing,level+direction*.5],[across+side,entrance,level+direction]]:
				var ok=await walk_to(target[1],target[0]) if along_x else await walk_to(target[0],target[1])
				if not ok or abs(body.position.y-(target[2]*3.6+.06))>.15:
					print("BAD STAIR ",name_label," ",target," ",body.position)
					return false
			print(name_label," FLOOR ",level+direction+1," ",body.position)
	return true

func check_teaching(name_label,z,axis,floors):
	# Walk from the road into the new stair west of the hall, then test every storey.
	var ok=true
	if not await check_route([[-10.5,z+11],[-10.5,z+5.97],[-10.5,z+4],[-10.5,z+5.97]]):ok=false
	if not await check_switchback(name_label+" HALL WEST",-9,z+5.97,z-3.93,1.5,false,floors):ok=false
	for side in [-1,1]:
		if not await check_switchback(name_label+str(side),axis*side,z+5.97,z-3.93,1.4,false,floors):ok=false
	for j in range(floors):
		var h=3.6*j+.06
		body.position=Vector3(-axis,h+.04,z+5.97)
		body.velocity=Vector3.ZERO
		test_axis=Vector3.ZERO
		for frame in 5:await get_tree().physics_frame
		for x in [0,axis]:
			if not await walk_to(x,z+5.97) or abs(body.position.y-h)>.14:
				print("BAD GALLERY ",name_label," ",j+1," ",body.position)
				ok=false
	var path=[[0,z+10],[0,z-7],[0,z+5.97]]
	for side in [-1,1]:
		var x=axis*side-1.4
		path.append_array([[x,z+5.97],[x,z+9],[x,z+4],[x,z+5.97],[0,z+5.97]])
	if not await check_route(path):ok=false
	print("TEACHING ",name_label," HALL STAIRS GALLERIES ",ok)
	return ok

func check_stairs():
	body.position=Vector3(76.25,.09,54.02)
	body.velocity=Vector3.ZERO
	yaw=0.
	for story in range(4):
		for target in [[76.25,45.57],[79.75,45.57],[79.75,54.02],[76.25,54.02]]:
			if not await walk_to(target[0],target[1]):return false
		print("STAIRS ",story+2," ",body.position)
		if abs(body.position.y-3.6*(story+1))>.15:return false
	for target in [[64.5,54.02],[64.5,79.02],[91.5,79.02],[91.5,54.02],[76.25,54.02]]:
		if not await walk_to(target[0],target[1]) or abs(body.position.y-14.4)>.15:return false
	for story in range(4):
		for target in [[79.75,54.02],[79.75,45.57],[76.25,45.57],[76.25,54.02]]:
			if not await walk_to(target[0],target[1]):return false
		if abs(body.position.y-3.6*(3-story))>.15:return false
	return true

func check_pause():
	travel(5)
	test_axis=Vector3.FORWARD
	for frame in range(29):await get_tree().physics_frame
	var key=InputEventKey.new()
	key.pressed=true
	key.physical_keycode=KEY_H
	handle_action(key)
	var snapshot=[body.position,elapsed,yaw,pitch,camera.transform,east_gate.fraction,students[0][0].position]
	for i in range(8):
		await get_tree().physics_frame
	var ok=paused and not map_on and snapshot==[body.position,elapsed,yaw,pitch,camera.transform,east_gate.fraction,students[0][0].position]
	handle_action(key)
	ok=ok and not paused and started and camera.transform==snapshot[4]
	for frame in range(14):await get_tree().physics_frame
	test_axis=Vector3.ZERO
	ok=ok and body.position.x>snapshot[0].x+.5 and elapsed>snapshot[1]
	handle_action(key)
	key.physical_keycode=KEY_ENTER
	handle_action(key)
	return ok and not paused and started

# Route tests use the same physics, gates and world geometry as normal play.
func check_route(points):
	yaw=0.
	test_axis=Vector3.ZERO
	body.velocity=Vector3.ZERO
	body.position=Vector3(points[0][0],.099,points[0][1])
	for idx in range(1,points.size()):
		var p=points[idx]
		if not await walk_to(p[0],p[1]):return false
		var expected=p[2] if p.size()>2 else .04
		if abs(body.position.y-expected)>.17:
			print("BAD HEIGHT ",body.position," -> ",p)
			return false
	return true

func check_changes():
	var failed=0
	var paths={
		"Duxing south paving": [[40,72],[40,112],[51,112],[51,92],[40,92],[40,82],[51,82],[51,69]],
		"grade office":[[64.5,72.665],[61.9,72.665],[61.9,76.545],[64.5,76.545]],
		"screen approach":[[86,65.175],[91.6,65.175],[93.96,65.175],[91.6,65.175],[86,65.175]],
		"west stair and next classroom":[[64.73,79.41],[64.73,81.35],[64.73,79.41],[70.28,79.41],[70.28,81.66]],
		"east classroom":[[91.5,75.525],[98,75.525],[96.88,75.525],[96.88,86.85]],
		"office to Lanyue": [[0,93],[0,58,.69],[0,41],[0,31],[0,20]],
		"west phone booths": [[0,40],[-14.76,40],[-14.76,48.75],[-14.76,47.5],[-18,47.5],[-18,48.75]],
		"phones": [[0,40],[20,40],[20,48.68],[29,48.68],[12,48.68]],
		"west gate to both stairs": [[-35,69.5],[-64,69.5],[-64,90.5],[-81,90.5],[-81,98.4],[-65,98.4],[-101,98.4]],
		"track gate and table aisle": [[-104,-19],[-125,-19],[-125,27],[-155,27],[-155,8],[-155,-8],[-165,-8],[-165,-53],[-155,-53]],
		"gym and gate exit": [[-187,29],[-175,27],[-125,27],[-125,-19],[-104,-19]],
		"rostrum lectern":[[-137,-46],[-126.8,-46],[-121.3,-46,1.62],[-119.53,-46,1.81],[-119.53,-47.93,1.81],[-119.53,-43,1.81],[-118.18,-43,1.81],[-119.53,-43,1.81],[-119.53,-40,1.81],[-121.19,-40,1.62],[-126.8,-40],[-136,-40]],
		"track past stands":[[-128.4,-78],[-128.4,-43],[-128.4,-23]],
		"open A boundary": [[-121,-96],[-101,-96],[-121,-96],[-121,-80],[-101,-80],[-121,-80]],
		"basketball entrances": [[-90,-60],[-90,-80],[-57.9,-80]],
		"north grade and return": [[28,-95.5],[82,-95.5],[82,-104,.517],[82,-111,1.054],[82,-118,1.59],[82,-124,1.82],[82,-111,1.054],[82,-88]],
		"boys gate from ramp": [[82,-98],[82,-95.5],[60,-95.5],[51,-95.5],[28,-95.5],[60,-95.5]],
		"both dorms": [[28,-92],[28,-99.5],[28,-91.5],[59,-95.5]],
		"bath-1": [[91,-8.48],[97.8,-8.48],[97.8,-6.4],[118,-6.4]],
		"bath1": [[91,2.48],[97.8,2.48],[97.8,.4],[118,.4]],
		"east WC-1": [[91,5.52],[97.8,5.52],[97.8,8.25],[118,8.25]],
		"east WC1": [[91,19.48],[97.8,19.48],[97.8,16.75],[118,16.75]],
		"west WC-1": [[-80,32.48],[-87.6,32.48],[-87.6,29.75],[-107.8,29.75]],
		"west WC1": [[-80,18.52],[-87.6,18.52],[-87.6,21.25],[-107.8,21.25]],
		"grove north to south": [[82,-20],[82,-12],[81,4],[81,13],[81,20]],
		"grove crossings": [[65,3.1],[91,3.1],[91,2.48],[91,5.52],[93.7,5.52],[93.7,19.48],[91,19.48]],
		"flowerbed perimeter": [[81,4],[74,4],[74,-3.5],[81,-3.5],[81,4]],
		"east dining NS": [[92,-18],[92,-63],[92,-41],[80,-41],[80,-34],[65,-34]],
		"east dining west": [[65,-48],[92,-48],[92,-34],[65,-34]],
		"canteen gap": [[82,-14],[122,-14],[122,24.5],[86,24.5],[86,13],[64,13]],
		"gate to west WC": [[-105,-19],[-105,13],[-80,13],[-80,25.5],[-80,41]]
	}
	# Enter and back out of each booth, then continue past the corner into the plaza.
	var frontage=[[63.2,41.8]]
	for j in range(5):
		var bay=58+(2-j)*1.62
		frontage.append_array([[bay,41.8],[bay,43.12],[bay,41.8]])
	frontage.append_array([[52,41.8],[52,47.8]])
	paths["Duxing phone booths"]=frontage
	for side in [-1,1]:
		var entry=-43+3*side
		var aisle=-43+8.15*side
		paths["grandstand "+str(side)]=[[-127,entry],[-120.98,entry,1.62],[-120.98,aisle,1.62],[-112.97,aisle,4.14],[-112.97,-43+17*side,4.14],[-112.97,aisle,4.14],[-120.98,aisle,1.62],[-120.98,entry,1.62],[-127,entry]]
	for x in [-65,-101]:
		var points=[[x,98]]
		for f in range(3):
			points.append_array([[x+1.5,98,3.6*f],[x+1.5,108,3.6*f+1.8],[x-1.5,108,3.6*f+1.8],[x-1.5,98,3.6*f+3.6]])
		for f in [2,1,0]:
			points.append_array([[x-1.5,98,3.6*f+3.6],[x-1.5,108,3.6*f+1.8],[x+1.5,108,3.6*f+1.8],[x+1.5,98,3.6*f]])
		paths["Qiuzhen staircase "+str(x)]=points
	for name in paths:
		if name.begins_with("bath") or name.contains(" WC"):
			body.position=Vector3(0,.1,40)
			change_player(Player.GIRLS[0] if name.ends_with("-1") else Player.ORIGINAL)
		var ok=await check_route(paths[name])
		if not ok:failed+=1
		print("PATH ",name," ",ok)
	return failed


func check_school_classes():
	var errors=0
	var counts=[0,0]
	var named=[]
	for room in rooms:
		if (room[3]!=31 and room[3]!=2) or room[5] in ["楼梯间","教师办公室"]:continue
		if room[5] in ["年级办公室","小教室"]:
			if room[6].size()!=1 or room[4]!=0:errors+=1
			var probe=Transform3D(Basis.IDENTITY,Vector3(room[6][0][0],.1,room[3]-1.))
			if body.test_move(probe,Vector3.FORWARD*7.8):errors+=1
			var pane=Transform3D(Basis.IDENTITY,Vector3(room[2]-1.65 if room[5]=="年级办公室" else room[0]+1.5,.1,room[3]+.96))
			if not body.test_move(pane,Vector3.FORWARD*1.67):errors+=1
			continue
		counts[0 if room[3]==31 else 1]+=1
		if room[6].size()!=2:
			errors+=1
			continue
		var left=room[6][0][0]
		var right=room[6][1][0]
		var height=room[4]*3.6+.10
		var z=room[3]
		if z==31 and room[4]==1 and room[0]>=-6 and room[2]<=27:
			named.append(room[5])
		# Sweep the player's capsule from each doorway to the window bank and across each aisle.
		var lane=maxf(left,room[0]+2.36)
		for x in [lane,right]:
			if body.test_move(Transform3D(Basis.IDENTITY,Vector3(x,height,z-1.0)),Vector3.FORWARD*8.16):
				print("BLOCKED DOOR LANE ",room)
				errors+=1
		for b in [1.0,3.78,6.21,8.59,9.13]:
			if body.test_move(Transform3D(Basis.IDENTITY,Vector3(left,height,z-b)),Vector3.RIGHT*(right-left)):
				print("BLOCKED AISLE ",room," ",b)
				errors+=1
		var window=Transform3D(Basis.IDENTITY,Vector3((left+right)*.5,height,z+.96))
		if not body.test_move(window,Vector3.FORWARD*1.67):
			print("OPEN WINDOW ",room)
			errors+=1
	if counts!=[15,22] or named!=["高三八班","高三九班"]:errors+=1
	print("CLASSROOMS ",counts," TWO DOORS EACH ",named," ERRORS ",errors)
	return errors

func walk_named_classes():
	yaw=0.
	body.position=Vector3(1.8,3.70,31.96)
	body.velocity=Vector3.ZERO
	test_axis=Vector3.ZERO
	for frame in 4:await get_tree().physics_frame
	for room in rooms:
		if room[5] not in ["高三八班","高三九班"]:continue
		var front=room[6][0][0]
		var back=room[6][1][0]
		var lane=maxf(front,room[0]+2.36)
		for target in [[front,31.96],[front,30],[lane,30],[lane,21.94],[back,21.94],[back,31.96]]:
			if not await walk_to(target[0],target[1]) or abs(body.position.y-3.66)>.13:
				print("BAD CLASS ROUTE ",room[5]," ",target," ",body.position)
				return false
		print("FRONT DOOR TO WINDOWS TO BACK DOOR ",room[5]," ",body.position)
	return true

func walk_dorms():
	var failed=0
	for block in [[28,-111.25,1,22.8],[28,-79.75,-1,22.8],[-32,-110,1,19.6],[-32,-81,1,19.6],[112,-81,1,5.]]:
		var x=block[0]
		var z=block[1]
		var face=block[2]
		var axis=block[3]
		var east=x==112
		change_player(Player.ORIGINAL if x==28 else Player.GIRLS[0])
		var reach=axis+3.8
		var start=z+face*11.
		var path=[[x,start],[x,z],[x-reach,z],[x+reach,z],[x,z],[x,start]]
		if east:path=[[82,z],[94.5,z],[101.4,z],[x+reach,z],[x,z],[82,z]]
		if not await check_route(path):
			print("BAD DORM ENTRY ",block)
			failed+=1
		for side in [-1,1]:
			var a=x+side*reach
			if not await check_route([[a,z],[a,z-6.4],[a,z+6.4],[a,z]]):failed+=1
			if not await check_switchback("DORM "+str([x,z,side]),x+side*axis,z-face*.68,z-face*7.31,.85*side,false):failed+=1
		var wc=x if east else x-9.4
		if not await check_route([[wc,z],[wc,z-4.5],[wc-2.3,z-4.5],[wc,z-4.5],[wc+2.3,z-4.5],[wc,z-4.5],[wc,z]]):failed+=1
		if not body.test_move(Transform3D(Basis.IDENTITY,Vector3(x,.105,z-face*6.95)),Vector3(0,0,-face*2.6)):
			print("OPEN DORM REAR ",block)
			failed+=1
	change_player(Player.ORIGINAL)
	print("DORMITORIES 5 STAIRCASES 10 ERRORS ",failed)
	return failed

func walk_offices():
	var failed=0
	yaw=0.
	for door in office_doors:
		var p=door.position
		if is_zero_approx(door.rotation.y):
			body.position=p+Vector3(0,.04,1.12)
			body.velocity=Vector3.ZERO
			test_axis=Vector3.ZERO
			for frame in 15:await get_tree().physics_frame
			if door.fraction<.99:failed+=1
			for dz in [-8.4,1.12]:
				if not await walk_to(p.x,p.z+dz):failed+=1
				if dz<0:
					for frame in 36:
						if door.fraction<.01:break
						await get_tree().physics_frame
					print("GRADE OFFICE CLOSED ",p," fraction ",door.fraction)
					if door.fraction>.01:failed+=1
			continue
		var side=signf(p.x)
		body.position=p+Vector3(-side*1.29,.04,0)
		body.velocity=Vector3.ZERO
		test_axis=Vector3.ZERO
		for frame in 15:await get_tree().physics_frame
		if door.fraction<.99:failed+=1
		# Enter, reach the window aisle, and let the leaf shut before walking out.
		for t in [[side*.85,0],[side*3.916,0],[side*3.916,-9.41],[side*3.916,0],[-side*1.29,0]]:
			if not await walk_to(p.x+t[0],p.z+t[1]) or abs(body.position.y-p.y)>.15:
				print("OFFICE BLOCKED ",p," ",t," ",body.position)
				failed+=1
				break
			if t[1]<-8:
				# A fast arrival may precede the end of the hold and closing animation.
				for frame in 36:
					if door.fraction<.01:break
					await get_tree().physics_frame
				if door.fraction>.01:
					print("OFFICE DID NOT CLOSE ",p)
					failed+=1
	print("OFFICE ENTRY EXIT ",office_doors.size()," ERRORS ",failed)
	return failed if office_doors.size()==16 else failed+1

func check_rooms():
	var errors=0
	var count=0
	yaw=0
	for level in range(5):
		var floor_y=level*3.6+.06
		# The old passage is now a wall even on the office floor.
		body.position=Vector3(64.6,floor_y+.04,79.41)
		body.velocity=Vector3.ZERO
		test_axis=Vector3.LEFT
		for frame in 28:await get_tree().physics_frame
		test_axis=Vector3.ZERO
		if abs(body.position.x-63.30)>.08 or abs(body.position.y-floor_y)>.14:
			print("BAD CORNER WALL ",level+1," ",body.position)
			errors+=1
		if not await walk_to(64.73,79.41) or not await walk_to(64.73,81.5):
			print("BLOCKED CORNER DOOR ",level+1)
			errors+=1
		body.position=Vector3(101.8,floor_y+.04,75.4)
		body.velocity=Vector3.ZERO
		test_axis=Vector3.RIGHT
		for frame in 28:await get_tree().physics_frame
		test_axis=Vector3.ZERO
		if body.position.x>102.8 or body.position.x<102.25 or abs(body.position.y-floor_y)>.14:
			print("BAD WINDOW ",level+1," ",body.position)
			errors+=1
	print("SEALED CORNERS 5 ADJACENT DOORS 5 WINDOWS 5 ERRORS ",errors)
	for floor_index in range(5):
		for side in [-1,1]:
			var h=floor_index*3.6+.06
			body.position=Vector3(91.64,h+.05,66.525)
			change_player(Player.GIRLS[0] if side>0 else Player.ORIGINAL)
			var door_z=66.525+side*5.5
			var sink_z=66.525+side*3.94
			body.position=Vector3(91.64,h+.05,door_z)
			body.velocity=Vector3.ZERO
			test_axis=Vector3.ZERO
			for frame in 4:await get_tree().physics_frame
			for target in [[94.45,door_z],[94.45,sink_z],[95.82,sink_z],[95.82,door_z],[99.42,door_z]]:
				if not await walk_to(target[0],target[1]) or abs(body.position.y-h)>.14:
					print("WC BLOCKED ",floor_index+1," ",side)
					errors+=1
					break
	print("WC ROUTES 10 ERRORS ",errors)
	for room in rooms:
		var h=room[4]*3.6+.06
		for door in room[6]:
			body.position=Vector3(door[0],h+.04,door[1])
			if room[5] in ["男卫生间","女卫生间"]:change_player(Player.GIRLS[0] if room[5]=="女卫生间" else Player.ORIGINAL)
			body.velocity=Vector3.ZERO
			test_axis=Vector3.ZERO
			for frame in 3:await get_tree().physics_frame
			var delta=Vector3(door[2]-door[0],0,door[3]-door[1])
			test_axis=delta.normalized()
			for frame in 24:await get_tree().physics_frame
			count+=1
			if (body.position-Vector3(door[0],h,door[1])).dot(test_axis)<1.77 or abs(body.position.y-h)>.13:
				print("BAD DOOR ",room[5]," ",room[4]+1," ",door," ",body.position)
				errors+=1
	test_axis=Vector3.ZERO
	print("ROOMS ",rooms.size()," DOORS ",count," ERRORS ",errors)
	return errors

func walk_check():
	await get_tree().physics_frame
	await get_tree().physics_frame
	simulate=true
	var fail=0
	for r in [[45,99,1,0,99,52.67,99],[45,110,1,0,99,52.67,110],[-104,10,-1,0,85,-109.55,10],[-106,22.1,-1,0,55,-109.14,22.1],[-106,28.9,-1,0,55,-109.14,28.9],[-119,36,0,1,72,-119,40.1],[-158,25,0,-1,70,-158,19.74],[-40,73,0,-1,140,-40,63.15],[-46,72,0,-1,140,-46,63.15],[16,125,0,-1,180,16,100],[0,45,0,-1,428,0,-15],[42,-21,0,-1,176,42,-45],[30,66.525,1,0,346,78.35,66.525],[25,94,1,0,142,37,94],[25,88,1,0,142,37,88],[45,66,0,1,390,45,114.46],[45,121,0,-1,92,45,115.54],[45,66,0,-1,188,45,40],[51,66.525,-1,0,160,29.27,66.525],[16,103,0,1,160,16,124.9],[22,123,0,-1,57,22,116.53],[-83,-13,0,-1,206,-83,-42],[96.88,86.85,0,-1,80,96.88,75.85],[0,125,0,-1,120,0,118],[90.97,61.025,1,0,49,95.13,61.025],[60,-20,0,-1,620,60,-107],[-38,76,-1,0,110,-47.56,76],[-81,-59,0,-1,84,-81,-63.5],[82,-93,0,-1,295,82,-126.44]]:
		body.position=Vector3(0,.1,40)
		change_player(Player.GIRLS[0] if required_group(Vector3(r[0],.09,r[1]))==GIRLS else Player.ORIGINAL)
		body.position=Vector3(r[0],.09,r[1])
		body.velocity=Vector3.ZERO
		test_axis=Vector3(r[2],0,r[3])
		for frame in range(r[4]):await get_tree().physics_frame
		var ok=Vector2(body.position.x-r[5],body.position.z-r[6]).length()<1.65
		if not ok:fail+=1
		print("ROUTE ",r," ",body.position," ",ok)
	for side in [-1,1]:
		if not await check_switchback("DINING"+str(side),-41+side*11.6,88.69,80.56,1.4,true,3):fail+=1
		var stair_x=-83+side*16.25
		var path=[[stair_x,-18],[stair_x,-26.62,1.86],[stair_x,-33,3.66],[stair_x+side*.85,-33,3.66],[stair_x+side*.85,-51,3.66],[-83,-51,3.66],[stair_x+side*.85,-51,3.66],[stair_x+side*.85,-33,3.66],[stair_x,-33,3.66],[stair_x,-26.62,1.86],[stair_x,-18]]
		var ok=await check_route(path)
		print("WEST DINING OUTDOOR ",side," ",ok)
		if not ok:fail+=1
	fail+=await walk_dorms()
	fail+=await check_changes()
	fail+=check_school_classes()
	fail+=await walk_offices()
	if not await walk_named_classes():fail+=1
	fail+=await check_rooms()
	if not await check_switchback("CORNER",65.8,79.37,87.48,1.4,false):fail+=1
	if not await check_switchback("SCREEN",66.525,91.6,101.91,1.35,true):fail+=1
	if not await check_teaching("LANYUE",26,29.76,3):fail+=1
	if not await check_teaching("TENGFEI",-3,34.72,4):fail+=1
	var stairs_ok=await check_stairs()
	print("STAIRS AND GALLERY ",stairs_ok)
	if not stairs_ok:fail+=1
	var pause_ok=await check_pause()
	print("H PAUSE AND ENTER RESUME ",pause_ok)
	if not pause_ok:fail+=1
	test_axis=Vector3.ZERO
	for j in range(lookouts.size()):
		menu(false,true)
		var key=InputEventKey.new()
		key.pressed=true
		key.physical_keycode=KEY_LEFT
		handle_action(key)
		key.physical_keycode=KEY_DOWN
		for step in range(j):handle_action(key)
		key.physical_keycode=KEY_ENTER
		handle_action(key)
		if map_on or map_choice!=sites.size()+j:fail+=1
		for frame in range(16):await get_tree().physics_frame
		var target=Vector3(lookouts[j][1],.04,lookouts[j][2])
		if target.distance_to(body.position)>.14:
			print("JUMP ERROR ",j,body.position)
			fail+=1
	for i in range(sites.size()):
		travel(i)
		test_axis=Vector3.ZERO
		for frame in range(14):await get_tree().physics_frame
		var v=body.position
		if abs(v.x-sites[i][1])+abs(v.z-sites[i][2])>.1 or abs(v.y)>.18:print("LAND ERROR ",i,v);fail+=1
		body.position=Vector3(sites[i][4],.1,sites[i][5])
		await get_tree().process_frame
		await get_tree().process_frame
		stamp()
	if visited.size()!=sites.size():fail+=1
	print("STAMPS ",visited.size()," ERRORS ",fail)
	get_tree().quit(1 if fail>0 else 0)
func check_cast():
	await get_tree().physics_frame
	await get_tree().process_frame
	started=true
	travel(0)
	var old_pos=body.position
	var failed=0
	for i in range(Player.NAMES.size()):
		picker.open()
		var tab=picker.TEACHER_TAB if Player.ORDER[i] in Player.TEACHERS else picker.STUDENT_TAB
		picker.respond(picker.hit(tab.get_center()))
		picker.respond(picker.hit(picker.slot(Player.ORDER[i]).get_center()))
		if picker.choice!=Player.ORDER[i] or picker.preview.index!=Player.ORDER[i]:failed+=1
		for k in range(4):await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://cast"+str(i)+".png")
		if Player.ORDER[i] in Player.TEACHERS:
			picker.angle=PI*.5
			picker.target_angle=picker.angle
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://side"+str(i)+".png")
		picker.target_angle=PI
		picker.angle=PI
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://back"+str(i)+".png")
		picker.respond(KEY_ENTER)
		if avatar.index!=Player.ORDER[i] or paused or picker.visible or body.position!=old_pos:failed+=1
		avatar.animate(.1,8.55,false)
		avatar.animate(.1,3.,true)
		await get_tree().process_frame
	menu(true)
	picker.open()
	picker.respond(KEY_DOWN)
	if picker.choice!=Player.TEACHERS[0]:failed+=1
	picker.respond(KEY_UP)
	if picker.choice!=Player.ORDER.back():failed+=1
	picker.respond(KEY_1)
	picker.respond(KEY_ESCAPE)
	if not paused or picker.visible or avatar.index!=Player.ORDER.back():failed+=1
	picker.open(true)
	picker.respond(KEY_A)
	for n in Player.ORDER.size():
		if Player.ORDER[n]==avatar.index:continue
		var key=picker.hit(picker.npc_card(n).get_center())
		if key!=picker.PICK+n:failed+=1
		picker.respond(key)
		if Player.ORDER[n] in picker.draft:failed+=1
		picker.respond(key)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://npc36.png")
	picker.respond(KEY_ENTER)
	if students.size()!=Player.ORDER.size()-1:failed+=1
	print("CAST CHECK ",failed," errors")
	get_tree().quit(failed)

func verify():
	await get_tree().physics_frame
	await get_tree().physics_frame
	for i in range(134 if OS.get_cmdline_user_args().has("service") else 0,142):
		if OS.get_cmdline_user_args().has("preview") and i<61 and i not in [12,13,14,47,49]:continue
		if i<13:travel(i)
		started=i>0
		if i==13:map_on=true
		if i==14:
			map_on=false
			body.position=Vector3(68,.07,66.525)
			yaw=-PI/2
			avatar.rotation.y=yaw
			pitch=.07
			camera_pos()
		if i==15:
			yaw=0.
			avatar.rotation.y=yaw
			body.position=Vector3(-83,.06,-32)
			pitch=-.059
			camera_pos()
		if i==16:
			body.position=Vector3(0,.06,12)
			yaw=PI
			pitch=.08
			camera_pos()
		if i==17:
			evening=true
			set_sun()
			travel(4)
		if i==18:
			travel(1)
		if i==19:
			clean=true
			camera.near=5.0
			evening=false
			set_sun()
			env.fog_density=.00052
			camera.position=Vector3(92,176,191)
			camera.look_at(Vector3(-26,0,0))
		if i==20:
			camera.near=.195
			env.fog_density=.00225
			body.position=Vector3(-83,.042,-38)
			camera.position=Vector3(-83.76,1.45,-40.97)
			camera.look_at(Vector3(-83,.99,-38))
		if i==21:
			clean=false
			menu(true)
		if i==22:
			menu(false)
			clean=true
			camera.position=Vector3(19,7.7,103)
			camera.look_at(Vector3(0,7,60))
		if i==23:
			evening=true
			set_sun()
			camera.position=Vector3(48,2.57,-27)
			camera.look_at(Vector3(41.25,2.6,-44))
		if i>=24 and i<61:
			evening=false
			set_sun()
			camera.fov=42.0 if i==33 else 62.0
			clean=true
			avatar.visible=false
			var views=[
			 [Vector3(14.7,2.18,123.8),Vector3(18.7,1.74,114.4)],
			 [Vector3(19,2.30,89.4),Vector3(37.6,1.64,81.54)],
			 [Vector3(26.6,2,66.525),Vector3(53,5,66.525)],
			 [Vector3(39.92,2.23,66.525),Vector3(53,5.6,66.525)],
			 [Vector3(61.51,1.82,66.525),Vector3(89,3.07,66.525)],
			 [Vector3(65.57,12.49,58.08),Vector3(85.6,8.65,68)],
			 [Vector3(78,51,66.625),Vector3(78,0,66.525)],
			 [Vector3(16.1,2.03,121.71),Vector3(16.13,1.82,114.64)],
			 [Vector3(76.25,1.68,55.0),Vector3(76.25,2.41,45.5)],
			 [Vector3(14.6,29.0,66.525),Vector3(53,4.62,66.525)],
			 [Vector3(44.5,2.24,69.6),Vector3(45,2.07,45)],
			 [Vector3(45.77,2.45,64.5),Vector3(46.36,1.81,80)],
			 [Vector3(33.75,1.947,66.525),Vector3(53.5,4.75,66.525)],
			 [Vector3(78,1.84,66.525),Vector3(58,7.67,66.525)],
			 [Vector3(39,7.85,63.87),Vector3(53.5,5.93,69.57)],
			 [Vector3(85.7,2.65,-4.5),Vector3(99.7,2.46,-1.8)],
			 [Vector3(10.8,2.86,35.95),Vector3(.57,5.34,48.6)],
			 [Vector3(0,2.25,60.65),Vector3(0,2.06,32)],
			 [Vector3(12.56,1.73,46.78),Vector3(16.37,1.52,49.92)],
			 [Vector3(25,1.95,40.2),Vector3(-5,3.56,41.9)],
			 [Vector3(-57.89,2.18,65.3),Vector3(-47.4,1.81,70.4)],
			 [Vector3(-69.34,2.14,88.15),Vector3(-82,2.32,95.9)],
			 [Vector3(-81.5,1.8,98.75),Vector3(-64,1.96,99)],
			 [Vector3(-65.55,1.68,96.73),Vector3(-65,1.7,104)],
			 [Vector3(-61.11,3.27,-59.15),Vector3(-85,1.966,-87)],
			 [Vector3(-83.71,26.11,-51.59),Vector3(-85,0,-91)],
			 [Vector3(82,1.86,-91),Vector3(82,4.6,-123)],
			 [Vector3(82,4.24,-116.7),Vector3(82,5.01,-126.54)],
			 [Vector3(61,2.61,-95.5),Vector3(23,4.49,-95.5)],
			 [Vector3(28,59,-95.499),Vector3(28,0,-95.5)],
			 [Vector3(-81,2.02,87.3),Vector3(-81,2.97,96.44)],
			 [Vector3(-101,1.68,96.73),Vector3(-101,1.74,104)],
			 [Vector3(91,2.3,3.5),Vector3(99.6,2.36,1.66)],
			 [Vector3(-90,1.92,-58.69),Vector3(-90,2.19,-80)],
			 [Vector3(10.2,2.42,39.4),Vector3(18.36,2.14,49.72)],
			 [Vector3(98,14.52,-78),Vector3(57,3.56,-100)],
			 [Vector3(-53.6,1.842,69.58),Vector3(-73,2.43,72.27)]
			]
			var view=views[i-24]
			if i>=39:body.position=view[0]
			camera.position=view[0]
			camera.look_at(view[1])
			if i==31:front_gate.set_fraction(1.)
			if i==36:east_gate.set_fraction(1.)
		if i>=134:
			clean=true
			avatar.visible=false
			var view=[
			 [Vector3(74,3.2,9),Vector3(96,2,-1)],
			 [Vector3(87,2.1,14),Vector3(96,1.9,12.5)],
			 [Vector3(107,1.73,16.2),Vector3(107,1.08,20.85)],
			 [Vector3(-73,2.32,26.5),Vector3(-85.8,2,25.5)],
			 [Vector3(-100,2.16,-19),Vector3(-111,1.8,-19)],
			 [Vector3(99,2,1),Vector3(118,1.42,0)],
			 [Vector3(-128,64,49),Vector3(-128,0,23)],
			 [Vector3(83,2,-14),Vector3(114,2,-14)]][i-134]
			body.position=view[0]
			camera.position=view[0]
			camera.look_at(view[1])
		elif i>=73:
			clean=true
			avatar.visible=false
			var extra=[[Vector3(-40,2.15,74.8),Vector3(-40,3.78,62.75)],[Vector3(-14.79,1.78,44.3),Vector3(-14.79,1.55,49.7)],[Vector3(-12.19,1.72,46.97),Vector3(-13.45,1.62,49.6)],[Vector3(-155,150,-42.45),Vector3(-155,0,-42.5)],[Vector3(-101,2.03,28.8),Vector3(-110,1.63,27)],[Vector3(-134,3.4,25.4),Vector3(-156,1.1,21)],[Vector3(-177.7,2.51,35.6),Vector3(-187,1.35,26)],[Vector3(-119,3.6,-88),Vector3(-98,1.4,-91)],[Vector3(45.7,2.7,65.4),Vector3(45.2,1.18,98)],[Vector3(45,2.35,105),Vector3(45.2,1.6,115)],[Vector3(39.6,4.7,75),Vector3(52.8,6.34,99)],[Vector3(66,44,146),Vector3(48,0,97)],[Vector3(84.15,1.54,66.525),Vector3(93,1.77,66.525)],[Vector3(96.35,1.79,61.28),Vector3(100.3,1.38,62.88)],[Vector3(69,1.86,74.53),Vector3(62,1.72,74.53)],[Vector3(62.32,1.92,72.32),Vector3(57,1.45,74.5)],[Vector3(97.9,2.12,87.86),Vector3(98,1.38,78)],[Vector3(86.87,16.51,87.9),Vector3(79.8,15.62,84.5)],[Vector3(91.22,16.2,57.5),Vector3(93.2,16.05,66.4)],[Vector3(64.41,8.84,73.7),Vector3(63.60,8.82,80.5)],[Vector3(61.86,8.84,77.57),Vector3(57.6,8.63,71.2)],[Vector3(70,8.84,47.04),Vector3(68,8.31,44.525)],[Vector3(56.1,12.44,56.8),Vector3(53,11.5,58.1)],[Vector3(70.2,5.24,83.3),Vector3(69.2,5.01,80.5)],[Vector3(38,8.5,82),Vector3(54,8.9,73)],[Vector3(100.6,1.64,82.65),Vector3(103,1.65,81.4)],[Vector3(85.4,16.04,85.6),Vector3(86.24,15.38,88.52)],[Vector3(39,2.85,87),Vector3(53,4.1,85.75)],[Vector3(38.65,6.6,78),Vector3(53,7.95,89.25)],[Vector3(67.4,5.24,79.32),Vector3(63,5.23,79.28)],[Vector3(65.7,1.64,80.13),Vector3(65.7,2.07,85.4)],[Vector3(71,8.84,78.16),Vector3(70.65,8.94,80.525)],[Vector3(64.8,16.04,74.28),Vector3(62.77,16.10,80.48)],[Vector3(67.64,2.22,75.9),Vector3(64.8,2.22,80.525)],[Vector3(85.61,1.89,66.525),Vector3(93,2.61,66.525)],[Vector3(91.12,1.77,66.525),Vector3(98,2.34,66.525)],[Vector3(65.8,8.96,79.11),Vector3(65.8,9.10,85.4)],[Vector3(91.6,16.04,66.525),Vector3(97,15.67,66.525)],[Vector3(101.9,7.04,65.65),Vector3(94.6,9.02,68.4)],[Vector3(51.13,2.96,36.8),Vector3(55.34,1.26,44.5)],[Vector3(58,1.69,37.56),Vector3(58,1.54,44.13)],[Vector3(59.72,1.61,41.15),Vector3(59.62,1.50,44.13)],[Vector3(21,1.98,41.5),Vector3(21,1.57,49.81)],[Vector3(29.76,2.56,41.2),Vector3(29.76,4.08,31.0)],[Vector3(-29.76,2.44,40.82),Vector3(-29.76,4,31.0)],[Vector3(0,1.83,36),Vector3(0,1.68,24)],[Vector3(34.72,2.87,14.5),Vector3(34.72,5.19,2)],[Vector3(-34.72,2.64,14.1),Vector3(-34.72,5.12,2)],[Vector3(0,1.85,7),Vector3(0,1.56,-4)],[Vector3(29.58,1.74,33.8),Vector3(29.76,2.07,26)],[Vector3(-34.72,5.31,4.15),Vector3(-34.72,5.32,-5)],[Vector3(34.5,12.44,2.96),Vector3(4,12.2,2.86)],[Vector3(1.15,1.75,29.35),Vector3(-1,1.61,20)],[Vector3(-148,2.47,-43),Vector3(-116,2.75,-43)],[Vector3(-144,5.6,-57),Vector3(-117,2.74,-42.7)],[Vector3(-135,2.03,-39),Vector3(-116,3.61,-43)],[Vector3(-119.6,3.42,-45.3),Vector3(-113.5,3.56,-43)],[Vector3(-113.4,5.93,-57),Vector3(-153,1,-48)],[Vector3(-155,125,-49),Vector3(-155,0,-49.12)],[Vector3(-172,4.92,-112),Vector3(-143,.88,-87)],[Vector3(-145.3,2.19,-39.71),Vector3(-119,2.72,-44)]][i-73]
			body.position=extra[0]
			camera.position=extra[0]
			camera.look_at(extra[1])
		elif i>=61:
			clean=false
			avatar.visible=true
			distance=5.2
			if i<69:
				var poses=[
				 [87.5,2.8,-134],[0,41.55,180],[-56.5,69.4,-115],[-69.5,88.5,128],
				 [-65,-61,48],[82,-91,0],[32,-95.5,151],[32,-95.5,42]]
				var pose=poses[i-61]
				body.position=Vector3(pose[0],.05,pose[1])
				yaw=deg_to_rad(pose[2])
				avatar.rotation.y=yaw
				pitch=-.066
				camera_pos()
			else:travel(sites.size()+i-69)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img=get_viewport().get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path("user://shot"+str(i)+".png"))
		print("SHOT ",i," ",OS.get_user_data_dir())
	print("TEST FINISHED")
	get_tree().quit()

