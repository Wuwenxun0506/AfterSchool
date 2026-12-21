extends SceneTree
var game
func _initialize():call_deferred("test")
func touch(i,x,y,down):
	var e=InputEventScreenTouch.new()
	e.index=i
	e.position=Vector2(x,y)
	e.pressed=down
	game.touch_input(e)
func test():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.testing=false
	game.simulate=true
	await physics_frame
	await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://touch-test.png")
	game.checked_version=true
	var home_ok=game.home and game.paused
	if game.home_panel==1:
		while game.notice_wait>0:await process_frame
		touch(0,661,578,true)
		touch(0,661,578,false)
	touch(0,240,522,true)
	touch(0,240,522,false)
	home_ok=home_ok and game.picker.senior and game.picker.visible and game.picker.page.size()==24
	var card=game.picker.slot(29).get_center()
	touch(0,card.x,card.y,true)
	touch(0,card.x,card.y,false)
	touch(0,740,570,true)
	touch(0,740,570,false)
	touch(0,480,370,true)
	touch(0,480,370,false)
	home_ok=home_ok and not game.home and not game.paused and game.school!=null and game.school.grade==8 and game.avatar.index==29
	print("HOME TOUCH ",home_ok)
	var before=game.body.position.z
	touch(0,377,423,true)
	touch(1,950,433,true)
	var drag=InputEventScreenDrag.new()
	drag.index=1
	drag.relative=Vector2(44,5)
	game.touch_input(drag)
	for i in range(roundi(Engine.physics_ticks_per_second*.42)):await physics_frame
	print("moved ",before-game.body.position.z," yaw ",game.yaw)
	var ok=home_ok and game.body.position.z<before-1 and game.yaw<-.1
	touch(0,377,423,false)
	touch(1,950,433,false)
	touch(0,1159,100,true)
	ok=ok and game.map_on and game.stick==Vector2.ZERO
	print("TOUCH ",ok)
	quit(0 if ok else 1)
