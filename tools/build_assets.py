"""Slice the extra asset packs into game-ready strips.

Usage: python3 tools/build_assets.py <folder the packs were extracted into>

Reads the Effects, Thrust, Fireballs, Renegade brawler, Char_3, Split animations and
Free Fantasy Enemy packs and writes:
  sprites/fx/<name>.png     horizontal strips of equal-sized effect frames
  sprites/goons/<kind>.png  one row per animation, 32x32 cells, feet on the bottom edge
  sprites/npc/<name>.png    the other Survival enemies, one row per animation
The frame counts each strip holds are listed in index.html (FX_DEFS, NPC_TYPES).
"""
import glob, os, sys
from PIL import Image

SRC = sys.argv[1]
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FX = os.path.join(ROOT, 'sprites', 'fx'); os.makedirs(FX, exist_ok=True)
GOONS = os.path.join(ROOT, 'sprites', 'goons'); os.makedirs(GOONS, exist_ok=True)

def find(pattern):
    hits = glob.glob(os.path.join(SRC, '**', pattern), recursive=True)
    if not hits: sys.exit(f'missing {pattern}')
    return hits[0]

def vertical_to_strip(path, fw, fh, out):
    """Effect sheets stack frames top to bottom; lay them out left to right."""
    im = Image.open(path).convert('RGBA')
    n = im.height // fh
    strip = Image.new('RGBA', (fw * n, fh))
    for i in range(n): strip.paste(im.crop((0, i * fh, fw, (i + 1) * fh)), (i * fw, 0))
    strip.save(os.path.join(FX, out)); print(out, n, 'frames', fw, 'x', fh)

vertical_to_strip(find('Effect 1 - Sprite Sheet.png'), 64, 32, 'hit.png')
vertical_to_strip(find('Effect 2 - Sprite Sheet.png'), 64, 32, 'block.png')
vertical_to_strip(find('Effect 3 - Sprite Sheet.png'), 32, 32, 'slash.png')
vertical_to_strip(find('Effect 4 - Sprite Sheet.png'), 32, 32, 'pop.png')
vertical_to_strip(find('Thrusts 1 SpriteSheet.png'), 64, 32, 'thrust.png')

# the pixel-art fireball: 24 frames, six per colour (blue, green, orange, pink)
frames = sorted(glob.glob(os.path.join(SRC, '**', 'FireballPixelart', '*.png'), recursive=True),
                key=lambda s: int(s.rsplit('-', 1)[1][:-4]))
for c, name in enumerate(['blue', 'green', 'orange', 'pink']):
    ims = [Image.open(f).convert('RGBA') for f in frames[c * 6:(c + 1) * 6]]
    w, h = ims[0].size
    strip = Image.new('RGBA', (w * 6, h))
    for i, im in enumerate(ims): strip.paste(im, (i * w, 0))
    strip.save(os.path.join(FX, f'fireball_{name}.png')); print(f'fireball_{name}.png 6 frames', w, 'x', h)

# Renegade brawler -> two goon types (SMS and NES colourings)
ANIMS = [('idle', 'Idle_1_strip4'), ('walk', 'Walk_1_strip4'), ('punch', ['Punch_1', 'Punch_2']), ('kick', ['Kick_1', 'Kick_2']),
         ('hurt', 'Hurt'), ('ko', 'Knock_Out'), ('down', 'Down_Death'), ('getup', ['Get_Up', 'Get_up'])]
def load_frames(prefix, spec):
    names = spec if isinstance(spec, list) else [spec]
    out = []
    for n in names:
        hits = [p for p in glob.glob(os.path.join(SRC, '**', prefix + n + '.png'), recursive=True)]
        if not hits: continue
        im = Image.open(hits[0]).convert('RGBA')
        if n.endswith('_strip4') or n.endswith('_strip2'):
            k = int(n[-1]); fw = im.width // k
            out += [im.crop((i * fw, 0, (i + 1) * fw, im.height)) for i in range(k)]
        else:
            out.append(im)
        if not isinstance(spec, list) or len(out) >= len(names): pass
    return out
for kind, prefix, fallback in [('sms', 'Renegade_', 'NES_Renegade_'), ('nes', 'NES_Renegade_', 'Renegade_')]:
    rows = []
    for name, spec in ANIMS:
        fr = load_frames(prefix, spec) or load_frames(fallback, spec)
        if name == 'getup' and len(fr) > 1: fr = fr[:1]
        rows.append((name, fr))
    sheet = Image.new('RGBA', (32 * max(len(f) for _, f in rows), 32 * len(rows)))
    for r, (name, fr) in enumerate(rows):
        for i, im in enumerate(fr):  # centre each frame in its cell, feet on the bottom edge
            sheet.paste(im, (i * 32 + (32 - im.width) // 2, r * 32 + 32 - im.height))
        print(kind, name, len(fr), 'frames')
    sheet.save(os.path.join(GOONS, f'{kind}.png'))

# ---------------------------------------------------------------- Survival enemy cast
# Each output sheet has one row per animation, all cells the same size; index.html (NPC_TYPES) lists the counts.
NPC = os.path.join(ROOT, 'sprites', 'npc'); os.makedirs(NPC, exist_ok=True)
import numpy as np

def write_rows(rows, cell, out):
    sheet = Image.new('RGBA', (cell * max(len(f) for _, f in rows), cell * len(rows)))
    for r, (name, frames) in enumerate(rows):
        for i, im in enumerate(frames): sheet.paste(im, (i * cell, r * cell))
        print(out, name, len(frames), 'frames')
    sheet.save(os.path.join(NPC, out))

def cells(path, cell):
    im = Image.open(path).convert('RGBA'); a = np.array(im)[..., 3]
    return [im.crop((c * cell, r * cell, (c + 1) * cell, (r + 1) * cell))
            for r in range(im.height // cell) for c in range(im.width // cell)
            if a[r * cell:(r + 1) * cell, c * cell:(c + 1) * cell].any()]

# Hotshot: the spiky-haired fighter (Char_3), frames picked by (row, column) on its 64px grid
c3 = Image.open(find('Char_3.png')).convert('RGBA')
grab = lambda rc: [c3.crop((c * 64, r * 64, c * 64 + 64, r * 64 + 64)) for r, c in rc]
write_rows([('idle', grab([(0, 3), (0, 4), (0, 5), (0, 4)])), ('walk', grab([(0, 6), (0, 7), (0, 8), (0, 9), (0, 10), (0, 11)])),
            ('punch', grab([(2, 3), (2, 0)])), ('kick', grab([(2, 11), (2, 9)])), ('hurt', grab([(1, 0)])), ('ko', grab([(1, 1)])),
            ('down', grab([(1, 2)])), ('getup', grab([(3, 10)]))], 64, 'hotshot.png')

# Bouncer: the 128px parkour template, sampled to keep the sheet small
male = lambda n: cells(find(f'Male_spritesheet_{n}.png'), 128)
write_rows([('idle', male('idle')[::3]), ('walk', male('run')), ('punch', male('punch_quad')[::2]), ('kick', male('kick_high')[::2]),
            ('hurt', male('dodge_back')[:12:2]), ('ko', male('death_1')[::3]), ('getup', male('crouch_to_stand')[::2])], 128, 'bouncer.png')

# the two fantasy monsters already keep one animation per row
for name, out in [('CursedSpirit.png', 'spirit.png'), ('CloudMonster.png', 'cloud.png')]:
    hits = [h for h in glob.glob(os.path.join(SRC, '**', name), recursive=True) if 'With Outlines' in h]
    Image.open(hits[0]).convert('RGBA').save(os.path.join(NPC, out)); print(out, 'copied')

# The parkour template ships in placeholder colours (purple skin, blue shirt, green trousers);
# give the Bouncer real ones, keeping each pixel's shading.
def recolour(path, mapping):
    im = Image.open(path).convert('RGBA'); a = np.array(im).astype(float)
    rgb = a[..., :3] / 255.0
    mx, mn = rgb.max(-1), rgb.min(-1); d = mx - mn + 1e-9
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    hue = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    sat = d / (mx + 1e-9)
    out = a.copy()
    for (lo, hi), col in mapping:
        sel = (a[..., 3] > 0) & (sat > 0.15) & ((hue >= lo) & (hue < hi) if lo < hi else ((hue >= lo) | (hue < hi)))
        shade = (mx[sel] / 0.68)[:, None]  # template colours sit near 68% brightness
        out[..., :3][sel] = np.clip(np.array(col)[None, :] * shade, 0, 255)
    Image.fromarray(out.astype(np.uint8), 'RGBA').save(path)
recolour(os.path.join(NPC, 'bouncer.png'), [((260, 340), (196, 136, 104)), ((190, 260), (44, 44, 52)), ((90, 160), (62, 66, 78)), ((340, 90), (96, 62, 40))])
print('bouncer.png recoloured')
