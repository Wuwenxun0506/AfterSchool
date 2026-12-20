from pathlib import Path
import base64,re,json,zipfile
root=Path(__file__).resolve().parents[1]
src=root/'sites/after-school/dist'
(root/'output').mkdir(exist_ok=True)
out=root/'output'/'放学以后-新郑实高-网页版.html'
def data(f,mime):
 return 'data:'+mime+';base64,'+base64.b64encode((src/f).read_bytes()).decode()
html=(src/'index.html').read_text(encoding='utf8')
engine=(src/'game.js').read_text(encoding='utf8')
for name in ['audio.worklet.js','audio.position.worklet.js']:
 engine=engine.replace('return \x60$'+'{loadPath}.'+name+'\x60;', 'return '+json.dumps(data('game.'+name,'text/javascript'))+';')
engine=engine.replace('if("serviceWorker"in navigator)','if(location.protocol!=="file:"&&"serviceWorker"in navigator)')
html=html.replace("src=\"plane.svg\"",'src="'+data('plane.svg','image/svg+xml')+'"').replace('href="plane.svg"','href="'+data('plane.svg','image/svg+xml')+'"')
html=html.replace('url(campus.png)','url('+data('campus.png','image/png')+')')
html=html.replace('href="credits.txt" target="_blank" rel="noopener"','href="'+data('credits.txt','text/plain;charset=utf-8')+'" download="credits.txt"')
html=re.sub(r'<script src="game.js[^"]*"></script>',lambda _: '<script>'+engine+'</script>',html)
chunks={f.name:base64.b64encode(f.read_bytes()).decode('ascii') for f in src.glob('*.bin')}
html=html.replace("const r=await fetch(meta.path,{cache:'force-cache'});",'''const embedded='''+json.dumps(chunks)+''';
 const raw=atob(embedded[meta.path]),bytes=new Uint8Array(raw.length);
 for(let i=0;i<raw.length;i++)bytes[i]=raw.charCodeAt(i);
 const r=new Response(bytes);''')
html=html.replace("setInterval(checkUpdate,12000);document.addEventListener('visibilitychange',checkUpdate);","").replace("网页版 0.","离线网页版 0.")
out.write_text(html,encoding='utf-8')
print(out,out.stat().st_size)
with zipfile.ZipFile(root/'Web/放学以后-网页部署包.zip','w',zipfile.ZIP_DEFLATED) as z:
 for f in src.iterdir():
  if f.is_file():z.write(f,f.name)
 assert z.testzip() is None

