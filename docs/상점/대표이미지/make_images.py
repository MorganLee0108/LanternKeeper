# 등불지기 - Steam 상점 대표 이미지 합성 (PIL + numpy, 생성형 그림 없음)
import os, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont
A = r"C:\Users\GMLEE\Projects\LanternKeeper\assets"
OUT = os.path.dirname(os.path.abspath(__file__))
load = lambda *p: Image.open(os.path.join(A, *p)).convert("RGBA")
hexc = lambda h: np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], float)
NATURE = load("Backgrounds", "Tilesets", "TilesetNature.png")
tree = lambda x, y, w, h: NATURE.crop((x*16, y*16, (x+w)*16, (y+h)*16))
TREES = [tree(0, 2, 4, 3), tree(2, 0, 2, 2), tree(4, 2, 4, 3), tree(0, 5, 4, 3)]
BOY = load("Actor", "Character", "Boy", "SpriteSheet.png").crop((48, 64, 64, 80))      # 오른쪽으로 손을 내민 동작
LANT = load("Actor", "Monster", "LanternRed", "SpriteSheet.png").crop((16, 0, 32, 16))  # 눈 없는 뒷면 = 종이 등
BOSS = load("Actor", "Boss", "DemonCyclop", "Idle.png").crop((0, 0, 50, 50))
BOSS = BOSS.crop(BOSS.getbbox())
BAYER = np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]]) / 16.0
up = lambda im, k: im.resize((im.width*k, im.height*k), Image.NEAREST)

def warm(im):
    """등: 밝기만 남겨 켜진 등불 색으로"""
    a = np.array(im).astype(float); l = a[..., :3].mean(-1, keepdims=True)
    l = (l - l.min()) / max(1, l.max() - l.min())
    r = np.where(l < .15, hexc("6b2a1a"), np.where(l < .75, hexc("ffb347"), hexc("fff0b8")))
    yy, xx = np.mgrid[0:16, 0:16]
    core = (((xx-7.5)/4.2)**2 + ((yy-8)/4.2)**2 < 1)[..., None] & (l >= .15)
    a[..., :3] = np.where(core, hexc("ffe9a0"), r)
    return Image.fromarray(a.astype("uint8"))

def eye_mask():
    """우두머리 눈: 한가운데의 크림색 점들"""
    a = np.array(BOSS).astype(int); h, w = a.shape[:2]
    m = (a[..., 0] > 200) & (a[..., 1] > 170) & (a[..., 3] > 0)
    yy, xx = np.mgrid[0:h, 0:w]
    return m & (abs(xx - w/2) < 9) & (yy > h*.35) & (yy < h*.75)

def text(t, font, size, k, c0, c1, shadow, outline="0a0716"):
    f = ImageFont.truetype(os.path.join(A, "font", font), size)
    b = f.getbbox(t); m = Image.new("L", (b[2]+4, size+8), 0)
    d = ImageDraw.Draw(m); d.fontmode = "1"; d.text((1, 2), t, 255, f)
    m = m.crop(m.getbbox()); w, h = m.size
    M = np.zeros((h+3, w+3), bool); M[1:h+1, 1:w+1] = np.array(m) > 0
    sh = np.roll(M, (1, 0), (0, 1)) | np.roll(M, (1, 1), (0, 1))
    al = M | sh; o = al.copy()
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1): o |= np.roll(al, (dy, dx), (0, 1))
    r = np.zeros((h+3, w+3, 4)); r[o] = [*hexc(outline), 255]; r[sh] = [*hexc(shadow), 255]
    for y in range(h+3):
        r[y, M[y]] = [*(hexc(c0) + (hexc(c1) - hexc(c0)) * min(1, max(0, (y-1)/(h-1)))), 255]
    return up(Image.fromarray(r.astype("uint8")), k)

TITLE = lambda k: text("등불지기", "Galmuri11-Bold.ttf", 12, k, "fff0b0", "ffb04a", "7a3418")
SUB = lambda k, f="Galmuri11.ttf": text("잊힌 이름의 밤", f, 12, k, "f6e4d0", "f0d0b0", "2a1838")

def scene(name, W, H, p, ground, boy, boss, title=None, sub=None, trees=2, seed=7, clear=None):
    w, h = -(-W//p), -(-H//p); rnd = random.Random(seed)
    yy, xx = np.mgrid[0:h, 0:w].astype(float); by = np.tile(BAYER, (h//4+1, w//4+1))[:h, :w]
    bx, bs = boy; ls = bs // 2
    lx, ly = bx + int(20.5*bs), ground - int(6.5*bs)          # 등불의 중심
    dist = np.hypot(xx-lx, yy-ly) / (bs * 16)
    # 하늘
    k = np.clip(yy/ground, 0, 1); q = np.floor(k*14 + by) / 14
    stops = [(0, "070818"), (.45, "10133a"), (.8, "2a2258"), (1, "4a2c5c")]
    sky = np.stack([np.interp(q, [a for a, _ in stops], [hexc(c)[i] for _, c in stops]) for i in range(3)], -1)
    for _ in range(w*h//900):
        x, y = rnd.randrange(w), int(rnd.random()**1.4 * ground*.8); c = .35 + rnd.random()*.65
        sky[y, x] = sky[y, x]*(1-c) + hexc("fff2d8")*c
    can = Image.fromarray(sky.astype("uint8")).convert("RGBA")
    def hill(base, amp, col, ph):
        a = np.array(can); hh = base + np.sin(np.arange(w)*2.2/w*3 + ph)*amp + np.sin(np.arange(w)*.05+ph)*amp*.25
        a[yy >= np.floor(hh)[None, :]] = [*hexc(col), 255]; return Image.fromarray(a)
    can = hill(ground - h*.20, h*.045, "1a1740", .5)
    # 우두머리: 어둠 속 그림자 + 빛나는 눈
    cx, bot, bk = boss; B = np.array(BOSS).astype(float); em = eye_mask(); lum = B[..., :3].mean(-1, keepdims=True)/255
    S = B.copy(); S[..., :3] = hexc("05040f") + lum*np.array([26, 18, 44.])
    a8 = B[..., 3] > 0; edge = a8 & ~np.roll(a8, 1, 0); S[edge, :3] = hexc("3a3070")
    S[em, :3] = hexc("ff8a3a"); 
    BI = up(Image.fromarray(S.astype("uint8")), bk); ox, oy = cx - BI.width//2, bot - BI.height
    can.alpha_composite(BI, (max(0, ox), max(0, oy)), (max(0, -ox), max(0, -oy))) if ox < w else None
    ey, ex = np.argwhere(em).mean(0); ex, ey = ox + ex*bk, oy + ey*bk
    bossalb = np.zeros((h, w, 4)); T = Image.new("RGBA", (w, h)); T.paste(up(BOSS, bk), (ox, oy)); bossalb = np.array(T).astype(float)
    can = hill(ground - h*.035, h*.012, "0e0c26", 2.0)
    # 숲 그림자 (양옆, 제목·주인공 자리는 비움)
    x = -30*trees
    while x < w:
        t = up(rnd.choice(TREES), trees); c = x + t.width/2
        if clear is None or c < clear[0] or c > clear[1]:
            a = np.array(t).astype(float); l = a[..., :3].mean(-1, keepdims=True)/255
            a[..., :3] = hexc("080718") + l*np.array([12, 12, 30.])
            t = Image.fromarray(a.astype("uint8")); y = ground + 3*trees - t.height
            can.alpha_composite(t.crop((max(0, -x), 0, t.width, t.height)), (max(0, x), max(0, y)))
        x += int(t.width * (.55 + rnd.random()*.35))
    a = np.array(can).astype(float)[..., :3]
    # 땅
    g = yy >= ground; a[g] = hexc("0c0b20")
    for _ in range(w*(h-ground)//70):
        x, y = rnd.randrange(w-3), rnd.randrange(ground, h); a[y, x:x+rnd.randint(1, 3)] = hexc("1c1b3c")
    for _ in range(w//5):
        x = rnd.randrange(w); n = rnd.randint(1, 3); a[ground-n:ground, x] = hexc("0c0b20")
    # 등불빛: 단계로 끊은 빛 (점 무늬로 이어 줌)
    f = np.clip(1 - dist/3.6, 0, 1)**2.1; f = np.floor(f*12 + by)/12
    pool = np.clip(1 - np.hypot((xx-lx)/(bs*30), (yy-ground-bs)/(bs*9)), 0, 1); pool = np.floor(pool*7 + by)/7
    a += f[..., None]*np.array([255, 135, 48.])*.62
    a += (pool*g)[..., None]*np.array([190, 100, 40.])*.75
    vis = (bossalb[..., 3] > 0) & (yy < ground - h*.035); a += (vis*np.clip(1 - dist/4.2, 0, 1)**1.6)[..., None]*bossalb[..., :3]*.30
    ed = np.hypot(xx-ex, yy-ey)/(bk*13); a += (np.floor(np.clip(1-ed, 0, 1)**2*8 + by)/8)[..., None]*np.array([200, 60, 30.])*.45
    can = Image.fromarray(np.clip(a, 0, 255).astype("uint8")).convert("RGBA"); d = ImageDraw.Draw(can)
    # 주인공 + 막대 + 등
    top = ground + bs - 16*bs + bs
    d.ellipse((bx+2*bs, ground+bs*.6, bx+14*bs, ground+bs*2.6), fill=(20, 10, 22, 255))
    for i, (px, py) in enumerate([(13, 9), (14, 8), (15, 7), (16, 6), (17, 5), (18, 4), (19, 4), (20, 4)]):
        d.rectangle((bx+px*bs, top+py*bs, bx+px*bs+bs-1, top+py*bs+bs-1), fill=(122, 70, 40, 255))
        d.rectangle((bx+px*bs, top+py*bs+bs, bx+px*bs+bs-1, top+py*bs+bs+max(1, bs//3)-1), fill=(40, 20, 30, 255))
    b = np.array(BOY).astype(float); fx = np.linspace(.72, 1.12, 16)[None, :, None]; b[..., :3] = np.clip(b[..., :3]*fx*np.array([1.08, .97, .86]), 0, 255)
    can.alpha_composite(up(Image.fromarray(b.astype("uint8")), bs), (bx, top))
    can.alpha_composite(up(warm(LANT), ls), (lx - 8*ls, top + 5*bs))
    # 불티
    for _ in range(int(26 + w/12)):
        an, r = rnd.random()*6.28, rnd.random()**.7 * bs*46
        x, y = int(lx + math.cos(an)*r*1.3), int(ly - abs(math.sin(an))*r); c = 1 if rnd.random() < .6 else 2
        if 0 <= x < w-2 and 0 <= y < h-2:
            al = int(230*(1 - r/(bs*60))); L = Image.new("RGBA", (c, c), (255, 190, 100, al)); can.alpha_composite(L, (x, y))
    can = up(can, p).crop((0, 0, W, H))
    for item, mk in ((title, TITLE), (sub, SUB)):
        if item:
            x, y, k = item; t = mk(k); can.alpha_composite(t, ((W - t.width)//2 if x is None else x, y))
    can.convert("RGB").save(os.path.join(OUT, f"{name}_{W}x{H}.png")); print(name, W, H)

if __name__ == "__main__":
    #      이름        크기       점  땅   주인공(x,배) 우두머리(중심x,바닥,배)  제목(x,y,배)    부제
    scene("header", 920, 430, 2, 192, (212, 4), (372, 192, 5), (36, 44, 10), (44, 188, 4), 2, 7, (90, 330))
    scene("small", 462, 174, 1, 158, (352, 4), (432, 160, 4), (12, 14, 7), (16, 116, 3), 1, 3, (0, 462))
    scene("main", 1232, 706, 2, 312, (196, 6), (456, 312, 8), (56, 64, 12), (66, 238, 5), 3, 11, (120, 560))
    scene("vertical", 748, 896, 2, 402, (52, 6), (232, 396, 7), (None, 52, 13), (None, 236, 5), 3, 5, (60, 340))
    scene("library", 600, 900, 2, 404, (22, 6), (186, 398, 6), (None, 60, 11), (None, 222, 4), 3, 9, (40, 290))
    scene("library_hero", 3840, 1240, 4, 204, (402, 4), (530, 206, 5), None, None, 3, 21, (380, 640))
    L = Image.new("RGBA", (1280, 720)); t, s = TITLE(22), SUB(9)
    y = (720 - t.height - 30 - s.height)//2
    L.alpha_composite(t, ((1280-t.width)//2, y)); L.alpha_composite(s, ((1280-s.width)//2, y + t.height + 30))
    L.save(os.path.join(OUT, "library_logo_1280x720.png")); print("logo", t.size, s.size)
