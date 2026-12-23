# tower_spool_guard.py - The Spool Guard: a thread spool between two plank discs, propped by
# four card buttresses, carrying a wooden ballista on a shirt button (the owner's art,
# 2026-12-23). Parts: Base (the spool), Head (button, post, stock and bow; turns to aim) and
# Dart (the paper dart and the bowstring: squashed onto the line between the bow's tips it is a
# loosed string, drawn out again it is a loaded one). Exec'd in towers_hd.py's namespace.

SG_TOP = 1.0         # where the button lies
SG_STOCK = 0.47      # the stock's top, above the button's foot
SG_TIP_Y = 0.02      # the line between the bow's tips
SG_BOW_Z = 0.41      # the middle of the bow's height


def ink(c):
    """A hex colour as the exporter wants it: the mesh's byte colours are read as sRGB, so a
    value from `lin` would be darkened twice."""
    return tuple(int(c[i:i + 2], 16) / 255.0 for i in (1, 3, 5)) + (0.0,)


def inset(poly, d):
    """A convex CCW outline drawn in by d."""
    n = len(poly); out = []
    for i in range(n):
        a, b, c = Vector(poly[i - 1]), Vector(poly[i]), Vector(poly[(i + 1) % n])
        u, v = (b - a).normalized(), (c - b).normalized()
        nu, nv = Vector((-u.y, u.x)), Vector((-v.y, v.x))
        out.append(tuple(b + (nu + nv) * (d / max(1.0 + nu.dot(nv), 0.4))))
    return out


def block(p, poly, t, col, b=0.014, M=None, mat="PK_WoodVC", edge_mat=None, under=False, worn=1.22):
    """A convex outline cut from thick card or wood: its upper edges (and the lower ones, with
    `under`) are bevelled and worn pale, which is what reads at the game's distance."""
    M = M or Matrix()
    small = inset(poly, b)
    ring = lambda q, z: [M @ Vector((x, y, z)) for x, y in q]
    n = len(poly); pale = shade(col, worn)
    levels = [(poly, 0.0), (poly, t - b), (small, t)]
    if under:
        levels = [(small, 0.0), (poly, b), (poly, t - b), (small, t)]
    for k in range(len(levels) - 1):
        lo, hi = ring(*levels[k]), ring(*levels[k + 1])
        side = levels[k][0] is poly and levels[k + 1][0] is poly
        run = 0.0
        for i in range(n):
            j = (i + 1) % n
            L = (lo[j] - lo[i]).length
            p.face([lo[i], lo[j], hi[j], hi[i]], shade(col, 0.86) if side else pale,
                   (edge_mat or mat) if side else mat, [(run, 0), (run + L, 0), (run + L, t), (run, t)])
            run += L
    p.face(ring(small, t), col, mat, small)
    if under:
        p.face(list(reversed(ring(small, 0.0))), shade(col, 0.8), mat, list(reversed(small)))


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
        block(p, clean, t, shade(col, (1.0, 0.9, 1.06, 0.94)[k % 4]), M=Matrix.Translation((0, 0, z)))


def build_spool_guard(c, at):
    WOOD = ink("#b9793f"); DARK = ink("#5a351c"); CARD = ink("#a96d38")
    RED = ink("#b81f2b"); RED_D = ink("#7d1220")
    PARCH = ink("#dcc497"); HEM = ink("#c4a878"); STITCH = ink("#8a5a30")
    BLUE = ink("#2f5f9e"); BLUE_L = ink("#5583bd"); BLUE_D = ink("#16304f")
    PAPER = ink("#efe3c8"); TIP = ink("#cf3440"); STRING = ink("#d9a94a")

    # ---------------- Base: the spool ----------------
    b = Part("SpoolGuard_Base")
    # the bottom round: eight blocks in a ring
    R0, R1, H = 0.40, 0.68, 0.15
    for k in range(8):
        a0, a1 = TAU * k / 8 + 0.02, TAU * (k + 1) / 8 - 0.02
        am = (a0 + a1) / 2
        poly = [(R1 * math.cos(a), R1 * math.sin(a)) for a in (a0, am, a1)] + \
               [(R0 * math.cos(a), R0 * math.sin(a)) for a in (a1, a0)]
        block(b, poly, H, shade(WOOD, (1.0, 0.9, 1.05)[k % 3]))
    # the thread: coils one can see, dark between them
    z0, z1, N = 0.12, 0.86, 8
    prof = []
    for k in range(N):
        z = z0 + (z1 - z0) * k / N
        prof += [(0.445, z), (0.49, z + (z1 - z0) / N * 0.5)]
    prof.append((0.445, z1))
    b.lathe(prof, 16, RED, "PK_PaperVC", colf=lambda j, i, a: RED_D if j % 2 == 0 else RED)
    # the parchment patch with the crown, sewn on at the front
    face_r = 0.505
    def on(a, z, out=0.0):
        t = -math.pi / 2 + a
        return Vector(((face_r + out) * math.cos(t), (face_r + out) * math.sin(t), z))
    knots = [-0.62, -0.36, -0.18, 0.0, 0.18, 0.36, 0.62]
    lo, hi = 0.27, 0.73
    for a0, a1 in zip(knots, knots[1:]):
        b.face([on(a0, lo), on(a1, lo), on(a1, hi), on(a0, hi)], PARCH)
        for za, zb in ((lo - 0.03, lo + 0.02), (hi - 0.02, hi + 0.03)):
            b.face([on(a0, za, 0.012), on(a1, za, 0.012), on(a1, zb, 0.012), on(a0, zb, 0.012)], HEM)
    for s in (-1, 1):
        e0, e1 = sorted((s * 0.66, s * 0.56))
        b.face([on(e0, lo - 0.03, 0.012), on(e1, lo - 0.03, 0.012), on(e1, hi + 0.03, 0.012), on(e0, hi + 0.03, 0.012)], HEM)
        edge = [on(s * 0.66, lo - 0.03, 0.012), on(s * 0.66, hi + 0.03, 0.012),
                on(s * 0.66, hi + 0.03, -0.06), on(s * 0.66, lo - 0.03, -0.06)]
        b.face(edge, shade(HEM, 0.7))
        for z in (0.33, 0.5, 0.67):
            e0, e1 = sorted((s * 0.70, s * 0.53))
            b.face([on(e0, z - 0.012, 0.02), on(e1, z - 0.012, 0.02), on(e1, z + 0.012, 0.02), on(e0, z + 0.012, 0.02)], STITCH)
    tops = [0.60, 0.50, 0.66, 0.50, 0.60]
    for k in range(4):
        a0, a1 = knots[k + 1] * 0.98, knots[k + 2] * 0.98
        b.face([on(a0, 0.36, 0.008), on(a1, 0.36, 0.008), on(a1, tops[k + 1], 0.008), on(a0, tops[k], 0.008)], BLUE)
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
        block(b, [(-0.10, 0), (0.10, 0), (0.065, L), (-0.065, L)], 0.10, CARD, M=M, edge_mat="PK_Corrugated")
        T = frame(out * 0.47, -along, out)      # local z is up
        block(b, rect(-0.095, -0.06, 0.095, 0.13), 0.07, WOOD, M=T @ Matrix.Translation((0, 0, 0.81)), b=0.01)
        for x, h in ((-0.085, 0.25), (0.0, 0.33), (0.085, 0.22)):
            block(b, rect(x - 0.04, 0.15 - (0.02 if x else 0), x + 0.04, 0.27), h, WOOD if x else CARD, M=T, b=0.012)
    # the top round
    b.lathe([(0.40, 0.865), (0.66, 0.875)], 20, DARK)
    boards(b, 0.68, 0.875, 0.125, [-0.68, -0.36, -0.10, 0.20, 0.45, 0.68], WOOD)
    b.disc(0.62, 0.975, 16, DARK)
    # small pennants at the sides and the back
    for deg in (0, 90, 180):
        a = math.radians(deg)
        out, along = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
        q = lambda x, z, o: out * (0.625 + o) + along * x + Vector((0, 0, z))
        b.face([q(-0.085, 0.87, 0), q(0.085, 0.87, 0), q(0.085, 0.70, 0.02), q(0, 0.56, 0.03), q(-0.085, 0.70, 0.02)], BLUE)
    base = rest(b.build(c, at))

    # ---------------- Head: button, post, stock, bow ----------------
    h = Part("SpoolGuard_Head")
    h.lathe([(0.44, 0.0), (0.46, 0.02), (0.46, 0.085), (0.435, 0.105), (0.375, 0.105), (0.35, 0.08), (0.0, 0.08)], 20,
            BLUE, colf=lambda j, i, a: (shade(BLUE, 0.8), shade(BLUE, 0.9), BLUE_L, BLUE, shade(BLUE, 0.7), BLUE)[j],
            smooth=False)
    for sx in (-1, 1):
        for sy in (-1, 1):
            M = Matrix.Translation((0.195 * sx, 0.195 * sy, 0))
            h.disc(0.066, 0.083, 10, BLUE_L, M=M)
            h.disc(0.054, 0.086, 10, BLUE_D, M=M)
    block(h, circle(0.185, 10), 0.05, WOOD, M=Matrix.Translation((0, 0, 0.08)))
    block(h, rect(-0.105, -0.105, 0.105, 0.105), 0.22, CARD, M=Matrix.Translation((0, 0, 0.12)))
    # the stock, its blue groove, the butt and the nock block
    TOP = SG_STOCK
    block(h, rect(-0.095, -0.70, 0.095, 0.50), 0.14, WOOD, M=Matrix.Translation((0, 0, TOP - 0.14)), b=0.02, under=True)
    h.face([(-0.014, -0.67, TOP + 0.003), (0.014, -0.67, TOP + 0.003), (0.014, 0.44, TOP + 0.003), (-0.014, 0.44, TOP + 0.003)], BLUE)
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
    pale = shade(WOOD, 1.22)
    # round the section, outside first: (r, z) with the colour and look of the face after it
    sec = [(0.0, zb, shade(WOOD, 0.75), "PK_WoodVC"), (1.0, zb, shade(WOOD, 0.95), "PK_WoodVC"),
           (1.0, zt - e, pale, "PK_WoodVC"), (0.86, zt, WOOD, "PK_WoodVC"),
           (0.14, zt, pale, "PK_WoodVC"), (0.0, zt - e, shade(CARD, 0.9), "PK_Corrugated")]
    for k in range(n):
        t0, t1 = -1 + 2 * k / n, -1 + 2 * (k + 1) / n
        for i in range(len(sec)):
            r0, za, col, mat = sec[i]; r1, zc = sec[(i + 1) % len(sec)][:2]
            q = [(*bow(t0, r0), za), (*bow(t1, r0), za), (*bow(t1, r1), zc), (*bow(t0, r1), zc)]
            h.face(q, col, mat, [(t0 * 0.8, 0), (t1 * 0.8, 0), (t1 * 0.8, 0.1), (t0 * 0.8, 0.1)])
    # the tips: a thicker block with the string's hole
    for s in (-1, 1):
        at_tip = bow(s, 0.5)
        block(h, rect(-0.075, -0.06, 0.075, 0.075), 0.185, CARD, b=0.016,
              M=Matrix.Translation((at_tip.x, at_tip.y, zb - 0.01)))
        h.disc(0.024, 0, 8, DARK, M=Matrix.Translation((at_tip.x, at_tip.y, zb + 0.178)))
    # red thread binding the bow to the stock, turn by turn
    for s in (-1, 1):
        for k in range(4):
            x = s * (0.125 + 0.032 * k)
            y = bow(x / SPAN, 0.5).y
            block(h, rect(-0.0175, -0.075, 0.0175, 0.075), 0.185, RED if k % 2 else shade(RED, 0.8), b=0.012, mat="PK_PaperVC",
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
            tone = shade(cols[k], 1.0 if s > 0 else 0.88)
            d.face(q if s < 0 else list(reversed(q)), tone)
            # the sheet's thickness, down its outer edge
            a0, a1 = Vector(q[1]), Vector(q[2])
            drop = Vector((0, 0, 0.022))
            w = [a0 - drop, a1 - drop, a1, a0]
            d.face(w if s < 0 else list(reversed(w)), shade(cols[k], 0.7))
    tip_x = bow(1, 0.5).x
    for s in (-1, 1):
        d.tube([(s * tip_x, 0, 0), (s * 0.03, back, Z + 0.05)], 0.0125, 5, STRING, caps=False)
    block(d, rect(-0.06, back - 0.01, 0.06, back + 0.09), 0.085, CARD, M=Matrix.Translation((0, 0, Z - 0.01)), b=0.012)
    dart = rest(d.build(c, (0, SG_TIP_Y, SG_BOW_Z + 0.09), head))
    return {"SpoolGuard_Base": base, "SpoolGuard_Head": head, "SpoolGuard_Dart": dart}


def anim_spool_guard():
    T = "spool_guard"
    # it shoots 3 to 4.5 times a second, so a shot is 0.3 s (3.6 frames of 12 a second) and the
    # game blends between these keys (TowerLook.smooth) and hurries the clip at a faster rate
    CLIPS[T] = [("idle", 24, True), ("fire", 3.6, False)]
    track(T, "idle", "SpoolGuard_Head", [(f, None, (0, 0, 11.0 * math.sin(math.tau * f / 24)), None) for f in range(24)])
    track(T, "idle", "SpoolGuard_Dart", [(0, None, None, None)])
    # fire: the string snaps straight (the game draws the dart in flight), the head kicks back,
    # then the string is drawn again with a new dart on it
    track(T, "fire", "SpoolGuard_Dart", [
        (0, None, None, None), (0.4, None, None, (1, 0.06, 1)), (1.2, None, None, (1, 0.06, 1)),
        (2.0, None, None, (1, 0.4, 1)), (2.8, None, None, (1, 0.9, 1)), (3.2, None, None, (1, 1.03, 1)),
        (3.6, None, None, None)])
    track(T, "fire", "SpoolGuard_Head", [
        (0, None, None, None), (0.4, (0, 0.10, 0), (3, 0, 0), None), (1.2, (0, 0.06, 0), (1.5, 0, 0), None),
        (2.4, (0, 0.01, 0), None, None), (3.2, None, None, None)])
