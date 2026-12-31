"""ตราบอกชนิดอาคารที่ลอยเหนือหลังคา (T120 แบบ A): สีพื้นบอกหมวด รูปขาวบอกว่าเป็นอาคารอะไร
รัน: python tools/ui/signs.py        ต้องมี pillow แล้ว godot --headless --path . --import
ผล: assets/ui/signs/<ชนิดอาคาร>.png ภาพ 120x144 พิกัดในโค้ดเป็น 0 ถึง 100 แกน y ชี้ลง"""
import os
from PIL import Image, ImageDraw, ImageFilter
from glyphs import SETTINGS

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets/ui/signs')
Z = 8
WHITE = (255, 253, 246)
TOWN, FOOD, WORK, CARE, GUARD, FUN = (196, 146, 40), (92, 150, 58), (190, 108, 52), (62, 132, 178), (178, 66, 62), (150, 92, 170)


class P:
    """กระดาษ 100x100"""
    def __init__(s,fg,bg): s.im=Image.new('RGBA',(100*Z,100*Z)); s.d=ImageDraw.Draw(s.im); s.fg=fg; s.bg=bg
    def c(s,x): return s.bg if x else s.fg
    def poly(s,pts,x=0): s.d.polygon([(a*Z,b*Z) for a,b in pts],fill=s.c(x))
    def el(s,x0,y0,x1,y1,x=0): s.d.ellipse((x0*Z,y0*Z,x1*Z,y1*Z),fill=s.c(x))
    def box(s,x0,y0,x1,y1,r=3,x=0): s.d.rounded_rectangle((x0*Z,y0*Z,x1*Z,y1*Z),r*Z,fill=s.c(x))
    def line(s,pts,w,x=0):
        s.d.line([(a*Z,b*Z) for a,b in pts],fill=s.c(x),width=int(w*Z),joint='curve')
        for a,b in pts: s.el(a-w/2,b-w/2,a+w/2,b+w/2,x)
    def arc(s,x0,y0,x1,y1,a,b,w,x=0): s.d.arc((x0*Z,y0*Z,x1*Z,y1*Z),a,b,fill=s.c(x),width=int(w*Z))
def town_hall(p):
    p.poly([(10,38),(50,12),(90,38)]); p.box(12,40,88,48,1); p.box(10,82,90,92,2)
    for x in (18,38,54,74): p.box(x,50,x+9,80,1)
def infirmary(p): p.box(37,12,63,88,5); p.box(12,37,88,63,5)
def bakery(p):
    p.el(8,34,92,84); p.box(12,56,88,84,10)
    for x in (30,48,66): p.line([(x+6,44),(x-4,60)],6,1)
def tavern(p):
    p.box(20,32,66,90,6); p.arc(54,42,90,78,-90,90,9)
    for x,y,r in ((26,28,12),(42,22,14),(60,28,12)): p.el(x-r,y-r,x+r,y+r)
    for x in (32,43,54): p.box(x-2.5,46,x+2.5,80,2,1)
def smithy(p):
    p.poly([(6,30),(30,30),(30,26),(92,26),(92,40),(72,52),(64,54),(64,68),(78,80),(78,90),(24,90),(24,80),(40,68),(40,54),(26,50)])
def school(p):
    p.poly([(8,24),(30,20),(47,28),(47,82),(30,74),(8,78)]); p.poly([(92,24),(70,20),(53,28),(53,82),(70,74),(92,78)])
    for y in (38,50,62): p.line([(17,y),(37,y+1)],3.4,1); p.line([(63,y+1),(83,y)],3.4,1)
def storehouse(p):
    p.box(12,18,88,88,4); p.box(20,26,80,80,2,1); p.line([(24,30),(76,76)],10); 
    p.box(12,46,20,60,0); p.box(20,30,80,34,0,0); p.box(20,72,80,76,0,0)
def watchtower(p):
    p.poly([(20,30),(50,6),(80,30)]); p.box(26,33,74,54,2); p.box(43,38,57,50,2,1); p.poly([(34,57),(66,57),(72,92),(28,92)]); p.box(18,52,82,58,1)
def chapel(p):
    p.el(44,8,56,20); p.poly([(28,74),(32,40),(38,26),(50,18),(62,26),(68,40),(72,74)]); p.box(18,72,82,82,4); p.el(41,80,59,96)
def tailor(p):
    p.line([(30,12),(66,66)],9); p.line([(70,12),(34,66)],9)
    p.el(14,60,44,90); p.el(56,60,86,90); p.el(22,68,36,82,1); p.el(64,68,78,82,1)
def woodcutter(p):
    p.line([(28,90),(64,18)],10); p.poly([(50,22),(62,6),(80,16),(94,38),(88,56),(70,44),(56,40)])
def farm(p):
    p.line([(50,94),(50,20)],5); p.el(43,4,57,28)
    for y in (24,40,56):
        for s in (-1,1): p.poly([(50,y+18),(50+s*10,y+2),(50+s*28,y-6),(50+s*26,y+10),(50+s*14,y+20)])
def fishery(p):
    p.el(8,28,76,72); p.poly([(66,50),(94,26),(90,50),(94,74)]); p.el(20,42,29,51,1); p.arc(26,30,52,70,-60,60,4,1)
def hunter(p):
    p.arc(4,8,72,92,-80,80,9); p.line([(44,10),(44,90)],3.4); p.line([(10,50),(84,50)],6); p.poly([(94,50),(76,38),(76,62)]); p.poly([(6,40),(20,50),(6,60),(12,50)])
def potion_shop(p):
    p.box(38,8,62,18,3); p.box(42,16,58,42,1); p.el(18,34,82,94); p.el(28,44,72,84,1); p.poly([(28,64),(72,64),(66,80),(50,85),(34,80)]); p.el(52,50,60,58)

def quarry(p):
    p.line([(26,90),(62,30)],9); p.arc(4,14,96,110,215,325,11)
def orchard(p):
    p.el(16,32,56,88); p.el(44,32,84,88); p.box(34,40,66,84,8); p.line([(50,36),(54,14)],5); p.poly([(56,26),(66,10),(88,10),(78,26)])
def training_yard(p):
    for s in (1,-1):
        x=lambda v: 50+s*v
        p.line([(x(-34),12),(x(22),70)],9); p.line([(x(8),80),(x(32),56)],7); p.line([(x(24),72),(x(36),86)],8)
def arena(p):
    p.el(6,46,94,92); p.el(18,54,82,84,1)
    for s in (1,-1):
        x=lambda v: 50+s*v
        p.line([(x(-26),6),(x(14),58)],8); p.line([(x(2),62),(x(24),44)],6)
def pasture(p):
    for x,y,r in ((36,46,18),(54,38,18),(70,48,17),(44,60,17),(62,60,17)): p.el(x-r,y-r,x+r,y+r)
    p.el(8,34,34,64); p.line([(38,70),(38,90)],7); p.line([(66,70),(66,90)],7); p.el(15,44,21,50,1)
def weaver(p):
    p.box(22,8,78,22,5); p.box(22,78,78,92,5); p.box(30,24,70,76,3)
    for y in (32,43,54,65): p.line([(31,y+4),(69,y-2)],3,1)
def mine(p):
    p.poly([(14,40),(86,40),(76,74),(24,74)]); p.el(24,72,42,90); p.el(58,72,76,90); p.poly([(24,36),(34,18),(48,24),(54,12),(70,20),(76,36)])
def theater(p):
    p.poly([(14,16),(50,22),(86,16),(84,54),(70,80),(50,92),(30,80),(16,54)]); p.arc(26,34,44,50,190,350,5,1); p.arc(56,34,74,50,190,350,5,1); p.arc(30,42,70,78,20,160,6,1)
def castle(p):
    p.box(14,40,86,90,1); p.box(10,20,34,90,1); p.box(66,20,90,90,1)
    for x in (10,20.5,66,76.5): p.box(x,10,x+6.5+(0 if x in (10,66) else 7),26,0)
    for x in (40,54): p.box(x,30,x+7,44,0)
    p.el(40,56,60,76,1); p.box(40,66,60,91,0,1)
def kitchen(p):
    p.el(14,20,48,54); p.el(52,20,86,54); p.el(30,8,70,50); p.box(26,44,74,70,2); p.box(26,75,74,88,3)
def carver(p):
    p.line([(18,86),(48,52)],13); p.poly([(44,46),(56,58),(90,20),(80,10)]); p.line([(60,86),(88,86)],6); p.line([(68,74),(84,70)],5)
def armory(p):
    p.poly([(50,8),(86,20),(84,54),(70,78),(50,92),(30,78),(16,54),(14,20)]); p.poly([(50,20),(50,80),(34,68),(26,50),(25,28)],1)
def herbalist(p):
    p.poly([(12,46),(88,46),(80,70),(64,80),(66,90),(34,90),(36,80),(20,70)]); p.line([(56,42),(80,10)],9); p.poly([(20,40),(14,18),(34,20),(44,40)])
def bell_hall(p):
    p.poly([(50,6),(62,28),(76,44),(78,66),(66,86),(50,92),(34,86),(22,66),(26,46),(38,40)]); p.poly([(50,46),(62,64),(60,80),(50,86),(40,80),(38,64)],1)
def guard_hall(p):
    p.poly([(50,6),(88,18),(86,54),(72,78),(50,94),(28,78),(14,54),(12,18)]); p.box(44,24,56,76,1,1); p.box(28,38,72,50,1,1)
def guild_hall(p):
    p.poly([(50,8),(61,37),(92,38),(67,57),(76,88),(50,70),(24,88),(33,57),(8,38),(39,37)])
KIND = {'town_hall': TOWN, 'castle': TOWN, 'storehouse': TOWN, 'guild_hall': TOWN,
        'farm': FOOD, 'hunter': FOOD, 'fishery': FOOD, 'orchard': FOOD, 'pasture': FOOD, 'bakery': FOOD, 'kitchen': FOOD,
        'woodcutter': WORK, 'quarry': WORK, 'mine': WORK, 'smithy': WORK, 'weaver': WORK, 'carver': WORK, 'tailor': WORK, 'armory': WORK,
        'school': CARE, 'infirmary': CARE, 'herbalist': CARE, 'potion_shop': CARE, 'chapel': CARE,
        'tavern': FUN, 'theater': FUN, 'watchtower': GUARD, 'guard_hall': GUARD, 'training_yard': GUARD, 'arena': GUARD, 'bell_hall': GUARD}


def badge(kind):
    color = KIND[kind]
    edge = tuple(int(v * 0.62) for v in color)
    im = Image.new('RGBA', (60 * Z, 72 * Z), edge + (0,))
    d = ImageDraw.Draw(im)
    d.polygon([(22 * Z, 46 * Z), (38 * Z, 46 * Z), (30 * Z, 61 * Z)], fill=edge + (255,))
    for inset, fill in ((0, edge), (2.5, WHITE), (5, color)):
        d.ellipse(((6 + inset) * Z, (4 + inset) * Z, (54 - inset) * Z, (52 - inset) * Z), fill=fill + (255,))
    pen = P(WHITE + (255,), color + (255,))
    globals()[kind](pen)
    symbol = pen.im.resize((26 * Z, 26 * Z), Image.LANCZOS)
    im.alpha_composite(symbol, (17 * Z, 15 * Z))
    shade = im.getchannel('A').filter(ImageFilter.GaussianBlur(1.5 * Z)).point(lambda v: int(v * 0.45))
    back = Image.new('RGBA', im.size, (15, 18, 26, 0))
    back.putalpha(shade)
    out = Image.new('RGBA', im.size, (15, 18, 26, 0))
    out.alpha_composite(back, (0, int(1.5 * Z)))
    out.alpha_composite(im)
    return out.resize((120, 144), Image.LANCZOS)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for kind in KIND:
        path = os.path.join(OUT, kind + '.png')
        badge(kind).save(path)
        if not os.path.exists(path + '.import'):
            open(path + '.import', 'w').write(SETTINGS)
    print(len(KIND), 'signs')
