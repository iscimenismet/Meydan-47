# Poly Haven (CC0) dokularını indirir: python3 tools/dokular.py
import json, urllib.request, pathlib
def al(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers={'User-Agent': 'yunus01-import/1.0'}), timeout=60).read()
hedef = pathlib.Path('varlik/doku'); hedef.mkdir(parents=True, exist_ok=True)
istek = {'asfalt': 'asphalt_02', 'kaldirim': 'concrete_pavement', 'siva': 'painted_plaster_wall', 'cim': 'aerial_grass_rock', 'beton': 'concrete_floor_02', 'kiremit': 'roof_tiles_14'}
for ad, kimlik in istek.items():
    f = json.loads(al(f'https://api.polyhaven.com/files/{kimlik}'))
    for tur, anahtar in [('renk', 'Diffuse'), ('normal', 'nor_gl')]:
        u = f[anahtar]['1k']['jpg']['url']; (hedef / f'{ad}_{tur}.jpg').write_bytes(al(u)); print(ad, tur, kimlik)
# gökyüzü
for kimlik in ['kloofendal_48d_partly_cloudy_puresky', 'kloppenheim_02_puresky']:
    try:
        f = json.loads(al(f'https://api.polyhaven.com/files/{kimlik}'))
        (hedef / 'gok.hdr').write_bytes(al(f['hdri']['1k']['hdr']['url'])); print('gok', kimlik); break
    except Exception as e: print(kimlik, e)

# web için küçült: varlik/web/
from PIL import Image
w = pathlib.Path('varlik/web'); w.mkdir(exist_ok=True)
for ad, boy, nboy in [('asfalt', 1024, 512), ('kaldirim', 768, 512), ('siva', 512, 512), ('cim', 768, 384), ('beton', 512, 256), ('kiremit', 512, 256)]:
    Image.open(hedef / f'{ad}_renk.jpg').convert('RGB').resize((boy, boy), Image.LANCZOS).save(w / f'{ad}_renk.jpg', quality=76)
    Image.open(hedef / f'{ad}_normal.jpg').convert('RGB').resize((nboy, nboy), Image.LANCZOS).save(w / f'{ad}_normal.jpg', quality=78)
(w / 'gok.hdr').write_bytes((hedef / 'gok.hdr').read_bytes())
