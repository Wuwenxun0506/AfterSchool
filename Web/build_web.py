from pathlib import Path
import os,sys,shutil,subprocess,json,re,gzip,hashlib,time
root=Path(__file__).resolve().parents[1]
work=root/'work'
sys.path.insert(0,str(work/'webtools'))
proj=work/'webproject'
raw=work/'webraw'
web=work/'webpreview' if '--preview' in sys.argv else root/'sites'/'after-school'/'dist'
for d in (proj,raw,web):d.mkdir(exist_ok=True,parents=True)
def prepare():
 src=root/'Campus'
 for f in src.iterdir():
  if f.suffix in ('.tscn','.gd','.gdshader','.wav','.godot','.png') and f.is_file():
   shutil.copyfile(f,proj/f.name)
 shutil.copytree(src/'data',proj/'data',dirs_exist_ok=True)
 shutil.copyfile(root/'Web'/'export.cfg',proj/'export_presets.cfg')
 main=proj/'main.gd'
 s=main.read_text(encoding='utf8')
 version=(re.search(r'const VERSION="(\d+\.\d+\.\d+)"',s) or re.search(r'get_window\(\).title=".*?(\d+\.\d+\.\d+)"',s))[1]
 s=s.replace('SystemFont.new()','preload("res://campus.ttf")')
 s=re.sub(r'^\t(font.font_names|font.font_weight|kai.font_names)=.*\n','',s,flags=re.M)
 s=s.replace('Engine.max_fps=90','Engine.max_fps=60')
 s=s.replace('print("READY ",get_child_count()," nodes")','print("CAMPUS_READY")')
 s=s.replace('if paused:get_tree().quit()', 'if paused:JavaScriptBridge.eval("window.location.reload()",true)')
 s=s.replace('if not testing and FileAccess.file_exists("user://tour.save"):\n\t\tvar data=JSON.parse_string(FileAccess.get_file_as_string("user://tour.save"))','''if not testing:
		var raw=JavaScriptBridge.eval("window.campusLoad()",true)
		var data=JSON.parse_string(str(raw))''')
 s=s.replace('var f=FileAccess.open("user://tour.save",FileAccess.WRITE)\n\t\t\tif f:f.store_string(JSON.stringify(visited))','JavaScriptBridge.eval("window.campusSave("+JSON.stringify(visited)+")",true)')
 assert 'campusSave(' in s and 'campusLoad(' in s and 'font.font_names' not in s
 s=s.replace('map_on=show_map','map_on=show_map\n\tJavaScriptBridge.eval("window.campusMenu("+str(paused or map_on)+")",true)')
 main.write_text(s,encoding='utf8')
 hud=proj/'overlay.gd'
 # Keep the game controls clear of hosting badges on narrow touch screens.
 ui=hud.read_text(encoding='utf8').replace('Q    退出游戏','Q    返回首页')
 ui=ui.replace('VIEW=Rect2(958,649,134,44)','VIEW=Rect2(467,643,158,54)')
 ui=ui.replace('SETTINGS=Rect2(1100,649,152,44)','SETTINGS=Rect2(637,643,176,54)')
 hud.write_text(ui,encoding='utf8')
 config=proj/'project.godot'
 config.write_text(config.read_text(encoding='utf8').replace('shadow/size=4096','shadow/size=2048').replace('msaa_3d=1','msaa_3d=0'),encoding='utf8')
 shutil.copyfile(src/'campus.ttf',proj/'campus.ttf')
 engine=os.environ.get('GODOT','godot')
 for name,opts in [('import',['--import']),('export',['--export-release','Web','../webraw/game.html'])]:
  log=work/('web'+name+'.txt')
  with log.open('wb') as f:
   result=subprocess.run([str(engine),'--headless','--path',str(proj),*opts],stdout=f,stderr=subprocess.STDOUT,timeout=150)
  if result.returncode or 'ERROR:' in log.read_text(encoding='utf8',errors='replace'):
   print(log.read_text(encoding='utf8',errors='replace')[-1600:])
   raise RuntimeError(name)
 (raw/'version').write_text(version)
 print('Exported',version,flush=True)
if __name__=='__main__' and 'package' not in sys.argv:prepare()

def package():
 web.mkdir(parents=True,exist_ok=True)
 ui=root/'Web'
 version=(raw/'version').read_text().strip()
 cfg=json.loads(re.search(r'const GODOT_CONFIG = (.*);',(raw/'game.html').read_text(encoding='utf-8'))[1])
 meta={}
 for n in ['game.wasm','game.pck']:
  data=(raw/n).read_bytes()
  wire=gzip.compress(data,compresslevel=6,mtime=0)
  filename=n.split('.')[-1]+'-'+hashlib.sha256(wire).hexdigest()[:14]+'.bin'
  (web/filename).write_bytes(wire)
  meta[n]=dict(path=filename,bytes=len(wire),size=len(data))
 for f in raw.glob('game*.js'):
  content=f.read_text(encoding='utf8')
  if f.name=='game.js':
   assert content.count('return fetch(file).then(')==1
   content=content.replace('return fetch(file).then(','return window.campusFetch(file).then(')
  (web/f.name).write_text(content,encoding='utf8')
 for f in ['plane.svg','campus.png']:shutil.copy2(ui/f,web/f)
 (web/'credits.txt').write_text('放学以后 · 新郑实验高中\n非官方校园游戏\n\n'+(root/'licenses/Noto-LICENSE.txt').read_text(encoding='utf8')+'\n\n'+(root/'licenses'/'Godot-LICENSE.txt').read_text(encoding='utf8'),encoding='utf8')
 html=(ui/'shell.html').read_text(encoding='utf8').replace('__CONFIG__',json.dumps(cfg)).replace('__FILES__',json.dumps(meta)).replace('__VERSION__',version)
 build=hashlib.sha256(html.encode()+(web/'game.js').read_bytes()+(web/'campus.png').read_bytes()).hexdigest()[:14]
 (web/'index.html').write_text(html.replace('__BUILD__',build),encoding='utf8')
 (web/'release.json').write_text(json.dumps(dict(build=build,version=version)),encoding='utf8')
 for pat in ('wasm-*.bin','pck-*.bin'):
  for p in web.glob(pat):
   if p.name not in [m['path'] for m in meta.values()] and re.fullmatch(r'(wasm|pck)-[a-f0-9]{14}\.bin',p.name):p.unlink()
 print(build,meta)
if __name__=='__main__':package()

