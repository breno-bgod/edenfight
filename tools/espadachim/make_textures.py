# Gera texturas PBR da espada colossal (aco com fuller, couro do cabo).
# Saida: Coliseu3D/assets/tex/espada_*.png (1024x1024)
import random
from PIL import Image, ImageDraw, ImageFilter

random.seed(1407)
S = 1024

def noise_layer(size, cells, amp):
    img = Image.new("L", (cells, cells))
    px = img.load()
    for y in range(cells):
        for x in range(cells):
            px[x, y] = random.randint(128 - amp, 128 + amp)
    return img.resize((size, size), Image.BILINEAR)

def make_steel():
    # Albedo: aco frio com variacao, fuller escuro no centro vertical,
    # arranhoes e desgaste nas bordas.
    base = Image.new("RGB", (S, S), (168, 175, 185))
    for cells, amp, alpha in [(8, 26, 0.35), (32, 20, 0.25), (128, 14, 0.18)]:
        n = noise_layer(S, cells, amp).convert("RGB")
        base = Image.blend(base, n, alpha)
    d = ImageDraw.Draw(base, "RGBA")
    # Fuller: faixa central escura (a UV da lamina usa o centro p/ o sulco)
    d.rectangle([S * 0.44, 0, S * 0.56, S], fill=(96, 102, 112, 160))
    d.rectangle([S * 0.465, 0, S * 0.535, S], fill=(70, 76, 86, 170))
    # Bordas claras (fio)
    d.rectangle([0, 0, S * 0.05, S], fill=(205, 212, 222, 120))
    d.rectangle([S * 0.95, 0, S, S], fill=(205, 212, 222, 120))
    # Arranhoes longitudinais
    for _ in range(240):
        x = random.randint(0, S - 1)
        y = random.randint(0, S - 1)
        ln = random.randint(20, 160)
        c = random.choice([(210, 216, 226, 70), (120, 126, 136, 70)])
        d.line([x, y, x + random.randint(-3, 3), y + ln], fill=c, width=1)
    # Manchas de uso (oxido leve)
    for _ in range(60):
        x = random.randint(0, S - 1)
        y = random.randint(0, S - 1)
        r = random.randint(4, 22)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(105, 95, 80, 26))
    base.save("Coliseu3D/assets/tex/espada_aco_albedo.png")

    # Roughness: fio polido (escuro), fuller e manchas asperos (claro)
    rough = Image.new("L", (S, S), 96)
    n = noise_layer(S, 64, 30)
    rough = Image.blend(rough, n, 0.4)
    d = ImageDraw.Draw(rough)
    d.rectangle([S * 0.44, 0, S * 0.56, S], fill=150)
    d.rectangle([0, 0, S * 0.05, S], fill=55)
    d.rectangle([S * 0.95, 0, S, S], fill=55)
    rough.save("Coliseu3D/assets/tex/espada_aco_rough.png")

    # Normal: sulco do fuller (gradiente horizontal) + ruido fino
    nrm = Image.new("RGB", (S, S), (128, 128, 255))
    px = nrm.load()
    cx = S * 0.5
    half = S * 0.06
    for x in range(S):
        dist = abs(x - cx)
        if dist < half:
            # dentro do sulco: normal inclina para o centro
            t = (dist / half)
            nx = int(128 + (64 if x < cx else -64) * (1.0 - t))
        else:
            nx = 128
        for y in range(0, S, 4):
            for yy in range(y, min(y + 4, S)):
                px[x, yy] = (nx, 128, 255)
    fine = noise_layer(S, 256, 10)
    nrm = Image.blend(nrm, fine.convert("RGB"), 0.06)
    nrm.save("Coliseu3D/assets/tex/espada_aco_normal.png")

def make_leather():
    base = Image.new("RGB", (S, S), (88, 58, 36))
    for cells, amp, alpha in [(16, 22, 0.3), (64, 16, 0.22)]:
        n = noise_layer(S, cells, amp).convert("RGB")
        base = Image.blend(base, n, alpha)
    d = ImageDraw.Draw(base, "RGBA")
    # Tiras diagonais do enrolamento
    for i in range(-4, 20):
        y = i * 64
        d.line([0, y, S, y + 128], fill=(52, 34, 20, 150), width=7)
        d.line([0, y + 9, S, y + 137], fill=(120, 84, 52, 90), width=3)
    base.save("Coliseu3D/assets/tex/espada_couro_albedo.png")
    rough = Image.new("L", (S, S), 205)
    rough = Image.blend(rough, noise_layer(S, 64, 24), 0.35)
    rough.save("Coliseu3D/assets/tex/espada_couro_rough.png")

def make_crack():
    # Rachadura radial para decal de impacto (alfa)
    img = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = cy = 256
    for i in range(14):
        ang = (i / 14.0) * 6.283 + random.uniform(-0.15, 0.15)
        length = random.uniform(120, 240)
        x, y = cx, cy
        steps = 6
        for s in range(steps):
            nx = x + (length / steps) * __import__("math").cos(ang + random.uniform(-0.2, 0.2))
            ny = y + (length / steps) * __import__("math").sin(ang + random.uniform(-0.2, 0.2))
            w = max(1, int(5 * (1 - s / steps)))
            d.line([x, y, nx, ny], fill=(18, 16, 20, 235), width=w)
            x, y = nx, ny
    d.ellipse([cx - 26, cy - 26, cx + 26, cy + 26], fill=(14, 12, 16, 240))
    img = img.filter(ImageFilter.GaussianBlur(0.6))
    img.save("Coliseu3D/assets/tex/impacto_rachadura.png")

make_steel()
make_leather()
make_crack()
print("TEXTURES_OK")
