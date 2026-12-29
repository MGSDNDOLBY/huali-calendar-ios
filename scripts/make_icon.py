from PIL import Image, ImageDraw, ImageFont, ImageFilter

S = 1024
img = Image.new("RGB", (S, S))
px = img.load()
for y in range(S):
    for x in range(S):
        t = (x + y) / (2 * S)
        center = 1 - abs(x - S / 2) / (S / 2)
        r = int(178 - 52 * t + 18 * center)
        g = int(52 - 28 * t + 8 * center)
        b = int(56 - 22 * t + 12 * center)
        px[x, y] = (max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)))

glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(glow).ellipse((110, 80, 914, 884), fill=(255, 214, 165, 42))
glow = glow.filter(ImageFilter.GaussianBlur(90))
img = Image.alpha_composite(img.convert("RGBA"), glow)

orb = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(orb).ellipse(
    (176, 152, 848, 824), fill=(255, 248, 238, 44), outline=(255, 255, 255, 120), width=5
)
img = Image.alpha_composite(img, orb)
d = ImageDraw.Draw(img)

cx, cy, r = 660, 300, 92
moon = Image.new("RGBA", (S, S), (0, 0, 0, 0))
md = ImageDraw.Draw(moon)
md.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 232, 186, 240))
mask = Image.new("L", (S, S), 255)
ImageDraw.Draw(mask).ellipse((cx - r + 42, cy - r - 22, cx + r + 42, cy + r - 22), fill=0)
moon.putalpha(Image.composite(moon.getchannel("A"), Image.new("L", (S, S), 0), mask))
img = Image.alpha_composite(img, moon)
d = ImageDraw.Draw(img)

font = ImageFont.truetype(r"C:\Windows\Fonts\STSONG.TTF", 430)
text = "历"
bb = d.textbbox((0, 0), text, font=font)
tw, th = bb[2] - bb[0], bb[3] - bb[1]
d.text(((S - tw) / 2 - bb[0], (S - th) / 2 - bb[1] + 40), text, font=font, fill=(255, 250, 242, 255))

font2 = ImageFont.truetype(r"C:\Windows\Fonts\STKAITI.TTF", 58)
t2 = "华 历"
bb2 = d.textbbox((0, 0), t2, font=font2)
d.text(((S - (bb2[2] - bb2[0])) / 2 - bb2[0], 840), t2, font=font2, fill=(255, 236, 206, 230))

out = r"D:\WorkBuddy\ChineseCalendar\HuaLi\Assets.xcassets\AppIcon.appiconset\AppIcon.png"
img.convert("RGB").save(out, optimize=True)
print("icon saved:", out)
