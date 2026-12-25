import bmesh
def pieces_of(g):
    p = g.j['meshes'][0]['primitives'][0]
    pos = g.read(p['attributes']['POSITION']); idx = g.read(p['indices'])
    skin = g.j['skins'][0]; jo = g.read(p['attributes']['JOINTS_0']); we = g.read(p['attributes']['WEIGHTS_0'])
    name = [g.j['nodes'][skin['joints'][jo[i][max(range(4), key=lambda k: we[i][k])]]]['name'] for i in range(len(pos))]
    faces = {}
    for t in range(0, len(idx), 3): faces.setdefault(name[idx[t]], []).append(idx[t:t+3])
    pieces = {}
    for n, fs in faces.items():
        bm = bmesh.new(); made = {}
        def vert(i):
            key = tuple(round(c, 5) for c in pos[i])
            if key not in made: made[key] = bm.verts.new(pos[i])
            return made[key]
        for f in fs:
            try: bm.faces.new([vert(i) for i in f])
            except ValueError: pass
        bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if len(e.link_faces) == 1], sides=0)
        bm.verts.ensure_lookup_table(); bm.verts.index_update()
        v = [list(x.co) for x in bm.verts]; f = [[x.index for x in q.verts] for q in bm.faces]; bm.free()
        pieces[n] = (v, f, orc_checks.shells([Vector(x) for x in v], f), False)
    return pieces
