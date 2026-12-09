"""Lo-fi CDD wireframes (grey boxes, black call-to-action buttons, red numbered notes).
Run: python docs/wireframes/make_wireframes.py  -> docs/wireframes/*.png"""
from PIL import Image, ImageDraw, ImageFont
import os
OUT = os.path.dirname(os.path.abspath(__file__))
F = lambda s, b=False: ImageFont.truetype("arialbd.ttf" if b else "arial.ttf", s)
SW, SH, PAD, LEG = 1280, 720, 40, 470          # screen size, margin, legend width
INK, GREY, LIGHT, RED = (30, 30, 30), (150, 150, 150), (232, 232, 232), (200, 40, 40)

class WF:
    def __init__(s, title):
        s.im = Image.new("RGB", (SW + LEG + PAD * 3, SH + PAD * 2 + 60), "white")
        s.d = ImageDraw.Draw(s.im); s.notes = []; s.title = title
        s.d.text((PAD, 14), title, font=F(30, True), fill=INK)
        s.ox, s.oy = PAD, PAD + 40
        s.d.rectangle(s.xy(0, 0, SW, SH), outline=INK, width=3)
    def xy(s, x, y, w, h): return (s.ox + x, s.oy + y, s.ox + x + w, s.oy + y + h)
    def box(s, x, y, w, h, label="", fill=LIGHT, dash=False, size=22, outline=GREY):
        s.d.rectangle(s.xy(x, y, w, h), fill=fill, outline=outline, width=2)
        if label: s.center(x, y, w, h, label, size)
    def center(s, x, y, w, h, t, size=22, bold=False, col=INK):
        f = F(size, bold); lines = t.split("\n")
        th = sum(s.d.textbbox((0, 0), l, font=f)[3] + 4 for l in lines); cy = s.oy + y + (h - th) / 2
        for l in lines:
            b = s.d.textbbox((0, 0), l, font=f)
            s.d.text((s.ox + x + (w - b[2]) / 2, cy), l, font=f, fill=col); cy += b[3] + 4
    def text(s, x, y, t, size=22, bold=False, col=INK): s.d.text((s.ox + x, s.oy + y), t, font=F(size, bold), fill=col)
    def btn(s, x, y, w, h, t, cta=False, size=22):
        s.d.rounded_rectangle(s.xy(x, y, w, h), 10, fill=INK if cta else "white", outline=INK, width=3)
        s.center(x, y, w, h, t, size, True, "white" if cta else INK)
    def icon(s, x, y, t): s.d.ellipse(s.xy(x, y, 56, 56), fill="white", outline=INK, width=3); s.center(x, y, 56, 56, t, 15, True)
    def note(s, x, y, t):
        n = len(s.notes) + 1; s.notes.append(t); r = 20
        s.d.ellipse((s.ox + x - r, s.oy + y - r, s.ox + x + r, s.oy + y + r), fill=RED)
        s.center(x - r, y - r, 2 * r, 2 * r, str(n), 20, True, "white")
    def hud(s, extra=True):
        s.box(0, 0, SW, 80, fill=(245, 245, 245))
        for i, t in enumerate(["Note", "Map", "Cam", "GPS"]): s.icon(20 + i * 70, 12, t)
        if extra: s.box(500, 15, 280, 50, "SUN ====o----- MOON  3:20", fill="white", size=18)
    def save(s, name):
        lx = s.ox + SW + PAD; y = s.oy
        s.d.text((lx, y), "Notes", font=F(26, True), fill=INK); y += 44
        s.d.rounded_rectangle((lx, y, lx + 150, y + 36), 8, fill=INK); s.d.text((lx + 12, y + 6), "Call to action", font=F(18, True), fill="white"); y += 50
        for i, t in enumerate(s.notes, 1):
            s.d.ellipse((lx, y, lx + 30, y + 30), fill=RED); s.d.text((lx + 9 if i < 10 else lx + 3, y + 3), str(i), font=F(20, True), fill="white")
            words, line, lines = t.split(), "", []
            for w in words:
                if s.d.textlength(line + " " + w, font=F(20)) > LEG - 50: lines.append(line); line = w
                else: line = (line + " " + w).strip()
            lines.append(line)
            for l in lines: s.d.text((lx + 42, y + 3), l, font=F(20), fill=INK); y += 26
            y += 14
        s.im.save(os.path.join(OUT, name + ".png"))

# 3.5 HUD + clock
w = WF("3.5 HUD and Time of Day"); w.hud()
w.box(300, 140, 680, 480, "Location scene", fill="white")
w.box(1140, 15, 120, 50, "Film 21\nBulbs 5", fill="white", size=16)
w.note(640, 100, "Clock: phase + time left. Pauses during dialogue, Notebook, Case Board.")
w.note(150, 100, "Tool icons share the top bar. A dot shows something new inside.")
w.note(1200, 100, "Film and bulb counters sit beside the clock (Camera, section 7).")
w.save("3_5_hud_clock")

# 4.5 Map
w = WF("4.5 Map and Travel")
w.btn(20, 20, 140, 50, "X Close"); w.btn(470, 20, 170, 50, "MAP", True); w.btn(640, 20, 170, 50, "Poop GPS")
w.box(1000, 20, 260, 50, "Filter: All cases v", fill="white", size=18)
w.box(20, 90, 1240, 520, fill=(248, 248, 248))
for (x, y, t, st) in [(120, 180, "Park", "pin"), (520, 160, "Plaza", "pin"), (820, 330, "Bar", "moon"), (260, 420, "Office", "you"), (1000, 480, "???", "lock")]:
    fill = (200, 200, 200) if st == "lock" else "white"
    w.box(x, y, 150, 70, t, fill=fill, outline=INK)
    if st == "pin": w.d.polygon([(w.ox + x + 130, w.oy + y - 22), (w.ox + x + 150, w.oy + y - 22), (w.ox + x + 140, w.oy + y + 2)], fill=RED)
    if st == "moon": w.text(x + 10, y + 74, "moon: night lead", 16, col=GREY)
    if st == "you": w.text(x + 10, y + 74, "you are here", 16, col=RED)
w.btn(20, 630, 220, 60, "Preview: NIGHT"); w.text(480, 648, "Selected: Plaza", 24, True); w.btn(1040, 630, 220, 60, "Travel", True)
w.note(822, 22, "Toggle: Map view / Poop GPS view (section 9). Always shows which is open.")
w.note(660, 150, "Pin: an active case has a lead here (read from the Notebook).")
w.note(980, 340, "Lead for the other phase: dimmed + moon icon + label. Travel still allowed.")
w.note(1170, 470, "Locked place: grey, short hint, no travel.")
w.note(290, 630, "Preview other phase: swaps palette only, clock unchanged (overlaps the clock, section 3).")
w.note(1025, 630, "Travel always needs confirming. Never auto-picks a look-alike.")
w.save("4_5_map")

# 5.8 NPC in scene (point-and-click: no avatar, the player sees through the detective's eyes)
w = WF("5.8 NPC in a Scene"); w.hud()
w.box(0, 80, SW, 640, fill="white")
w.box(180, 330, 110, 260, "Townie", outline=GREY)
w.box(700, 250, 120, 300, "NPC", outline=INK, size=20)
w.box(560, 170, 260, 60, "Felix  [Talk] [Tag]", fill="white", size=20, outline=INK)
w.box(980, 420, 200, 140, "Window close-up", outline=GREY, size=20)
w.d.ellipse(w.xy(740, 480, 44, 44), outline=INK, width=4); w.d.line((w.ox + 778, w.oy + 518, w.ox + 800, w.oy + 542), fill=INK, width=5)
w.note(690, 160, "Hover lifts the NPC and shows the magnifier cursor plus name tag. Talk opens Dialogue (section 6).")
w.note(830, 200, "Tag (Poop GPS unlocked): Jason poops on this NPC (section 9). Shares the bubble with Talk.")
w.note(300, 320, "Only the drawn part is clickable, so overlapping townies each get their own clicks.")
w.note(1190, 410, "Clicking a window or desk opens a close-up; a Leave tab returns to the scene.")
w.save("5_8_npc")

# 6.10 Dialogue + picker
w = WF("6.10 Dialogue and Show Evidence")
w.box(0, 0, SW, SH, fill=(245, 245, 245))
w.box(60, 360, 1160, 330, fill="white", outline=INK)
w.box(80, 380, 180, 220, "Portrait", outline=INK)
w.text(280, 385, "FELIX", 26, True); w.text(280, 425, "\"It was in the pond.\"", 26)
w.text(1080, 390, "o-o-o", 22, True, RED)
for i, t in enumerate(["Ask about the pigeon", "Ask about the weight"]): w.btn(280, 480 + i * 62, 420, 52, t)
w.btn(730, 480, 220, 52, "Show...", True); w.btn(730, 542, 220, 52, "Leave")
w.box(260, 40, 760, 290, fill="white", outline=INK)
w.text(280, 55, "Pick a photo to show  (case: The Scarf Incident)", 22, True)
for i in range(4): w.box(290 + i * 175, 100, 150, 140, "Photo", fill=LIGHT)
w.btn(290, 260, 160, 50, "Cancel"); w.btn(800, 260, 200, 50, "Show this", True)
w.note(1060, 400, "Layer pips: 1 of 3 asked. Notebook logs each layer.")
w.note(260, 500, "Topics: only those whose condition is met.")
w.note(950, 500, "Show... opens the picker over the dialogue (Notebook photo grid, filtered to the case).")
w.note(1010, 280, "Wrong photo: NPC says what kind of evidence is missing. Photo not used up.")
w.save("6_10_dialogue")

# 7.7 Viewfinder
w = WF("7.7 Camera Viewfinder")
w.box(0, 0, SW, SH, fill=(90, 90, 90))
for x in (SW // 3, 2 * SW // 3): w.d.line((w.ox + x, w.oy, w.ox + x, w.oy + SH), fill=(150, 150, 150), width=1)
for y in (SH // 3, 2 * SH // 3): w.d.line((w.ox, w.oy + y, w.ox + SW, w.oy + y), fill=(150, 150, 150), width=1)
w.d.ellipse(w.xy(580, 300, 120, 120), outline="white", width=4)
w.box(30, 30, 260, 180, "Received photo", fill="white", outline=INK)
w.btn(30, 640, 140, 50, "X Close"); w.text(1000, 30, "Case 2", 24, True, "white"); w.text(1000, 64, "Film 21/24   Bulbs 5", 22, col="white")
w.btn(440, 630, 70, 60, "-"); w.text(525, 645, "zoom x1.5", 22, True, "white"); w.btn(660, 630, 70, 60, "+")
w.d.ellipse(w.xy(1080, 600, 110, 110), fill="white", outline=INK, width=4); w.center(1080, 600, 110, 110, "SHUTTER", 18, True)
w.note(300, 40, "Received photo for the active case, for comparing (from the Notebook).")
w.note(720, 300, "Focus circle follows the mouse. What is under it is the main subject.")
w.note(590, 615, "Zoom: wheel or -/+ buttons.")
w.note(1200, 600, "Shutter (or click the scene): uses 1 film; at night also 1 bulb.")
w.note(1200, 50, "Counters share space with the HUD clock (section 3).")
w.save("7_7_viewfinder")

# 8.6 Notebook
w = WF("8.6 Notebook")
w.box(0, 0, SW, SH, fill=(245, 245, 245)); w.box(60, 60, 1160, 620, fill="white", outline=INK)
for i, t in enumerate(["Cases", "Photos", "Townies", "Secrets"]): w.btn(80 + i * 170, 80, 160, 50, t, i == 0)
w.btn(1100, 80, 100, 50, "X")
w.text(90, 160, "The Scarf Incident", 30, True); w.text(900, 165, "sun: 2   moon: 1", 22)
w.text(90, 210, "Clues 3 of 5", 24)
for i, (t, tag) in enumerate([("Arya's half of the photo", "[sun]"), ("Alex's half   (contradicts Felix?)", "[sun]"), ("Pigeon photo from Felix", "[sun] [moon]")]):
    w.text(110, 260 + i * 50, "- " + t, 24); w.text(900, 260 + i * 50, tag, 22)
w.btn(90, 590, 200, 60, "Open map"); w.btn(320, 590, 360, 60, "Mark \"this is the one\"", True); w.btn(710, 590, 230, 60, "Pin to board")
w.note(760, 105, "Tabs. Photos tab is reused by the camera compare view and by Show... in dialogue.")
w.note(1080, 170, "Phase summary: open leads by day / night (icon + label).")
w.note(560, 315, "Contradiction mark links two entries.")
w.note(500, 580, "Main action: choose the photo used to name the culprit or send Jason.")
w.note(950, 580, "Pin to board: shortcut only; pinning lives on the Case Board (section 10).")
w.save("8_6_notebook")

# 9.6 Poop GPS
w = WF("9.6 Poop GPS")
w.btn(20, 20, 140, 50, "X Close"); w.btn(470, 20, 170, 50, "Map"); w.btn(640, 20, 170, 50, "POOP GPS", True)
w.box(1000, 20, 260, 50, "Poops left: 1", fill="white", size=20)
w.box(20, 90, 1240, 470, fill=(248, 248, 248))
pts = [(120, 200, "Park"), (420, 180, "Street"), (760, 260, "Bar")]
for (x, y, t) in pts: w.box(x, y, 140, 60, t, fill="white", outline=INK)
for a, b in zip(pts, pts[1:]):
    for k in range(0, 21):
        if k % 2: continue
        t1, t2 = k / 20, (k + 1) / 20
        ax, ay, bx, by = a[0] + 140, a[1] + 30, b[0], b[1] + 30
        w.d.line((w.ox + ax + (bx - ax) * t1, w.oy + ay + (by - ay) * t1, w.ox + ax + (bx - ax) * t2, w.oy + ay + (by - ay) * t2), fill=RED, width=5)
for i, (x, y, _) in enumerate(pts): w.d.rectangle(w.xy(x - 16, y - 16, 32, 32), fill=INK); w.center(x - 16, y - 16, 32, 32, str(i + 1), 18, True, "white")
w.d.ellipse(w.xy(735, 235, 190, 110), outline=RED, width=3)
w.box(300, 420, 140, 60, "Plaza", fill="white", outline=INK); w.box(640, 440, 140, 60, "Pond", fill="white", outline=INK)
w.d.line((w.ox + 440, w.oy + 450, w.ox + 640, w.oy + 470), fill=(60, 90, 200), width=4)
w.box(20, 580, 760, 120, fill="white", outline=INK); w.box(35, 595, 90, 90, "Felix", outline=INK, size=16)
w.text(145, 605, "Bar 11:00 - 14:00", 24); w.text(145, 645, "Park 14:30   Street 15:10", 22)
w.btn(960, 615, 300, 60, "Go to latest stop", True)
w.note(940, 240, "Newest stop pulses. Black numbered squares show the order of stops.")
w.note(800, 470, "One colour per tagged townie; crossing trails stay readable.")
w.note(800, 600, "Focus panel: when and where. Never why.")
w.note(1280, 22, "Jason's poops left this case.")
w.save("9_6_poop_gps")

# 10.8 Case Board
w = WF("10.8 Case Board")
w.box(0, 0, SW, SH, fill=(205, 175, 140))
cards = [(60, 60, "The Scarf Incident", "SOLVED"), (380, 60, "Lost Dog!", "2 poops"), (60, 330, "The Missing Mayor", "1 poop"), (380, 330, "Night Market", "3 poops")]
for (x, y, t, r) in cards:
    w.box(x, y, 280, 230, fill="white", outline=INK); w.text(x + 15, y + 15, t, 22, True); w.box(x + 15, y + 55, 250, 110, "photo", size=16)
    w.text(x + 15, y + 180, r, 22, True, RED if r == "SOLVED" else INK)
w.box(760, 60, 200, 150, "photo", fill="white", outline=INK); w.box(1020, 200, 200, 150, "photo", fill="white", outline=INK)
w.d.line((w.ox + 960, w.oy + 140, w.ox + 1020, w.oy + 270), fill=RED, width=5)
w.box(760, 380, 460, 40, "Cabal bar   #####-----", fill="white", size=20)
w.box(0, 620, SW, 100, fill="white"); w.text(30, 650, "Selected: Lost Dog!", 26, True)
w.btn(700, 640, 240, 60, "Take case", True); w.btn(970, 640, 260, 60, "Name culprit", True)
w.note(640, 80, "Poop rating on every card (1 to 3).")
w.note(1000, 160, "Red string links pinned evidence; linking a contradiction marks both.")
w.note(1240, 400, "Hidden-progress bar: 10 solves opens the finale.")
w.note(960, 630, "Name culprit uses the Notebook's \"this is the one\" photo.")
w.save("10_8_case_board")
print("done")
