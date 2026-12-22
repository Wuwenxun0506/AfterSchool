extends Control

const Player=preload("res://player.gd")
const NAVY=Color("122d42")
const WHITE=Color("fffaf0")
const MINT=Color("8ce2c3")
const GOLD=Color("ffd36c")
const PICK=900000
const TILE=136
const COLUMNS=9
const STUDENT_TAB=Rect2(584,139,264,45)
const TEACHER_TAB=Rect2(858,139,264,45)
var students=Player.ORDER.filter(func(i):return i not in Player.TEACHERS)
var page=[]
var last_student=Player.ORIGINAL
var last_teacher=Player.TEACHERS[0]
const APPLY=Rect2(584,542,360,61)
const CANCEL=Rect2(960,542,162,61)
const TURN_L=Rect2(178,314,59,64)
const TURN_R=Rect2(449,314,59,64)
var game
var choice=0
var previous_pause=false
var stage
var atlas
var preview
var angle=0.
var target_angle=0.

func _ready():
	hide()
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func studio(size_px,height,focus):
	var vp=SubViewport.new()
	vp.size=size_px
	vp.transparent_bg=true
	vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	vp.msaa_3d=Viewport.MSAA_2X
	add_child(vp)
	var eye=Camera3D.new()
	eye.projection=Camera3D.PROJECTION_ORTHOGONAL
	eye.size=height
	eye.position=Vector3(0,focus,4)
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff6ee")
	env.ambient_light_energy=.68
	eye.environment=env
	vp.add_child(eye)
	for side in [-1,1]:
		var light=DirectionalLight3D.new()
		light.rotation_degrees=Vector3(-34,side*38 if side<0 else 138,0)
		light.light_energy=.94 if side<0 else 1.3
		light.light_color=Color("fff9ef" if side<0 else "d5ecff")
		vp.add_child(light)
	return vp

func model(parent,i):
	var n=Player.new()
	n.index=i
	parent.add_child(n)
	n.rotation.y=PI
	return n

var senior=false

func open(edit_npcs=false,students_only=false):
	senior=students_only
	roster_mode=edit_npcs
	if roster_mode:
		draft=game.npc_ids.duplicate()
		focus_slot=1 if game.avatar.index==Player.ORDER[0] else 0
		keyboard_focus=false
	previous_pause=game.paused
	game.menu(true)
	show()
	if not roster_mode and stage==null:stage=studio(Vector2i(488,668),2.21,.994)
	if atlas==null:
		atlas=studio(Vector2i(TILE*Player.ORDER.size(),TILE),.97,1.592)
		for i in range(Player.NAMES.size()):
			model(atlas,i).position.x=(i-(Player.NAMES.size()-1)*.5)*.97
	atlas.render_target_update_mode=SubViewport.UPDATE_ONCE
	if not roster_mode:
		stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		var initial=game.avatar.index
		if senior:
			if game.senior_student in students:initial=game.senior_student
			elif initial not in students:initial=Player.ORIGINAL
		select(initial)
	queue_redraw()

func select(i):
	if senior and i not in students:return
	choice=posmod(i,Player.NAMES.size())
	if choice in Player.TEACHERS:
		page=Player.TEACHERS
		last_teacher=choice
	else:
		page=students
		last_student=choice
	angle=-.1
	target_angle=0
	if preview and preview.index==choice:return
	if preview:
		stage.remove_child(preview)
		preview.queue_free()
	preview=model(stage,choice)

func finish(use):
	if senior:
		if use:
			if choice in students:
				hide()
				stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
				senior=false
				game.begin_school(choice)
				game.sound(1)
		else:
			hide()
			stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
			senior=false
			game.hud.queue_redraw()
		return
	hide()
	stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
	if use:use=game.change_player(choice)
	game.menu(previous_pause and not use)
	if use:
		game.toast="当前角色  ·  "+Player.NAMES[choice]
		game.timer=1.65
		game.sound(1)

func slot(i):
	var n=page.find(i)
	if n<0:return Rect2()
	if i in Player.TEACHERS:return Rect2(584+182*(n%3),195+171*floori(n/3.),174,164)
	return Rect2(584+60*(n%COLUMNS),194+114*floori(n/float(COLUMNS)),55,107)

func hit(point):
	if roster_mode:return roster_hit(point)
	if not senior and STUDENT_TAB.has_point(point):return PICK+last_student
	if not senior and TEACHER_TAB.has_point(point):return PICK+last_teacher
	for i in page:
		if slot(i).has_point(point):return PICK+i
	if APPLY.has_point(point):return KEY_ENTER
	if CANCEL.has_point(point):return KEY_ESCAPE
	if TURN_L.has_point(point):return KEY_LEFT
	if TURN_R.has_point(point):return KEY_RIGHT
	return KEY_NONE

func respond(key):
	if roster_mode:
		roster_input(key)
		return
	if key>=PICK and key<PICK+Player.NAMES.size():select(key-PICK)
	if key>=KEY_1 and key<=KEY_9 and key-KEY_1<page.size():select(page[key-KEY_1])
	var n=page.find(choice)
	match key:
		KEY_ENTER,KEY_KP_ENTER:finish(true)
		KEY_ESCAPE,KEY_C,KEY_H:finish(false)
		KEY_TAB:
			if not senior:select(last_student if choice in Player.TEACHERS else last_teacher)
		KEY_UP:select(page[n-1])
		KEY_DOWN:select(page[(n+1)%page.size()])
		KEY_LEFT:target_angle-=PI*.5
		KEY_RIGHT:target_angle+=PI*.5

func _process(dt):
	if not visible:return
	if not roster_mode:
		angle=lerpf(angle,target_angle,1.-exp(-dt*13.))
		preview.rotation.y=PI+angle
		preview.animate(dt,0.,false)
	mouse_default_cursor_shape=CURSOR_POINTING_HAND if hit(get_local_mouse_position())!=KEY_NONE else CURSOR_ARROW
	queue_redraw()

func rect(r,c,radius=14):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(radius)
	draw_style_box(style,r)

func text(x,y,t,sz,c,w=-1):
	draw_string(game.font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_CENTER if w>0 else HORIZONTAL_ALIGNMENT_LEFT,w,sz,c)

func action(r,t,primary=false):
	var hot=r.has_point(get_local_mouse_position())
	rect(r,WHITE if hot else (GOLD if primary else Color("315067")))
	text(r.position.x,r.get_center().y+8,t,22,NAVY if hot or primary else WHITE,r.size.x)

func _draw():
	if not visible:return
	if roster_mode:
		draw_roster()
		return
	if not preview:return
	draw_rect(Rect2(0,0,1280,720),Color("081b30b3"))
	rect(Rect2(114,55,1052,610),NAVY,30)
	var accent=Color(Player.ACCENTS[choice])
	rect(Rect2(139,80,405,560),accent.lerp(WHITE,.66),21)
	draw_circle(Vector2(341,302),157,Color("ffffff58"))
	text(163,124,"老师  /  人物预览" if choice in Player.TEACHERS else "学生  /  人物预览",20,NAVY)
	text(414,125,"%02d  /  %02d"%[page.find(choice)+1,page.size()],19,NAVY,105)
	draw_set_transform(Vector2(341,491),0,Vector2(1,.116))
	draw_circle(Vector2.ZERO,101,Color("16344c32"))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(stage.get_texture(),Rect2(200,131,282,386),false)
	for r in [TURN_L,TURN_R]:
		var side=1 if r==TURN_R else -1
		var c=r.get_center()
		draw_circle(c,23,WHITE if r.has_point(get_local_mouse_position()) else Color("ffffff97"))
		draw_polyline(PackedVector2Array([c+Vector2(-5*side,-10),c+Vector2(5*side,0),c+Vector2(-5*side,10)]),NAVY,3.5,true)
	text(139,565,Player.NAMES[choice],32,NAVY,405)
	text(139,605,Player.LOOKS[choice],18,Color("395369"),405)
	rect(Rect2(584,87,6,33),GOLD,3)
	var teacher=choice in Player.TEACHERS
	var selected=game.senior_student if senior else game.avatar.index
	if senior:
		text(604,116,"重回高三",32,WHITE)
		text(584,166,"选择一名学生",22,MINT)
		text(908,165,"共 %d 名学生"%students.size(),18,WHITE,214)
	else:
		text(604,116,"切换角色",32,WHITE)
		text(928,112,"使用中   "+Player.NAMES[game.avatar.index],18,MINT,194)
		action(STUDENT_TAB,"学生   %d"%students.size(),not teacher)
		action(TEACHER_TAB,"老师   %d"%Player.TEACHERS.size(),teacher)
	for i in page:
		var r=slot(i)
		var pos=r.position
		var active=i==choice
		var bg=GOLD if active else (WHITE if r.has_point(get_local_mouse_position()) else Color("315067"))
		rect(r,bg,15)
		rect(r.grow(-3),Color(Player.ACCENTS[i]).lerp(WHITE,.68 if active else .5),12)
		var check=pos+Vector2(r.size.x-15,16)
		var size=117 if teacher else 52
		var face=Rect2(pos+Vector2((r.size.x-size)/2,4 if teacher else 13),Vector2(size,size))
		draw_texture_rect_region(atlas.get_texture(),face,Rect2(i*TILE,0,TILE,TILE))
		var name_box=Rect2(pos+Vector2(3,121 if teacher else 71),Vector2(r.size.x-6,39 if teacher else 32))
		rect(name_box,GOLD if active else Color("254459"),10)
		text(pos.x,name_box.get_center().y+(7 if teacher else 6),(Player.NAMES[i]+"  ·  "+Player.SUBJECTS[i] if i in Player.SUBJECTS else Player.NAMES[i]),19 if teacher else (12 if Player.NAMES[i].length()>3 else 15),NAVY if active else WHITE,r.size.x)
		rect(Rect2(pos+Vector2(4,4),Vector2(23,20)),NAVY,7)
		text(pos.x+4,pos.y+19,str(page.find(i)+1),13,WHITE,23)
		if selected==i:
			draw_circle(check,12,NAVY)
			draw_polyline(PackedVector2Array([check+Vector2(-6,0),check+Vector2(-2,4),check+Vector2(6,-4)]),MINT,2.5,true)
	if senior:
		action(APPLY,"选择 "+Player.NAMES[choice]+"  ·  前往寝室",true)
		action(CANCEL,"返回主页")
		text(584,638,"↑ ↓  选人     ← →  转身     回车  确认     Esc  返回",17,MINT,538)
	else:
		action(APPLY,"使用 "+Player.NAMES[choice]+"  ·  继续漫游",true)
		action(CANCEL,"返回")
		text(584,638,"Tab  切换身份     ↑ ↓  选人     ← →  转身     回车  确认",17,Color("b7d0dd"),538)


var roster_mode=false
var draft=[]
var focus_slot=0
var keyboard_focus=false
const ALL_BUTTON=Rect2(851,91,128,50)
const NONE_BUTTON=Rect2(994,91,128,50)
const SAVE_BUTTON=Rect2(897,566,240,61)
const BACK_BUTTON=Rect2(779,566,108,61)

func npc_card(n):
	if n>=27:return Rect2(136+113*(n-27),542,107,114)
	return Rect2(136+113*(n%COLUMNS),171+127*floori(n/float(COLUMNS)),107,114)

func roster_hit(point):
	if ALL_BUTTON.has_point(point):return KEY_A
	if NONE_BUTTON.has_point(point):return KEY_X
	if SAVE_BUTTON.has_point(point):return KEY_ENTER
	if BACK_BUTTON.has_point(point):return KEY_ESCAPE
	for n in range(Player.ORDER.size()):
		if Player.ORDER[n]!=game.avatar.index and npc_card(n).has_point(point):return PICK+n
	return KEY_NONE

func toggle_npc(id):
	if id==game.avatar.index:return
	if draft.has(id):draft.erase(id)
	else:draft.append(id)

func roster_input(key):
	if key>=PICK and key<PICK+Player.ORDER.size():
		focus_slot=key-PICK
		keyboard_focus=false
		toggle_npc(Player.ORDER[focus_slot])
		return
	match key:
		KEY_ESCAPE,KEY_H,KEY_N:
			hide()
			game.menu(previous_pause)
		KEY_ENTER,KEY_KP_ENTER:
			var saved=game.set_roster(draft)
			hide()
			game.menu(false)
			game.toast="校园 NPC  ·  %d 人"%game.students.size() if saved else "仅本次生效 · 存储受限"
			game.timer=2.0
			game.sound(1)
		KEY_A:draft=Player.ORDER.duplicate()
		KEY_X:draft.clear()
		KEY_SPACE:
			keyboard_focus=true
			toggle_npc(Player.ORDER[focus_slot])
		KEY_RIGHT,KEY_LEFT,KEY_UP,KEY_DOWN:
			keyboard_focus=true
			var step={KEY_RIGHT:1,KEY_LEFT:-1,KEY_UP:-COLUMNS,KEY_DOWN:COLUMNS}[key]
			focus_slot=posmod(focus_slot+step,Player.ORDER.size())
			if Player.ORDER[focus_slot]==game.avatar.index:
				focus_slot=posmod(focus_slot+step,Player.ORDER.size())

func draw_roster():
	draw_rect(Rect2(0,0,1280,720),Color("081b30b3"))
	rect(Rect2(114,55,1052,610),NAVY,30)
	var me=game.avatar.index
	var count=draft.size()-int(draft.has(me))
	rect(Rect2(158,92,6,32),GOLD,3)
	text(177,119,"校园 NPC",31,WHITE)
	text(356,117,"已选  %d / %d"%[count,Player.NAMES.size()-1],20,MINT)
	text(158,151,"勾选想在校园遇见的人，当前角色自动排除。",17,Color("bed5df"))
	action(ALL_BUTTON,"全选")
	action(NONE_BUTTON,"清空")
	for n in range(Player.ORDER.size()):
		var id=Player.ORDER[n]
		var locked=id==me
		var chosen=not locked and draft.has(id)
		var r=npc_card(n)
		var pos=r.position
		var hot=not locked and r.has_point(get_local_mouse_position())
		var border=GOLD if keyboard_focus and focus_slot==n else (WHITE if hot else (MINT if chosen else Color("426175")))
		rect(r,border,15)
		rect(r.grow(-3),Color("20495a") if chosen else Color("19364b"),12)
		var center=pos+Vector2(28,44)
		draw_circle(center,23,Color(Player.ACCENTS[id]).lerp(WHITE,.55))
		draw_texture_rect_region(atlas.get_texture(),Rect2(center-Vector2(24,25),Vector2(48,48)),Rect2(id*TILE,0,TILE,TILE),Color.WHITE if chosen or locked else Color("ffffff93"))
		text(pos.x+53,pos.y+42,Player.NAMES[id],13 if Player.NAMES[id].length()>3 else 16,WHITE if chosen or locked else Color("b2c8d4"))
		var box=pos+Vector2(62,65)
		if locked:
			text(pos.x+53,pos.y+71,"当前角色",13,GOLD)
		else:
			rect(Rect2(box-Vector2(10,10),Vector2(20,20)),MINT if chosen else Color("648397"),5)
			if chosen:
				draw_polyline(PackedVector2Array([box+Vector2(-5,0),box+Vector2(-2,4),box+Vector2(5,-4)]),NAVY,2.8,true)
			else:rect(Rect2(box-Vector2(8,8),Vector2(16,16)),NAVY,4)
			text(pos.x+76,pos.y+71,"出场" if chosen else "隐藏",14,MINT if chosen else Color("adc2ce"))
		text(pos.x,pos.y+100,game.ROUTES[id][0] if not locked else "由你操控",14,Color("c5dce6"),107)
	text(782,651,"方向键选择    空格勾选    回车保存",15,WHITE)
	action(BACK_BUTTON,"取消")
	action(SAVE_BUTTON,"保存并继续漫游",true)

