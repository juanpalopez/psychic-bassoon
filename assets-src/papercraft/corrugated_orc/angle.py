# The shield's face against the foe's direction (+x) and its top edge against up, every frame.
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
FACE, TOP = [], []
def reference(path):
    """The shield's face and top edge in the forearm's frame, read off the file before hold.py."""
    r = Glb(path).pose('hit', 0.0); H = mul(inv(r['forearm_L']), r['shield'])
    FACE[:] = [-H[i][2] for i in range(3)]; TOP[:] = [H[i][1] for i in range(3)]
def turned(D, v): return [sum(D['forearm_L'][i][k]*v[k] for k in range(3)) for i in range(3)]
def angle(a, b): return math.degrees(math.acos(max(-1, min(1, sum(x*y for x, y in zip(a, b))/math.dist(a, [0]*3)/math.dist(b, [0]*3)))))
if __name__ == '__main__':
    g = Glb(sys.argv[1]); reference(sys.argv[2])
    for clip in ('walk', 'attack', 'hit', 'die'):
        n = int(round(g.seconds(clip)*24)) if clip != 'die' else 2
        rows = [(angle(turned(g.pose(clip, f/24), FACE), [1, 0, 0]), angle(turned(g.pose(clip, f/24), TOP), [0, 1, 0]), f) for f in range(n+1)]
        print(clip, 'face off the foe: worst %.0f deg at %d' % max((a, f) for a, b, f in rows), '| top off up: worst %.0f deg at %d' % max((b, f) for a, b, f in rows))
        if clip == 'attack': print('  per frame face/top', ' '.join('%d:%.0f/%.0f' % (f, a, b) for a, b, f in rows))
    f = turned(g.pose('hit', 0), FACE); t = turned(g.pose('hit', 0), TOP); print('rest face', [round(x, 2) for x in f], 'top', [round(x, 2) for x in t])
