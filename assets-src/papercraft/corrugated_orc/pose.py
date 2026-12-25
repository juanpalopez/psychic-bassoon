# The attack's left arm only: the forearm turns so that the strapped shield stays upright and
# faces the foe, the shoulder swings only as far as it must to keep clear of the body, the head
# and the eyes. The hold, the right arm, the body, the legs and the timing are not touched.
#   blender -b --factory-startup -P pose.py -- held.glb out.glb before_hold.glb
import bpy, os, sys, math, json, struct
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE); sys.dont_write_bytecode = True
from glb import Glb, apply, mul, inv
import angle, orc_checks
from mathutils import Vector, Matrix, Quaternion
from mathutils.bvhtree import BVHTree
src, dst, ref = sys.argv[sys.argv.index('--')+1:]
angle.reference(ref)
exec(open(os.path.join(HERE, 'pieces.py')).read())
g = Glb(src); pieces = pieces_of(g)
M = lambda m: Matrix(m)
rest = M(g.pose('hit', 0.0)['forearm_L']).to_quaternion()
FRAMES = int(round(g.seconds('attack')*24))
base = [{n: M(m) for n, m in g.pose('attack', f/24).items()} for f in range(FRAMES+1)]
ARM = ('upper_arm_L', 'forearm_L', 'fist_L', 'shield', 'shoulder_plate_L')
OWN = [('upper_arm_L', 'chest'), ('upper_arm_L', 'chest_armour'), ('forearm_L', 'upper_arm_L'), ('fist_L', 'forearm_L'), ('shield', 'fist_L'),
       ('shield', 'forearm_L'), ('shoulder_plate_L', 'chest'), ('shoulder_plate_L', 'chest_armour'), ('shoulder_plate_L', 'upper_arm_L')]
orc_checks.JOINTS = {frozenset((a, b)) for a in pieces for b in pieces if a not in ARM and b not in ARM} | {frozenset(p) for p in OWN}
# the eyes as they sit on the head's front, and where they are looked at from
EYES = [Vector((.182, .785, z)) for z in (-.085, -.045, .045, .085)]
VIEWS = [Vector(v).normalized() for v in ((1, .1, 0), (1, .45, .55), (1, .45, -.55))]
elbow_b = M(g.pose('hit', 0.0)['forearm_L']).inverted()  # unused beyond clarity
def pivot(node):
    return M(inv(g.ibm[g.id[node]])).to_translation()
SHOULDER, ELBOW = pivot('upper_arm_L'), pivot('forearm_L')


def posed(f, w, d):
    """Frame `f` with the forearm `w` of the way to its rest turn and the shoulder swung by `d`
    (degrees: out from the side, forward, about the upright)."""
    D = dict(base[f])
    u0 = D['upper_arm_L']; s = u0 @ SHOULDER
    turn = Matrix.Rotation(math.radians(d[2]), 4, 'Y') @ Matrix.Rotation(math.radians(d[1]), 4, 'Z') @ Matrix.Rotation(math.radians(d[0]), 4, 'X')
    U = Matrix.Translation(s) @ turn @ Matrix.Translation(-s) @ u0
    q0 = D['forearm_L'].to_quaternion(); q1 = rest.copy()
    if q0.dot(q1) < 0: q1.negate()
    q = q0.slerp(q1, w)
    F = Matrix.Translation(U @ ELBOW) @ q.to_matrix().to_4x4() @ Matrix.Translation(-ELBOW)
    D['upper_arm_L'] = U; D['forearm_L'] = D['fist_L'] = D['shield'] = F
    # the shoulder plate rides the arm and takes part of its swing, as it did
    part = Quaternion().slerp(turn.to_quaternion(), .3).to_matrix().to_4x4()
    D['shoulder_plate_L'] = Matrix.Translation(s) @ part @ Matrix.Translation(-s) @ D['shoulder_plate_L']
    return D


def angles(D):
    d = {'forearm_L': [list(r) for r in D['forearm_L']]}
    return angle.angle(angle.turned(d, angle.FACE), [1, 0, 0]), angle.angle(angle.turned(d, angle.TOP), [0, 1, 0])


def covered(D):
    """How many of the eye rays the shield stands in."""
    v = [D['shield'] @ Vector(x) for x in pieces['shield'][0]]
    tree = BVHTree.FromPolygons(v, pieces['shield'][1])
    return sum(tree.ray_cast(D['head'] @ e, way, 2.0)[0] is not None for e in EYES for way in VIEWS)


def depth(D):
    moved = {n: [D[n] @ Vector(x) for x in pieces[n][0]] for n in pieces}
    found = orc_checks.overlaps(pieces, lambda n: moved[n])
    low = min(v.y for n in ARM for v in moved[n])
    return max([0.0, -low] + list(found.values()))


def clear(D): return depth(D) <= .008 and covered(D) == 0


def need(f):
    lo, hi = 0.0, 1.0
    if max(angles(posed(f, 0, (0, 0, 0)))) <= 26: return 0.0
    for _ in range(12):
        m = (lo+hi)/2
        lo, hi = (lo, m) if max(angles(posed(f, m, (0, 0, 0)))) <= 26 else (m, hi)
    return hi


def smooth(t): t = max(0, min(1, t)); return t*t*(3-2*t)


def envelope(need_, spread):
    return [max(need_[h]*smooth(1-abs(f-h)/spread) for h in range(FRAMES+1)) for f in range(FRAMES+1)]


req = [need(f) for f in range(FRAMES+1)]
w = envelope(req, 7); w[0] = w[FRAMES] = 0.0
print('forearm weight', ' '.join('%.2f' % x for x in w))
# the shoulder: the smallest swing that clears, preferred over a large one; out is the left side
GRID = sorted([(a, p, y) for a in (0, 8, 16, 24, 32, 40, 50) for p in (-40, -30, -20, -10, 0, 10, 20, 30, 40, 55) for y in (-30, -15, 0, 15, 30)],
              key=lambda d: (abs(d[0])+abs(d[1])+abs(d[2]), d))
D0 = [(0, 0, 0)]*(FRAMES+1)
SIGN = 1  # turning about +x takes a hanging left arm (at -z) out from the side
want = [None]*(FRAMES+1)
for f in range(FRAMES+1):
    if clear(posed(f, w[f], (0, 0, 0))): want[f] = (0, 0, 0); continue
    # near the last frame's swing first, so that neighbours do not jump
    last = next((want[h] for h in range(f-1, -1, -1) if want[h] and want[h] != (0, 0, 0) and f-h <= 3), None)
    order = GRID if last is None else sorted(GRID, key=lambda d: sum(abs(x-y) for x, y in zip(d, last))*2 + sum(map(abs, d)))
    for d in order:
        if clear(posed(f, w[f], d)): want[f] = d; break
    print('frame', f, 'swing', want[f], 'depth %.3f eyes %d' % (depth(posed(f, w[f], (0, 0, 0))), covered(posed(f, w[f], (0, 0, 0)))), flush=True)
assert all(x is not None for x in want), 'no clear swing: %s' % [f for f, x in enumerate(want) if x is None]
# blend: each channel reaches its need and eases in and out, the two sides kept apart
def blend(values):
    up = envelope([max(0, v) for v in values], 7); down = envelope([max(0, -v) for v in values], 7)
    return [a-b for a, b in zip(up, down)]
swing = list(zip(*[blend([want[f][k] for f in range(FRAMES+1)]) for k in range(3)]))
swing[0] = swing[FRAMES] = (0, 0, 0)
for _ in range(2):  # a light smoothing, kept only where it stays clear
    for f in range(1, FRAMES):
        d = tuple((swing[f-1][k]+2*swing[f][k]+swing[f+1][k])/4 for k in range(3))
        if clear(posed(f, w[f], d)): swing[f] = d
bad = []
for f in range(FRAMES+1):
    if not clear(posed(f, w[f], swing[f])):
        # a blended frame in the way takes the nearest clear swing to it
        for d in sorted(GRID, key=lambda d: sum(abs(x-y) for x, y in zip(d, swing[f]))):
            if clear(posed(f, w[f], d)): swing[f] = d; break
        else: bad.append(f)
print('not clear', bad)
final = [posed(f, w[f], swing[f]) for f in range(FRAMES+1)]
print('swing', ' '.join('%d:%d,%d,%d' % (f, *map(round, swing[f])) for f in range(FRAMES+1)))
print('eyes covered on frames', [f for f in range(FRAMES+1) if covered(final[f])])

# ---- into the GLB: rotation keys of the three bones (and the plate's place), the attack only
j = g.j; blob = bytearray(g.blob)
def put(accessor, data, count):
    while len(blob) % 4: blob.append(0)
    a = j['accessors'][accessor]
    j['bufferViews'].append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': len(data)})
    blob.extend(data); a['bufferView'] = len(j['bufferViews'])-1; a['count'] = count; a.pop('byteOffset', None)
anim = next(a for a in j['animations'] if a['name'] == 'attack')
def local(f, node):
    n = g.id[node]; p = g.parent[n]; name = j['nodes'][p]['name']
    Gp = final[f][name] @ M(inv(g.ibm[p])); G = final[f][node] @ M(inv(g.ibm[n]))
    return Gp.inverted() @ G
for node in ('upper_arm_L', 'forearm_L', 'shoulder_plate_L'):
    for c in anim['channels']:
        if c['target']['node'] != g.id[node]: continue
        s = anim['samplers'][c['sampler']]; times = g.read(s['input'])
        frames = [round(t*24) for t in times]
        if c['target']['path'] == 'rotation':
            keys, last = [], None
            for f in frames:
                q = local(f, node).to_quaternion()
                if last and q.dot(last) < 0: q.negate()
                last = q; keys += [q.x, q.y, q.z, q.w]
            put(s['output'], struct.pack('<%dh' % len(keys), *[round(max(-1, min(1, x))*32767) for x in keys]), len(frames))
        else:
            keys = [x for f in frames for x in local(f, node).to_translation()]
            put(s['output'], struct.pack('<%df' % len(keys), *keys), len(frames))
    print(node, [(c['target']['path'], len(g.read(anim['samplers'][c['sampler']]['input']))) for c in anim['channels'] if c['target']['node'] == g.id[node]])
exec(open(os.path.join(HERE, 'write.py')).read())
