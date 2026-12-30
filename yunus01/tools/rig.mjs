// rig.py çıktısından iskeletli ve animasyonlu GLB üretir: node --experimental-strip-types tools/rig.mjs cikti.json
import { readFileSync } from 'node:fs';
import { Document, NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { weld, simplify, prune, dedup } from '@gltf-transform/functions';
import { MeshoptSimplifier } from 'meshoptimizer';
import { klipListesi } from '../src/anim/pozlar.ts';
import { pisir } from '../src/anim/klip.ts';

const veri = JSON.parse(readFileSync(process.argv[2], 'utf8'));
const doc = new Document(), buf = doc.createBuffer(), sahne = doc.createScene('Yunus');
const erisim = (ad, tur, dizi) => doc.createAccessor(ad).setType(tur).setArray(dizi).setBuffer(buf);
const dugum = {}, sira = veri.kemik.map((k) => k[0]);
for (const [ad, ust, p] of veri.kemik) {
  const u = ust && veri.kemik[sira.indexOf(ust)][2];
  dugum[ad] = doc.createNode(ad).setTranslation(u ? p.map((v, i) => v - u[i]) : p);
  if (ust) dugum[ust].addChild(dugum[ad]);
}
const deri = doc.createSkin('iskelet').setSkeleton(dugum.kalca);
const ibm = new Float32Array(sira.length * 16);
veri.kemik.forEach(([ad, , p], i) => { deri.addJoint(dugum[ad]); ibm.set([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -p[0], -p[1], -p[2], 1], i * 16); });
deri.setInverseBindMatrices(erisim('ibm', 'MAT4', ibm));
const ag = doc.createMesh('YunusSurucu');
for (const c of veri.parcalar) {
  const m = doc.createMaterial(c.mat.ad).setBaseColorFactor([...c.mat.renk, 1]).setRoughnessFactor(c.mat.puruz).setMetallicFactor(c.mat.metal);
  ag.addPrimitive(doc.createPrimitive().setMaterial(m)
    .setAttribute('POSITION', erisim('p', 'VEC3', new Float32Array(c.p.flat())))
    .setAttribute('NORMAL', erisim('n', 'VEC3', new Float32Array(c.n.flat())))
    .setAttribute('JOINTS_0', erisim('j', 'VEC4', new Uint8Array(c.j.flat())))
    .setAttribute('WEIGHTS_0', erisim('w', 'VEC4', new Float32Array(c.w.flat())))
    .setIndices(erisim('i', 'SCALAR', c.p.length > 65535 ? new Uint32Array(c.t.flat()) : new Uint16Array(c.t.flat()))));
}
sahne.addChild(doc.createNode('YunusSurucu').setMesh(ag).setSkin(deri)).addChild(dugum.kalca);
await MeshoptSimplifier.ready;
await doc.transform(weld(), simplify({ simplifier: MeshoptSimplifier, ratio: 0.4, error: 0.0012 }), dedup(), prune({ keepAttributes: true, keepLeaves: true }));
// animasyonlar (sadeleştirmeden sonra eklenir)
for (const k of klipListesi()) {
  const klip = pisir(veri.kemik, k.ad, k.sure, k.f, k.dongu && k.sure <= 1 ? 30 : 24), a = doc.createAnimation(k.ad), z = erisim('t', 'SCALAR', new Float32Array(klip.tracks[0].times));
  for (const iz of klip.tracks) {
    const [ad, ozellik] = iz.name.split('.'), deger = new Float32Array(iz.values);
    const dort = ozellik === 'quaternion';
    const s = doc.createAnimationSampler().setInput(z).setOutput(erisim('o', dort ? 'VEC4' : 'VEC3', dort ? Int16Array.from(deger, (v) => Math.round(v * 32767)) : deger));
    if (dort) s.getOutput().setNormalized(true);
    a.addSampler(s).addChannel(doc.createAnimationChannel().setTargetNode(dugum[ad]).setTargetPath(dort ? 'rotation' : 'translation').setSampler(s));
  }
}
await new NodeIO().registerExtensions(ALL_EXTENSIONS).write('varlik/YunusSurucu.glb', doc);
let ucgen = 0; for (const p of ag.listPrimitives()) ucgen += p.getIndices().getCount() / 3;
console.log('üçgen', ucgen, 'kemik', sira.length, 'klip', doc.getRoot().listAnimations().length);
