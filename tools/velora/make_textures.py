# Texturas PBR do Coliseu de Velora v2 (numpy+PIL).
# Cada conjunto nasce de um height-field: dele derivam normal (Sobel),
# AO de cavidade, roughness com variacao e albedo com desgaste coerente.
# Saida: Coliseu3D/assets/tex/  (albedo sRGB; normal/ORM Non-Color)
import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

random.seed(1403)
np.random.seed(1403)
OUT = "/home/hatch/workspace/edenfight/Coliseu3D/assets/tex/"

# ------------------------------------------------------------ ruido tileavel
def lattice_noise(size, period, rng):
    """Value noise periodico: lattice com wrap -> tileavel."""
    lat = rng.random((period, period))
    xs = np.linspace(0, period, size, endpoint=False)
    x0 = np.floor(xs).astype(int) % period
    x1 = (x0 + 1) % period
    fx = xs - np.floor(xs)
    fx = fx * fx * (3 - 2 * fx)
    top = lat[np.ix_(x0, x0)] * (1 - fx)[None, :] + lat[np.ix_(x0, x1)] * fx[None, :]
    bot = lat[np.ix_(x1, x0)] * (1 - fx)[None, :] + lat[np.ix_(x1, x1)] * fx[None, :]
    return top * (1 - fx)[:, None] + bot * fx[:, None]

def fbm(size, base_period, octaves, rng, gain=0.55):
    out = np.zeros((size, size))
    amp, tot, p = 1.0, 0.0, base_period
    for _ in range(octaves):
        out += amp * lattice_noise(size, p, rng)
        tot += amp
        amp *= gain
        p *= 2
    return out / tot

def blur_wrap(a, radius):
    """Blur gaussiano com wrap (tileavel) via FFT."""
    fy = np.fft.fftfreq(a.shape[0])[:, None]
    fx = np.fft.fftfreq(a.shape[1])[None, :]
    k = np.exp(-2 * (np.pi ** 2) * (radius ** 2) * (fx ** 2 + fy ** 2))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * k))

def blur_edge(a, radius):
    """Blur com clamp de borda (texturas unicas)."""
    im = Image.fromarray(((a - a.min()) / max(1e-6, a.max() - a.min()) * 255).astype(np.uint8))
    im = im.filter(ImageFilter.GaussianBlur(radius))
    return np.asarray(im).astype(np.float64) / 255.0 * (a.max() - a.min()) + a.min()

def height_to_normal(h, strength=2.0, tileable=True):
    if tileable:
        gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
        gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    else:
        gy, gx = np.gradient(h)
    nx, ny, nz = -gx * strength, gy * strength, np.ones_like(h)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    n = np.stack([nx / ln, ny / ln, nz / ln], -1)
    return ((n * 0.5 + 0.5) * 255).astype(np.uint8)

def cavity_ao(h, radius=6.0, strength=1.4, tileable=True):
    b = blur_wrap(h, radius) if tileable else blur_edge(h, radius)
    ao = np.clip(1.0 - (b - h) * strength, 0.25, 1.0)
    return ao

def curvature(h, tileable=True):
    if tileable:
        lap = (np.roll(h, -1, 1) + np.roll(h, 1, 1) + np.roll(h, -1, 0) + np.roll(h, 1, 0) - 4 * h)
    else:
        lap = np.zeros_like(h)
        lap[1:-1, 1:-1] = (h[1:-1, 2:] + h[1:-1, :-2] + h[2:, 1:-1] + h[:-2, 1:-1] - 4 * h[1:-1, 1:-1])
    return lap

def save_rgb(arr, name):
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).save(OUT + name)
    print("tex", name)

def pack_orm(ao, rough, metal, name):
    orm = np.stack([ao * 255, np.clip(rough, 0, 1) * 255, np.clip(metal, 0, 1) * 255], -1)
    save_rgb(orm, name)

# ------------------------------------------------------------ pedra (tileavel)
def stone_set(size, name, base_rgb, block_h, block_w, crack_n, vein_n, rough_base=0.92):
    rng = np.random.default_rng(1403)
    H = np.zeros((size, size))
    tint = np.zeros((size, size))          # variacao por bloco (valor)
    warm = fbm(size, 4, 3, rng)             # manchas quentes/frias suaves
    rows = size // block_h
    cols = size // block_w
    bevel = max(3, block_h // 14)
    mortar = 0.30
    for r in range(rows):
        off = (block_w // 2) if (r % 2) else 0
        for c in range(-1, cols + 1):
            x0 = c * block_w + off
            y0 = r * block_h
            face_h = 0.86 + rng.random() * 0.14
            t = rng.random()
            for yy in range(y0, y0 + block_h):
                dy = min(yy - y0, y0 + block_h - 1 - yy)
                for xx in range(x0, x0 + block_w):
                    dx = min(xx - x0, x0 + block_w - 1 - xx)
                    d = min(dx, dy)
                    edge = min(1.0, d / bevel)
                    edge = edge * edge * (3 - 2 * edge)
                    xw, yw = xx % size, yy % size
                    H[yw, xw] = mortar + (face_h - mortar) * edge
                    tint[yw, xw] = t
    # micro relevo + lascas
    H += (fbm(size, 32, 4, rng) - 0.5) * 0.10
    H += (fbm(size, 128, 2, rng) - 0.5) * 0.05
    chip = fbm(size, 64, 3, rng)
    H -= np.clip(chip - 0.72, 0, 1) * 0.35
    # rachaduras esculpidas
    crack_mask = np.zeros((size, size))
    for _ in range(crack_n):
        x, y = rng.integers(0, size, 2)
        ang = rng.random() * math.tau
        for _ in range(rng.integers(18, 46)):
            ang += rng.normal(0, 0.35)
            x = int(x + math.cos(ang) * rng.uniform(2, 5)) % size
            y = int(y + math.sin(ang) * rng.uniform(2, 5)) % size
            crack_mask[y, x] = 1.0
    crack_mask = blur_wrap(crack_mask, 0.8)
    H -= crack_mask * 0.22
    # veios de cristal sutis
    vein_mask = np.zeros((size, size))
    for _ in range(vein_n):
        x, y = rng.integers(0, size, 2)
        ang = rng.random() * math.tau
        for _ in range(rng.integers(24, 60)):
            ang += rng.normal(0, 0.18)
            x = int(x + math.cos(ang) * rng.uniform(2, 4)) % size
            y = int(y + math.sin(ang) * rng.uniform(2, 4)) % size
            vein_mask[y, x] = 1.0
    vein_mask = blur_wrap(vein_mask, 0.7)
    H += vein_mask * 0.03
    # ---- albedo
    base = np.array(base_rgb, dtype=np.float64)
    val = 0.80 + tint * 0.34                      # cada bloco um valor
    val *= 0.88 + fbm(size, 16, 4, rng) * 0.24    # variacao ampla
    val *= 0.94 + fbm(size, 96, 2, rng) * 0.12    # grao fino
    ao = cavity_ao(H, 5.0, 1.5)
    alb = base[None, None, :] * val[:, :, None]
    alb *= (0.72 + 0.28 * ao)[:, :, None]          # sujeira nas cavidades
    warm_shift = (warm - 0.5) * 0.10
    alb[:, :, 0] *= 1.0 + warm_shift
    alb[:, :, 2] *= 1.0 - warm_shift * 0.8
    alb *= (1.0 - crack_mask[:, :, None] * 0.45)
    vein_col = np.array([0.52, 0.34, 0.78])
    alb = alb * (1 - vein_mask[:, :, None] * 0.55) + vein_col[None, None, :] * vein_mask[:, :, None] * 0.55
    save_rgb(alb * 255, name + "_albedo.png")
    save_rgb(height_to_normal(H, 1.3), name + "_normal.png")
    rough = rough_base - (H - mortar) * 0.10 + (fbm(size, 48, 3, rng) - 0.5) * 0.12 + crack_mask * 0.06
    rough = np.clip(rough, 0.55, 1.0)
    pack_orm(ao, rough, np.zeros_like(H), name + "_orm.png")
    em = np.zeros((size, size, 3))
    em[:, :, 0] = vein_mask * 0.30
    em[:, :, 1] = vein_mask * 0.12
    em[:, :, 2] = vein_mask * 0.55
    save_rgb(em * 255, name + "_emissive.png")
    return H

# ------------------------------------------------------------ topo da plataforma (unico, 2048)
def platform_top(size=2048):
    rng = np.random.default_rng(777)
    H = np.full((size, size), 0.30)
    tint = np.zeros((size, size))
    cells = 4
    cw = size // cells
    bevel = 14
    for r in range(cells):
        for c in range(cells):
            x0, y0 = c * cw, r * cw
            face_h = 0.88 + rng.random() * 0.12
            t = rng.random()
            yy, xx = np.mgrid[y0:y0 + cw, x0:x0 + cw]
            d = np.minimum(np.minimum(xx - x0, x0 + cw - 1 - xx), np.minimum(yy - y0, y0 + cw - 1 - yy))
            edge = np.clip(d / bevel, 0, 1)
            edge = edge * edge * (3 - 2 * edge)
            H[y0:y0 + cw, x0:x0 + cw] = 0.30 + (face_h - 0.30) * edge
            tint[y0:y0 + cw, x0:x0 + cw] = t
    H += (fbm(size, 64, 4, rng) - 0.5) * 0.06
    H += (fbm(size, 256, 2, rng) - 0.5) * 0.03
    chip = fbm(size, 128, 3, rng)
    H -= np.clip(chip - 0.74, 0, 1) * 0.25
    # runa esculpida
    rune = np.zeros((size, size))
    yy, xx = np.mgrid[0:size, 0:size]
    cx = cy = size / 2
    dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    ang = np.arctan2(yy - cy, xx - cx)
    def groove(mask, depth=0.16):
        return mask * depth
    rune += groove(np.exp(-((dist - 860) ** 2) / (2 * 9 ** 2)))
    rune += groove(np.exp(-((dist - 660) ** 2) / (2 * 7 ** 2)))
    rune += groove(np.exp(-((dist - 300) ** 2) / (2 * 6 ** 2)))
    ticks = ((np.cos(ang * 24) > 0.86) & (dist > 675) & (dist < 845)).astype(float)
    rune += groove(ticks, 0.12)
    ticks2 = ((np.cos(ang * 12 + 0.26) > 0.90) & (dist > 315) & (dist < 640)).astype(float)
    rune += groove(ticks2, 0.10)
    for i in range(8):
        a = math.tau * i / 8
        nx, ny = cx + 480 * math.cos(a), cy + 480 * math.sin(a)
        nd = np.sqrt((xx - nx) ** 2 + (yy - ny) ** 2)
        rune += groove(np.exp(-((nd - 34) ** 2) / (2 * 5 ** 2)), 0.14)
        rune += groove(np.exp(-(nd ** 2) / (2 * 10 ** 2)), 0.10)
    rune += groove(np.exp(-(dist ** 2) / (2 * 52 ** 2)), 0.12)
    rune = np.clip(rune, 0, 0.22)
    H -= rune
    # rachaduras
    crack_mask = np.zeros((size, size))
    for _ in range(26):
        x, y = rng.integers(0, size, 2)
        a = rng.random() * math.tau
        for _ in range(rng.integers(30, 90)):
            a += rng.normal(0, 0.3)
            x = int(np.clip(x + math.cos(a) * rng.uniform(3, 7), 0, size - 1))
            y = int(np.clip(y + math.sin(a) * rng.uniform(3, 7), 0, size - 1))
            crack_mask[y, x] = 1.0
    crack_mask = blur_edge(crack_mask, 1.0)
    H -= crack_mask * 0.14
    # ---- albedo
    base = np.array([0.46, 0.44, 0.42])
    val = 0.82 + tint * 0.30
    val *= 0.90 + fbm(size, 24, 4, rng) * 0.20
    val *= 0.95 + fbm(size, 192, 2, rng) * 0.10
    ao = cavity_ao(H, 8.0, 1.6, tileable=False)
    alb = base[None, None, :] * val[:, :, None]
    alb *= (0.70 + 0.30 * ao)[:, :, None]
    alb *= (1.0 - crack_mask[:, :, None] * 0.4)
    alb *= (1.0 - np.clip(rune * 2.2, 0, 1)[:, :, None] * 0.35)
    save_rgb(alb * 255, "platform_top_albedo.png")
    save_rgb(height_to_normal(H, 3.0, tileable=False), "platform_top_normal.png")
    # centro polido pelo uso, juntas asperas
    polish = np.exp(-(dist ** 2) / (2 * 620 ** 2))
    rough = 0.90 - polish * 0.28 - (H - 0.3) * 0.08 + (fbm(size, 96, 3, rng) - 0.5) * 0.10
    rough = np.clip(rough, 0.45, 1.0)
    pack_orm(ao, rough, np.zeros_like(H), "platform_top_orm.png")
    em = np.zeros((size, size, 3))
    rm = np.clip(rune * 4.5, 0, 1)
    em[:, :, 0] = rm * 0.62
    em[:, :, 1] = rm * 0.30
    em[:, :, 2] = rm * 1.0
    save_rgb(em * 255, "platform_top_emissive.png")
    np.save(OUT + "platform_height.npy", H.astype(np.float32))

# ------------------------------------------------------------ piso arruinado (tileavel)
def floor_ruin(size=1024):
    rng = np.random.default_rng(99)
    # celulas irregulares via grade jitterada
    n = 6
    pts = []
    for i in range(n):
        for j in range(n):
            pts.append(((i + 0.5 + rng.uniform(-0.28, 0.28)) * size / n,
                        (j + 0.5 + rng.uniform(-0.28, 0.28)) * size / n))
    yy, xx = np.mgrid[0:size, 0:size]
    dmin = np.full((size, size), 1e9)
    d2 = np.full((size, size), 1e9)
    cell_id = np.zeros((size, size), dtype=int)
    for k, (px, py) in enumerate(pts):
        for ox in (-size, 0, size):
            for oy in (-size, 0, size):
                d = (xx - px - ox) ** 2 + (yy - py - oy) ** 2
                upd = d < dmin
                d2 = np.where(upd, dmin, np.minimum(d2, d))
                cell_id = np.where(upd, k, cell_id)
                dmin = np.where(upd, d, dmin)
    gap = np.clip((np.sqrt(d2) - np.sqrt(dmin)) / 14.0, 0, 1)
    gap = gap * gap * (3 - 2 * gap)
    cell_h = np.array([0.80 + rng.random() * 0.2 for _ in pts])[cell_id]
    cell_t = np.array([rng.random() for _ in pts])[cell_id]
    H = 0.22 + (cell_h - 0.22) * gap
    H += (fbm(size, 48, 4, rng) - 0.5) * 0.09
    peb = fbm(size, 160, 2, rng)
    H += np.clip(peb - 0.68, 0, 1) * 0.18 * (1 - gap)   # pedrinhas nas juntas
    crack_mask = np.zeros((size, size))
    for _ in range(30):
        x, y = rng.integers(0, size, 2)
        a = rng.random() * math.tau
        for _ in range(rng.integers(16, 50)):
            a += rng.normal(0, 0.4)
            x = int(x + math.cos(a) * rng.uniform(2, 5)) % size
            y = int(y + math.sin(a) * rng.uniform(2, 5)) % size
            crack_mask[y, x] = 1.0
    crack_mask = blur_wrap(crack_mask, 0.8)
    H -= crack_mask * 0.18
    base = np.array([0.40, 0.38, 0.36])
    val = 0.80 + cell_t * 0.32
    val *= 0.88 + fbm(size, 20, 4, rng) * 0.24
    ao = cavity_ao(H, 6.0, 1.7)
    alb = base[None, None, :] * val[:, :, None]
    dirt = (1 - gap)
    dirt_col = np.array([0.30, 0.25, 0.20])
    alb = alb * (1 - dirt[:, :, None] * 0.65) + dirt_col[None, None, :] * dirt[:, :, None] * 0.65
    alb *= (0.70 + 0.30 * ao)[:, :, None]
    alb *= (1.0 - crack_mask[:, :, None] * 0.4)
    save_rgb(alb * 255, "floor_ruin_albedo.png")
    save_rgb(height_to_normal(H, 2.0), "floor_ruin_normal.png")
    rough = np.clip(0.94 - (H - 0.22) * 0.08 + dirt * 0.05 + (fbm(size, 64, 3, rng) - 0.5) * 0.1, 0.6, 1.0)
    pack_orm(ao, rough, np.zeros_like(H), "floor_ruin_orm.png")

# ------------------------------------------------------------ pedra fina (estatua, tileavel)
def statue_stone(size=1024):
    rng = np.random.default_rng(31)
    H = 0.55 + (fbm(size, 24, 4, rng) - 0.5) * 0.16
    streaks = fbm(size, 8, 2, rng)
    streaks = np.repeat(streaks[:1, :], size, axis=0) * 0.0 + fbm(size, 256, 1, rng)
    col_noise = lattice_noise(size, 64, rng)
    col_noise = np.repeat(col_noise[:1, :], size, axis=0)
    H -= np.clip(col_noise - 0.62, 0, 1) * 0.10 * fbm(size, 16, 2, rng)
    pits = fbm(size, 192, 2, rng)
    H -= np.clip(pits - 0.72, 0, 1) * 0.22
    base = np.array([0.52, 0.50, 0.47])
    val = 0.86 + fbm(size, 20, 4, rng) * 0.22
    val *= 0.96 + fbm(size, 160, 2, rng) * 0.08
    ao = cavity_ao(H, 4.0, 1.3)
    alb = base[None, None, :] * val[:, :, None]
    alb *= (0.74 + 0.26 * ao)[:, :, None]
    alb *= (1.0 - np.clip(col_noise - 0.62, 0, 1)[:, :, None] * 0.18)
    save_rgb(alb * 255, "statue_stone_albedo.png")
    save_rgb(height_to_normal(H, 1.8), "statue_stone_normal.png")
    rough = np.clip(0.88 + (fbm(size, 64, 3, rng) - 0.5) * 0.14 - (H - 0.55) * 0.15, 0.6, 1.0)
    pack_orm(ao, rough, np.zeros_like(H), "statue_stone_orm.png")
    np.save(OUT + "statue_height.npy", H.astype(np.float32))

# ------------------------------------------------------------ metal escuro (tileavel)
def metal_set(size=512):
    rng = np.random.default_rng(55)
    H = 0.5 + (fbm(size, 40, 4, rng) - 0.5) * 0.22
    dents = fbm(size, 28, 2, rng)
    H -= np.clip(dents - 0.66, 0, 1) * 0.3
    curv = curvature(H)
    edge = np.clip(curv * 6.0, 0, 1)
    base = np.array([0.16, 0.15, 0.16])
    val = 0.85 + fbm(size, 32, 3, rng) * 0.3
    alb = base[None, None, :] * val[:, :, None]
    alb += edge[:, :, None] * np.array([0.20, 0.19, 0.18])[None, None, :]
    rust = np.clip(fbm(size, 48, 3, rng) - 0.62, 0, 1) * 1.6
    alb = alb * (1 - rust[:, :, None] * 0.6) + np.array([0.32, 0.18, 0.10])[None, None, :] * rust[:, :, None] * 0.6
    ao = cavity_ao(H, 3.0, 1.2)
    alb *= (0.78 + 0.22 * ao)[:, :, None]
    save_rgb(alb * 255, "metal_albedo.png")
    save_rgb(height_to_normal(H, 2.0), "metal_normal.png")
    rough = np.clip(0.55 - edge * 0.25 + rust * 0.4 + (fbm(size, 64, 2, rng) - 0.5) * 0.15, 0.25, 1.0)
    metal = np.clip(0.92 - rust * 0.9, 0, 1)
    pack_orm(ao, rough, metal, "metal_orm.png")

# ------------------------------------------------------------ madeira (tileavel)
def wood_set(size=512):
    rng = np.random.default_rng(71)
    yy, xx = np.mgrid[0:size, 0:size]
    grain = np.sin((yy * 0.9 + fbm(size, 24, 3, rng) * 26) * 0.55)
    H = 0.5 + grain * 0.06 + (fbm(size, 64, 3, rng) - 0.5) * 0.10
    base = np.array([0.30, 0.21, 0.14])
    val = 0.82 + (grain * 0.5 + 0.5) * 0.22 + (fbm(size, 32, 3, rng) - 0.5) * 0.18
    ao = cavity_ao(H, 3.0, 1.1)
    alb = base[None, None, :] * val[:, :, None] * (0.8 + 0.2 * ao)[:, :, None]
    save_rgb(alb * 255, "wood_albedo.png")
    save_rgb(height_to_normal(H, 1.6), "wood_normal.png")
    rough = np.clip(0.82 + (fbm(size, 48, 2, rng) - 0.5) * 0.12, 0.6, 1.0)
    pack_orm(ao, rough, np.zeros_like(H), "wood_orm.png")

# ------------------------------------------------------------ brasas (emissivo)
def coals(size=256):
    rng = np.random.default_rng(17)
    cells = fbm(size, 20, 2, rng)
    crack = np.clip(1.0 - np.abs(cells - 0.5) * 6.0, 0, 1)
    H = 0.5 + cells * 0.3 - crack * 0.25
    alb = np.zeros((size, size, 3))
    v = 0.06 + fbm(size, 64, 3, rng) * 0.10
    alb[:, :, 0] = v * 1.2
    alb[:, :, 1] = v * 0.8
    alb[:, :, 2] = v * 0.7
    save_rgb(alb * 255, "coals_albedo.png")
    save_rgb(height_to_normal(H, 2.2), "coals_normal.png")
    ao = cavity_ao(H, 3.0, 1.2)
    rough = np.clip(0.92 - crack * 0.15, 0.6, 1.0)
    pack_orm(ao, rough, np.zeros_like(H), "coals_orm.png")
    em = np.zeros((size, size, 3))
    em[:, :, 0] = crack * 1.0
    em[:, :, 1] = crack * 0.34
    em[:, :, 2] = crack * 0.05
    save_rgb(em * 255, "coals_emissive.png")

# ------------------------------------------------------------ estandartes (3 brasões)
def banner_base(W=512, H=768, field=(0.34, 0.06, 0.10)):
    rng = np.random.default_rng(23)
    weave = (np.sin(np.arange(W)[None, :] * 2.1) * 0.5 + np.sin(np.arange(H)[:, None] * 2.3) * 0.5) * 0.03
    val = 0.88 + fbm(512, 10, 3, rng)[:H, :W] * 0.2 if H <= 512 else None
    if val is None:
        big = fbm(1024, 12, 3, rng)
        val = 0.88 + big[:H, :W] * 0.2
    folds = 1.0 + np.sin(np.linspace(0, 9, W))[None, :] * 0.05
    alb = np.zeros((H, W, 3))
    for c in range(3):
        alb[:, :, c] = field[c] * val * folds + weave * 0.4
    img = Image.fromarray(np.clip(alb * 255, 0, 255).astype(np.uint8))
    return img

def banner_finish(img, name):
    W, H = img.size
    d = ImageDraw.Draw(img, "RGBA")
    gold = (216, 170, 70, 255)
    d.rectangle([16, 16, W - 16, H - 16], outline=gold, width=6)
    d.rectangle([32, 32, W - 32, H - 32], outline=gold, width=2)
    # desgaste: manchas claras + rasgos escuros na ponta
    rng = random.Random(5)
    for _ in range(26):
        x, y = rng.randrange(W), rng.randrange(H)
        r = rng.randrange(3, 15)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 240, 220, rng.randrange(4, 12)))
    d.polygon([(0, H), (W // 2, H - 96), (W, H)], fill=(40, 4, 10, 255))
    img.save(OUT + name)
    print("tex", name)

def banner_aldric():
    img = banner_base(field=(0.10, 0.13, 0.30))
    d = ImageDraw.Draw(img)
    gold = (222, 176, 74)
    cx = 256
    # farol dourado: torre afunilada + galeria + chama + raios
    d.polygon([(cx - 52, 560), (cx + 52, 560), (cx + 34, 300), (cx - 34, 300)], fill=gold)
    d.rectangle([cx - 46, 268, cx + 46, 300], fill=gold)
    d.polygon([(cx - 30, 268), (cx + 30, 268), (cx, 196)], fill=gold)
    d.ellipse([cx - 17, 232, cx + 17, 266], fill=(255, 230, 150))
    for s in (-1, 1):
        for k in range(3):
            y = 236 + k * 16
            d.line([(cx + s * 44, y), (cx + s * 150, y - 26 + k * 22)], fill=gold, width=7)
    d.rectangle([cx - 16, 360, cx + 16, 420], fill=(30, 36, 66))
    d.rectangle([cx - 16, 452, cx + 16, 512], fill=(30, 36, 66))
    # ondas na base
    for k in range(2):
        y = 588 + k * 26
        pts = [(x, y + 8 * math.sin(x / 34.0 + k)) for x in range(90, 423, 8)]
        d.line(pts, fill=gold, width=7)
    banner_finish(img, "banner_aldric.png")

def banner_varn():
    img = banner_base(field=(0.34, 0.06, 0.10))
    d = ImageDraw.Draw(img)
    gold = (222, 176, 74)
    # ponte de tres arcos
    d.rectangle([86, 300, 426, 330], fill=gold)
    for px in (86, 226, 366):
        d.rectangle([px, 330, px + 60, 470], fill=gold)
    for ax in (146, 286):
        d.pieslice([ax, 330, ax + 80, 430], 180, 360, fill=(90, 16, 26))
        d.arc([ax, 330, ax + 80, 430], 180, 360, fill=gold, width=6)
    for px in (110, 250, 390):
        d.rectangle([px, 252, px + 12, 300], fill=gold)
    # espada quebrada sobre a ponte
    d.polygon([(256, 120), (272, 176), (262, 252), (250, 252), (240, 176)], fill=gold)
    d.line([(238, 210), (262, 226), (246, 244)], fill=(90, 16, 26), width=6)
    d.rectangle([196, 252, 316, 268], fill=gold)
    d.rectangle([248, 268, 264, 300], fill=gold)
    # rio sob a ponte
    for k in range(2):
        y = 500 + k * 28
        pts = [(x, y + 8 * math.sin(x / 30.0 + k * 1.4)) for x in range(86, 427, 8)]
        d.line(pts, fill=gold, width=7)
    banner_finish(img, "banner_varn.png")

def banner_brynjar():
    img = banner_base(field=(0.08, 0.11, 0.24))
    d = ImageDraw.Draw(img)
    white = (232, 236, 242)
    dark = (20, 24, 40)
    # urso branco rampante (silhueta heraldica conectada)
    d.polygon([(232, 300), (300, 262), (352, 300), (358, 400), (322, 470), (262, 478), (224, 430), (218, 348)], fill=white)  # torso inclinado
    d.ellipse([206, 380, 300, 500], fill=white)                  # quadril
    d.ellipse([308, 200, 404, 292], fill=white)                  # cabeca
    d.polygon([(378, 240), (428, 262), (424, 292), (380, 288)], fill=white)  # focinho
    d.ellipse([314, 190, 348, 224], fill=white)                  # orelha
    d.polygon([(330, 300), (366, 316), (404, 396), (372, 416)], fill=white)  # braco erguido
    d.polygon([(396, 388), (420, 398), (414, 416), (390, 408)], fill=white)  # pata
    d.polygon([(224, 470), (264, 470), (260, 572), (216, 572)], fill=white)  # perna tras
    d.polygon([(292, 462), (330, 466), (328, 572), (288, 572)], fill=white)  # perna frente
    d.polygon([(206, 400), (182, 428), (200, 446), (222, 428)], fill=white)  # rabo
    d.ellipse([356, 240, 370, 254], fill=dark)                   # olho
    d.ellipse([404, 262, 416, 274], fill=dark)                   # nariz
    d.line([(378, 284), (404, 288)], fill=dark, width=4)         # boca
    # flocos de neve
    for (x, y, r) in [(120, 180, 22), (396, 150, 18), (150, 520, 16), (380, 540, 20)]:
        for k in range(3):
            a = math.pi * k / 3
            d.line([(x - r * math.cos(a), y - r * math.sin(a)), (x + r * math.cos(a), y + r * math.sin(a))], fill=white, width=5)
    banner_finish(img, "banner_brynjar.png")

if __name__ == "__main__":
    stone_set(1024, "stone", (0.44, 0.42, 0.40), block_h=128, block_w=256, crack_n=22, vein_n=7)
    stone_set(1024, "stone_dark", (0.34, 0.33, 0.32), block_h=170, block_w=256, crack_n=26, vein_n=5)
    platform_top()
    floor_ruin()
    statue_stone()
    metal_set()
    wood_set()
    coals()
    banner_aldric()
    banner_varn()
    banner_brynjar()
    print("textures v2 ok")
