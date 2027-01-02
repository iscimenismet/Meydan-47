// Uygulama simgesini çizer.
import { chromium } from 'playwright';
const b = await chromium.launch(), s = await b.newPage({ viewport: { width: 192, height: 192 } });
await s.setContent(`<body style="margin:0;width:192px;height:192px;background:linear-gradient(160deg,#16233f,#070b16);display:flex;flex-direction:column;align-items:center;justify-content:center;font-family:sans-serif;color:#fff">
<div style="display:flex;gap:8px"><i style="width:62px;height:18px;border-radius:9px;background:#e0232f"></i><i style="width:62px;height:18px;border-radius:9px;background:#2563eb"></i></div>
<b style="font-size:76px;line-height:1.1">01</b><b style="font-size:27px;letter-spacing:4px">YUNUS</b></body>`);
await s.screenshot({ path: new URL('res/mipmap-xxxhdpi/simge.png', import.meta.url).pathname });
await b.close();
