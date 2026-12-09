"""Draws the clue-path diagram for CDD 3.6 (Figure 3): every critical clue of an example
case has two ways in, the night clue has a day backup, and optional clues are never needed.
Reuses the Pen from draw_diagrams.py. Run from the project folder:
python docs/case_system/draw_clue_paths.py"""
src = open('docs/case_system/draw_diagrams.py', encoding='utf-8').read()
exec(src[:src.index('def structure')])  # Pen, INK, GREY, WHITE

p = Pen(1800, 1120)
p.card(170, 430, 'Case 5', 2, w=120, h=160, size=46)
p.text(170, 560, 'taken from', 34, GREY)
p.text(170, 600, 'the case board', 34, GREY)

rows = [  # y, clue, phase, way A, way B
    (150, 'torn receipt', 'day + night', 'photo at the bar', 'Felix mentions it'),
    (340, 'mud on the gate', 'day', 'photo at the gate', 'groundskeeper'),
    (530, 'light in the shop', 'night', 'flash photo at night', 'Arya, next morning'),
    (720, "suspect's route", 'day + night', 'Poop GPS trail', 'plaza witness'),
]
for y, clue, phase, a, b in rows:
    for dy, way in ((-40, a), (40, b)):
        p.arrow(300, 430 + (y - 430) * 0.25, 455, y + dy, width=4)
        p.box(465, y + dy - 30, 835, y + dy + 30, width=3, r=12)
        p.text(650, y + dy, way, 32)
        p.arrow(845, y + dy, 965, y, width=4)
    p.box(975, y - 50, 1345, y + 50, width=5, r=16)
    p.text(1160, y - 10, clue, 40)
    p.text(1160, y + 28, phase, 28, GREY)
    p.arrow(1355, y, 1470, 430 + (y - 430) * 0.2, width=4)
p.box(1480, 370, 1770, 490, width=5, r=20)
p.text(1625, 410, 'name the', 40)
p.text(1625, 455, 'culprit', 40)
p.text(1625, 530, 'all 4 critical', 32, GREY)
p.text(1625, 568, 'clues found', 32, GREY)

# safeguard notes
p.text(650, 628, '(day backup for the night clue)', 28, GREY)
p.wob([(1360, 560), (1450, 610)], 3)
p.text(1600, 640, 'missed night? the clue waits', 30, GREY)
p.text(1600, 676, 'for the next night', 30, GREY)

# optional clues
p.text(900, 860, 'optional clues: one way only, never needed to solve', 36)
for x, label in ((560, 'pigeon graffiti (night photo)'), (1240, "baker's gossip (dialogue)")):
    p.box(x - 250, 905, x + 250, 975, width=3, r=12, dash=True)
    p.text(x, 940, label, 32)
p.text(900, 1050, 'two ways into every critical clue on 1 and 2 poop cases  ·  one way on 3 poops', 34, GREY)
p.im.save('docs/case_system/clue_paths_diagram.png')
print('saved')
