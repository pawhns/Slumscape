const {chromium}=require('playwright'); const http=require('http'),fs=require('fs'),path=require('path');
const root=__dirname; const types={'.html':'text/html','.js':'text/javascript','.json':'application/json','.png':'image/png','.jpg':'image/jpeg'};
const srv=http.createServer((q,r)=>{ const f=path.join(root,decodeURIComponent(q.url.split('?')[0])); fs.readFile(f,(e,d)=>{ if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'Content-Type':types[path.extname(f)]||'application/octet-stream'}); r.end(d); }); }).listen(8790);
(async()=>{ const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']}); const p=await b.newPage({viewport:{width:800,height:450}});
 p.on('pageerror',e=>console.log('pageerror',e.message));
 await p.goto('http://localhost:8790/index.html?bake=ps2'); await p.waitForFunction(()=>window.ready===true,null,{timeout:120000});
 for(const [name,cfg] of [['street_day',{lineup:['o9_flannel','o10_dockers','o11_wind','o12_leather']}],['street_night',{night:true,lineup:['o9_flannel','o10_dockers','o11_wind','o12_leather']}]]){
   const b64=await p.evaluate(c=>window.exportGLB(c),cfg); fs.writeFileSync(process.argv[2]+'/'+name+'.glb',Buffer.from(b64,'base64')); console.log('wrote',name,b64.length); }
 await b.close(); srv.close(); })();
