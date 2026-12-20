extends "res://student.gd"

# The playable cast shares the student joints. Measurements are in metres.
const NAMES=["李洁","范皓文","刘子刚","张思凡","猴子","张若涵","张文杰","牛天昊","王怡涵","乔浩宇","白鹏飞","敬佰炀","黄秋硕","刘怡然","陈宇航","乔志颖","张悦","鲁明洋","赵艺冉"]
const LOOKS=["长直发  /  绿挂绳","黑色外套  /  白色连帽衫","银框眼镜  /  浅色长外套","棕色长发  /  格纹套装","细框眼镜  /  龙纹短袖","黑框眼镜  /  深灰羽绒服","方框眼镜  /  军绿羽绒服","蓬松卷发  /  炭灰短袖外套","长发细框  /  浅灰交领衫","浅色镜框  /  黑白拼色外套","蓬松刘海  /  蓝格纹衬衫","碎短发  /  黑色连帽外套","中分短须  /  黑色叠穿外套","半框眼镜  /  浅米色短袖","背头  /  黑色双肩包","细框眼镜  /  格纹领灰马甲","高丸子头  /  浅蓝针织开衫","短发  /  白色短袖","米白波点帽  /  条纹领针织衫"]
const ACCENTS=["63c8ae","81b5eb","b2bd89","edaaa1","e8b35f","97abd0","a8b995","e9b77c","cfa5c6","89cacf","83a9d7","9ac6a4","72c9be","b9c989","e3aa82","c6b6a1","85d4d7","849de0","e19396"]
const HAIR=["241e28","211f2a","241f24","543328","201e26","272531","222534","38292a","201c26","24232a","302125","282735","33252a","191d27","20212b","1e1e28","36262a","23222c","291e26"]
const COAT=["e6ecdc","16171c","c6c5ac","ead1af","191d28","384459","767f62","363339","d7ccc3","f1efee","c3cee0","232632","292932","e9e7d2","dfcdb5","99969a","abd7dd","faf8f4","fff6dd"]
const PANTS=["475672","526281","252937","73574e","a1abb4","222c41","34394f","474756","81768a","333c4a","4c6481","657285","384150","687890","424757","373849","677e98","323446","404254"]
const SKINS=["ffceb0","f3b390","f2b690","ffccb0","e5a478","f6bd99","ffbd90","e9ab80","fcc4a6","f0b493","f6bc91","f5ba92","f0ae84","f9c4a6","e7a883","efb691","ffceb5","f5b58b","ffceb2"]
const SILVER="c1ced7"
# Save IDs stay stable even when the display order changes.
const ORIGINAL=6
const GIRLS=[0,3,8,16,18]
const ORDER=[ORIGINAL,0,1,2,3,4,5,7,8,9,10,11,12,13,14,15,16,17,18]
var index=ORIGINAL
var hair
var skin
var pants
var long_hair
var locks=[]
var eye_nodes=[]
var clock=0.0
var plaid

func dot(p,x,y,z,w,h,d,col,tilt=0.):
	var a=part(p,Vector3(x,y,z),Vector3(w,h,d),col,true)
	a.rotation.z=tilt
	return a

func slab(p,x,y,z,w,h,d,col,tilt=0.):
	var a=part(p,Vector3(x,y,z),Vector3(w,h,d),col)
	a.rotation.z=tilt
	return a

func stroke(p,a,b,r,col):
	var v=b-a
	if v.length()<.00001:return
	var n=part(p,(a+b)*.5,Vector3(r,v.length()+r*.38,r),col)
	n.quaternion=Quaternion(Vector3.UP,v.normalized())

func fabric():
	if plaid:return plaid
	var img=Image.create(128,128,false,Image.FORMAT_RGB8)
	for i in range(128):
		for j in range(128):
			var c="e9ccaa"
			for k in [i,j]:
				if k<14 or k>119:c="836053"
				elif (k>=19 and k<=22) or (k>=111 and k<115):c="ae7c68"
				elif k>=63 and k<=67 and c=="e9ccaa":c="bc927a"
			if index==10:
				c="34506c" if min(i,j)<28 else ("7187a0" if min(i,j)<56 else "efe6cc")
				if i in range(80,88) or j in range(80,88):c="465872"
			if index==15:
				c="28293a"
				if i<38 or j<38:c="494659"
				if i<38 and j<38:c="686777"
				if i in range(56,62) or j in range(56,62):c="c3b6ac"
				if i in range(92,100) or j in range(92,100):c="844953"
			img.set_pixel(i,j,Color(c))
	img.generate_mipmaps()
	plaid=StandardMaterial3D.new()
	plaid.albedo_texture=ImageTexture.create_from_image(img)
	plaid.roughness=.91
	return plaid

# A sequence of horizontal ellipse sections, bottom to top. Optional x/z offsets
# allow tapered curls, the coat flare and fitted cuffs to share one mesh builder.
func shape(p,rows,col,checks=0.0,steps=24):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(rows.size()):
		var r=rows[j]
		var dx=r[3] if r.size()>3 else 0.
		var dz=r[4] if r.size()>4 else 0.
		for i in range(steps+1):
			var a=PI+TAU*i/steps
			st.set_uv(Vector2(float(i)/steps*checks,r[0]*7.7))
			st.add_vertex(Vector3(dx+r[1]*sin(a),r[0],dz-r[2]*cos(a)))
			if j==0 or i==0:continue
			var t=j*(steps+1)+i
			for k in [t-steps-2,t-steps-1,t,t-steps-2,t,t-1]:st.add_index(k)
	st.generate_normals()
	var node=MeshInstance3D.new()
	node.mesh=st.commit()
	if checks>0:node.material_override=fabric()
	else:
		if not materials.has(col):
			var mat=StandardMaterial3D.new()
			mat.albedo_color=Color(col)
			mat.roughness=.87
			materials[col]=mat
		node.material_override=materials[col]
	p.add_child(node)
	return node

func glasses(p,s):
	var col=["a66b43","","938375","","504744","242536","","26222a","694f61","eed9bc","38282a","","","191926","","b09b82","","",""][index]
	if col=="":return
	var roundness=[.9,0.,.73,0.,.94,.55,0,0.7,0.91,0.61,0.63,0,0,0.72,0,.64,0,0,0][index]
	var wide=.099 if index!=4 else .092
	var thick=[.011,0.,.009,0.,.008,.012,0,0.013,0.008,0.013,0.009,0,0,0.014,0,.008,0,0,0][index]
	var prev
	for i in range(25):
		var a=TAU*i/24
		var u=sign(cos(a))*pow(abs(cos(a)),roundness)
		var v=sign(sin(a))*pow(abs(sin(a)),roundness)
		var point=Vector3(s*(.12+wide*u),1.491+v*(.068 if index in [5,15] else .082),-.309+.013*u)
		if i>0:stroke(p,prev,point,thick,SILVER if index in [5,7,13,15] and v<-.12 else col)
		prev=point
	stroke(p,Vector3(.216*s,1.518,-.296),Vector3(.276*s,1.51,.004),thick,col)
	if s==1:slab(p,0,1.509,-.32,.052,thick,.012,col)

func head():
	var p=torso
	dot(p,0,1.308,0,.176,.18,.176,skin)
	shape(p,[[1.26,.021,.025,0,-.065],[1.286,.121,.135,0,-.06],[1.34,.205,.192,0,-.04],[1.42,.263,.229,0,-.029],[1.54,.284,.249,0,-.016],[1.66,.265,.233],[1.75,.183,.164],[1.8,.001,.001]],skin,0,36)
	for s in [-1,1]:
		dot(p,.268*s,1.456,-.008,.097,.14,.094,skin)
		dot(p,.281*s,1.453,-.049,.038,.068,.021,"d68370")
		var eye=pivot(p,Vector3(s*.111,1.483,-.248))
		eye_nodes.append(eye)
		var h=[.088,.073,.055,.092,.078,.075,0,0.071,0.086,0.055,0.056,0.074,0.057,0.074,0.065,.064,.091,.073,.086][index]
		dot(eye,0,0,0,.055,h,.034,"302334")
		dot(eye,0,-h*.22,-.013,.033,h*.37,.009,"835043")
		dot(eye,.009,h*.21,-.018,.016,.02,.008,"fffdf5")
		dot(p,.112*s,1.555,-.245,.08,.014,.018,hair,-s*.14)
		if long_hair:
			dot(eye,s*.012,h*.39,-.006,.066,.015,.019,hair,s*.1)
		dot(p,.163*s,1.419,-.211,.071,.025,.028,"ed907d")
		glasses(p,s)
	dot(p,0,1.437,-.261,.025,.018,.015,"e8a182")
	var smile=[.011,.006,.018,.012,.004,.005,0,0.003,0.014,0.004,0.021,0.006,0.021,0.006,0.002,.004,.015,.013,.01][index]
	for s in [-1,1]:
		stroke(p,Vector3(0,1.375,-.253),Vector3(.038*s,1.375+smile,-.247),.009,"9e4d48")
	if index in [0,1]:dot(p,.061 if index==0 else .092,1.354 if index==0 else 1.393,-.235,.01,.01,.01,"774847")
	if index==4:
		for s in [-1,1]:dot(p,.036*s,1.401,-.255,.068,.01,.01,"976951",s*-.15)
		dot(p,0,1.319,-.214,.053,.014,.013,"996956")
	if index==12:
		for s in [-1,1]:
			dot(p,.043*s,1.41,-.259,.071,.014,.012,"68443a",-s*.22)
		dot(p,0,1.321,-.218,.083,.033,.026,"714b3b")
		dot(p,0,1.386,-.254,.059,.013,.006,"fffbec")
	haircut()

func haircut():
	if index>=7 and index not in [8,18]:
		sculpt_hair()
		return
	var cut=0 if index in [8,18] else index
	var depth=[.31,.291,.293,.322,.268,.303][cut]
	var top=[1.86,1.894,1.85,1.864,1.837,1.888][cut]
	var sheen=["372b35","302a3a","352a2c","774837","312a33","413846"][cut]
	dot(torso,0,1.602,.064,.618,.502,depth*1.89,hair)
	dot(torso,0,1.712,-.026,.626,2*(top-1.712),depth*1.86,hair)
	if long_hair:
		var back=pivot(torso,Vector3(0,1.63,.106))
		locks.append(back)
		var low=-.76 if index==8 else -.85 if index in [0,18] else -1.02
		shape(back,[[low,.14,.04,0,.157],[low+.08,.26,.075,0,.164],[-.56,.296,.112,0,.145],[-.23,.313,.167,0,.074],[.02,.299,.202,0,.016],[.14,.18,.122]],hair)
		for i in range(-3,4):
			var x=.077*i
			shape(back,[[low+.026*abs(i),.004,.003,x,.169],[low+.16,.059,.042,x*1.12,.212],[-.49,.059,.039,x*1.12,.224],[-.21,.07,.074,x,.17],[.04,.052,.054,x*.83,.106]],sheen if i in [-2,1] else hair,0,10)
		for s in [-1,1]:
			var side=pivot(torso,Vector3(0,1.67,0))
			locks.append(side)
			var end=-.73 if index==8 else -.81 if index in [0,18] else (-.87 if s>0 else -.675)
			shape(side,[[end,.008,.006,.158*s,-.222],[end+.152,.073,.057,.204*s,-.196],[-.32,.068,.089,.264*s,-.142],[-.14,.067,.146,.272*s,-.078],[.039,.076,.17,.234*s,-.073],[.145,.093,.133,.129*s,-.076],[.17,.028,.046,.024*s,-.081]],hair,0,16)
			var off=0. if index==8 else -.05 if index==0 else .012
			shape(torso,[[1.524,.003,.004,s*.23,-.2],[1.617,.047,.046,s*.192,-.223],[1.69,.085,.065,s*.128+off,-.227],[1.783,.082,.061,s*.08+off,-.191],[1.821,.034,.032,off,-.132]],hair,0,16)
			shape(torso,[[1.418,.002,.003,s*.284,-.175],[1.56,.047,.053,s*.252,-.178],[1.655,.075,.051,s*.189,-.214],[1.765,.082,.064,s*.097+off,-.191],[1.819,.03,.031,off,-.119]],sheen,0,16)
		return
	var tips=[[],[1.54,1.595,1.573,1.538,1.61,1.559,1.594,1.53,1.506],[1.52,1.54,1.572,1.558,1.548,1.568,1.536,1.553,1.512],[],[1.58,1.61,1.653,1.625,1.657,1.626,1.642,1.618,1.571],[1.522,1.569,1.59,1.556,1.56,1.525,1.566,1.576,1.535]][index]
	for i in range(9):
		var x=(i-4)*.062
		var z=-.275+pow(abs(x)*3.35,2)*.124
		var swing=[0.,-.053,.014,0.,.016,.091][index]
		var y=tips[i]
		shape(torso,[[y,.004,.006,x+swing*.14,z],[y+.058,.045,.036,x,z],[1.732,.065,.062,x*.91-swing*.43,z+.02],[top-.045,.033,.038,x*.54-swing,z+.157]],sheen if i%3==1 else hair,0,12)
	for s in [-1,1]:
		dot(torso,.268*s,1.614,-.046,.079,.241,.242,hair)
	if index in [1,5]:
		for i in range(3):dot(torso,.088*i-.065,1.845,.015,.211,.069,.149,sheen if i==1 else hair,.35+i*.12)

func outfit():
	if index>=7:
		campus_outfit()
		return
	var p=torso
	if index==0:
		shape(p,[[.73,.031,.029],[.747,.219,.156],[.81,.223,.162],[1.02,.196,.152],[1.22,.242,.157],[1.28,.176,.14],[1.32,.08,.081]],jacket)
		for s in [-1,1]:
			slab(p,s*.07,1.224,-.155,.095,.123,.018,"fcf9ee",s*.56)
			stroke(p,Vector3(s*.134,1.26,-.18),Vector3(0,.98,-.199),.016,"229873")
		slab(p,0,.918,-.197,.126,.156,.018,"1b8e72",.07)
		slab(p,0,.918,-.21,.111,.136,.012,"fffbed",.07)
		slab(p,0,.956,-.22,.091,.021,.009,"74c9a1")
		dot(p,.016,.904,-.219,.034,.037,.016,"486788")
		slab(p,-.026,.907,-.22,.029,.01,.01,"425678")
	elif index==1:
		shape(p,[[.735,.02,.02],[.745,.225,.161],[.82,.244,.17],[1.21,.25,.163],[1.27,.188,.137],[1.29,.097,.102]],jacket)
		shape(p,[[.75,.08,.019,0,-.155],[1.08,.101,.027,0,-.158],[1.26,.141,.044,0,-.124]],"f5f3ec")
		for s in [-1,1]:
			stroke(p,Vector3(s*.085,.762,-.16),Vector3(s*.133,1.236,-.155),.017,"788299")
			dot(p,s*.102,1.202,-.149,.113,.241,.096,"fffbee",s*-.56)
			slab(p,.056*s,1.091,-.192,.009,.164,.01,"516880",s*.15)
			slab(p,.161*s,.881,-.142,.112,.025,.05,"35363b",s*.35)
		dot(p,0,1.205,.143,.477,.264,.292,"dedfdf")
		dot(p,0,1.235,.159,.423,.171,.282,"f8f6f1")
	elif index==2:
		shape(p,[[.523,.08,.059],[.55,.282,.192],[.64,.282,.197],[1.02,.248,.174],[1.224,.266,.177],[1.288,.155,.127]],jacket)
		dot(p,0,1.248,0,.474,.2,.424,"b6b79e")
		dot(p,0,1.146,.164,.55,.332,.272,"b1b199")
		dot(p,0,1.176,.186,.48,.281,.254,jacket)
		slab(p,0,.909,-.189,.054,.692,.022,"b8b8a2")
		for j in range(5):dot(p,0,.658+.137*j,-.209,.021,.021,.014,"7f8075")
		for s in [-1,1]:
			slab(p,s*.146,.803,-.16,.135,.139,.052,"b4b4a0")
			slab(p,s*.146,.865,-.175,.15,.044,.047,"dbd9c5")
	elif index==3:
		shape(p,[[.58,.085,.042],[.596,.255,.175],[.94,.174,.127],[1.179,.211,.151],[1.247,.208,.134],[1.29,.087,.077]],jacket,9)
		for s in [-1,1]:
			slab(p,s*.061,1.135,-.147,.066,.263,.034,"95664e",-s*.4)
			slab(p,s*.061,1.14,-.159,.057,.254,.034,"f4d6ad",-s*.4)
		shape(p,[[.88,.192,.14],[.922,.19,.143]],"97664b")
		slab(p,0,.902,-.152,.079,.056,.014,"e2b36d")
		for j in range(3):dot(p,0,1.026-.125*j,-.16,.028,.028,.02,"694c40")
	elif index==4:
		shape(p,[[.65,.042,.044],[.667,.264,.179],[1.17,.245,.152],[1.259,.261,.149],[1.31,.103,.087]],jacket)
		dot(p,0,1.279,-.008,.256,.07,.237,"383543")
		for i in range(22):
			var t=i/21.
			var x=-.13+t*.26
			var y=1.096+.034*cos(7*t)
			dot(p,x,y,-.161+.038*pow(x/.13,2),.024,.034-.029*t,.018,"eac58b" if i%3 else "ffedcd",-.42)
		for j in [0,1]:
			stroke(p,Vector3(.085,1.115,-.15),Vector3(.16,1.072-.03*j,-.124),.008,"eee3c6")
			stroke(p,Vector3(-.112,1.12,-.145),Vector3(-.078+j*.04,1.157,-.161),.008,"eec38c")
	else:
		for j in range(5):
			dot(p,0,.758+j*.112,0,.547,.229,.401,jacket if j<4 else "303749")
		dot(p,0,1.229,.077,.571,.282,.416,"232c40")
		dot(p,0,1.213,.132,.5,.258,.371,jacket)
		dot(p,0,1.243,-.05,.443,.191,.393,"30394d")
		slab(p,0,.979,-.203,.022,.597,.021,"192132")
		slab(p,0,1.172,-.227,.024,.074,.028,SILVER,-.2)
		for j in range(3):slab(p,.112+.022*j,1.112,-.18+j*.009,.012,.037,.012,SHOE,-.31)
		for s in [-1,1]:slab(p,s*.159,.862,-.158,.021,.138,.023,"21283d",s*.37)

func build_limbs(s):
	var leg=pivot(self,Vector3(.113*s,.785,0))
	var wide=.109 if index==4 else (.072 if index==3 else .093)
	var upper=skin if index==3 else pants
	shape(leg,[[-.376,wide*.94,wide],[-.24,wide,wide],[-.058,wide*1.08,wide*1.19],[.042,wide,wide]],upper)
	var shin=pivot(leg,Vector3(0,-.33,0))
	dot(shin,0,-.012,0,wide*1.92,wide*1.95,wide*2,upper)
	shape(shin,[[-.33,wide*.77,wide*.82],[-.255,wide*.93,wide],[-.143,wide,wide*1.029],[0.,wide*.95,wide]],upper)
	if index==3:shape(shin,[[-.34,.077,.083],[-.17,.085,.089],[-.132,.086,.09]],"fff3d9")
	var shoe="533e40" if index==3 else SHOE
	dot(shin,0,-.341,-.045,.194,.167,.306,shoe)
	slab(shin,0,-.394,-.047,.177,.056,.276,"d9dce0")
	slab(shin,0,-.322,.072,.13,.045,.04,ACCENTS[index])
	for j in range(2):slab(shin,0,-.281-j*.012,-.111-j*.023,.108,.012,.016,"afb9c6")
	var short_sleeves=index in [0,3,4,7,10,13,14,17,18]
	var arm=pivot(torso,Vector3(([.237,.256,.268,.217,.263,.275,0.,.266,.224,.262,.258,.252,.27,.24,.257,.246,.217,.246,.222][index])*s,1.207,0))
	var size=[.079,.093,.105,.076,.098,.101,0,0.1,0.081,0.102,0.1,0.095,0.107,0.087,0.092,.087,.08,.09,.082][index]
	var sleeve_end=[-.14,-.25,-.25,-.179,-.263,-.25,0,-0.215,-0.25,-0.25,-0.26,-0.25,-0.25,-0.152,-0.204,-.25,-.25,-.185,-.163][index]
	var sleeve="f1eee6" if index==15 else jacket
	shape(arm,[[sleeve_end-.018,.026,.024],[sleeve_end,size,size*1.13],[-.088,size,size*1.11],[.03,size*.935,size],[.084,size*.4,size*.51],[.089,.004,.003]],sleeve,4 if index in [3,10] else 0)
	if short_sleeves:dot(arm,0,-.196,0,.119,.239,.14,skin)
	var elbow=pivot(arm,Vector3(0,-.245,0))
	var lower="242630" if index==9 else sleeve
	dot(elbow,0,-.099,0,size*1.96,.343,size*2.03,skin if short_sleeves else lower)
	if index==10:
		shape(arm,[[-.28,.092,.1],[-.263,.11,.121],[-.212,.108,.119]],"8b9fb4")
	if index==9:shape(arm,[[-.27,.091,.106],[-.245,.106,.117],[-.194,.105,.119]],"242630")
	if not short_sleeves:
		dot(arm,0,-.232,0,size*1.94,.167,size*2.17,lower)
		var cuff={2:"acae92",8:"bdada2",15:"e3ded9",16:"86b9c7"}.get(index,"293349")
		shape(elbow,[[-.227,size*.79,size*.84],[-.166,size*.92,size*.95]] if index>=15 else [[-.224,size*.73,size*.77],[-.173,size*.79,size*.85]],cuff)
		if index==15:dot(elbow,.075*s,-.194,0,.014,.021,.021,"615764")
	if index in [4,14] and s==1:
		dot(elbow,0,-.186,0,.155,.061,.164,"242737")
		slab(elbow,.069,-.186,0,.024,.067,.079,"434e59")
	dot(elbow,0,-.262,0,.123,.163,.132,skin)
	if index==3 and s<0:
		slab(elbow,-.039,-.227,-.031,.043,.211,.114,"bc96d8")
		for j in range(2):dot(elbow,-.063,-.151+.042*j,-.056,.02,.035,.035,"393348")
	limbs.append([leg,shin,arm,elbow,s])

func _ready():
	if index==ORIGINAL:
		super._ready()
		animate(0.,0.,false)
		return
	add_child(torso)
	jacket=COAT[index]
	hair=HAIR[index]
	skin=SKINS[index]
	pants=PANTS[index]
	long_hair=index in [0,3,8,16,18]
	var first=torso.get_child_count()
	head()
	if index==18:embroidered_cap()
	if index==17:
		var mount=pivot(torso,Vector3(0,1.285,0))
		for j in range(torso.get_child_count()-2,first-1,-1):
			var node=torso.get_child(j)
			node.reparent(mount,false)
			node.position-=mount.position
		mount.scale=Vector3.ONE*.94
	outfit()
	for s in [-1,1]:build_limbs(s)
	animate(0.,0.,false)

func animate(dt,speed,in_air):
	super.animate(dt,speed,in_air)
	clock+=dt
	for eye in eye_nodes:eye.scale.y=1.-.92*max(0.,1.-abs(fposmod(clock,3.8)-3.68)*14.)
	for lock in locks:
		lock.rotation.x=-.034-.065*blend*(1.+sin(phase))-.018*sin(2.*clock)
		lock.rotation.z=sin(phase)*.036*blend


func sculpt_hair():
	var p=torso
	var glint=Color(hair).lightened(.065).to_html(false)
	if index==15:
		# Off-centre part, two flared sections and finer strands over the brow.
		dot(p,0,1.605,.073,.64,.492,.546,hair)
		dot(p,0,1.721,-.018,.646,.348,.55,hair)
		for side in [-1,1]:
			dot(p,side*.268,1.636,-.032,.11,.29,.265,hair,side*.22)
			for i in range(5):
				var tip=side*(.073+.052*i)+.016
				var z=-.289+tip*tip*1.46
				var y=1.579-.011*i+.016*sin(i*3.1+side)
				shape(p,[[y,.002,.002,tip+side*.023,z],[y+.038,.034,.029,tip,z],[1.705,.061,.059,tip*.89,z-.009],[1.799,.062,.074,tip*.65+.017,z+.039],[1.865,.032,.034,tip*.32+.022,z+.13],[1.889,.008,.009,.027,z+.232]],glint if i==2 else hair,0,16)
		shape(p,[[1.568,.001,.001,.045,-.292],[1.656,.017,.023,.018,-.287],[1.738,.027,.042,.046,-.273],[1.841,.01,.015,.03,-.163]],glint,0,12)
		return
	if index==16:
		# Swept hair gathered high, with loose tapered locks at the cheeks.
		dot(p,0,1.601,.089,.592,.512,.548,hair)
		dot(p,0,1.711,.028,.601,.32,.508,hair)
		dot(p,0,1.805,.133,.438,.19,.382,hair)
		dot(p,.007,1.855,.12,.263,.088,.256,"7399aa")
		dot(p,.006,1.936,.119,.304,.218,.254,hair,-.29)
		dot(p,-.039,1.933,.089,.217,.186,.253,glint,.53)
		dot(p,.046,1.957,.08,.211,.147,.223,hair,-.41)
		for side in [-1,1]:
			var a=side*.267
			shape(p,[[1.42,.013,.028,a,-.096],[1.564,.05,.091,a,-.089],[1.677,.073,.106,a*.81,-.14],[1.763,.084,.094,a*.56,-.158],[1.827,.073,.095,a*.28-.016,-.098],[1.862,.031,.054,-.021,-.024]],hair)
			shape(p,[[1.531,.003,.003,a,-.144],[1.64,.03,.041,a*.817,-.203],[1.724,.05,.051,a*.55-.017,-.208],[1.782,.061,.043,a*.29-.026,-.186],[1.822,.032,.039,-.022,-.122]],glint,0,16)
			var strand=pivot(p,Vector3(a,1.626,-.134))
			locks.append(strand)
			shape(strand,[[-.417 if side>0 else -.336,.002,.002,-side*.047,-.042],[-.253,.013,.017,side*.003,-.039],[-.118,.019,.024,side*.008,-.015],[.004,.024,.034,-side*.01,-.006],[.058,.008,.012,-side*.032,.013]],hair,0,12)
		return
	var height=1.841 if index==17 else [1.89,0,1.845,1.88,1.88,1.86,1.848,1.895][index-7]
	var width=.67 if index in [7,10,11] else .612
	dot(p,0,1.596,.069,width,.492,.53,hair)
	dot(p,0,1.715,-.009,width,2*(height-1.715),.558,hair)
	for s in [-1,1]:
		dot(p,.264*s,1.613,-.048,.087,.245,.22,hair)
	if index==7:
		# Irregular overlapping waves around the brow and crown.
		for i in range(13):
			var a=TAU*i/13.
			var y=1.68+.032*sin(3*a)
			dot(p,.255*sin(a),y,-.205*cos(a),.217,.232,.221,glint if i%4==0 else hair,cos(a)*.5)
		for i in range(6):
			var x=(i-2.5)*.086
			var z=-.294+x*x*2.
			var y=1.548+.027*sin(i*1.8)
			shape(p,[[y,.001,.001,x+.018,z],[y+.043,.048,.033,x-.025,z],[1.684,.067,.053,x+.012,z],[1.78,.09,.079,x-.029,z+.067],[1.855,.034,.045,x*.73,z+.161]],glint if i in [2,5] else hair,0,14)
		dot(p,-.052,1.865,.04,.22,.107,.15,hair,.39)
		dot(p,.065,1.872,-.055,.201,.086,.155,glint,-.4)
	elif index in [9,11]:
		var wild=index==11
		for i in range(11):
			var x=(i-5)*.05
			var z=-.268+x*x*1.65
			var y=1.613-.04*abs(x)*3+.015*sin(i*3.8)
			var dx=.016
			if wild:
				dx=.072*sin(i*1.4)
				y+=.027*sin(i*2.)
			shape(p,[[y,.002,.002,x+dx,z],[y+.053,.037,.029,x,z],[1.742,.052,.047,x*.93-dx*.45,z+.014],[height-.056,.043,.034,x*.62,z+.14]],glint if i%3==0 else hair,0,12)
		if wild:
			for i in range(9):
				var x=.068*(i-4)
				shape(p,[[1.695,.052,.069,x*.81,0],[1.798,.07,.085,x,-.046],[1.884+.017*sin(i*4.)-x*x*1.42,.006,.005,x*1.13+.041*sin(i*2.5),-.103]],glint if i%2 else hair,0,10)
	elif index==17:
		for j in range(5):
			var x=(j-2)*.082
			shape(p,[[1.685,.092,.073,x,-.173],[1.793,.091,.091,x,-.18],[1.873-x*x*1.8,.018,.026,x+.057,-.119]],glint if j==1 else hair,0,10)
	elif index==14:
		# Swept up and back, clear of the forehead.
		for i in range(7):
			var x=(i-3)*.069
			dot(p,x,1.779-x*x*.85,-.097,.165,.224,.341,glint if i==2 else hair,-.42)
		shape(p,[[1.785,.088,.075,.055,-.149],[1.88,.077,.067,.09,-.123],[1.909,.005,.004,.166,-.056]],hair)
	else:
		var part=.062 if index==10 else (-.055 if index==13 else 0.)
		for s in [-1,1]:
			for j in range(4):
				var x=s*(.142+.04*j)+part*.38
				var y=1.64-.032*j
				if index==10:y-=.065
				if index==13:y+=.019
				var z=-.267+x*x*1.08
				shape(p,[[y,.001,.001,x,z],[y+.056,.051,.044,x-s*.021,z],[1.727,.084,.063,x*.7+part*.5,z+.01],[1.805,.069,.061,x*.41+part,z+.062],[height-.021,.014,.023,part+s*.03,z+.172]],glint if j==2 else hair,0,16)
			if index==10:dot(p,.22*s,1.684,-.094,.232,.286,.329,hair,s*.54)

func backpack(p):
	var dark="191c28"
	for s in [-1,1]:
		dot(p,s*.178,1.113,-.089,.069,.396,.137,dark,s*.116)
		dot(p,s*.172,1.258,.024,.078,.098,.294,dark)
		slab(p,s*.188,1.001,-.149,.059,.032,.027,"626977")
	shape(p,[[.681,.053,.042,0,.182],[.706,.232,.111,0,.193],[.829,.248,.134,0,.203],[1.139,.227,.122,0,.196],[1.236,.177,.097,0,.181],[1.26,.012,.014,0,.156]],dark)
	dot(p,0,.876,.306,.424,.302,.117,"313644")
	slab(p,0,.925,.358,.323,.015,.014,"131620")
	slab(p,.103,.903,.368,.014,.049,.012,SILVER)
	slab(p,0,1.107,.323,.107,.045,.016,"535969")

func embroidered_cap():
	var ivory="fff9e5"
	shape(torso,[[1.67,.353,.33],[1.71,.357,.336],[1.84,.313,.301],[1.918,.184,.182],[1.946,.004,.004]],ivory)
	dot(torso,0,1.675,-.299,.677,.042,.405,ivory)
	dot(torso,0,1.945,0,.051,.026,.051,ivory)
	for row in 3:
		for j in 17:
			var t=TAU*(j+.45*row)/17
			if cos(t)>.88 and row<2:continue
			dot(torso,sin(t)*[.356,.336,.288][row],1.71+.061*row,-cos(t)*[.336,.32,.278][row],.021,.022,.021,hair)
	for j in [-2,-1,1,2]:
		dot(torso,j*.09,1.694,-.425+.012*abs(j),.019,.008,.019,hair)
	var last
	for i in 25:
		var t=TAU*i/24
		var x=.075*pow(sin(t),3)
		var y=.004*(13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t))
		var point=Vector3(x,1.788+y,-.326+.27*y+x*x)
		if i:stroke(torso,last,point,.014,"ac2940")
		last=point

func campus_outfit():
	var p=torso
	var ink="242630"
	if index==18:
		shape(p,[[.706,.06,.04],[.72,.227,.152],[.812,.225,.16],[1.16,.219,.157],[1.248,.208,.142],[1.31,.089,.094]],jacket)
		for i in range(-5,6):
			var x=i*.032
			var z=-.158*sqrt(1.-pow(x/.222,2))
			stroke(p,Vector3(x,.755,z),Vector3(x,1.17,z),.005,"e5d9c5")
		for side in [-1,1]:
			slab(p,side*.082,1.227,-.15,.101,.137,.028,jacket,side*.57)
			for y in [1.248,1.273]:
				slab(p,side*.065,y,-.167,.101,.009,.009,ink,side*.57)
		for y in [1.16,1.099,1.038]:dot(p,0,y,-.16,.028,.028,.016,ink)
		return
	if index==15:
		# Grey knitted waistcoat over a white shirt with a woven tartan collar.
		shape(p,[[.685,.04,.03],[.703,.224,.154],[.793,.238,.161],[1.17,.247,.16],[1.256,.192,.139],[1.292,.1,.085]],jacket)
		shape(p,[[.712,.23,.158],[.772,.239,.165]],"807e88")
		shape(p,[[1.068,.003,.004,0,-.167],[1.235,.114,.034,0,-.13],[1.302,.082,.027,0,-.105]],"efebe4")
		shape(p,[[1.228,.163,.129],[1.302,.137,.122],[1.322,.096,.099]],ink,7)
		for side in [-1,1]:
			shape(p,[[1.117,.003,.004,side*.127,-.166],[1.188,.049,.027,side*.119,-.158],[1.253,.058,.043,side*.106,-.137],[1.31,.026,.045,side*.083,-.083]],ink,2.8,18)
			stroke(p,Vector3(0,1.064,-.174),Vector3(side*.101,1.211,-.158),.016,"777581")
			stroke(p,Vector3(side*.092,.848,-.161),Vector3(side*.184,.888,-.114),.015,"6a6770")
		slab(p,0,.905,-.162,.032,.317,.016,"8c8992")
		for j in range(4):dot(p,0,.785+j*.084,-.176,.026,.026,.014,"3b3540")
		return
	if index==16:
		# Cropped cardigan, ribbed trim, white inner shirt and a silver butterfly pin.
		shape(p,[[.708,.04,.033],[.725,.213,.146],[.831,.209,.148],[1.068,.176,.129],[1.216,.209,.139],[1.268,.145,.106],[1.301,.087,.082]],"fffaf0")
		shape(p,[[.842,.204,.154],[.912,.203,.155],[1.095,.197,.15],[1.21,.225,.151],[1.266,.156,.122],[1.29,.099,.103]],jacket)
		shape(p,[[.843,.207,.156],[.899,.208,.158]],"93c4cf")
		shape(p,[[.838,.111,.024,0,-.14],[1.048,.098,.022,0,-.146],[1.205,.085,.022,0,-.149],[1.262,.068,.022,0,-.125]],"fffaf2")
		for side in [-1,1]:
			stroke(p,Vector3(side*.111,.842,-.138),Vector3(side*.084,1.21,-.154),.022,"92c1cc")
			stroke(p,Vector3(side*.084,1.21,-.154),Vector3(side*.094,1.262,-.11),.022,"92c1cc")
			dot(p,.115+side*.017,1.184,-.167,.029,.045,.014,"738597",-side*.53)
			dot(p,.115+side*.016,1.184,-.174,.018,.031,.009,"f3eddd",-side*.53)
			dot(p,.115+side*.014,1.161,-.169,.021,.022,.013,SILVER)
		dot(p,.115,1.175,-.181,.012,.024,.009,"d8b070")
		for j in range(3):dot(p,-.104+.006*j,.914+j*.078,-.156,.016,.016,.01,"f6f0db")
		return
	if index==8:
		shape(p,[[.724,.21,.142],[.785,.218,.151],[.946,.173,.134],[1.182,.21,.15],[1.25,.186,.127],[1.292,.098,.095]],jacket)
		shape(p,[[.493,.06,.045],[.506,.267,.169],[.774,.212,.159],[.849,.193,.15]],"aba1a9")
		shape(p,[[1.132,.001,.002,0,-.159],[1.245,.083,.021,0,-.13],[1.298,.071,.029,0,-.095]],skin)
		for s in [-1,1]:
			stroke(p,Vector3(s*.101,1.264,-.129),Vector3(0,1.119,-.16),.018,"f4e7da")
			stroke(p,Vector3(s*.042,1.252,-.158),Vector3(0,1.18,-.165),.005,SILVER)
		stroke(p,Vector3(0,1.119,-.16),Vector3(-.145,.94,-.105),.016,"baa99d")
		dot(p,0,1.171,-.17,.022,.03,.013,"f1d28f")
		shape(p,[[.847,.197,.154],[.884,.194,.15]],"c2b1a8")
		return
	if index in [13,14,17]:
		shape(p,[[.694,.04,.03],[.712,.247,.166],[.88,.233,.15],[1.19,.247,.149],[1.258,.213,.131],[1.304,.098,.092]],jacket)
		dot(p,0,1.282,-.017,.259,.065,.243,"cbbda9" if index==14 else ("e7e5e2" if index==17 else "cecdb2"))
		if index==14:
			backpack(p)
			for j in range(3):slab(p,-.1+.017*j,1.085,-.146,.009,.025+.009*j,.013,"d7a348",-.57)
		return
	shape(p,[[.706,.062,.058],[.722,.23,.162],[.811,.249,.172],[1.187,.249,.164],[1.254,.217,.146],[1.296,.112,.121]],jacket,8 if index==10 else 0)
	if index!=10:
		var hood=ink if index==9 else Color(jacket).darkened(.21).to_html(false)
		dot(p,0,1.194,.149,.522,.29,.282,hood)
		dot(p,0,1.243,.166,.489,.187,.251,ink if index==9 else jacket)
		for s in [-1,1]:
			dot(p,s*.137,1.247,-.056,.167,.188,.254,hood,-s*.51)
	if index in [7,10,12]:
		var tee="fff9ed" if index==10 else "181923"
		shape(p,[[.72,.09,.021,0,-.151],[1.04,.104,.028,0,-.154],[1.226,.134,.032,0,-.139],[1.284,.091,.037,0,-.11]],tee)
		for s in [-1,1]:
			stroke(p,Vector3(s*.093,.729,-.16),Vector3(s*.121,1.223,-.154),.012,"657990" if index==10 else "929199")
			slab(p,.134*s,1.197,-.152,.06,.177,.035,"617b94" if index==10 else jacket,-s*.42)
		if index==10:
			for j in range(4):dot(p,.134,.807+j*.094,-.149,.019,.019,.014,ink)
		if index==7:
			for s in [-1,1]:slab(p,-.057+.014*s,1.105,-.181,.008,.053,.011,"f3c565",.52*s)
			slab(p,-.058,1.099,-.184,.062,.006,.008,"f3c565",.11)
		if index==12:
			for j in range(5):slab(p,-.05+.025*j,1.058,-.185,.015,.047,.009,"7bc7aa",-.24)
			slab(p,0,1.017,-.184,.109,.009,.009,"dfebdf")
	elif index==9:
		shape(p,[[.697,.035,.03],[.71,.229,.163],[.716,.231,.164],[.808,.252,.176],[.989,.253,.175]],ink)
		slab(p,0,.977,-.173,.072,.513,.019,ink)
		for s in [-1,1]:dot(p,.078*s,1.223,-.143,.135,.228,.098,ink,-s*.65)
		slab(p,0,1.117,-.188,.016,.053,.011,SILVER)
	else:
		shape(p,[[1.108,.001,.001,0,-.168],[1.231,.114,.022,0,-.145],[1.273,.078,.029,0,-.122]],"b1bac1")
		slab(p,0,.918,-.17,.014,.394,.014,"101522")
		slab(p,0,1.099,-.185,.023,.053,.014,"818690")
		backpack(p)
	if index in [9,12]:
		for s in [-1,1]:
			slab(p,s*.071,1.132,-.193,.009,.17,.009,"494c5b",s*.08)
			slab(p,s*.078,1.048,-.194,.012,.026,.012,SILVER)

