"""Bundle a local Flutter 3.38.5 web release as one offline file.
Run from the app root after flutter build web --no-web-resources-cdn --pwa-strategy=none.
"""
from pathlib import Path
import base64, json, mimetypes
web=Path('build/web')
files={}
def add(name):
    file=web/name
    mime=mimetypes.guess_type(name)[0] or 'application/octet-stream'
    if name.endswith('.wasm'):mime='application/wasm'
    if name.endswith('.js'):mime='text/javascript'
    files[name]=[mime,base64.b64encode(file.read_bytes()).decode('ascii')]
for filename in ['main.dart.js','canvaskit/canvaskit.js','canvaskit/canvaskit.wasm']:
    add(filename)
for item in (web/'assets').rglob('*'):
    if item.is_file() and item.suffix not in ['.html','.js']:add(item.relative_to(web).as_posix())
out=(web/'index.html').read_text().split('<script')[0].replace('<base href="/">','')
out+='</head><body><script>\n'
for src in ['three.min.js','lane.js']:
    out+=(web/'assets/assets/scene'/src).read_text().replace('</script','<\\/script')+'\n'
out+='const packaged='+json.dumps(files,separators=(',',':'))+';\n'
out+="""
function readFile(name){
 const [type,data]=packaged[name],encoded=atob(data),bytes=new Uint8Array(encoded.length);
 for(let i=0;i<bytes.length;i++)bytes[i]=encoded.charCodeAt(i);
 return new Blob([bytes],{type});
}
function sourceUrl(name){return URL.createObjectURL(readFile(name))}
window.fetch=async function(input,options){
 const url=new URL(typeof input==='string'?input:input.url||input,location.href);
 const path=decodeURIComponent(url.pathname);
 const key=Object.keys(packaged).find(k=>path.endsWith('/'+k));
 if(key)return new Response(readFile(key),{status:200,headers:{'Content-Type':packaged[key][0]}});
 console.warn('Asset missing',url.pathname);
 return new Response('',{status:404});
};
"""
loader=(web/'flutter_bootstrap.js').read_text()
assert loader.count('c(a,"canvaskit.js")')==1
loader=loader.replace('c(a,"canvaskit.js")','sourceUrl("canvaskit/canvaskit.js")')
loader=loader.replace('"mainJsPath":"main.dart.js"','"mainJsPath":sourceUrl("main.dart.js")')
loader=loader.replace('_flutter.loader.load();','_flutter.loader.load({config:{canvasKitVariant:"full"}});')
out+=loader+'\n</script></body></html>'
Path('build/Lukochuri.html').write_text(out,encoding='utf-8')
