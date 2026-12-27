extends MeshInstance3D

func _init():
	var plane=QuadMesh.new()
	plane.size=Vector2(2.,2.)
	mesh=plane
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://contact.gdshader")
	mat.render_priority=-110
	material_override=mat
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers=1<<15
	extra_cull_margin=512.
	ignore_occlusion_culling=true
