# drop what nothing uses
used = []
def use(i):
    if i not in used: used.append(i)
    return used.index(i)
p = j['meshes'][0]['primitives'][0]; skin = j['skins'][0]
p['attributes'] = {k: use(v) for k, v in p['attributes'].items()}; p['indices'] = use(p['indices'])
skin['inverseBindMatrices'] = use(skin['inverseBindMatrices'])
for anim in j['animations']:
    for s in anim['samplers']: s['input'], s['output'] = use(s['input']), use(s['output'])
out, views, at_of = bytearray(), [], {}
def add(view):
    v = j['bufferViews'][view]; chunk = bytes(blob[v.get('byteOffset', 0):v.get('byteOffset', 0)+v['byteLength']])
    if chunk not in at_of:
        while len(out) % 4: out.append(0)
        at_of[chunk] = len(views); views.append({'buffer': 0, 'byteOffset': len(out), 'byteLength': len(chunk)}); out.extend(chunk)
    return at_of[chunk]
accessors = []
for i in used:
    a = dict(j['accessors'][i]); a['bufferView'] = add(a['bufferView']); accessors.append(a)
for im in j['images']: im['bufferView'] = add(im['bufferView'])
j['accessors'], j['bufferViews'] = accessors, views
while len(out) % 4: out.append(0)
j['buffers'] = [{'byteLength': len(out)}]
text = json.dumps(j, separators=(',', ':')).encode(); text += b' ' * (-len(text) % 4)
total = 28 + len(text) + len(out)
open(dst, 'wb').write(struct.pack('<III', 0x46546C67, 2, total) + struct.pack('<II', len(text), 0x4E4F534A) + text
                      + struct.pack('<II', len(out), 0x004E4942) + bytes(out))
print('bytes', total)
