"""Fills a test desktop with made-up data, so no test touches or shows anything of the person running it.
usage: sample.py HOME SHARE    HOME: the test's home folder, SHARE: its stand-in for /usr/share"""
import os, sys
from pathlib import Path
from PIL import Image, ImageDraw
home, share = map(Path, sys.argv[1:]); here = Path(__file__).resolve().parent
share.mkdir(parents=True)
for x in Path('/usr/share').iterdir():      # themes, icons and so on as installed, only the apps are our own
    if x.name != 'applications': (share / x.name).symlink_to(x)
(share / 'applications').mkdir()
for line in (here / 'sample/apps.tsv').read_text().splitlines()[1:]:
    i, name, comment, icon, cat, keys, acts = line.split('\t'); acts = [a for a in acts.split('|') if a]
    s = f'[Desktop Entry]\nType=Application\nName={name}\nComment={comment}\nIcon={icon}\nExec=true\nCategories={cat}\nKeywords={keys}\n'
    if acts: s += 'Actions=' + ''.join(f'a{n};' for n in range(len(acts))) + '\n' + ''.join(f'\n[Desktop Action a{n}]\nName={a}\nExec=true\n' for n, a in enumerate(acts))
    (share / 'applications' / f'{i}.desktop').write_text(s)
for d in ('Desktop', 'Documents', 'Downloads', 'Music', 'Pictures', 'Videos', '.config/gtk-3.0', '.local/share/applications', '.local/share/cinnamon/applets'): (home / d).mkdir(parents=True, exist_ok=True)
(home / '.config/user-dirs.dirs').write_text(''.join(f'XDG_{d.upper()}_DIR="$HOME/{d}"\n' for d in ('Desktop', 'Documents', 'Music', 'Pictures', 'Videos')) + 'XDG_DOWNLOAD_DIR="$HOME/Downloads"\n')
marks = []
for d in ('Documents', 'Downloads'): marks.append((home / d).as_uri())
for d in ('2025', 'Holiday photos', 'Garden_plans', 'Recipes', 'Reports', 'Bike tours', 'Music lessons', 'Backups'):
    p = home / 'Documents' / d; p.mkdir(); marks.append(p.as_uri() + ' ' + d)
(home / '.config/gtk-3.0/bookmarks').write_text('\n'.join(marks) + '\n')
# a drawn face
n = 384; im = Image.new('RGB', (n, n), '#2f6f86'); d = ImageDraw.Draw(im)
d.ellipse((52, 262, 332, 560), fill='#e0ab66'); d.rounded_rectangle((164, 226, 220, 300), 24, fill='#d99f7c'); d.ellipse((112, 78, 272, 262), fill='#efbd9b')
d.pieslice((102, 58, 282, 236), 180, 360, fill='#3a2a22'); d.ellipse((152, 158, 166, 174), fill='#2a2320'); d.ellipse((218, 158, 232, 174), fill='#2a2320'); d.arc((160, 178, 224, 226), 25, 155, fill='#8a4b3a', width=6)
im.save(home / '.face', 'PNG')
