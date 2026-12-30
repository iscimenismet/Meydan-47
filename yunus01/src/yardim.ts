import * as THREE from 'three';
/** Sürücüsü inen iki tekerlekli aracın binicisini gizler (gövde geometrisi yeniden kurulur). */
export function yayaDirek(kok: THREE.Group) {
  for (const o of kok.children) {
    const m = o as THREE.Mesh;
    if (!m.isMesh || !m.geometry.getAttribute('color')) continue;
    const g = m.geometry.clone(), p = g.getAttribute('position') as THREE.BufferAttribute, kes: number[] = [];
    // koltuk üstündeki üçgenleri at
    for (let i = 0; i < p.count; i += 3) if (Math.max(p.getY(i), p.getY(i + 1), p.getY(i + 2)) < 1.12 && !(Math.min(p.getZ(i), p.getZ(i + 1), p.getZ(i + 2)) > -0.35 && p.getY(i) > 0.8 && p.getY(i + 1) > 0.8)) kes.push(i, i + 1, i + 2);
    g.setIndex(kes); m.geometry = g;
  }
}
