"""GLB'lerdeki gömülü dokuları içeriğe göre tek kopyaya indirir (dış dosya bağlantısı).
Kullanım: python3 -I arac/paketle.py <KA3> <hedef> dosya1.glb dosya2.glb ..."""
import json, struct, sys, os, hashlib
kaynak, hedef, dosyalar = sys.argv[1], sys.argv[2], sys.argv[3:]
os.makedirs(os.path.join(hedef, 'doku'), exist_ok=True)
for f in dosyalar:
    d = open(os.path.join(kaynak, f), 'rb').read(); n = struct.unpack('<I', d[12:16])[0]
    j = json.loads(d[20:20+n]); b = d[28+n:]
    resim = set()
    cikti = os.path.join(hedef, f); os.makedirs(os.path.dirname(cikti), exist_ok=True)
    for im in j.get('images', []):
        v = j['bufferViews'][im['bufferView']]; o = v.get('byteOffset', 0); x = b[o:o+v['byteLength']]
        resim.add(im['bufferView'])
        ad = hashlib.md5(x).hexdigest()[:10] + ('.png' if im.get('mimeType') == 'image/png' else '.jpg')
        open(os.path.join(hedef, 'doku', ad), 'wb').write(x)
        im.clear(); im['uri'] = os.path.relpath(os.path.join(hedef, 'doku', ad), os.path.dirname(cikti))
    yeni = bytearray(); esle = {}; gorunum = []
    for i, v in enumerate(j['bufferViews']):
        if i in resim: continue
        o = v.get('byteOffset', 0); esle[i] = len(gorunum)
        while len(yeni) % 4: yeni.append(0)
        gorunum.append(dict(v, byteOffset=len(yeni))); yeni += b[o:o+v['byteLength']]
    j['bufferViews'] = gorunum
    for a in j['accessors']:
        if 'bufferView' in a: a['bufferView'] = esle[a['bufferView']]
    while len(yeni) % 4: yeni.append(0)
    j['buffers'] = [{'byteLength': len(yeni)}]
    t = json.dumps(j, separators=(',', ':')).encode()
    while len(t) % 4: t += b' '
    open(cikti, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28+len(t)+len(yeni)) + struct.pack('<II', len(t), 0x4E4F534A) + t + struct.pack('<II', len(yeni), 0x004E4942) + bytes(yeni))
