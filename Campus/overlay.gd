extends Control

var game
const INK=Color("102c3e")
const DARK=Color("112d41e8")
const PAPER=Color("fff9e8")
const GOLD=Color("ffd164")
const SOFT=Color("cae0e4")
const GREEN=Color("81e5c2")
func card(x,y,w,h,col,r=12):
	var style=StyleBoxFlat.new()
	style.bg_color=col
	style.set_corner_radius_all(r)
	draw_style_box(style,Rect2(x,y,w,h))
func label(x,y,s,n=18,col=PAPER,w=-1):
	draw_string(game.font,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_CENTER if w>0 else HORIZONTAL_ALIGNMENT_LEFT,w,n,col)
func roof_color(x,z):
	if z<=-70 and (x==-32 or x==28 or x==112):return Color("a0c6da")
	if (x==-83 and z==-40) or (x==92 and z==-41):return Color("efbe74")
	if absf(x)>96 and z<30 or z>108 or (x< -90 and z<40):return Color("a6c4b8")
	return Color("ec9d7e")

func map_tree(p:Vector2,r:float):
	draw_circle(p+Vector2(1,2),r,Color("204a453a"),true,-1,true)
	draw_circle(p,r,Color("458969"),true,-1,true)
	draw_circle(p-Vector2(.7,.9),r*.74,Color("89be80"),true,-1,true)

func pin(p,r,col):
	draw_circle(p+Vector2(0,2),r+3,Color("102b4050"),true,-1,true)
	draw_circle(p,r+2,INK,true,-1,true)
	draw_circle(p,r,col,true,-1,true)
func icon(p,scale_factor=1.0):
	var v=Vector2.UP.rotated(-game.yaw)*scale_factor
	var side=v.orthogonal()
	var ring=13.*scale_factor
	draw_circle(p,ring,Color("086c9166"),true,-1,true)
	draw_arc(p,ring,0.,TAU,36,Color("f0fffea6"),1.2,true)
	var a=PackedVector2Array([p+v*11,p-v*8+side*7,p-v*4,p-v*8-side*7,p+v*11])
	draw_colored_polygon(a,Color("008fb3"))
	draw_polyline(a,Color.WHITE,2,true)
func pos(i):
	return project(game.sites[i][4],game.sites[i][5])
func project(x,z):
	return Vector2(571+float(x)*1.97,377+float(z)*1.97)
func jump_box(i):
	if i in [4,5]:return Rect2(96,388+(i-4)*38,76,32)
	return Rect2(101+99*(i%2),466+34*floori(i/2.0),93,30)
func block(x,z,w,d,c,r=0):
	var p=project(x-w*.5,z-d*.5)
	card(p.x,p.y,w*1.97,d*1.97,Color(c),r)
func stripe(x,z,w,d,c):
	draw_rect(Rect2(project(x-w*.5,z-d*.5),Vector2(w,d)*1.97),Color(c))
const CLOSE_MAP=Rect2(1044,58,150,43)
const CAST=Rect2(26,105,200,47)
const NPC=Rect2(26,160,200,44)
const CAST_PAUSE=Rect2(410,488,224,49)
const NPC_PAUSE=Rect2(646,488,224,49)
const VIEW=Rect2(958,649,134,44)
const SETTINGS=Rect2(1100,649,152,44)
const TIME=Rect2(172,57,65,34)
const MINIMAP=Rect2(26,516,190,177)
const STAMPS=Rect2(1036,26,216,49)
const COLLECT=Rect2(977,97,275,46)
const MINIMAP_MOBILE=Rect2(1064,26,190,177)
const STAMPS_MOBILE=Rect2(26,648,216,46)
const COLLECT_MOBILE=Rect2(770,97,275,46)
const RESUME=Rect2(410,568,159,48)
const HOME=Rect2(579,568,152,48)
const EXIT=Rect2(741,568,129,48)
const OPTIONS=[KEY_V,KEY_T,KEY_B,KEY_F11,KEY_M,KEY_R]
const SENS_MIN=.2
const SENS_MAX=3.0
const SENS_STEP=.1
const SENS_ROW=Rect2(410,434,460,46)
const SENS_MINUS=Rect2(580,441,32,32)
const SENS_PLUS=Rect2(830,441,32,32)
const SENS_TRACK=Rect2(626,443,194,28)
const SENS_TOUCH=Rect2(616,435,212,44)
const SENS_DOWN=800001
const SENS_UP=800002
const SENS_DRAG=800003
func option_box(i):
	return Rect2(410+236*(i%2),246+63*floori(i/2.0),224,52)
static func sens_x(v):
	return 630+(clampf(v,SENS_MIN,SENS_MAX)-SENS_MIN)/(SENS_MAX-SENS_MIN)*186.
static func sens_at(x):
	return snappedf(clampf((x-630)/186.,0.,1.)*(SENS_MAX-SENS_MIN)+SENS_MIN,SENS_STEP)
func minimap_rect():return MINIMAP_MOBILE if game.handheld or game.school else MINIMAP
func stamps_rect():return STAMPS_MOBILE if game.handheld else STAMPS
func collect_rect():return COLLECT_MOBILE if game.handheld else COLLECT
func can_collect():
	return game.timer<=0 and game.nearest>=0 and not game.visited.has(game.nearest)
func destination(pt):
	for j in range(game.lookouts.size()):
		if jump_box(j).has_point(pt):return game.sites.size()+j
	for i in range(game.sites.size()):
		if Rect2(922,110+35*i,272,34).has_point(pt) or pos(i).distance_to(pt)<=13:return i
	return -1
const MODES=[Rect2(86,266,410,72),Rect2(86,348,410,72),Rect2(86,430,410,72),Rect2(86,512,410,72)]
const QUIT_HOME=Rect2(84,624,132,48)
const NOTICE_BTN=Rect2(236,624,174,48)
const PAUSE_NOTICE_BTN=Rect2(716,74,168,42)
const NOTICE_OK_BTN=Rect2(552,554,218,48)
const DONATE_BTN=Rect2(790,554,174,48)
const DONATE_BACK=Rect2(770,584,120,44)
const DONATION_QR=preload("res://assets/ui/donate_qr.png")

func wrap_lines(s:String,max_chars:int=26)->Array:
	var out=[]
	var cur=""
	for i in range(s.length()):
		cur+=s[i]
		if cur.length()>=max_chars and (i+1==s.length() or not "，。！？、；：”）…".contains(s[i+1])):
			out.append(cur)
			cur=""
	if cur!="":out.append(cur)
	return out

func button_key(pt):
	if game.home_panel==1:
		if DONATE_BTN.has_point(pt):return game.DONATE_KEY
		if NOTICE_OK_BTN.has_point(pt):return game.CLOSE_NOTICE_KEY
		return KEY_NONE
	if game.home_panel==2:
		if DONATE_BACK.has_point(pt) or not Rect2(340,64,600,592).has_point(pt):return KEY_BACKSPACE
		return KEY_NONE
	if REST.has_point(pt) and (game.in_restroom() or game.near_water() or game.houzi_run or game.in_playground() or game.chat.nearest_id>=0):return KEY_E
	if game.home:
		for i in MODES.size():
			if MODES[i].has_point(pt):return KEY_1+i
		if NOTICE_BTN.has_point(pt):return game.NOTICE_KEY
		if QUIT_HOME.has_point(pt):return KEY_Q
		return KEY_NONE
	var d=game.school
	if not game.paused and not game.map_on and (game.furniture.active or not game.furniture.choices.is_empty()):
		if USE_FURNITURE.has_point(pt):return game.SIT_KEY
		if not game.furniture.active and game.furniture.choices.size()>1 and CYCLE_FURNITURE.has_point(pt):return KEY_F
	if d:
		if d.picking:
			if EIGHT.has_point(pt):return KEY_8
			if NINE.has_point(pt):return KEY_9
			return KEY_ESCAPE if CLASS_BACK.has_point(pt) else KEY_NONE
		if d.sleeping:
			if WAKE.has_point(pt):return KEY_ENTER
			return KEY_HOME if SLEEP_HOME.has_point(pt) else KEY_NONE
		if d.timetable:return KEY_C if (Rect2(861,75,170,48) if d.lessons_today.posted else CLOSE_DAY).has_point(pt) else KEY_NONE
		if game.map_on:return KEY_M if CLOSE_MAP.has_point(pt) else KEY_NONE
		if not game.paused:
			if d.life.choosing:
				for i in d.group.mates.size():
					if mate_box(i).has_point(pt):return KEY_1+i
				return KEY_J if SOCIAL.has_point(pt) else KEY_NONE
			if d.life.playing or d.life.invitation:
				for i in (3 if d.life.playing else 2):
					if Rect2(434+i*145,320,130,48).has_point(pt):return KEY_1+i
			if d.minute>=1350 and d.in_bedroom(game.body.position) and NIGHT_PLAY.has_point(pt):return KEY_P
			if d.minute>=1350 and d.in_bedroom(game.body.position):
				if NIGHT_SLEEP.has_point(pt):return KEY_L
				if NIGHT_CHAT.has_point(pt) and d.life.nearby>=0:return KEY_J
			if SOCIAL.has_point(pt) and d.minute<1350:
				if d.life.can_nap(game):return KEY_Z
				if d.life.nearby>=0:return KEY_J
			if SLOWER.has_point(pt):return KEY_MINUS
			if FASTER.has_point(pt):return KEY_EQUAL
			if DAY_OPEN.has_point(pt):return KEY_C
			if REST.has_point(pt) and d.title() in d.BREAKS and (d.food.dining or not d.food.counter(game.body.position).is_empty()):return KEY_E
			if REST.has_point(pt) and d.lessons_today.door(game.body.position)>0 and not d.exercise():return KEY_G
			if REST.has_point(pt):
				if d.exercise() or d.signer(game.body.position)>=0:return KEY_E
				if 1320<=d.minute and d.minute<1350 and d.in_bedroom(game.body.position):return KEY_L
			if VIEW.has_point(pt):return KEY_V
			if SETTINGS.has_point(pt):return KEY_H
			if minimap_rect().has_point(pt):return KEY_M
			return KEY_NONE
	if game.map_on:
		if CLOSE_MAP.has_point(pt):return KEY_M
		if destination(pt)>=0:return KEY_ENTER
	elif game.paused:
		if PAUSE_NOTICE_BTN.has_point(pt):return game.NOTICE_KEY
		if SENS_MINUS.has_point(pt):return SENS_DOWN
		if SENS_PLUS.has_point(pt):return SENS_UP
		if SENS_TRACK.has_point(pt):return SENS_DRAG
		if CAST_PAUSE.has_point(pt):return KEY_C
		if NPC_PAUSE.has_point(pt):return KEY_N
		if RESUME.has_point(pt):return KEY_H
		if HOME.has_point(pt):return KEY_HOME
		if EXIT.has_point(pt):return KEY_Q
		if d:
			if option_box(1).has_point(pt):return KEY_C
			if option_box(5).has_point(pt):return KEY_NONE
		for i in range(OPTIONS.size()):
			if option_box(i).has_point(pt):return OPTIONS[i]
	elif not game.clean:
		if CAST.has_point(pt):return KEY_C
		if NPC.has_point(pt):return KEY_N
		if VIEW.has_point(pt):return KEY_V
		if SETTINGS.has_point(pt):return KEY_H
		if TIME.has_point(pt):return KEY_T
		if minimap_rect().has_point(pt) or stamps_rect().has_point(pt):return KEY_M
		if can_collect() and collect_rect().has_point(pt):return KEY_E
	return KEY_NONE
func button(b,title,primary=false):
	var hot=b.has_point(get_local_mouse_position())
	var bg=GOLD if primary else (Color("345467") if game.paused or game.map_on else DARK)
	card(b.position.x,b.position.y,b.size.x,b.size.y,PAPER if hot else bg,11)
	label(b.position.x,b.get_center().y+6,title,17,INK if hot or primary else PAPER,b.size.x)
const YARD_WALL=[[-2,-95.5,.44,53],[28,-122,60,.44],[28,-69,60,.44],[58,-110.45,.44,23.1],[58,-80.55,.44,23.1]]
func chart():
	draw_rect(Rect2(0,0,1280,720),Color("0e2037bf"))
	card(58,43,1164,646,Color("05162266"),24)
	card(58,37,1164,646,Color("102d40fa"),24)
	card(82,65,5,30,GOLD,2)
	card(910,110,291,536,Color("1b3c50"),16)
	label(99,92,"校园地图",30)
	label(249,90,"重回高三   /   校内步行，地图仅供查看" if game.school else "点击地点前往    /    ↑ ↓ 选择    ← 直达点    → 集章点    回车前往",17,SOFT)
	button(CLOSE_MAP,"M   收起地图")
	card(88,111,809,535,Color("234b54"))
	for i in range(1,31):draw_line(Vector2(88+i*26,111),Vector2(88+i*26,646),Color("9acdc214"))
	for i in range(1,21):draw_line(Vector2(88,111+i*26),Vector2(897,111+i*26),Color("9acdc214"))
	block(-38,-42.5,328,169,"f3eedb",9)
	block(-5,78,262,88,"f3eedb",6)
	for r in [[-91,12.5,58,8],[14,13,152,10],[86,20,8,15],[104,24.5,36,6],[-5,41,241,9],[-4,-14,242,9],[0,-65,244,8],[-56,-96,108,7],[82,-107,15,37],[62,-95.5,42,5],[60,-42,9,166],[-63,-27.5,8,190],[-105,-46,8,124],[-63,80,5,24],[-74,90,24,4],[-51,69.5,29,4]]:
		stripe(r[0],r[1],r[2]+1,r[3]+1,"fff6e6")
		stripe(r[0],r[1],r[2],r[3],"9cacab")
	for x in range(-53,55,6):stripe(x,13,3,.73,"fff7cb")
	for z in range(-118,40,6):stripe(60,z,.73,3,"fff7cb")
	block(-155.5,-42.59,91,166.18,"91bb7b",2)
	for i in range(7):
		var radius=27.4-i*.95
		block(-155,-53,radius*2,60+2*radius,"d64647" if i%2 else "b92e3c",int(radius*1.97))
	block(-155,-53,43,103,"67a773",42)
	for j in range(4):stripe(-155,-86.25+19*j,38,9.5,"73ae77")
	draw_rect(Rect2(project(-174,-91),Vector2(38,76)*1.97),PAPER,false,1.4)
	stripe(-155,-53,38,.8,"fff8d9")
	draw_circle(project(-155,-53),12.8,PAPER,false,1.5,true)
	for s in [-1,1]:
		draw_rect(Rect2(project(-168,-53+32.5*s-5.5),Vector2(26,11)*1.97),PAPER,false,1.4)
	stripe(-117,-43,10.3,40.2,"fff3d6")
	stripe(-123.8,-43,3.7,10,"e9dbcc")
	stripe(-116,-56.5,8,12.8,"f1bc43")
	stripe(-116,-29.5,8,12.8,"338bd0")
	stripe(-116.1,-43,9.2,16,"a63246")
	stripe(-155,24.5,42,27,"437f76")
	for x in range(-170,-139,6):
		for z in [18,33]:
			stripe(x,z,3.4,5.3,"255992")
			stripe(x,z,3.4,.66,"ffffff")
	stripe(-109,-19,18,3.08,"ffe4ac")
	stripe(-148,27,57,3.16,"ffe4ac")
	stripe(-187,27,16,21,"ba7458")
	for z in [21,26,32]:stripe(-187,z,10,1.4,"ffcc50")
	for r in [[-155.5,-125.68,91,1],[-201,-42.59,1,166.18],[-155.5,40.5,91,1],[-110,-42.225,1,43.37],[-110,11.52,1,57.96]]:
		stripe(r[0],r[1],r[2],r[3],"1b6146")
	for z in [-110,-80]:
		for x in [-101,-85,-69]:
			block(x,z,15,29,"4c9891",2)
			draw_rect(Rect2(project(x-6.5,z-13.4),Vector2(13,26.8)*1.97),PAPER,false,.7)
			stripe(x,z,13,.4,"fffdf0")
			draw_circle(project(x,z),3.5,PAPER,false,.7,true)
			for s in [-1,1]:
				stripe(x,z+10.3*s,5.2,6.2,"eb9d69")
	block(45.32,89,15.32,52,"d9a882",1)
	block(42,-41,25,38,"90bc87",8)
	block(42,-41,20,26,"d1ecc9",12)
	block(42,-41,18,24,"62b9c5",12)
	for z in [-48,-44,-38,-34]:
		stripe(36.5,z,2.5,.6,"a0e2dc")
		stripe(47.5,z+1,2.2,.6,"aaece0")
	stripe(42,-41,2.7,25,"ffefc7")
	draw_circle(project(42,-41),5.8,Color("c23d38"))
	# 西厕所东门前「丁」字口绿化带与中间通道
	block(-73.0,19.7,10.8,5.8,"619654",3)
	block(-73.0,32.3,10.8,7.8,"619654",3)
	stripe(-73.0,25.5,12.6,4.8,"888c90")
	# 操场门口樱花广场四角大樱花树标注
	for cp in [[-94.2,-5.2],[-94.2,4.2],[-73.8,-5.0],[-73.8,4.0]]:
		var cxy=project(cp[0],cp[1])
		draw_circle(cxy+Vector2(1,1.5),4.6,Color("204a453a"),true,-1,true)
		draw_circle(cxy,4.6,Color("f49ab8"),true,-1,true)
		draw_circle(cxy-Vector2(.7,.8),3.0,Color("ffdce8"),true,-1,true)
	for x in [-48,-42,-36,-30,-24,-18,-12,-6,6,12,18,24,30,36,42,48]:
		map_tree(project(x,47),3.2)
	for z in range(-56,36,7):
		map_tree(project(-55,z),3.7)
		map_tree(project(54,z),3.7)
	for bed in game.round_beds:
		var center=project(bed[0],bed[1])
		draw_circle(center,bed[2]*2.3,Color("619654"))
		draw_circle(center,bed[2]*1.65,Color("ff8291"))
		draw_circle(center,1.7,GOLD)
	for t in game.trees:
		var point=project(t[0],t[1])
		map_tree(point,4.2)
	stripe(0,41,109,1.23,"f4d25f")
	block(-115.75,95.5,7.5,6,"c19a72")
	block(-63,69.5,2.2,2.2,"608840")
	stripe(-48,64.89,1.39,4.28,"324846")
	stripe(-48,94,1.39,44,"324846")
	stripe(-51,69.5,11,2.62,"c59d67")
	block(28,-95.5,57.4,15,"e8cd9e")
	for s in [-1,1]:
		for x in [9,19,37,47]:block(x,-95.5+s*3.8,7,1.7,"59966c")
		stripe(82+s*8.67,-112,1.38,29,"996359")
		stripe(82+s*2.67,-126,5.26,1.95,"23383c")
		stripe(21*s,48.1,20.38,3.71,"268674")
	for r in [[-85,-125.7,50,1],[-101,-64,18,1],[-74,-64,28,1],[-60,-104,1,44],[-60,-71,1,14]]:
		stripe(r[0],r[1],r[2],r[3],"1b6146")
	for r in YARD_WALL:stripe(r[0],r[1],maxf(.99,r[2]),maxf(.99,r[3]),"854a3c")
	for side in [-1,1]:
		draw_line(project(58,-95.5+side*3),project(55.3,-95.5+side*1.92),INK,2,true)
	for r in game.layout:
		var x=r[0]
		var z=r[1]
		var w=r[2]
		var d=r[3]
		var roof=roof_color(x,z)
		block(x+1.1,z+1.9,w,d,"31444c3c",3)
		block(x,z+.83,w,d,roof.darkened(.30),2)
		block(x,z-.78,w,d,roof,2)
		if w>10 and d>6:
			stripe(x,z-d*.5+1.5,w-2,.62,"ffffff4c")
		stripe(x,z-d*.5+.4,w-1,.64,"ffdaa9")
		for i in range(int(w/6)):
			stripe(x-w*.5+3+i*6,z+d*.5-1.59,3,1.16,"ffe7ad")
	for r in [[0,58,"求真楼"],[0,26,"揽月楼"],[0,-3,"腾飞楼"],[0,-41,"博闻楼"],[-83,-40,"西餐厅"],[90,-41,"东餐厅"],[-32,-82,"女生公寓"],[28,-79.75,"男生公寓 · 南楼"],[28,-111.25,"男生公寓 · 北楼"],[28,-95,"小院"],[82,-121,"北门"],[108,-3,"澡堂"],[108,12.5,"东厕"],[-97.8,25.5,"西厕"],[-89,105,"志远楼"],[-85,53,"实验楼"],[91,34,"敬业楼"],[78,48,"笃行楼"]]:
		var xy=project(r[0],r[1])
		if r[2]=="西餐厅":xy.y-=18
		label(xy.x-40,xy.y+3,r[2],13,Color("322f31"),80)
	stripe(37.6,92.7,1.75,46.6,"745649")
	stripe(35.23,61.3,2.6,1.32,"745649")
	stripe(45.5,66.5,15.1,5.8,"d9a882")
	for i in range(3):
		var point=project(39.5+i*5.6,66.525)
		draw_polyline(PackedVector2Array([point+Vector2(-2,-3),point+Vector2(1,0),point+Vector2(-2,3)]),INK,1.55,true)
	stripe(45.32,112.73,15.04,4.12,"2f83a2")
	stripe(45.32,115,15.42,1.49,"745649")
	block(45.45,84.39,15.21,7.22,"468ba5",1)
	var compass=Vector2(130,171)
	draw_circle(compass,27,INK,true,-1,true)
	draw_arc(compass,26,0,TAU,48,Color("8cc4bc"),1.2,true)
	label(110,138,"北",16,PAPER,40)
	draw_colored_polygon(PackedVector2Array([compass+Vector2(0,-20),compass+Vector2(-9,9),compass,compass+Vector2(9,9)]),GOLD)
	draw_colored_polygon(PackedVector2Array([compass+Vector2(0,19),compass+Vector2(-7,7),compass,compass+Vector2(7,7)]),SOFT)
	for i in 4:
		var y=246+29*i
		card(103,y-11,11,11,[roof_color(28,-81),roof_color(92,-41),roof_color(0,0),roof_color(108,12)][i],3)
		label(120,y,["宿舍","餐厅","教学","服务"][i],13,PAPER)
	label(105,551,"●   我的寝室" if game.school else "●   已收集",15,GREEN)
	label(105,582,"●   我的班级" if game.school else "●   待收集",15,GOLD)
	label(105,614,"▲   当前位置",15,SOFT)
	label(367,613,"陶 文 西 路",14,INK)
	label(846,303,"中",14,SOFT)
	label(846,329,"华",14,SOFT)
	label(846,355,"北",14,SOFT)
	label(846,381,"路",14,SOFT)
	if game.school:
		var d=game.school
		var r=d.classroom
		var target=project(r[6][0][0],31)
		pin(target,7,GOLD)

		var bed=project(d.spawn.x,d.spawn.z)
		pin(bed,7,GREEN)

		icon(project(game.body.position.x,game.body.position.z),1.34)
		for top in [127,283,401]:
			card(922,top,4,28,GOLD if top==127 else (GREEN if top==283 else SOFT),2)
		for y in [258,377,568]:draw_line(Vector2(934,y),Vector2(1176,y),Color("d2e2e72c"),1.)
		label(940,153,d.class_name_text(),27,GOLD)
		label(940,196,"揽月楼二楼",19,PAPER)
		label(940,236,"从东侧楼梯上楼" if d.grade==9 else "从中间楼梯上楼",17,SOFT)
		label(940,307,"我的寝室",24,GREEN)
		label(940,352,"女生小院 · 一楼" if d.female else "男生小院南楼 · 一楼",18,PAPER)
		label(940,425,"二门通行",23,PAPER)
		label(940,470,"返校直接进门" if d.life.returning else ("已有假条" if d.leave_pass else "出校需假条，返校可进"),17,SOFT)
		label(940,507,"揽月楼一楼东楼梯右侧",17,PAPER)
		label(940,537,"年级办公室申请假条",16,SOFT)
		label(940,605,"查看地图时已暂停计时",16,GOLD)
		return
	var selected=game.map_choice
	var hover=destination(get_local_mouse_position())
	for j in range(game.lookouts.size()):
		var b=jump_box(j)
		var hot=game.sites.size()+j in [selected,hover]
		card(b.position.x,b.position.y,b.size.x,b.size.y,GOLD if hot else Color("315766"),7)
		label(b.position.x,b.position.y+21,game.lookouts[j][0],15,INK if hot else GREEN,b.size.x)
	for i in range(game.sites.size()):
		var c=GREEN if game.visited.has(i) else GOLD
		if i in [selected,hover]:c=PAPER
		var p=pos(i)
		if i in [selected,hover]:draw_circle(p,17,Color("20637e65"),true,-1,true)
		pin(p,10,c)
		label(p.x-13,p.y+5,str(i+1),14,INK,26)
		var y=110+i*35
		if i in [selected,hover]:card(922,y,272,34,Color("427478") if i==hover else Color("365569"),8)
		label(937,y+24,"%02d"%(i+1),15,c)
		label(974,y+25,game.sites[i][0],18,PAPER)
		label(1123,y+24,"已收集" if game.visited.has(i) else "前往",14,c)
	var player=project(game.body.position.x,game.body.position.z)
	icon(player,1.34)
	card(934,610,238,5,Color("385a68"),2)
	if game.visited.size()>0:card(934,610,238.*game.visited.size()/game.sites.size(),5,GREEN,2)
	label(936,639,"纪念章    %02d  /  %02d"%[game.visited.size(),game.sites.size()],18,GOLD)


func guide():
	draw_rect(Rect2(0,0,1280,720),Color("1024379c"))
	card(369,62,542,580,DARK,24)
	label(409,117,"暂停与设置",30)
	button(PAUSE_NOTICE_BTN,"更新公告 · 赞助",true)
	label(410,171,"鼠标 转动视角    按住 Alt 显示指针    滚轮 缩放" if not game.handheld else "左侧移动    推到底奔跑    右侧滑动调视角",16,SOFT)
	label(410,203,"C  查看作息     − / +  调速     M  地图     L  熄灯" if game.school else "WASD 移动  连按两次 W 奔跑  空格 跳跃  E 收集  方向键亦可" if not game.handheld else "点击小地图传送    走近星标后点击收集",16,SOFT)
	var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
	var titles=["V    切换到第三人称" if game.first else "V    切换到第一人称",
		"T    切换到白天" if game.evening else "T    切换到黄昏",
		"B    开启音效" if game.muted else "B    关闭音效",
		"F11    窗口模式" if full else "F11    全屏模式","M    校园地图","R    回到南门"]
	if game.school:
		titles[1]="C    一日作息"
		titles[5]="当前速度   "+game.school.LABELS[game.school.speed]
	for i in range(titles.size()):
		if game.school and i==5:label(646,407,titles[i],17,SOFT,224)
		else:button(option_box(i),titles[i])
	sensitivity()
	if game.school:
		label(410,521,game.school.class_name_text()+"    "+game.Player.NAMES[game.avatar.index]+"      "+game.school.clock(game.school.minute),20,GOLD,460)
		label(410,556,"返回主页将结束本次高三生活",16,SOFT,460)
	else:
		button(CAST_PAUSE,"C   切换角色  ·  "+game.Player.NAMES[game.avatar.index])
		button(NPC_PAUSE,"N   校园 NPC  ·  %d 人"%game.students.size())
		label(410,560,"Tab   隐藏或显示界面        Esc   继续漫游",16,SOFT)
	button(RESUME,"H    继续漫游",true)
	button(HOME,"返回主页")
	button(EXIT,"Q   退出游戏")
	draw_notice_modals()

func sensitivity():
	card(SENS_ROW.position.x,SENS_ROW.position.y,SENS_ROW.size.x,SENS_ROW.size.y,Color("315067"),10)
	label(424,462,"视角灵敏度" if game.handheld else "鼠标灵敏度",17,PAPER,105)
	label(529,462,"%.1f×"%game.mouse_sens,17,GOLD,42)
	for r in [SENS_MINUS,SENS_PLUS]:
		var hot=r.has_point(get_local_mouse_position())
		card(r.position.x,r.position.y,r.size.x,r.size.y,PAPER if hot else Color("3d5f74"),8)
		label(r.position.x,r.position.y+23,"-" if r==SENS_MINUS else "+",20,INK if hot else PAPER,r.size.x)
	card(630,454,186,6,Color("172c3c"),3)
	var kx=sens_x(game.mouse_sens)
	if kx>631:card(630,454,kx-630,6,GOLD,3)
	draw_circle(Vector2(kx,457),11,INK)
	draw_circle(Vector2(kx,457),8.5,GOLD)

const LATER=Rect2(408,411,202,62)
const DOWNLOAD=Rect2(630,411,242,62)
func _draw():
	if game==null:return
	if game.available!="":
		draw_rect(Rect2(Vector2.ZERO,size),Color("081a2eaa"))
		card(366,211,548,298,INK,26)
		label(408,273,"放学以后    /    新版本",21,GOLD)
		label(408,333,"发现新版本  "+game.available,34)
		var update=game.updater
		var action="立即更新"
		if update:action="下载中" if update.busy else ("手动下载" if update.failed else "打开安装包")
		label(408,376,update.message if update else "当前版本  "+game.VERSION+"     ·     直接更新到最新版",18,SOFT)
		card(408,411,202,62,Color("315067"),16)
		card(630,411,242,62,GOLD,16)
		label(408,450,"取消" if update and update.busy else "稍后",22,PAPER,202)
		label(630,450,action,22,INK,242)
		return
	if game.home:
		if not game.picker.visible:draw_home()
		return
	if game.school:
		mouse_default_cursor_shape=CURSOR_POINTING_HAND if button_key(get_local_mouse_position())!=KEY_NONE else CURSOR_ARROW
		if game.school.minute>=1350:draw_rect(Rect2(0,0,1280,720),Color("07193965"))
		if game.school.life.home_seconds>0:
			var d=game.school
			draw_rect(Rect2(0,0,1280,720),Color("102638"))
			label(0,243,"放学以后   /   短假",20,MINT_DAY,1280)
			label(0,332,"在家休息中",49,PAPER,1280)
			label(0,400,"明早 06:00 从二门返校" if d.life.overnight else "休息三小时，"+d.clock(d.life.return_at)+" 从二门返校",23,GOLD,1280)
			card(445,458,390,7,Color("466174"),3)
			card(445,458,390*(1.-d.life.home_seconds/3.),7,MINT_DAY,3)
			return
		if game.school.picking:
			draw_classes()
			return
		if game.school.sleeping:
			draw_sleep()
			return
		if game.school.timetable:
			draw_schedule()
			return
	if game.current<0:return
	mouse_default_cursor_shape=CURSOR_POINTING_HAND if button_key(get_local_mouse_position())!=KEY_NONE else CURSOR_ARROW
	if game.picker.visible:return
	if game.map_on:
		chart()
		return
	if game.paused:
		guide()
		return
	if game.clean:return
	var i=game.current
	card(26,25,215,71,DARK,16)
	card(40,41,5,38,GOLD,2)
	label(58,53,"新 郑 实 验 高 中",14,SOFT)
	var me=Vector2(game.body.position.x,game.body.position.z)
	var place=game.sites[i][0]
	if absf(me.x)<36 and me.y>35.5 and me.y<98:
		if me.y>=42 or cos(game.yaw)<-.18:place="求真楼"
		else:place="揽月楼"
	if absf(me.x)<=52 and me.y>=21 and me.y<=33.4:place="揽月楼"
	if absf(me.x)<=56 and me.y>=-8 and me.y<=4.4:place="腾飞楼"
	if (44<=absf(me.x) and absf(me.x)<52 and me.y>=21 and me.y<33.24) or (48<=absf(me.x) and absf(me.x)<56 and me.y>=-8 and me.y<4.24):
		place="教师办公室"
	if me.x<-47 and me.y>64 and me.y<116:place="志远楼"
	if me.x>=-47 and me.x<-34 and absf(me.y-69.5)<5:place="志远楼"
	if me.x>=80 and me.x<=120 and me.y> -10 and me.y<21:place="公共澡堂" if me.y<4 else "东厕所"
	if me.x> -110 and me.x< -74 and me.y>17 and me.y<34:place="西厕所"
	if me.x>1 and me.x<57 and me.y< -69:place="男生公寓"
	if me.x< -1 and me.x> -58 and me.y< -69:place="女生公寓"
	var dorm_floor=clampi(floori((game.body.position.y+.1)/3.6)+1,1,5)
	if absf(me.x-28)<28.7 and minf(absf(me.y+111.25),absf(me.y+79.75))<8.25:
		place="男生公寓 "+str(dorm_floor)+"F"
	if absf(me.x+32)<25.5 and minf(absf(me.y+110),absf(me.y+81))<7.5:
		place="女生公寓 "+str(dorm_floor)+"F"
	if absf(me.x+83)<18.8 and absf(me.y+40)<18:place="西餐厅 "+str(dorm_floor)+"F"
	if absf(me.x-112)<10.7 and absf(me.y+81)<8.25:place="女生公寓 "+str(dorm_floor)+"F"
	if me.x>71 and me.x<93 and me.y< -96.5:place="北门"
	if me.x> -111 and me.x< -59 and me.y< -62:place="篮球场"
	if (me.x>37.6 and me.x<64 and me.y>49 and me.y<115) or (me.x>53 and me.x<103 and me.y>44.53 and me.y<88.53):
		place="笃行楼"
		var level=clampi(floori(game.body.position.y/3.6),0,4)
		for room in game.rooms:
			if room[4]==level and me.x>=room[0] and me.x<room[2] and me.y>=room[1] and me.y<room[3]:
				place=room[5]
				break
	if me.x>=-126 and me.x< -112 and absf(me.y+43)<20 and game.body.position.y>.3:
		place="主席台" if absf(me.y+43)<7.2 else "运动场看台"
	if me.x< -134 and me.x> -176 and me.y>=11 and me.y<=38:place="乒乓球区"
	if me.x< -179 and me.x> -195 and me.y>=16 and me.y<=38:place="健身区"
	if abs(me.x+110)<6 and abs(me.y+19)<3:place="操场小门"
	if me.x>70 and me.x<114 and me.y> -60 and me.y< -22:
		place=["东餐厅 1F","东餐厅 2F","三楼礼堂"][clampi(floori((game.body.position.y+.1)/3.6),0,2)]
	if game.in_restroom():place="卫生间"
	if game.near_water():place="饮水间"
	if game.school and game.school.office(game.body.position):place="年级办公室"
	if game.school and game.school.in_class(game.body.position):place=game.school.class_name_text()
	label(57,81,place,23)
	label(174,79,"深夜" if game.school and game.school.minute>=1350 else ("黄昏" if game.evening else "晴"),15,PAPER if TIME.has_point(get_local_mouse_position()) else GOLD,60)
	if not game.school:
		var stamps=stamps_rect()
		card(stamps.position.x,stamps.position.y,stamps.size.x,stamps.size.y,Color("365569") if stamps.has_point(get_local_mouse_position()) else DARK,14)
		label(stamps.position.x+18,stamps.position.y+31,"★",21,GOLD)
		label(stamps.position.x+48,stamps.position.y+30,"校园纪念章",16)
		label(stamps.position.x+142,stamps.position.y+31,"%02d / %02d"%[game.visited.size(),game.sites.size()],16,GOLD)
	var mini=minimap_rect()
	card(mini.position.x,mini.position.y,mini.size.x,mini.size.y,Color("365569") if mini.has_point(get_local_mouse_position()) else DARK,17)
	var origin=mini.position+Vector2(95,75)
	var frame=Rect2(mini.position+Vector2(10,11),Vector2(170,129))
	draw_rect(frame,Color("24515a"))
	for col in range(1,8):
		var x=frame.position.x+col*21
		draw_line(Vector2(x,frame.position.y),Vector2(x,frame.end.y),Color("a1ebff0d"))
	for row in range(1,6):
		var y=frame.position.y+row*21
		draw_line(Vector2(frame.position.x,y),Vector2(frame.end.x,y),Color("a1ebff0d"))
	for r in [[-85,-94.7,50,62,"206c5b"],[-85,-94.7,47,59,"449a88"],[82,-110,17.6,32,"506170"],[36,-95.5,72,6,"506170"],[-155,-53,55,115,"c52b39"],[-155,-53,43,103,"40755c"],[-117,-56.5,10,13,"edb942"],[-117,-43,10,14,"bc4551"],[-117,-29.5,10,13,"3692ce"],[-155,24.5,42,27,"328d9b"],[-187,27,16,21,"ba7458"],[-110,-42.225,2,43.37,"206c5b"],[-110,11.52,2,57.96,"206c5b"],[-155.5,40.5,91,2,"206c5b"],[-201,-42.59,2,166.18,"206c5b"],[-155.5,-125.68,91,2,"206c5b"],[42,-41,19,25,"35899a"],[42,-41,2.8,25,"d8caa6"],[-73,19.7,10.8,5.8,"3b7b56"],[-73,32.3,10.8,7.8,"3b7b56"],[-73,25.5,12.6,4.8,"506170"],[-91,12.5,58,8,"506170"],[14,13,152,10,"506170"],[86,20,8,15,"506170"],[104,24.5,36,6,"506170"],[-105,-46,8,124,"506170"],[-5,41,241,8,"506170"],[-5,-14,241,8,"506170"],[-5,-65,241,8,"506170"],[60,-4,8,239,"506170"],[-63,-4,8,239,"506170"]]:
		var rc=Rect2(origin+(Vector2(r[0]-r[2]*.5,r[1]-r[3]*.5)-me)*.87,Vector2(r[2],r[3])*.87).intersection(Rect2(mini.position.x+10,mini.position.y+11,170,129))
		if rc.has_area():draw_rect(rc,Color(r[4]))
	for r in game.layout+YARD_WALL+[[-48,56.76,1.6,20.5],[-48,94,1.6,44],[82,-126,11,1.6],[37.6,92.7,1.35,46.6],[35.2,61.3,2.6,1.32],[45.32,115,15.42,1.49]]:
		var p=origin+(Vector2(r[0],r[1])-me)*.87
		var rect=Rect2(p-Vector2(r[2],r[3])*.435,Vector2(r[2],r[3])*.87).intersection(Rect2(mini.position.x+10,mini.position.y+11,170,129))
		if rect.has_area():
			var color=roof_color(r[0],r[1]) if minf(r[2],r[3])>2. else Color("a2b1ac")
			draw_rect(rect,color)
			if rect.size.y>4:draw_line(Vector2(rect.position.x,rect.end.y-1),rect.end-Vector2(0,1),color.darkened(.34),1.5)
	for j in range(0 if game.school else game.sites.size()):
		var p=origin+(Vector2(game.sites[j][4],game.sites[j][5])-me)*.87
		if frame.grow(-5).has_point(p):
			draw_circle(p,5.,INK,true,-1,true)
			draw_circle(p,3.7,GREEN if game.visited.has(j) else GOLD,true,-1,true)
	icon(origin,1.1)
	draw_rect(frame,Color("e4fffa47"),false,1.)
	draw_circle(frame.position+Vector2(157,14),11,INK,true,-1,true)
	label(mini.position.x+159,mini.position.y+30,"北",13,PAPER)
	if game.handheld or game.school:
		if game.school:card(1064,199,190,29,DARK,7)
		label(mini.position.x,mini.position.y+196,"校园地图  ↗",15,SOFT,190)
	else:
		label(44,681,"M    校园地图",16)
		label(175,681,"↗",18,GOLD)
	if game.wash_left>0:
		if not game.fun_mode:
			draw_rect(Rect2(0,0,1280,720),Color("0e2133"))
			label(0,347,"如厕中" if game.wash_left>.65 else "正在洗手",28,PAPER,1280)
			card(486,388,308,8,Color("435d70"),4)
			card(486,388,308*(1.-game.wash_left/2.),8,MINT_DAY,4)
			return
		if game.wash_dirty:
			card(460,118,360,56,DARK,16)
			label(460,154,"这个也太臭了吧",24,GOLD,360)
		card(450,554,380,82,DARK,18)
		label(450,588,"如厕中……",21,PAPER,380)
		card(486,608,308,10,Color("435d70"),5)
		card(486,608,308*(1.-game.wash_left/game.WASH_DURATION),10,MINT_DAY,5)
		if game.school:draw_day()
		return
	if game.fun_mode and game.player_hurt_t>0.0:
		var a=clampf(game.player_hurt_t/0.45,0.0,1.0)*0.32
		draw_rect(Rect2(0,0,1280,720),Color(0.95,0.18,0.18,a))
	# 玩家生命值血条（仅更多玩法与重回高三模式显示，纯净赏景隐藏）
	if game.fun_mode:
		var hp_col=MINT_DAY if game.player_hp>55 else (GOLD if game.player_hp>25 else Color("ff6b6b"))
		var hp_x=26 if not game.school else 1064
		var hp_y=212 if not game.school else 284
		card(hp_x,hp_y,190,38,DARK,12)
		label(hp_x+12,hp_y+25,"生命 %d"%roundi(game.player_hp),14,hp_col)
		card(hp_x+76,hp_y+14,102,10,Color("435d70"),5)
		if game.player_hp>0.5:card(hp_x+76,hp_y+14,1.02*game.player_hp,10,hp_col,5)
	if game.crouching:
		var cy=(258 if game.fun_mode else 212) if not game.school else 330
		var cx=26 if not game.school else 1064
		card(cx,cy,188,34,DARK,10)
		label(cx,cy+23,"蹲下中 · Ctrl 起身",14,MINT_DAY,188)
	# Reserve the top centre for the period and task. Stack transient alerts underneath.
	var line_y=134 if game.school else 18
	if game.rescue_t>0.0:
		card(380,line_y,520,42,Color("a83232e6"),14)
		label(380,line_y+28,"全体老师飞奔护教资中！同学千万别想不开！",18,GOLD,520)
		line_y+=50
	elif game.school and game.school.director.hunting:
		card(410,line_y,460,38,Color("8f2d2de0"),12)
		label(410,line_y+25,"警告：迟到/逃课中！石主任正在全校找你！",16,GOLD,460)
		line_y+=46
	if game.target_npc_ttl>0.0 and game.target_npc_id>=0:
		var thp:float=float(game.npc_hp.get(game.target_npc_id,100.0))
		card(490,line_y,300,40,DARK,12)
		label(506,line_y+26,game.Player.NAMES[game.target_npc_id]+"  HP %d"%roundi(thp),15,GOLD)
		card(648,line_y+15,126,10,Color("435d70"),5)
		if thp>0.5:card(648,line_y+15,1.26*thp,10,Color("ff6b6b"),5)
		line_y+=48
	if game.chat.active_ttl>0.0 and game.chat.active_text!="":
		var lines=wrap_lines(game.chat.active_name+"："+game.chat.active_text,27)
		var bh=26+lines.size()*26
		var by=532-bh if game.school else maxi(58,line_y)
		card(320,by,640,bh,DARK,15)
		for li in range(lines.size()):
			label(336,by+30+li*26,lines[li],17,PAPER,608)
	if game.near_water():
		button(REST,"点击或按 E    接水",true)
	elif game.in_restroom():
		if not game.fun_mode:
			button(REST,"点击或按 E    上厕所",true)
		else:
			var in_pub=game.toilet_poop!=null and game.toilet_poop.in_public_toilet(game.body.position)
			var has_stall=(not in_pub) or game.toilet_poop.get_stall_at(game.body.position)>=0
			button(REST,"点击或按 E    上厕所" if has_stall else "请走进蹲坑隔间再按 E",has_stall)
	elif game.houzi_run:
		card(460,line_y,360,36,DARK,12)
		label(460,line_y+24,"猴子减肥 · %d m · 张旭：%s"%[roundi(game.houzi_dist),game.houzi_chant],15,GOLD,360)
		button(REST,"点击或按 E    结束猴子减肥",true)
	elif game.in_playground():
		button(REST,"点击或按 E    召集猴子减肥跑步",true)
	elif game.chat.nearest_id>=0:
		button(REST,"单按 E    和"+game.chat.nearest_name+"聊天",true)
	draw_furniture()
	if game.school:
		draw_day()
		button(VIEW,"V   切换人称")
		button(SETTINGS,"H   暂停与设置")
		if game.handheld:draw_stick()
		return
	var notice=collect_rect()
	if game.timer>0:
		card(notice.position.x-7,notice.position.y,notice.size.x+7,46,DARK)
		label(notice.position.x-7,notice.position.y+30,game.toast,19,GOLD,notice.size.x+7)
	elif can_collect():
		button(notice,"E    收集  ·  "+game.sites[game.nearest][0])
	if game.started and me.x< -33 and me.x> -67 and absf(me.y-69.5)<3.1 and sin(game.yaw)>.51:
		card(426,29,428,43,DARK)
		label(426,57,"穿过铁门，沿浅色步道左转前往志远楼",17,PAPER,428)
	if game.started and i==0 and me.y>114 and abs(me.x)<13.7:
		card(461,29,358,43,DARK)
		label(461,57,"从校名石左侧或右侧进入校园",17,PAPER,358)
	if game.handheld:
		draw_stick()
		if not game.started:
			card(328,24,624,50,DARK,15)
			label(328,56,"左侧移动   ·   推到底奔跑   ·   右侧滑动调视角",20,PAPER,624)
	elif not game.started:
		card(391,24,498,50,DARK,15)
		label(391,56,"鼠标转动视角    ·    WASD 移动    ·    连按两次 W 奔跑",18,PAPER,498)
	button(CAST,"C  切换角色  ·  "+game.Player.NAMES[game.avatar.index])
	button(NPC,"N  校园 NPC  ·  %d 人"%game.students.size())
	button(VIEW,"V   切换人称")
	button(SETTINGS,"H   暂停与设置")

var home_shade:GradientTexture2D
func draw_home():
	if not home_shade:
		home_shade=GradientTexture2D.new()
		home_shade.width=512
		home_shade.height=4
		home_shade.gradient=Gradient.new()
		home_shade.gradient.offsets=PackedFloat32Array([0.,.27,.55,.85,1.])
		home_shade.gradient.colors=PackedColorArray([Color("081f35fa"),Color("0c2c43ee"),Color("0d304852"),Color("10284008"),Color("10284013")])
	draw_texture_rect(home_shade,Rect2(0,0,1280,720),false)
	mouse_default_cursor_shape=CURSOR_POINTING_HAND if button_key(get_local_mouse_position())!=KEY_NONE else CURSOR_ARROW
	var plane=Vector2(88,96+sin(game.home_time*1.45)*3.)
	draw_set_transform(plane)
	draw_colored_polygon(PackedVector2Array([Vector2(0,19),Vector2(52,0),Vector2(37,45),Vector2(22,32),Vector2(13,41),Vector2(13,27)]),GOLD)
	draw_colored_polygon(PackedVector2Array([Vector2(0,19),Vector2(52,0),Vector2(13,27)]),PAPER)
	draw_colored_polygon(PackedVector2Array([Vector2(13,27),Vector2(44,7),Vector2(19,32),Vector2(13,41)]),Color("d88d2b"))
	draw_set_transform(Vector2.ZERO)
	label(158,120,"新郑实验高中",23,PAPER)
	label(82,226,"放学以后",86,PAPER)
	card(88,252,66,5,GOLD,2)
	var m_titles=["纯净赏景","更多玩法","重回高三","厕所风云 · 节奏整活"]
	var m_subs=["只看优美校园景色与 NPC，无恶搞整活","自由探索 + 全部趣味整活与隐藏彩蛋","高三真实作息 + 全部更多玩法体验","节奏天国风！蹲坑防守 / 捅门整活 / 极限憋笑"]
	for i in MODES.size():
		var r=MODES[i]
		var y=r.position.y
		var h=r.size.y
		var active=i==game.home_choice
		var ink=INK if active else PAPER
		card(86,y,410,h,GOLD if active else Color("b5dce077"),15)
		if not active:card(88,y+2,406,h-4,Color("19394f"),13)
		var c=Vector2(132,y+h*0.5)
		draw_circle(c,21,Color("ffeaac") if active else Color("30556b"))
		if i==0:
			draw_arc(c,12,0,TAU,36,ink,2,true)
			var d=Vector2(6,-9)
			draw_colored_polygon(PackedVector2Array([c+d,c+Vector2(-4,-2),c-d,c+Vector2(4,2)]),ink)
		elif i==1:
			draw_arc(c,11,0,TAU,32,ink,2,true)
			draw_circle(c,4,ink)
		elif i==2:
			for side in [-1,1]:
				var v=Vector2(side*11,0)
				draw_polyline(PackedVector2Array([c+Vector2(0,-8),c+v+Vector2(0,-10),c+v+Vector2(0,8),c+Vector2(0,10),c+Vector2(0,-8)]),ink,2,true)
		else:
			# 音符图标（节奏整活模式）
			draw_circle(c+Vector2(-4,6),5,ink)
			draw_line(c+Vector2(1,6),c+Vector2(1,-10),ink,2.4)
			draw_line(c+Vector2(1,-10),c+Vector2(10,-6),ink,2.8)
		label(172,y+32,m_titles[i],22,ink)
		label(172,y+56,m_subs[i],13,Color("334c55") if active else SOFT)
		draw_polyline(PackedVector2Array([Vector2(455,y+h*0.5-6),Vector2(463,y+h*0.5),Vector2(455,y+h*0.5+6)]),ink,2.6,true)
	if not game.handheld:label(88,608,"↑ ↓  选择模式        回车  确认",15,SOFT)
	label(88,655,"退出游戏" if game.handheld else "Q   退出游戏",17,GOLD if QUIT_HOME.has_point(get_local_mouse_position()) else PAPER)
	button(NOTICE_BTN,"更新公告 · 赞助",true)
	card(1137,632,103,42,Color("112d41c9"),21)
	label(1137,659,"v"+game.VERSION,16,PAPER,103)
	draw_notice_modals()

func draw_notice_modals():
	if game.home_panel==1:
		draw_rect(Rect2(0,0,1280,720),Color("071828c8"))
		card(290,82,700,548,Color("122c40fc"),22)
		label(328,132,"更新公告栏",26,GOLD)
		label(488,130,"放学以后  ·  "+game.VERSION,16,SOFT)
		card(316,151,648,78,Color("20505b"),13)
		label(336,182,"志远楼开放  ·  和理亦非一起赶早读",20,GOLD)
		label(336,211,"从铁门旁的小花坛走进长廊，去四层教学楼里找找新教室。",15,PAPER)
		var logs=[
			"志远楼四层共开放 20 间教室。西翼两间大教室隔着宽走廊相对。",
			"东端楼梯移到最左侧，原址改为独立的卫生间和饮水间。靠近水机接水。",
			"会议大厅前道路拓宽，电话亭连成一排。三种玩法都能看到新校园。",
			"新增可选角色理亦非。戴银色圆框眼镜，扎侧马尾，穿黑白拼色外套。",
			"重回高三里，同学们提早分批出发，走得更快，路线和步速各不相同。",
			"早读时间和任务分区显示，提醒与对话不再遮挡。地图配色也已统一。"
		]
		for i in logs.size():
			var y=266+i*46
			label(328,y,"%02d"%(i+1),15,GREEN)
			label(365,y,logs[i],15,PAPER)
			if i<logs.size()-1:draw_line(Vector2(329,y+16),Vector2(949,y+16),Color("a2dfed21"))
		if game.notice_wait>0.0:
			var sec=ceili(game.notice_wait)
			card(NOTICE_OK_BTN.position.x,NOTICE_OK_BTN.position.y,NOTICE_OK_BTN.size.x,NOTICE_OK_BTN.size.y,Color("3b5263"),12)
			label(NOTICE_OK_BTN.position.x,NOTICE_OK_BTN.position.y+31,"请阅读公告 (%ds)"%sec,16,SOFT,NOTICE_OK_BTN.size.x)
		else:
			button(NOTICE_OK_BTN,"我已阅读，关闭公告",true)
		button(DONATE_BTN,"助力联机服务器",true)
	elif game.home_panel==2:
		draw_rect(Rect2(0,0,1280,720),Color("071828d8"))
		card(340,64,600,592,Color("122c40fc"),22)
		label(340,108,"助力校园联机服务器计划",23,GOLD,600)
		label(340,138,"所有赞助将用于租用联机服务器，期待和大家在线上母校重逢",14,PAPER,600)
		label(340,162,"自愿随心，点滴心意都是加速联机版上线的动力",13,SOFT,600)
		# Keep the white border, code and payee at their native resolution.
		draw_texture_rect_region(DONATION_QR,Rect2(472,181,336,356),Rect2(102,138,336,356))
		label(340,565,"微信扫码赞助",16,SOFT,600)
		label(372,612,"有任何创意或建议，欢迎随时联系我们一起共创",14,SOFT)
		button(DONATE_BACK,"返回公告",true)

func draw_stick():
	for center in [game.move_pad,game.jump_at]:
		var radius=104 if center==game.move_pad else 52
		draw_circle(center,radius,Color("102c3e82"))
		draw_arc(center,radius,0,TAU,64,Color("ffffff80"),2,true)
	draw_circle(game.move_pad+game.stick*74,33,Color("fff9e8bf"))
	label(817,545,"跳跃",23,PAPER,140)
const EIGHT=Rect2(346,302,282,136)
const NINE=Rect2(652,302,282,136)
const CLASS_BACK=Rect2(524,481,232,50)
const SLOWER=Rect2(40,635,55,46)
const FASTER=Rect2(202,635,55,46)
const DAY_OPEN=Rect2(26,107,215,50)
const CLOSE_DAY=Rect2(951,100,196,48)
const NIGHT_PLAY=Rect2(985,303,266,48)
const NIGHT_CHAT=Rect2(985,361,266,48)
const NIGHT_SLEEP=Rect2(985,419,266,48)
const SOCIAL=Rect2(466,489,348,52)
const REST=Rect2(485,560,310,54)
const WAKE=Rect2(438,431,404,64)
const SLEEP_HOME=Rect2(523,518,234,49)

func draw_classes():
	var d=game.school
	draw_rect(Rect2(0,0,1280,720),Color("071c2c75"))
	card(300,152,680,416,DARK,30)
	label(346,213,game.Player.NAMES[game.avatar.index]+"    /    "+("女生寝室" if d.female else "男生寝室")+"    ·    06:00",20,MINT_DAY,588)
	label(346,269,"选择班级",36,PAPER,588)
	for r in [EIGHT,NINE]:
		var eight=r==EIGHT
		var active=(d.grade==8)==eight
		var hot=r.has_point(get_local_mouse_position())
		card(r.position.x,302,282,136,PAPER if hot else (GOLD if active else Color("32536a")),19)
		label(r.position.x,363,"高三八班" if eight else "高三九班",30,INK if active or hot else PAPER,282)
		label(r.position.x,404,"揽月楼二楼   ·   靠中间楼梯" if eight else "揽月楼二楼   ·   靠东侧楼梯",16,INK if active or hot else SOFT,282)
	button(CLASS_BACK,"返回选择学生")

const MINT_DAY=Color("89e2c5")
func mate_box(i):
	return Rect2(400+(i%2)*246,216+floori(i/2.)*62,232,51)

func draw_day():
	var d=game.school
	var life=d.life
	card(26,370,246,61,DARK,14)
	label(42,395,"睡眠 %d    困意 %d"%[roundi(life.sleep),100-roundi(life.sleep)],16,GOLD if life.sleep<35 else MINT_DAY)
	var state="走不动，停下歇歇" if life.exhausted else ("无法奔跑" if life.fatigue>=80 else "正常")
	label(42,419,"疲劳 %d   "%roundi(life.fatigue)+state,16,GOLD if life.fatigue>=80 else SOFT)
	if life.choosing:
		card(373,145,534,406,DARK,22)
		label(373,191,"想喊谁？",24,PAPER,534)
		for i in d.group.mates.size():
			button(mate_box(i),str(i+1)+"    "+game.Player.NAMES[d.group.mates[i]],true)
	elif d.minute>=1350 and d.in_bedroom(game.body.position) and life.buddy<0:
		button(NIGHT_PLAY,"P    收起游戏" if life.playing else "P    偷偷玩",true)
	if life.playing:
		card(396,203,488,183,DARK,18)
		label(396,249,"夜间挑战    ·    连中 %d 次"%life.wins,20,GOLD,488)
		label(396,294,"按下数字 %d    每连中五次心情 +3"%life.puzzle,20,PAPER,488)
		for i in 3:button(Rect2(434+i*145,320,130,48),str(i+1),true)
	var tint=MINT_DAY if life.mood>=25 else Color("ffac87")
	card(26,438,246,49,DARK,14)
	label(42,470,"心情 %d"%roundi(life.mood),17,tint)
	card(150,458,104,9,Color("435d70"),4)
	if life.mood>1:card(150,458,life.mood*1.04,9,tint,4)
	if life.can_nap(game):button(SOCIAL,"Z   抬头" if life.napping else "Z   趴桌休息",true)
	elif life.buddy>=0:
		card(382,209,516,59,PAPER,16)
		var words="我    "+life.line if life.talking>1.9 else game.Player.NAMES[life.buddy]+"    "+life.answer
		if life.invitation:
			words=game.Player.NAMES[life.buddy]+"    "+life.line
			button(Rect2(434,320,130,48),"1   东餐厅",true)
			button(Rect2(579,320,130,48),"2   西餐厅",true)
		elif life.answer.begins_with("我想去") or life.answer.begins_with("去西") or life.answer.begins_with("我还没"):words="我    "+life.answer
		label(382,246,words,20,INK,516)
	elif life.choosing:button(SOCIAL,"J    取消")
	elif life.nearby>=0:button(NIGHT_CHAT if d.minute>=1350 else SOCIAL,"J    选择舍友" if d.minute>=1350 else "J   和"+game.Player.NAMES[life.nearby]+"说话",true)
	if life.visit>0:
		card(355,211,570,94,PAPER,15)
		label(379,246,"燕燕   ·   班主任",18,Color("296d74"))
		label(379,282,"最近看你有点没精神，愿意聊聊吗？" if life.visit>4 else "累了就歇一歇，有什么难处随时来找我。",21,INK)
	var boss=d.director
	var food=d.food
	var tone=Color("ff996c") if food.hunger>=70 else MINT_DAY
	card(26,494,246,49,DARK,14)
	label(42,526,"饥饿度 %d%%"%int(food.hunger),17,tone)
	card(150,514,104,9,Color("435d70"),4)
	if food.hunger>1:card(150,514,food.hunger*1.04,9,tone,4)
	if food.donor>=0:
		card(418,202,444,45,DARK)
		label(418,232,game.Player.NAMES[food.donor]+"给你送面包来了",19,GOLD,444)
	if d.title() in d.BREAKS:
		var c=food.counter(game.body.position)
		if food.dining:button(REST,"E   吃好起身",true)
		elif not c.is_empty() and food.eaten!=d.title():button(REST,"E   选择 "+c[3],true)
	card(26,166,215,74,DARK,15)
	label(40,194,"高三年级主任   ·   石主任",17,PAPER)
	label(40,223,"怒气 %d%%"%boss.anger,16,GOLD)
	card(133,211,93,9,Color("435d70"),4)
	if boss.anger>0:card(133,211,.93*boss.anger,9,Color("ef835b"),4)
	if boss.ttl>0:
		draw_colored_polygon(PackedVector2Array([Vector2(60,254),Vector2(69,240),Vector2(80,254)]),PAPER)
		card(26,253,284,57,PAPER,15)
		label(26,289,boss.bubble,19,INK,284)
	button(DAY_OPEN,"C  作息   ·   "+d.class_name_text())
	card(26,553,246,142,DARK,18)
	label(42,583,"第 %d 天    /    "%d.day+game.Player.NAMES[game.avatar.index],17,SOFT)
	label(40,625,d.clock(d.minute),40,PAPER)
	label(167,619,"校园时间",17,GOLD)
	button(SLOWER,"−")
	button(FASTER,"+")
	label(95,665,d.LABELS[d.speed],21,GOLD,107)
	card(353,25,574,99,DARK,18)
	label(372,65,d.display_title(),24,PAPER)
	label(679,63,d.clock(d.periods[d.slot][0])+"  –  "+d.clock(d.periods[mini(d.slot+1,d.periods.size()-1)][0]),18,GOLD,237)
	label(372,103,d.hint(game.body.position),18,MINT_DAY if d.reading or d.in_class(game.body.position) else SOFT)
	if game.timer>0:
		card(430,318,420,49,DARK)
		label(430,350,game.toast,19,GOLD,420)
	if d.office(game.body.position) or d.leave_pass or not d.signed_by.is_empty():
		card(26,321,215,43,DARK)
		label(26,349,"假条   ·   可通行一次" if d.leave_pass else "假条签字   %d / 2"%d.signed_by.size(),17,GOLD,215)
	var id=d.signer(game.body.position)
	var door=d.lessons_today.door(game.body.position)
	if door>0 and not d.exercise():button(REST,"G    查看"+("八班" if door==8 else "九班")+"课表",true)
	if d.exercise() and not d.group.joined:button(REST,"E   加入跑操",true)
	elif id>=0 and not d.exercise():button(REST,"E   找"+game.Player.NAMES[id]+"申请假条",true)
	if d.minute>=1320 and d.in_bedroom(game.body.position) and not life.choosing:button(NIGHT_SLEEP if d.minute>=1350 else REST,"L    停止静心" if life.calming else ("L    静心" if life.mood<25 else "L    睡到明早"),true)
	if not game.handheld:
		card(282,646,131,43,DARK)
		label(282,674,"− / +  调速",16,PAPER,131)
	if life.away:
		card(1063,233,191,41,DARK)
		label(1063,260,"南大门   ·   %d m"%roundi(Vector2(16.5-game.body.position.x,115-game.body.position.z).length()),17,GOLD,191)
		return
	if d.title() in d.BREAKS and food.eaten!=d.title():
		var east=game.body.position.x>0
		var goal=Vector2(110,-41) if east else Vector2(-83,-52)
		var offset=goal-Vector2(game.body.position.x,game.body.position.z)
		card(1063,233,191,41,DARK)
		label(1063,260,("东餐厅" if east else "西餐厅")+"   ·   %d m"%roundi(offset.length()),17,GOLD,191)
		draw_circle(minimap_rect().position+Vector2(95,75)+(offset*.87).limit_length(59.),5,GOLD)
		return
	if d.exercise():
		card(1063,233,191,41,DARK)
		label(1063,260,d.class_name_text()+"   ·   "+("已入队" if d.group.joined else "集合"),16,GOLD,191)
		return
	var target=d.spawn if d.minute>=1320 or (d.minute>=740 and d.minute<820) else Vector3(d.classroom[6][0][0],3.66,31)
	var delta=Vector2(target.x-game.body.position.x,target.z-game.body.position.z)
	var center=minimap_rect().position+Vector2(95,75)
	var dot_at=center+(delta*.87).limit_length(59.)
	if delta.length()>12:
		draw_circle(dot_at,7,INK)
		draw_circle(dot_at,5,GOLD)
	card(1063,233,191,41,DARK)
	var arrived=d.in_bedroom(game.body.position) if target==d.spawn else d.in_class(game.body.position)
	label(1063,260,("寝室" if target==d.spawn else "本班")+("   ·   已到达" if arrived else "   ·   %d m"%roundi(delta.length())),17,GOLD,191)

func draw_sleep():
	var d=game.school
	draw_rect(Rect2(0,0,1280,720),Color("07182afb"))
	label(0,192,"第 %d 天    ·    "%d.day+d.clock(d.minute),22,GOLD,1280)
	label(0,280,"处理你！请回家" if d.director.sent_home else "熄灯休息",46,PAPER,1280)
	label(0,338,"早读 %d / 40 分钟    ·    晚读 %d / 20 分钟"%[floori(d.read_time+.001),floori(d.evening_read+.001)],21,MINT_DAY,1280)
	label(0,383,"石主任已通知家长，今天提前结束" if d.director.sent_home else ("巡夜被发现，明早去办公室" if d.life.reported else "明早六点起床    ·    休息 %d 分钟"%ceili(1800.-d.minute)),18,SOFT,1280)
	button(WAKE,"次日 06:00    ·    二门返校" if d.director.sent_home else "下一天    ·    06:00 起床",true)
	button(SLEEP_HOME,"返回主页")

func draw_schedule():
	var d=game.school
	var posted=d.lessons_today.posted
	if posted:
		draw_courses(d,posted)
		return
	draw_rect(Rect2(0,0,1280,720),Color("071c2ca2"))
	card(84,63,1112,594,DARK,25)
	label(126,137,"一日作息",32,PAPER)
	label(330,134,d.class_name_text()+"    /    第 %d 天    ·    "%d.day+d.clock(d.minute),20,MINT_DAY)
	button(CLOSE_DAY,"C   继续")
	for col in 3:
		var x=125+348*col
		label(x,191,["上午","午后","晚间"][col],21,GOLD)
		var row=0
		for i in d.periods.size()-1:
			var period=d.periods[i]
			var t=period[0]
			if (0 if t<720 else (1 if t<1080 else 2))!=col:continue
			var y=222+28*row
			if i==d.slot:card(x-9,y-23,322,29,Color("326061"),7)
			label(x,y,d.clock(t),17,MINT_DAY if i==d.slot else SOFT)
			var subject=d.lessons_today.caption(d.grade,t)
			label(x+86,y,period[1] if subject=="" else subject,17,GOLD if i==d.slot else PAPER)
			row+=1
	label(125,627,"时间已暂停    ·    默认 0.25×，现实 4 秒为校园 1 分钟    ·    按 − / + 调速",16,SOFT)

const USE_FURNITURE=Rect2(444,629,231,55)
const CYCLE_FURNITURE=Rect2(686,629,151,55)
func draw_furniture():
	if game.school and (game.school.exercise() or game.school.life.dozing):return
	var f=game.furniture
	if f.active:
		button(USE_FURNITURE,"Ctrl+E  站起来" if f.sitting() else "Ctrl+E  起床",true)
	elif not f.choices.is_empty():
		var item=f.choices[f.index]
		if item[1]=="坐下":
			if game.school and game.school.recitation():return
			var point=item[0]+Vector3.UP*.61
			if not game.camera.is_position_behind(point):
				var loc=game.camera.unproject_position(point)
				if loc.y>133 and loc.y<613:pin(loc,5,GOLD)
			button(USE_FURNITURE,"Ctrl+E  坐下",true)
			if f.choices.size()>1:button(CYCLE_FURNITURE,"F    换凳子")
		else:
			button(USE_FURNITURE,"Ctrl+E  躺下 · "+("西" if item[2]<0 else "东")+item[1],true)
			button(CYCLE_FURNITURE,"F    换床位")

func draw_courses(d,grade):
	var plan=d.lessons_today
	draw_rect(Rect2(0,0,1280,720),Color("071c2cb0"))
	card(192,42,896,636,DARK,24)
	label(248,111,"高三"+("八班" if grade==8 else "九班")+"   /   每日课表",32,PAPER)
	label(632,108,d.clock(d.minute),23,MINT_DAY)
	button(Rect2(861,75,170,48),"G   关闭")
	for h in [[255,"节次"],[431,"时间"],[677,"科目"],[841,"任课老师"]]:label(h[0],161,h[1],17,SOFT)
	for i in plan.STARTS.size():
		var t=plan.STARTS[i]
		var subject=plan.COURSES[grade][i]
		var id=plan.teacher(grade,subject)
		var current=d.minute>=t and d.minute<t+40
		var y=196+34*i+(9 if i>=4 else 0)+(9 if i>=9 else 0)
		if current or i%2==0:card(237,y-24,804,32,Color("326061") if current else Color("ffffff0c"),7)
		var ink=GOLD if current else PAPER
		var section=("上午第%d节"%(i+1) if i<4 else ("下午第%d节"%(i-3) if i<9 else "晚间第%d节"%(i-8)))
		label(255,y,section,18,ink)
		label(431,y,d.clock(t)+"  –  "+d.clock(t+40),18,ink)
		label(677,y,subject,18,ink)
		label(841,y,game.Player.NAMES[id] if id>=0 else "自主学习",18,MINT_DAY if id>=0 else SOFT)
