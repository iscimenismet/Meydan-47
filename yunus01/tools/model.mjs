// varlik/yunus-kaynak.glb -> varlik/yunus.glb : konileri atar, ağı sadeleştirir ve sıkıştırır.
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { weld, simplify, prune, dedup, quantize } from '@gltf-transform/functions';
import { MeshoptSimplifier } from 'meshoptimizer';
await MeshoptSimplifier.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const d = await io.read('varlik/yunus-kaynak.glb');
for (const n of d.getRoot().listNodes()) if (n.getName().startsWith('Koni')) n.dispose();
// doku yok: kullanılmayan UV'leri at
for (const m of d.getRoot().listMeshes()) for (const p of m.listPrimitives()) p.setAttribute('TEXCOORD_0', null);
await d.transform(prune(), dedup(), weld(), simplify({ simplifier: MeshoptSimplifier, ratio: 0.35, error: 0.002 }), prune(), quantize());
await io.write('varlik/yunus.glb', d);
let t = 0; for (const m of d.getRoot().listMeshes()) for (const p of m.listPrimitives()) t += p.getIndices().getCount() / 3;
console.log('üçgen', t);
