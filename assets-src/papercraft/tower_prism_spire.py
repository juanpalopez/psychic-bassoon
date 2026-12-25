# tower_prism_spire.py - The Prism Spire: a folded blue obelisk under a big shirt button that
# turns while it works; bobbins stand in the button's holes and their threads feed a crystal in
# a bud of card petals (the owner approved the sheet on 2026-12-25; docs/art/units/prism-spire.md).
# Parts: Base (foot, body and collar; the only one that casts a shadow), Head (button, post,
# bobbins, threads and petals; turns) and Crystal. Exec'd in towers_hd.py's namespace after
# tower_thimble_mortar.py, whose turned shapes, level codes and baked shade it uses.
PS_FOOT, PS_NECK = 0.61, 0.35                 # the body's radius to its corners, below and above
PS_LOW, PS_HIGH = 0.14, 1.08                  # where the body starts and ends
PS_BUTTON = 1.31                              # the button's underside: the head turns here
PS_TOP = 0.10                                 # the button's top, from here on above the head's origin
PS_RIM, PS_HOLE = 0.41, 0.12                  # where the bobbins stand, and how wide a hole is
PS_BUD = 0.62                                 # the foot of the bud
PS_CRYSTAL = 0.75                             # the crystal's foot at work
PS_SUNK = 0.14                                # how far it sinks asleep
PS_STEPS = 5                                  # the steps of a thread, which light up one after another
PS_HOME = 45.0                                # the head's resting turn: two bobbins before, two behind


def ps_ring(r, z, n, a0=0.0):
    return [Vector((r * math.cos(a0 + TAU * i / n), r * math.sin(a0 + TAU * i / n), z)) for i in range(n)]


with open(os.path.join(HERE, "spire_sheet.py")) as _f:
    PS_SHEET = {"__name__": "sheet"}
    exec(compile(_f.read(), "spire_sheet.py", "exec"), PS_SHEET)


class ps_paint:
    """Covers what is built inside from the Spire's own sheet instead of the towers' shared one."""
    def __enter__(self):
        global SG_DENSITY
        self.was = SHEET["TILES"], SG_DENSITY
        SHEET["TILES"], SG_DENSITY = PS_SHEET["TILES"], 360.0
    def __exit__(self, *_):
        global SG_DENSITY
        SHEET["TILES"], SG_DENSITY = self.was


def ps_round(p, prof, n, skins, M=None, a0=0.0):
    """A profile [(r, z)] turned about z and shaded round. A side is laid once there and back round
    the tile, a flat ring straight across it, so that neither shows a seam."""
    M = M or Matrix(); wide = max(r for r, _ in prof)
    for j in range(len(prof) - 1):
        (r0, z0), (r1, z1) = prof[j], prof[j + 1]; tile, shade_of = skins[j]; _, _, w, h = SHEET["TILES"][tile]
        flat = abs(r1 - r0) > abs(z1 - z0); share = min(abs(z1 - z0) * SG_DENSITY / h, 1.0) if tile != "thread" else 1.0
        low = hash01(j, int(z0 * 991), int(r0 * 983), 5) * (1 - share)
        ku, kv = min(SG_DENSITY / w, 0.49 / wide), min(SG_DENSITY / h, 0.49 / wide)
        for i in range(n):
            q, uv = [], []
            for r, z, k, up in ((r0, z0, i, 0), (r0, z0, i + 1, 0), (r1, z1, i + 1, 1), (r1, z1, i, 1)):
                a = a0 + TAU * k / n; q.append(M @ Vector((r * math.cos(a), r * math.sin(a), z)))
                uv.append((0.5 + r * math.cos(a) * ku, 0.5 + r * math.sin(a) * kv) if flat else (1 - abs(1 - 2 * k / n), low + share * up))
            if r1 < 1e-6:
                q, uv = q[:3], uv[:3]
            p.face(q, (*shade_of, 0.0), "PK_SheetSpire", [on_sheet(tile, u, v) for u, v in uv], True)


def ps_solid(p, sections, col, M=None, caps=(True, True), edge=None):
    """Closed outlines joined one after another, from the lowest up."""
    M = M or Matrix(); s = [[M @ Vector(v) for v in q] for q in sections]; n = len(s[0])
    for k in range(len(s) - 1):
        for i in range(n):
            j = (i + 1) % n
            cover(p, [s[k][i], s[k][j], s[k + 1][j], s[k + 1][i]], edge if edge and k == len(s) - 2 else col)
    if caps[0]:
        cover(p, s[0][::-1], tone(col, 0.7))
    if caps[1]:
        cover(p, s[-1], tone(col, 1.12))


class ps_lit:
    """The faces added inside light up at work: UV2.y holds the code the game's shader reads
    (craft_sheet.gdshader), 2 for the crystal and 3 to 7 for a thread's steps from the bobbin up.
    The exporter turns v over, so it is written as 1 - code."""
    def __init__(self, p, code):
        self.p, self.code = p, code
    def __enter__(self):
        self.n = len(self.p.bm.faces)
    def __exit__(self, *_):
        self.p.bm.faces.ensure_lookup_table()
        for i, f in enumerate(self.p.bm.faces[self.n:]):
            for lp in f.loops:
                lp[self.p.tier].uv[1] = 1.0 - (self.code + (i // 5 % PS_STEPS if self.code == 3 else 0))


def ps_cord(p, a, b, r, col, sides=5):
    """A twisted cord from `a` to `b`, the rope's picture laid along it."""
    a, b = Vector(a), Vector(b); d = b - a; u = d.cross(Vector((0, 0, 1))).normalized(); w = u.cross(d).normalized()
    at = [[a + d * k / PS_STEPS + (u * math.cos(TAU * i / sides) + w * math.sin(TAU * i / sides)) * r for i in range(sides + 1)] for k in range(PS_STEPS + 1)]
    for k in range(PS_STEPS):
        for i in range(sides):
            uv = [(k / PS_STEPS, i / sides), (k / PS_STEPS, (i + 1) / sides), ((k + 1) / PS_STEPS, (i + 1) / sides), ((k + 1) / PS_STEPS, i / sides)]
            p.face([at[k][i], at[k][i + 1], at[k + 1][i + 1], at[k + 1][i]], (*col[1], 0.0), "PK_SheetSpire", [on_sheet("rope", x, y) for x, y in uv], True)


def ps_bobbin(p, M, col, wood):
    """A bobbin on its peg: a wooden disc below and above, the wound thread between."""
    R, r, n = 0.152, 0.122, 14
    ps_round(p, [(R, 0), (R, 0.045), (r, 0.052)], n, [wood, tone(wood, 1.1)], M)
    ps_round(p, [(r - 0.006, 0.05), (r + 0.004, 0.17), (r - 0.006, 0.292)], n, [("thread", col), ("thread", col)], M)
    ps_round(p, [(R, 0.29), (R, 0.33), (R - 0.012, 0.342), (0.075, 0.342)], n, [wood, tone(wood, 1.35), tone(wood, 1.15)], M)
    ps_round(p, [(0.075, 0.338), (0, 0.338)], n, [("plain", tuple(0.75 * c for c in col))], M)


def ps_finish(o):
    """Round where it was turned, sharp at every real edge, and all in the Spire's own sheet."""
    me = o.data; me.set_sharp_from_angle(angle=math.radians(40)); me.materials.clear()
    me.materials.append(bpy.data.materials.get("PK_SheetSpire") or bpy.data.materials.new("PK_SheetSpire"))
    for f in me.polygons:
        f.material_index = 0
    return o


def build_prism_spire(c, at):
    with ps_paint():
        return ps_model(c, at)


def ps_model(c, at):
    K = 1 / 2.0                                                          # the shader lifts the sheet by as much
    WOOD, HONEY, DARK = ink("honey", K, (0.84, 0.89, 0.86)), ink("honey", K, (1.04, 1.10, 1.05)), ink("dark", 0.12)
    BLUE, RED, CREAM, COLLAR = ink("blue", K, (1.60, 1.68, 1.58)), ink("red", K, (0.95, 1.7, 1.5)), ink("cream", 0.6, (1.0, 1.0, 0.92)), ink("dark", K, (0.95, 1.25, 1.7))
    BUTTON, CARD = tone(WOOD, 0.92), WOOD
    THREADS = [(0.17, 0.36, 0.69), (0.68, 0.62, 0.48), (0.13, 0.42, 0.23), (0.78, 0.60, 0.09)]
    CODES = [TM_ALWAYS, TM_FROM_2, TM_ALWAYS, TM_FROM_3]
    EIGHTH = TAU / 8; A0 = EIGHTH / 2; FLAT = math.cos(EIGHTH / 2)

    # ---------------- Base ----------------
    b = tm_part("PrismSpire_Base")
    for i in range(8):                                                   # the foot: eight planks round
        a0, a1 = A0 + EIGHTH * i, A0 + EIGHTH * (i + 1)
        q = lambda r, z: [Vector((r * math.cos(a), r * math.sin(a), z)) for a in (a0, a1)]
        k = (1.0, 0.9, 1.06, 0.94)[i % 4]
        for (r0, z0), (r1, z1), t in (((0.745, 0), (0.745, PS_LOW - 0.02), 0.86), ((0.745, PS_LOW - 0.02), (0.72, PS_LOW), 1.25), ((0.72, PS_LOW), (0.5, PS_LOW), 1.0)):
            lo, hi = q(r0, z0), q(r1, z1)
            cover(b, [lo[0], lo[1], hi[1], hi[0]], tone(WOOD, k * t))
    def wall(z, off=0.0):
        """How far the middle of a side stands out at height z."""
        t = (z - PS_LOW) / (PS_HIGH - PS_LOW)
        return (PS_FOOT + (PS_NECK - PS_FOOT) * t) * FLAT + off
    fold = 0.012                                                         # each side is creased down its middle
    for i in range(8):
        m = EIGHTH * i; worn = 0.05
        def spot(z, x, off=0.0):
            """A point on side i: x along it, from -1 to 1 at the corners."""
            r = wall(z, off + fold * (1 - abs(x))); y = x * wall(z) * math.tan(EIGHTH / 2)
            return Vector((r * math.cos(m) - y * math.sin(m), r * math.sin(m) + y * math.cos(m), z))
        for x0, x1, t in ((-1, -1 + worn, 1.32), (-1 + worn, 0, 1.0), (0, 1 - worn, 0.90), (1 - worn, 1, 1.32)):
            cover(b, [spot(PS_LOW, x0), spot(PS_LOW, x1), spot(PS_HIGH, x1), spot(PS_HIGH, x0)], tone(BLUE, t),
                  [(0.5 + 0.3 * x0, 0), (0.5 + 0.3 * x1, 0), (0.5 + 0.2 * x1, 1), (0.5 + 0.2 * x0, 1)])
        if i % 2 == 0:                                                   # a cream diamond on every second side
            front = i == 6
            z0, zm, z1, w = (0.65, 0.795, 0.94, 0.42) if front else (0.46, 0.69, 0.92, 0.36)
            lo, hi = spot(z0, 0, 0.022), spot(z1, 0, 0.022)
            for s in (-1, 1):
                side, f = spot(zm, s * w, 0.020), spot(zm, s * w, 0.0)
                cover(b, [lo, side, hi] if s > 0 else [lo, hi, side], tone(CREAM, 0.90 if s > 0 else 1.0))
                for e0, e1 in ((lo, side), (side, hi)):
                    g0, g1 = (v - (v - Vector((0, 0, v.z))).normalized() * 0.03 for v in (e0, e1))
                    cover(b, [g0, g1, e1, e0] if s > 0 else [g1, g0, e0, e1], tone(CREAM, 0.6))
    # the parchment patch with the crown, sewn on the front
    lo, hi, w = 0.26, 0.60, 0.17
    P = lambda x, z, off: Vector((x, -wall(z, off), z))
    f = [P(-w, lo, 0.045), P(w, lo, 0.045), P(w, hi, 0.045), P(-w, hi, 0.045)]; back = [P(-w, lo, 0), P(w, lo, 0), P(w, hi, 0), P(-w, hi, 0)]
    cover(b, f, ink("patch", K, (1.2, 1.25, 1.2)), [(0, 0), (1, 0), (1, 1), (0, 1)])
    for i in range(4):
        j = (i + 1) % 4; cover(b, [back[i], back[j], f[j], f[i]], tone(CREAM, 0.72))
    for i in range(4):                                                   # four braces, on the sides between
        m = EIGHTH * (2 * i + 1); X = Matrix.Rotation(m, 4, "Z")
        side = [(0.42, 0.0), (0.78, 0.0), (0.78, 0.27), (0.665, 0.46), (0.42, 0.46)]; g = 0.125; e = 0.018
        low = [(x, -g, z) for x, z in side]; high = [(x, g, z) for x, z in side]
        small = [(0.44, 0.0), (0.78 - e, 0.0), (0.78 - e, 0.262), (0.658, 0.46 - e), (0.44, 0.46 - e)]
        for s in (-1, 1):
            face = [X @ Vector((x, s * g, z)) for x, z in small]
            cover(b, face if s < 0 else face[::-1], tone(CARD, 0.95))
            for i0 in (1, 2, 3):                                         # its worn edges
                q = [X @ Vector((*(small[i0][0], s * g, small[i0][1]),)), X @ Vector((side[i0][0], s * (g - e), side[i0][1])),
                     X @ Vector((side[i0 + 1][0], s * (g - e), side[i0 + 1][1])), X @ Vector((small[i0 + 1][0], s * g, small[i0 + 1][1]))]
                cover(b, q if s < 0 else q[::-1], tone(WOOD, 1.3))
        for i0, t in ((1, 0.86), (2, 1.05), (3, 1.18)):
            (x0, z0), (x1, z1) = side[i0], side[i0 + 1]
            cover(b, [X @ Vector(v) for v in ((x0, -(g - e), z0), (x0, g - e, z0), (x1, g - e, z1), (x1, -(g - e), z1))], tone(WOOD, t))
    # the red ribbon lies flat on the slope and closes the body off right under the collar
    low, high = PS_HIGH - 0.075, PS_HIGH + 0.004; r = lambda z, off: (wall(z) + fold + off) / FLAT
    ring = [(r(low, -0.002), low), (r(low, 0.018), low + 0.004), (r(high, 0.018), high), (r(high, -0.02), high + 0.004)]
    for (r0, z0), (r1, z1), t in zip(ring, ring[1:], (0.6, 1.0, 1.2)):
        lo, hi = ps_ring(r0, z0, 8, A0), ps_ring(r1, z1, 8, A0)
        for i in range(8):
            cover(b, [lo[i], lo[(i + 1) % 8], hi[(i + 1) % 8], hi[i]], tone(RED, t * (1.0, 0.94)[i % 2]), [(0.05, 0.1), (0.95, 0.1), (0.95, 0.9), (0.05, 0.9)])
    ps_round(b, [(r(high, 0.0), PS_HIGH), (0.43, PS_BUTTON)], 8, [COLLAR], a0=A0)
    base = rest(ps_finish(b.build(c, at)))

    # ---------------- Head: from here z counts from the button's underside ----------------
    h = tm_part("PrismSpire_Head"); R = 0.565
    ps_round(h, [(0.30, 0), (R - 0.012, 0), (R, 0.014), (R, PS_TOP - 0.014), (R - 0.014, PS_TOP), (R - 0.07, PS_TOP), (R - 0.076, PS_TOP - 0.008), (0, PS_TOP - 0.008)], 28,
             [tone(BUTTON, 0.6), BUTTON, BUTTON, tone(BUTTON, 1.5), tone(BUTTON, 1.1), tone(BUTTON, 0.7), BUTTON])
    TOP = PS_TOP - 0.008
    for i in range(4):
        a = TAU * i / 4; at_ = Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((PS_RIM, 0, 0))
        for r, z, col in ((PS_HOLE - 0.012, TOP + 0.002, tone(BUTTON, 0.6)), (PS_HOLE - 0.03, TOP + 0.004, DARK)):
            cover(h, [at_ @ Vector((x, y, z)) for x, y in circle(r, 10)], col)
        with tm_level(h, CODES[i]):
            ps_bobbin(h, at_ @ Matrix.Translation((0, 0, TOP)) @ Matrix.Rotation(0.3 * i, 4, "Z"), THREADS[i], HONEY)
        with ps_lit(h, 3), tm_level(h, CODES[i]):
            ps_cord(h, at_ @ Vector((-0.02, 0, TOP + 0.35)), Matrix.Rotation(a, 4, "Z") @ Vector((0.13, 0, PS_BUD + 0.015)), 0.045, ("rope", tuple(1.25 * c / max(1.0, 1.25 * max(THREADS[i])) for c in THREADS[i])))
    # the post, and the collar where the threads end
    sq = lambda r, z: ps_ring(r, z, 8, A0)
    ps_solid(h, [sq(0.165, TOP), sq(0.125, PS_BUD - 0.06)], CARD, caps=(False, False))
    ps_solid(h, [sq(0.15, PS_BUD - 0.075), sq(0.175, PS_BUD - 0.06), sq(0.175, PS_BUD + 0.01), sq(0.15, PS_BUD + 0.03)], tone(WOOD, 1.05))
    for i in range(4):                                                   # the bud: four thick petals, creased
        X = Matrix.Rotation(TAU * (i + 0.5) / 4, 4, "Z"); col = CREAM if i % 2 == 0 else BLUE
        # (out, across, up): the foot, the shoulders and the tip
        o = [(0.10, -0.095, PS_BUD), (0.10, 0.095, PS_BUD), (0.215, 0.21, PS_BUD + 0.27), (0.29, 0.0, PS_BUD + 0.43), (0.215, -0.21, PS_BUD + 0.27)]
        mid = (0.262, 0.0, PS_BUD + 0.25); foot = (0.13, 0.0, PS_BUD); T = 0.034
        out = [X @ Vector(v) for v in o]; inn = [X @ (Vector(v) + Vector((-T, 0, T * 0.45))) for v in o]
        mo, mi, fo, fi = (X @ Vector(mid), X @ (Vector(mid) + Vector((-T, 0, T * 0.45))), X @ Vector(foot), X @ (Vector(foot) + Vector((-T, 0, T * 0.45))))
        for s, t in ((((0, 4), 3), 0.92), (((1, 2), 3), 1.0)):
            (f0, sh), tip = s; left = f0 == 0
            q = [out[f0], fo, mo, out[sh]] if left else [fo, out[f0], out[sh], mo]
            cover(h, q, tone(col, t)); cover(h, [out[sh], mo, out[tip]] if left else [mo, out[sh], out[tip]], tone(col, t * 1.05))
            q = [fi, inn[f0], inn[sh], mi] if left else [inn[f0], fi, mi, inn[sh]]
            cover(h, q, tone(col, t * 0.8)); cover(h, [mi, inn[sh], inn[tip]] if left else [inn[sh], mi, inn[tip]], tone(col, t * 0.86))
        for j, k in ((1, 2), (2, 3), (3, 4), (4, 0)):
            cover(h, [out[j], inn[j], inn[k], out[k]], tone(col, 1.5 if i % 2 else 1.15))
    head = ps_finish(h.build(c, (0, 0, PS_BUTTON), base))
    head.rotation_euler = (0, 0, math.radians(PS_HOME)); rest(head)

    # ---------------- Crystal: six sides, few and large facets ----------------
    g = tm_part("PrismSpire_Crystal")
    prof = [(0.08, 0.0), (0.20, 0.19), (0.19, 0.49), (0.0, 0.73)]; JEWEL = ink("plain", 1.0, (0.25, 0.90, 1.0))
    with ps_lit(g, 2):
        for j in range(3):
            (r0, z0), (r1, z1) = prof[j], prof[j + 1]; lo, hi = ps_ring(r0, z0, 6), ps_ring(r1, z1, 6)
            for i in range(6):
                k = (i + 1) % 6; t = (0.72, 0.9, 1.0)[j] * (1.0, 0.84, 0.94, 0.8, 0.9, 1.0)[i]
                q = [lo[i], lo[k], hi[k], hi[i]] if j < 2 else [lo[i], lo[k], Vector((0, 0, z1))]
                mid = sum(map(Vector, q), Vector()) / len(q)              # its edges catch the light
                small = [Vector(v).lerp(mid, 0.09) for v in q]
                cover(g, small, tone(JEWEL, t))
                for m in range(len(q)):
                    n = (m + 1) % len(q); cover(g, [q[m], q[n], small[n], small[m]], tone(JEWEL, 1.12))
        cover(g, ps_ring(0.08, 0, 6)[::-1], tone(JEWEL, 0.6))
    crystal = rest(ps_finish(g.build(c, (0, 0, PS_CRYSTAL), head)))
    tm_occlude([base, head])
    return {o.name: o for o in (base, head, crystal)}


def anim_prism_spire():
    """No clips: the game turns the head and lifts the crystal itself while the beam holds a foe
    (render/spire_motion.gd)."""
    CLIPS["prism_spire"] = []; ANIMS["prism_spire"] = {}
