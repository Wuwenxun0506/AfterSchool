extends RefCounted
class_name CampusNpcAI

# 模块化校园 NPC AI 系统（遵循 game-ai + ai-behavior-trees-utility-ai 架构规范）：
# 1. 分层管道：Perceive（写入强类型 Blackboard）-> Decide（Reactive BT + Utility 效用评分）-> Steer（优先级截断避障）-> Animate
# 2. 生命周期合同：所有 BT 节点支持幂等 reset()，抢占或终止时立即重置子分支，冷却截止时间跨 reset() 保持不重置
# 3. 空间哈希分桶（O(1) 近邻查询）+ 5~10 Hz 错峰决策，避免 O(n^2) 与每帧临时对象分配

enum Status { SUCCESS, FAILURE, RUNNING }

# ==============================================================================
# 1. 响应曲线与效用补偿库（Curves）
# ==============================================================================
class Curves:
	static func clamp01(x: float) -> float:
		return clampf(x, 0.0, 1.0)

	static func inverse_lerp01(x: float, a: float, b: float) -> float:
		if is_equal_approx(a, b):
			return 1.0 if x >= b else 0.0
		return clampf((x - a) / (b - a), 0.0, 1.0)

	static func linear(t: float) -> float:
		return clampf(t, 0.0, 1.0)

	static func smoothstep01(t: float) -> float:
		var u := clampf(t, 0.0, 1.0)
		return u * u * (3.0 - 2.0 * u)

	static func sigmoid(t: float, k: float = 8.0, mid: float = 0.5) -> float:
		return clampf(1.0 / (1.0 + exp(-k * (clampf(t, 0.0, 1.0) - mid))), 0.0, 1.0)

	static func compensate(product: float, count: int) -> float:
		if count <= 1:
			return clampf(product, 0.0, 1.0)
		var mod_factor := 1.0 - 1.0 / float(count)
		var make_up := (1.0 - product) * mod_factor
		return clampf(product + make_up * product, 0.0, 1.0)

# ==============================================================================
# 2. 强类型黑板（Blackboard）—— 零字典装箱与字符串哈希开销
# ==============================================================================
class Blackboard:
	var id: int = -1
	var is_teacher: bool = false
	var courage: float = 0.5
	var sociability: float = 0.5
	var curiosity: float = 0.5

	# 运行时仿真时钟
	var now: float = 0.0
	var fun_mode: bool = false
	var in_school: bool = false

	# 感知事实（由 Perception 错峰写入，BT 节点只读不发射线）
	var pos: Vector3 = Vector3.ZERO
	var forward: Vector3 = Vector3.FORWARD
	var dist_to_player: float = 999.0
	var player_pos: Vector3 = Vector3.ZERO
	var can_see_player: bool = false
	var last_known_player_pos: Vector3 = Vector3.ZERO
	var has_last_known: bool = false
	var awareness: float = 0.0

	var witnessed_fight: bool = false
	var fight_pos: Vector3 = Vector3.ZERO
	var fight_expire_at: float = 0.0

	var nearby_peer_id: int = -1
	var nearby_peer_pos: Vector3 = Vector3.ZERO
	var nearby_peer_dist: float = 999.0
	var in_scenic_zone: bool = false
	var hp01: float = 1.0

	# 决策输出意图
	var intent: String = "patrol"
	var intent_target: Vector3 = Vector3.ZERO
	var intent_peer: int = -1
	var intent_label: String = ""
	var intent_lock_until: float = 0.0
	var look_offset: float = 0.0

	# 持久冷却截止时间（跨 BT reset() 保持，杜绝抖动绕过冷却）
	var social_ready_at: float = 0.0
	var admire_ready_at: float = 0.0
	var fight_react_ready_at: float = 0.0

	# 卡死检测状态
	var last_progress_pos: Vector3 = Vector3.ZERO
	var stuck_time: float = 0.0

	# 通用探针数据槽（用于无头单测）
	var flags: Dictionary = {}

# ==============================================================================
# 3. 行为树核心节点（严格幂等 reset() 与反应式抢占）
# ==============================================================================
class BTNode:
	func tick(_bb: Blackboard, _dt: float) -> int:
		return Status.FAILURE

	func reset() -> void:
		pass

class BTCondition extends BTNode:
	var predicate: Callable

	func _init(fn: Callable) -> void:
		predicate = fn

	func tick(bb: Blackboard, _dt: float) -> int:
		return Status.SUCCESS if predicate.call(bb) else Status.FAILURE

class BTAction extends BTNode:
	var on_tick: Callable
	var on_reset: Callable

	func _init(tick_fn: Callable, reset_fn: Callable = Callable()) -> void:
		on_tick = tick_fn
		on_reset = reset_fn

	func tick(bb: Blackboard, dt: float) -> int:
		return int(on_tick.call(bb, dt))

	func reset() -> void:
		if on_reset.is_valid():
			on_reset.call()

class BTWait extends BTNode:
	var duration: float = 1.0
	var elapsed: float = 0.0

	func _init(sec: float) -> void:
		duration = sec

	func tick(_bb: Blackboard, dt: float) -> int:
		elapsed += dt
		if elapsed >= duration:
			return Status.SUCCESS
		return Status.RUNNING

	func reset() -> void:
		elapsed = 0.0

class BTCooldown extends BTNode:
	var child: BTNode
	var cooldown_sec: float = 5.0
	var ready_at: float = -INF

	func _init(c: BTNode, sec: float) -> void:
		child = c
		cooldown_sec = sec

	func tick(bb: Blackboard, dt: float) -> int:
		if bb.now < ready_at:
			return Status.FAILURE
		var s := child.tick(bb, dt)
		if s == Status.RUNNING:
			return Status.RUNNING
		child.reset()
		if s == Status.SUCCESS:
			ready_at = bb.now + cooldown_sec
		return s

	func reset() -> void:
		# 关键合同：绝不清除 ready_at，防止分支切换绕过冷却
		child.reset()

class BTSequence extends BTNode:
	var children: Array[BTNode] = []
	var current: int = 0

	func add(node: BTNode) -> BTSequence:
		children.append(node)
		return self

	func tick(bb: Blackboard, dt: float) -> int:
		while current < children.size():
			var s := children[current].tick(bb, dt)
			if s == Status.RUNNING:
				return Status.RUNNING
			children[current].reset()
			if s == Status.FAILURE:
				current = 0
				return Status.FAILURE
			current += 1
		current = 0
		return Status.SUCCESS

	func reset() -> void:
		if current < children.size():
			children[current].reset()
		current = 0

class BTReactiveSequence extends BTNode:
	var children: Array[BTNode] = []
	var running_idx: int = -1

	func add(node: BTNode) -> BTReactiveSequence:
		children.append(node)
		return self

	func tick(bb: Blackboard, dt: float) -> int:
		for i in range(children.size()):
			var s := children[i].tick(bb, dt)
			if s == Status.RUNNING:
				if running_idx >= 0 and running_idx != i:
					children[running_idx].reset()
				running_idx = i
				return Status.RUNNING
			if s == Status.FAILURE:
				if running_idx >= 0 and running_idx != i:
					children[running_idx].reset()
				children[i].reset()
				running_idx = -1
				return Status.FAILURE
			children[i].reset()
		running_idx = -1
		return Status.SUCCESS

	func reset() -> void:
		if running_idx >= 0 and running_idx < children.size():
			children[running_idx].reset()
		running_idx = -1

class BTReactiveSelector extends BTNode:
	var children: Array[BTNode] = []
	var running_idx: int = -1

	func add(node: BTNode) -> BTReactiveSelector:
		children.append(node)
		return self

	func tick(bb: Blackboard, dt: float) -> int:
		for i in range(children.size()):
			var s := children[i].tick(bb, dt)
			if s == Status.RUNNING:
				if running_idx >= 0 and running_idx != i:
					children[running_idx].reset()
				running_idx = i
				return Status.RUNNING
			if s == Status.SUCCESS:
				if running_idx >= 0 and running_idx != i:
					children[running_idx].reset()
				children[i].reset()
				running_idx = -1
				return Status.SUCCESS
			children[i].reset()
		running_idx = -1
		return Status.FAILURE

	func reset() -> void:
		if running_idx >= 0 and running_idx < children.size():
			children[running_idx].reset()
		running_idx = -1

# ==============================================================================
# 4. Utility AI 效用评分器（0 票否决 + 补偿公式 + 滞回防抖）
# ==============================================================================
class UtilityConsideration:
	var name: String
	var evaluator: Callable

	func _init(n: String, fn: Callable) -> void:
		name = n
		evaluator = fn

	func score(bb: Blackboard) -> float:
		return clampf(float(evaluator.call(bb)), 0.0, 1.0)

class UtilityAction:
	var name: String
	var weight: float = 1.0
	var considerations: Array[UtilityConsideration] = []

	func _init(n: String, w: float = 1.0) -> void:
		name = n
		weight = w

	func with(c: UtilityConsideration) -> UtilityAction:
		considerations.append(c)
		return self

	func score(bb: Blackboard) -> float:
		var n := considerations.size()
		if n == 0:
			return weight
		var prod := 1.0
		for i in range(n):
			var c := considerations[i].score(bb)
			if c <= 0.0:
				return 0.0 # 硬性 0 票否决
			prod *= c
		return weight * Curves.compensate(prod, n)

class UtilityEvaluator:
	var actions: Array[UtilityAction] = []
	var current: UtilityAction = null

	func add(a: UtilityAction) -> UtilityEvaluator:
		actions.append(a)
		return self

	func select_best(bb: Blackboard, inertia_bonus: float = 0.06) -> UtilityAction:
		var best: UtilityAction = null
		var best_score := -INF
		for a in actions:
			var s := a.score(bb)
			if s <= 0.0:
				continue # 惯性绝不能复活被否决的动作
			if a == current:
				s += inertia_bonus
			if s > best_score:
				best_score = s
				best = a
		current = best
		return best

# ==============================================================================
# 5. 2D 空间哈希（O(1) 校友分离与社交感知，避免 O(n^2)）
# ==============================================================================
class SpatialHash2D:
	var cell_size: float = 2.8
	var buckets: Dictionary = {}

	func _init(size: float = 2.8) -> void:
		cell_size = maxf(0.5, size)

	func clear() -> void:
		for arr in buckets.values():
			arr.clear()

	func _key(pos: Vector3) -> Vector2i:
		return Vector2i(floori(pos.x / cell_size), floori(pos.z / cell_size))

	func insert(id: int, pos: Vector3) -> void:
		var k := _key(pos)
		if not buckets.has(k):
			buckets[k] = []
		buckets[k].append([id, pos])

	func query_neighbors(id: int, pos: Vector3, radius: float, out_list: Array) -> void:
		out_list.clear()
		var r2 := radius * radius
		var center := _key(pos)
		var span := ceili(radius / cell_size)
		for dx in range(-span, span + 1):
			for dz in range(-span, span + 1):
				var k := Vector2i(center.x + dx, center.y + dz)
				if not buckets.has(k):
					continue
				var cell: Array = buckets[k]
				for item in cell:
					if int(item[0]) == id:
						continue
					var p: Vector3 = item[1]
					if absf(p.y - pos.y) > 1.6:
						continue
					var ox := p.x - pos.x
					var oz := p.z - pos.z
					var d2 := ox * ox + oz * oz
					if d2 <= r2:
						out_list.append([item[0], p, d2])

# ==============================================================================
# 6. 校园 NPC AI 管理器
# ==============================================================================
const SOCIAL_LINES := [
	"刚下课，去哪逛逛？",
	"今天风吹着还挺舒服的。",
	"刚才那道数学压轴题你写出来没？",
	"等会儿去东餐厅还是西餐厅？",
	"湖心亭那边挺安静的，去吹会儿风？",
	"小点声，刚才看见石主任往揽月楼走了！",
]
const GREET_PLAYER_LINES := [
	"嗨，出来逛逛呀？",
	"放学了还不回去写作业呀？",
	"哈喽，今天校园里挺舒服的。",
	"嘿，等会儿一起去食堂不？",
]
const WITNESS_SCARED_LINES := [
	"呀！别打架呀！",
	"快跑，石主任要来了！",
	"吓死人了，离远点！",
]
const WITNESS_BRAVE_LINES := [
	"喂！别动手，有话好好说！",
	"都冷静点，老师就在附近！",
]

var agents: Dictionary = {} # npc_id -> {bb, tree, util, accum, steer_offset, anim_tick}
var spatial := SpatialHash2D.new(3.2)
var _neighbor_scratch: Array = []
var _sim_time: float = 0.0
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	_rng.seed = 20261221

func ensure_agent(id: int, is_teacher: bool) -> Dictionary:
	if agents.has(id):
		return agents[id]
	var bb := Blackboard.new()
	bb.id = id
	bb.is_teacher = is_teacher
	# 按角色 ID 生成稳定而多样的性格参数
	var h1 := fposmod(sin(float(id) * 12.9898 + 1.3) * 43758.5453, 1.0)
	var h2 := fposmod(sin(float(id) * 78.233 + 2.7) * 24634.6345, 1.0)
	var h3 := fposmod(sin(float(id) * 39.425 + 4.1) * 19384.1234, 1.0)
	bb.courage = 0.92 if (is_teacher or id == 29) else lerpf(0.28, 0.85, h1)
	bb.sociability = lerpf(0.45, 0.96, h2)
	bb.curiosity = lerpf(0.45, 0.95, h3)
	# 开局几秒内就能看到校园里有同学陆续自然互动，无需干等半分钟
	bb.social_ready_at = lerpf(1.5, 6.5, h2)
	bb.admire_ready_at = lerpf(2.0, 9.0, h3)

	var util := _build_daily_utility()
	var tree := _build_agent_tree(util)
	var entry := {
		"bb": bb,
		"tree": tree,
		"util": util,
		# 错峰决策累加器（5 Hz 决策频率，避免同帧尖峰）
		"accum": fposmod(float(id) * 0.037, 0.20),
		"steer_offset": Vector3.ZERO,
		"hold_timer": 0.0,
		"anim_skip": id % 2,
	}
	agents[id] = entry
	return entry

func _build_daily_utility() -> UtilityEvaluator:
	var ev := UtilityEvaluator.new()
	# 1. 仅当两位校友本就在同一条开阔道路上近距离相遇（< 3.2m）且无墙阻挡时，原地停步寒暄（绝不偏离路线卡墙！）
	var socialize := UtilityAction.new("socialize", 0.86)
	socialize.with(UtilityConsideration.new("cooldown", func(b: Blackboard) -> float:
		return 1.0 if (b.intent == "socialize" or b.now >= b.social_ready_at) else 0.0
	))
	socialize.with(UtilityConsideration.new("peer_near", func(b: Blackboard) -> float:
		if b.nearby_peer_id < 0 or b.nearby_peer_dist > 3.2 or b.nearby_peer_dist < 0.8:
			return 0.0
		return Curves.smoothstep01(Curves.inverse_lerp01(b.nearby_peer_dist, 3.2, 1.4))
	))
	socialize.with(UtilityConsideration.new("sociability", func(b: Blackboard) -> float:
		return 0.50 + 0.50 * b.sociability
	))
	ev.add(socialize)

	# 2. 玩家从前方自然路过（2.2~5.6m）时放慢脚步轻招手致意
	var greet := UtilityAction.new("greet_player", 0.82)
	greet.with(UtilityConsideration.new("player_close", func(b: Blackboard) -> float:
		if b.dist_to_player > 5.6 or b.dist_to_player < 2.2:
			return 0.0
		return Curves.smoothstep01(Curves.inverse_lerp01(b.dist_to_player, 5.6, 3.0))
	))
	greet.with(UtilityConsideration.new("can_see", func(b: Blackboard) -> float:
		return 1.0 if b.can_see_player else 0.0
	))
	ev.add(greet)

	# 3. 在湖心亭/广场开阔区偶尔安静停步看会儿风景
	var admire := UtilityAction.new("admire", 0.72)
	admire.with(UtilityConsideration.new("cooldown", func(b: Blackboard) -> float:
		return 1.0 if (b.intent == "admire" or b.now >= b.admire_ready_at) else 0.0
	))
	admire.with(UtilityConsideration.new("scenic", func(b: Blackboard) -> float:
		return 1.0 if b.in_scenic_zone else 0.0
	))
	admire.with(UtilityConsideration.new("curiosity", func(b: Blackboard) -> float:
		return 0.45 + 0.55 * b.curiosity
	))
	ev.add(admire)

	# 4. 保底：沿安全校园主路线稳步漫步
	var patrol := UtilityAction.new("patrol", 0.48)
	ev.add(patrol)
	return ev

func _build_agent_tree(util: UtilityEvaluator) -> BTReactiveSelector:
	var root := BTReactiveSelector.new()

	# 分支 1（最高优先级）：更多玩法下目击打架事件反应（反应式守卫，事件结束立即复位）
	var react_seq := BTReactiveSequence.new()
	react_seq.add(BTCondition.new(func(b: Blackboard) -> bool:
		return b.fun_mode and b.witnessed_fight and b.now < b.fight_expire_at
	))
	react_seq.add(BTAction.new(func(b: Blackboard, _dt: float) -> int:
		b.intent = "witness_brave" if b.courage >= 0.58 else "witness_scared"
		b.intent_target = b.fight_pos
		if b.intent_label == "":
			if b.courage >= 0.58:
				b.intent_label = WITNESS_BRAVE_LINES[b.id % WITNESS_BRAVE_LINES.size()]
			else:
				b.intent_label = WITNESS_SCARED_LINES[b.id % WITNESS_SCARED_LINES.size()]
		return Status.RUNNING
	, func() -> void:
		pass
	))
	root.add(react_seq)

	# 分支 2：Utility AI 驱动的校园日常生活（BT outside, Utility inside）
	var daily_node := BTAction.new(func(b: Blackboard, _dt: float) -> int:
		# 保持最小状态停留时间（Hysteresis 防抖）
		if b.now < b.intent_lock_until:
			return Status.RUNNING
		var prev := b.intent
		var picked := util.select_best(b, 0.08)
		var next_name := picked.name if picked != null else "patrol"
		if next_name != prev:
			if prev == "socialize":
				b.social_ready_at = b.now + lerpf(12.0, 22.0, b.sociability)
			elif prev == "admire":
				b.admire_ready_at = b.now + lerpf(10.0, 20.0, b.curiosity)
			b.intent = next_name
			b.intent_label = ""
			if next_name == "socialize":
				b.intent_peer = b.nearby_peer_id
				b.intent_target = b.nearby_peer_pos
				b.intent_lock_until = b.now + 5.2
				b.intent_label = SOCIAL_LINES[(b.id + int(b.now)) % SOCIAL_LINES.size()]
			elif next_name == "admire":
				b.intent_lock_until = b.now + 4.4
				b.look_offset = lerpf(-0.75, 0.75, fposmod(b.now * 0.37 + float(b.id) * 0.21, 1.0))
			elif next_name == "greet_player":
				b.intent_lock_until = b.now + 2.4
				b.intent_label = GREET_PLAYER_LINES[(b.id + int(b.now * 0.2)) % GREET_PLAYER_LINES.size()]
			else:
				b.intent_lock_until = b.now + 0.6
		else:
			if next_name == "socialize":
				# 聊完自动结束并进入冷却，不会永远站在原地
				b.social_ready_at = b.now + lerpf(14.0, 24.0, b.sociability)
				b.intent = "patrol"
				b.intent_label = ""
				b.intent_peer = -1
				b.intent_lock_until = b.now + 1.2
				util.current = null
			elif next_name == "admire":
				b.admire_ready_at = b.now + lerpf(12.0, 22.0, b.curiosity)
				b.intent = "patrol"
				b.intent_lock_until = b.now + 1.2
				util.current = null
			elif next_name == "greet_player":
				b.intent_label = ""
				b.intent = "patrol"
				b.intent_lock_until = b.now + 3.5
				util.current = null
		return Status.RUNNING
	)
	root.add(daily_node)
	return root

# 判断是否位于适合停步赏景的校园打卡区（湖心亭、广场草坪、健身区、林荫道）
static func is_scenic_position(pos: Vector3) -> bool:
	if pos.y > 0.6:
		return false
	# 湖心亭周边
	if pos.x > 26.0 and pos.x < 65.0 and pos.z > -62.0 and pos.z < -16.0:
		return true
	# 博闻楼西侧健身区与广场草坪
	if pos.x > -44.0 and pos.x < 30.0 and pos.z > -54.0 and pos.z < -12.0:
		return true
	# 南门双地球广场
	if absf(pos.x) < 26.0 and pos.z > 84.0 and pos.z < 104.0:
		return true
	return false

# 物理防穿墙视线检测（从廉价到昂贵：平方距离 -> 视野锥 -> 胸/头双点射线）
static func has_line_of_sight(space: PhysicsDirectSpaceState3D, from_pos: Vector3, from_yaw: float, target_pos: Vector3, max_dist: float, cos_half_fov: float = 0.25, hear_dist: float = 4.5) -> bool:
	var diff := target_pos - from_pos
	if absf(diff.y) > 2.2:
		return false
	var flat := Vector2(diff.x, diff.z)
	var d2 := flat.length_squared()
	if d2 > max_dist * max_dist:
		return false
	if d2 > hear_dist * hear_dist:
		var fwd := Vector2(-sin(from_yaw), -cos(from_yaw))
		var dir2 := flat / maxf(sqrt(d2), 0.0001)
		if fwd.dot(dir2) < cos_half_fov:
			return false
	if space == null:
		return true
	# 多点检测（胸口 + 头部），避免被矮墙/讲台误挡或穿墙透视
	for h in [1.15, 1.52]:
		var origin := from_pos + Vector3(0.0, h, 0.0)
		var dest := target_pos + Vector3(0.0, h, 0.0)
		var q := PhysicsRayQueryParameters3D.create(origin, dest, 1 | 4)
		if space.intersect_ray(q).is_empty():
			return true
	return false

# 通知附近目击打架的老师与同学（彻底修复隔墙透视，并触发真实同学围观/惊呼反应）
func notify_fight_event(space: PhysicsDirectSpaceState3D, player_pos: Vector3, victim_id: int, students: Array, teachers: Array, school_staff: Dictionary, fun_mode: bool) -> bool:
	if not fun_mode:
		return false
	var teacher_witnessed := false
	# 1. 高三模式巡逻老师（石主任/刘主任）真实视线校验
	for sid in school_staff:
		var st = school_staff[sid]
		if st.at_desk:
			continue
		if has_line_of_sight(space, st.position, st.yaw, player_pos, 22.0, 0.15, 5.5):
			teacher_witnessed = true
			break
	# 2. 全校可见老师与同学目击判定
	for p in students:
		var actor = p[0]
		if not actor.visible or actor.index == victim_id:
			continue
		var is_t: bool = teachers.has(actor.index)
		var max_d := 22.0 if is_t else 13.5
		if not has_line_of_sight(space, actor.position, actor.rotation.y, player_pos, max_d, 0.10, 5.0):
			continue
		if is_t:
			teacher_witnessed = true
		else:
			var ag := ensure_agent(actor.index, false)
			var bb: Blackboard = ag["bb"]
			if _sim_time >= bb.fight_react_ready_at:
				bb.witnessed_fight = true
				bb.fight_pos = player_pos
				bb.fight_expire_at = _sim_time + 3.6
				bb.fight_react_ready_at = _sim_time + 9.0
				bb.intent_label = ""
				bb.intent_lock_until = 0.0
	return teacher_witnessed

# 根据性格与血量做受击战斗效用决策（"flee" / "counter" / "recoil"）
func decide_combat_reaction(id: int, is_teacher: bool, hp_after: float, dist_to_player: float) -> String:
	var ag := ensure_agent(id, is_teacher)
	var bb: Blackboard = ag["bb"]
	bb.hp01 = clampf(hp_after / 100.0, 0.0, 1.0)
	if hp_after <= 5.0:
		return "flee"
	# Utility 比较：还手 vs 格挡后退 vs 提前崩溃逃跑
	var s_counter := Curves.compensate(
		Curves.sigmoid(bb.hp01, 7.0, 0.30)
		* (0.35 + 0.65 * bb.courage)
		* Curves.inverse_lerp01(dist_to_player, 3.2, 0.8),
		3
	) * 0.95
	var s_recoil := Curves.compensate(
		Curves.sigmoid(bb.hp01, 5.0, 0.45) * (1.0 - 0.35 * bb.courage),
		2
	) * 0.82
	var s_early_flee := 0.0
	if bb.hp01 < 0.38 and bb.courage < 0.42:
		s_early_flee = (1.0 - bb.hp01) * (1.0 - bb.courage) * 1.15
	if s_early_flee > s_counter and s_early_flee > s_recoil:
		return "flee"
	if s_counter >= s_recoil:
		return "counter"
	return "recoil"

# 每帧刷新空间哈希并错峰推进可见自由 NPC 的感知与决策（传入 space 做防穿墙校验）
func step_frame(dt: float, player_pos: Vector3, students: Array, teachers: Array, fun_mode: bool, in_school: bool, space: PhysicsDirectSpaceState3D = null) -> void:
	_sim_time += dt
	spatial.clear()
	for p in students:
		var actor = p[0]
		if actor.visible:
			spatial.insert(actor.index, actor.position)

	if in_school:
		return

	for p in students:
		var actor = p[0]
		var id: int = actor.index
		var ag := ensure_agent(id, teachers.has(id))
		var bb: Blackboard = ag["bb"]
		bb.now = _sim_time
		bb.fun_mode = fun_mode
		bb.in_school = in_school
		bb.pos = actor.position
		bb.player_pos = player_pos

		if not actor.visible:
			continue

		# 错峰 5 Hz 决策节拍
		ag["accum"] = float(ag["accum"]) + dt
		if float(ag["accum"]) < 0.20:
			continue
		var tick_dt: float = float(ag["accum"])
		ag["accum"] = 0.0

		var actor_pos: Vector3 = actor.position
		var diff_p: Vector3 = player_pos - actor_pos
		diff_p.y = 0.0
		bb.dist_to_player = diff_p.length()
		var yaw_y: float = float(actor.rotation.y)
		var fwd := Vector3(-sin(yaw_y), 0.0, -cos(yaw_y))
		bb.forward = fwd
		# 确认玩家在前方视野且无墙遮挡才主动招手
		var rough_see := bb.dist_to_player < 7.5 and (bb.dist_to_player < 2.2 or fwd.dot(diff_p.normalized()) > 0.25)
		bb.can_see_player = rough_see and has_line_of_sight(space, actor_pos, yaw_y, player_pos, 7.5, 0.20, 2.2)
		bb.in_scenic_zone = is_scenic_position(actor_pos)

		if bb.witnessed_fight and _sim_time >= bb.fight_expire_at:
			bb.witnessed_fight = false
			bb.intent_label = ""

		# 查询 3.2m 内同层且视线无墙阻挡的最近校友（绝不隔墙寒暄、绝不偏离路线！）
		spatial.query_neighbors(id, actor_pos, 3.2, _neighbor_scratch)
		bb.nearby_peer_id = -1
		bb.nearby_peer_dist = 999.0
		for nb in _neighbor_scratch:
			var nid: int = int(nb[0])
			var npos: Vector3 = nb[1]
			var d := sqrt(float(nb[2]))
			if d < bb.nearby_peer_dist and has_line_of_sight(space, actor_pos, yaw_y, npos, 3.4, -1.0, 3.4):
				bb.nearby_peer_dist = d
				bb.nearby_peer_id = nid
				bb.nearby_peer_pos = npos

		var tree: BTReactiveSelector = ag["tree"]
		tree.tick(bb, tick_dt)

# 优先级截断转向避障（Priority-Truncated Steering）：
# 避免 NPC 之间叠穿、也避免顶着玩家硬撞，平滑计算横向绕行偏移量
func compute_steering_offset(id: int, base_pos: Vector3, move_dir: Vector3, player_pos: Vector3, dt: float) -> Vector3:
	if not agents.has(id):
		return Vector3.ZERO
	var ag: Dictionary = agents[id]
	var avoid := Vector3.ZERO

	# 优先级 1：避让玩家（半径 1.35m 内侧身绕开，不贴脸顶撞）
	if absf(base_pos.y - player_pos.y) < 1.5:
		var from_p := base_pos - player_pos
		from_p.y = 0.0
		var dp := from_p.length()
		if dp < 1.45 and dp > 0.001:
			var strength := Curves.smoothstep01(Curves.inverse_lerp01(dp, 1.45, 0.65))
			# 优先向路线右侧平滑错步，避免正面对冲抵消冻结
			var side := Vector3(-move_dir.z, 0.0, move_dir.x).normalized() if move_dir.length_squared() > 0.001 else from_p / dp
			if side.dot(from_p) < 0.0:
				side = -side
			avoid += (from_p / dp * 0.55 + side * 0.65) * strength * 0.85

	# 优先级 2：校友之间舒适社交分离（空间哈希 O(1)）
	spatial.query_neighbors(id, base_pos, 1.35, _neighbor_scratch)
	for nb in _neighbor_scratch:
		var other_pos: Vector3 = nb[1]
		var sep := base_pos - other_pos
		sep.y = 0.0
		var d := sqrt(float(nb[2]))
		if d < 1.15 and d > 0.001:
			var w := (1.15 - d) / 1.15
			avoid += (sep / d) * w * 0.55

	# 截断最大侧移预算，避免偏离建筑走廊/道路太远
	var max_offset := 0.92
	if avoid.length() > max_offset:
		avoid = avoid.normalized() * max_offset
	var prev: Vector3 = ag["steer_offset"]
	var blended := prev.lerp(avoid, clampf(dt * 4.5, 0.0, 1.0))
	ag["steer_offset"] = blended
	return blended

func get_blackboard(id: int) -> Blackboard:
	if agents.has(id):
		return agents[id]["bb"]
	return null
