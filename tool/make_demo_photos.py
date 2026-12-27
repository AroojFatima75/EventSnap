"""Draws the decorative sample pictures used in demo mode (no people)."""
import random
from PIL import Image, ImageDraw, ImageFilter

SIZE = 800
PALETTES = [((59, 31, 74), (255, 111, 97)), ((90, 30, 60), (255, 176, 32)),
            ((30, 60, 80), (255, 150, 130)), ((80, 40, 30), (255, 200, 120)),
            ((40, 25, 70), (190, 140, 255)), ((20, 70, 60), (255, 210, 140))]
for n, (top, bottom) in enumerate(PALETTES, 1):
    random.seed(n)
    img = Image.new('RGB', (SIZE, SIZE))
    draw = ImageDraw.Draw(img)
    for y in range(SIZE):
        t = y / SIZE
        draw.line([(0, y), (SIZE, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip(top, bottom)))
    lights = Image.new('RGBA', (SIZE, SIZE))
    d = ImageDraw.Draw(lights)
    for _ in range(70):
        x, y, r = random.randrange(SIZE), random.randrange(SIZE), random.randrange(8, 55)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 225, 170, random.randrange(40, 150)))
    img.paste(lights, (0, 0), lights.filter(ImageFilter.GaussianBlur(5)))
    img.save(f'assets/demo/photo{n}.jpg', quality=82)
