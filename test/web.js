const {chromium,devices}=require('playwright');const http=require('http'),fs=require('fs'),path=require('path');
const W=path.join(__dirname,'../web_iphone'),S=process.env.CIKTI||require('os').tmpdir();const yatay=process.argv[2]==='y';
const T={'.html':'text/html','.js':'text/javascript','.bin':'application/octet-stream','.jpg':'image/jpeg'};
const csp="default-src 'self'; script-src 'self' 'unsafe-inline' 'unsafe-eval' 'wasm-unsafe-eval' blob:; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; worker-src 'self' blob:; connect-src 'self' blob: data:";
const s=http.createServer((q,r)=>{if(q.url==='/dis'){r.setHeader('content-type','text/html');return r.end('<meta name=viewport content="width=device-width,initial-scale=1"><body style="margin:0"><iframe src="/index.html" sandbox="allow-scripts allow-same-origin allow-forms" style="border:0;position:fixed;inset:0;width:100%;height:100%">')}
 const f=path.join(W,q.url==='/'?'index.html':q.url.split('?')[0]);if(!fs.existsSync(f)){r.statusCode=404;return r.end()}r.setHeader('content-type',T[path.extname(f)]);r.setHeader('content-security-policy',csp);fs.createReadStream(f).pipe(r)}).listen(0,async()=>{
 const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
 const d=devices[yatay?'iPhone 14 landscape':'iPhone 14'];const c=await b.newContext({...d,defaultBrowserType:undefined});const p=await c.newPage();
 const hata=[];p.on('console',m=>{if(['error','warning'].includes(m.type()))hata.push(m.text().slice(0,300))});p.on('pageerror',e=>hata.push('PE '+e.message));
 const t0=Date.now();await p.goto('http://localhost:'+s.address().port+'/dis');const f=()=>p.frames()[1];
 for(let i=0;i<60;i++){await p.waitForTimeout(700);if(await f().evaluate(()=>document.getElementById('kapak').hidden||document.getElementById('tus').className==='ac').catch(()=>0))break}
 console.log('acilis sn',(Date.now()-t0)/1000,await f().evaluate(()=>[document.getElementById('yazi').textContent,document.getElementById('canvas').width,document.getElementById('canvas').height]));
 await p.waitForTimeout(6000);await p.screenshot({path:S+'/ip'+(yatay?'y':'d')+'0.png',timeout:20000}).catch(e=>console.log('ss',e.message.slice(0,80)));
 console.log([...new Set(hata)].slice(0,12));
 const cd=await c.newCDPSession(p);let no=500;const bek=(m)=>p.waitForTimeout(m);
 const sur=async(x,y,X,Y)=>{no+=7;const n=no;const T=(t,a,b)=>cd.send('Input.dispatchTouchEvent',{type:t,touchPoints:t==='touchEnd'?[]:[{x:a,y:b,id:n}]});await T('touchStart',x,y);for(let i=1;i<=6;i++){await T('touchMove',x+(X-x)*i/6,y+(Y-y)*i/6);await bek(120)}await T('touchEnd')};
 let sn=0;const cek=async()=>p.screenshot({path:S+'/w'+(yatay?'y':'d')+(sn++)+'.png',timeout:20000}).catch(()=>0);
 const dk=async(x,y,m)=>{await p.touchscreen.tap(x,y);await bek(m)};
 if(yatay){await dk(620,253,2500);process.env.DBG&&await cek();await dk(375,250,3000);await cek();await dk(700,20,4000);await sur(500,170,250,170);await bek(1500);await cek()}
 else{await dk(192,504,2500);await dk(195,450,4000);await dk(340,20,4000);await cek();await sur(300,300,120,300);await bek(1200);await cek();
  await dk(362,32,2500);await cek();await dk(195,+(process.env.PY||300),2500);await sur(120,300,330,300);await bek(1200);await cek()}
 console.log('son',[...new Set(hata)].slice(0,12));await b.close();process.exit()});
