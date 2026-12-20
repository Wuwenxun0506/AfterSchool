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
func pin(p,r,col):
	draw_circle(p,r+2,INK,true,-1,true)
	draw_circle(p,r,col,true,-1,true)
func icon(p,scale_factor=1.0):
	var v=Vector2.UP.rotated(-game.yaw)*scale_factor
	var side=v.orthogonal()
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
const RESUME=Rect2(410,568,259,48)
const EXIT=Rect2(681,568,189,48)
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
func minimap_rect():return MINIMAP_MOBILE if game.handheld else MINIMAP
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
func button_key(pt):
	if game.map_on:
		if CLOSE_MAP.has_point(pt):return KEY_M
		if destination(pt)>=0:return KEY_ENTER
	elif game.paused:
		if SENS_MINUS.has_point(pt):return SENS_DOWN
		if SENS_PLUS.has_point(pt):return SENS_UP
		if SENS_TRACK.has_point(pt):return SENS_DRAG
		if CAST_PAUSE.has_point(pt):return KEY_C
		if NPC_PAUSE.has_point(pt):return KEY_N
		if RESUME.has_point(pt):return KEY_H
		if EXIT.has_point(pt):return KEY_Q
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
	card(58,37,1164,646,DARK,24)
	label(99,92,"校园地图",30)
	label(249,90,"点击地点前往    /    ↑ ↓ 选择    ← 直达点    → 集章点    回车前往",17,SOFT)
	button(CLOSE_MAP,"M   收起地图")
	card(88,111,809,535,Color("244753"))
	for i in range(1,31):draw_line(Vector2(88+i*26,111),Vector2(88+i*26,646),Color("9acdc214"))
	for i in range(1,21):draw_line(Vector2(88,111+i*26),Vector2(897,111+i*26),Color("9acdc214"))
	block(-38,-42.5,328,169,"eee3c9",9)
	block(-5,78,262,88,"eee3c9",6)
	for r in [[-91,12.5,58,8],[14,13,152,10],[86,20,8,15],[104,24.5,36,6],[-5,41,241,9],[-4,-14,242,9],[0,-65,244,8],[-56,-96,108,7],[82,-107,15,37],[62,-95.5,42,5],[60,-42,9,166],[-63,-4,9,234],[-105,-46,8,124],[-63,80,4,21],[-74,90,24,4],[-51,69.5,29,4]]:
		stripe(r[0],r[1],r[2]+1,r[3]+1,"fff6e6")
		stripe(r[0],r[1],r[2],r[3],"b1b7b1")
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
	block(42,-41,30,41,"91bb70",9)
	block(42,-41,21,28,"62b9c5",15)
	stripe(42,-36,2.7,17,"ffefc7")
	for bed in game.round_beds:
		var center=project(bed[0],bed[1])
		draw_circle(center,bed[2]*2.3,Color("619654"))
		draw_circle(center,bed[2]*1.65,Color("ff8291"))
		draw_circle(center,1.7,GOLD)
	for t in game.trees:
		var point=project(t[0],t[1])
		draw_circle(point,4.3,Color("508867"))
		draw_circle(point-Vector2(1,1),3.0,Color("98c978"))
	stripe(0,41,109,1.23,"f4d25f")
	stripe(-48,56.76,1.39,20.5,"324846")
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
		block(x+1,z+2,w,d,"7a776875",3)
		block(x,z+.83,w,d,"984f42",2)
		block(x,z-.78,w,d,"d88c68" if z>-70 else "bd7964",2)
		stripe(x,z-d*.5+.4,w-1,.64,"ffdaa9")
		for i in range(int(w/6)):
			stripe(x-w*.5+3+i*6,z+d*.5-1.59,3,1.16,"ffe7ad")
	for r in [[0,58,"办公楼"],[0,26,"揽月楼"],[0,-3,"腾飞楼"],[0,-41,"博闻楼"],[-83,-40,"西餐厅"],[90,-41,"东餐厅"],[-32,-82,"女生公寓"],[28,-79.75,"男生公寓 · 南楼"],[28,-111.25,"男生公寓 · 北楼"],[28,-95,"小院"],[82,-121,"北门"],[108,-3,"澡堂"],[108,12.5,"东厕"],[-97.8,25.5,"西厕"],[-89,102,"求真楼"],[-85,53,"实验楼"],[91,34,"敬业楼"],[78,48,"笃行楼"]]:
		var xy=project(r[0],r[1])
		if r[2]=="西餐厅":xy.y-=18
		label(xy.x-40,xy.y+3,r[2],13,Color("502e2b"),80)
	stripe(37.6,92.7,1.75,46.6,"745649")
	stripe(35.23,61.3,2.6,1.32,"745649")
	stripe(45.5,66.5,15.1,5.8,"d9a882")
	for i in range(3):
		var point=project(39.5+i*5.6,66.525)
		draw_polyline(PackedVector2Array([point+Vector2(-2,-3),point+Vector2(1,0),point+Vector2(-2,3)]),INK,1.55,true)
	stripe(45.32,112.73,15.04,4.12,"2f83a2")
	stripe(45.32,115,15.42,1.49,"745649")
	block(45.45,84.39,15.21,7.22,"468ba5",1)
	label(115,154,"北",17)
	draw_colored_polygon(PackedVector2Array([Vector2(123,161),Vector2(115,190),Vector2(123,183),Vector2(131,190)]),GOLD)
	label(105,551,"●   已收集",15,GREEN)
	label(105,582,"●   待收集",15,GOLD)
	label(105,614,"▲   当前位置",15,SOFT)
	label(367,613,"陶 文 西 路",14,INK)
	label(846,303,"中",14,SOFT)
	label(846,329,"华",14,SOFT)
	label(846,355,"北",14,SOFT)
	label(846,381,"路",14,SOFT)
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
		pin(p,11,c)
		label(p.x-13,p.y+5,str(i+1),14,INK,26)
		var y=110+i*35
		if i in [selected,hover]:card(922,y,272,34,Color("427478") if i==hover else Color("365569"),8)
		label(937,y+24,"%02d"%(i+1),15,c)
		label(974,y+25,game.sites[i][0],18,PAPER)
		label(1123,y+24,"已收集" if game.visited.has(i) else "前往",14,c)
	var player=project(game.body.position.x,game.body.position.z)
	icon(player,1.34)
	label(936,635,"纪念章    %02d  /  %02d"%[game.visited.size(),game.sites.size()],18,GOLD)


func guide():
	draw_rect(Rect2(0,0,1280,720),Color("1024379c"))
	card(369,62,542,580,DARK,24)
	label(409,117,"暂停与设置",30)
	label(657,114,"放学以后   /   新郑实高",17,GOLD)
	label(410,171,"鼠标 转动视角    按住 Alt 显示指针    滚轮 缩放" if not game.handheld else "左侧移动    推到底奔跑    右侧滑动调视角",16,SOFT)
	label(410,203,"WASD 移动  连按两次 W 奔跑  空格 跳跃  E 收集  方向键亦可" if not game.handheld else "点击小地图传送    走近星标后点击收集",16,SOFT)
	var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
	var titles=["V    切换到第三人称" if game.first else "V    切换到第一人称",
		"T    切换到白天" if game.evening else "T    切换到黄昏",
		"B    开启音效" if game.muted else "B    关闭音效",
		"F11    窗口模式" if full else "F11    全屏模式","M    校园地图","R    回到南门"]
	for i in range(titles.size()):button(option_box(i),titles[i])
	sensitivity()
	button(CAST_PAUSE,"C   切换角色  ·  "+game.Player.NAMES[game.avatar.index])
	button(NPC_PAUSE,"N   校园 NPC  ·  %d 人"%game.students.size())
	label(410,560,"Tab   隐藏或显示界面        Esc   继续漫游",16,SOFT)
	button(RESUME,"H    继续漫游",true)
	button(EXIT,"Q    退出游戏")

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
		if me.y>=42 or cos(game.yaw)<-.18:place="办公楼"
		else:place="揽月楼"
	if absf(me.x)<=52 and me.y>=21 and me.y<=33.4:place="揽月楼"
	if absf(me.x)<=56 and me.y>=-8 and me.y<=4.4:place="腾飞楼"
	if (44<=absf(me.x) and absf(me.x)<52 and me.y>=21 and me.y<33.24) or (48<=absf(me.x) and absf(me.x)<56 and me.y>=-8 and me.y<4.24):
		place="教师办公室"
	if me.x<-47 and me.y>64 and me.y<116:place="求真楼"
	if me.x>=-47 and me.x<-34 and absf(me.y-69.5)<5:place="求真楼"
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
	if absf(me.x-110)<10.5 and absf(me.y+79)<8.5:place="女生公寓 "+str(dorm_floor)+"F"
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
	label(57,81,place,23)
	label(174,79,"黄昏" if game.evening else "晴",15,PAPER if TIME.has_point(get_local_mouse_position()) else GOLD,60)
	var stamps=stamps_rect()
	card(stamps.position.x,stamps.position.y,stamps.size.x,stamps.size.y,Color("365569") if stamps.has_point(get_local_mouse_position()) else DARK,14)
	label(stamps.position.x+18,stamps.position.y+31,"★",21,GOLD)
	label(stamps.position.x+48,stamps.position.y+30,"校园纪念章",16)
	label(stamps.position.x+142,stamps.position.y+31,"%02d / %02d"%[game.visited.size(),game.sites.size()],16,GOLD)
	var mini=minimap_rect()
	card(mini.position.x,mini.position.y,mini.size.x,mini.size.y,Color("365569") if mini.has_point(get_local_mouse_position()) else DARK,17)
	var origin=mini.position+Vector2(95,75)
	for r in [[-85,-94.7,50,62,"206c5b"],[-85,-94.7,47,59,"449a88"],[82,-110,17.6,32,"506170"],[36,-95.5,72,6,"506170"],[-155,-53,55,115,"c52b39"],[-155,-53,43,103,"40755c"],[-117,-56.5,10,13,"edb942"],[-117,-43,10,14,"bc4551"],[-117,-29.5,10,13,"3692ce"],[-155,24.5,42,27,"328d9b"],[-187,27,16,21,"ba7458"],[-110,-42.225,2,43.37,"206c5b"],[-110,11.52,2,57.96,"206c5b"],[-155.5,40.5,91,2,"206c5b"],[-201,-42.59,2,166.18,"206c5b"],[-155.5,-125.68,91,2,"206c5b"],[42,-41,23,29,"35899a"],[-91,12.5,58,8,"506170"],[14,13,152,10,"506170"],[86,20,8,15,"506170"],[104,24.5,36,6,"506170"],[-105,-46,8,124,"506170"],[-5,41,241,8,"506170"],[-5,-14,241,8,"506170"],[-5,-65,241,8,"506170"],[60,-4,8,239,"506170"],[-63,-4,8,239,"506170"]]:
		var rc=Rect2(origin+(Vector2(r[0]-r[2]*.5,r[1]-r[3]*.5)-me)*.87,Vector2(r[2],r[3])*.87).intersection(Rect2(mini.position.x+10,mini.position.y+11,170,129))
		if rc.has_area():draw_rect(rc,Color(r[4]))
	for r in game.layout+YARD_WALL+[[-48,56.76,1.6,20.5],[-48,94,1.6,44],[82,-126,11,1.6],[37.6,92.7,1.35,46.6],[35.2,61.3,2.6,1.32],[45.32,115,15.42,1.49]]:
		var p=origin+(Vector2(r[0],r[1])-me)*.87
		var rect=Rect2(p-Vector2(r[2],r[3])*.435,Vector2(r[2],r[3])*.87).intersection(Rect2(mini.position.x+10,mini.position.y+11,170,129))
		if rect.has_area():draw_rect(rect,Color("aa8772"))
	for j in range(game.sites.size()):
		var p=origin+(Vector2(game.sites[j][4],game.sites[j][5])-me)*.87
		if Rect2(mini.position.x+14,mini.position.y+12,162,125).has_point(p):draw_circle(p,3.8,GREEN if game.visited.has(j) else GOLD)
	icon(origin,1.1)
	label(mini.position.x+159,mini.position.y+30,"北",13,PAPER)
	if game.handheld:
		label(mini.position.x,mini.position.y+196,"校园地图  ↗",15,SOFT,190)
	else:
		label(44,681,"M    校园地图",16)
		label(175,681,"↗",18,GOLD)
	var notice=collect_rect()
	if game.timer>0:
		card(notice.position.x-7,notice.position.y,notice.size.x+7,46,DARK)
		label(notice.position.x-7,notice.position.y+30,game.toast,19,GOLD,notice.size.x+7)
	elif can_collect():
		button(notice,"E    收集  ·  "+game.sites[game.nearest][0])
	if game.started and me.x< -33 and me.x> -67 and absf(me.y-69.5)<3.1 and sin(game.yaw)>.51:
		card(426,29,428,43,DARK)
		label(426,57,"穿过铁门，沿浅色步道左转前往求真楼",17,PAPER,428)
	if game.started and i==0 and me.y>114 and abs(me.x)<13.7:
		card(461,29,358,43,DARK)
		label(461,57,"从校名石左侧或右侧进入校园",17,PAPER,358)
	if game.handheld:
		for center in [game.move_pad,game.jump_at]:
			var radius=104 if center==game.move_pad else 52
			draw_circle(center,radius,Color("102c3e82"))
			draw_arc(center,radius,0,TAU,64,Color("ffffff80"),2,true)
		draw_circle(game.move_pad+game.stick*74,33,Color("fff9e8bf"))
		label(817,545,"跳跃",23,PAPER,140)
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
