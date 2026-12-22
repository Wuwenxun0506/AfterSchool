extends StaticBody3D

# 合并单扇木门的 13 块饰板为单一静态缓存 ArrayMesh，大幅削减场景节点与阴影 Draw Call
static var merged_meshes := {}
static var door_material: StandardMaterial3D = null

var closed_at: Vector3
var fraction = 0.0
var hold = 0.0
var slide = 1.0
var width = 1.31
var height = 2.24
var access = 0
var along_z = false

func dimensions(v: Vector3) -> Vector3:
	return Vector3(v.x * width / 1.31, v.y * height / 2.24, v.z)

static func _get_door_material() -> StandardMaterial3D:
	if door_material == null:
		door_material = StandardMaterial3D.new()
		door_material.vertex_color_use_as_albedo = true
		door_material.vertex_color_is_srgb = true
		door_material.roughness = 0.82
		door_material.metallic = 0.0
	return door_material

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

func _build_merged_mesh() -> ArrayMesh:
	var key := "%.3f_%.3f_%.1f" % [width, height, slide]
	if merged_meshes.has(key):
		return merged_meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box(st, dimensions(Vector3(0, 1.14, 0)), dimensions(Vector3(1.31, 2.24, 0.056)), Color("8b4c2c"))
	for h in [0.53, 1.61]:
		_append_box(st, dimensions(Vector3(0, h, 0)), dimensions(Vector3(1.061, 0.81, 0.074)), Color("67351f"))
		_append_box(st, dimensions(Vector3(0, h, 0)), dimensions(Vector3(1.002, 0.75, 0.088)), Color("b97241"))
		for x in [-0.32, 0.0, 0.32]:
			_append_box(st, dimensions(Vector3(x, h, 0)), dimensions(Vector3(0.012, 0.737, 0.098)), Color("99532e"))
	_append_box(st, dimensions(Vector3(-slide * 0.511, 1.04, 0)), dimensions(Vector3(0.095, 0.31, 0.111)), Color("453732"))
	_append_box(st, dimensions(Vector3(-slide * 0.511, 1.04, 0)), dimensions(Vector3(0.044, 0.206, 0.175)), Color("edbd74"))
	var mesh := st.commit()
	mesh.surface_set_material(0, _get_door_material())
	merged_meshes[key] = mesh
	return mesh

func _ready():
	closed_at = position
	var mesh_node := MeshInstance3D.new()
	mesh_node.mesh = _build_merged_mesh()
	mesh_node.visibility_range_end = 34.0
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_node)
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = Vector3(width, height, 0.091)
	collider.position.y = height * 0.5 + 0.02
	add_child(collider)

func advance(dt, actor, group = 0):
	var d = actor - closed_at
	if fraction == 0.0 and (absf(d.y) > 1.8 or absf(d.x) > 2.2 or absf(d.z) > 2.2):
		return
	if along_z:
		d = Vector3(d.z, d.y, d.x)
	if (access == 0 or access == group) and absf(d.y) < 1.75 and absf(d.x) < width * 0.5 + 0.38 and absf(d.z) < 1.84:
		hold = 0.48
	elif fraction == 0.0:
		return
	else:
		hold = maxf(0.0, hold - dt)
	fraction = move_toward(fraction, 1.0 if hold > 0.0 else 0.0, dt * (6.0 if hold > 0.0 else 2.25))
	var offset = slide * (width + 0.05) * smoothstep(0.0, 1.0, fraction)
	if along_z:
		position.z = closed_at.z + offset
	else:
		position.x = closed_at.x + offset
