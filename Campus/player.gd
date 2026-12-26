extends "res://student.gd"

# The playable cast shares the student joints. Measurements are in metres.
const NAMES=["理解","饭好闻","刘刚","丹姐","猴子","吴文洵","杰文","牛牛","五月花","宇浩","白鸟飞","京白羊","小黄","六一然","航哥","乔治","张兑","洋洋","纯情学妹","张一北","赵博","胖东","刘主任","石主任","沈笑傲","鸭梨","阿岳","燕燕","须佩","张旭","涵涵","理亦非","明明"]
const LOOKS=["长直发  /  绿挂绳","黑色外套  /  白色连帽衫","银框眼镜  /  浅色长外套","棕色长发  /  格纹套装","细框眼镜  /  龙纹短袖","黑框眼镜  /  深灰羽绒服","方框眼镜  /  军绿羽绒服","蓬松卷发  /  炭灰短袖外套","长发细框  /  浅灰交领衫","浅色镜框  /  黑白拼色外套","蓬松刘海  /  蓝格纹衬衫","碎短发  /  黑色连帽外套","中分短须  /  黑色叠穿外套","半框眼镜  /  浅米色短袖","背头  /  黑色双肩包","细框眼镜  /  格纹领灰马甲","高丸子头  /  浅蓝针织开衫","短发  /  白色短袖","米白波点帽  /  条纹领针织衫","层次中长发  /  藏青运动服","圆框眼镜  /  豆沙粉连帽衫","短刺发  /  荧光绿短袖  /  双肩包","短发  /  深蓝衬衫","短寸  /  灰色长款羽绒服","细框眼镜  /  藏蓝连衣裙","九班数学  /  白色短袖、窄框眼镜","九班生物  /  低发髻、杏色长裙","九班语文  /  灰色上衣、银色吊坠","九班物理  /  短发、黑色上衣","半框眼镜  /  藏青卫衣  /  体育委员","毛绒大兜帽  /  细框大眼镜  /  长直发","银色圆框眼镜  /  侧马尾  /  黑白拼色外套","半框眼镜  /  白毛领羽绒服  /  蓝牙耳机"]
const ACCENTS=["63c8ae","81b5eb","b2bd89","edaaa1","e8b35f","97abd0","a8b995","e9b77c","cfa5c6","89cacf","83a9d7","9ac6a4","72c9be","b9c989","e3aa82","c6b6a1","85d4d7","849de0","e19396","938fc3","e6aaaa","c4e264","699aca","8a9ba7","dab675","93bebf","d7b692","bdafc7","8b9eb1","6fa6d8","f0c4a8","ceb4e9","8ecae6"]
const HAIR=["241e28","211f2a","241f24","543328","201e26","272531","222534","38292a","201c26","24232a","302125","282735","33252a","191d27","20212b","1e1e28","36262a","23222c","291e26","22212b","24212b","231b20","171d28","262329","261e23","261f21","1e1921","30232a","231f25","241f22","2c201b","3c2925","322524"]
const COAT=["e6ecdc","16171c","c6c5ac","ead1af","191d28","384459","767f62","363339","d7ccc3","f1efee","c3cee0","232632","292932","e9e7d2","dfcdb5","99969a","abd7dd","faf8f4","fff6dd","20243c","ce9e9f","d3ef53","182947","71767e","292b49","fff8eb","1f1b25","989699","1d1e26","2e3a4c","e6d9c3","222733","f3f2ee"]
const PANTS=["475672","526281","252937","73574e","a1abb4","222c41","34394f","474756","81768a","333c4a","4c6481","657285","384150","687890","424757","373849","677e98","323446","404254","242941","1f202d","25242f","141e31","272935","f2be96","292937","dfc496","283457","303138","23252f","4c5a70","35394b","2b3140"]
const SKINS=["ffceb0","f3b390","f2b690","ffccb0","e5a478","f6bd99","ffbd90","e9ab80","fcc4a6","f0b493","f6bc91","f5ba92","f0ae84","f9c4a6","e7a883","efb691","ffceb5","f5b58b","ffceb2","ffdac6","f5be9e","e5a177","e8b191","e8af88","ffd3ac","f3bd98","f6c39f","ebb495","de9f79","f3be9a","ffccb2","ffcfb5","f5be9a"]
const SILVER="c1ced7"
# Save IDs stay stable even when the display order changes.
const ORIGINAL=6
const SUBJECTS={25:"数学",26:"生物",27:"语文",28:"物理"}
const TEACHERS=[22,23,25,26,27,28]
const GIRLS=[0,3,8,16,18,19,24,25,26,27,30,31]
const ORDER=[ORIGINAL,0,1,2,3,4,5,7,30,8,9,10,11,12,13,14,15,16,17,18,19,20,21,24,29,31,32,22,23,25,26,27,28]
var index=ORIGINAL
var dress
var lap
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
	if r < 0.032:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shadow_parts.erase(n)

func fabric():
	if plaid:return plaid
	var cache := _get_shared_cache()
	var plaids: Dictionary = cache["plaids"] if not cache.is_empty() else {}
	if plaids.has(index):
		plaid = plaids[index]
		return plaid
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
	if not cache.is_empty():
		plaids[index] = plaid
	return plaid

# A sequence of horizontal ellipse sections, bottom to top. Optional x/z offsets
# allow tapered curls, the coat flare and fitted cuffs to share one mesh builder.
func shape(p,rows,col,checks=0.0,steps=24):
	_ensure_shared_cache()
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var max_r: float = 0.0
	for j in range(rows.size()):
		var r=rows[j]
		max_r = maxf(max_r, maxf(r[1], r[2]))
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
	if max_r < 0.085:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		_shadow_parts.append(node)
	p.add_child(node)
	return node

func glasses(p,s):
	var col=["a66b43","","938375","","504744","242536","","26222a","694f61","eed9bc","38282a","","","191926","","b09b82","","","","","a48974","35283e","","","c09d77","756048","a98265","","","1f222c","252126","d4d2ce","1c1d24"][index]
	if col=="":return
	var roundness=[.9,0.,.73,0.,.94,.55,0,0.7,0.91,0.61,0.63,0,0,0.72,0,.64,0,0,0,0,0.98,0.65,0,0,.89,.58,.82,0,0,.68,.72,.98,.64][index]
	var wide=.106 if index in [30,31] else (.102 if index==32 else (.099 if index!=4 else .092))
	var thick=[.011,0.,.009,0.,.008,.012,0,0.013,0.008,0.013,0.009,0,0,0.014,0,.008,0,0,0,0,0.007,0.011,0,0,.007,.007,.006,0,0,.013,.008,.009,.014][index]
	var prev
	for i in range(25):
		var a=TAU*i/24
		var u=sign(cos(a))*pow(abs(cos(a)),roundness)
		var v=sign(sin(a))*pow(abs(sin(a)),roundness)
		var point=Vector3(s*(.12+wide*u),1.491+v*(.091 if index in [30,31] else (.068 if index in [5,15,25] else .082)),-.309+.013*u)
		if i>0:stroke(p,prev,point,thick,SILVER if index in [5,7,13,15,32] and v<-.10 else col)
		prev=point
	stroke(p,Vector3(.216*s,1.518,-.296),Vector3(.276*s,1.51,.004),thick,col)
	if s==1:slab(p,0,1.509,-.32,.052,thick,.012,SILVER if index==32 else col)

func head():
	var p=torso
	dot(p,0,1.308,0,.176,.18,.176,skin)
	shape(p,[[1.26,.021,.025,0,-.065],[1.286,.121,.135,0,-.06],[1.34,.205,.192,0,-.04],[1.42,.263,.229,0,-.029],[1.54,.284,.249,0,-.016],[1.66,.265,.233],[1.75,.183,.164],[1.8,.001,.001]],skin,0,36)
	for s in [-1,1]:
		dot(p,.268*s,1.456,-.008,.097,.14,.094,skin)
		dot(p,.281*s,1.453,-.049,.038,.068,.021,"d68370")
		var eye=pivot(p,Vector3(s*.111,1.483,-.248))
		eye_nodes.append(eye)
		var h=[.088,.073,.055,.092,.078,.075,0,0.071,0.086,0.055,0.056,0.074,0.057,0.074,0.065,.064,.091,.073,.086,0.089,0.069,0.067,0.052,0.051,.081,.062,.061,.064,.051,.068,.090,.088,.068][index]
		dot(eye,0,0,0,.055,h,.034,"302334")
		dot(eye,0,-h*.22,-.013,.033,h*.37,.009,"835043")
		dot(eye,.009,h*.21,-.018,.016,.02,.008,"fffdf5")
		if index in [22,23,28]:
			dot(p,.112*s,1.546,-.25,.102,.021,.019,hair,s*.16)
		else:dot(p,.112*s,1.555,-.245,.08,.014,.018,hair,-s*.14)
		if long_hair:
			dot(eye,s*.012,h*.39,-.006,.066,.015,.019,hair,s*.1)
		if index not in TEACHERS:dot(p,.163*s,1.419,-.211,.071,.025,.028,"ed907d")
		glasses(p,s)
	dot(p,0,1.437,-.261,.025,.018,.015,"e8a182")
	var smile=[.011,.006,.018,.012,.004,.005,0,0.003,0.014,0.004,0.021,0.006,0.021,0.006,0.002,.004,.015,.013,.01,0.004,0.007,0.005,-0.004,-0.006,.013,.005,.01,.013,.003,.014,.015,.008,.010][index]
	for s in [-1,1]:
		stroke(p,Vector3(0,1.375,-.253),Vector3(.038*s,1.375+smile,-.247),.009,"9e4d48")
	if index==32:
		# 右耳白色无线蓝牙耳机（还原照片标志性细节）
		dot(p,-.286,1.448,-.052,.038,.044,.036,"fafaff")
		stroke(p,Vector3(-.292,1.442,-.056),Vector3(-.296,1.372,-.064),.014,"f2f4f8")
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
	if index==32:
		# 明明：蓬松微卷微分碎短发（饱满微蓬发顶 + 两侧自然蓬松 + 额前轻盈碎刘海露眉框眼镜）
		var p=torso
		var sheen="4d3836"
		dot(p,0,1.622,.056,.655,.495,.575,hair)
		dot(p,0,1.748,-.025,.668,.375,.572,hair)
		for i in range(9):
			var a:float=float(i)*TAU/9.0
			dot(p,.248*sin(a),1.73+.032*sin(3.0*a),-.185*cos(a),.205,.195,.205,sheen if i%3==0 else hair,cos(a)*.35)
		for s in [-1,1]:
			dot(p,.282*s,1.615,-.038,.115,.265,.255,hair)
		for i in range(9):
			var x:float=(i-4)*.056
			var z:float=-.274+x*x*1.55
			var y:float=1.555+.025*absf(sin(float(i)*1.7))
			shape(p,[[y,.004,.005,x,z],[y+.056,.042,.034,x,z],[1.735,.064,.058,x*.9,z+.024],[1.855,.038,.040,x*.55,z+.14]],sheen if i in [1,4,7] else hair,0,12)
		return
	if index==31:
		var p=torso
		dot(p,0,1.591,.086,.607,.509,.532,hair)
		dot(p,0,1.737,.002,.565,.27,.473,hair)
		for s in [-1,1]:
			shape(p,[[1.365,.012,.018,s*.26,-.063],[1.52,.046,.089,s*.26,-.094],[1.656,.065,.109,s*.225,-.119],[1.758,.095,.122,s*.137,-.127],[1.849,.052,.056,s*.039,-.07]],hair)
			for k in range(3):
				var c="604033" if k==0 else "4e352b"
				shape(p,[[1.27+k*.036,.002,.002,s*(.277+k*.016),-.077],[1.463,.009,.013,s*(.267+k*.013),-.135],[1.632,.012,.018,s*(.234+k*.019),-.201+k*.014],[1.755,.015,.023,s*(.147+k*.022),-.227+k*.013],[1.831,.005,.007,s*.025,-.135+k*.01]],c,0,10)
		dot(p,-.227,1.392,.106,.173,.13,.151,"efe5c9")
		var tail=pivot(p,Vector3(-.234,1.40,.098))
		locks.append(tail)
		shape(tail,[[-.642,.011,.009,.08,-.28],[-.565,.083,.067,.053,-.301],[-.43,.116,.091,.02,-.31],[-.28,.092,.086,-.018,-.263],[-.15,.072,.091,-.039,-.147],[0,.05,.06,0,0]],hair)
		for k in range(4):
			var u=(k-1.5)*.037
			shape(tail,[[-.647+.04*k,.002,.003,.06+u,-.296],[-.51,.012,.009,u+.032,-.392],[-.387,.009,.01,u,-.398],[-.27,.013,.008,u-.013,-.339],[-.14,.003,.004,u-.026,-.196]],"614235" if k%2 else "52352d",0,8)
		dot(p,.023,1.326,-.226,.009,.009,.008,"905d50")
		return
	if index==30:
		# 涵涵：自然红润白皙脸蛋完全露明 + 柔顺深栗棕长直发与轻盈空气齐刘海 + 照片标志性奶油米杏毛绒大兜帽（仅包后脑与头顶外缘，绝不遮脸！）
		var p=torso
		var sheen="523b30"
		var hood_outer="e6d9c3"
		var fur_col="d8c4a6"
		var fur_hi="e7dac5"
		# 1. 完整饱满的深栗棕头顶与后发底衬（先奠定正常自然发际线！）
		dot(p,0,1.605,.058,.602,.485,.542,hair)
		dot(p,0,1.718,-.022,.608,.332,.535,hair)
		# 2. 照片标志性的轻薄空气齐刘海（9 缕柔和细密发束，清晰露额前微隙、自然垂于细框大眼镜上方！）
		for i in range(9):
			var x=(i-4)*.052
			var z=-.268+x*x*1.55
			var y=1.558+.024*absf(sin(float(i)*1.3))
			shape(p,[[y,.003,.003,x,z],[y+.056,.034,.026,x,z],[1.718,.054,.048,x*.88,z+.024],[1.825,.032,.034,x*.55,z+.115]],sheen if i in [1,4,7] else hair,0,12)
		# 3. 两颊柔顺垂落胸前的深栗棕长直发 + 背后垂肩长发
		for s in [-1,1]:
			var side_lock=pivot(p,Vector3(0,1.66,0))
			locks.append(side_lock)
			shape(side_lock,[[-.76,.010,.008,.168*s,-.212],[-.56,.064,.048,.216*s,-.190],[-.30,.066,.082,.268*s,-.140],[-.10,.068,.125,.272*s,-.078],[.05,.072,.145,.234*s,-.072],[.15,.082,.118,.126*s,-.074]],hair,0,16)
			shape(side_lock,[[-.66,.004,.004,.186*s,-.224],[-.42,.036,.030,.232*s,-.190],[-.18,.046,.052,.264*s,-.128],[.02,.042,.058,.234*s,-.078]],sheen,0,12)
		var back_lock=pivot(p,Vector3(0,1.60,.11))
		locks.append(back_lock)
		shape(back_lock,[[-.78,.14,.038,0,.155],[-.62,.25,.072,0,.162],[-.32,.28,.105,0,.135],[-.04,.27,.135,0,.075]],hair,0,16)
		# 4. 奶油米杏保暖大兜帽后罩（圆心后移至 z=+0.115，优雅包住后脑、耳后与头顶，绝不遮盖脸部和齐刘海！）
		dot(p,0,1.62,.128,.75,.66,.52,hood_outer)
		dot(p,0,1.76,.055,.72,.38,.44,hood_outer)
		dot(p,0,1.32,.175,.58,.26,.34,"d8cab3")
		# 5. 连续圆润的厚实毛绒帽口滚边（34 颗紧密重叠柔绒球，顺着脸颊两侧绕过头顶，绝无方棱锯齿！）
		for k in range(35):
			var t_a:float=-2.05+float(k)*(4.10/34.0)
			var fx:float=sin(t_a)*0.352
			var fy:float=1.592+cos(t_a)*0.326
			var fz:float=-0.162+pow(absf(sin(t_a)),1.5)*0.072
			var sz:float=0.126+0.010*sin(float(k)*2.3)
			dot(p,fx,fy,fz,sz,sz*1.04,sz*1.12,fur_col if k%3!=0 else fur_hi)
		return
	if index==29:
		# 王九日：蓬松顺毛碎刘海短发，发顶圆润饱满，额前自然碎刘海
		var p=torso
		var sheen="352e33"
		dot(p,0,1.615,.058,.626,.475,.556,hair)
		dot(p,0,1.725,-.018,.632,.345,.546,hair)
		for s in [-1,1]:
			dot(p,.265*s,1.595,-.038,.092,.255,.245,hair)
		for i in range(9):
			var x=(i-4)*.058
			var z=-.272+pow(abs(x)*3.2,2)*.115
			var y=1.525+0.032*sin(i*1.35)
			shape(p,[[y,.004,.005,x,z],[y+.062,.042,.034,x,z],[1.735,.064,.058,x*.9,z+.024],[1.845,.036,.038,x*.52,z+.145]],sheen if i%3==1 else hair,0,12)
		return
	if index>=25:
		var p=torso
		dot(p,0,1.655,.054,.603,.425,.548,hair)
		if index==28:
			dot(p,0,1.75,-.069,.564,.211,.411,hair)
			for i in range(-3,4):
				dot(p,i*.073,1.692+.029*cos(i),-.185,.109,.113,.132,hair,-.34)
			return
		dot(p,0,1.53,.19,.535,.425,.372,hair)
		var y=[1.67,1.409,1.55][index-25]
		dot(p,0,y,.342,.311,.259,.253,hair)
		for side in [-1,1]:
			var split=.042 if index==25 else -.065 if index==26 else .014
			shape(p,[[1.449,.018,.02,.272*side,-.051],[1.589,.055,.076,.244*side,-.106],[1.691,.087,.073,.189*side,-.148],[1.769,.105,.099,.105*side+split,-.108],[1.844,.058,.052,split,-.021]],hair)
			if index==26:
				dot(p,.298*side,1.372,-.03,.051,.112,.032,"e1cba6")
				dot(p,.298*side,1.375,-.043,.031,.067,.02,"514246")
			if index==27:
				dot(p,.126*side,1.687,-.209,.224,.198,.103,hair,-side*.5)
				dot(p,.231*side,1.61,-.146,.091,.203,.096,hair,-side*.27)
		return
	if index>=7 and index not in [8,18,19]:
		sculpt_hair()
		return
	var cut=0 if index in [8,18,19] else index
	var depth=[.31,.291,.293,.322,.268,.303][cut]
	var top=[1.86,1.894,1.85,1.864,1.837,1.888][cut]
	var sheen=["372b35","302a3a","352a2c","774837","312a33","413846"][cut]
	dot(torso,0,1.602,.064,.618,.502,depth*1.89,hair)
	dot(torso,0,1.712,-.026,.626,2*(top-1.712),depth*1.86,hair)
	if long_hair:
		var back=pivot(torso,Vector3(0,1.63,.106))
		locks.append(back)
		var low=-.69 if index==19 else -.76 if index==8 else -.85 if index in [0,18] else -1.02
		shape(back,[[low,.14,.04,0,.157],[low+.08,.26,.075,0,.164],[-.56,.296,.112,0,.145],[-.23,.313,.167,0,.074],[.02,.299,.202,0,.016],[.14,.18,.122]],hair)
		for i in range(-3,4):
			var x=.077*i
			shape(back,[[low+.026*abs(i),.004,.003,x,.169],[low+.16,.059,.042,x*1.12,.212],[-.49,.059,.039,x*1.12,.224],[-.21,.07,.074,x,.17],[.04,.052,.054,x*.83,.106]],sheen if i in [-2,1] else hair,0,10)
		for s in [-1,1]:
			var side=pivot(torso,Vector3(0,1.67,0))
			locks.append(side)
			var end=-.54 if index==19 else -.73 if index==8 else -.81 if index in [0,18] else (-.87 if s>0 else -.675)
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
	if index==32:
		# 明明：白色蓬松大毛领羽绒外套（敞穿）+ 灰绿罗纹高领拉链毛衣内搭 + 单侧斜挎黑背包带
		var p=torso
		# 白色羽绒蓬松主体分格
		for j in range(5):
			dot(p,0,.748+j*.112,0,.555,.232,.405,jacket)
		# 内搭灰绿罗纹高领拉链毛衣（胸前敞口显露 + 银色拉链）
		shape(p,[[.72,.108,.032,0,-.162],[1.06,.116,.038,0,-.168],[1.24,.128,.045,0,-.148],[1.32,.105,.095,0,-.02]],"8c8f83")
		slab(p,0,1.04,-.202,.016,.44,.014,SILVER)
		slab(p,0,1.21,-.210,.028,.055,.016,"a5b2bc")
		# 敞开的白色羽绒服左右门襟
		for s in [-1,1]:
			slab(p,s*.156,.96,-.176,.088,.54,.042,"e6e5e0",-s*.08)
		# 照片标志性蓬松暖白大毛领（环绕颈后与双肩）
		for k in range(15):
			var a:float=-2.1+float(k)*(4.2/14.0)
			var fx:float=sin(a)*0.275
			var fz:float=0.05+cos(a)*0.215
			var fy:float=1.275+0.025*cos(a)
			dot(p,fx,fy,fz,.145,.135,.145,"fffbf0" if k%2==0 else "f3ebd8")
		# 单侧斜挎黑色背包带（左肩斜跨）
		stroke(p,Vector3(.175,1.265,-.08),Vector3(.165,.78,-.195),.038,"22242c")
		stroke(p,Vector3(.175,1.265,.08),Vector3(.165,.78,.205),.038,"22242c")
		return
	if index==31:
		var p=torso
		shape(p,[[.626,.18,.109],[.649,.241,.166],[.75,.258,.182],[.94,.248,.18],[1.12,.243,.177],[1.213,.245,.165],[1.285,.146,.124]],jacket)
		shape(p,[[.693,.255,.183],[.72,.265,.192],[.84,.259,.191],[.866,.253,.182],[.879,.261,.19],[1.014,.254,.186]],"fff1d8")
		dot(p,0,1.245,.089,.548,.225,.302,"f6eddc")
		for side in [-1,1]:
			dot(p,.135*side,1.241,-.02,.19,.135,.235,"f8efda",side*.34)
			stroke(p,Vector3(.091*side,1.26,-.157),Vector3(0,1.123,-.193),.008,SILVER)
			slab(p,.161*side,.816,-.154,.125,.024,.034,"d9cdbb",side*.78)
		slab(p,0,.886,-.192,.026,.462,.018,jacket)
		dot(p,0,1.118,-.202,.058,.058,.023,SILVER)
		dot(p,0,1.118,-.217,.038,.038,.016,"9e79b6")
		dot(p,.008,1.126,-.226,.013,.012,.007,"fff9ed")
		return
	if index==30:
		# 涵涵：奶油米白冬日毛绒连帽厚外套（柔和暖杏领口 + 精致门襟 + 斜插口袋）
		var p=torso
		shape(p,[[.635,.075,.055],[.660,.258,.186],[.780,.262,.190],[1.060,.244,.178],[1.215,.252,.176],[1.275,.198,.154],[1.318,.118,.116]],jacket)
		# 奶油厚毛领围脖衔接头部大兜帽
		dot(p,0,1.288,-.045,.46,.165,.36,"e2d2ba")
		dot(p,0,1.275,-.115,.36,.135,.22,"d8c5a8")
		# 精致暗门襟与暖杏斜插口袋
		slab(p,0,.955,-.186,.024,.56,.016,"d4c5ae")
		for j in range(4):
			dot(p,0,.745+j*.128,-.195,.024,.024,.014,"c4b299")
		for s in [-1,1]:
			slab(p,s*.142,.825,-.162,.118,.026,.042,"d5c4aa",s*.34)
		return
	if index==29:
		# 王九日：深藏青宽松圆领长袖卫衣 + 黑色内搭领边
		var p=torso
		shape(p,[[.71,.06,.05],[.726,.246,.176],[.82,.258,.182],[1.165,.252,.174],[1.242,.222,.152],[1.296,.116,.116]],jacket)
		dot(p,0,1.286,-.014,.258,.062,.238,"1c1e26")
		dot(p,0,1.272,-.018,.288,.055,.258,"242f3e")
		return
	if index>=25:
		var p=torso
		var w=.261 if index==28 else .221
		shape(p,[[.724,w,.167],[.774,w+.01,.175],[.95,w-.019,.157],[1.157,w,.172],[1.216,w,.141],[1.265,.106,.097]],jacket)
		if index==25:
			for side in [-1,1]:stroke(p,Vector3(side*.099,1.25,-.088),Vector3(0,1.168,-.174),.013,"dbd8ce")
		if index==26:
			shape(p,[[.275,.335,.296],[.309,.335,.295],[.791,.24,.186],[.911,.216,.169]],pants)
			shape(p,[[.87,.23,.182],[.911,.218,.171]],"c7a880")
			for i in range(-4,5):
				var u=i*.27
				stroke(p,Vector3(.216*sin(u),.874,-.179*cos(u)),Vector3(.335*sin(u),.284,-.297*cos(u)),.006,"c7ac82")
		if index==27:
			for side in [-1,1]:stroke(p,Vector3(side*.086,1.246,-.093),Vector3(0,1.101,-.178),.005,"eee6d8")
			dot(p,0,1.088,-.18,.041,.046,.012,"fff2e4")
		if index==28:shape(p,[[1.201,.173,.127],[1.241,.143,.115],[1.292,.114,.106]],"303038")
		return
	if index==24:
		dress=shape(torso,[[.292,.303,.237],[.31,.306,.24],[.74,.213,.174],[.935,.171,.14],[1.158,.211,.169],[1.227,.211,.139],[1.267,.095,.094]],jacket)
		lap=shape(torso,[[.56,.24,.126,0,-.31],[.654,.264,.301,0,-.128],[.69,.266,.305,0,-.135],[.796,.247,.284,0,-.129],[.89,.189,.154],[.935,.171,.14],[1.158,.211,.169],[1.227,.211,.139],[1.267,.095,.094]],jacket)
		lap.visible=false
		shape(torso,[[.888,.189,.154],[.948,.184,.15]],"dfbf7c")
		dot(torso,0,.917,-.155,.085,.085,.025,"ffe2a2")
		dot(torso,0,.917,-.168,.057,.056,.013,"946637")
		for side in [-1,1]:
			slab(torso,.087*side,1.206,-.144,.115,.088,.026,"1e2038",side*.45)
			slab(torso,.111*side,1.105,-.146,.119,.035,.03,"484966")
		for i in 4:dot(torso,0,1.174-i*.066,-.164,.017,.017,.015,"d9c4a4")
		return
	if index>=19:
		winter_and_sports_outfit()
		return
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
	var upper=jacket if index==24 else (skin if index==3 else pants)
	shape(leg,[[-.376,wide*.94,wide],[-.24,wide,wide],[-.058,wide*1.08,wide*1.19],[.042,wide,wide]],upper)
	var shin=pivot(leg,Vector3(0,-.33,0))
	dot(shin,0,-.012,0,wide*1.92,wide*1.95,wide*2,upper)
	shape(shin,[[-.33,wide*.77,wide*.82],[-.255,wide*.93,wide],[-.143,wide,wide*1.029],[0.,wide*.95,wide]],upper)
	if index in [3,24]:shape(shin,[[-.34,.077,.083],[-.17,.085,.089],[-.132,.086,.09]],"fff3d9")
	var shoe="282631" if index in TEACHERS else "533e40" if index==3 else SHOE
	dot(shin,0,-.341,-.045,.194,.167,.306,shoe)
	slab(shin,0,-.394,-.047,.177,.056,.276,"191821" if index in TEACHERS else "d9dce0")
	slab(shin,0,-.322,.072,.13,.045,.04,ACCENTS[index])
	for j in range(2):slab(shin,0,-.281-j*.012,-.111-j*.023,.108,.012,.016,"454452" if index in TEACHERS else "afb9c6")
	var short_sleeves=index in [0,3,4,7,10,13,14,17,18,21,24,25,26,27]
	var arm=pivot(torso,Vector3(([.237,.256,.268,.217,.263,.275,0.,.266,.224,.262,.258,.252,.27,.24,.257,.246,.217,.246,.222,0.231,0.258,0.249,0.245,0.284,.224,.229,.224,.23,.254,.258,.238,.255,.264][index])*s,1.207,0))
	var size=[.079,.093,.105,.076,.098,.101,0,0.1,0.081,0.102,0.1,0.095,0.107,0.087,0.092,.087,.08,.09,.082,0.084,0.098,0.089,0.088,0.11,.083,.083,.085,.088,.097,.096,.092,.099,.104][index]
	var sleeve_end=[-.14,-.25,-.25,-.179,-.263,-.25,0,-0.215,-0.25,-0.25,-0.26,-0.25,-0.25,-0.152,-0.204,-.25,-.25,-.185,-.163,-0.25,-0.25,-0.17,-0.25,-0.25,-.085,-.139,-.141,-.158,-.24,-.25,-.25,-.25,-.25][index]
	var sleeve="f1eee6" if index==15 else jacket
	shape(arm,[[sleeve_end-.018,.026,.024],[sleeve_end,size,size*1.13],[-.088,size,size*1.11],[.03,size*.935,size],[.084,size*.4,size*.51],[.089,.004,.003]],sleeve,4 if index in [3,10] else 0)
	if short_sleeves:dot(arm,0,-.196,0,.119,.239,.14,skin)
	var elbow=pivot(arm,Vector3(0,-.245,0))
	var lower="1c1e26" if index==29 else ("242630" if index==9 else sleeve)
	dot(elbow,0,-.099,0,size*1.96,.343,size*2.03,skin if short_sleeves else lower)
	if index==10:
		shape(arm,[[-.28,.092,.1],[-.263,.11,.121],[-.212,.108,.119]],"8b9fb4")
	if index==9:shape(arm,[[-.27,.091,.106],[-.245,.106,.117],[-.194,.105,.119]],"242630")
	if not short_sleeves:
		dot(arm,0,-.232,0,size*1.94,.167,size*2.17,lower)
		var cuff={2:"acae92",8:"bdada2",15:"e3ded9",16:"86b9c7",20:"b8878a",22:"111d34",23:"50555d",30:"dccab0",32:"dedcd6"}.get(index,"293349")
		shape(elbow,[[-.227,size*.79,size*.84],[-.166,size*.92,size*.95]] if index>=15 else [[-.224,size*.73,size*.77],[-.173,size*.79,size*.85]],cuff)
		if index==15:dot(elbow,.075*s,-.194,0,.014,.021,.021,"615764")
	if index in [4,14] and s==1:
		dot(elbow,0,-.186,0,.155,.061,.164,"242737")
		slab(elbow,.069,-.186,0,.024,.067,.079,"434e59")
	dot(elbow,0,-.262,0,.123,.163,.132,skin)
	if index==3 and s<0:
		slab(elbow,-.039,-.227,-.031,.043,.211,.114,"bc96d8")
		for j in range(2):dot(elbow,-.063,-.151+.042*j,-.056,.02,.035,.035,"393348")
	if index==19:
		for j in [-1,1]:
			slab(arm,s*.078,-.098,j*.022,.014,.281,.019,"edeef6")
			slab(elbow,s*.075,-.081,j*.022,.014,.194,.019,"edeef6")
	if index==20:
		slab(leg,s*.091,-.162,0,.012,.387,.032,"fef7ef")
		slab(shin,s*.084,-.142,0,.012,.298,.032,"fef7ef")
	if index==23:
		for j in 2:
			dot(arm,0,-.05-j*.137,0,.242,.235,.254,jacket)
			dot(elbow,0,-.022-j*.119,0,.231,.213,.247,jacket)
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
	long_hair=index in GIRLS
	var first=torso.get_child_count()
	head()
	if index==18:embroidered_cap()
	if index in [17,23]:
		var mount=pivot(torso,Vector3(0,1.285,0))
		for j in range(torso.get_child_count()-2,first-1,-1):
			var node=torso.get_child(j)
			node.reparent(mount,false)
			node.position-=mount.position
		mount.scale=Vector3(.84,1.095,.94) if index==23 else Vector3.ONE*.94
	outfit()
	for s in [-1,1]:build_limbs(s)
	animate(0.,0.,false)

func seated_dress(sitting):
	if dress:
		dress.visible=not sitting
		lap.visible=sitting

func animate(dt,speed,in_air):
	seated_dress(false)
	super.animate(dt,speed,in_air)
	if index==24:
		for joint in limbs:
			joint[0].rotation.x*=.45
			joint[1].rotation.x*=.70
		dress.scale.z=1.+.26*blend*absf(sin(phase))
	if index==26:
		for joint in limbs:joint[0].rotation.x*=.39
	clock+=dt
	for eye in eye_nodes:eye.scale.y=1.-.92*max(0.,1.-abs(fposmod(clock,3.8)-3.68)*14.)
	for lock in locks:
		lock.rotation.x=-.034-.065*blend*(1.+sin(phase))-.018*sin(2.*clock)
		lock.rotation.z=sin(phase)*.036*blend


# School movement uses the distance covered, independently of the timetable.
func school_walk(dt:float,speed:float):
	var pace=clampf(speed,0.,11.5)
	var run=smoothstep(4.5,8.5,pace)
	var stride=lerpf(1.92,3.08,run)
	var cycle=fposmod(phase+TAU*dt*pace/stride,TAU)
	# Preserve eye, hair and clothing animation while driving the step phase.
	phase=cycle-dt*(5.1+pace*.95)
	animate(dt,pace,false)
	var weight=blend
	var swing=sin(phase)
	var skirt=.54 if index in [24,26] else 1.
	torso.rotation=Vector3(-(.035+.11*run),swing*.075,cos(phase)*.023)*weight
	torso.position.y=.008*sin(clock*2.9)+(.024+.035*run)*weight*absf(cos(phase))
	for joint in limbs:
		var side:float=joint[4]
		var reach=swing*side
		var lift=maxf(0.,cos(phase)*side)
		var knee=(.085+(.58+.65*run)*lift)*weight*skirt
		joint[0].rotation=Vector3(reach*(.54+.26*run)*weight*skirt+knee*.53,0,0)
		joint[1].rotation=Vector3(-knee,0,0)
		joint[2].rotation=Vector3((-reach*(.46+.26*run)-.12)*weight,0,side*.095)
		joint[3].rotation=Vector3(.28+weight*(.16+.67*run+.09*lift),0,0)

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
	if index in [16,24]:
		# Swept hair gathered high, with loose tapered locks at the cheeks.
		dot(p,0,1.601,.089,.592,.512,.548,hair)
		dot(p,0,1.711,.028,.601,.32,.508,hair)
		dot(p,0,1.805,.133,.438,.19,.382,hair)
		if index==24:
			dot(p,0,1.53,.336,.302,.258,.262,hair)
			dot(p,0,1.342,.366,.221,.404,.18,hair)
		else:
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
	if index in [21,22,23]:
		var crown={21:1.855,22:1.844,23:1.813}[index]
		dot(p,0,1.61,.069,.593,.435,.506,hair)
		dot(p,0,1.721,0,.568,2*(crown-1.721),.465,hair)
		for side in [-1,1]:
			dot(p,.264*side,1.601,-.02,.052,.2,.189,hair)
		for i in 11:
			var x=(i-5)*.046
			var tip=crown-x*x*1.33+(.065+.022*sin(i*4.) if index==21 else .034-.09*x if index==22 else .009)
			shape(p,[[1.667,.041,.036,x,-.166+x*x],[tip-.075,.055,.065,x,-.118],[tip,.003,.004,x*1.09+.016*sin(i),-.071]],glint if i%3==0 else hair,0,12)
		return
	var height=1.877 if index==20 else 1.841 if index==17 else [1.89,0,1.845,1.88,1.88,1.86,1.848,1.895][index-7]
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


func winter_and_sports_outfit():
	var p=torso
	var white="f6f4ea"
	if index==23:
		# Continuous lining keeps the coat closed between the padded sections.
		shape(p,[[.419,.265,.196],[.84,.253,.184],[1.217,.261,.183],[1.299,.112,.12]],"434850")
		for j in 7:
			var y=.418+j*.118
			var w=.28+.014*cos(j*1.03)
			shape(p,[[y,w-.021,.184],[y+.022,w,.208],[y+.061,w+.005,.216],[y+.104,w,.208],[y+.12,w-.021,.184]],jacket)
		dot(p,0,1.235,.083,.566,.263,.434,"525762")
		dot(p,0,1.262,-.018,.462,.171,.401,"646a74")
		slab(p,0,.85,-.216,.019,.86,.013,"383b43")
		slab(p,0,1.195,-.231,.022,.069,.012,SILVER)
		for side in [-1,1]:
			slab(p,side*.166,.79,-.179,.03,.158,.023,"393e47",side*.36)
		return
	shape(p,[[.709,.205,.143],[.753,.232,.169],[.861,.235,.174],[1.041,.218,.157],[1.201,.242,.162],[1.253,.195,.133],[1.301,.09,.092]],jacket)
	if index==19:
		slab(p,0,.992,-.17,.013,.56,.013,white)
		for side in [-1,1]:
			slab(p,side*.075,1.225,-.144,.087,.144,.031,jacket,-side*.64)
			stroke(p,Vector3(side*.119,1.269,-.163),Vector3(0,1.139,-.18),.016,white)
			for j in 2:slab(p,side*.181,1.244+j*.024,-.079,.152,.013,.065,white,-side*.35)
		dot(p,.115,1.072,-.141,.057,.057,.016,white)
		dot(p,.115,1.072,-.151,.034,.034,.01,"689acc")
	elif index==20:
		dot(p,0,1.235,.105,.537,.259,.382,"b48388")
		slab(p,0,.853,-.173,.287,.131,.014,"bf9094")
		for side in [-1,1]:
			dot(p,side*.103,1.238,-.101,.298,.109,.165,jacket,side*.44)
			stroke(p,Vector3(.051*side,1.197,-.19),Vector3(side*.068,1.001+side*.018,-.181),.012,white)
			slab(p,side*.124,.862,-.187,.013,.115,.01,"a4777c",side*.49)
	elif index==21:
		backpack(p)
		dot(p,0,1.073,-.161,.211,.075,.013,"157162")
		dot(p,.015,.973,-.17,.121,.078,.015,"ff6740")
		for side in [-1,1]:dot(p,.015+side*.03,1.026,-.172,.026,.068,.016,white,-side*.28)
	else:
		for side in [-1,1]:slab(p,side*.069,1.231,-.147,.091,.131,.025,"243c5d",-side*.56)
		slab(p,0,.995,-.168,.017,.523,.012,"122139")
		for j in 6:dot(p,0,1.175-j*.081,-.179,.016,.016,.009,"738498")
		slab(p,.122,1.081,-.14,.106,.013,.019,"314464")
