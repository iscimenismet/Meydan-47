// passat.html (three.js) içindeki araç ağını üçgen listesi olarak döker: node passat_dok.js çıktı.json
const {chromium}=require('playwright'), fs=require('fs');
(async()=>{
 const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
 const p=await b.newPage();
 await p.route('**/*', r=>r.request().url().startsWith('file:')?r.continue():r.abort());
 await p.goto('file://'+__dirname+'/passat.html#photo'); await p.waitForFunction('window.__q&&window.result',null,{timeout:200000});
 const d=await p.evaluate(()=>{const out=[];const q=window.__q;q.updateMatrixWorld(true);
  q.traverse(m=>{if(!m.isMesh)return;const g=m.geometry.index?m.geometry.toNonIndexed():m.geometry.clone();g.applyMatrix4(m.matrixWorld);
   const c=m.material.color.clone().convertLinearToSRGB();
   out.push({ad:m.name,renk:[c.r,c.g,c.b],v:Array.from(g.attributes.position.array,x=>+x.toFixed(4))});});return out;});
 fs.writeFileSync(process.argv[2],JSON.stringify(d));
 await b.close();
})();
