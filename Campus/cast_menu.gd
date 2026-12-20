extends Control

const Player=preload("res://player.gd")
const NAVY=Color("122d42")
const WHITE=Color("fffaf0")
const MINT=Color("8ce2c3")
const GOLD=Color("ffd36c")
const PICK=900000
const TILE=112
const COLUMNS=7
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

func open(edit_npcs=false):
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
		select(game.avatar.index)
	queue_redraw()

func select(i):
	choice=posmod(i,Player.NAMES.size())
	angle=-.1
	target_angle=0
	if preview and preview.index==choice:return
	if preview:
		stage.remove_child(preview)
		preview.queue_free()
	preview=model(stage,choice)

func finish(use):
	hide()
	stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
	if use:use=game.change_player(choice)
	game.menu(previous_pause and not use)
	if use:
		game.toast="当前角色  ·  "+Player.NAMES[choice]
		game.timer=1.65
		game.sound(1)

func slot(i):
	var n=Player.ORDER.find(i)
	return Rect2(584+77*(n%COLUMNS),149+129*floori(n/float(COLUMNS)),74,121)

func hit(point):
	if roster_mode:return roster_hit(point)
	for i in range(Player.NAMES.size()):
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
	if key>=KEY_1 and key<=KEY_9:select(Player.ORDER[key-KEY_1])
	var n=Player.ORDER.find(choice)
	match key:
		KEY_ENTER,KEY_KP_ENTER:finish(true)
		KEY_ESCAPE,KEY_C,KEY_H:finish(false)
		KEY_UP:select(Player.ORDER[n-1])
		KEY_DOWN:select(Player.ORDER[(n+1)%Player.ORDER.size()])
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
	text(163,124,"人物预览",20,NAVY)
	text(414,125,"%02d  /  %02d"%[Player.ORDER.find(choice)+1,Player.NAMES.size()],19,NAVY,105)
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
	rect(Rect2(584,99,6,33),GOLD,3)
	text(604,128,"切换角色",32,WHITE)
	text(928,124,"使用中   "+Player.NAMES[game.avatar.index],18,MINT,194)
	for i in range(Player.NAMES.size()):
		var r=slot(i)
		var pos=r.position
		var col=Color(Player.ACCENTS[i])
		var active=i==choice
		rect(r,GOLD if active else (WHITE if r.has_point(get_local_mouse_position()) else Color("315067")),16)
		rect(r.grow(-4),col.lerp(WHITE,.68 if active else .5),13)
		var badge=pos+Vector2(15,16)
		var check=pos+Vector2(60,16)
		var region=Rect2(i*TILE,0,TILE,TILE)
		draw_texture_rect_region(atlas.get_texture(),Rect2(pos+Vector2(1,12),Vector2(72,72)),region)
		rect(Rect2(pos+Vector2(4,84),Vector2(66,33)),GOLD if active else Color("254459"),9)
		text(pos.x,pos.y+108,Player.NAMES[i],18,NAVY if active else WHITE,74)
		rect(Rect2(badge-Vector2(13,12),Vector2(26,24)),NAVY,7)
		text(badge.x-13,badge.y+5,str(Player.ORDER.find(i)+1),14,WHITE,26)
		if game.avatar.index==i:
			draw_circle(check,12,NAVY)
			draw_polyline(PackedVector2Array([check+Vector2(-6,0),check+Vector2(-2,4),check+Vector2(6,-4)]),MINT,2.5,true)
	action(APPLY,"使用 "+Player.NAMES[choice]+"  ·  继续漫游",true)
	action(CANCEL,"返回")
	text(584,638,"↑ ↓  选人      ← →  转身      回车  确认      Esc  返回",17,Color("b7d0dd"),538)


var roster_mode=false
var draft=[]
var focus_slot=0
var keyboard_focus=false
const ALL_BUTTON=Rect2(851,91,128,50)
const NONE_BUTTON=Rect2(994,91,128,50)
const SAVE_BUTTON=Rect2(787,566,335,61)
const BACK_BUTTON=Rect2(603,566,166,61)

func npc_card(n):
	return Rect2(158+139*(n%COLUMNS),171+127*floori(n/float(COLUMNS)),133,114)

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
		var center=pos+Vector2(31,45)
		draw_circle(center,26,Color(Player.ACCENTS[id]).lerp(WHITE,.55))
		draw_texture_rect_region(atlas.get_texture(),Rect2(center-Vector2(27,28),Vector2(54,54)),Rect2(id*TILE,0,TILE,TILE),Color.WHITE if chosen or locked else Color("ffffff93"))
		text(pos.x+63,pos.y+43,Player.NAMES[id],18,WHITE if chosen or locked else Color("b2c8d4"))
		var box=pos+Vector2(73,66)
		if locked:
			text(pos.x+63,pos.y+73,"当前角色",16,GOLD)
		else:
			rect(Rect2(box-Vector2(11,11),Vector2(22,22)),MINT if chosen else Color("648397"),6)
			if chosen:
				draw_polyline(PackedVector2Array([box+Vector2(-6,0),box+Vector2(-2,4),box+Vector2(6,-4)]),NAVY,3,true)
			else:rect(Rect2(box-Vector2(9,9),Vector2(18,18)),NAVY,5)
			text(pos.x+90,pos.y+72,"出场" if chosen else "隐藏",16,MINT if chosen else Color("adc2ce"))
		text(pos.x,pos.y+101,game.ROUTES[id][0] if not locked else "由你操控",16,Color("c5dce6"),133)
	text(158,590,"方向键选择    空格勾选    回车保存",17,WHITE)
	text(158,620,"A 全选    X 清空    Esc 取消",16,Color("afcad8"))
	action(BACK_BUTTON,"取消")
	action(SAVE_BUTTON,"保存并继续漫游",true)

