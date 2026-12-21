extends RefCounted

# 全校人物个性化不重复对话系统（结合当前所在建筑场景呼应）+ 扩大后的校园生态多点路线

const PLACE_LINES={
	"餐厅":[
		"今天的汤咋这么淡，跟白开水刷锅似的。",
		"二楼窗口阿姨手一抖，我的肉块全掉回盆里了。",
		"趁下课赶紧来抢饭，晚两分钟糖醋里脊就没了！",
		"西餐厅二楼清真窗口的拌面今天闻着还挺香。",
		"吃太饱等会儿午休肯定秒睡，别忘了叫我啊。",
	],
	"厕所":[
		"咱这厕所味儿是真冲，每次进门都得提前憋口气！",
		"刚才进去差点吓一跳，坑里怎么好像有个东西在冲我笑？",
		"下课十分钟，排队上厕所就占了八分钟。",
		"这洗手池水好凉，不过洗完倒挺清醒的。",
	],
	"操场":[
		"操场外面那个大黄塔吊天天立在那，也不知道啥时候盖完。",
		"大课间跑操能不能慢点，跑两圈腿都在打颤。",
		"在这跑道上吹着风散步，比闷在教室刷题舒服多了。",
		"你看猴子又在操场晃悠，按 E 喊张旭带他减肥吧！",
	],
	"健身区":[
		"博闻楼西边这几个健身器材挺好玩，下课来扭两下腰。",
		"那个太空漫步机滑起来挺解压，就是别晃太猛摔下来。",
		"揉两下太极转盘，感觉肩膀写作业写酸的劲儿缓过来了。",
	],
	"湖心亭":[
		"湖边这草丛和野花开得真不错，拍照肯定好看。",
		"每次考砸了就喜欢来湖心亭吹吹风，看着水面心情能好点。",
		"你听风吹树叶沙沙响，高三难得有这么安静的一会儿。",
	],
	"教学楼":[
		"刚才数学最后一道大题，我连题目给的条件都没看懂……",
		"早读困得眼皮直打架，站着都能差点睡过去。",
		"嘘，小点声，石主任刚从走廊那边巡逻过去了！",
		"晚自习千万别乱说话，刘主任耳朵灵得很。",
		"讲个冷笑话：为什么数学书总是不开心？因为题目太多了。",
	],
	"宿舍":[
		"午休一共就那么点时间，刚躺下闭眼铃就响了。",
		"昨晚熄灯后差点被夜巡抓到，吓出一身冷汗。",
		"这宿舍走廊敞亮多了，就是早上起床实在太难熬。",
	],
	"广场":[
		"好想快点放学，去南门外买杯冰奶茶喝啊。",
		"你看今天天上的云真立体，蓝天白云看着就舒坦。",
		"在学校里别随便动手打架，被老师看见石主任真会来踹你！",
	],
}

# 每个角色拥有独立的个性风格池（按 ID 分流，绝不千人一面）
const PERSONA_POOLS=[
	["今天这风吹得发型都要乱了，你帮我看看整齐不？","放学去南门买文具不？我笔芯又写空两根了。","每次月考前我都觉得自己要凉，结果考完还行。"],
	["饿了饿了，感觉刚吃完早饭两节课就消化光了。","你刚才看见食堂今天贴的新菜单了吗？","其实只要不挂科，每天能吃饱喝足就挺幸福。"],
	["我刚算了道物理压轴题，草稿纸写满三页才算对。","待会儿借我抄一下……不对，借鉴一下你的笔记！","这栋楼的楼梯爬多了，感觉体能都变好了。"],
	["听说隔壁班昨天有人在教室偷偷吃泡面被抓了。","别看我走得慢，其实我是在边走边背政治大题。","讲个笑话：小明去操场减肥，跑了两步就去买烤肠了。"],
	["哎呀别老提减肥的事了，我这叫壮实！","刚才跑两步差点喘不上气，张旭带得也太快了。","要是食堂鸡腿能管够，我愿意多跑一圈！"],
	["感觉这一届高三时间过得飞快，一转眼就快毕业了。","咱们学校红砖楼配上今天的蓝天，还真挺上镜的。","等放学后咱们再把校园各个角落逛一遍吧。"],
]

const PURE_LINES=[
	"今天天空的云真好看，蓝天白云配红砖教学楼特别出片。",
	"湖心亭边微风吹过来真舒服，高三难得这么安静的午后。",
	"这几棵大树枝叶真茂盛，站在树荫下凉快多了。",
	"放学后的校园逛起来好怀念，每个角落都有以前的影子。",
	"听说南门广场和湖心亭附近能收集不少校园纪念章呢。",
	"黄昏时候按 T 切一下晚霞看看，操场和湖面会变得特别温柔。",
	"好久没在母校慢慢散步了，愿大家以后都前程似锦！",
	"博闻楼前那排草坪和小花开得真不错，适合停下来看会儿风景。",
]

const TEACHER_LINES=[
	"下课别在走廊疯跑，注意安全。",
	"抓紧时间复习，距离高考没剩多少天了！",
	"刚才那道题搞懂了没有？不懂来办公室问我。",
	"按时回班上自习，别到处乱晃。",
	"在校园里文明相处，不许追逐打闹！",
]

const HIT_LINES=[
	"哎哟！干嘛打我啊！",
	"别动手！小心石主任看见过来踹你！",
	"喂！再打我可要还手了！",
	"住手住手，有话好好说！",
]

const COUNTER_LINES=[
	"敢打我？吃我一拳！",
	"真当我好欺负啊？接招！",
	"你先动手的，别怪我还手！",
]

const CRY_LINES=[
	"呜呜呜……别打了，我要去告诉石主任！",
	"哇的一声哭出来了……救命啊！",
	"太欺负人了，呜呜呜我先跑了！",
]

const POLY_ROUTES={
	0:[Vector3(-18,.055,99),Vector3(18,.055,99),Vector3(24,.055,86),Vector3(-18,.055,86)],
	1:[Vector3(-48,.055,41),Vector3(-2,.055,41),Vector3(-2,.055,34),Vector3(-48,.055,34)],
	2:[Vector3(21,.055,13),Vector3(81,.055,13),Vector3(91,.055,19.48),Vector3(97.8,.055,19.48),Vector3(106,.055,16.75)],
	3:[Vector3(59,.055,-54),Vector3(64,.055,-18),Vector3(81,.055,5.52),Vector3(91,.055,5.52),Vector3(105,.055,8.25)],
	5:[Vector3(28,.055,99),Vector3(34,.055,70),Vector3(56,.055,70),Vector3(56,.055,96)],
	8:[Vector3(-82,.055,-14),Vector3(-83,.055,-34),Vector3(-80,.055,14),Vector3(-80,.055,32.48),Vector3(-96,.055,29.75)],
	9:[Vector3(-87,.055,-61),Vector3(-80,.055,-20),Vector3(-80,.055,18.52),Vector3(-87.6,.055,18.52),Vector3(-96,.055,21.25)],
	12:[Vector3(23,.055,-14),Vector3(60,.055,-56),Vector3(42,.055,-74),Vector3(-35.5,.055,-42)],
	13:[Vector3(5,.055,-94.27),Vector3(55,.055,-94.27),Vector3(55,.055,-72),Vector3(5,.055,-72)],
	14:[Vector3(63,.055,-56),Vector3(63,.055,-24),Vector3(82,.055,-24),Vector3(82,.055,-40),Vector3(63,.055,-40)],
	19:[Vector3(61,.055,-51),Vector3(61,.055,-20),Vector3(30,.055,-16),Vector3(-28,.055,-68)],
	29:[Vector3(-156,.055,-74),Vector3(-156,.055,-22),Vector3(-142,.055,-22),Vector3(-142,.055,-74)],
}

var poly_lengths={}
var npc_prog={}
var engaged_id=-1
var active_id=-1
var active_name=""
var active_text=""
var active_ttl=0.0
var auto_cd={}
var spoken={}
var nearest_id=-1
var nearest_name=""
var nearest_pos=Vector3.ZERO
var rng=RandomNumberGenerator.new()

func _init():
	rng.randomize()
	for id in POLY_ROUTES:
		var pts:Array=POLY_ROUTES[id]
		var total=0.0
		for i in range(pts.size()-1):
			total+=pts[i].distance_to(pts[i+1])
		poly_lengths[id]=maxf(total,0.1)

func detect_place(pos:Vector3)->String:
	if (pos.x>76 and pos.x<124 and pos.z>0 and pos.z<25) or (pos.x>-114 and pos.x<-74 and pos.z>14 and pos.z<37):
		return "厕所"
	if (pos.x>60 and pos.x<116 and pos.z>-62 and pos.z<-18) or (pos.x>-108 and pos.x<-62 and pos.z>-58 and pos.z<-10):
		return "餐厅"
	if pos.x<-112 and pos.z>-122 and pos.z<16:
		return "操场"
	if pos.x>-42 and pos.x<-26 and pos.z>-54 and pos.z<-28:
		return "健身区"
	if pos.x>24 and pos.x<66 and pos.z>-64 and pos.z<-16:
		return "湖心亭"
	if pos.z<-66:
		return "宿舍"
	if pos.z>-18 and pos.z<48 and absf(pos.x)<66:
		return "教学楼"
	return "广场"

func advance_route(id:int,dt:float,offset:float,src:Vector3,dst:Vector3,length:float)->Array:
	# 使用每个 NPC 独立的路径累计进度，停下对话后从原地平滑继续，彻底告别瞬移
	if not npc_prog.has(id):
		npc_prog[id]=offset
	var spd=1.55 if POLY_ROUTES.has(id) else 1.43
	npc_prog[id]=float(npc_prog[id])+dt*spd
	var prog:float=float(npc_prog[id])
	if POLY_ROUTES.has(id):
		var pts:Array=POLY_ROUTES[id]
		var L:float=poly_lengths[id]
		var t=fposmod(prog,2.0*L)
		var forward=t<L
		var d=t if forward else (2.0*L-t)
		for i in range(pts.size()-1):
			var a:Vector3=pts[i]
			var b:Vector3=pts[i+1]
			var seg=a.distance_to(b)
			if d<=seg or i==pts.size()-2:
				var r=clampf(d/maxf(seg,0.001),0.0,1.0)
				var pos=a.lerp(b,r)
				var dir=(b-a) if forward else (a-b)
				return [pos,dir]
			d-=seg
	var L2=maxf(length,0.001)
	var t2=fposmod(prog,2.0*L2)
	var back=t2>=L2
	var ratio=1.0-absf(1.0-t2/L2)
	return [src.lerp(dst,ratio),src-dst if back else dst-src]

func sample_route(id:int,elapsed:float,offset:float,src:Vector3,dst:Vector3,length:float)->Array:
	return advance_route(id,0.016,offset,src,dst,length)

const SCHOOL_MOOD_LINES={
	"早读":[
		"（哈欠）这才六点半，眼皮重得像挂了两块砖……",
		"快站直大声读，石主任刚才在走廊探头看呢！",
		"古诗词背了三遍还是记不住下一句，太折磨了。",
	],
	"饭点":[
		"终于干饭了！走快点，晚两分钟二楼窗口就要排长队！",
		"刚才在教室饿得肚子咕咕叫，今天必须多打点肉。",
		"别光顾着聊天啦，赶紧去餐厅抢位子！",
	],
	"上课":[
		"嘘！认真听课，千万别被老师点名起来回答问题。",
		"黑板上这道题思路有点绕，等下课借你笔记看一眼。",
		"你咋还不回座位坐下？按 F 或 Ctrl+E 就能坐下听课！",
	],
	"课间":[
		"呼——总算下课了，坐了四十分钟腰都要僵了。",
		"走，去楼下放放风，顺便去趟卫生间！",
		"刚才那节课听懂没？我后半段差点魂都飞了。",
	],
	"午休":[
		"好困啊，赶紧趴下睡二十分钟充充电。",
		"别出声，午休吵醒大家要挨瞪的。",
	],
	"晚自习":[
		"晚自习一写就是三小时，感觉笔芯都要磨冒烟了。",
		"嘘，刘主任和石主任都在巡查，小声点别被抓！",
		"等下晚自习回寝室我倒头就能睡着。",
	],
}

func school_period_key(title:String)->String:
	if title in ["早读","晚读"]:return "早读"
	if title in ["早餐","午餐","晚餐"]:return "饭点"
	if title=="课间休息":return "课间"
	if title in ["午休","熄灯后","深夜","下晚自习 · 回寝"]:return "午休"
	if title.contains("晚自习"):return "晚自习"
	if title.ends_with("节") or title.contains("自习"):return "上课"
	return ""

func pick_line(id:int,is_teacher:bool,pos:Vector3=Vector3.ZERO,period_title:String="",pure_mode:bool=false)->String:
	var pool:Array=[]
	if pure_mode:
		pool=TEACHER_LINES.duplicate() if is_teacher else PURE_LINES.duplicate()
	elif id==7:
		pool=[
			"唉，吴文洵啥时候把我对象也放进来，我一个人好孤独啊。",
			"最近家里生意不太好啊，看来我得拉点同学去我们在西亚斯门口开的美遇美甲美发店消费了。",
		]
	elif id==29:
		pool=["我是体育委员张旭！今天操场再加练两圈！","猴子别偷懒，迈开腿跟上节奏！","跑操排面整齐点，一二一走起来！","按 E 喊我带队，咱仨一起给猴子减肥！"]
	elif is_teacher:
		pool=TEACHER_LINES.duplicate()
	else:
		if period_title!="":
			var pk=school_period_key(period_title)
			if pk!="" and SCHOOL_MOOD_LINES.has(pk):
				pool.append_array(SCHOOL_MOOD_LINES[pk])
		var place=detect_place(pos)
		if PLACE_LINES.has(place):
			pool.append_array(PLACE_LINES[place])
		var p_idx=id%PERSONA_POOLS.size()
		pool.append_array(PERSONA_POOLS[p_idx])
	# 过滤该角色已经说过的句子，实现轮询不重复
	if not spoken.has(id):spoken[id]=[]
	var used:Array=spoken[id]
	var fresh=[]
	for s in pool:
		if not used.has(s):fresh.append(s)
	if fresh.is_empty():
		used.clear()
		fresh=pool
	var chosen:String=fresh[rng.randi()%fresh.size()]
	used.append(chosen)
	return chosen

func is_talking_with(id:int)->bool:
	return (active_ttl>0.0 and active_id==id) or engaged_id==id

func say_from(id:int,who:String,line:String,sec:float=4.2):
	active_id=id
	active_name=who
	active_text=line
	active_ttl=sec

func on_hit(id:int,who:String):
	say_from(id,who,HIT_LINES[rng.randi()%HIT_LINES.size()],2.8)

func on_counter(id:int,who:String):
	say_from(id,who,COUNTER_LINES[rng.randi()%COUNTER_LINES.size()],2.8)

func on_cry(id:int,who:String):
	say_from(id,who,CRY_LINES[rng.randi()%CRY_LINES.size()],3.8)

func update(dt:float,player_pos:Vector3,students:Array,names:Array,teachers:Array,houzi_run:bool,houzi_id:int,player_fwd:Vector3=Vector3.ZERO,period_title:String="",pure_mode:bool=false):
	if active_ttl>0.0:
		active_ttl=maxf(0.0,active_ttl-dt)
		if active_ttl<=0.0:
			active_id=-1
			active_text=""
	for k in auto_cd.keys():
		auto_cd[k]=maxf(0.0,auto_cd[k]-dt)
	nearest_id=-1
	nearest_name=""
	var best_d=3.4
	engaged_id=-1
	for p in students:
		var actor=p[0]
		if not actor.visible:continue
		if houzi_run and actor.index in [houzi_id,29]:continue
		var diff=actor.position-player_pos
		if absf(diff.y)>1.8:continue
		diff.y=0.0
		var d=diff.length()
		if d<best_d:
			best_d=d
			nearest_id=actor.index
			nearest_name=names[nearest_id]
			nearest_pos=actor.position
	# 只要玩家还在附近（< 3.4m）且面对着这个 NPC（或刚在聊天），他就一直停下来看着你，绝不自己走掉
	if nearest_id>=0:
		var to_npc=nearest_pos-player_pos
		to_npc.y=0.0
		var facing=(player_fwd.length()<0.1) or (to_npc.length()>0.01 and player_fwd.normalized().dot(to_npc.normalized())>0.2)
		if facing or active_id==nearest_id:
			engaged_id=nearest_id
	if nearest_id>=0 and best_d<2.6 and active_ttl<=0.0 and float(auto_cd.get(nearest_id,0.0))<=0.0:
		auto_cd[nearest_id]=16.0
		say_from(nearest_id,nearest_name,pick_line(nearest_id,teachers.has(nearest_id),nearest_pos,period_title,pure_mode),4.2)

func talk_nearest(teachers:Array,period_title:String="",pure_mode:bool=false)->bool:
	if nearest_id<0:return false
	auto_cd[nearest_id]=10.0
	engaged_id=nearest_id
	say_from(nearest_id,nearest_name,pick_line(nearest_id,teachers.has(nearest_id),nearest_pos,period_title,pure_mode),4.5)
	return true
