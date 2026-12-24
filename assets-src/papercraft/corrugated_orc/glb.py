# Reads the game's Orc GLB and gives each piece's motion from its bind pose, D = global * inverse bind.
import json, struct, math
def mul(a, b): return [[sum(a[i][k]*b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]
def inv(m):
    n = 4; a = [list(m[i]) + [1.0 if i == j else 0.0 for j in range(n)] for i in range(n)]
    for c in range(n):
        p = max(range(c, n), key=lambda r: abs(a[r][c])); a[c], a[p] = a[p], a[c]
        a[c] = [x / a[c][c] for x in a[c]]
        for r in range(n):
            if r != c: a[r] = [x - a[r][c]*y for x, y in zip(a[r], a[c])]
    return [row[n:] for row in a]
def apply(m, p): return [sum(m[i][k]*p[k] for k in range(3)) + m[i][3] for i in range(3)]
def trs(t, q, s):
    x, y, z, w = q; l = math.sqrt(x*x+y*y+z*z+w*w); x, y, z, w = x/l, y/l, z/l, w/l
    r = [[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]]
    return [[r[i][0]*s[0], r[i][1]*s[1], r[i][2]*s[2], t[i]] for i in range(3)] + [[0, 0, 0, 1]]
FMT = {5126: 'f', 5122: 'h', 5123: 'H', 5121: 'B', 5125: 'I'}
NORM = {5122: 32767.0, 5123: 65535.0, 5121: 255.0}
WIDTH = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
class Glb:
    def __init__(self, path):
        raw = open(path, 'rb').read(); n = struct.unpack('<I', raw[12:16])[0]
        self.j = j = json.loads(raw[20:20+n]); self.blob = raw[28+n:]
        self.parent = {c: i for i, x in enumerate(j['nodes']) for c in x.get('children', [])}
        self.id = {x['name']: i for i, x in enumerate(j['nodes'])}
        skin = j['skins'][0]; ib = self.read(skin['inverseBindMatrices'])
        self.ibm = {node: [[ib[k][c*4+r] for c in range(4)] for r in range(4)] for k, node in enumerate(skin['joints'])}
        self.clips = {}
        for a in j['animations']:
            ch = {}
            for c in a['channels']:
                s = a['samplers'][c['sampler']]
                ch[(c['target']['node'], c['target']['path'])] = (self.read(s['input']), self.read(s['output']), s.get('interpolation', 'LINEAR'))
            self.clips[a['name']] = ch
        p = j['meshes'][0]['primitives'][0]
        pos = self.read(p['attributes']['POSITION']); jo = self.read(p['attributes']['JOINTS_0']); we = self.read(p['attributes']['WEIGHTS_0'])
        self.pieces = {}
        for v, jj, w in zip(pos, jo, we):
            node = skin['joints'][jj[max(range(4), key=lambda k: w[k])]]
            self.pieces.setdefault(j['nodes'][node]['name'], []).append(list(v))
    def read(self, i):
        a = self.j['accessors'][i]; v = self.j['bufferViews'][a['bufferView']]; w = WIDTH[a['type']]; t = a['componentType']
        at = v.get('byteOffset', 0) + a.get('byteOffset', 0); n = a['count']*w
        d = struct.unpack_from('<%d%s' % (n, FMT[t]), self.blob, at)
        if a.get('normalized'): d = [x / NORM[t] for x in d]
        return [d[k] if w == 1 else d[k:k+w] for k in (range(n) if w == 1 else range(0, n, w))]
    def seconds(self, clip): return max(c[0][-1] for c in self.clips[clip].values())
    def pose(self, clip, time):
        ch = self.clips[clip]; cache = {}
        def sample(node, path, rest):
            if (node, path) not in ch: return rest
            t, out, _ = ch[(node, path)]
            if time <= t[0]: return out[0]
            if time >= t[-1]: return out[-1]
            k = next(i for i in range(1, len(t)) if t[i] >= time); u = (time-t[k-1])/(t[k]-t[k-1]); a, b = out[k-1], out[k]
            if path == 'rotation' and sum(x*y for x, y in zip(a, b)) < 0: b = [-x for x in b]
            return [x+(y-x)*u for x, y in zip(a, b)]
        def world(i):
            if i not in cache:
                n = self.j['nodes'][i]
                m = trs(sample(i, 'translation', n.get('translation', [0, 0, 0])), sample(i, 'rotation', n.get('rotation', [0, 0, 0, 1])), sample(i, 'scale', n.get('scale', [1, 1, 1])))
                cache[i] = mul(world(self.parent[i]), m) if i in self.parent else m
            return cache[i]
        return {n: mul(world(i), self.ibm[i]) for n, i in self.id.items() if i in self.ibm}
