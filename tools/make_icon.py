#!/usr/bin/env python3
"""Draw the 1024x1024 App Store icon for Compile Errors: Out of Order."""
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = os.path.join(ROOT, "assets", "fonts")
F_MONO = os.path.join(FONTS, "ShareTechMono-Regular.ttf")
F_BLACK = os.path.join(FONTS, "Lato-Black.ttf")


def chevron(d, cx, cy, half, direction, color, width):
    if direction == "right":
        pts = [(cx - half * 0.55, cy - half), (cx + half * 0.55, cy), (cx - half * 0.55, cy + half)]
    elif direction == "left":
        pts = [(cx + half * 0.55, cy - half), (cx - half * 0.55, cy), (cx + half * 0.55, cy + half)]
    elif direction == "down":
        pts = [(cx - half, cy - half * 0.55), (cx, cy + half * 0.55), (cx + half, cy - half * 0.55)]
    else:
        pts = [(cx - half, cy + half * 0.55), (cx, cy - half * 0.55), (cx + half, cy + half * 0.55)]
    d.line(pts, fill=color, width=width, joint="curve")


def main():
    S = 2048
    bg = (30, 16, 26)
    img = Image.new("RGB", (S, S), bg)
    d = ImageDraw.Draw(img)
    # Faint proof-room grid.
    for i in range(0, S, 128):
        d.line([(i, 0), (i, S)], fill=(42, 22, 37), width=3)
        d.line([(0, i), (S, i)], fill=(42, 22, 37), width=3)
    # Coral press-lamp glow.
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([1150, -420, 2450, 880], fill=(233, 132, 103, 90))
    gd.ellipse([-520, 1280, 620, 2380], fill=(156, 47, 61, 70))
    glow = glow.filter(ImageFilter.GaussianBlur(250))
    img = Image.alpha_composite(img.convert("RGBA"), glow).convert("RGB")
    d = ImageDraw.Draw(img)
    # Coral double frame.
    d.rounded_rectangle([108, 108, S - 108, S - 108], radius=220, outline=(94, 52, 40), width=58)
    d.rounded_rectangle([108, 108, S - 108, S - 108], radius=220, outline=(233, 132, 103), width=26)
    d.rounded_rectangle([184, 184, S - 184, S - 184], radius=158, outline=(183, 122, 82), width=10)
    # Proof sheet shadow and sheet.
    d.rounded_rectangle([336, 370, S - 300, S - 300], radius=92, fill=(0, 0, 0, 120))
    d.rounded_rectangle([300, 334, S - 336, S - 336], radius=82, fill=(94, 52, 40))
    d.rounded_rectangle([300, 334, S - 336, S - 336], radius=82, outline=(233, 132, 103), width=22)
    d.rounded_rectangle([368, 402, S - 404, S - 404], radius=44, fill=(246, 234, 214))
    d.rounded_rectangle([368, 402, S - 404, S - 404], radius=44, outline=(176, 154, 124), width=12)
    # Small header on the sheet.
    f_head = ImageFont.truetype(F_MONO, 86)
    head = "OUT OF ORDER"
    box = d.textbbox((0, 0), head, font=f_head)
    d.text(((S - (box[2] - box[0])) / 2 - box[0], 474), head, font=f_head, fill=(156, 47, 61))
    d.line([(560, 592), (S - 560, 592)], fill=(233, 132, 103), width=12)
    # 3x3 solved proof board.
    vals = [[3, 1, 2], [2, 3, 1], [1, 2, 3]]
    cell = 250
    gap = 88
    bx = (S - (3 * cell + 2 * gap)) // 2
    by = 640
    f_num = ImageFont.truetype(F_MONO, 168)
    for r in range(3):
        for c in range(3):
            x = bx + c * (cell + gap)
            y = by + r * (cell + gap)
            hi = (r == 1 and c == 0)
            fill = (233, 132, 103) if hi else (253, 246, 231)
            outline = (150, 78, 58) if hi else (176, 154, 124)
            d.rounded_rectangle([x, y, x + cell, y + cell], radius=30, fill=fill)
            d.rounded_rectangle([x, y, x + cell, y + cell], radius=30, outline=outline, width=10)
            # Printed dot on two fixed cells.
            if (r == 0 and c == 2) or (r == 2 and c == 0):
                d.ellipse([x + 34, y + 34, x + 68, y + 68], fill=(156, 47, 61))
            text = str(vals[r][c])
            tb = d.textbbox((0, 0), text, font=f_num)
            tw = tb[2] - tb[0]
            th = tb[3] - tb[1]
            d.text((x + (cell - tw) / 2 - tb[0], y + (cell - th) / 2 - tb[1] - 4), text, font=f_num, fill=(42, 26, 40))
    # Wedges between neighbours, all true for the displayed grid.
    coral = (201, 92, 66)
    for r in range(3):
        cy = by + r * (cell + gap) + cell // 2
        for c in range(2):
            if (r, c) in [(0, 0), (1, 1), (2, 1)]:
                cx = bx + c * (cell + gap) + cell + gap // 2
                direction = "right" if vals[r][c] > vals[r][c + 1] else "left"
                chevron(d, cx, cy, 32, direction, coral, 18)
    for r in range(2):
        for c in range(3):
            if (r, c) in [(0, 1), (1, 0)]:
                cx = bx + c * (cell + gap) + cell // 2
                cy = by + r * (cell + gap) + cell + gap // 2
                direction = "up" if vals[r][c] < vals[r + 1][c] else "down"
                chevron(d, cx, cy, 28, direction, coral, 18)
    # Footer rule on the sheet.
    f_foot = ImageFont.truetype(F_MONO, 60)
    foot = "EACH LINE IS 1 THROUGH 3"
    fb = d.textbbox((0, 0), foot, font=f_foot)
    d.text(((S - (fb[2] - fb[0])) / 2 - fb[0], 1594), foot, font=f_foot, fill=(92, 71, 88))
    img = img.resize((1024, 1024), Image.LANCZOS)
    icon = os.path.join(ROOT, "assets", "icon.png")
    web = os.path.join(ROOT, "web", "icon.png")
    os.makedirs(os.path.dirname(web), exist_ok=True)
    img.save(icon)
    img.save(web)
    print("ICON PASS", icon, img.size, img.mode)


if __name__ == "__main__":
    main()
