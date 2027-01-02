// iPhone sayfasını dokunarak dener. Kullanım: NODE_PATH=$(npm root -g) node tests/web_iphone.js "adımlar"
// Adımlar ';' ile: t x y | s x1 y1 x2 y2 (parmak sürükle) | w ms | p ad (görüntü) | r (yeniden yükle)
const http=require('http'),fs=require('fs'),path=require('path');
const {chromium,devices}=require('playwright');
const K=path.join(__dirname,'../web_iphone'),C=process.env.CIKTI||require('os').tmpdir();
const srv=http.createServer((q,r)=>{const f=path.join(K,q.url.split('?')[0].replace(/^\/$/,'/index.html'));
  fs.readFile(f,(e,d)=>{if(e){r.statusCode=404;return r.end()}
  r.setHeader('content-type',{'.html':'text/html; charset=utf-8','.js':'text/javascript','.jpg':'image/jpeg'}[path.extname(f)]||'application/octet-stream');r.end(d)})}).listen(8766);
(async()=>{
  const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
  const c=await b.newContext({...devices['iPhone 14'],defaultBrowserType:undefined});const p=await c.newPage();
  const log=[];p.on('console',m=>{if(m.type()==='error')log.push(m.text())});p.on('pageerror',e=>log.push('PAGE '+e.message));
  const cdp=await c.newCDPSession(p);
  const yukle=async()=>{await p.goto('http://127.0.0.1:8766/');await p.waitForFunction(()=>document.getElementById('kapak').hidden,null,{timeout:120000});await p.waitForTimeout(5000)};
  await yukle();console.log('ekran',JSON.stringify(p.viewportSize()));
  for(const adim of process.argv[2].split(';').map(a=>a.trim()).filter(Boolean)){
    const [k,...a]=adim.split(/\s+/);const n=a.map(Number);
    if(k==='t'){await p.touchscreen.tap(n[0],n[1]);await p.waitForTimeout(1200)}
    else if(k==='w')await p.waitForTimeout(n[0]);
    else if(k==='p')await p.screenshot({path:path.join(C,a[0]+'.png'),scale:'css'});
    else if(k==='r')await yukle();
    else if(k==='s'){const [x1,y1,x2,y2]=n;const d=(t,x,y)=>cdp.send('Input.dispatchTouchEvent',{type:t,touchPoints:t==='touchEnd'?[]:[{x,y}]});
      await d('touchStart',x1,y1);for(let i=1;i<=12;i++){await d('touchMove',x1+(x2-x1)*i/12,y1+(y2-y1)*i/12);await p.waitForTimeout(40)}await d('touchEnd');await p.waitForTimeout(1200)}
  }
  console.log(log.slice(0,8).join('\n')||'konsol hatasız');await b.close();srv.close();
})();
