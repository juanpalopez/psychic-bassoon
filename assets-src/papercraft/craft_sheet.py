# craft_sheet.py - the sheet of painted materials that the towers are covered with: patches cut
# from the owner's concept art (kept outside this public repo) and laid out in one 512 px map.
#   blender -b --factory-startup -P craft_sheet.py -- <art folder of the Spool Guard's views>
# or, without the art, only the thimble's grey card (python with numpy and pillow):
#   python craft_sheet.py --thimble
# TILES says where each material lies (x, y, width, height in pixels from the top left); the
# models' builders read it to place their faces.
import os, sys

SIZE = 512
TILES = {
    "wood": (0, 0, 368, 100), "blue": (372, 0, 140, 100),
    "wood2": (0, 104, 240, 84), "flutes": (244, 104, 128, 84), "dark": (376, 104, 136, 84),
    "thread": (0, 192, 256, 256), "patch": (260, 192, 252, 190),
    "paper": (260, 386, 252, 62),
    "coil": (0, 194, 256, 28),      # one turn of the thread's tile
    "dimples": (0, 453, 410, 57), "grey": (415, 453, 97, 57),      # the thimble: made here, from the paper
}
# the thread's tile holds this many turns
TURNS = 8
# and the thimble's this many dimples in its one row; it runs on into itself at the sides
DIMPLES = 5


def put_thimble(sheet):
    """Paints the thimble's two tiles into the sheet (rows from the top, 0 to 1): grey card with
    the parchment's own fibre, and a row of dimples pressed into it, dark under their upper lip and
    light on the lower one."""
    import numpy as np
    x, y, w, h = TILES["paper"]
    fibre = sheet[y + 2:y + h - 5, x + 10:x + w - 10].mean(2)
    fibre = np.concatenate([fibre, fibre[::-1]])
    fibre = fibre / fibre.mean()
    for name, grey in (("dimples", (0.63, 0.62, 0.585)), ("grey", (0.82, 0.81, 0.78))):
        x, y, w, h = TILES[name]
        half = np.concatenate([fibre[:h], fibre[:h, ::-1]], 1)       # there and back, so it has no seam
        cloth = half[:, (np.arange(w) * (half.shape[1] / w if name == "dimples" else 1)).astype(int)]
        tile = np.array(grey) * (1 + 1.25 * (cloth - 1))[..., None]
        if name == "dimples":
            v, u = np.mgrid[0:h, 0:w] + 0.5
            pitch = w / DIMPLES; r = 0.29 * pitch
            dx = (u % pitch - pitch / 2) / r; dy = (v - h / 2) / (r * 0.86)
            d = np.hypot(dx, dy)
            pit = np.clip((1.04 - d) / 0.16, 0, 1)
            tile *= (1 - pit * (0.34 - 0.20 * np.clip(dy, -1, 1)))[..., None]
            lip = np.exp(-((d - 1.12) / 0.10) ** 2)
            tile *= (1 + lip * 0.26 * np.clip(dy + 0.15, -0.6, 1))[..., None]
        sheet[y:y + h, x:x + w] = np.clip(tile, 0, 1)


def make(art, out):
    import bpy
    import numpy as np

    def load(name):
        im = bpy.data.images.load(os.path.join(art, name))
        w, h = im.size
        a = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1, :, :3]
        return a

    def fit(a, w, h):
        """Area-resampled to w by h."""
        def axis(a, n):
            m = a.shape[0]
            c = np.concatenate([np.zeros((1,) + a.shape[1:], np.float64), np.cumsum(a, 0, dtype=np.float64)])
            e = np.linspace(0, m, n + 1); i = np.minimum(e.astype(int), m - 1); f = (e - i).reshape((-1,) + (1,) * (a.ndim - 1))
            at = c[i] + (c[i + 1] - c[i]) * f
            return (at[1:] - at[:-1]) * n / m
        return axis(axis(a, h).swapaxes(0, 1), w).swapaxes(0, 1)

    def cut(a, x, y, w, h):
        return a[y:y + h, x:x + w]

    def flat(a, keep=0.25):
        """Without the broad light and shade of the picture, which the game adds itself."""
        rows = a.mean((1, 2), keepdims=True); cols = a.mean((0, 2), keepdims=True); m = a.mean()
        return a * (m / rows) ** (1 - keep) * (m / cols) ** (1 - keep)

    left, back, front, bow = (load(n) for n in
                              ("head_left.png", "base_right.png", "head_front.png", "ballista_head_tier1_v3.png"))
    sheet = np.zeros((SIZE, SIZE, 3))

    def put(name, a):
        x, y, w, h = TILES[name]
        sheet[y:y + h, x:x + w] = fit(a, w, h)

    put("wood", flat(np.rot90(cut(left, 578, 380, 92, 330))))
    put("wood2", flat(cut(left, 395, 218, 215, 78)))
    blue = flat(cut(bow, 500, 1042, 140, 50))
    put("blue", np.concatenate([blue, blue[::-1]]))
    # the thread, from groove to groove
    coil = cut(back, 420, 390, 400, 490)
    rows = coil.mean((1, 2)); smooth = np.convolve(rows, np.ones(9) / 9, "same")
    dips = [i for i in range(12, len(rows) - 12) if smooth[i] == smooth[max(i - 18, 0):i + 19].min()]
    print("grooves", dips)
    coil = coil[dips[0]:dips[TURNS]]
    put("thread", coil * (coil.mean() / coil.mean((0, 2), keepdims=True)))
    put("patch", cut(front, 408, 519, 438, 326))
    put("paper", flat(cut(front, 470, 768, 330, 34)))
    # corrugated card on its cut edge: two liners and the flutes between them
    x, y, w, h = TILES["flutes"]
    v, u = np.mgrid[0:h, 0:w] / np.array([h, w]).reshape(2, 1, 1)
    wave = 0.5 + 0.32 * np.sin(u * 2 * np.pi * 6)
    card = np.array([0.66, 0.45, 0.26]); dark = np.array([0.24, 0.13, 0.07])
    on = (np.abs(v - wave) < 0.09) | (v < 0.12) | (v > 0.88)
    sheet[y:y + h, x:x + w] = np.where(on[..., None], card, dark)
    x, y, w, h = TILES["dark"]
    sheet[y:y + h, x:x + w] = (0.16, 0.09, 0.055)
    put_thimble(sheet)
    # each tile's edge runs on into the gaps, so a smaller mipmap does not darken it
    done = np.zeros((SIZE, SIZE), bool)
    for x, y, w, h in TILES.values():
        done[y:y + h, x:x + w] = True
    while not done.all():
        for step, axis in ((1, 0), (-1, 0), (1, 1), (-1, 1)):
            near = np.roll(done, step, axis) & ~done
            sheet[near] = np.roll(sheet, step, axis)[near]
            done |= near
    im = bpy.data.images.new("sheet", SIZE, SIZE)
    im.pixels = np.dstack([np.clip(sheet, 0, 1), np.ones((SIZE, SIZE))])[::-1].astype(np.float32).ravel()
    im.filepath_raw = out; im.file_format = "PNG"; im.save()


def repaint_thimble(path):
    """Paints only the thimble's tiles, and the gaps round them, into the sheet as it is."""
    import numpy as np
    from PIL import Image
    a = np.asarray(Image.open(path).convert("RGB"), np.float32) / 255
    a = a.copy()
    put_thimble(a)
    y, h = TILES["dimples"][1], TILES["dimples"][3]
    x, w = TILES["grey"][0], TILES["dimples"][2]
    a[y:y + h, w:(w + x) // 2] = a[y:y + h, w - 1:w]; a[y:y + h, (w + x) // 2:x] = a[y:y + h, x:x + 1]
    a[y - 3:y] = a[y:y + 1]; a[y + h:] = a[y + h - 1:y + h]
    Image.fromarray((a * 255 + 0.5).astype(np.uint8)).save(path)


if __name__ == "__main__" and ("--" in sys.argv or "--thimble" in sys.argv):
    here = os.path.dirname(os.path.abspath(__file__))
    target = os.path.join(here, "..", "..", "godot", "assets", "textures", "paper", "craft_sheet.png")
    if "--thimble" in sys.argv:
        repaint_thimble(target)
    else:
        make(sys.argv[sys.argv.index("--") + 1], target)
