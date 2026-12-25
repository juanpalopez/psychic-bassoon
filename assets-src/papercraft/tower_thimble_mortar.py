# tower_thimble_mortar.py - The Thimble Mortar: a grey thimble as big as a cannon, hung on two
# pencil stubs between thick card cheeks, that spins on a shirt button and rocks back like a
# seesaw to catch its next paper ball from a matchbox (the owner approved the design and its
# motion as a greybox, 2026-12-25; docs/art/units/thimble-mortar.md).
# Parts: Base (the wooden foot), Head (button, cheeks and loader; turns to aim), Barrel and two
# Balls that share one mesh. Exec'd in towers_hd.py's namespace after tower_spool_guard.py, whose
# `cover` and `block` lay the painted sheet on it.
#
# What a level adds is in the same mesh and hidden by the shader, so it costs no draw call: UV2.x
# holds the code (craft_sheet.gdshader reads it).
TM_ALWAYS, TM_FROM_2, TM_FROM_3, TM_ONLY_2, TM_PUFF, TM_ONLY_1, TM_SHOT = 0, 1, 2, 3, 4, 5, 6
TM_FPS = 24
TM_BUTTON = 0.285                             # the button's underside: the head turns here
TM_AXLE, TM_FORE = 0.80, -0.20                # the axle's height, and how far forward it stands
TM_REST, TM_BACK = 22.0, -55.0                # the barrel's lean from upright: at rest, and to load
TM_BIG = 1.15
TM_BALLS = 0.125, 0.145, 0.165                # the ball's radius at each level; the shader (BALL_SIZE) grows it
TM_WAIT = Vector((-0.08, TM_FORE + 0.70, 1.145))   # where the next ball waits
TM_BOX = TM_WAIT + Vector((0.335, 0, 0.052))    # inside the matchbox
TM_EDGE = 0.62                                # the button's edge, over which the head tips


def tm_part(name):
    p = Part(name)
    p.tier = p.bm.loops.layers.uv.new("UVTier")
    return p


class tm_level:
    """The faces added inside belong to one code (TM_FROM_2 ...)."""
    def __init__(self, p, code):
        self.p, self.code = p, code
    def __enter__(self):
        self.n = len(self.p.bm.faces)
    def __exit__(self, *_):
        self.p.bm.faces.ensure_lookup_table()
        for f in self.p.bm.faces[self.n:]:
            for lp in f.loops:
                lp[self.p.tier].uv = (float(self.code), 0.0)


def tm_turned(p, prof, n, skins, M=None, k=1.0):
    """A profile [(r, z)] turned about z, each band in its own colour. The thimble's dimples are
    laid by hand: a segment is half a dimple, and every other row is moved by one."""
    M = M or Matrix(); per = SHEET["DIMPLES"] * 2; row = 0
    for j in range(len(prof) - 1):
        (r0, z0), (r1, z1) = prof[j], prof[j + 1]
        dimpled = skins[j][0] == "dimples"; row += dimpled
        for i in range(n):
            a0, a1 = TAU * i / n, TAU * (i + 1) / n
            at = lambda r, a, z: M @ Vector((r * k * math.cos(a), r * k * math.sin(a), z * k))
            q = [at(r0, a0, z0), at(r0, a1, z0), at(r1, a1, z1), at(r1, a0, z1)]
            u = ((i + row) % per) / per
            uv = [(u, 0), (u + 1 / per, 0), (u + 1 / per, 1), (u, 1)] if dimpled else None
            if r0 < 1e-6:
                q = [q[0], q[2], q[3]]; uv = uv and [uv[0], uv[2], uv[3]]
            elif r1 < 1e-6:
                q = q[:3]; uv = uv and uv[:3]
            cover(p, q, skins[j], uv)


def tm_board(p, lo, hi, col, M=None, b=0.012, edge=None):
    """A board from corner to corner, its upper edges worn."""
    M = M or Matrix()
    block(p, rect(lo[0], lo[1], hi[0], hi[1]), hi[2] - lo[2], col, b=b, M=M @ Matrix.Translation((0, 0, lo[2])), edge=edge)


def tm_crown(p, w, h, col, M):
    for q in ([(-.5, 0), (0, 0), (0, 1), (-.28, .45)], [(0, 0), (.5, 0), (.28, .45), (0, 1)], [(-.5, 0), (-.28, .45), (-.62, .85)], [(.5, 0), (.62, .85), (.28, .45)]):
        cover(p, [M @ Vector((x * w, y * h, 0)) for x, y in q], col)


def tm_occlude(parts, rays=48, reach=0.55, least=0.42):
    """Darkens each corner by how much of its sky the tower itself shuts out, at rest."""
    from mathutils.bvhtree import BVHTree
    bpy.context.view_layer.update()
    vs, fs = [], []
    for o in parts:
        n = len(vs); vs += [o.matrix_world @ v.co for v in o.data.vertices]
        code = o.data.uv_layers["UVTier"].data
        fs += [[n + i for i in f.vertices] for f in o.data.polygons if code[f.loop_start].uv[0] < 0.5]
    tree = BVHTree.FromPolygons(vs, fs)
    dirs = []
    for i in range(rays):
        z = (i + 0.5) / rays; a = i * 2.399963
        dirs.append(Vector((math.sqrt(1 - z * z) * math.cos(a), math.sqrt(1 - z * z) * math.sin(a), z)))
    for o in parts:
        col = o.data.color_attributes["Col"].data; R3 = o.matrix_world.to_3x3()
        for f in o.data.polygons:
            n = (R3 @ f.normal).normalized(); mid = o.matrix_world @ f.center
            for li in f.loop_indices:
                v = o.matrix_world @ o.data.vertices[o.data.loops[li].vertex_index].co
                v = v.lerp(mid, 0.12) + n * 0.006
                seen = all_ = 0.0
                for d in dirs:
                    w = d.dot(n)
                    if w > 0.05:
                        all_ += w; hit = tree.ray_cast(v, d, reach)[3]
                        seen += w * (1.0 if hit is None else 0.6 * hit / reach)
                k = least + (1 - least) * min(1.15 * seen / all_, 1.0) if all_ else 0.75
                c = col[li].color; col[li].color = (c[0] * k, c[1] * k, c[2] * k, c[3])


def build_thimble_mortar(c, at):
    WOOD, CARD, DARK = ink("wood"), ink("wood2", 0.80), ink("dark", 1.0)
    PAPER, BLUE, RED = ink("paper", 1.0), ink("blue", 0.95), ink("coil", 0.95)
    BONE = ink("paper", 0.66, (0.98, 0.95, 0.84)); PENCIL = ink("paper", 1.0, (1.0, 0.66, 0.16)); GOLD = ink("grey", 1.0, (1.0, 0.72, 0.24))
    DIMPLED, GREY, RIM = ink("dimples", 0.95), ink("grey", 0.74, (1.0, 0.99, 0.95)), ink("grey", 0.94)
    WHITE = ink("grey", 1.0, (1.0, 0.97, 0.89))                                # clean paper: the balls and the puff
    EDGE = ink("paper", 0.86, (1.0, 0.80, 0.55))                               # the pale cut edge of the card

    # ---------------- Base: a low foot of planks ----------------
    b = tm_part("ThimbleMortar_Base")
    for z0, z1, w, col in ((0, 0.12, 0.635, CARD), (0.128, 0.235, 0.61, WOOD)):
        tm_board(b, (-w, -w, z0), (w, w, z1), col)
    for x in (-0.6, 0.6):
        for y in (-0.6, 0.6):
            tm_board(b, (x - 0.13, y - 0.13, 0), (x + 0.13, y + 0.13, 0.12), WOOD, b=0.016)
            tm_board(b, (x - 0.11, y - 0.11, 0.12), (x + 0.11, y + 0.11, 0.272), CARD, b=0.02)
    # the parchment patch with the crown, sewn on the front
    wide, lo, hi, out = 0.185, 0.012, 0.243, -0.652
    cover(b, [(-wide, out, lo), (wide, out, lo), (wide, out, hi), (-wide, out, hi)], ink("patch", 1.0), [(.09, .11), (.91, .11), (.91, .9), (.09, .9)])
    for q in ([(-wide, out, hi), (wide, out, hi), (wide, -0.60, hi), (-wide, -0.60, hi)], [(-wide, -0.60, lo), (-wide, out, lo), (-wide, out, hi), (-wide, -0.60, hi)],
              [(wide, out, lo), (wide, -0.60, lo), (wide, -0.60, hi), (wide, out, hi)]):
        cover(b, q, tone(PAPER, 0.8))
    tm_turned(b, [(0.52, 0.22), (0.52, TM_BUTTON)], 20, [DARK])
    base = rest(b.build(c, at))

    # ---------------- Head: button, cheeks, loader ----------------
    # written in the tower's own space; H brings it to the head's origin
    h = tm_part("ThimbleMortar_Head")
    H = Matrix.Translation((0, 0, -TM_BUTTON)); F = TM_FORE
    tm_turned(h, [(0.40, 0.285), (0.635, 0.285), (0.675, 0.305), (0.675, 0.365), (0.645, 0.39), (0.58, 0.39), (0.555, 0.362), (0.30, 0.362), (0, 0.362)], 22,
              [tone(BONE, 0.6), tone(BONE, 0.8), BONE, tone(BONE, 1.15), tone(BONE, 1.06), tone(BONE, 0.72), BONE, BONE], H)
    for sx in (-0.12, 0.12):
        for sy in (-0.12, 0.12):
            for r, z, col in ((0.066, 0.3645, tone(BONE, 0.72)), (0.052, 0.367, tone(BONE, 0.32))):
                cover(h, [H @ Vector((sx + x, sy + F + y, z)) for x, y in circle(r, 8)], col)
    # a cheek and the post behind it are one thick piece, seen from the side: (y, z)
    arch = [(0.20 * math.cos(math.radians(a)), TM_AXLE + 0.20 * math.sin(math.radians(a))) for a in range(0, 181, 30)]
    side = [(-0.20, 0.362), (0.63, 0.362), (0.775, 0.50), (0.775, 0.93), (0.605, 0.93), (0.605, 0.76), (0.43, 0.585), (0.27, 0.585)] + arch + [(-0.215, 0.60)]
    Y = Matrix(((0, 0, 1, 0), (1, 0, 0, F), (0, 1, 0, 0), (0, 0, 0, 1)))        # (y, z) and the thickness along x
    X = Matrix.Translation((0, F, TM_AXLE)) @ Matrix.Rotation(math.pi / 2, 4, "Y")
    for s in (-1, 1):
        x0 = 0.395 if s > 0 else -0.515
        block(h, side, 0.12, tone(WOOD, 1.0 if s > 0 else 0.94), b=0.016, M=H @ Matrix.Translation((x0, 0, 0)) @ Y, edge=EDGE, under=True)
        for code, col, r in ((TM_ONLY_2, BLUE, 0.216), (TM_FROM_3, GOLD, 0.222)):                # a cap over the cheek
            with tm_level(h, code):
                ring = lambda r, x: [H @ Vector((x, F + r * math.cos(math.radians(a)), TM_AXLE + r * math.sin(math.radians(a)))) for a in range(0, 181, 30)]
                xa, xb = x0 - 0.012, x0 + 0.132
                oa, ob, ia, ib = ring(r, xa), ring(r, xb), ring(r - 0.068, xa), ring(r - 0.068, xb)
                for i in range(6):
                    cover(h, [ob[i], ob[i + 1], oa[i + 1], oa[i]], tone(col, 1.1))
                    cover(h, [ib[i], ib[i + 1], ob[i + 1], ob[i]], tone(col, 0.86)); cover(h, [oa[i], oa[i + 1], ia[i + 1], ia[i]], tone(col, 0.86))
        for k in range(3):                                                      # thread round the cheek
            tm_board(h, (s * 0.455 - 0.072, F - 0.225, 0.47 + 0.038 * k), (s * 0.455 + 0.072, F + 0.285, 0.504 + 0.038 * k), tone(RED, 1.0 if k % 2 else 0.85), H, 0.009)
        for k in range(2):                                                      # and where the beam meets the post
            tm_board(h, (s * 0.455 - 0.07, F + 0.595, 0.80 + 0.04 * k), (s * 0.455 + 0.07, F + 0.785, 0.836 + 0.04 * k), tone(RED, 1.0 if k % 2 else 0.85), H, 0.009)
        a, e = (0.255, 0.60) if s > 0 else (-0.60, -0.255)                      # a pencil stub, cut to the lead
        tm_turned(h, [(0.06, a), (0.06, e)], 6, [PENCIL], H @ X)
        end = 0.60 * s
        cap = [H @ X @ Vector((x, y, end)) for x, y in circle(0.06, 6)]; lead = [H @ X @ Vector((x, y, end + 0.003 * s)) for x, y in circle(0.028, 6)]
        cover(h, cap if s > 0 else cap[::-1], tone(WOOD, 1.2)); cover(h, lead if s > 0 else lead[::-1], DARK)
    tm_board(h, (-0.50, F + 0.625, 0.845), (0.50, F + 0.765, 0.925), CARD, H, 0.014)       # the beam
    tm_board(h, (-0.40, F + 0.65, 0.46), (0.40, F + 0.72, 0.60), CARD, H, 0.014)           # a plank that ties the sides
    # the trough runs across, down from the matchbox to the middle
    T = H @ Matrix.Translation(TM_WAIT) @ Matrix.Rotation(math.radians(-9), 4, "Y"); B = TM_BALLS[2]
    tm_board(h, (-0.18, -0.17, -B - 0.03), (0.24, 0.175, -B), WOOD, T, 0.004)
    for code, r in ((TM_ONLY_1, TM_BALLS[0]), (TM_ONLY_2, TM_BALLS[1])):                    # a smaller ball lies on a thicker floor
        with tm_level(h, code):
            cover(h, [T @ Vector(v) for v in ((-0.18, -0.16, -r), (0.24, -0.16, -r), (0.24, 0.17, -r), (-0.18, 0.17, -r))], WOOD)
    tm_board(h, (-0.18, 0.17, -B - 0.03), (0.24, 0.215, 0.045), WOOD, T, 0.008)
    tm_board(h, (-0.225, -0.17, -B - 0.03), (-0.175, 0.215, 0.025), WOOD, T, 0.008)
    tm_board(h, (-0.18, -0.188, -B - 0.03), (0.24, -0.16, -0.085), PENCIL, T, 0.006)        # a low lip: the ball hops over it
    tm_board(h, (0.14, F + 0.65, 0.915), (0.42, F + 0.755, 0.965), CARD, H, 0.006)
    x0, x1, y0, y1, z0, z1 = 0.19, 0.50, -0.18, 0.18, -B - 0.045, 0.195                  # the matchbox, open to the trough
    P = lambda x, y, z: T @ Vector((x, y, z))
    lid = 0.012
    cover(h, [P(x0, y0 + lid, z1), P(x1 - lid, y0 + lid, z1), P(x1 - lid, y1 - lid, z1), P(x0, y1 - lid, z1)], tone(BLUE, 1.05))
    cover(h, [P(x0, y0, z0), P(x1, y0, z0), P(x1, y0, z1 - lid), P(x0, y0, z1 - lid)], BLUE)
    cover(h, [P(x1, y1, z0), P(x0, y1, z0), P(x0, y1, z1 - lid), P(x1, y1, z1 - lid)], BLUE)
    cover(h, [P(x0, y1, z0), P(x1, y1, z0), P(x1, y0, z0), P(x0, y0, z0)], tone(BLUE, 0.6))
    for q in ([P(x0, y0, z1 - lid), P(x1, y0, z1 - lid), P(x1 - lid, y0 + lid, z1), P(x0, y0 + lid, z1)],
              [P(x1, y1, z1 - lid), P(x0, y1, z1 - lid), P(x0, y1 - lid, z1), P(x1 - lid, y1 - lid, z1)],
              [P(x1, y0, z1 - lid), P(x1, y1, z1 - lid), P(x1 - lid, y1 - lid, z1), P(x1 - lid, y0 + lid, z1)]):
        cover(h, q, tone(PAPER, 0.95))                                                      # worn edges
    cover(h, [P(x1, y0, z0), P(x1, y1, z0), P(x1, y1, z1 - lid), P(x1, y0, z1 - lid)], tone(PAPER, 0.9))      # the drawer's end
    for q in ([P(x0, y0, z0), P(x0, y0, z1), P(x0, y0 + 0.022, z1), P(x0, y0 + 0.022, z0)], [P(x0, y1 - 0.022, z0), P(x0, y1 - 0.022, z1), P(x0, y1, z1), P(x0, y1, z0)],
              [P(x0, y0, z1 - 0.022), P(x0, y0, z1), P(x0, y1, z1), P(x0, y1, z1 - 0.022)]):
        cover(h, q, tone(BLUE, 0.8))
    cover(h, [P(x0 + 0.05, y1, z0), P(x0 + 0.05, y0, z0), P(x0 + 0.05, y0, z1), P(x0 + 0.05, y1, z1)], DARK)
    mid = (x0 + x1) / 2
    tm_crown(h, 0.17, 0.13, PAPER, T @ Matrix.Translation((mid, -0.06, z1 + 0.003)))
    tm_crown(h, 0.17, 0.13, PAPER, T @ Matrix.Translation((mid, y1 + 0.003, -0.055)) @ Matrix.Rotation(math.pi / 2, 4, "X") @ Matrix.Rotation(math.pi, 4, "Y"))
    # the pennant on its post
    tm_board(h, (-0.50, F + 0.655, 0.92), (-0.425, F + 0.73, 1.35), CARD, H, 0.01)
    flag = [(-0.425, 1.15), (-0.265, 1.165), (-0.315, 1.24), (-0.265, 1.315), (-0.425, 1.33)]
    for q in ([flag[0], flag[1], flag[2], flag[4]], [flag[4], flag[2], flag[3]]):
        cover(h, [H @ Vector((x, F + 0.69, z)) for x, z in q], BLUE)
    head = rest(h.build(c, (0, 0, TM_BUTTON), base))

    # ---------------- Barrel: the thimble ----------------
    t = tm_part("ThimbleMortar_Barrel"); S = TM_BIG
    tm_turned(t, [(0, -0.27), (0.075, -0.262), (0.148, -0.23), (0.207, -0.13), (0.230, 0.0), (0.250, 0.13), (0.268, 0.27)], 20,
              [tone(GREY, 0.9), GREY, DIMPLED, DIMPLED, DIMPLED, DIMPLED], k=S)
    tm_turned(t, [(0.262, 0.265), (0.30, 0.275), (0.318, 0.30), (0.318, 0.34), (0.30, 0.365), (0.265, 0.372), (0.24, 0.355)], 20,
              [tone(RIM, 0.7), tone(RIM, 0.85), RIM, tone(RIM, 1.06), tone(RIM, 1.06), tone(RIM, 0.8)], k=S)
    tm_turned(t, [(0.24, 0.356), (0.215, 0.10), (0.17, -0.02), (0, -0.03)], 14, [tone(DARK, 1.3), DARK, tone(DARK, 0.8)], k=S)
    with tm_level(t, TM_FROM_2):
        tm_turned(t, [(0.224, -0.034), (0.241, -0.028), (0.254, 0.056), (0.238, 0.062)], 20, [tone(BLUE, 0.8), BLUE, tone(BLUE, 1.2)], k=S)
    with tm_level(t, TM_FROM_3):                       # a crown laid round the neck, its points down the barrel
        n = 18
        for i in range(n):
            q = [Vector((0.283 * S * math.cos(TAU * j / n), 0.283 * S * math.sin(TAU * j / n), 0.264 * S)) for j in (i, i + 1)]
            for j in (i + 1, i):
                z = 0.255 - (0.095 if j % 2 else 0.035); r = 0.250 + 0.018 * (z - 0.13) / 0.14 + 0.014
                q.append(Vector((r * S * math.cos(TAU * j / n), r * S * math.sin(TAU * j / n), z * S)))
            cover(t, q[::-1], GOLD)
    with tm_level(t, TM_PUFF):                         # torn paper at the mouth; the shader spreads it from the axis
        n = 11
        def star(i):
            i %= 2 * n; far = (0.38 + 0.13 * hash01(i, 1, 2, 9)) if i % 2 else 0.27
            return Vector((far * math.cos(TAU * i / (2 * n)), far * math.sin(TAU * i / (2 * n)), 0.47 + 0.34 * (far - 0.2)))
        for i in range(n):
            cover(t, [Vector((0, 0, 0.45)), star(2 * i), star(2 * i + 1), star(2 * i + 2)], WHITE)
    barrel = t.build(c, (0, F, TM_AXLE - TM_BUTTON), head)
    barrel.rotation_euler = (math.radians(TM_REST), 0, 0)
    rest(barrel)

    # ---------------- Balls: crumpled paper, one mesh for both ----------------
    g = tm_part("ThimbleMortar_BallA")
    n, m = 8, 6
    def skin_of(i, j):
        i %= n; dent = 0.9 + 0.2 * hash01(i, j, 7, 31) if 0 < j < m else 0.95
        r, z = math.sin(math.pi * j / m), -math.cos(math.pi * j / m)
        return Vector((r * math.cos(TAU * i / n), r * math.sin(TAU * i / n), z)) * TM_BALLS[0] * dent
    with tm_level(g, TM_SHOT):
        for j in range(m):
            for i in range(n):
                q = [skin_of(i, j), skin_of(i + 1, j), skin_of(i + 1, j + 1), skin_of(i, j + 1)]
                q = [q[0], q[2], q[3]] if j == 0 else (q[:3] if j == m - 1 else q)
                cover(g, q, tone(WHITE, 0.90 + 0.10 * hash01(i, j, 3, 5)))
    loaded, waiting = tm_pose(TM_LAST)["ThimbleMortar_BallA"], tm_pose(TM_LAST)["ThimbleMortar_BallB"]
    ball_a = g.build(c, loaded[0], head); ball_a.rotation_euler = [math.radians(v) for v in loaded[1]]; rest(ball_a)
    ball_b = bpy.data.objects.new("ThimbleMortar_BallB", ball_a.data); c.objects.link(ball_b)
    ball_b.parent = head; ball_b.location = waiting[0]; rest(ball_b)
    parts = {o.name: o for o in (base, head, barrel, ball_a, ball_b)}
    tm_occlude([base, head, barrel])
    return parts


# ---------------- the clips, as the owner approved them in the greybox ----------------
TM_LAST, TM_IDLE = 21, 96


def tm_keys(k, f):
    if f <= k[0][0]:
        return k[0][1]
    for (a, x), (b, y) in zip(k, k[1:]):
        if f <= b:
            return x + (y - x) * ease((f - a) / (b - a))
    return k[-1][1]


def tm_tip(deg):
    """Where the head's origin goes when it tips over the button's edge: back (deg < 0) or front."""
    p = Vector((0, TM_EDGE if deg < 0 else -TM_EDGE, 0))
    return p - Matrix.Rotation(math.radians(deg), 3, "X") @ p


def tm_inside(lean, slide=0.0):
    return Vector((0, TM_FORE, TM_AXLE)) + Matrix.Rotation(math.radians(lean), 3, "X") @ Vector((0, 0, 0.17 + slide))


def tm_pose(f):
    """Each part's place and turn (degrees) in the head, at frame f of the shot: 0 the ball is gone
    and the kick is at its furthest, 4 to 10 the barrel rocks back, 10 to 13 the ball drops in,
    13 to 21 it swings forward and settles. The two balls change places: A waits and is loaded, B
    was fired and comes out of the matchbox, so the last frame is the rest pose again."""
    K = tm_keys
    lean = K([(0, TM_REST + 16), (1, TM_REST + 16), (3, TM_REST + 11), (4, TM_REST + 12), (10, TM_BACK - 3), (11, TM_BACK), (12, TM_BACK),
              (13, TM_BACK - 3), (14, TM_BACK - 1), (17.5, TM_REST + 7), (19.5, TM_REST - 2.5), (21, TM_REST)], f)
    slide = K([(0, -0.08), (1, -0.08), (3, -0.06), (6, 0)], f)
    tip = K([(0, -5), (1, -5), (3.5, 0), (17, 0), (18, 3), (20, 0)], f)
    inside = tm_inside(lean, slide)
    if f < 10:
        a = TM_WAIT + Vector((0, 0, K([(0, 0), (1, 0), (2.5, 0.05), (4, 0), (5, 0.012), (6, 0)], f)))
    elif f < 13:
        t = (f - 10) / 3
        a = TM_WAIT.lerp(inside, t * t * 0.4 + t * 0.6) + Vector((0, 0, 0.19 * math.sin(math.pi * min(t * 1.15, 1))))
    else:
        a = inside
    out = K([(11.5, 0), (15, 1), (16, 0.93), (17, 1)], f)
    down = Vector((0, 0, TM_BUTTON)); axis = Matrix.Rotation(math.radians(lean), 3, "X") @ Vector((0, 0, slide))
    return {"ThimbleMortar_Head": (tm_tip(tip), (tip, 0, 0)),
            "ThimbleMortar_Barrel": (Vector((0, TM_FORE, TM_AXLE)) - down + axis, (lean, 0, 0)),
            "ThimbleMortar_BallA": (a - down, (-40.0 * min(max(f - 10, 0), 3), 0, 0)),
            "ThimbleMortar_BallB": (TM_BOX.lerp(TM_WAIT, out) - down, (0, 170.0 * (1 - out), 0))}


def tm_idle(f):
    """Four seconds: it breathes, looks left and right for work, then rocks a little and grumbles."""
    K = tm_keys; p = tm_pose(TM_LAST); f %= TM_IDLE
    lean = TM_REST + 1.2 * math.sin(math.tau * f / 48) + K([(0, 0), (62, 0), (66, 6), (70, -7), (74, 3), (78, -1.5), (82, 0)], f)
    look = K([(0, 0), (8, 0), (16, 13), (30, 12), (42, -11), (54, -10), (62, 0)], f)
    hop = K([(66, 0), (68, 0.03), (71, 0), (73, 0.012), (75, 0)], f)
    down = Vector((0, 0, TM_BUTTON))
    p["ThimbleMortar_Head"] = (Vector(), (0, 0, look))
    p["ThimbleMortar_Barrel"] = (p["ThimbleMortar_Barrel"][0], (lean, 0, 0))
    p["ThimbleMortar_BallA"] = (tm_inside(lean) - down, p["ThimbleMortar_BallA"][1])
    p["ThimbleMortar_BallB"] = (TM_WAIT + Vector((0, 0, hop)) - down, (0, 0, 0))
    return p


def anim_thimble_mortar():
    """The clips as offsets from the rest pose, one key a frame, held: the shot on every frame of
    24, the idle on every second one."""
    T = "thimble_mortar"
    CLIPS[T] = [("idle", TM_IDLE, True), ("fire", TM_LAST, False)]
    still = tm_pose(TM_LAST)
    for clip, pose, frames in (("idle", tm_idle, range(0, TM_IDLE, 2)), ("fire", tm_pose, range(TM_LAST + 1))):
        for name in still:
            rl, rr = (Vector(), (0, 0, 0)) if name.endswith("_Head") else still[name]
            keys = []
            for f in frames:
                loc, rot = pose(f)[name]
                keys.append((f, tuple(loc - rl), tuple(a - b for a, b in zip(rot, rr)), None))
            track(T, clip, name, keys)
