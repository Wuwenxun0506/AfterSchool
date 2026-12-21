extends SceneTree
func _initialize():call_deferred("test")
func box(pos,size):
	var b=StaticBody3D.new()
	var c=CollisionShape3D.new()
	c.shape=BoxShape3D.new()
	c.shape.size=size
	b.position=pos
	b.add_child(c)
	root.add_child(b)
func test():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.testing=true
	var origin=Vector3(500,4,500)
	box(origin-Vector3.UP*.1,Vector3(12,.2,12))
	box(origin+Vector3(2,1,0),Vector3(.05,2,12))
	box(origin+Vector3(0,1,2),Vector3(12,2,.05))
	await physics_frame
	await physics_frame
	var ok=not g.clear_between(origin,origin+Vector3.RIGHT*3)
	var a=Node3D.new()
	root.add_child(a)
	for pos in [Vector3(16,3.66,32),Vector3(21,3.66,32)]:
		var result=g.escape_step(pos,Vector3.FORWARD,4.)
		print("corridor ",pos," -> ",result)
		ok=ok and result.z>30.96 and result.y>3.4
	for fps in [5,30,120]:
		var far=0.
		a.position=origin
		var fd={"dir":Vector3.RIGHT,"t":6.5,"path":[origin]}
		while fd.t>0:
			fd.t-=1./fps
			g.flee_move(a,fd,1./fps)
			var p=a.position-origin
			far=maxf(far,p.length())
			ok=ok and p.x<1.72 and p.z<1.72 and p.x>=-6 and p.z>=-6 and abs(p.y)<.1
		ok=ok and far>1.1
		print(fps," ",a.position-origin," ",ok)
	print("WALL CHECK ",ok)
	quit(0 if ok else 1)
