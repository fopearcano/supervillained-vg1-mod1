"""Draw native-resolution props and the siege horse variants (Python 3 + Pillow)."""

from pathlib import Path

from PIL import Image, ImageDraw


DEST = Path(__file__).resolve().parents[1] / 'public/sprites/world-props'
MINIGAMES = DEST.parents[1] / 'minigame-art'
INK = '#242034'


def canvas(width, height):
    image = Image.new('RGBA', (width, height))
    return image, ImageDraw.Draw(image)


def strip(name, frames):
    width, height = frames[0].size
    atlas = Image.new('RGBA', (width * len(frames), height))
    for column, frame in enumerate(frames):
        atlas.paste(frame, (column * width, 0))
    atlas.save(DEST / f'{name}.png', optimize=True)


def fortune(raised):
    image, d = canvas(26, 66)
    d.ellipse((2, 60, 23, 64), fill='#38283d')
    d.polygon([(9, 20), (17, 20), (19, 34), (20, 45), (24, 61), (20, 63), (5, 63), (1, 61), (6, 43), (7, 31)],
              fill='#b06435', outline=INK)
    d.polygon([(11, 24), (15, 24), (17, 37), (15, 44), (19, 60), (7, 60), (10, 47), (8, 41)], fill='#d3954a')
    d.polygon([(12, 27), (14, 31), (13, 47), (15, 59), (10, 60), (11, 50), (10, 40)], fill='#f1c672')
    d.line([(6, 43), (19, 43), (20, 45), (5, 45)], fill='#61394f', width=2)
    d.polygon([(7, 26), (10, 29), (13, 38), (16, 29), (18, 26), (17, 40), (13, 43), (8, 39)], fill='#77486d')
    if raised:
        o = [(9, 23), (7, 24), (3, 18), (1, 11), (4, 9), (6, 18), (10, 20)]
        p = [(16, 20), (20, 17), (22, 9), (25, 10), (23, 19), (19, 25), (16, 24)]
        fingers = [(2, 10), (23, 10)]
    else:
        o = [(9, 21), (12, 23), (7, 30), (5, 38), (2, 37), (4, 28)]
        p = [(17, 21), (20, 27), (23, 36), (20, 38), (18, 31), (14, 24)]
        fingers = [(3, 36), (21, 36)]
    d.polygon(o, fill='#d18c48', outline=INK)
    d.polygon(p, fill='#d18c48', outline=INK)
    for x, y in fingers:
        d.line((x, y, x + 1, y + 1), fill='#f0bd8e', width=2)
    d.polygon([(6, 8), (9, 4), (13, 2), (18, 5), (21, 9), (20, 17), (17, 22), (9, 23), (5, 18)],
              fill='#71446f', outline=INK)
    d.polygon([(8, 11), (11, 8), (17, 8), (18, 13), (16, 18), (13, 20), (9, 17)], fill='#c9866d')
    d.polygon([(9, 11), (11, 9), (15, 9), (16, 13), (13, 17), (10, 16)], fill='#f0bb92')
    d.ellipse((10, 11, 11, 12), fill=INK)
    d.ellipse((15, 11, 16, 12), fill=INK)
    d.line((12, 16, 14, 16), fill='#874050')
    d.line([(7, 10), (10, 6), (16, 6), (19, 9)], fill='#c087a8')
    d.point((13, 6), fill='#ffe28e')
    d.line([(4, 60), (10, 61), (17, 60), (21, 60)], fill='#e9ab58')
    return image


def falcon(downstroke):
    image, d = canvas(18, 12)
    wing = [(10, 5), (7, 3), (2, 1), (6, 6), (3, 7), (9, 8)]
    far = [(10, 6), (10, 3), (14, 0), (13, 5)]
    if downstroke:
        far = [(9, 5), (14, 6), (16, 10), (11, 9)]
        wing = [(12, 5), (10, 8), (4, 11), (6, 8), (2, 8), (9, 5)]
    d.polygon(far, fill='#66516a', outline=INK)
    d.polygon([(7, 6), (3, 8), (1, 9), (7, 9), (9, 8), (13, 8), (16, 6), (15, 4), (12, 4)],
              fill='#a88764', outline=INK)
    d.polygon(wing, fill='#846353', outline=INK)
    d.line([(3, 2), (6, 4), (8, 5)] if not downstroke else [(6, 9), (8, 8), (10, 6)], fill='#b89a73')
    d.line((12, 7, 14, 7), fill='#e3cda4')
    d.point((14, 5), fill='#f7d368')
    d.point((16, 6), fill='#edaa55')
    return image


def stag():
    image, d = canvas(48, 46)
    for x, bend in [(13, 2), (27, -2), (17, -1), (29, 1)]:
        d.polygon([(x - 2, 29), (x + 2, 29), (x + bend, 39), (x + bend + 1, 42), (x + bend - 2, 42), (x - 1, 37)],
                  fill='#766368', outline=INK)
    d.polygon([(9, 26), (14, 22), (25, 23), (30, 21), (32, 13), (38, 12), (44, 14), (44, 17), (38, 19), (34, 30),
               (30, 33), (17, 33), (13, 31), (9, 32), (7, 28)], fill='#ccbba7', outline=INK)
    d.polygon([(13, 23), (24, 24), (31, 22), (32, 15), (36, 15), (35, 22), (29, 28), (14, 28), (10, 27)], fill='#f4e3bf')
    d.polygon([(11, 28), (20, 29), (31, 27), (30, 32), (16, 32)], fill='#a48e86')
    d.polygon([(36, 12), (32, 11), (31, 8), (35, 9), (37, 12)], fill='#f0d7b6', outline=INK)
    d.polygon([(40, 13), (43, 9), (46, 9), (43, 13)], fill='#b7a294', outline=INK)
    for branch in [[(36, 11), (34, 7), (35, 4), (33, 1)], [(35, 7), (30, 6), (28, 3)],
                   [(33, 5), (32, 3)], [(39, 12), (41, 7), (41, 3)], [(41, 8), (45, 5), (46, 2)], [(42, 6), (43, 3)]]:
        d.line(branch, fill='#644955', width=3)
        d.line(branch, fill='#ffe5ad')
    d.point((39, 14), fill=INK)
    d.point((42, 16), fill='#755459')
    for branch in [[(13, 24), (6, 22), (2, 18)], [(16, 24), (6, 20), (4, 15)], [(21, 24), (12, 19), (9, 15)]]:
        d.line(branch, fill='#a2c2d0', width=2)
        d.line(branch, fill='#fff2d6')
    return image


HORSES = [
    ('#c4c6cf', '#807d93', '#ebe4dd', '#f3dbe0', '#f7ede1', '#a7264d'),
    ('#b27749', '#70414a', '#e4a866', '#4b2d42', '#35805c', '#ecc663'),
    ('#8f5340', '#633744', '#c78355', '#38263a', '#9c2c48', '#f4c46c'),
    ('#494050', '#33283c', '#73617a', '#292235', '#dfaa55', '#483150'),
    ('#dfd5d5', '#948caa', '#fff2df', '#c1a8ad', '#663978', '#edbd62'),
]
STRIDES = [(0, 0, 0, 0), (-4, -2, 4, 1), (-1, -3, 2, 5), (3, 1, -3, -1), (1, 3, -1, -3)]
LIFTS = [(0, 0, 0, 0), (0, 2, 3, 1), (3, 0, 1, 4), (4, 2, 0, 2), (1, 4, 3, 0)]


def horse(scheme, frame=0, mounted=False):
    image, d = canvas(48 if mounted else 40, 40 if mounted else 34)
    coat, shade, light, mane, fabric, border = HORSES[scheme]
    offset = 0 if mounted else -4
    base = 37 if mounted else 30
    bob = -1 if frame in (1, 3) else 0

    def poly(points, fill, vertical=bob, edge=INK):
        d.polygon([(x + offset, y + vertical) for x, y in points], fill=fill, outline=edge)

    def legs(index, x, far=False):
        tip = x + STRIDES[frame][index]
        y = base - LIFTS[frame][index]
        knee = x + STRIDES[frame][index] // 2
        poly([(x - 2, base - 10 + bob), (x + 2, base - 11 + bob), (knee + 2, y - 5),
              (tip + 2, y - 2), (tip + 3, y), (tip - 1, y), (tip - 2, y - 4), (knee - 2, y - 6)],
             shade if far else coat, 0)
        d.line((tip + offset - 1, y - 1, tip + offset + 2, y - 1), fill='#554658')

    legs(1, 17, True)
    legs(3, 34, True)
    tail = 2 if frame else 0
    poly([(10, 16), (6, 17), (3 + (0 if mounted else 2), 22), (2 + (0 if mounted else 3), 28 - tail),
          (6, 26 - tail), (8, 23), (12, 22)], mane, 0)
    poly([(8, 19), (12, 16), (22, 17), (30, 16), (33, 14), (37, 7), (40, 7), (41, 4),
          (43, 6), (43, 9), (45, 12), (45, 15), (41, 17), (38, 14), (36, 19), (38, 24),
          (35, 28), (29, 27), (23, 28), (14, 27), (9, 25)], coat, bob if mounted else -3)
    vertical = bob if mounted else -3
    poly([(10, 22), (16, 22), (22, 24), (29, 23), (34, 21), (35, 25), (31, 27), (15, 26)], shade, vertical, None)
    poly([(11, 18), (20, 18), (23, 19), (16, 20), (11, 20)], light, vertical, None)
    poly([(30, 17), (34, 13), (36, 7), (40, 6), (41, 9), (38, 11), (36, 17), (33, 19)], mane, vertical)
    poly([(37, 15), (39, 9), (41, 9), (43, 12), (43, 14), (41, 15), (40, 12)], light, vertical, None)
    d.point((41 + offset, 10 + vertical), fill=INK)
    d.line((43 + offset, 13 + vertical, 44 + offset, 14 + vertical), fill='#433145')
    legs(0, 13)
    legs(2, 31)
    if mounted:
        poly([(11, 19), (17, 17), (30, 17), (36, 20), (37, 29), (33, 31), (27, 30), (22, 32),
              (17, 30), (12, 31), (10, 27)], fabric)
        poly([(14, 21), (17, 19), (29, 19), (34, 21), (28, 22), (16, 22)], light, bob, None)
        d.line([(12, 28 + bob), (16, 29 + bob), (21, 29 + bob), (22, 31 + bob), (27, 29 + bob),
                (34, 29 + bob), (36, 27 + bob)], fill=border)
        if scheme == 0:
            d.rectangle((22, 21 + bob, 24, 28 + bob), fill=border)
            d.rectangle((20, 23 + bob, 26, 25 + bob), fill=border)
        else:
            poly([(23, 21), (27, 25), (23, 29), (19, 25)], border, bob, None)
            poly([(23, 23), (25, 25), (23, 27), (21, 25)], fabric, bob, None)
        d.line([(28, 17 + bob), (36, 16 + bob), (43, 13 + bob)], fill='#513348')
        d.line([(42, 10 + bob), (43, 13 + bob), (44, 13 + bob)], fill='#956647')
        d.point((43, 13 + bob), fill='#f4ce79')
        poly([(17, 14), (19, 15), (20, 17), (26, 17), (29, 15), (29, 19), (19, 20), (17, 18)], '#92624a')
        d.line((20, 17 + bob, 26, 17 + bob), fill='#dca16c')
    return image


def gear(helm):
    if helm:
        image, d = canvas(26, 20)
        d.polygon([(2, 4), (7, 1), (18, 1), (23, 3), (25, 6), (24, 17), (21, 18), (4, 18), (1, 16), (1, 6)],
                  fill='#748297', outline=INK)
        d.polygon([(3, 4), (8, 2), (17, 2), (22, 3), (20, 5), (6, 6)], fill='#c4ccd0')
        d.polygon([(20, 6), (24, 5), (23, 16), (20, 17), (18, 14)], fill='#51566f')
        d.polygon([(3, 6), (8, 7), (7, 11), (7, 15), (4, 16)], fill='#a6adb9')
        d.line((3, 8, 22, 8), fill='#525468', width=2)
        d.rectangle((3, 9, 22, 10), fill=INK)
        d.line((4, 11, 21, 11), fill='#b4c8c8')
        d.rectangle((11, 6, 13, 16), fill='#c2a877')
        d.line((13, 7, 13, 16), fill='#8e735a')
        d.line((3, 17, 22, 17), fill='#4b4d64', width=2)
        for x, y in [(4, 16), (8, 16), (12, 7), (12, 15), (16, 16), (20, 16)]:
            d.point((x, y), fill='#e8cc8f')
        for x, y in [(17, 13), (19, 13), (18, 15), (20, 15)]:
            d.point((x, y), fill=INK)
        d.line((6, 12, 6, 15), fill='#b24052')
        d.line((5, 13, 7, 13), fill='#b24052')
        return image

    image, d = canvas(20, 17)
    d.polygon([(5, 2), (8, 0), (13, 0), (15, 2), (17, 10), (19, 11), (18, 14), (15, 15),
               (4, 15), (1, 13), (1, 11), (3, 10)], fill='#d44353', outline=INK)
    d.ellipse((5, 1, 14, 4), fill='#ad3151')
    d.line([(6, 2), (10, 1), (13, 2)], fill='#ffab91')
    d.polygon([(5, 4), (7, 5), (6, 10), (4, 11)], fill='#ff817d')
    d.polygon([(14, 4), (16, 10), (14, 11), (12, 10)], fill='#ad3151')
    d.line((9, 5, 9, 9), fill='#ffe285')
    d.line((7, 7, 11, 7), fill='#ffe285')
    d.point((9, 7), fill='#fff0c1')
    d.line([(2, 11), (5, 12), (14, 12), (17, 11)], fill='#ff987c')
    d.line([(2, 13), (5, 14), (15, 14), (17, 13)], fill='#961f49')
    d.line([(1, 12), (2, 14), (5, 16), (14, 16), (18, 13), (18, 12)], fill='#e7a848')
    d.line((5, 16, 11, 16), fill='#ffde71')
    return image


def ladder_masonry():
    width, height = 96, 48
    image, d = canvas(width * 3, height)
    d.rectangle((0, 0, image.width, height), fill='#795446')
    stone = ['#ad7f59', '#bf9365', '#c19a71', '#caa270', '#b98a63', '#c8a47a']
    seam = '#976a56'
    for row in range(height // 8):
        x = width - 8 - (row % 2) * 8
        for column in range(7):
            v = (row * 47 + (column % 6) * 19) % 29
            y = row * 8
            d.rectangle((x, y, x + 14, y + 6), fill=stone[v % len(stone)])
            d.line((x + 2, y + 1, x + 13, y + 1), fill='#deba8b')
            d.line((x + 1, y + 2, x + 1, y + 5), fill='#d1a878')
            d.line((x + 3, y + 6, x + 14, y + 6), fill=seam)
            chip = x + 3 + v % 5
            d.line((chip, y + 3, chip + 3, y + 3), fill='#cea77a')
            if v % 3 == 0:
                d.line([(x + 11, y + 4), (x + 13, y + 4), (x + 14, y + 5)], fill='#9c785e')
            if v % 7 == 0:
                d.line((x + 5, y + 5, x + 7, y + 5), fill='#8e8767')
            x += 16
    return image.crop((width, 0, width * 2, height))


def skiff():
    image, d = canvas(104, 24)
    d.line([(2, 20), (17, 19), (54, 19), (88, 20)], fill='#2c7781')
    d.line([(14, 22), (40, 22), (48, 21), (83, 21)], fill='#286479')
    d.polygon([(3, 10), (27, 11), (82, 11), (102, 8), (100, 13), (91, 17), (20, 18), (10, 15)],
              fill='#87513f', outline=INK)
    d.line([(4, 10), (26, 12), (82, 12), (100, 9)], fill='#deb174', width=2)
    d.line([(12, 14), (26, 16), (87, 15), (99, 12)], fill='#543448')
    d.line((25, 17, 84, 16), fill='#ae7650')
    for x in (23, 41, 58, 76):
        d.point((x, 13), fill='#edd092')
    return image


def small_props():
    bee, d = canvas(5, 4)
    d.point((1, 0), fill='#d3eaf0')
    d.point((3, 0), fill='#a4c7e1')
    d.line((0, 1, 4, 1), fill=INK)
    d.line((0, 2, 4, 2), fill=INK)
    d.point((1, 1), fill='#ffe189')
    d.point((1, 2), fill='#de9652')
    d.point((3, 1), fill='#f1c15e')
    d.point((3, 2), fill='#d78647')
    d.point((2, 3), fill='#754b4a')
    yield 'bee', bee

    tear, d = canvas(5, 7)
    d.polygon([(2, 0), (3, 3), (4, 4), (4, 5), (3, 6), (1, 6), (0, 5), (0, 4), (1, 2)], fill='#4e97c7', outline='#2f4667')
    d.line((1, 4, 1, 5), fill='#b9e8f2')
    d.point((2, 3), fill='#e9fcf7')
    yield 'tear', tear

    mask, d = canvas(9, 7)
    d.polygon([(0, 1), (3, 2), (5, 2), (8, 1), (8, 4), (6, 6), (4, 4), (2, 6), (0, 4)], fill='#976290', outline=INK)
    d.line((1, 2, 3, 2), fill='#e5b973')
    d.line((5, 2, 7, 2), fill='#e5b973')
    d.point((2, 3), fill=INK)
    d.point((6, 3), fill=INK)
    yield 'mask', mask

    halo, d = canvas(9, 7)
    d.ellipse((0, 0, 8, 6), outline='#6d465a')
    d.ellipse((1, 1, 7, 5), outline='#ebbe65')
    d.line((3, 1, 5, 1), fill='#fff2b0')
    d.point((1, 2), fill='#fff2b0')
    yield 'halo', halo


if __name__ == '__main__':
    DEST.mkdir(parents=True, exist_ok=True)
    MINIGAMES.mkdir(parents=True, exist_ok=True)
    strip('fortune', [fortune(False), fortune(True)])
    strip('falcon', [falcon(False), falcon(True)])
    strip('stag', [stag()])
    strip('transport-horses', [horse(scheme) for scheme in (0, 2, 1)])
    strip('war-horses', [horse(scheme, frame, True) for scheme in range(5) for frame in range(5)])
    strip('sand-bucket', [gear(False)])
    strip('great-helm', [gear(True)])
    for name, image in small_props():
        strip(name, [image])
    ladder_masonry().save(MINIGAMES / 'zara-masonry.png', optimize=True)
    skiff().save(MINIGAMES / 'golden-horn-skiff.png', optimize=True)
