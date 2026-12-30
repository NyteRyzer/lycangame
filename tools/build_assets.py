"""Slice the extra asset packs into game-ready strips.

Usage: python3 tools/build_assets.py <folder the packs were extracted into>

Reads the Effects, Thrust, Fireballs and Renegade brawler packs and writes:
  sprites/fx/<name>.png     horizontal strips of equal-sized effect frames
  sprites/goons/<kind>.png  one row per animation, 32x32 cells, feet on the bottom edge
The frame counts each strip holds are listed in index.html (FX_DEFS, GOON_ANIMS).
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
