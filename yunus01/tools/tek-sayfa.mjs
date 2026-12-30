// dist/ çıktısını tek dosyaya indirir: dist/yunus01.html (statik sunucu gerektirmez).
import { readFileSync, writeFileSync, readdirSync } from 'node:fs';
let h = readFileSync('dist/index.html', 'utf8');
const dosya = (u) => readFileSync('dist/' + u.replace(/^\.\//, ''), 'utf8');
let js = '';
h = h.replace(/<script type="module"[^>]*src="([^"]+)"[^>]*><\/script>/g, (_, u) => { js += dosya(u); return ''; });
h = h.replace(/<link rel="stylesheet"[^>]*href="([^"]+)"[^>]*>/g, (_, u) => `<style>${dosya(u)}</style>`);
h = h.replace('</body>', () => `<script type="module">${js.replaceAll('</script', '<\\/script')}</script></body>`);
writeFileSync('dist/yunus01.html', h);
console.log('dist/yunus01.html', (h.length / 1024 | 0) + ' KB');
