"""GLB içindeki gömülü dokuları ayıklar; dokular malzeme adına göre ortak dosyalardan bağlanır."""
import json, struct, sys, glob, os
kaynak, hedef = sys.argv[1], sys.argv[2]
TAKIM = 'asphalt bark cam cement cloth grass gravel mud olive snow'.split()
for f in glob.glob(kaynak + '/**/*.glb', recursive=True):
    if f.endswith('Us.glb'): continue
    d = open(f, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]
    j = json.loads(d[20:20+n]); b = d[28+n:]
    # Ortak takımı olan malzemelerin dokusu ayıklanır; tabela (sign) gibi özgün dokular kalır.
    def resmi(ref): return j['textures'][ref['index']]['source']
    kalan = set()
    for m in j.get('materials', []):
        pb = m.get('pbrMetallicRoughness', {})
        if m.get('name') in TAKIM:
            for k in ('normalTexture', 'occlusionTexture', 'emissiveTexture'): m.pop(k, None)
            pb.pop('baseColorTexture', None); pb.pop('metallicRoughnessTexture', None)
        for ref in [pb.get('baseColorTexture'), pb.get('metallicRoughnessTexture'), m.get('normalTexture'), m.get('occlusionTexture'), m.get('emissiveTexture')]:
            if ref: kalan.add(resmi(ref))
    resim = {im['bufferView'] for i, im in enumerate(j.get('images', [])) if i not in kalan}
    if kalan:
        sira = sorted(kalan)
        doku = [t for t in range(len(j['textures'])) if j['textures'][t]['source'] in kalan]
        for m in j['materials']:
            for ref in [m.get('pbrMetallicRoughness', {}).get('baseColorTexture'), m.get('pbrMetallicRoughness', {}).get('metallicRoughnessTexture'), m.get('normalTexture'), m.get('occlusionTexture'), m.get('emissiveTexture')]:
                if ref: ref['index'] = doku.index(ref['index'])
        j['textures'] = [dict(j['textures'][t], source=sira.index(j['textures'][t]['source'])) for t in doku]
        j['images'] = [j['images'][i] for i in sira]
    else:
        for k in ('images', 'textures', 'samplers'): j.pop(k, None)
    yeni = bytearray(); esle = {}; gorunum = []
    for i, v in enumerate(j['bufferViews']):
        if i in resim: continue
        o = v.get('byteOffset', 0); esle[i] = len(gorunum)
        while len(yeni) % 4: yeni.append(0)
        v = dict(v, byteOffset=len(yeni)); yeni += b[o:o+v['byteLength']]; gorunum.append(v)
    j['bufferViews'] = gorunum
    for im in j.get('images', []): im['bufferView'] = esle[im['bufferView']]
    for a in j['accessors']:
        if 'bufferView' in a: a['bufferView'] = esle[a['bufferView']]
    while len(yeni) % 4: yeni.append(0)
    j['buffers'] = [{'byteLength': len(yeni)}]
    t = json.dumps(j, separators=(',', ':')).encode()
    while len(t) % 4: t += b' '
    c = os.path.join(hedef, os.path.relpath(f, kaynak)); os.makedirs(os.path.dirname(c), exist_ok=True)
    open(c, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28+len(t)+len(yeni)) + struct.pack('<II', len(t), 0x4E4F534A) + t + struct.pack('<II', len(yeni), 0x004E4942) + bytes(yeni))
