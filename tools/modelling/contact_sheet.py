"""One compact contact sheet per review round (developer, 2026-12-13: one image, about 1600 px wide,
tiles labelled), plus the 960 px copy for the crew desk's photo desk.

    python tools/modelling/contact_sheet.py --out sheet.jpg [--desk docs/team/models/<asset>/<round>.jpg]
        [--cols 4] [--width 1600] [--title "..."] shot.png "label" shot.png "label" ...

Tiles keep the shots' 16:9 aspect; each gets its label in a dark strip along its top.
"""
import argparse
import os

from PIL import Image, ImageDraw, ImageFont


def font(size):
    for p in ('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', '/usr/share/fonts/TTF/DejaVuSans-Bold.ttf'):
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--out', required=True)
    ap.add_argument('--desk')
    ap.add_argument('--cols', type=int, default=4)
    ap.add_argument('--width', type=int, default=1600)
    ap.add_argument('--title', default='')
    ap.add_argument('pairs', nargs='+')
    a = ap.parse_args()
    shots = list(zip(a.pairs[0::2], a.pairs[1::2]))
    tw = a.width // a.cols
    th = tw * 9 // 16
    rows = (len(shots) + a.cols - 1) // a.cols
    head = 30 if a.title else 0
    sheet = Image.new('RGB', (tw * a.cols, th * rows + head), (24, 23, 28))
    d = ImageDraw.Draw(sheet)
    if a.title:
        d.text((8, 6), a.title, fill=(236, 232, 220), font=font(17))
    f = font(13)
    for i, (path, label) in enumerate(shots):
        im = Image.open(path).convert('RGB').resize((tw, th), Image.LANCZOS)
        x, y = (i % a.cols) * tw, (i // a.cols) * th + head
        sheet.paste(im, (x, y))
        d.rectangle((x, y, x + tw - 1, y + 19), fill=(24, 23, 28))
        d.text((x + 5, y + 2), label, fill=(236, 232, 220), font=f)
        d.rectangle((x, y, x + tw - 1, y + th - 1), outline=(24, 23, 28))
    os.makedirs(os.path.dirname(os.path.abspath(a.out)), exist_ok=True)
    sheet.save(a.out, quality=84)
    if a.desk:
        os.makedirs(os.path.dirname(os.path.abspath(a.desk)), exist_ok=True)
        k = 960 / sheet.width
        sheet.resize((960, int(sheet.height * k)), Image.LANCZOS).save(a.desk, quality=80)
    print(a.out, sheet.size)


if __name__ == '__main__':
    main()
