extends Node3D

# 合并办公室滑动钢门的 25 块组件为全校共享的单一 ArrayMesh
static var shared_mesh: ArrayMesh = null
static var shared_mat: StandardMaterial3D = null

var leaf = StaticBody3D.new()
var fraction = 0.0
var hold = 0.0

static func _append_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	var faces := [
		[Vector3(0, 0, 1), Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)],
		[Vector3(0, 0, -1), Vector3(h.x, -h.y, -h.z), Vector3(-h.x, -h.y, -h.z), Vector3(-h.x, h.y, -h.z), Vector3(h.x, h.y, -h.z)],
		[Vector3(1, 0, 0), Vector3(h.x, -h.y, h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(h.x, h.y, h.z)],
		[Vector3(-1, 0, 0), Vector3(-h.x, -h.y, -h.z), Vector3(-h.x, -h.y, h.z), Vector3(-h.x, h.y, h.z), Vector3(-h.x, h.y, -h.z)],
		[Vector3(0, 1, 0), Vector3(-h.x, h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z)],
		[Vector3(0, -1, 0), Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, -h.y, h.z), Vector3(-h.x, -h.y, h.z)],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var v0: Vector3 = center + f[1]
		var v1: Vector3 = center + f[2]
		var v2: Vector3 = center + f[3]
		var v3: Vector3 = center + f[4]
		for v in [v0, v1, v2, v0, v2, v3]:
			st.set_normal(n)
			st.set_color(col)
			st.add_vertex(v)

static func _get_mesh() -> ArrayMesh:
	if shared_mesh != null:
		return shared_mesh
	shared_mat = StandardMaterial3D.new()
	shared_mat.vertex_color_use_as_albedo = true
	shared_mat.vertex_color_is_srgb = true
	shared_mat.metallic = 0.38
	shared_mat.roughness = 0.39
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var frame := Color("475861")
	var silver := Color("bac6cb")
	var paint := Color("778c94")
	var handle := Color("e2ebed")
	_append_box(st, Vector3(0, 1.117, 0), Vector3(1.165, 2.202, 0.063), paint)
	for side in [-1, 1]:
		_append_box(st, Vector3(side * 0.538, 1.117, 0), Vector3(0.075, 2.21, 0.094), frame)
		_append_box(st, Vector3(0, 1.117 + side * 1.055, 0), Vector3(1.16, 0.086, 0.098), frame)
		_append_box(st, Vector3(0, 1.478, 0.044 * side), Vector3(0.864, 0.935, 0.04), silver)
		_append_box(st, Vector3(0, 1.478, 0.066 * side), Vector3(0.785, 0.854, 0.018), paint)
		_append_box(st, Vector3(0, 0.52, 0.044 * side), Vector3(0.864, 0.634, 0.033), silver)
		for i in range(6):
			_append_box(st, Vector3(0, 0.356 + 0.065 * i, 0.067 * side), Vector3(0.626, 0.027, 0.029), frame)
		_append_box(st, Vector3(-0.434, 1.08, 0.093 * side), Vector3(0.043, 0.324, 0.052), handle)
	shared_mesh = st.commit()
	shared_mesh.surface_set_material(0, shared_mat)
	return shared_mesh

func _ready():
	add_child(leaf)
	var panel := MeshInstance3D.new()
	panel.mesh = _get_mesh()
	panel.visibility_range_end = 55.0
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leaf.add_child(panel)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.16, 2.21, 0.1)
	shape.position.y = 1.117
	leaf.add_child(shape)

func advance(dt, actor):
	var d: Vector3 = actor - position
	if fraction == 0.0 and (absf(d.y) > 2.2 or absf(d.x) > 3.2 or absf(d.z) > 3.2):
		return
	var offset = to_local(actor)
	if absf(offset.y) < 1.72 and absf(offset.x) < 1.6 and absf(offset.z) < 2.55:
		hold = 0.85
	elif fraction == 0.0:
		return
	else:
		hold = maxf(0.0, hold - dt)
	var next = move_toward(fraction, 1.0 if hold > 0.0 else 0.0, dt * (4.8 if hold > 0.0 else 1.95))
	if next != fraction:
		fraction = next
		leaf.position.x = 1.226 * smoothstep(0.0, 1.0, fraction)
