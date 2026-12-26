"""Arma el ícono desde arte/icono-recorte.png.  uv run --with pillow python arte/icono.py"""
import math, os, subprocess, tempfile
from PIL import Image, ImageDraw

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
L = 1648                                                    # el doble del dibujo final (824), para bordes suaves
f = Image.new('RGB', (1, L))
for y in range(L):
    k = y / L
    f.putpixel((0, y), (int(26 + 60 * k), int(92 + 84 * k), int(190 + 52 * k)))
f = f.resize((L, L)).convert('RGBA')
z = Image.open(os.path.join(R, 'arte/icono-recorte.png')).convert('RGBA'); z = z.crop(z.getbbox())
k = 1500 / z.width; z = z.resize((1500, int(z.height * k)), Image.LANCZOS)


def ola(nivel, fuerza, fase, color):
    c = Image.new('RGBA', (L, L)); d = ImageDraw.Draw(c)
    d.polygon([(0, L)] + [(x, nivel + math.sin(x / 520 * 2 * math.pi + fase) * fuerza) for x in range(0, L + 8, 8)] + [(L, L)], fill=color)
    return c


f.alpha_composite(ola(1230, 34, 1.9, (0, 74, 168, 255)))
f.alpha_composite(z.crop((0, 0, z.width, L - 330)), ((L - z.width) // 2, 330))
f.alpha_composite(ola(1330, 38, 0, (0, 107, 224, 235)))
ImageDraw.Draw(f).rounded_rectangle((410, -200, L - 410, 190), 84, fill=(0, 0, 0, 255))      # la muesca
m = Image.new('L', (3296, 3296)); ImageDraw.Draw(m).rounded_rectangle((0, 0, 3295, 3295), 740, fill=255)
mac = Image.new('RGBA', (1024, 1024)); mac.paste(f.resize((824, 824), Image.LANCZOS), (100, 100), m.resize((824, 824), Image.LANCZOS))
with tempfile.TemporaryDirectory(suffix='.iconset') as d:
    for t in (16, 32, 128, 256, 512):
        for e in (1, 2):
            mac.resize((t * e, t * e), Image.LANCZOS).save(os.path.join(d, f'icon_{t}x{t}{"@2x" if e == 2 else ""}.png'))
    subprocess.run(['iconutil', '-c', 'icns', d, '-o', os.path.join(R, 'recursos/Madriguera.icns')], check=True)
if os.environ.get('MUESTRA'):
    v = Image.new('RGB', (900, 420), (235, 238, 244)); v.paste(mac.resize((400, 400)), (10, 10), mac.resize((400, 400)))
    for n, x in ((128, 450), (64, 610), (32, 710)): v.paste(mac.resize((n, n), Image.LANCZOS), (x, 140), mac.resize((n, n), Image.LANCZOS))
    v.save(os.environ['MUESTRA'])
