# tower_spool_guard.py - The Spool Guard: a thread spool between two plank discs, propped by
# four card buttresses, carrying a wooden ballista on a shirt button (the owner's art,
# 2026-12-23). Parts: Base (the spool), Head (button, post, stock and bow; turns to aim) and
# Dart (the paper dart and the bowstring: squashed onto the line between the bow's tips it is a
# loosed string, drawn out again it is a loaded one). Exec'd in towers_hd.py's namespace.

SG_TOP = 1.0         # where the button lies
SG_STOCK = 0.47      # the stock's top, above the button's foot
SG_TIP_Y = 0.02      # the line between the bow's tips
SG_BOW_Z = 0.41      # the middle of the bow's height


with open(os.path.join(HERE, "craft_sheet.py")) as _f:
    SHEET = {"__name__": "sheet"}
    exec(compile(_f.read(), "craft_sheet.py", "exec"), SHEET)
SG_DENSITY = 320.0   # pixels of the sheet to a metre


def ink(tile, tone=0.82, tint=(1.0, 1.0, 1.0)):
    """What a face is covered with: a tile of the sheet and the tone laid over it."""
    return (tile, tuple(min(tone * t, 1.0) for t in tint))


def tone(col, k):
    return (col[0], tuple(min(c * k, 1.0) for c in col[1]))


def on_sheet(tile, u, v):
    """The texture coordinate at u, v (0 to 1, from the lower left) of a tile."""
    x, y, w, h = SHEET["TILES"][tile]
    e = 2.0
    return ((x + e + (w - 2 * e) * u) / SHEET["SIZE"], 1.0 - (y + h - e - (h - 2 * e) * v) / SHEET["SIZE"])


def cover(p, cos, col, uv=None):
    """Adds a face covered with `col` (from `ink`): at `uv` of its tile, or laid with the grain
    along the face's longest edge, from a place of its own so that no two pieces look cut from
    the same spot."""
    cos = [Vector(c) for c in cos]
    tile, shade_of = col
    if uv is None:
        n = len(cos)
        k = max(range(n), key=lambda i: (cos[(i + 1) % n] - cos[i]).length)
        along = (cos[(k + 1) % n] - cos[k]).normalized()
        normal = sum(((cos[i] - cos[0]).cross(cos[(i + 1) % n] - cos[0]) for i in range(n)), Vector())
        across = normal.normalized().cross(along)
        us = [(c - cos[0]).dot(along) for c in cos]; vs = [(c - cos[0]).dot(across) for c in cos]
        _, _, w, h = SHEET["TILES"][tile]
        uv = []
        for q, size, salt in ((us, w, 1), (vs, h, 2)):
            span = max(max(q) - min(q), 1e-6); share = min(span * SG_DENSITY / size, 1.0)
            at = hash01(int(cos[0].x * 991), int(cos[0].y * 983), int(cos[0].z * 977 + normal.z * 1e4), salt) * (1.0 - share)
            uv.append([at + (x - min(q)) / span * share for x in q])
        uv = list(zip(*uv))
    p.face(cos, (*shade_of, 0.0), "PK_Sheet", [on_sheet(tile, u, v) for u, v in uv])


def inset(poly, d):
    """A convex CCW outline drawn in by d."""
    n = len(poly); out = []
    for i in range(n):
        a, b, c = Vector(poly[i - 1]), Vector(poly[i]), Vector(poly[(i + 1) % n])
        u, v = (b - a).normalized(), (c - b).normalized()
        nu, nv = Vector((-u.y, u.x)), Vector((-v.y, v.x))
        out.append(tuple(b + (nu + nv) * (d / max(1.0 + nu.dot(nv), 0.4))))
    return out


def block(p, poly, t, col, b=0.014, M=None, edge=None, under=False):
    """A convex outline cut from thick card or wood: its upper edges (and the lower ones, with
    `under`) are bevelled and worn pale, which is what reads at the game's distance."""
    M = M or Matrix()
    small = inset(poly, b)
    ring = lambda q, z: [M @ Vector((x, y, z)) for x, y in q]
    n = len(poly)
    levels = [(poly, 0.0), (poly, t - b), (small, t)]
    if under:
        levels = [(small, 0.0), (poly, b), (poly, t - b), (small, t)]
    for k in range(len(levels) - 1):
        lo, hi = ring(*levels[k]), ring(*levels[k + 1])
        side = levels[k][0] is poly and levels[k + 1][0] is poly
        for i in range(n):
            j = (i + 1) % n
            q = [lo[i], lo[j], hi[j], hi[i]]
            if side and edge:
                L = min((lo[j] - lo[i]).length / 0.5, 1.0)
                # the flutes run along the longer way of the edge
                if (hi[i] - lo[i]).length > (lo[j] - lo[i]).length:
                    cover(p, q, edge, [(0, 0), (0, 1), (1, 1), (1, 0)])
                else:
                    cover(p, q, edge, [(0, 0), (L, 0), (L, 1), (0, 1)])
            else:
                cover(p, q, tone(col, 0.84 if side else 1.25))
    cover(p, ring(small, t), col)
    if under:
        cover(p, list(reversed(ring(small, 0.0))), tone(col, 0.7))


def rect(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def boards(p, r, z, t, cuts, col, segs=28):
    """A round of planks: a circle sawn along x at `cuts`, a dark gap between boards."""
    gap = 0.008
    for k in range(len(cuts) - 1):
        x0, x1 = cuts[k] + gap, cuts[k + 1] - gap
        a0, a1 = math.acos(max(min(x1 / r, 1), -1)), math.acos(max(min(x0 / r, 1), -1))
        n = max(2, round(segs * (a1 - a0) / TAU))
        arc = [(r * math.cos(a0 + (a1 - a0) * i / n), r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]
        poly = arc + [(x, -y) for x, y in reversed(arc)]
        clean = [q for i, q in enumerate(poly) if (Vector(q) - Vector(poly[i - 1])).length > 1e-4]
        block(p, clean, t, tone(col, (1.0, 0.9, 1.06, 0.94)[k % 4]), M=Matrix.Translation((0, 0, z)))


def build_spool_guard(c, at):
    WOOD, CARD, DARK = ink("wood"), ink("wood2", 0.78), ink("dark", 1.0)
    THREAD, BLUE, PAPER = ink("thread", 0.95), ink("blue", 0.95), ink("paper", 0.98)
    TAN, TIP, STRING = ink("wood", 1.0), ink("paper", 1.0, (0.95, 0.24, 0.22)), ink("paper", 1.0, (1.0, 0.78, 0.38))
    FLUTES = ink("flutes", 0.95)

    # ---------------- Base: the spool ----------------
    b = Part("SpoolGuard_Base")
    # the bottom round: eight blocks in a ring
    R0, R1, H = 0.40, 0.68, 0.15
    for k in range(8):
        a0, a1 = TAU * k / 8 + 0.02, TAU * (k + 1) / 8 - 0.02
        am = (a0 + a1) / 2
        poly = [(R1 * math.cos(a), R1 * math.sin(a)) for a in (a0, am, a1)] + \
               [(R0 * math.cos(a), R0 * math.sin(a)) for a in (a1, a0)]
        block(b, poly, H, tone(WOOD, (1.0, 0.9, 1.05)[k % 3]))
    # the thread: turns one can see, a turn of the sheet's on each
    z0, z1, N, S = 0.12, 0.86, SHEET["TURNS"], 16
    zs, rs = [], []
    for k in range(N):
        zs += [z0 + (z1 - z0) * k / N, z0 + (z1 - z0) * (k + 0.5) / N]; rs += [0.45, 0.485]
    zs.append(z1); rs.append(0.45)
    for i in range(S):
        a0, a1 = TAU * i / S, TAU * (i + 1) / S
        # there and back along the tile, so that it never shows a seam
        u0, u1 = (abs((x % 8) - 4) / 4.0 for x in (i, i + 1))
        for j in range(2 * N):
            q = [(rs[k] * math.cos(a), rs[k] * math.sin(a), zs[k]) for a, k in ((a0, j), (a1, j), (a1, j + 1), (a0, j + 1))]
            dim = 0.62 if j >= 2 * N - 2 else (0.8 if j >= 2 * N - 4 or j < 2 else 1.0)      # under the top round
            b.face(q, (*tone(THREAD, dim)[1], 0.0), "PK_Sheet",
                   [on_sheet("thread", u, k / (2.0 * N)) for u, k in ((u0, j), (u1, j), (u1, j + 1), (u0, j + 1))], True)
    # the parchment patch with the crown, sewn on at the front
    lo, hi, WIDE, COLS = 0.235, 0.765, 0.66, 6
    def on(t, z, r=0.51):
        a = -math.pi / 2 + WIDE * t
        return Vector((r * math.cos(a), r * math.sin(a), z))
    for k in range(COLS):
        t0, t1 = -1 + 2 * k / COLS, -1 + 2 * (k + 1) / COLS
        cover(b, [on(t0, lo), on(t1, lo), on(t1, hi), on(t0, hi)], ink("patch", 1.0),
              [(k / COLS, 0), ((k + 1) / COLS, 0), ((k + 1) / COLS, 1), (k / COLS, 1)])
        for z in (lo, hi):
            q = [on(t0, z), on(t1, z), on(t1, z, 0.46), on(t0, z, 0.46)]
            cover(b, q if z == hi else list(reversed(q)), tone(PAPER, 0.7))
    for s in (-1, 1):
        q = [on(s, lo), on(s, hi), on(s, hi, 0.46), on(s, lo, 0.46)]
        cover(b, q, tone(PAPER, 0.7))
    # four buttresses of layered card: a leaning beam, a cap under the top round, a stepped foot
    for deg in (35, 145, 215, 325):
        a = math.radians(deg)
        out, along = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
        foot, head = out * 0.60 + Vector((0, 0, 0.13)), out * 0.47 + Vector((0, 0, 0.84))
        up = head - foot
        M = frame(foot, along, up)
        if M.col[2].xyz.dot(out) < 0:
            M = frame(foot, -along, up)
        L = up.length
        block(b, [(-0.10, 0), (0.10, 0), (0.065, L), (-0.065, L)], 0.10, CARD, M=M, edge=FLUTES)
        T = frame(out * 0.47, -along, out)      # local z is up
        block(b, rect(-0.095, -0.06, 0.095, 0.13), 0.07, WOOD, M=T @ Matrix.Translation((0, 0, 0.81)), b=0.01)
        for x, h in ((-0.085, 0.25), (0.0, 0.33), (0.085, 0.22)):
            block(b, rect(x - 0.04, 0.15 - (0.02 if x else 0), x + 0.04, 0.27), h, WOOD if x else CARD, M=T, b=0.012)
    # the top round
    for i in range(20):
        a0, a1 = TAU * i / 20, TAU * (i + 1) / 20
        cover(b, [(r * math.cos(a), r * math.sin(a), 0.872) for r, a in ((0.40, a0), (0.40, a1), (0.66, a1), (0.66, a0))], DARK)
    boards(b, 0.68, 0.875, 0.125, [-0.68, -0.36, -0.10, 0.20, 0.45, 0.68], WOOD)
    cover(b, [(x, y, 0.975) for x, y in circle(0.62, 16)], DARK)
    # small pennants at the sides and the back
    for deg in (0, 90, 180):
        a = math.radians(deg)
        out, along = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
        q = lambda x, z, o: out * (0.625 + o) + along * x + Vector((0, 0, z))
        cover(b, [q(-0.085, 0.87, 0), q(0.085, 0.87, 0), q(0.085, 0.70, 0.02), q(0, 0.56, 0.03), q(-0.085, 0.70, 0.02)], BLUE)
    base = rest(b.build(c, at))

    # ---------------- Head: button, post, stock, bow ----------------
    h = Part("SpoolGuard_Head")
    prof = [(0.44, 0.0), (0.46, 0.02), (0.46, 0.085), (0.435, 0.105), (0.375, 0.105), (0.35, 0.08), (0.0, 0.08)]
    skin = [tone(BLUE, 0.7), tone(BLUE, 0.85), TAN, BLUE, tone(BLUE, 0.6), BLUE]
    for j in range(len(prof) - 1):
        for i in range(20):
            a0, a1 = TAU * i / 20, TAU * (i + 1) / 20
            (r0, za), (r1, zb) = prof[j], prof[j + 1]
            q = [(r0 * math.cos(a0), r0 * math.sin(a0), za), (r0 * math.cos(a1), r0 * math.sin(a1), za)]
            q += [(r1 * math.cos(a1), r1 * math.sin(a1), zb), (r1 * math.cos(a0), r1 * math.sin(a0), zb)] if r1 else [(0, 0, zb)]
            cover(h, q, skin[j])
    for sx in (-1, 1):
        for sy in (-1, 1):
            for r, z, col in ((0.068, 0.083, TAN), (0.056, 0.086, DARK)):
                cover(h, [(0.195 * sx + x, 0.195 * sy + y, z) for x, y in circle(r, 10)], col)
    block(h, circle(0.185, 10), 0.05, WOOD, M=Matrix.Translation((0, 0, 0.08)))
    block(h, rect(-0.105, -0.105, 0.105, 0.105), 0.22, CARD, M=Matrix.Translation((0, 0, 0.12)))
    # the stock, its blue groove, the butt and the nock block
    TOP = SG_STOCK
    block(h, rect(-0.095, -0.70, 0.095, 0.50), 0.14, WOOD, M=Matrix.Translation((0, 0, TOP - 0.14)), b=0.02, under=True)
    cover(h, [(-0.014, -0.67, TOP + 0.003), (0.014, -0.67, TOP + 0.003), (0.014, 0.44, TOP + 0.003), (-0.014, 0.44, TOP + 0.003)], BLUE)
    block(h, rect(-0.12, 0.44, 0.12, 0.60), 0.21, CARD, M=Matrix.Translation((0, 0, TOP - 0.165)), b=0.02, under=True)
    # the bow: a deep strip of layered card, its flutes showing inside the curve
    n = 10; SPAN = 0.72; mid = -0.36
    def bow(t, r):
        """The bow's line at t (-1 to 1), r across it (0 inside, 1 outside)."""
        x = SPAN * math.sin(t * 1.25) / math.sin(1.25)
        y = mid + (SG_TIP_Y - mid) * (1 - math.cos(t * 1.25)) / (1 - math.cos(1.25))
        d = Vector((SPAN * 1.25 * math.cos(t * 1.25) / math.sin(1.25),
                    (SG_TIP_Y - mid) * 1.25 * math.sin(t * 1.25) / (1 - math.cos(1.25)))).normalized()
        thick = 0.115 - 0.02 * abs(t)
        return Vector((x + d.y * thick * (r - 0.5), y - d.x * thick * (r - 0.5)))
    zb, zt, e = SG_BOW_Z - 0.075, SG_BOW_Z + 0.075, 0.016
    # round the section, outside first: (r, z) with the colour and look of the face after it
    sec = [(0.0, zb, tone(WOOD, 0.7)), (1.0, zb, tone(WOOD, 0.92)), (1.0, zt - e, TAN), (0.86, zt, WOOD),
           (0.14, zt, TAN), (0.0, zt - e, FLUTES)]
    for k in range(n):
        t0, t1 = -1 + 2 * k / n, -1 + 2 * (k + 1) / n
        for i in range(len(sec)):
            r0, za, col = sec[i]; r1, zc = sec[(i + 1) % len(sec)][:2]
            q = [(*bow(t0, r0), za), (*bow(t1, r0), za), (*bow(t1, r1), zc), (*bow(t0, r1), zc)]
            if col is FLUTES:
                cover(h, q, col, [((k % 4) / 4, 1), ((k % 4 + 1) / 4, 1), ((k % 4 + 1) / 4, 0), ((k % 4) / 4, 0)])
            else:
                cover(h, q, col)
    # the tips: a thicker block with the string's hole
    for s in (-1, 1):
        at_tip = bow(s, 0.5)
        block(h, rect(-0.075, -0.06, 0.075, 0.075), 0.185, CARD, b=0.016,
              M=Matrix.Translation((at_tip.x, at_tip.y, zb - 0.01)))
        cover(h, [(at_tip.x + x, at_tip.y + y, zb + 0.178) for x, y in circle(0.026, 8)], DARK)
    # red thread binding the bow to the stock, turn by turn
    for s in (-1, 1):
        for k in range(4):
            x = s * (0.125 + 0.032 * k)
            y = bow(x / SPAN, 0.5).y
            block(h, rect(-0.0175, -0.075, 0.0175, 0.075), 0.185, ink("coil", 1.0 if k % 2 else 0.85), b=0.012,
                  M=Matrix.Translation((x, y, SG_BOW_Z - 0.09)))
    head = rest(h.build(c, (0, 0, SG_TOP), base))

    # ---------------- Dart: the paper dart and the string ----------------
    d = Part("SpoolGuard_Dart")
    Z = TOP + 0.012 - (SG_BOW_Z + 0.09)          # the stock's top, seen from the part's origin
    back = 0.17                                  # how far the string is drawn
    # each half of the folded sheet, tail to tip: along the fold, and along the outer edge
    fold = [back - 0.01, -0.14, -0.23, -0.47, -0.70]
    edge = [(0.10, back + 0.01), (0.155, -0.02), (0.135, -0.11), (0.066, -0.40), (0.0, -0.70)]
    cols = [PAPER, BLUE, PAPER, TIP]
    for s in (-1, 1):
        for k in range(4):
            q = [(0, fold[k], Z + 0.03), (s * edge[k][0], edge[k][1], Z + 0.075),
                 (s * edge[k + 1][0], edge[k + 1][1], Z + 0.075 if k < 3 else Z + 0.03), (0, fold[k + 1], Z + 0.03)]
            side = tone(cols[k], 1.0 if s > 0 else 0.86)
            cover(d, q if s < 0 else list(reversed(q)), side)
            # the sheet's thickness, down its outer edge
            a0, a1 = Vector(q[1]), Vector(q[2])
            drop = Vector((0, 0, 0.022))
            w = [a0 - drop, a1 - drop, a1, a0]
            cover(d, w if s < 0 else list(reversed(w)), tone(cols[k], 0.7))
    tip_x = bow(1, 0.5).x
    for s in (-1, 1):
        p0, p1 = (Vector(v) for v in [(s * tip_x, 0, 0), (s * 0.03, back, Z + 0.05)])
        side = (p1 - p0).cross(Vector((0, 0, 1))).normalized() * 0.013; up = Vector((0, 0, 0.022))
        ring = (-side, up, side)
        for i in range(3):
            o0, o1 = ring[i], ring[(i + 1) % 3]
            cover(d, [p0 + o0, p0 + o1, p1 + o1, p1 + o0], STRING)
    block(d, rect(-0.06, back - 0.01, 0.06, back + 0.09), 0.085, CARD, M=Matrix.Translation((0, 0, Z - 0.01)), b=0.012)
    dart = rest(d.build(c, (0, SG_TIP_Y, SG_BOW_Z + 0.09), head))
    return {"SpoolGuard_Base": base, "SpoolGuard_Head": head, "SpoolGuard_Dart": dart}


# towers whose clips blend from key to key, with the frame rate they are keyed at; any other
# tower holds each pose at 12 fps (towers_export.py)
BLENDED_FPS = {"spool_guard": 60}
# towers that hold their poses, at another rate than 12
HELD_FPS = {"thimble_mortar": 24}


def anim_spool_guard():
    T = "spool_guard"
    # it shoots 3 to 4.5 times a second, so a shot is 0.2 s and the game blends between these keys
    # (TowerLook.smooth). They are frames of 60 a second (BLENDED_FPS): the exporter keeps whole frames only
    CLIPS[T] = [("idle", 120, True), ("fire", 12, False)]
    track(T, "idle", "SpoolGuard_Head", [(f * 5, None, (0, 0, 11.0 * math.sin(math.tau * f / 24)), None) for f in range(24)])
    track(T, "idle", "SpoolGuard_Dart", [(0, None, None, None)])
    # fire: the string snaps straight (the game draws the dart in flight), the head kicks back,
    # then the string is drawn again with a new dart on it
    track(T, "fire", "SpoolGuard_Dart", [
        (0, None, None, None), (1, None, None, (1, 0.06, 1)), (4, None, None, (1, 0.06, 1)),
        (7, None, None, (1, 0.4, 1)), (9, None, None, (1, 0.9, 1)), (11, None, None, (1, 1.03, 1)),
        (12, None, None, None)])
    track(T, "fire", "SpoolGuard_Head", [
        (0, None, None, None), (1, (0, 0.10, 0), (3, 0, 0), None), (4, (0, 0.06, 0), (1.5, 0, 0), None),
        (8, (0, 0.01, 0), None, None), (11, None, None, None), (12, None, None, None)])
