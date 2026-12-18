"""Rebuild eight-direction Watson and supporting cast PNGs from this project's art.

Run from the checkout with Python 3 and Pillow. Existing Watson cardinal frames are
the palette and action-pose masters. The color drawings under art-archive provide
his turned cap, dropped ears and muzzle from both original quarter views.
"""

from math import cos, pi, sin
from pathlib import Path

from PIL import Image, ImageColor, ImageDraw, ImageOps


ROOT = Path(__file__).resolve().parents[1]
SPRITES = ROOT / "public" / "sprites"
ARCHIVE = ROOT / "art-archive" / "pixel-cast-replaced"
SIZE = 40
DIRECTIONS = ("N", "NE", "E", "SE", "S", "SW", "W", "NW")
DOG_CLIPS = (
    ("idle", 8), ("walk", 8), ("run", 8), ("sniff", 2), ("pee", 8),
    ("poop", 8), ("eat", 8), ("bark", 2), ("fetch", 4), ("hurt", 2), ("sit", 8),
)
SUPPORT_CLIPS = (("idle", 2), ("walk", 4), ("run", 4), ("bark", 2), ("hurt", 2))
REFERENCE_CLIPS = ("idle", "walk", "run", "bark", "hurt")


def load(path):
    with Image.open(path) as image:
        return image.convert("RGBA")


def frame(image, column, row):
    x, y = column * SIZE, row * SIZE
    return image.crop((x, y, x + SIZE, y + SIZE))


def rgba(color):
    return ImageColor.getcolor(color, "RGBA")


HEAD_PALETTE = {
    (42, 118, 132): (58, 104, 110), (33, 94, 103): (37, 79, 83), (3, 50, 59): (20, 58, 61),
    (210, 92, 77): (166, 52, 44), (180, 71, 65): (123, 42, 38),
    (213, 125, 57): (228, 124, 27), (206, 116, 55): (207, 101, 14),
    (220, 139, 78): (250, 180, 86), (146, 96, 57): (151, 63, 9), (95, 57, 43): (109, 45, 13),
    (252, 244, 223): (255, 241, 210), (251, 238, 214): (255, 241, 210),
    (252, 236, 207): (240, 225, 191), (247, 235, 212): (240, 225, 191),
    (249, 231, 200): (240, 225, 191), (234, 226, 204): (219, 202, 166),
    (222, 204, 175): (219, 202, 166), (184, 187, 172): (188, 169, 132),
    (140, 137, 123): (138, 115, 83), (48, 51, 48): (51, 53, 55),
    (38, 26, 21): (87, 61, 36),
}
CAP_COLORS = {(42, 118, 132), (33, 94, 103), (3, 50, 59), (210, 92, 77), (180, 71, 65)}


def quarter_head(reference, direction, action, pose_index, armour, width):
    """Keep the original perspective landmarks and repaint the head at the modern scale."""
    ref_action = action if action in REFERENCE_CLIPS else "idle"
    column = pose_index % (4 if ref_action in ("walk", "run") else 2)
    source = frame(reference, column, REFERENCE_CLIPS.index(ref_action) * 8 + direction)
    nose_right = direction in (1, 3)
    rear_view = direction in (1, 7)
    source_top = source.getbbox()[1]
    head = Image.new("RGBA", (SIZE, SIZE))
    for y in range(source_top, min(source_top + 23, 28)):
        for x in range(SIZE):
            px = source.getpixel((x, y))
            facing_x = x if nose_right else SIZE - 1 - x
            lower_head = y - source_top > 17
            if not px[3] or (lower_head and facing_x < 16):
                continue
            if lower_head and y - source_top > 20 and (rear_view or facing_x < 23):
                continue
            if armour and (px[:3] in CAP_COLORS or (y < source_top + 7 and max(px[:3]) < 22)):
                continue
            rgb = HEAD_PALETTE.get(px[:3], (4, 27, 28) if max(px[:3]) < 28 else px[:3])
            head.putpixel((x, y), (*rgb, px[3]))
    head = head.crop(head.getbbox())
    height = 16 if armour else 19
    if action in ("sniff", "eat") and pose_index in (1, 2, 3, 4):
        height -= 2
    head = head.resize((width, height), Image.Resampling.NEAREST)
    result = Image.new("RGBA", (width + 4, height + 6))
    result.alpha_composite(head, (2, 5))
    draw = ImageDraw.Draw(result)
    if armour:
        # A three-quarter conical helmet, with the rim and side rivet near the visible ear.
        center = width // 2 + (1 if nose_right else 2)
        edge = center + (6 if nose_right else -6)
        if rear_view:
            edge += -2 if nose_right else 2
        nose = 1 if nose_right else -1
        draw.polygon([(center - 7, 9), (center - 5, 6), (center - 3, 2), (center, 0),
                      (center + 3, 2), (center + 6, 6), (center + 7, 9), (edge, 10),
                      (center - 6, 10)], fill="#38383d")
        draw.polygon([(center - 6, 8), (center - 2, 2), (center, 1),
                      (center + 2, 3), (center + 6, 8)], fill="#7c787e")
        draw.polygon([(center - 5, 7), (center - 2, 3), (center, 1),
                      (center + nose, 4), (center - nose, 7)], fill="#979399")
        draw.line([(center - 4, 6), (center - 2, 4), (center, 2)], fill="#b3afb5")
        draw.point((center, 1), fill="#d0cdd1")
        draw.line([(center - 5, 9), (center + 5, 9)], fill="#616065")
        draw.point((edge, 8), fill="#b3afb5")
        draw.point((center - 3, 8), fill="#979399")
        if not rear_view:
            draw.line([(center + nose * 4, 7), (center + nose * 4, 11)], fill="#494a4e")
    if action == "bark" or (action in ("run", "fetch", "tired") and pose_index % 2 == 0):
        if not rear_view:
            x = width - 3 if nose_right else 7
            y = height - 1
            draw.polygon([(x - 3, y), (x + 2, y - 1), (x + 1, y + 3), (x - 2, y + 3)],
                         fill="#521c1b")
            draw.line([(x - 1, y + 1), (x + 1, y + 1), (x, y + 2)], fill="#c44f5c")
    if not rear_view and action != "eat":
        x = width - 1 if nose_right else 4
        sign = 1 if nose_right else -1
        y = height if action != "bark" else height + 1
        draw.line([(x - sign, y), (x + sign * 2, y + 1)], fill="#521c1b")
        draw.point((x + sign * 2, y + 1), fill="#e76b76")
    return result


def find_side_head(side, armour):
    """Find the crown over the forward shoulder of a right-facing profile."""
    cap_pixels = {(37, 79, 83), (58, 104, 110), (20, 58, 61), (9, 43, 44)}
    for y in range(SIZE):
        xs = []
        for x in range(13, 37):
            r, g, b, a = side.getpixel((x, y))
            if not a:
                continue
            matches = abs(r - g) < 14 and abs(g - b) < 14 and r >= 51 if armour else (r, g, b) in cap_pixels
            if matches:
                xs.append(x)
        if xs:
            return (min(xs) + max(xs)) / 2, y
    raise ValueError("Watson's forward crown could not be located")


def quarter_pose(side, reference, direction, action, pose_index, armour):
    right = direction in (1, 3)
    rear_view = direction in (1, 7)
    side = side if right else ImageOps.mirror(side)
    crown_x, crown_y = find_side_head(side, armour)
    chart = Image.new("RGBA", (SIZE, SIZE))
    # Shorten the torso and stack the feet along the tilted floor axis. Tilting in opposite
    # directions gives front and rear quarters different paw, shoulder and tail silhouettes.
    tilt = -0.21 if rear_view else 0.21
    for y in range(SIZE):
        for x in range(SIZE):
            sx = round((x - 20) / 0.79 + 20)
            sy = round(y - tilt * (sx - 20) + 2)
            if not 0 <= sx < SIZE or not 0 <= sy < SIZE:
                continue
            is_head = sx > crown_x - 8 + max(sy - crown_y - 10, 0) * 0.33 and sy < min(crown_y + 17, 33)
            if is_head and (sy < crown_y + 11 or sx > crown_x + 2):
                continue
            chart.putpixel((x, y), side.getpixel((sx, sy)))
    head_cx = round(20 + (crown_x - 20) * 0.58 + (0 if rear_view else 2))
    head_top = round(crown_y + tilt * (crown_x - 20) - (4 if armour else 5))
    if rear_view:
        head_top -= 1
    # A strip of the back tabard remains visible over the shoulder in the northern quarters.
    if armour and rear_view:
        draw = ImageDraw.Draw(chart)
        cx = head_cx - 6
        cy = min(28, head_top + 16)
        draw.line([(cx - 2, cy), (cx + 2, cy + 1)], fill="#cc4338", width=2)
        draw.line([(cx, cy - 2), (cx, cy + 3)], fill="#a6342c", width=2)
    chart = chart if right else ImageOps.mirror(chart)
    if not right:
        head_cx = SIZE - 1 - head_cx
    head = quarter_head(reference, direction, action, pose_index, armour, 18 if armour else 21)
    chart.alpha_composite(head, (head_cx - head.width // 2, head_top))
    box = chart.getbbox()
    if not box or box[0] == 0 or box[2] == SIZE:
        raise ValueError(f"Clipped Watson pose {direction} {action} {pose_index}")
    if action in ("idle", "sit", "tired"):
        registered = Image.new("RGBA", (SIZE, SIZE))
        registered.alpha_composite(chart, (0, 36 - box[3]))
        return registered
    return chart


def complete_watson(reference):
    for name in ("watson", "watsonKnight"):
        for suffix, clips in (("", DOG_CLIPS), ("-tired", (("tired", 2),))):
            path = SPRITES / f"{name}{suffix}.png"
            main = load(path)
            for block, (action, n) in enumerate(clips):
                for direction in (1, 3, 5, 7):
                    side = 2 if direction in (1, 3) else 6
                    for column in range(n):
                        pic = frame(main, column, block * 8 + side)
                        pose = quarter_pose(pic, reference, direction, action, column, name.endswith("Knight"))
                        main.paste(pose, (column * SIZE, (block * 8 + direction) * SIZE))
            main.save(path, optimize=True)


def lightness(color):
    r, g, b = color[:3]
    return (3 * r + 5 * g + 2 * b) // 10


def paint_colors(image, coat, trim, rules):
    """Replace material ramps and leave the transparent mask and inked clusters intact."""
    fur = tuple(rgba(color) for color in coat)
    accent = tuple(rgba(color) for color in trim)
    cuts = (28, 62, 100, 145, 192, 230)
    out = Image.new("RGBA", image.size)
    cache = {}
    for y in range(image.height):
        for x in range(image.width):
            pix = image.getpixel((x, y))
            if not pix[3]:
                continue
            if pix not in cache:
                r, g, b, _ = pix
                lum = lightness(pix)
                is_red = r > 1.35 * g and r > 1.3 * b
                is_cloth = max(pix[:3]) - min(pix[:3]) > 25 and r < 1.2 * g
                highlighted = (
                    (rules == "orange" and r > 1.25 * g and r > 1.35 * b)
                    or (rules == "red" and is_red)
                    or (rules == "cool" and is_cloth)
                    or (rules == "dark" and 30 <= lum < 100 and not is_red)
                    or (rules == "bright" and lum >= 190)
                )
                if highlighted and lum > 26:
                    level = min(3, max(0, (lum - 35) // 48))
                    cache[pix] = (*accent[level][:3], pix[3])
                else:
                    level = sum(lum >= cut for cut in cuts)
                    cache[pix] = (*fur[level][:3], pix[3])
            out.putpixel((x, y), cache[pix])
    return out


# Source drawings supply actual eight-view run/walk/action silhouettes. Color ramps and
# costumes here are per role, including the otherwise dormant legacy portrait keys.
SUPPORT_ART = {
    # Plain neighbourhood dogs and the strays in story errands.
    "crowdA": ("zampano", ("#211911", "#432c20", "#69412c", "#935b39", "#b78352", "#d4a875", "#f0d7a3"),
               ("#441f1e", "#6f3531", "#aa5a49", "#da7961"), "none", (29, 29)),
    "crowdB": ("sbrimbrulon", ("#251c18", "#462b22", "#664435", "#86634b", "#af8865", "#e7c999", "#fbe4bd"),
               ("#4e342a", "#73503b", "#a47555", "#dbab74"), "orange", (31, 29)),
    "crowdC": ("jack", ("#111313", "#262936", "#3b4050", "#545871", "#767992", "#a0a5ba", "#d3d5d9"),
               ("#42242c", "#674251", "#a66b73", "#e5aa99"), "red", (29, 30)),
    "hound": ("watson", ("#241c16", "#3a2a20", "#654431", "#8b5e3d", "#b28a61", "#cda67e", "#ecd1a3"),
              ("#251f19", "#4d382b", "#74523a", "#9d704b"), "dark", (31, 29)),
    "burgher": ("archive/venetian", ("#19160f", "#372f21", "#60503a", "#876f50", "#b0956a", "#d0b586", "#f2dbab"),
                ("#122920", "#245034", "#457954", "#81a573"), "cool", (29, 30)),
    # The legacy story roles retain the older smaller silhouette and their own garment colors.
    "king": ("archive/prince", ("#1e1930", "#382846", "#554361", "#806561", "#aa8569", "#d9b677", "#fce0a2"),
             ("#18284b", "#2c4a80", "#426ba5", "#7d9bb4"), "cool", (30, 30)),
    "emir": ("archive/envoy", ("#221a2c", "#423348", "#67515b", "#936951", "#b68c60", "#d6b77f", "#f4dfa5"),
             ("#4e6261", "#769487", "#a4b7a0", "#e6e3c2"), "bright", (29, 31)),
    "legate": ("archive/bishop", ("#242032", "#433648", "#735759", "#9b7a64", "#b79b7c", "#dec296", "#f8e6ba"),
               ("#493037", "#79424b", "#ac675e", "#db9e71"), "red", (30, 31)),
    "cellarer": ("archive/cook", ("#241b17", "#4b3225", "#705039", "#986f47", "#ba9666", "#dab987", "#f9deaa"),
                 ("#3e2e28", "#63452e", "#956443", "#c08258"), "orange", (31, 29)),
    "clerkA": ("archive/clerk", ("#181a26", "#272a3b", "#424452", "#686877", "#968587", "#c7a69b", "#f3d9b5"),
               ("#29263c", "#42405e", "#666586", "#9592ad"), "cool", (28, 30)),
    "clerkB": ("archive/clerk", ("#232032", "#483f51", "#78686a", "#988589", "#b8a7a5", "#e3d6c6", "#fff1d7"),
               ("#3a3b51", "#666b86", "#9c9eb4", "#d3cccb"), "dark", (28, 30)),
    "preacher": ("archive/fulk", ("#221811", "#483226", "#70513b", "#967048", "#b89566", "#dfb982", "#f4dca6"),
                 ("#3c2029", "#6a343c", "#a85c4e", "#cf8760"), "red", (30, 31)),
    "stranger": ("archive/pilgrim", ("#282519", "#403827", "#65563b", "#917448", "#b29764", "#d1b481", "#eed4a4"),
                 ("#302e25", "#535144", "#7b7361", "#a69a79"), "cool", (28, 29)),
    "lady": ("archive/householdWoman", ("#21192b", "#3e304b", "#67506b", "#8d677f", "#ac8b9b", "#deb6ad", "#fadac1"),
             ("#482b54", "#70446c", "#9e6793", "#cf9cbe"), "cool", (29, 30)),
    "bear": ("bagnaskiz", ("#211811", "#3e2a20", "#67432b", "#8a5633", "#b17e4b", "#c39a69", "#e2b984"),
             ("#36251f", "#54382e", "#795241", "#ae7a55"), "dark", (32, 32)),
    "leopard": ("confusione", ("#251810", "#422c20", "#6e4b2f", "#ac7433", "#d39b41", "#eabd61", "#f7e19d"),
                ("#40261d", "#64402a", "#a66e32", "#e8b44d"), "orange", (30, 31)),
    "cat": ("confusione", ("#1e2b30", "#37494c", "#557078", "#769083", "#9fa99a", "#c0c6a9", "#e7e6c6"),
            ("#3a493e", "#707967", "#a1a481", "#cbd1a9"), "orange", (24, 23)),
}


def support_source(name):
    if name.startswith("archive/"):
        return load(ARCHIVE / f"{name.split('/')[-1]}.png"), SUPPORT_CLIPS
    image = load(SPRITES / f"{name}.png")
    return image, DOG_CLIPS if image.height == 3520 else SUPPORT_CLIPS


def reframe(pose, size, anchor, max_size):
    bounds = pose.getbbox()
    if not bounds:
        raise ValueError("Support art source contains an empty frame")
    crop = pose.crop(bounds)
    scale = min(max_size[0] / crop.width, max_size[1] / crop.height, 1)
    width, height = round(crop.width * scale), round(crop.height * scale)
    placed = Image.new("RGBA", (size, size))
    # Scale a pose around the feet, preserving the original gait's suspended-frame offset.
    x = round(anchor[0] + (bounds[0] - 20) * scale)
    y = round(anchor[1] + (bounds[1] - 36) * scale)
    placed.alpha_composite(crop.resize((width, height), Image.Resampling.NEAREST), (x, y))
    return placed


def uncap_hound(pose):
    """Make the stray's short broken coat from the terrier rig, painting over the cap."""
    out = Image.new("RGBA", pose.size)
    for y in range(pose.height):
        for x in range(pose.width):
            r, g, b, a = pose.getpixel((x, y))
            if not a:
                continue
            cap = (r < g < b and b - r > 20) or (r > 1.7 * g and 0.8 * b <= g <= 1.4 * b and y < 24)
            if cap:
                tone = lightness((r, g, b))
                fur = (151, 114, 78) if tone >= 65 else (84, 55, 37)
                out.putpixel((x, y), (*fur, a))
            else:
                out.putpixel((x, y), (r, g, b, a))
    return out


def complete_support():
    out = SPRITES / "supporting-cast"
    out.mkdir(exist_ok=True)
    for key, (name, coat, trim, rules, max_size) in SUPPORT_ART.items():
        is_cat = key == "cat"
        size = 28 if is_cat else 40
        anchor = (14, 25) if is_cat else (20, 36)
        clips = SUPPORT_CLIPS[:3] if is_cat else SUPPORT_CLIPS
        main = Image.new("RGBA", (4 * size, len(clips) * 8 * size))
        source, source_clips = support_source(name)
        for block, (action, n) in enumerate(clips):
            source_block, n_source = next((i, m) for i, (clip, m) in enumerate(source_clips) if clip == action)
            for direction in range(8):
                for column in range(n):
                    source_column = column * n_source // n
                    pose = frame(source, source_column, source_block * 8 + direction)
                    if key == "hound":
                        pose = uncap_hound(pose)
                    painted = paint_colors(pose, coat, trim, rules)
                    posed = reframe(painted, size, anchor, max_size)
                    main.paste(posed, (column * size, (block * 8 + direction) * size))
        main.save(out / f"{key}.png", optimize=True)


def crouch(pose, percent, slide=0):
    """Squash the pose at the shoulders while keeping the foot line planted."""
    contact = pose.getbbox()[3]
    crop = pose.crop((0, 0, SIZE, contact))
    height = round(contact * percent)
    planted = Image.new("RGBA", (SIZE, SIZE))
    planted.alpha_composite(crop.resize((SIZE, height), Image.Resampling.NEAREST), (slide, contact - height))
    return planted


def slash_pose(source, heading, column, gold):
    angle = heading * pi / 4 - pi / 2
    step = (0, 1, 2, 1, 0)[column]
    pose = frame(source, 0, heading) if step == 0 else frame(source, (0, 0, 3)[step], (0, 72, 16)[step] + heading)
    if step != 0:
        pose = crouch(pose, (1, 0.94, 1.0)[step], round(cos(angle) * step))

    sword = Image.new("RGBA", (SIZE, SIZE))
    draw = ImageDraw.Draw(sword)
    sweep = angle + (-1.30, -0.75, 0.10, 0.96, 1.32)[column]
    ux, uy = cos(sweep), sin(sweep)
    nx, ny = -uy, ux
    x = 20 + 6 * cos(angle)
    y = 24 + 3 * sin(angle) - (1 if column == 2 else 0)

    def point(r, width=0):
        x1 = round(x + ux * r + nx * width)
        y1 = round(y + uy * r + ny * width)
        return (max(1, min(38, x1)), max(1, min(38, y1)))

    length = (11, 12, 14, 12, 9)[column]
    draw.line([point(-3), point(2)], fill="#332722", width=3)
    draw.polygon([point(1, -2), point(length - 2, -1), point(length), point(length - 1, 1), point(1, 2)],
                 fill="#293d4d")
    draw.line([point(2, -1), point(length - 1)], fill="#a5bec7")
    draw.line([point(3), point(length - 2)], fill="#e7edda")
    draw.line([point(1, -3), point(1, 3)], fill="#503b32", width=2)
    draw.line([point(1, -2), point(1, 2)], fill=gold)
    draw.point(point(-3), fill=gold)
    if sin(angle) >= -0.01:
        pose.alpha_composite(sword)
        return pose
    sword.alpha_composite(pose)
    return sword


def guard_pose(source, heading, column, enamel, gold):
    angle = heading * pi / 4 - pi / 2
    fx, fy = cos(angle), sin(angle)
    pose = frame(source, (0, 1, 3, 5)[column], heading)
    pose = crouch(pose, (0.95, 0.91, 0.92, 0.93)[column], round(-fx))
    shield = Image.new("RGBA", (SIZE, SIZE))
    draw = ImageDraw.Draw(shield)
    x = round(20 + fx * (11 if fy < -0.01 else 6) + (5 if heading == 0 else 0))
    y = round(24 + fy * (5 if fy < -0.01 else 3) - (column in (1, 2)))
    width = 4 if abs(fx) > 0.9 else 6
    inset = 1 if fx >= 0 else -1
    draw.polygon([(x - width, y - 6), (x + width, y - 6), (x + width, y + 1),
                  (x + inset, y + 7), (x - width, y + 1)], fill="#232534")
    draw.polygon([(x - width + 1, y - 5), (x + width - 1, y - 5), (x + width - 1, y),
                  (x + inset, y + 5), (x - width + 1, y)], fill=gold)
    draw.polygon([(x - width + 2, y - 4), (x + width - 2, y - 4), (x + width - 2, y),
                  (x + inset, y + 4), (x - width + 2, y)], fill=enamel)
    draw.line([(x + inset, y - 3), (x + inset, y + 2)], fill="#f3e7c6")
    draw.line([(x - width + 2, y - 1), (x + width - 2, y - 1)], fill="#f3e7c6")
    draw.point((x - width + 1, y - 5), fill="#fde7a1")
    if fy >= -0.01:
        pose.alpha_composite(shield)
        return pose
    shield.alpha_composite(pose)
    return shield


def complete_combat():
    out = SPRITES / "combat"
    out.mkdir(exist_ok=True)
    for key, source_name, enamel, gold in (
        ("zampanoKnight", "zampanoKnight", "#52678e", "#c79a5c"),
        ("sbrimbrulonKnight", "sbrimbrulonKnight", "#925447", "#c99b65"),
        ("bagnaskizEmperor", "bagnaskizArmoured", "#654f84", "#d4ad60"),
    ):
        source = load(SPRITES / f"{source_name}.png")
        for action, count in (("slash", 5), ("guard", 4)):
            clip = Image.new("RGBA", (count * SIZE, len(DIRECTIONS) * SIZE))
            for heading in range(len(DIRECTIONS)):
                for column in range(count):
                    if action == "slash":
                        pose = slash_pose(source, heading, column, gold)
                    else:
                        pose = guard_pose(source, heading, column, enamel, gold)
                    clip.paste(pose, (column * SIZE, heading * SIZE))
            clip.save(out / f"{key}-{action}.png", optimize=True)


def main():
    complete_watson(load(ARCHIVE / "watson.png"))
    complete_support()
    complete_combat()


if __name__ == "__main__":
    main()
