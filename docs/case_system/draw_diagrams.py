"""Draws the two case-system diagrams for the CDD (2.8): the case structure and
branching cases. White background, hand-drawn look, sized for a portrait doc page.
Run from the project folder: python docs/case_system/draw_diagrams.py"""
from PIL import Image, ImageDraw, ImageFont
import math, random

FONT = 'ui/fonts/CaveatBrush-Regular.ttf'
INK = (25, 23, 20)
GREY = (85, 82, 76)
WHITE = (255, 255, 255)


class Pen:
    def __init__(self, w, h, seed=3):
        random.seed(seed)
        self.im = Image.new('RGB', (w, h), WHITE)
        self.d = ImageDraw.Draw(self.im)

    def font(self, size):
        return ImageFont.truetype(FONT, size)

    def wob(self, pts, width=5):
        self.d.line([(x + random.uniform(-1.5, 1.5), y + random.uniform(-1.5, 1.5)) for x, y in pts],
                    fill=INK, width=width, joint='curve')

    def dline(self, a, b, width=5, dash=18):
        n = max(1, int(math.dist(a, b) / dash))
        for i in range(0, n, 2):
            t0, t1 = i / n, min(1, (i + 1) / n)
            self.d.line([(a[0] + (b[0] - a[0]) * t0, a[1] + (b[1] - a[1]) * t0),
                         (a[0] + (b[0] - a[0]) * t1, a[1] + (b[1] - a[1]) * t1)], fill=INK, width=width)

    def box(self, x0, y0, x1, y1, width=5, r=28, dash=False):
        if not dash:
            self.d.rounded_rectangle((x0, y0, x1, y1), radius=r, outline=INK, width=width)
            return
        for a, b in [((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))]:
            self.dline(a, b, width)

    def arrow(self, x0, y0, x1, y1, width=6, dashed=False):
        (self.dline((x0, y0), (x1, y1), width) if dashed else self.wob([(x0, y0), (x1, y1)], width))
        a = math.atan2(y1 - y0, x1 - x0)
        for s in (2.6, -2.6):
            self.wob([(x1, y1), (x1 + 32 * math.cos(a + s), y1 + 32 * math.sin(a + s))], width)

    def text(self, x, y, s, size, col=INK):
        self.d.text((x, y), s, font=self.font(size), fill=col, anchor='mm')

    def poop(self, x, y, s=1.0):
        """A cartoon soft-serve poop: three stacked tiers and a curled tip, grey fill,
        ink outline and a small shine. (x, y) is the middle; about 34*s wide."""
        fill, shine, w = (125, 118, 110), (235, 232, 226), max(2, round(2.5 * s))
        tiers = [(0, 9, 17, 8), (0, 0, 13, 7), (1, -8, 8, 6)]  # dx, dy, half-width, half-height
        for dx, dy, rx, ry in tiers:
            box = (x + (dx - rx) * s, y + (dy - ry) * s, x + (dx + rx) * s, y + (dy + ry) * s)
            self.d.ellipse(box, fill=fill, outline=INK, width=w)
        # the curled tip, leaning over to one side
        tip = [(x - 4 * s, y - 12 * s), (x - 1 * s, y - 19 * s), (x + 5 * s, y - 22 * s), (x + 9 * s, y - 20 * s),
               (x + 5 * s, y - 17 * s), (x + 6 * s, y - 12 * s)]
        self.d.polygon(tip, fill=fill)
        self.d.line(tip, fill=INK, width=w, joint='curve')
        self.d.arc((x - 9 * s, y - 4 * s, x + 1 * s, y + 4 * s), 190, 260, fill=shine, width=w)

    def poops(self, x, y, n, s=1.0):
        for i in range(n):
            self.poop(x + (i - (n - 1) / 2) * 38 * s, y, s)

    def hat(self, x, y, s=1.0, wacky=False):
        if wacky:
            self.d.polygon([(x - 14 * s, y), (x + 16 * s, y), (x + 10 * s, y - 40 * s), (x - 2 * s, y - 46 * s),
                            (x - 10 * s, y - 30 * s)], fill=INK)
            self.d.ellipse((x - 5 * s, y - 58 * s, x + 7 * s, y - 46 * s), fill=INK)
        else:
            self.d.rectangle((x - 12 * s, y - 30 * s, x + 12 * s, y), fill=INK)
        self.d.rectangle((x - 22 * s, y - 2 * s, x + 22 * s, y + 5 * s), fill=INK)

    def card(self, x, y, name, n, w=120, h=150, size=44, dash=False):
        self.d.line((x - 10, y - h / 2 - 8, x + 10, y - h / 2 - 8), fill=INK, width=10)  # pin
        self.box(x - w, y - h / 2, x + w, y + h / 2, width=4, r=14, dash=dash)
        self.text(x, y - 22, name, size)
        if n:
            self.poops(x, y + 32, n, 1.0)


def structure():
    """Compact enough to sit on a page with text (about 1.3 wide : 1 tall). The doc's
    bold label is the title, so the image has none."""
    p = Pen(1600, 1240)
    # Linear (left) and Finale (right) on one row, the open world below between them.
    p.box(40, 30, 700, 330, r=36)
    p.text(370, 80, 'Linear', 54)
    p.card(200, 205, 'Case 1', 1, w=110)
    p.arrow(318, 205, 420, 205)
    p.card(540, 205, 'Case 2', 2, w=110)
    p.text(370, 305, 'teaches the basics, then night', 34, GREY)
    p.box(900, 30, 1560, 330, r=36)
    p.text(1230, 80, 'Finale: the Pigeon Cabal', 50)
    p.poops(1230, 165, 2)
    p.text(1230, 235, 'one or two cases,', 36, GREY)
    p.text(1230, 280, 'fairly linear and story-focused', 36, GREY)
    # open world
    p.arrow(370, 340, 370, 420)
    p.box(40, 430, 1560, 1130, r=36)
    p.text(800, 480, 'Open world: the case board', 54)
    p.text(800, 530, '15 to 20 cases, picked in any order', 38, GREY)
    xs = [260, 580, 900, 1220]
    for x, (name, n) in zip(xs, [('Case 3', 1), ('Case 4', 2), ('Case 5', 1), ('Case 6', 3)]):
        p.card(x, 650, name, n, w=130, h=140)
    for x, (name, n) in zip(xs, [('Case 7', 2), ('Case 8', 1), ('new case', 1), ('. . .', 0)]):
        p.card(x, 840, name, n, w=130, h=140, dash=(name == 'new case'))
    p.text(800, 960, 'main and wacky solves fill the Cabal bar', 42)
    p.box(250, 995, 1250, 1060, r=24)
    p.d.rounded_rectangle((257, 1002, 760, 1053), radius=18, fill=(70, 66, 60))
    p.text(1320, 1028, '10', 46)
    p.text(800, 1100, 'rewards: hats for Jason  ·  the town changes  ·  new cases can open', 34, GREY)
    # bar full -> finale (up the right side)
    p.arrow(1480, 1000, 1480, 345)
    p.text(1400, 380, 'bar full', 36, GREY)
    p.text(800, 1195, 'poops = difficulty:  1 Easy  ·  2 Medium  ·  3 Hard', 42)
    p.im.save('docs/case_system/case_structure_diagram.png')


def branching():
    p = Pen(1600, 1000)
    p.card(260, 380, 'A case', 2, w=130, h=170, size=48)
    p.text(260, 525, 'leave any time:', 36, GREY)
    p.text(260, 570, 'it stays pinned', 36, GREY)
    # outcomes
    rows = [(230, 'main solve', 'hat', False), (380, 'wacky solve', 'special hat', True), (530, 'wrong answer', 'no hat', None)]
    for y, label, reward, wacky in rows:
        p.arrow(400, 380 + (y - 380) * 0.35, 590, y)
        p.box(600, y - 50, 1000, y + 50, width=4, r=16)
        p.text(760, y, label, 46)
        if wacky is not None:
            p.hat(935, y + 22, 1.0, wacky)
        p.text(1180, y, reward, 40, GREY)
    p.text(1430, 230, 'fills the bar', 38, GREY)
    p.text(1430, 380, 'fills the bar', 38, GREY)
    # all three lead to the town changing
    p.wob([(1010, 230), (1050, 230), (1050, 530), (1010, 530)], 5)
    p.arrow(1050, 535, 1050, 690)
    p.text(1050, 735, 'the town changes', 48)
    p.text(1050, 790, 'who lives where, who is angry, new lines', 36, GREY)
    p.arrow(830, 740, 520, 800, dashed=True)
    p.text(680, 735, 'may open', 36, GREY)
    p.card(380, 840, 'new case', 1, w=120, h=140, size=42, dash=True)
    # no title in the image (the doc's bold label is the title): trim the empty top
    p.im.crop((0, 140, 1600, 960)).save('docs/case_system/branching_cases_diagram.png')


structure()
branching()


def wide():
    """The one-picture overview (wide): linear start, the case board with one branching
    case, and the finale. For a pageless diagrams doc."""
    p = Pen(2600, 1250)
    t = p.text
    t(1300, 55, 'Eyewitless case structure', 64)
    # Linear
    pts = [(310 + 250 * math.cos(a / 60 * 2 * math.pi), 560 + 250 * math.sin(a / 60 * 2 * math.pi)) for a in range(62)]
    p.wob(pts, 4)
    t(310, 350, 'Linear', 50)
    p.card(215, 520, 'Case 1', 1, w=85, h=130, size=34)
    p.arrow(305, 520, 345, 520, 5)
    p.card(430, 520, 'Case 2', 2, w=85, h=130, size=34)
    t(310, 680, 'teaches the basics,', 30, GREY)
    t(310, 720, 'then night + open-world tools', 30, GREY)
    p.arrow(565, 530, 680, 530, 5)
    # Open world
    p.box(690, 170, 1980, 1060, width=4, r=40)
    t(1335, 222, 'Open world: the case board', 50)
    t(1335, 268, '15 to 20 cases, picked in any order', 30, GREY)
    for x, y, name, n in [(800, 400, 'Case 3', 1), (1000, 400, 'Case 4', 2), (800, 580, 'Case 5', 1),
                          (1000, 580, 'Case 6', 3), (800, 760, '. . .', 0)]:
        p.card(x, y, name, n, w=90, h=130, size=34)
    p.box(1140, 310, 1950, 870, width=3, r=24)
    t(1545, 345, 'every case can branch', 34)
    p.card(1260, 500, 'Case 7', 2, w=90, h=130, size=34)
    t(1260, 620, 'leave any time:', 24, GREY)
    t(1260, 648, 'it stays pinned', 24, GREY)
    p.arrow(1355, 470, 1460, 410, 5)
    p.arrow(1355, 510, 1460, 510, 5)
    p.arrow(1355, 550, 1460, 610, 5)
    p.box(1465, 375, 1700, 445, width=3, r=12); t(1550, 410, 'main solve', 30); p.hat(1660, 430, 0.7)
    p.box(1465, 475, 1700, 545, width=3, r=12); t(1550, 510, 'wacky solve', 30); p.hat(1660, 530, 0.7, True)
    p.box(1465, 575, 1700, 645, width=3, r=12); t(1580, 610, 'wrong answer', 30)
    t(1870, 410, 'hat', 26, GREY); t(1870, 510, 'special hat', 26, GREY); t(1870, 610, 'no hat', 26, GREY)
    p.wob([(1710, 410), (1735, 410), (1735, 610), (1710, 610)], 4)
    p.arrow(1735, 615, 1735, 695, 5)
    t(1735, 725, 'the town changes', 30)
    p.arrow(1640, 752, 1385, 772, 5, dashed=True)
    t(1520, 795, 'may open', 26, GREY)
    p.card(1290, 770, 'new case', 1, w=90, h=130, size=34, dash=True)
    t(1335, 915, 'main and wacky solves fill the Cabal bar: 10 to open the finale', 30)
    p.box(890, 940, 1780, 1000, width=4, r=20)
    p.d.rounded_rectangle((896, 946, 1380, 994), radius=16, fill=(70, 66, 60))
    t(1335, 1035, 'rewards: hats for Jason  ·  the town changes  ·  new cases can open', 27, GREY)
    # Finale
    p.arrow(1990, 970, 2150, 640, 5)
    t(2100, 1000, 'bar full', 28, GREY)
    pts = [(2330 + 230 * math.cos(a / 60 * 2 * math.pi), 560 + 200 * math.sin(a / 60 * 2 * math.pi)) for a in range(62)]
    p.wob(pts, 4)
    t(2330, 450, 'Finale', 50)
    t(2330, 510, 'the Pigeon Cabal', 34)
    p.poops(2330, 570, 2)
    t(2330, 630, 'fairly linear, story-focused', 28, GREY)
    t(2330, 670, 'one or two cases', 28, GREY)
    t(1300, 1170, 'poops = difficulty:   1 Easy   ·   2 Medium   ·   3 Hard', 34)
    p.im.save('docs/case_system/case_structure_wide.png')


wide()
