extends Control

# 《放学以后 · 新郑实验高中》真 3D 自由移动情境模式：厕所风云（节奏天国 × 3D 沉浸整活）
# 核心体验升级：
#   - 全程支持 WASD 自由移动 + 鼠标 360° 自由转视角 + Ctrl 蹲下低头偷看门底鞋子 + V 切换第一/第三人称！
#   - 1:1 手绘教学楼厕所 3D 场景：南门、左右各 4 小便池、北窗、右上角涮拖把池、中央背靠背 8 个带上下空隙蹲坑隔间
#   - 进攻方：自己走到右排中间两隔间门前，按 Ctrl 蹲下偷看门底（白球鞋=同学 / 黑皮鞋+灰羽绒服=石主任），
#             直接对着你面前的门踩拍猛拉(Space/左键)、俯身捅拖把(S/右键)、门顶扔纸团(W)！捣错石主任门立刻踹门追击飞踹回家反省！
#   - 防守方：真 3D 第一人称蹲在蹲坑上，鼠标自由环顾（低头看自己双腿与蹲坑、看门底外走动的同学与拖把、抬头看门顶纸团），
#             踩拍双手扑上前顶门(Space/左键)、抬右脚踢开拖把(S/右键)、挥书拍飞纸团(W)！
#   - 围观方：在厕所走廊自由走位近距离围观损友疯狂捅门，按 V 切第三人称看自己 3D 双手捂肚子发抖憋笑，
#             踩拍按 Space/左键死死憋住；没憋住 0 延迟炸出真实奶龙魔性爆笑，破功 3 次全寝室通报！

const Player := preload("res://player.gd")

const INK := Color("102c3e")
const DARK := Color("112d41d8")
const PAPER := Color("fff9e8")
const GOLD := Color("ffd164")
const SOFT := Color("cae0e4")
const GREEN := Color("81e5c2")
const CORAL := Color("ff6b6b")
const PINK := Color("ff8cd3")

const BPM := 116.0
const BEAT_SEC := 60.0 / BPM
const TOTAL_BEATS := 88.0
const PERFECT_WIN := 0.125
const GOOD_WIN := 0.220

const ROLE_CARDS := [
	Rect2(100, 206, 336, 354),
	Rect2(472, 206, 336, 354),
	Rect2(844, 206, 336, 354),
]
const BTN_BACK_HOME := Rect2(28, 22, 146, 42)
const BTN_START_PLAY := Rect2(470, 526, 340, 62)
const BTN_RETRY := Rect2(390, 560, 220, 54)
const BTN_CHANGE_ROLE := Rect2(650, 560, 240, 54)

# 右排中间两个主战场隔间（0=屏幕左坑/3号 Z=-0.65，1=屏幕右坑/2号 Z=-2.15）
const TARGET_ZS := [-0.65, -2.15]

var game
var state := "select" # select / intro / play / bust / result
var role := 0         # 0=防守方, 1=进攻方, 2=围观方
var hover_role := 0

# 真 3D 舞台与自由移动玩家
var stage_vp: SubViewport = null
var stage_root: Node3D = null
var stage_cam: Camera3D = null
var door_pivots: Array = []          # [south_door(Z=-0.65), north_door(Z=-2.15)]
var stall_occupants: Array = []      # [student_actor, shi_actor]
var stall_select_ring: MeshInstance3D = null
var crowd_actors: Array = []         # 走廊 5 位真实 3D 同学（会走位/转身/起哄/拉门/扔纸团）
var player_actor: Node3D = null      # 玩家 3D 角色本体（第三人称可见 + 憋笑捂肚/拉门/捅拖把动作！）
var fp_rig: Node3D = null            # 第一人称专属手脚与手持道具（绑定在玩家身体上，随移动/视角自然摆动！）
var fp_left_arm: Node3D = null
var fp_right_arm: Node3D = null
var fp_left_leg: Node3D = null
var fp_right_leg: Node3D = null
var fp_book: MeshInstance3D = null
var fp_mop: Node3D = null            # 进攻方第一人称手持 3D 拖把
var prop_mop: Node3D = null          # 场景 3D 拖把（防守方门底捅入 / 围观方损友捅门）
var prop_paper: MeshInstance3D = null
var stage_built := false

# 自由移动与视角状态（WASD + 鼠标 360° + Ctrl 蹲下偷看 + V 切人称）
var pl_pos := Vector3(2.85, 0.0, 2.2)
var pl_yaw := 0.0
var pl_pitch := -0.10
var pl_crouch := false
var pl_crouch_blend := 0.0
var pl_first_person := true
var pl_speed := 0.0
var pl_walk_phase := 0.0

# 节拍与判定
var song_time := 0.0
var prev_beat_idx := -1
var beat_pulse := 0.0
var bgm_loops := 0
var last_bgm_pos := 0.0
var shake_t := 0.0
var shake_mag := 0.0
var flash_t := 0.0
var flash_col := Color.WHITE

var events: Array = []
var score := 0
var combo := 0
var max_combo := 0
var perfect_cnt := 0
var good_cnt := 0
var miss_cnt := 0
var max_misses := 4
var judge_text := ""
var judge_col := GOLD
var judge_t := 0.0
var cue_banner := ""
var cue_banner_col := GOLD
var cue_banner_t := 0.0

# 进攻方二选一：自动根据玩家当前站位/朝向锁定最近的隔间门！
var aimed_slot := 0
var teacher_slot := 1
var next_shuffle_beat := 32.0
var shuffle_notice_t := 0.0

# 动作演出状态
var action_kind := ""
var action_t := 0.0
var action_success := true
var hold_breath_t := 0.0
var laugh_burst_t := 0.0
var paper_particles: Array = []
var bust_reason := ""
var bust_t := 0.0
var rng := RandomNumberGenerator.new()

# 音频
var bgm_player: AudioStreamPlayer
var sfx_players: Dictionary = {}
var audio_ready := false

func _ready():
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	rng.randomize()

# ==============================================================================
# 1. 建造 1:1 手绘教学楼厕所真 3D 舞台 + 第一/第三人称手持动作骨骼
# ==============================================================================
func _mat(hex: String, rough: float = 0.78, metal: float = 0.0, emit_hex: String = "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = metal
	if emit_hex != "":
		m.emission_enabled = true
		m.emission = Color(emit_hex)
		m.emission_energy_multiplier = 1.2
	return m

func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _add_cyl(parent: Node3D, pos: Vector3, r: float, h: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _add_sphere(parent: Node3D, pos: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

var stage_contacts

func set_visual_quality(ultra: bool):
	if not stage_vp or game.handheld:return
	stage_vp.msaa_3d=Viewport.MSAA_8X if ultra else Viewport.MSAA_2X
	stage_vp.size=Vector2i(1920,1080) if ultra else Vector2i(1280,720)
	if stage_contacts:stage_contacts.visible=ultra

func _build_3d_stage():
	if stage_built:
		return
	stage_built = true

	stage_vp = SubViewport.new()
	stage_vp.size = Vector2i(1280, 720)
	stage_vp.own_world_3d = true
	stage_vp.transparent_bg = false
	stage_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if not (game and game.handheld):
		stage_vp.msaa_3d = Viewport.MSAA_8X if game.enhanced_visuals else Viewport.MSAA_2X
	add_child(stage_vp)

	stage_root = Node3D.new()
	stage_vp.add_child(stage_root)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("cfe5f5")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("edf4f8")
	env.ambient_light_energy = 0.54
	we.environment = env
	stage_root.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 34, 0)
	sun.light_color = Color("fff6e8")
	sun.light_energy = 0.72
	sun.shadow_enabled = not (game and game.handheld)
	stage_root.add_child(sun)

	for lp in [Vector3(2.6, 2.85, -1.4), Vector3(-2.6, 2.85, -1.4), Vector3(0.0, 2.85, 2.6)]:
		var ol := OmniLight3D.new()
		ol.position = lp
		ol.omni_range = 7.8
		ol.light_color = Color("fffdf6")
		ol.light_energy = 0.9
		stage_root.add_child(ol)

	stage_cam = Camera3D.new()
	stage_cam.fov = 66.0
	stage_cam.near = 0.06
	stage_cam.far = 40.0
	stage_root.add_child(stage_cam)
	if not game.handheld:
		stage_contacts=preload("res://contact.gd").new()
		stage_cam.add_child(stage_contacts)
		set_visual_quality(game.enhanced_visuals)

	# 材质
	var m_floor := _mat("b8c4c9", 0.60)
	var m_floor_grid := _mat("93a2a9", 0.70)
	var m_wall := _mat("e8eff0", 0.72)
	var m_dado := _mat("a8c6cf", 0.55)
	var m_ceil := _mat("f3f5f6", 0.90)
	var m_part := _mat("4d7b92", 0.52)
	var m_door := _mat("5c8da6", 0.48)
	var m_frame := _mat("2c4554", 0.45, 0.25)
	var m_ceramic := _mat("f8fbff", 0.20)
	var m_pit_dark := _mat("34444e", 0.50)
	var m_chrome := _mat("cfd8de", 0.25, 0.75)
	var m_gold := _mat("ffd164", 0.35, 0.50)
	var m_window := _mat("b9e4ff", 0.15, 0.0, "9bd6ff")
	var m_water := _mat("5fb8d4", 0.12)
	var m_wood := _mat("c48a4c", 0.68)

	# 地面、瓷砖线、天花板与灯管
	_add_box(stage_root, Vector3(0, -0.05, -0.3), Vector3(8.6, 0.1, 9.2), m_floor, false)
	for gx in range(-4, 5):
		_add_box(stage_root, Vector3(float(gx), 0.002, -0.3), Vector3(0.025, 0.004, 9.0), m_floor_grid, false)
	for gz in range(-4, 5):
		_add_box(stage_root, Vector3(0, 0.002, float(gz)), Vector3(8.4, 0.004, 0.025), m_floor_grid, false)
	_add_box(stage_root, Vector3(0, 3.25, -0.3), Vector3(8.6, 0.1, 9.2), m_ceil, false)
	for lx in [-2.5, 2.5]:
		_add_box(stage_root, Vector3(lx, 3.16, -1.4), Vector3(0.14, 0.06, 3.4), _mat("ffffff", 0.2, 0.0, "ffffff"), false)

	# 北墙（Z=-4.8）+ 左右两扇明窗 + 右上角涮拖把池
	_add_box(stage_root, Vector3(0, 1.6, -4.85), Vector3(8.6, 3.2, 0.16), m_wall, false)
	_add_box(stage_root, Vector3(0, 0.65, -4.76), Vector3(8.4, 1.3, 0.02), m_dado, false)
	for wx in [-2.4, 1.6]:
		_add_box(stage_root, Vector3(wx, 2.15, -4.74), Vector3(1.55, 1.05, 0.05), m_window, false)
		_add_box(stage_root, Vector3(wx, 2.15, -4.71), Vector3(0.05, 1.05, 0.05), m_frame, false)
		_add_box(stage_root, Vector3(wx, 2.15, -4.71), Vector3(1.55, 0.05, 0.05), m_frame, false)

	_add_box(stage_root, Vector3(3.45, 0.34, -4.28), Vector3(1.25, 0.68, 0.92), m_ceramic)
	_add_box(stage_root, Vector3(3.45, 0.62, -4.28), Vector3(1.02, 0.14, 0.72), m_water, false)
	_add_cyl(stage_root, Vector3(3.45, 0.92, -4.62), 0.03, 0.26, m_chrome)
	var spare_mop := _build_mop_node(m_wood, m_ceramic)
	spare_mop.position = Vector3(2.68, 0.02, -4.48)
	spare_mop.rotation = Vector3(0.16, 0.3, -0.14)
	stage_root.add_child(spare_mop)

	# 南墙（Z=+4.2）+ 正中厕所大门
	_add_box(stage_root, Vector3(-2.55, 1.6, 4.25), Vector3(3.3, 3.2, 0.16), m_wall, false)
	_add_box(stage_root, Vector3(2.55, 1.6, 4.25), Vector3(3.3, 3.2, 0.16), m_wall, false)
	_add_box(stage_root, Vector3(0, 2.75, 4.25), Vector3(1.8, 0.9, 0.16), m_wall, false)
	_add_box(stage_root, Vector3(-0.9, 1.15, 4.2), Vector3(0.09, 2.3, 0.18), m_frame)
	_add_box(stage_root, Vector3(0.9, 1.15, 4.2), Vector3(0.09, 2.3, 0.18), m_frame)

	# 左右两侧墙各 4 个小便池
	for sx in [-1.0, 1.0]:
		_add_box(stage_root, Vector3(sx * 4.25, 1.6, -0.3), Vector3(0.16, 3.2, 9.2), m_wall, false)
		_add_box(stage_root, Vector3(sx * 4.16, 0.65, -0.3), Vector3(0.02, 1.3, 9.0), m_dado, false)
		for uz in [-3.4, -2.0, -0.6, 0.8]:
			_add_box(stage_root, Vector3(sx * 3.96, 0.86, uz), Vector3(0.32, 0.62, 0.38), m_ceramic)
			_add_box(stage_root, Vector3(sx * 3.86, 0.62, uz), Vector3(0.24, 0.18, 0.34), m_ceramic)
			_add_cyl(stage_root, Vector3(sx * 4.02, 1.28, uz), 0.02, 0.26, m_chrome)
			_add_box(stage_root, Vector3(sx * 3.92, 0.96, uz - 0.68), Vector3(0.42, 0.86, 0.05), m_part)

	# 中央两排背靠背各 4 个蹲坑隔间
	_add_box(stage_root, Vector3(0.0, 1.22, -1.4), Vector3(0.12, 2.18, 6.08), m_part)
	for pz in [-4.4, -2.9, -1.4, 0.1, 1.6]:
		_add_box(stage_root, Vector3(0.0, 1.22, pz), Vector3(2.96, 1.92, 0.08), m_part)
		for sx in [-1.45, 1.45]:
			_add_cyl(stage_root, Vector3(sx, 0.14, pz), 0.035, 0.28, m_chrome)
	for sx in [-1.45, 1.45]:
		_add_box(stage_root, Vector3(sx, 2.22, -1.4), Vector3(0.08, 0.08, 6.08), m_frame)

	door_pivots.clear()
	var stall_zs := [-3.65, -2.15, -0.65, 0.85]
	for side_i in range(2):
		var sx: float = -1.0 if side_i == 0 else 1.0
		for si in range(4):
			var sz: float = stall_zs[si]
			var pit_x := sx * 0.68
			_add_box(stage_root, Vector3(pit_x, 0.03, sz), Vector3(0.68, 0.06, 0.56), m_ceramic, false)
			_add_box(stage_root, Vector3(pit_x, 0.055, sz), Vector3(0.46, 0.03, 0.22), m_pit_dark, false)
			_add_cyl(stage_root, Vector3(sx * 0.18, 0.52, sz), 0.025, 0.96, m_chrome)

			var pivot := Node3D.new()
			pivot.position = Vector3(sx * 1.45, 0.0, sz - 0.68)
			stage_root.add_child(pivot)
			_add_box(pivot, Vector3(0.0, 1.23, 0.68), Vector3(0.06, 1.90, 1.32), m_door)
			_add_box(pivot, Vector3(sx * 0.05, 1.15, 1.18), Vector3(0.05, 0.08, 0.16), m_gold)
			_add_box(pivot, Vector3(-sx * 0.05, 1.15, 1.18), Vector3(0.05, 0.08, 0.16), m_gold)
			var lbl := Label3D.new()
			lbl.text = "%d" % (si + 1)
			lbl.font = game.font if game else null
			lbl.font_size = 64
			lbl.pixel_size = 0.0032
			lbl.modulate = PAPER
			lbl.position = Vector3(sx * 0.045, 1.88, 0.68)
			lbl.rotation_degrees.y = 90.0 if sx > 0 else -90.0
			pivot.add_child(lbl)
			if side_i == 1 and (si == 1 or si == 2):
				door_pivots.append(pivot)
	if door_pivots.size() == 2:
		door_pivots.reverse() # [0]=Z=-0.65(3号/左坑), [1]=Z=-2.15(2号/右坑)

	# 地面 3D 金色高亮目标框
	stall_select_ring = MeshInstance3D.new()
	var ring_m := BoxMesh.new()
	ring_m.size = Vector3(0.88, 0.02, 1.42)
	stall_select_ring.mesh = ring_m
	stall_select_ring.material_override = _mat("ffd164", 0.3, 0.2, "ffbe3b")
	stall_select_ring.position = Vector3(1.92, 0.012, TARGET_ZS[0])
	stage_root.add_child(stall_select_ring)

	# 隔间内真实 3D 人物：[0]=吴文洵(5号/白球鞋), [1]=石主任(23号黑皮鞋+灰羽绒服)
	stall_occupants.clear()
	for occ_id in [5, 23]:
		var occ := _spawn_actor(occ_id)
		stage_root.add_child(occ)
		stall_occupants.append(occ)

	# 走廊 5 位真实 3D 损友：牛牛(7)、猴子(4)、小黄(12)、胖东(21)、杰文(6)
	crowd_actors.clear()
	for cid in [7, 4, 12, 21, 6]:
		var a := _spawn_actor(cid)
		stage_root.add_child(a)
		crowd_actors.append(a)

	# 玩家自己的真实 3D 角色本体（第三人称可见，憋笑时捂肚子、进攻时拉门捅拖把！）
	var my_id: int = game.avatar.index if (game and game.avatar) else 7
	if my_id == 23:
		my_id = 7
	player_actor = _spawn_actor(my_id)
	stage_root.add_child(player_actor)

	# 场景 3D 道具
	prop_mop = _build_mop_node(m_wood, m_ceramic)
	prop_mop.visible = false
	stage_root.add_child(prop_mop)

	prop_paper = _add_sphere(stage_root, Vector3.ZERO, 0.09, _mat("fffaf0", 0.85))
	prop_paper.visible = false

	# 第一人称真实 3D 手脚骨架（挂在 stage_root，实时跟随 pl_pos 与 pl_yaw！）
	fp_rig = Node3D.new()
	stage_root.add_child(fp_rig)
	var m_pants := _mat("2c394f", 0.85)
	var m_shoe := _mat("fff6e7", 0.72)
	var m_sleeve := _mat("767f62", 0.85)
	var m_skin := _mat("f6bd99", 0.78)

	# 第一人称双腿（低头可见！防守方蹲在坑上，抬右脚踢拖把）
	fp_left_leg = Node3D.new()
	fp_left_leg.position = Vector3(-0.18, 0.44, -0.05)
	fp_rig.add_child(fp_left_leg)
	_add_cyl(fp_left_leg, Vector3(0.0, 0.0, -0.16), 0.085, 0.34, m_pants).rotation.x = PI * 0.5
	_add_cyl(fp_left_leg, Vector3(0.0, -0.20, -0.30), 0.075, 0.34, m_pants)
	_add_box(fp_left_leg, Vector3(0.0, -0.37, -0.36), Vector3(0.14, 0.11, 0.27), m_shoe)

	fp_right_leg = Node3D.new()
	fp_right_leg.position = Vector3(0.18, 0.44, -0.05)
	fp_rig.add_child(fp_right_leg)
	_add_cyl(fp_right_leg, Vector3(0.0, 0.0, -0.16), 0.085, 0.34, m_pants).rotation.x = PI * 0.5
	_add_cyl(fp_right_leg, Vector3(0.0, -0.20, -0.30), 0.075, 0.34, m_pants)
	_add_box(fp_right_leg, Vector3(0.0, -0.37, -0.36), Vector3(0.14, 0.11, 0.27), m_shoe)

	# 第一人称圆润双手（带袖口、圆手掌 + 右手习题册 + 右手长木杆拖把）
	fp_left_arm = Node3D.new()
	fp_left_arm.position = Vector3(-0.27, 0.96, -0.12)
	fp_rig.add_child(fp_left_arm)
	_add_cyl(fp_left_arm, Vector3(0.0, 0.0, -0.20), 0.068, 0.40, m_sleeve).rotation.x = PI * 0.5
	_add_sphere(fp_left_arm, Vector3(0.0, 0.0, -0.43), 0.068, m_skin)

	fp_right_arm = Node3D.new()
	fp_right_arm.position = Vector3(0.27, 0.96, -0.12)
	fp_rig.add_child(fp_right_arm)
	_add_cyl(fp_right_arm, Vector3(0.0, 0.0, -0.20), 0.068, 0.40, m_sleeve).rotation.x = PI * 0.5
	_add_sphere(fp_right_arm, Vector3(0.0, 0.0, -0.43), 0.068, m_skin)

	fp_book = _add_box(fp_right_arm, Vector3(0.0, 0.05, -0.54), Vector3(0.22, 0.28, 0.04), _mat("2a6d82", 0.55))
	fp_book.visible = false

	fp_mop = _build_mop_node(m_wood, m_ceramic)
	fp_mop.position = Vector3(0.06, -0.18, -0.45)
	fp_mop.rotation = Vector3(-1.32, 0.0, 0.0) # 拖把头朝前 -Z 方便直接捅进门底！
	fp_mop.visible = false
	fp_right_arm.add_child(fp_mop)

func _spawn_actor(id: int) -> Node3D:
	var a := Player.new()
	if game and not game.char_cache.is_empty():
		a.shared_cache = game.char_cache
	a.index = id
	return a

func _build_mop_node(m_wood: Material, m_head: Material) -> Node3D:
	var root := Node3D.new()
	_add_cyl(root, Vector3(0, 0.82, 0), 0.024, 1.62, m_wood)
	_add_box(root, Vector3(0, 0.06, 0), Vector3(0.32, 0.12, 0.16), m_head)
	for i in range(-2, 3):
		_add_cyl(root, Vector3(float(i) * 0.06, 0.02, 0.04), 0.032, 0.12, m_head)
	return root

# ==============================================================================
# 2. 音频系统（116 BPM 节奏天国风 BGM + 真实奶龙魔性爆笑 WAV）
# ==============================================================================
func _ensure_audio():
	if audio_ready:
		return
	audio_ready = true
	bgm_player = AudioStreamPlayer.new()
	bgm_player.stream = _build_bgm_wav()
	bgm_player.volume_db = -8.0
	add_child(bgm_player)

	var specs := {
		"cue": _build_tone_wav(0.08, 760.0, 920.0, 0.34, "sine", 34.0),
		"cue_high": _build_tone_wav(0.09, 1020.0, 1240.0, 0.36, "sine", 30.0),
		"pull": _build_tone_wav(0.14, 240.0, 110.0, 0.45, "tri", 18.0),
		"mop": _build_tone_wav(0.16, 320.0, 620.0, 0.40, "sine", 16.0),
		"paper": _build_tone_wav(0.13, 880.0, 420.0, 0.32, "tri", 22.0),
		"perfect": _build_chord_wav([523.25, 659.25, 783.99], 0.16, 0.36),
		"good": _build_chord_wav([440.0, 554.37], 0.14, 0.30),
		"miss": _build_tone_wav(0.24, 210.0, 95.0, 0.48, "square", 10.0),
		"alarm": _build_alarm_wav(),
		"shuffle": _build_tone_wav(0.18, 420.0, 840.0, 0.32, "tri", 14.0),
	}
	for k in specs:
		var p := AudioStreamPlayer.new()
		p.stream = specs[k]
		p.volume_db = -6.0
		add_child(p)
		sfx_players[k] = p

	var laugh_p := AudioStreamPlayer.new()
	if ResourceLoader.exists("res://assets/sfx/nailong_laugh.wav"):
		laugh_p.stream = load("res://assets/sfx/nailong_laugh.wav")
	else:
		laugh_p.stream = _build_tone_wav(0.4, 520.0, 680.0, 0.4, "sine", 6.0)
	laugh_p.volume_db = -2.0
	add_child(laugh_p)
	sfx_players["laugh"] = laugh_p

func _play_sfx(name_key: String, pitch: float = 1.0):
	if game and game.muted:
		return
	if not sfx_players.has(name_key):
		return
	var p: AudioStreamPlayer = sfx_players[name_key]
	p.pitch_scale = pitch
	p.play()

func _make_wav(samples: PackedFloat32Array, rate: int = 22050, loop: bool = false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := clampi(int(samples[i] * 32767.0), -32768, 32767)
		data[i * 2] = v & 255
		data[i * 2 + 1] = (v >> 8) & 255
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w

func _build_tone_wav(dur: float, f0: float, f1: float, amp: float, kind: String, decay: float) -> AudioStreamWAV:
	var rate := 22050
	var total := int(rate * dur)
	var buf := PackedFloat32Array()
	buf.resize(total)
	var ph := 0.0
	for i in range(total):
		var t := float(i) / float(rate)
		var f := lerpf(f0, f1, t / maxf(dur, 0.001))
		ph += TAU * f / float(rate)
		var s := sin(ph) if kind == "sine" else ((2.0 * absf(2.0 * fposmod(ph / TAU, 1.0) - 1.0) - 1.0) if kind == "tri" else (0.7 if sin(ph) >= 0.0 else -0.7))
		var env := minf(1.0, t / 0.005) * exp(-decay * t)
		buf[i] = clampf(s * env * amp, -0.95, 0.95)
	return _make_wav(buf, rate, false)

func _build_chord_wav(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var total := int(rate * dur)
	var buf := PackedFloat32Array()
	buf.resize(total)
	for i in range(total):
		var t := float(i) / float(rate)
		var s := 0.0
		for f in freqs:
			s += sin(TAU * float(f) * t)
		s /= float(max(1, freqs.size()))
		var env := minf(1.0, t / 0.005) * exp(-14.0 * t)
		buf[i] = clampf(s * env * amp, -0.95, 0.95)
	return _make_wav(buf, rate, false)

func _build_alarm_wav() -> AudioStreamWAV:
	var rate := 22050
	var dur := 0.78
	var total := int(rate * dur)
	var buf := PackedFloat32Array()
	buf.resize(total)
	var ph := 0.0
	for i in range(total):
		var t := float(i) / float(rate)
		var slam := sin(TAU * lerpf(160.0, 42.0, minf(1.0, t / 0.16)) * t) * exp(-12.0 * t) * 0.65
		var freq := 740.0 if int(t * 9.0) % 2 == 0 else 520.0
		ph += TAU * freq / float(rate)
		var siren := (0.6 if sin(ph) >= 0.0 else -0.6) * 0.32 * maxf(0.0, 1.0 - t / dur)
		buf[i] = clampf(slam + siren, -0.95, 0.95)
	return _make_wav(buf, rate, false)

func _build_bgm_wav() -> AudioStreamWAV:
	var rate := 22050
	var dur := 16.0 * BEAT_SEC
	var total := int(round(rate * dur))
	var buf := PackedFloat32Array()
	buf.resize(total)
	var bass_seq := [130.81, 130.81, 164.81, 196.00, 146.83, 146.83, 174.61, 196.00,
		130.81, 164.81, 196.00, 220.00, 196.00, 174.61, 164.81, 146.83]
	var mel_seq := [523.25, 0.0, 659.25, 587.33, 659.25, 783.99, 659.25, 0.0,
		587.33, 659.25, 698.46, 659.25, 587.33, 523.25, 587.33, 392.00]
	var seed_n := 1234567
	for i in range(total):
		var t := float(i) / float(rate)
		var beat_f := t / BEAT_SEC
		var b_idx := int(floor(beat_f)) % 16
		var b_loc := fposmod(beat_f, 1.0) * BEAT_SEC
		var s := 0.0
		if b_idx % 2 == 0 and b_loc < 0.14:
			var kf := lerpf(138.0, 44.0, b_loc / 0.14)
			s += sin(TAU * kf * b_loc) * exp(-22.0 * b_loc) * 0.36
		if b_idx % 2 == 1 and b_loc < 0.09:
			seed_n = (seed_n * 1103515245 + 12345) & 0x7fffffff
			var n_val := (float(seed_n) / 1073741824.0) - 1.0
			s += n_val * exp(-34.0 * b_loc) * 0.18
			s += sin(TAU * 220.0 * b_loc) * exp(-28.0 * b_loc) * 0.12
		var bf: float = bass_seq[b_idx]
		s += (sin(TAU * bf * t) + 0.35 * sin(TAU * bf * 2.0 * t)) * exp(-7.5 * b_loc) * 0.18
		var mf: float = mel_seq[b_idx]
		if mf > 0.0 and b_loc < 0.28:
			s += (sin(TAU * mf * b_loc) + 0.22 * sin(TAU * mf * 2.0 * b_loc)) * exp(-11.0 * b_loc) * 0.15
		buf[i] = clampf(s, -0.92, 0.92)
	return _make_wav(buf, rate, true)

# ==============================================================================
# 3. 流程控制与自由移动初始化
# ==============================================================================
func _set_mouse_locked(lock: bool):
	if game and (game.testing or game.handheld):
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if lock else Input.MOUSE_MODE_VISIBLE

func open():
	_ensure_audio()
	_build_3d_stage()
	state = "select"
	hover_role = role
	_stop_bgm()
	_set_mouse_locked(false)
	if stage_vp:
		stage_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_setup_stage_for_role(role)
	show()
	queue_redraw()

func close():
	_stop_bgm()
	_set_mouse_locked(false)
	if stage_vp:
		stage_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	hide()
	if game:
		game.on_rhythm_closed()

func _stop_bgm():
	if bgm_player and bgm_player.playing:
		bgm_player.stop()

func choose_role(chosen_role: int):
	_ensure_audio()
	_build_3d_stage()
	role = clampi(chosen_role, 0, 2)
	_setup_stage_for_role(role)
	state = "intro"
	_set_mouse_locked(false)
	queue_redraw()

func start_game(chosen_role: int):
	_ensure_audio()
	_build_3d_stage()
	role = clampi(chosen_role, 0, 2)
	state = "play"
	song_time = 0.0
	prev_beat_idx = -1
	beat_pulse = 0.0
	bgm_loops = 0
	last_bgm_pos = 0.0
	shake_t = 0.0
	flash_t = 0.0
	score = 0
	combo = 0
	max_combo = 0
	perfect_cnt = 0
	good_cnt = 0
	miss_cnt = 0
	max_misses = 3 if role == 2 else 4
	judge_text = ""
	judge_t = 0.0
	cue_banner = "WASD 自由走动 · 鼠标转头 · 盯紧收缩圆环！"
	cue_banner_col = GOLD
	cue_banner_t = 2.4
	action_kind = ""
	action_t = 0.0
	hold_breath_t = 0.0
	laugh_burst_t = 0.0
	bust_reason = ""
	bust_t = 0.0
	paper_particles.clear()
	_shuffle_slots(false)
	next_shuffle_beat = 32.0
	shuffle_notice_t = 0.0
	_build_chart(role)
	_setup_stage_for_role(role)
	_set_mouse_locked(true)
	if bgm_player and (not game or not game.muted):
		bgm_player.play()
	queue_redraw()

func _shuffle_slots(announce: bool = true):
	teacher_slot = 1 - teacher_slot if announce else rng.randi_range(0, 1)
	_place_stall_occupants()
	if announce:
		shuffle_notice_t = 2.8
		cue_banner = "换坑了！快按 Ctrl 蹲下看门底鞋子！"
		cue_banner_col = PINK
		cue_banner_t = 2.4
		_play_sfx("shuffle")

func _place_stall_occupants():
	if stall_occupants.size() < 2:
		return
	var stu: Node3D = stall_occupants[0]
	var shi: Node3D = stall_occupants[1]
	var stu_slot := 1 - teacher_slot
	stu.visible = (role != 0)
	stu.position = Vector3(0.95, -0.02, TARGET_ZS[stu_slot])
	stu.rotation = Vector3(0.0, -PI * 0.5, 0.0)
	shi.visible = (role != 0)
	shi.position = Vector3(0.95, -0.02, TARGET_ZS[teacher_slot])
	shi.rotation = Vector3(0.0, -PI * 0.5, 0.0)

func _setup_stage_for_role(r: int):
	if not stage_built:
		return
	for d in door_pivots:
		d.rotation = Vector3.ZERO
	_place_stall_occupants()
	prop_mop.visible = false
	prop_paper.visible = false
	pl_crouch = (r == 0)
	pl_crouch_blend = 1.0 if r == 0 else 0.0
	pl_speed = 0.0
	pl_first_person = (r != 2) # 防守方与进攻方默认第一人称强代入感；围观方默认第三人称看自己捂肚子憋笑（按 V 随时切换！）

	if r == 0:
		# 防守方：真 3D 第一人称蹲在右排 3 号隔间（Z=-0.65）蹲坑上，面朝隔间门（+X -> yaw = -PI/2）
		pl_pos = Vector3(0.42, 0.0, TARGET_ZS[0])
		pl_yaw = -PI * 0.5
		pl_pitch = -0.22
		stage_cam.fov = 74.0
	elif r == 1:
		# 进攻方：站在右侧走廊，正对右排中间两隔间（面朝 -X -> yaw = +PI/2），可自由 WASD 走动和 Ctrl 蹲下看鞋！
		pl_pos = Vector3(2.95, 0.0, -1.40)
		pl_yaw = PI * 0.5
		pl_pitch = -0.18
		stage_cam.fov = 66.0
	else:
		# 围观方：站在右侧走廊偏南，可自由 WASD 走近看损友整活，默认第三人称清晰看自己捂肚子憋笑！
		pl_pos = Vector3(2.65, 0.0, 1.35)
		pl_yaw = 0.15
		pl_pitch = -0.10
		stage_cam.fov = 62.0

	stall_select_ring.visible = (r == 1)
	fp_mop.visible = (r == 1)

	# 布置 5 位真实 3D 同学初始站位
	var crowd_pos := [
		Vector3(2.15, 0.0, -2.55),
		Vector3(2.05, 0.0, -1.70),
		Vector3(2.05, 0.0, -0.75),
		Vector3(2.25, 0.0, 0.15),
		Vector3(3.15, 0.0, -2.85),
	]
	if r == 1:
		crowd_pos = [
			Vector3(2.35, 0.0, -3.55),
			Vector3(3.15, 0.0, -3.15),
			Vector3(2.25, 0.0, 0.65),
			Vector3(3.05, 0.0, 0.95),
			Vector3(2.75, 0.0, -3.95),
		]
	for i in range(crowd_actors.size()):
		var a: Node3D = crowd_actors[i]
		a.visible = true
		a.position = crowd_pos[i]
		a.rotation = Vector3(0.0, PI * 0.5, 0.0)
	_sync_camera_and_rig(0.016)

func _build_chart(r: int):
	events.clear()
	if r == 0:
		var pat := [
			[8.0, "pull", "门外在拉门！按 Space / 左键双手顶住！"],
			[14.0, "mop", "低头！门底拖把捅进来了！按 S / 右键踢开！"],
			[20.0, "paper", "抬头！门顶飞进纸团！按 W 拍飞！"],
			[26.0, "pull", "又在猛拉门！按 Space 顶住！"],
			[31.0, "mop", "门底拖把来袭！按 S 踢飞！"],
			[36.0, "paper", "纸团轰炸！按 W 拍飞！"],
			[41.0, "pull", "死死抵住门板！按 Space！"],
			[46.0, "mop", "抬脚踩拖把！按 S！"],
			[51.0, "pull", "顶住门！按 Space！"],
			[56.0, "paper", "拍飞纸团！按 W！"],
			[61.0, "mop", "踢开拖把！按 S！"],
			[66.0, "pull", "死死顶门！按 Space！"],
			[71.0, "paper", "拍纸团！按 W！"],
			[76.0, "mop", "踢拖把！按 S！"],
			[81.0, "pull", "守住最后一波！按 Space！"],
		]
		for item in pat:
			events.append({"beat": float(item[0]), "kind": item[1], "label": item[2], "judged": false, "res": "", "cued": false})
	elif r == 1:
		var pat := [
			[11.0, "pull", "走到白球鞋门前！按 Space / 左键猛拉门！"],
			[17.0, "mop", "俯身捅拖把！按 S / 右键往门底捣！"],
			[23.0, "paper", "抬头扔纸团！按 W 从门顶扔进去！"],
			[28.0, "pull", "继续猛拉白球鞋门！按 Space！"],
			# 第 32 拍换坑洗牌，留 8 拍走过去蹲下看鞋！
			[40.0, "mop", "蹲下确认白球鞋！按 S 捅拖把！"],
			[46.0, "pull", "猛拉门把手！按 Space！"],
			[52.0, "paper", "门顶扔纸团！按 W！"],
			[57.0, "mop", "门底捅拖把！按 S！"],
			# 第 64 拍第二次换坑！
			[71.0, "pull", "走过去确认白球鞋！按 Space 猛拉！"],
			[76.0, "mop", "拖把往里捣！按 S！"],
			[81.0, "paper", "最后扔纸团！按 W！"],
		]
		for item in pat:
			events.append({"beat": float(item[0]), "kind": item[1], "label": item[2], "judged": false, "res": "", "cued": false})
	else:
		var pat := [
			[9.0, "hold", "他们拿拖把往里捅了！按 Space 捂肚子憋住！"],
			[15.0, "hold", "纸团砸到自己人了！按 Space 憋住！"],
			[21.0, "hold", "门里喊救命了！按 Space 千万别笑！"],
			[27.0, "hold", "小黄扭屁股逗你！按 Space 憋住！"],
			[33.0, "hold", "拖把头卡门缝里了！按 Space 憋住！"],
			[39.0, "hold", "差点捣到石主任！按 Space 憋住！"],
			[45.0, "hold", "门里拿书反拍纸团！按 Space 憋住！"],
			[51.0, "hold", "猴哥笑到腿软！按 Space 憋住！"],
			[57.0, "hold", "全场捂肚子抖肩！按 Space 憋住！"],
			[63.0, "hold", "纸团天女散花！按 Space 憋住！"],
			[69.0, "hold", "二连爆笑冲击！按 Space 憋住！"],
			[75.0, "hold", "终极憋笑考验！按 Space 憋住！"],
			[81.0, "hold", "撑到下课铃响！按 Space 憋住！"],
		]
		for item in pat:
			events.append({"beat": float(item[0]), "kind": item[1], "label": item[2], "judged": false, "res": "", "cued": false})

func _advance_clock(dt: float):
	if bgm_player and bgm_player.playing and DisplayServer.get_name() != "headless":
		var pos := bgm_player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		pos = maxf(0.0, pos)
		if pos + 2.0 < last_bgm_pos:
			bgm_loops += 1
		last_bgm_pos = pos
		var audio_t := float(bgm_loops) * (16.0 * BEAT_SEC) + pos
		song_time = audio_t if audio_t > song_time else song_time + dt
	else:
		song_time += dt

func _step_free_movement(dt: float):
	# WASD 自由移动 + 方向键辅助转头 + 碰撞限制在教学楼厕所真实可行走区域内！
	var start_pos=pl_pos
	var mx := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var mz := float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	# 注意：进攻方/防守方用 W/S 触发拍点动作时，在非拍点空隙仍可流畅 WASD 走动；方向键也可自由转头
	var turn_k := float(Input.is_physical_key_pressed(KEY_LEFT)) - float(Input.is_physical_key_pressed(KEY_RIGHT))
	var look_k := float(Input.is_physical_key_pressed(KEY_UP)) - float(Input.is_physical_key_pressed(KEY_DOWN))
	pl_yaw += turn_k * dt * 2.2
	pl_pitch = clampf(pl_pitch + look_k * dt * 1.4, -1.15, 0.85)

	var move_v := Vector3(mx, 0.0, mz)
	if move_v.length_squared() > 0.01:
		move_v = move_v.normalized().rotated(Vector3.UP, pl_yaw)
		var spd := 1.4 if (role == 0 or pl_crouch) else 3.2
		pl_pos += move_v * spd * dt
		pl_speed = spd

	else:
		pl_speed = 0.0

	# 真实教学楼厕所物理边界（绝不穿墙穿小便池穿隔板！）
	if role == 0:
		# 防守方：限制在右排 3 号隔间内（可小步挪动、贴门或退后）
		pl_pos.x = clampf(pl_pos.x, 0.24, 1.05)
		pl_pos.z = clampf(pl_pos.z, TARGET_ZS[0] - 0.42, TARGET_ZS[0] + 0.42)
	else:
		# 进攻方 & 围观方：可在整个右侧走廊、南门大厅、北侧涮拖把池前自由漫步！
		if pl_pos.z < 1.85:
			pl_pos.x = clampf(pl_pos.x, 1.82, 3.55)
		else:
			pl_pos.x = clampf(pl_pos.x, -3.55, 3.55)
		pl_pos.z = clampf(pl_pos.z, -3.75, 3.65)
		# 避开右上角涮拖把池碰撞盒
		if pl_pos.x > 2.65 and pl_pos.z < -3.65:
			pl_pos.z = -3.65

	# 进攻方自动根据玩家真实站位和视线判断正对着哪个隔间门！（不用菜单选，走过去就是它！）
	if role == 1:
		var fwd := Vector3(-sin(pl_yaw), 0.0, -cos(pl_yaw))
		var focus_z := pl_pos.z + fwd.z * 0.85
		var d0 := absf(focus_z - TARGET_ZS[0])
		var d1 := absf(focus_z - TARGET_ZS[1])
		aimed_slot = 0 if d0 <= d1 else 1

	pl_speed=pl_pos.distance_to(start_pos)/maxf(.001,dt)
	pl_walk_phase=player_actor.phase
	var target_crouch := 1.0 if (role == 0 or pl_crouch) else 0.0
	pl_crouch_blend = move_toward(pl_crouch_blend, target_crouch, dt * 8.0)

func _sync_camera_and_rig(dt: float):
	if not stage_built:
		return
	var t_now := song_time if state == "play" else Time.get_ticks_msec() * 0.001
	var walk_bob := sin(pl_walk_phase * 2.0) * 0.035 if pl_speed > 0.1 else 0.0

	# 同步玩家 3D 本体
	player_actor.position = pl_pos
	player_actor.rotation = Vector3(0.0, pl_yaw, 0.0)
	player_actor.visible = not pl_first_person
	fp_rig.visible = pl_first_person

	# 第一人称镜头 vs 第三人称自由环绕镜头
	var eye_h := lerpf(1.52, 0.92, pl_crouch_blend) + walk_bob
	if (state == "bust" and bust_reason == "teacher") or state == "win_open":
		pass # 破门/开门特写由 _update_3d_animations 锁定镜头
	elif pl_first_person:
		stage_cam.position = pl_pos + Vector3(0.0, eye_h, 0.0)
		stage_cam.rotation = Vector3(pl_pitch, pl_yaw, 0.0)
	else:
		var focus := pl_pos + Vector3(0.0, 1.25 - pl_crouch_blend * 0.25, 0.0)
		var cam_back := Basis.from_euler(Vector3(pl_pitch, pl_yaw, 0.0)).z * 2.15
		var cam_p := focus + cam_back
		cam_p.x = clampf(cam_p.x, -3.95, 3.95)
		cam_p.z = clampf(cam_p.z, -4.55, 3.95)
		cam_p.y = maxf(0.45, cam_p.y)
		stage_cam.position = cam_p
		stage_cam.look_at(focus)

	# 同步第一人称手脚骨架位置与动作
	fp_rig.position = pl_pos + Vector3(0.0, -0.35 * pl_crouch_blend if role != 0 else 0.0, 0.0)
	fp_rig.rotation = Vector3(0.0, pl_yaw, 0.0)
	var arm_sw := sin(pl_walk_phase) * 0.08 if pl_speed > 0.1 else 0.0
	var push_z := 0.0
	var kick_r := 0.0
	var swat_r := 0.0
	fp_book.visible = false
	fp_mop.visible = (role == 1)

	if action_t > 0.0:
		var w := sin((action_t / 0.42) * PI)
		if action_kind == "pull":
			push_z = w * 0.46 # 第一人称双手猛推门板 / 猛拉门把手！
		elif action_kind == "mop":
			if role == 0:
				kick_r = w * 0.98 # 防守方抬起 3D 右脚狠踢拖把！
			else:
				push_z = w * 0.62 # 进攻方手持 3D 拖把猛地捅进门底！
		elif action_kind == "paper":
			swat_r = w * 1.15
			fp_book.visible = (role == 0)

	fp_left_leg.visible = (role == 0)
	fp_right_leg.visible = (role == 0)
	fp_right_leg.rotation = Vector3(kick_r, 0.0, 0.0)
	if role == 2 and (hold_breath_t > 0.0 or laugh_burst_t > 0.0):
		# 围观方第一人称憋笑：双手缩到胸腹前捂肚子发抖！
		var sh := sin(t_now * 45.0) * 0.025
		fp_left_arm.position = Vector3(-0.14 + sh, 0.92, -0.34)
		fp_left_arm.rotation = Vector3(-0.4, -0.55, 0.0)
		fp_right_arm.position = Vector3(0.14 - sh, 0.92, -0.34)
		fp_right_arm.rotation = Vector3(-0.4, 0.55, 0.0)
	else:
		fp_left_arm.position = Vector3(-0.27, 0.94 + arm_sw, -0.14 - push_z)
		fp_left_arm.rotation = Vector3(0.0, 0.0, 0.0)
		fp_right_arm.position = Vector3(0.27, 0.94 - arm_sw + swat_r * 0.25, -0.14 - push_z)
		fp_right_arm.rotation = Vector3(swat_r * 0.65, -swat_r * 0.45, 0.0)

	# 同步第三人称玩家角色动画（含捂肚子憋笑 / 奶龙仰天大笑 / 蹲下偷看！）
	player_actor.crouch_weight=pl_crouch_blend
	player_actor.animate(dt, pl_speed, false)
	if role == 2:
		if laugh_burst_t > 0.0 or (state == "bust" and bust_reason == "laugh_fail"):
			# 破功！双手捂肚子仰天狂笑剧烈摇晃（同步真实奶龙笑声！）
			player_actor.position.y = absf(sin(t_now * 14.0)) * 0.08
			player_actor.torso.rotation = Vector3(0.28 + sin(t_now * 24.0) * 0.14, sin(t_now * 12.0) * 0.22, sin(t_now * 18.0) * 0.16)
			for arm in player_actor.limbs:
				arm[2].rotation.x = 0.80
				arm[2].rotation.z = -arm[4] * 0.44
				arm[3].rotation.x = 1.50
		elif hold_breath_t > 0.0:
			# 憋笑：弯腰驼背 + 双手死死捂住肚子发抖！
			player_actor.torso.rotation = Vector3(-0.34, sin(t_now * 48.0) * 0.06, sin(t_now * 52.0) * 0.09)
			for arm in player_actor.limbs:
				arm[2].rotation.x = 0.88
				arm[2].rotation.z = -arm[4] * 0.54
				arm[3].rotation.x = 1.58

func _process(dt: float):
	if not visible:
		return
	if shake_t > 0.0: shake_t = maxf(0.0, shake_t - dt)
	if flash_t > 0.0: flash_t = maxf(0.0, flash_t - dt)
	if judge_t > 0.0: judge_t = maxf(0.0, judge_t - dt)
	if cue_banner_t > 0.0: cue_banner_t = maxf(0.0, cue_banner_t - dt)
	if shuffle_notice_t > 0.0: shuffle_notice_t = maxf(0.0, shuffle_notice_t - dt)
	if action_t > 0.0: action_t = maxf(0.0, action_t - dt)
	if hold_breath_t > 0.0: hold_breath_t = maxf(0.0, hold_breath_t - dt)
	if laugh_burst_t > 0.0: laugh_burst_t = maxf(0.0, laugh_burst_t - dt)
	_update_particles(dt)

	if state == "bust" or state == "win_open":
		bust_t += dt
		_update_3d_animations(dt)
		_sync_camera_and_rig(dt)
		if bust_t >= 2.8:
			_set_mouse_locked(false)
			state = "result"
		queue_redraw()
		return

	if state != "play":
		_update_3d_animations(dt)
		_sync_camera_and_rig(dt)
		queue_redraw()
		return

	_step_free_movement(dt)
	_advance_clock(dt)
	var cur_beat := song_time / BEAT_SEC
	var b_idx := int(floor(cur_beat))
	if b_idx != prev_beat_idx:
		prev_beat_idx = b_idx
		beat_pulse = 1.0
		if role == 1 and cur_beat >= next_shuffle_beat:
			_shuffle_slots(true)
			next_shuffle_beat += 32.0
	else:
		beat_pulse = maxf(0.0, beat_pulse - dt * 4.5)

	for ev in events:
		if ev["judged"]:
			continue
		var target_t := float(ev["beat"]) * BEAT_SEC
		var time_left := target_t - song_time
		if not ev["cued"] and time_left <= BEAT_SEC * 2.25 and time_left > 0.0:
			ev["cued"] = true
			cue_banner = str(ev["label"])
			cue_banner_col = CORAL if ev["kind"] == "pull" else (GREEN if ev["kind"] == "mop" else (GOLD if ev["kind"] == "paper" else PINK))
			cue_banner_t = BEAT_SEC * 2.3
			_play_sfx("cue_high" if ev["kind"] == "hold" else "cue")
		if song_time > target_t + GOOD_WIN:
			ev["judged"] = true
			ev["res"] = "miss"
			_register_miss(str(ev["kind"]))

	_update_3d_animations(dt)
	_sync_camera_and_rig(dt)
	if state == "play" and cur_beat >= TOTAL_BEATS:
		_stop_bgm()
		if role == 1:
			# 进攻方成功通关：直接把吴文洵所在的隔间门彻底拉开，让吴文洵慌张走出来！
			state = "win_open"
			bust_t = 0.0
			_play_sfx("pull")
			_play_sfx("perfect", 1.12)
			_spawn_paper_burst(640.0, 280.0, 18)
		else:
			_set_mouse_locked(false)
			state = "result"

	queue_redraw()

func _update_3d_animations(dt: float):
	if not stage_built:
		return
	var t_now := song_time if state == "play" else Time.get_ticks_msec() * 0.001
	var bob := beat_pulse * 0.06

	# 隔间内蹲着的两人保持蹲姿
	for i in range(stall_occupants.size()):
		var occ: Node3D = stall_occupants[i]
		if (state == "bust" and bust_reason == "teacher" and i == 1) or (state == "win_open" and i == 0):
			continue
		occ.animate(dt, 0.0, false)
		occ.position.y = -0.30
		for arm in occ.limbs:
			arm[0].rotation.x = 1.48
			arm[1].rotation.x = -1.90

	# 走廊 5 位真实 3D 同学活灵活现踩拍起哄、转头看你、配合整活！
	for i in range(crowd_actors.size()):
		var a: Node3D = crowd_actors[i]
		a.animate(dt, 0.0, false)
		a.position.y = bob * (1.0 if i % 2 == 0 else 0.65)
		a.torso.rotation.z = sin(t_now * 6.5 + float(i)) * 0.11
		var look_target := Vector3(1.45, 0.0, TARGET_ZS[0]) if role != 1 else pl_pos
		var dv := look_target - a.position
		dv.y = 0.0
		if dv.length_squared() > 0.05:
			a.rotation.y = lerp_angle(a.rotation.y, atan2(-dv.x, -dv.z), minf(1.0, dt * 6.0))
		if role == 2:
			for arm in a.limbs:
				arm[2].rotation.x = 0.90 + sin(t_now * 9.5 + float(i)) * 0.45
				arm[3].rotation.x = 0.75

	if role == 1 and stall_select_ring:
		stall_select_ring.position.z = lerpf(stall_select_ring.position.z, TARGET_ZS[aimed_slot], minf(1.0, dt * 16.0))

	var upcoming: Variant = _next_upcoming_event() if state == "play" else null
	var cue_prog := -1.0
	var cue_kind := ""
	if upcoming != null:
		var tl := float(upcoming["beat"]) * BEAT_SEC - song_time
		if tl <= BEAT_SEC * 2.25 and tl > -0.15:
			cue_prog = clampf(1.0 - tl / (BEAT_SEC * 2.1), 0.0, 1.0)
			cue_kind = str(upcoming["kind"])

	var active_door_idx := 0 if role == 0 else aimed_slot
	for di in range(door_pivots.size()):
		if (state == "bust" and bust_reason == "teacher" and di == teacher_slot) or (state == "win_open" and di == (1 - teacher_slot)):
			continue
		var dp: Node3D = door_pivots[di]
		var ang := 0.0
		if di == active_door_idx:
			if cue_kind == "pull" and cue_prog >= 0.0:
				ang = sin(t_now * 38.0) * 0.08 * cue_prog
			if action_t > 0.0 and action_kind == "pull":
				ang = (0.14 if not action_success else -0.05) * sin((action_t / 0.42) * PI)
		dp.rotation.y = ang

	# 场景 3D 拖把 & 纸团（防守方看门外伸进来的拖把，围观方看损友疯狂捅门）
	var mop_z: float = float(TARGET_ZS[active_door_idx])
	if role != 1 and cue_kind == "mop" and cue_prog >= 0.0:
		prop_mop.visible = true
		prop_mop.position = Vector3(lerpf(2.25, 1.18, cue_prog), 0.12, mop_z)
		prop_mop.rotation = Vector3(0.0, 0.0, 1.42)
	elif role == 2:
		prop_mop.visible = true
		prop_mop.position = Vector3(1.55 + sin(t_now * 10.0) * 0.35, 0.12, TARGET_ZS[0])
		prop_mop.rotation = Vector3(0.0, 0.0, 1.42)
	elif role == 0 and action_t > 0.0 and action_kind == "mop":
		prop_mop.visible = true
		var p_m := sin((action_t / 0.42) * PI)
		prop_mop.position = Vector3(1.45 + p_m * 0.65, 0.14 + p_m * 0.18, mop_z)
		prop_mop.rotation = Vector3(0.0, 0.0, 1.42 - p_m * 0.35)
	else:
		prop_mop.visible = false

	if cue_kind == "paper" and cue_prog >= 0.0:
		prop_paper.visible = true
		var px := lerpf(2.25, 1.12, cue_prog)
		var py := 2.48 + sin(cue_prog * PI) * 0.42 - cue_prog * 0.55
		prop_paper.position = Vector3(px, py, mop_z)
	elif action_t > 0.0 and action_kind == "paper":
		prop_paper.visible = true
		var p_p := 1.0 - action_t / 0.42
		prop_paper.position = Vector3(1.15 + p_p * 1.6, 1.95 + p_p * 0.65, mop_z + p_p * 0.4)
	else:
		prop_paper.visible = false

	# 石主任破门直接违纪回家反省 3D 追击飞踹演出！
	if state == "bust" and bust_reason == "teacher":
		var p_b := clampf(bust_t / 0.45, 0.0, 1.0)
		var dp: Node3D = door_pivots[teacher_slot]
		dp.rotation.y = lerpf(0.0, 1.95, p_b)
		var shi: Node3D = stall_occupants[1]
		shi.visible = true
		var start_p := Vector3(0.95, 0.0, TARGET_ZS[teacher_slot])
		var end_p := pl_pos + Vector3(0.0, 0.0, 0.0) - Vector3(sin(pl_yaw), 0.0, cos(pl_yaw)) * 0.1
		var target_p := start_p.lerp(Vector3(clampf(pl_pos.x - 0.55, 1.65, 3.3), 0.0, pl_pos.z), p_b)
		target_p.y = sin(p_b * PI) * 0.48
		shi.position = target_p
		var fv := pl_pos - shi.position
		shi.rotation = Vector3(0.0, atan2(-fv.x, -fv.z), 0.0)
		shi.torso.rotation.x = 0.28 * p_b
		shi.limbs[0][0].rotation.x = 1.55 * p_b
		shi.limbs[0][1].rotation.x = -0.35 * p_b
		shi.limbs[1][1].rotation.x = -1.25 * p_b
		for arm in shi.limbs:
			arm[2].rotation.z = arm[4] * 0.9 * p_b
		stage_cam.look_at(shi.position + Vector3(0.0, 1.05, 0.0))
		var _keep = end_p

	# 进攻方通关大胜利：直接拉开吴文洵隔间门，吴文洵慌张走出隔间！
	if state == "win_open":
		var stu_slot := 1 - teacher_slot
		var open_p := clampf(bust_t / 0.45, 0.0, 1.0)
		var walk_p := clampf((bust_t - 0.30) / 1.15, 0.0, 1.0)
		var dp: Node3D = door_pivots[stu_slot]
		dp.rotation.y = lerpf(0.0, 2.05, open_p) # 隔间门彻底拉开 118°！
		var wwx: Node3D = stall_occupants[0]
		wwx.visible = true
		wwx.position = Vector3(lerpf(0.92, 2.05, walk_p), 0.0, TARGET_ZS[stu_slot])
		wwx.rotation = Vector3(0.0, -PI * 0.5, 0.0)
		wwx.animate(dt, 1.6 if walk_p < 0.99 else 0.0, false)
		# 吴文洵捂脸/挥手崩溃摇头
		wwx.torso.rotation.y = sin(bust_t * 10.0) * 0.22
		for arm in wwx.limbs:
			arm[2].rotation.x = 1.65 + sin(bust_t * 12.0) * arm[4] * 0.25
			arm[3].rotation.x = 1.15
		stage_cam.position = Vector3(3.38, 1.38, TARGET_ZS[stu_slot] + 0.55)
		stage_cam.look_at(wwx.position + Vector3(0.0, 1.18, 0.0))

func _spawn_paper_burst(cx: float, cy: float, count: int = 12):
	var cols := [PAPER, GOLD, PINK, GREEN, Color("a9def9")]
	for i in range(count):
		var ang := rng.randf_range(0.0, TAU)
		var spd := rng.randf_range(120.0, 360.0)
		paper_particles.append({"x": cx, "y": cy, "vx": cos(ang) * spd, "vy": sin(ang) * spd - 120.0, "col": cols[i % cols.size()], "t": 0.9})

func _update_particles(dt: float):
	for i in range(paper_particles.size() - 1, -1, -1):
		var p: Dictionary = paper_particles[i]
		p["t"] = float(p["t"]) - dt
		if float(p["t"]) <= 0.0:
			paper_particles.remove_at(i)
		else:
			p["x"] = float(p["x"]) + float(p["vx"]) * dt
			p["y"] = float(p["y"]) + float(p["vy"]) * dt
			p["vy"] = float(p["vy"]) + 520.0 * dt

func _trigger_bust(reason: String):
	bust_reason = reason
	bust_t = 0.0
	state = "bust"
	_stop_bgm()
	shake_t = 0.95
	shake_mag = 18.0
	flash_t = 0.55
	flash_col = CORAL if reason == "teacher" else PINK
	if reason == "teacher":
		_play_sfx("alarm")
	elif reason == "laugh_fail":
		laugh_burst_t = 3.0
		_play_sfx("laugh")
	else:
		_play_sfx("miss")

func _register_miss(kind: String, custom_msg: String = ""):
	miss_cnt += 1
	combo = 0
	action_kind = kind
	action_t = 0.40
	action_success = false
	shake_t = 0.24
	shake_mag = 10.0
	judge_text = custom_msg if custom_msg != "" else ("破功笑出声！" if role == 2 else "漏拍翻车！")
	judge_col = CORAL
	judge_t = 0.78
	if role == 2:
		laugh_burst_t = 1.6
		_play_sfx("laugh")
	else:
		_play_sfx("miss")
	if miss_cnt >= max_misses:
		if role == 0:
			_trigger_bust("defense_fail")
		elif role == 2:
			_trigger_bust("laugh_fail")
		else:
			_trigger_bust("attack_fail")

func _handle_rhythm_action(input_kind: String):
	if state != "play":
		return
	# 进攻方：你走过去正对石主任隔间并整活 -> 直接破门回家反省！
	if role == 1 and aimed_slot == teacher_slot:
		_trigger_bust("teacher")
		return

	var best_ev = null
	var best_abs := 999.0
	for ev in events:
		if ev["judged"]:
			continue
		var diff := absf(song_time - float(ev["beat"]) * BEAT_SEC)
		if diff < best_abs:
			best_abs = diff
			best_ev = ev

	if best_ev == null or best_abs > GOOD_WIN * 1.45:
		if role == 2:
			_register_miss("hold", "乱憋气破功！")
		else:
			# 非拍点也可以自由挥动拖把/拉门感受动作代入感，不扣血只提示等拍点
			action_kind = input_kind
			action_t = 0.30
			action_success = true
			judge_text = "等圆环重合再按得分！"
			judge_col = SOFT
			judge_t = 0.50
		return

	best_ev["judged"] = true
	var expected: String = str(best_ev["kind"])
	if role != 2 and input_kind != expected:
		best_ev["res"] = "miss"
		_register_miss(input_kind, "按错动作啦！")
		return

	if best_abs <= PERFECT_WIN:
		best_ev["res"] = "perfect"
		perfect_cnt += 1
		combo += 1
		max_combo = maxi(max_combo, combo)
		score += 100 + combo * 10
		judge_text = "精准！×%d" % combo if combo >= 2 else "精准！"
		judge_col = GOLD
		judge_t = 0.68
		_play_sfx("perfect", clampf(0.96 + float(combo) * 0.015, 0.96, 1.25))
	elif best_abs <= GOOD_WIN:
		best_ev["res"] = "good"
		good_cnt += 1
		combo += 1
		max_combo = maxi(max_combo, combo)
		score += 60 + combo * 5
		judge_text = "险过！"
		judge_col = GREEN
		judge_t = 0.62
		_play_sfx("good")
	else:
		best_ev["res"] = "miss"
		_register_miss(input_kind)
		return

	action_kind = expected
	action_t = 0.42
	action_success = true
	if expected == "pull":
		_play_sfx("pull")
		shake_t = 0.14
		shake_mag = 5.0
	elif expected == "mop":
		_play_sfx("mop")
	elif expected == "paper":
		_play_sfx("paper")
		_spawn_paper_burst(640.0, 260.0, 14)
	elif expected == "hold":
		hold_breath_t = 0.78
		_spawn_paper_burst(640.0, 320.0, 8)

func handle_input(e: InputEvent) -> bool:
	if not visible:
		return false
	if e is InputEventMouseMotion:
		if state == "select":
			for i in range(ROLE_CARDS.size()):
				if ROLE_CARDS[i].has_point(e.position):
					hover_role = i
					break
		elif state == "play" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var sens: float = game.mouse_sens * 0.0024 if game else 0.0024
			pl_yaw -= e.relative.x * sens
			pl_pitch = clampf(pl_pitch - e.relative.y * sens, -1.15, 0.85)
		return true

	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var pt: Vector2 = e.position
		if state == "play":
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and BTN_BACK_HOME.has_point(pt):
				open()
				return true
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not (game and game.handheld):
				_set_mouse_locked(true)
			if e.button_index == MOUSE_BUTTON_RIGHT:
				_handle_rhythm_action("hold" if role == 2 else "mop")
			else:
				_handle_rhythm_action("hold" if role == 2 else "pull")
			return true
		if BTN_BACK_HOME.has_point(pt):
			if state != "select":
				open()
			else:
				close()
			return true
		if state == "select":
			for i in range(ROLE_CARDS.size()):
				if ROLE_CARDS[i].has_point(pt):
					choose_role(i)
					return true
			return true
		if state == "intro":
			if BTN_START_PLAY.has_point(pt) or pt.y > 160:
				start_game(role)
			return true
		if state == "result":
			if BTN_RETRY.has_point(pt):
				start_game(role)
				return true
			if BTN_CHANGE_ROLE.has_point(pt):
				open()
				return true
			return true
		return true

	if e is InputEventScreenTouch and e.pressed:
		var click := InputEventMouseButton.new()
		click.position = e.position
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		return handle_input(click)

	if e is InputEventKey and e.pressed and not e.echo:
		var key: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		if key == KEY_ESCAPE:
			if state != "select":
				open()
			else:
				close()
			return true
		if state == "select":
			match key:
				KEY_LEFT, KEY_A: hover_role = posmod(hover_role - 1, 3)
				KEY_RIGHT, KEY_D: hover_role = posmod(hover_role + 1, 3)
				KEY_1: choose_role(0)
				KEY_2: choose_role(1)
				KEY_3: choose_role(2)
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: choose_role(hover_role)
			return true
		if state == "intro":
			if key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
				start_game(role)
			return true
		if state == "result":
			if key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_R]:
				start_game(role)
			elif key in [KEY_C, KEY_BACKSPACE]:
				open()
			return true
		if state == "play":
			if key == KEY_V:
				pl_first_person = not pl_first_person
				return true
			if key == KEY_CTRL:
				pl_crouch = not pl_crouch
				return true
			if key in [KEY_SPACE, KEY_J]:
				_handle_rhythm_action("hold" if role == 2 else "pull")
				return true
			if key in [KEY_E, KEY_K]:
				_handle_rhythm_action("hold" if role == 2 else "mop")
				return true
			if key in [KEY_F, KEY_Q, KEY_I]:
				_handle_rhythm_action("hold" if role == 2 else "paper")
				return true
			return true
	return true

# ==============================================================================
# 4. 极简沉浸 UI 叠层（把 90% 画面还给自由移动真 3D 教学楼厕所！）
# ==============================================================================
func _card(r: Rect2, col: Color, radius: int = 16, border_col: Color = Color(0, 0, 0, 0), border_w: int = 0):
	var st := StyleBoxFlat.new()
	st.bg_color = col
	st.set_corner_radius_all(radius)
	if border_w > 0:
		st.border_color = border_col
		st.set_border_width_all(border_w)
	draw_style_box(st, r)

func _txt(x: float, y: float, s: String, sz: int = 20, col: Color = PAPER, w: float = -1.0):
	var f: Font = game.font if game else ThemeDB.fallback_font
	draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_CENTER if w > 0.0 else HORIZONTAL_ALIGNMENT_LEFT, w, sz, col)

func _next_upcoming_event():
	for ev in events:
		if not ev["judged"]:
			return ev
	return null

func _draw():
	if not visible:
		return
	var shake_off := Vector2.ZERO
	if shake_t > 0.0:
		shake_off = Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * shake_mag * minf(1.0, shake_t * 3.0)
	draw_set_transform(shake_off)

	if stage_vp:
		draw_texture_rect(stage_vp.get_texture(), Rect2(0, 0, 1280, 720), false)

	if state == "select":
		_draw_select()
	elif state == "intro":
		_draw_intro()
	elif state == "play":
		_draw_play_overlay()
	elif state == "bust":
		_draw_play_overlay()
		_draw_bust_overlay()
	elif state == "win_open":
		_draw_play_overlay()
		_card(Rect2(240, 488, 800, 146), DARK, 22, GOLD, 5)
		_txt(240, 548, "门被直接拉开了！里面蹲的果然是吴文洵！", 32, GOLD, 800)
		_txt(240, 602, "吴文洵：卧槽！你们几个真够损的啊！！", 24, PAPER, 800)
	elif state == "result":
		_draw_result()

	for p in paper_particles:
		draw_rect(Rect2(float(p["x"]) - 7.0, float(p["y"]) - 5.0, 14.0, 10.0), p["col"])

	if flash_t > 0.0:
		var fc := flash_col
		fc.a = clampf(flash_t * 1.1, 0.0, 0.55)
		draw_rect(Rect2(-30, -30, 1340, 780), fc)

	draw_set_transform(Vector2.ZERO)

func _draw_select():
	draw_rect(Rect2(0, 0, 1280, 720), Color("0b1c2cd6"))
	_card(BTN_BACK_HOME, Color("29485e"), 12)
	_txt(BTN_BACK_HOME.position.x, BTN_BACK_HOME.get_center().y + 7, "Esc  返回主页", 16, PAPER, BTN_BACK_HOME.size.x)

	_txt(0, 102, "厕所风云  ·  3D 自由沉浸整活", 44, GOLD, 1280)
	_txt(0, 146, "WASD 自由走动 · 鼠标 360° 环顾 · Ctrl 蹲下偷看门底鞋子 · V 切换人称", 18, SOFT, 1280)

	var titles := ["防守方 · 隔间蹲坑的", "进攻方 · 拉门捅拖把", "围观方 · 旁边憋笑的"]
	var subs := [
		"真 3D 第一人称蹲坑！\n可转头看蹲坑双腿 · 伸手顶门踢拖把",
		"自由走动 + Ctrl 蹲下偷看门底鞋！\n走近白球鞋门整活，别捣石主任！",
		"走廊自由走位近距离围观！\n3D 捂肚子憋笑，破功爆奶龙笑声！"
	]
	var keys_hint := [
		"Space/左键 顶门 · E/右键 踢拖把 · F 拍纸",
		"WASD 走 · Ctrl 蹲看鞋 · 左键拉 · 右键捅",
		"WASD 走 · V 切人称 · Space/左键 捂肚憋笑"
	]
	var accents := [GREEN, GOLD, PINK]

	for i in range(3):
		var r: Rect2 = ROLE_CARDS[i]
		var hot := (i == hover_role)
		_card(r, Color("17364be8") if not hot else Color("204d69f5"), 22, accents[i] if hot else Color("4a728a"), 4 if hot else 2)
		_txt(r.position.x, r.position.y + 76, "身份 %d" % (i + 1), 17, SOFT, r.size.x)
		_txt(r.position.x, r.position.y + 136, titles[i], 25, accents[i], r.size.x)
		var lines: PackedStringArray = str(subs[i]).split("\n")
		for li in range(lines.size()):
			_txt(r.position.x, r.position.y + 194 + li * 34, lines[li], 17, PAPER, r.size.x)
		_card(Rect2(r.position.x + 14, r.position.y + 286, r.size.x - 28, 46), Color("0d2232"), 10)
		_txt(r.position.x + 14, r.position.y + 315, keys_hint[i], 13, SOFT, r.size.x - 28)

	_txt(0, 622, "按 1 / 2 / 3 或点击卡片进入教学", 18, GOLD, 1280)

func _draw_intro():
	draw_rect(Rect2(0, 0, 1280, 720), Color("0a1926b8"))
	_card(Rect2(220, 102, 840, 516), Color("122c40f6"), 24, GOLD, 4)
	var titles := ["操作指南：防守方 · 隔间蹲坑的", "操作指南：进攻方 · 拉门捅拖把", "操作指南：围观方 · 旁边憋笑的"]
	_txt(220, 166, titles[role], 32, GOLD, 840)

	var tips: Array = []
	if role == 0:
		tips = [
			"1. 鼠标可 360° 自由转头（低头见蹲坑和自己双腿，看门底外走动的同学！），WASD 可微调站位。",
			"2. 屏幕出现【收缩发光圆环】时，等外圈缩到和金色中心圈重合的一瞬间出手：",
			"   · 红环（拉门）→ 按 Space / 鼠标左键，伸出 3D 双手死死顶住门！",
			"   · 绿环（拖把）→ 按 E / 鼠标右键，抬起 3D 右脚踢开门底拖把！",
			"   · 黄环（纸团）→ 按 F，挥起高三习题册一巴掌拍飞门顶纸团！",
		]
	elif role == 1:
		tips = [
			"1. 你在教学楼厕所走廊里完全自由：WASD 走动、鼠标转头、按 Ctrl 蹲下低头偷看门底鞋子！",
			"2. 右排中间两个隔间：白球鞋 = 吴文洵（整他！），黑皮鞋 + 灰羽绒服 = 石主任（千万别碰！）",
			"3. 自己走到吴文洵隔间门前，等【收缩圆环】重合瞬间出手，撑完全程直接把门拉开抓现行！",
			"   · 左键 / Space 猛拉门  ·  右键 / E 俯身捅拖把  ·  F 从门顶扔纸团！",
			"4. 警告：对着石主任隔间出手，他会直接踹门出来追击飞踹，算你违纪回家反省！",
		]
	else:
		tips = [
			"1. 你在厕所走廊完全自由：WASD 走动、鼠标转头、按 V 随时切换第一/第三人称视角！",
			"2. 近距离围观五六个损友拿拖把捅隔间、扔纸团，第三人称能直接看自己 3D 双手捂肚子发抖！",
			"3. 每当爆笑瞬间弹出粉色【收缩圆环】，等外圈与金圈重合瞬间按 Space / 左键死死憋住！",
			"4. 按错或漏拍没憋住，立刻爆出真实奶龙魔性爆笑！",
			"5. 破功 3 次全员暴露，触发「全寝室通报批评」！",
		]
	for i in range(tips.size()):
		_txt(260, 232 + i * 50, str(tips[i]), 18, PAPER if i < 4 else CORAL)

	_card(BTN_START_PLAY, GOLD, 16)
	_txt(BTN_START_PLAY.position.x, BTN_START_PLAY.get_center().y + 8, "Space / 点击  进入 3D 厕所！", 23, INK, BTN_START_PLAY.size.x)
	_card(BTN_BACK_HOME, Color("29485e"), 12)
	_txt(BTN_BACK_HOME.position.x, BTN_BACK_HOME.get_center().y + 7, "Esc  返回", 16, PAPER, BTN_BACK_HOME.size.x)

func _draw_play_overlay():
	# 极简顶部条（不遮挡 3D 视野）
	_card(Rect2(20, 14, 1240, 56), DARK, 14)
	_txt(36, 48, "Esc 退出   |   %s" % ["防守方 · 隔间蹲坑", "进攻方 · 自由整活", "围观方 · 捂肚憋笑"][role], 18, GOLD)
	var prog := clampf(song_time / (TOTAL_BEATS * BEAT_SEC), 0.0, 1.0)
	_card(Rect2(310, 36, 180, 10), Color("28485c"), 5)
	if prog > 0.01:
		_card(Rect2(310, 36, 180.0 * prog, 10), GREEN, 5)

	# 4 颗节拍心跳灯
	var cur_b := int(floor(song_time / BEAT_SEC)) % 4
	for i in range(4):
		var act := (i == cur_b)
		draw_circle(Vector2(540 + i * 32, 42), 9.0 + (beat_pulse * 3.5 if act else 0.0), GOLD if act else Color("34576d"))

	_txt(695, 48, "得分 %d   连击 ×%d" % [score, combo], 20, PAPER)
	var remain := maxi(0, max_misses - miss_cnt)
	_txt(1040, 48, "容错 %d / %d" % [remain, max_misses], 19, GREEN if remain > 1 else CORAL, 200)

	# 第一人称屏幕中心小准星
	if pl_first_person:
		draw_circle(Vector2(640, 360), 3.0, Color("ffffffb0"))

	if role == 1:
		var slot_txt := "3 号隔间（左）" if aimed_slot == 0 else "2 号隔间（右）"
		_card(Rect2(455, 78, 370, 34), Color("102c3ec8"), 10, GOLD, 2)
		_txt(455, 101, "正对：%s   ·   Ctrl 蹲下看鞋" % slot_txt, 16, GOLD, 370)
		if shuffle_notice_t > 0.0:
			_card(Rect2(410, 120, 460, 38), Color("ff4f8be8"), 12)
			_txt(410, 146, "⚠ 换坑了！快按 Ctrl 蹲下重新看鞋！", 18, PAPER, 460)

	# 收缩发光判定圆环（屏幕偏中不挡人物脸）
	var upcoming: Variant = _next_upcoming_event()
	if state == "play" and upcoming != null:
		var dt_ev := float(upcoming["beat"]) * BEAT_SEC - song_time
		if dt_ev <= BEAT_SEC * 2.25 and dt_ev > -0.18:
			var kind: String = str(upcoming["kind"])
			var ring_col := CORAL if kind == "pull" else (GREEN if kind == "mop" else (GOLD if kind == "paper" else PINK))
			var center := Vector2(640, 360)
			draw_circle(center, 44.0, Color(ring_col.r, ring_col.g, ring_col.b, 0.20))
			draw_arc(center, 44.0, 0, TAU, 48, GOLD, 4.5, true)
			var t_norm := clampf(dt_ev / (BEAT_SEC * 2.1), 0.0, 1.0)
			draw_arc(center, 44.0 + t_norm * 108.0, 0, TAU, 48, ring_col, 5.5, true)
			var key_txt := "左键/Space" if kind in ["pull", "hold"] else ("右键/E" if kind == "mop" else "F 键")
			var act_txt := "顶门" if (role == 0 and kind == "pull") else ("踢拖把" if (role == 0 and kind == "mop") else ("拍纸团" if (role == 0 and kind == "paper") else ("猛拉门" if kind == "pull" else ("捅拖把" if kind == "mop" else ("扔纸团" if kind == "paper" else "捂肚憋笑")))))
			_txt(center.x - 60, center.y - 2, key_txt, 18, PAPER, 120)
			_txt(center.x - 60, center.y + 22, act_txt, 17, GOLD, 120)

	if state == "play" and cue_banner_t > 0.0 and not (role == 1 and shuffle_notice_t > 0.0):
		var by := 120.0 if role == 1 else 80.0
		_card(Rect2(340, by, 600, 38), Color("102c3ed8"), 12, cue_banner_col, 2)
		_txt(340, by + 26, cue_banner, 18, cue_banner_col, 600)

	if judge_t > 0.0:
		var jy := 520.0 - (0.72 - judge_t) * 35.0
		_txt(0, jy, judge_text, 38, judge_col, 1280)

	# 底部超薄键位提示条（完全不挡腿、不挡蹲坑、不挡门底鞋！）
	_card(Rect2(240, 668, 800, 38), Color("102c3ec8"), 12)
	var foot_tip := "WASD 移动 · 鼠标 360° 视角 · V 切人称 · 左键/Space 顶门 · 右键/E 踢拖把 · F 拍纸团"
	if role == 1:
		foot_tip = "WASD 自由走近隔间 · Ctrl 蹲下看鞋 · V 切人称 · 左键拉门 · 右键捅拖把 · F 扔纸团"
	elif role == 2:
		foot_tip = "WASD 走廊自由走位 · 鼠标转头 · V 切换人称 · Space / 左键 捂肚子憋住笑！"
	_txt(240, 693, foot_tip, 15, SOFT, 800)

func _draw_bust_overlay():
	if bust_reason == "teacher":
		draw_rect(Rect2(0, 82, 1280, 56), Color("e63946ee"))
		_txt(0, 120, "⚠ 危机警报！你捣错老师隔间了！ ⚠", 30, PAPER, 1280)
		_card(Rect2(250, 496, 780, 134), Color("16080ee8"), 20, CORAL, 5)
		_txt(250, 554, "石主任：处理你！违纪回家反省！", 36, GOLD, 780)
		_txt(250, 602, "（门底黑皮鞋 + 灰羽绒服就是石主任啊！！）", 20, PAPER, 780)
	elif bust_reason == "laugh_fail":
		_card(Rect2(240, 470, 800, 156), DARK, 22, PINK, 5)
		_txt(240, 534, "哈哈哈！没憋住笑暴露了！", 38, PINK, 800)
		_txt(240, 594, "全寝室通报批评！老师正往厕所走过来！", 24, GOLD, 800)
	else:
		_card(Rect2(240, 470, 800, 156), DARK, 22, CORAL, 5)
		_txt(240, 536, "防线失守！隔间门被拉开了！" if role == 0 else "失误太多，反被抓包！", 36, CORAL, 800)
		_txt(240, 596, "外头六七个同学集体探头大笑！", 24, GOLD, 800)

func _draw_result():
	draw_rect(Rect2(0, 0, 1280, 720), Color("0b1d2ce0"))
	_card(Rect2(230, 84, 820, 560), Color("15344af5"), 26, GOLD, 4)

	var total_ev := maxi(1, events.size())
	var hit_rate := float(perfect_cnt + good_cnt) / float(total_ev)
	var rank := "极佳！"
	var rank_col := GOLD
	var comment := ""
	if bust_reason == "teacher":
		rank = "回家反省！"
		rank_col = CORAL
		comment = "选错了老师隔间，被石主任一脚踹开门算违纪回家反省！"
	elif bust_reason == "laugh_fail":
		rank = "全寝室通报！"
		rank_col = PINK
		comment = "在笑点爆发时破功大笑，全寝室一起去写检讨！"
	elif bust_reason != "":
		rank = "社死翻车！"
		rank_col = CORAL
		comment = "节奏乱了阵脚，盯紧收缩圆环重合瞬间再按！"
	elif hit_rate >= 0.85 and miss_cnt <= 1:
		rank = "节奏天国 · 极佳！"
		rank_col = GOLD
		comment = ["单手死守隔间大门，外头六个同学全被你反杀！", "精准避开石主任，完美整活全身而退！", "铁面憋笑之王，捂肚子纹丝不动！"][role]
	elif hit_rate >= 0.60:
		rank = "勉强过关"
		rank_col = GREEN
		comment = "惊险撑到下课铃响，差点就露馅了！"
	else:
		rank = "再练练"
		rank_col = SOFT
		comment = "节拍稍微有点飘，再开一局找找节奏天国的感觉！"

	_txt(230, 154, "结算评价", 24, SOFT, 820)
	_txt(230, 228, rank, 54, rank_col, 820)
	_txt(230, 286, comment, 20, PAPER, 820)

	_card(Rect2(300, 324, 680, 196), Color("0f2738"), 16)
	_txt(340, 378, "总得分：%d" % score, 26, GOLD)
	_txt(670, 378, "最高连击：×%d" % max_combo, 26, GREEN)
	_txt(340, 434, "精准：%d" % perfect_cnt, 22, PAPER)
	_txt(540, 434, "险过：%d" % good_cnt, 22, GREEN)
	_txt(740, 434, "失误：%d" % miss_cnt, 22, CORAL)
	_txt(340, 488, "身份：%s" % ["防守方 · 隔间蹲坑", "进攻方 · 自由整活", "围观方 · 捂肚憋笑"][role], 18, SOFT)

	_card(BTN_RETRY, GOLD, 14)
	_txt(BTN_RETRY.position.x, BTN_RETRY.get_center().y + 7, "R / 回车  再来一局", 20, INK, BTN_RETRY.size.x)
	_card(BTN_CHANGE_ROLE, Color("2e556e"), 14)
	_txt(BTN_CHANGE_ROLE.position.x, BTN_CHANGE_ROLE.get_center().y + 7, "C  切换身份", 20, PAPER, BTN_CHANGE_ROLE.size.x)

	_card(BTN_BACK_HOME, Color("29485e"), 12)
	_txt(BTN_BACK_HOME.position.x, BTN_BACK_HOME.get_center().y + 7, "Esc  返回主页", 16, PAPER, BTN_BACK_HOME.size.x)
