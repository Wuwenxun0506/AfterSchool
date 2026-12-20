extends Node

var request:HTTPRequest
var message=""
var busy=false
var failed=false
var url=""
var path=""

func status(line):
	message=line
	get_parent().hud.queue_redraw()

func _process(_dt):
	if busy and request and request.download_file!="":
		var total=request.get_body_size()
		var done=request.get_downloaded_bytes()
		var line="正在下载  %.1f MB"%(done/1048576.)
		if total>0:line+="  /  %.1f MB"%(total/1048576.)
		if message!=line:status(line)

func fail(line):
	busy=false
	failed=true
	status(line+"，可手动下载")

func fetch(uri,destination=""):
	request=HTTPRequest.new()
	add_child(request)
	request.timeout=20 if destination=="" else 360
	request.body_size_limit=65536 if destination=="" else 536870912
	request.download_file=destination
	request.accept_gzip=false
	if request.request(uri,["User-Agent: AfterSchool"])!=OK:
		request.queue_free()
		request=null
		return null
	var reply=await request.request_completed
	request.queue_free()
	request=null
	if reply[0]!=HTTPRequest.RESULT_SUCCESS or reply[1]!=200:return null
	return reply[3]

func start_update(base,package):
	busy=true
	url=base+package
	status("正在获取校验信息")
	var manifest=await fetch(base+"SHA256SUMS.txt")
	var digest=""
	if manifest!=null:
		for line in manifest.get_string_from_utf8().split("\n"):
			var pair=line.strip_edges().split(" ",false)
			if pair.size()==2 and pair[1]==package:digest=pair[0].to_lower()
	if digest.length()!=64 or not digest.is_valid_hex_number(false):
		fail("获取校验信息失败")
		return
	path=ProjectSettings.globalize_path("user://"+package)
	status("正在下载")
	var result=await fetch(url,path)
	if result==null or FileAccess.get_sha256(path)!=digest:
		fail("下载或校验失败")
		return
	status("校验通过，正在安装")
	await get_tree().process_frame
	if OS.get_name()=="Android":
		busy=false
		if OS.shell_open(path)!=OK:fail("无法打开安装包")
		else:status("请在系统中确认安装，若未弹出可再次点击")
		return
	if install_desktop(OS.get_executable_path()):
		get_tree().quit()
	else:fail("安装失败")

func install_desktop(executable):
	var mac=OS.get_name()=="macOS"
	var target=executable.get_base_dir().get_base_dir().get_base_dir() if mac else executable
	var temp=target+".update-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_msec())
	var backup=temp+".bak"
	var staged=temp+".exe"
	if mac:
		if not target.ends_with(".app") or DirAccess.make_dir_absolute(temp)!=OK:return false
		if OS.execute("/usr/bin/ditto",["-x","-k",path,temp])!=0:return false
		var dirs=DirAccess.get_directories_at(temp)
		if dirs.size()!=1 or not dirs[0].ends_with(".app"):return false
		staged=temp.path_join(dirs[0])
	else:
		var zip=ZIPReader.new()
		if zip.open(path)!=OK:return false
		var bytes=zip.read_file("AfterSchool.exe")
		zip.close()
		if bytes.size()<2 or bytes[0]!=77 or bytes[1]!=90:return false
		var file=FileAccess.open(staged,FileAccess.WRITE)
		if not file:return false
		file.store_buffer(bytes)
		file.flush()
		var valid=file.get_error()==OK and file.get_length()==bytes.size()
		file.close()
		if not valid:return false
	if DirAccess.rename_absolute(target,backup)!=OK:return false
	if DirAccess.rename_absolute(staged,target)!=OK:
		DirAccess.rename_absolute(backup,target)
		return false
	var pid=OS.create_process("/usr/bin/open",["-n",target]) if mac else OS.create_process(target,OS.get_cmdline_args())
	if pid<=0:
		DirAccess.rename_absolute(target,staged)
		DirAccess.rename_absolute(backup,target)
		return false
	return true
