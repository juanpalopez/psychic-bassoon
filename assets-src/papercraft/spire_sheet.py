# spire_sheet.py - the painted materials of the Prism Spire, cut from its approved reference sheet
# (kept outside this public repo) and laid out in one 512 px map, so that the model wears the
# same card, wood and thread as the picture:
#   python spire_sheet.py <prism-spire-look2-2.png>
# TILES says where each material lies (x, y, width, height in pixels from the top left). Threads
# are neutral: the model tints them.
import os, sys

SIZE = 512
TILES = {
    "blue": (0, 0, 200, 300), "wood": (204, 0, 308, 148), "honey": (204, 152, 308, 120),
    "cream": (204, 276, 150, 130), "patch": (358, 276, 154, 154), "thread": (0, 304, 200, 100),
    "rope": (0, 408, 200, 50), "red": (0, 462, 200, 50), "dark": (204, 434, 150, 78), "plain": (358, 434, 154, 78),
}
# where the pictures of the materials lie on the sheet: left, top, right, bottom
CUTS = {
    "blue": (1420, 682, 1486, 747), "wood": (1212, 662, 1250, 748), "honey": (1214, 602, 1288, 628),
    "cream": (1138, 648, 1168, 690), "thread": (174, 238, 211, 261), "rope": (1420, 646, 1500, 666), "red": (214, 326, 274, 333), "dark": (812, 812, 838, 822),
}
PATCH = [(215.0, 415.5), (215.5, 476.0), (287.0, 471.5), (283.5, 412.0)]     # its corners, from the upper left down and round


def make(art, out):
    import numpy as np
    from PIL import Image, ImageFilter
    pic = Image.open(art).convert("RGB")

    def even(im, soft):
        """Without the broad light and shade of the picture, which the game adds itself."""
        a = np.asarray(im, np.float32)
        broad = np.asarray(im.filter(ImageFilter.GaussianBlur(soft)), np.float32)
        return np.clip(a * a.mean((0, 1)) / np.maximum(broad, 1), 0, 255)

    def fill(a, w, h, zoom):
        """Covers w by h with the piece and its mirror images, so that no seam shows."""
        im = Image.fromarray(a.astype(np.uint8)).resize((round(a.shape[1] * zoom), round(a.shape[0] * zoom)), Image.LANCZOS)
        a = np.asarray(im)
        a = np.concatenate([a, a[:, ::-1]], 1); a = np.concatenate([a, a[::-1]], 0)
        return np.tile(a, (h // a.shape[0] + 1, w // a.shape[1] + 1, 1))[:h, :w]

    def strew(a, w, h, zoom, seed=4):
        """Covers w by h with soft-edged pieces laid at random, for a material without a pattern."""
        im = Image.fromarray(a.astype(np.uint8)).resize((round(a.shape[1] * zoom), round(a.shape[0] * zoom)), Image.LANCZOS)
        a = np.asarray(im, np.float32); ph, pw = a.shape[:2]; rng = np.random.default_rng(seed)
        ramp = lambda n: np.clip(np.minimum(np.arange(n), np.arange(n)[::-1]) / (0.16 * n), 0, 1)
        mask = (ramp(ph)[:, None] * ramp(pw))[..., None]
        big = fill(a, w + 2 * pw, h + 2 * ph, 1.0).astype(np.float32)
        for _ in range(int(9 * w * h / (pw * ph)) + 9):
            y, x = rng.integers(0, h + ph), rng.integers(0, w + pw)
            q = a[::rng.choice((-1, 1)), ::rng.choice((-1, 1))]
            big[y:y + ph, x:x + pw] = big[y:y + ph, x:x + pw] * (1 - mask) + q * mask
        return big[ph:ph + h, pw:pw + w]

    sheet = np.zeros((SIZE, SIZE, 3), np.float32)

    def put(name, a, keep=1.0):
        """Lays a tile down; `keep` below 1 softens its grain, which the game's light makes harder."""
        x, y, w, h = TILES[name]
        if keep < 1.0:
            a = a.astype(np.float32); a = a.mean((0, 1)) + (a - a.mean((0, 1))) * keep
        sheet[y:y + h, x:x + w] = a

    size = lambda name: TILES[name][2:]
    put("blue", strew(even(pic.crop(CUTS["blue"]), 14), *size("blue"), 2.0), 0.5)
    put("wood", strew(even(pic.crop(CUTS["wood"]).rotate(90, expand=True), 14), *size("wood"), 2.0))
    # the grain of the cube's top runs aslant: turned level, and the empty corners cut off
    top = pic.crop((1196, 588, 1300, 640)).rotate(-24, Image.BICUBIC).crop((26, 14, 80, 36))
    put("honey", fill(even(top, 10), *size("honey"), 2.4), 0.65)
    put("cream", strew(even(pic.crop(CUTS["cream"]), 12), *size("cream"), 2.4))
    put("dark", strew(even(pic.crop(CUTS["dark"]), 5), *size("dark"), 3.0))
    put("red", strew(even(pic.crop(CUTS["red"]), 6), *size("red"), 3.0), 0.8)
    grey = np.asarray(pic.crop(CUTS["rope"]).resize(size("rope"), Image.LANCZOS).convert("L"), np.float32)
    grey = grey.mean() + (grey - grey.mean()) * 0.65
    put("rope", np.clip(grey / np.percentile(grey, 90) * 235, 0, 255)[..., None])
    wound = pic.crop(CUTS["thread"]); a = np.asarray(wound.convert("L"), np.float32)
    a = a / a.mean(0, keepdims=True) * a.mean()                               # round bobbin, flat tile
    a = np.asarray(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).resize(size("thread"), Image.LANCZOS), np.float32)
    a = a.mean() + (a - a.mean()) * 1.5
    put("thread", np.clip(a / np.percentile(a, 90) * 235, 0, 255)[..., None])
    w, h = size("patch")
    put("patch", np.asarray(pic.transform((w, h), Image.QUAD, [v for p in PATCH for v in p], Image.BICUBIC), np.float32))
    # bare paper, its grain kept faint: the crystal and the plugs of the bobbins are tinted from it
    x, y, w, h = TILES["cream"]; paper = sheet[y:y + h, x:x + w].mean(2)
    w, h = size("plain"); paper = np.asarray(Image.fromarray(paper.astype(np.uint8)).resize((w, h), Image.LANCZOS), np.float32)
    put("plain", np.clip(228 + (paper - paper.mean()) * 1.3, 0, 255)[..., None])
    # each tile's edge runs on into the gaps, so a smaller mipmap does not darken it
    done = np.zeros((SIZE, SIZE), bool)
    for x, y, w, h in TILES.values():
        done[y:y + h, x:x + w] = True
    while not done.all():
        for step, axis in ((1, 0), (-1, 0), (1, 1), (-1, 1)):
            near = np.roll(done, step, axis) & ~done
            sheet[near] = np.roll(sheet, step, axis)[near]; done |= near
    Image.fromarray((sheet + 0.5).astype(np.uint8)).save(out)


if __name__ == "__main__" and len(sys.argv) > 1:
    here = os.path.dirname(os.path.abspath(__file__))
    make(sys.argv[1], os.path.join(here, "..", "..", "godot", "assets", "textures", "paper", "spire_sheet.png"))
