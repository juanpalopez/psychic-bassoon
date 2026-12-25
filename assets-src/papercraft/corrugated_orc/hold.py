# Fixes only the shield's hold in the game GLB: it rides the left forearm with no keys of its own,
# against the back of the fist, and in the death it is let go once and falls to where it lay before.
# The hold is baked into the shield's vertices. Usage: hold.py in.glb out.glb
import json, struct, sys, math
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
src, dst = sys.argv[1:3]
g = Glb(src); j = g.j
AWAY = 0.14
OUT = 0.04            # out of the fist, along the shield's thickness (model m, of 1.0 height)
RELEASE, LANDS = 2, 6  # die: last frame in the grip, first frame on the ground (24 a second)
rest = g.pose('hit', 0.0)
H = mul(mul(inv(rest['forearm_L']), rest['shield']), [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, -OUT], [0, 0, 0, 1]])
shield, forearm = g.id['shield'], g.id['forearm_L']
assert g.parent[shield] == forearm
middle = [(min(v[i] for v in g.pieces['shield']) + max(v[i] for v in g.pieces['shield']))/2 for i in range(3)]
held = apply(H, middle)


def quat(m):
    t = m[0][0] + m[1][1] + m[2][2]
    if t > 0:
        s = math.sqrt(t+1)*2; return [(m[2][1]-m[1][2])/s, (m[0][2]-m[2][0])/s, (m[1][0]-m[0][1])/s, s/4]
    i = max(range(3), key=lambda k: m[k][k]); a, b = (i+1) % 3, (i+2) % 3
    s = math.sqrt(1+m[i][i]-m[a][a]-m[b][b])*2; q = [0, 0, 0, (m[b][a]-m[a][b])/s]
    q[i] = s/4; q[a] = (m[a][i]+m[i][a])/s; q[b] = (m[b][i]+m[i][b])/s
    return q


def fall(a, b, t):
    """Between two placings, the shield's middle on a straight line and the turn the short way."""
    qa, qb = quat(a), quat(b)
    if sum(x*y for x, y in zip(qa, qb)) < 0: qb = [-x for x in qb]
    q = [x+(y-x)*t for x, y in zip(qa, qb)]
    pa, pb = apply(a, held), apply(b, held)
    m = trs([0, 0, 0], q, [1, 1, 1])
    at = apply(m, held)
    for i in range(3): m[i][3] = pa[i]+(pb[i]-pa[i])*t - at[i]
    return m


die = g.clips['die']
times = die[(shield, 'translation')][0]
assert times == die[(shield, 'rotation')][0]
landed = mul(g.pose('die', LANDS/24)['shield'], inv(H))
keys_t, keys_q = [], []
last = None
for time in times:
    f = round(time*24)
    D = g.pose('die', time)
    if f <= RELEASE: world = D['forearm_L']
    elif f < LANDS:
        u = (f-RELEASE)/(LANDS-RELEASE); let = g.pose('die', RELEASE/24)['forearm_L']
        world = fall(let, landed, u**2)
        # off the knuckles first: a step out of the hand, along the way the shield faces
        for i in range(3): world[i][3] += sum(let[i][k]*-H[k][2] for k in range(3))*AWAY*math.sin(math.pi*u)
    else: world = mul(D['shield'], inv(H))
    parent = mul(D['forearm_L'], inv(g.ibm[forearm]))
    local = mul(inv(parent), mul(world, inv(g.ibm[shield])))
    q = quat(local)
    if last and sum(x*y for x, y in zip(q, last)) < 0: q = [-x for x in q]
    last = q
    keys_t += [local[0][3], local[1][3], local[2][3]]; keys_q += q

blob = bytearray(g.blob)


def put(accessor, data):
    while len(blob) % 4: blob.append(0)
    a = j['accessors'][accessor]
    j['bufferViews'].append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': len(data)})
    blob.extend(data); a['bufferView'] = len(j['bufferViews'])-1; a.pop('byteOffset', None)


for anim in j['animations']:
    if anim['name'] == 'die':
        for c in anim['channels']:
            if c['target']['node'] != shield: continue
            out = anim['samplers'][c['sampler']]['output']
            if c['target']['path'] == 'translation': put(out, struct.pack('<%df' % len(keys_t), *keys_t))
            else: put(out, struct.pack('<%dh' % len(keys_q), *[round(max(-1, min(1, x))*32767) for x in keys_q]))
    else:
        kept, samplers = [], []
        for c in anim['channels']:
            if c['target']['node'] == shield: continue
            samplers.append(anim['samplers'][c['sampler']]); c['sampler'] = len(samplers)-1; kept.append(c)
        anim['channels'], anim['samplers'] = kept, samplers

# the hold, into the shield's vertices and normals
p = j['meshes'][0]['primitives'][0]
skin = j['skins'][0]; slot = skin['joints'].index(shield)
pos = [list(v) for v in g.read(p['attributes']['POSITION'])]; nor = [list(v) for v in g.read(p['attributes']['NORMAL'])]
jo = g.read(p['attributes']['JOINTS_0']); we = g.read(p['attributes']['WEIGHTS_0'])
for i in range(len(pos)):
    if jo[i][max(range(4), key=lambda k: we[i][k])] == slot:
        pos[i] = apply(H, pos[i]); nor[i] = [sum(H[r][k]*nor[i][k] for k in range(3)) for r in range(3)]
for name, values in (('POSITION', pos), ('NORMAL', nor)):
    put(p['attributes'][name], struct.pack('<%df' % (3*len(values)), *[x for v in values for x in v]))
a = j['accessors'][p['attributes']['POSITION']]
a['min'] = [min(v[i] for v in pos) for i in range(3)]; a['max'] = [max(v[i] for v in pos) for i in range(3)]

# drop what nothing uses
used = []
def use(i):
    if i not in used: used.append(i)
    return used.index(i)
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
print('bytes', total, 'shield bind box', [(round(min(v[i] for k, v in enumerate(pos) if jo[k][0] == slot), 3), round(max(v[i] for k, v in enumerate(pos) if jo[k][0] == slot), 3)) for i in range(3)],
      'model y', [round(f(v[1] for v in pos), 3) for f in (min, max)])
