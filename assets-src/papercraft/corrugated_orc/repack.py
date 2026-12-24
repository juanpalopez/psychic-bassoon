# Repacks a GLB smaller: rest-pose animation channels go, weights and UVs become normalized
# integers, rotations shorts (all core glTF), the colour map becomes WebP. Usage: repack.py in.glb out.glb map.webp
import json, struct, sys

src, dst, webp = sys.argv[1:4]
raw = open(src, 'rb').read()
n = struct.unpack('<I', raw[12:16])[0]
j = json.loads(raw[20:20 + n])
blob = raw[28 + n:]
SIZE = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
WIDTH = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
CODE = {5121: 'B', 5123: 'H', 5125: 'I', 5126: 'f'}


def view(i):
    v = j['bufferViews'][i]
    assert 'byteStride' not in v
    return blob[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']]


def data(a):
    a = j['accessors'][a]
    at = a.get('byteOffset', 0)
    size = a['count'] * WIDTH[a['type']] * SIZE[a['componentType']]
    return view(a['bufferView'])[at:at + size]


def floats(a):
    d = data(a)
    return struct.unpack('<%df' % (len(d) // 4), d)


new_data = {i: data(i) for i in range(len(j['accessors']))}
rest = {'translation': [0, 0, 0], 'rotation': [0, 0, 0, 1], 'scale': [1, 1, 1]}
dropped = 0
for anim in j['animations']:
    channels, samplers = [], []
    for c in anim['channels']:
        s = anim['samplers'][c['sampler']]
        path = c['target']['path']
        base = j['nodes'][c['target']['node']].get(path, rest[path])
        values = floats(s['output'])
        if all(abs(v - base[k % len(base)]) < 1e-6 for k, v in enumerate(values)):
            dropped += 1
            continue
        c['sampler'] = len(samplers)
        channels.append(c)
        samplers.append(s)
    anim['channels'], anim['samplers'] = channels, samplers

for mesh in j['meshes']:
    for prim in mesh['primitives']:
        for name, i in prim['attributes'].items():
            a = j['accessors'][i]
            if a['componentType'] != 5126 or not name.startswith(('WEIGHTS', 'TEXCOORD')):
                continue
            values = floats(i)
            assert min(values) >= 0.0 and max(values) <= 1.0, name
            if name.startswith('WEIGHTS'):
                out = []
                for k in range(0, len(values), 4):
                    q = [round(v * 255) for v in values[k:k + 4]]
                    q[q.index(max(q))] += 255 - sum(q)
                    out += q
                a['componentType'] = 5121
            else:
                out = [round(v * 65535) for v in values]
                a['componentType'] = 5123
            a['normalized'] = True
            a.pop('min', None)
            a.pop('max', None)
            new_data[i] = struct.pack('<%d%s' % (len(out), CODE[a['componentType']]), *out)

rotations = {s['output'] for a in j['animations'] for c, s in
             ((c, a['samplers'][c['sampler']]) for c in a['channels'])
             if c['target']['path'] == 'rotation'}
for i in rotations:
    a = j['accessors'][i]
    out = [round(max(-1.0, min(1.0, v)) * 32767) for v in floats(i)]
    a['componentType'], a['normalized'] = 5122, True
    a.pop('min', None)
    a.pop('max', None)
    new_data[i] = struct.pack('<%dh' % len(out), *out)

used = []


def use(i):
    if i not in used:
        used.append(i)
    return used.index(i)


for mesh in j['meshes']:
    for prim in mesh['primitives']:
        prim['attributes'] = {k: use(v) for k, v in prim['attributes'].items()}
        prim['indices'] = use(prim['indices'])
for skin in j['skins']:
    skin['inverseBindMatrices'] = use(skin['inverseBindMatrices'])
for anim in j['animations']:
    for s in anim['samplers']:
        s['input'], s['output'] = use(s['input']), use(s['output'])

out, views, at_of = bytearray(), [], {}


def add(chunk, target=None):
    if chunk not in at_of:
        while len(out) % 4:
            out.append(0)
        v = {'buffer': 0, 'byteOffset': len(out), 'byteLength': len(chunk)}
        out.extend(chunk)
        at_of[chunk] = len(views)
        views.append(v)
    return at_of[chunk]


accessors = []
for i in used:
    a = dict(j['accessors'][i])
    a.pop('byteOffset', None)
    a['bufferView'] = add(new_data[i])
    accessors.append(a)
assert len(j['images']) == 1
j['images'] = [{'name': j['images'][0]['name'], 'mimeType': 'image/webp',
                'bufferView': add(open(webp, 'rb').read())}]
for t in j['textures']:
    t['extensions'] = {'EXT_texture_webp': {'source': t.pop('source')}}
for key in ('extensionsUsed', 'extensionsRequired'):
    j[key] = sorted(set(j.get(key, []) + ['EXT_texture_webp']))
j['accessors'], j['bufferViews'] = accessors, views
while len(out) % 4:
    out.append(0)
j['buffers'] = [{'byteLength': len(out)}]
text = json.dumps(j, separators=(',', ':')).encode()
text += b' ' * (-len(text) % 4)
total = 12 + 8 + len(text) + 8 + len(out)
open(dst, 'wb').write(struct.pack('<III', 0x46546C67, 2, total)
                      + struct.pack('<II', len(text), 0x4E4F534A) + text
                      + struct.pack('<II', len(out), 0x004E4942) + bytes(out))
print(total, 'dropped channels', dropped, 'json', len(text))
