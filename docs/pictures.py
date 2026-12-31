"""Cuts the menu out of the screenshots of pictures.sh, with transparent corners. usage: pictures.py SHOTS"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw
src, out = Path(sys.argv[1]), Path(__file__).resolve().parent
BOX, R, K = (709, 492, 1851, 1392), 26, 8       # where the 1142x900 window is, its corner radius, smoothing

def rounded(im, r, edge=None):
    w, h = im.size; m = Image.new('L', (w * K, h * K), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, w * K - 1, h * K - 1), r * K, fill=255); m = m.resize((w, h), Image.BOX)
    if edge:        # corner pixels were blended with the black behind the menu: give them the plain border colour
        im.paste(edge, (0, 0), m.point(lambda a: 0 if a == 255 else 255))
    im = im.convert('RGBA'); im.putalpha(m); return im

for f in sorted(src.glob('*.png')):
    im = Image.open(f).convert('RGB')
    if f.stem.startswith('accent-'): continue
    if f.stem.startswith('full'): im = im.resize((1600, 900), Image.LANCZOS)
    else: im = im.crop(BOX); im = rounded(im, R, im.getpixel((60, 0)))
    im.save(out / f.name, optimize=True)
w, h, gap = 274, 350, 12
for theme in ('dark', 'light'):
    o = Image.new('RGBA', (6 * w + 5 * gap, h))
    for i, a in enumerate(('arc', 'ember', 'fern', 'cobalt', 'iris', 'rose')):
        o.paste(rounded(Image.open(src / f'accent-{theme}-{a}.png').convert('RGB').crop((727, 638, 727 + w, 638 + h)), 18), (i * (w + gap), 0))
    o.save(out / f'accents-{theme}.png', optimize=True)
