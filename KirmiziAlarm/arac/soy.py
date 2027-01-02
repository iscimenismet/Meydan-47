"""GLB içindeki gömülü dokuları ayıklar; dokular malzeme adına göre ortak dosyalardan bağlanır."""
import json, struct, sys, glob, os
kaynak, hedef = sys.argv[1], sys.argv[2]
for f in glob.glob(kaynak + '/**/*.glb', recursive=True):
    if f.endswith('Us.glb'): continue
    d = open(f, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]
    j = json.loads(d[20:20+n]); b = d[28+n:]
    resim = {im['bufferView'] for im in j.get('images', [])}
    for m in j.get('materials', []):
        for k in ('normalTexture', 'occlusionTexture', 'emissiveTexture'): m.pop(k, None)
        pb = m.get('pbrMetallicRoughness', {})
        pb.pop('baseColorTexture', None); pb.pop('metallicRoughnessTexture', None)
    for k in ('images', 'textures', 'samplers'): j.pop(k, None)
    yeni = bytearray(); esle = {}; gorunum = []
    for i, v in enumerate(j['bufferViews']):
        if i in resim: continue
        o = v.get('byteOffset', 0); esle[i] = len(gorunum)
        while len(yeni) % 4: yeni.append(0)
        v = dict(v, byteOffset=len(yeni)); yeni += b[o:o+v['byteLength']]; gorunum.append(v)
    j['bufferViews'] = gorunum
    for a in j['accessors']:
        if 'bufferView' in a: a['bufferView'] = esle[a['bufferView']]
    while len(yeni) % 4: yeni.append(0)
    j['buffers'] = [{'byteLength': len(yeni)}]
    t = json.dumps(j, separators=(',', ':')).encode()
    while len(t) % 4: t += b' '
    c = os.path.join(hedef, os.path.relpath(f, kaynak)); os.makedirs(os.path.dirname(c), exist_ok=True)
    open(c, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28+len(t)+len(yeni)) + struct.pack('<II', len(t), 0x4E4F534A) + t + struct.pack('<II', len(yeni), 0x004E4942) + bytes(yeni))
