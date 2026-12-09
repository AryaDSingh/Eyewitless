"""Draws the two TDD diagrams (3.2): how the game is put together, and what happens on a click.
Reuses the Pen from docs/case_system/draw_diagrams.py. Run from the project folder:
python docs/tdd/draw_tdd_diagrams.py"""
src = open('docs/case_system/draw_diagrams.py', encoding='utf-8').read()
exec(src[:src.index('def structure')])  # Pen, INK, GREY, WHITE


def lines(p, x, y, rows, size, col=INK, gap=None):
    gap = gap or int(size * 1.15)
    top = y - gap * (len(rows) - 1) / 2
    for i, row in enumerate(rows):
        p.text(x, top + i * gap, row, size, col)


def architecture():
    p = Pen(1800, 1230)
    # main scene
    p.box(80, 90, 1720, 620, width=6, r=30)
    p.text(900, 135, 'main scene  (scenes/main.tscn + scripts/main.gd)', 44)
    p.box(130, 190, 800, 580, width=4, r=22)
    p.text(465, 235, 'current location scene', 40)
    p.text(465, 285, 'layered art that drifts with the mouse', 30, GREY)
    for x in (245, 465, 685):
        p.box(x - 85, 360, x + 85, 450, width=3, r=14, dash=True)
        p.text(x, 405, 'Hotspot', 34)
    p.text(465, 520, 'Hotspots: anything clickable', 30, GREY)
    p.text(1280, 235, 'screens drawn on top', 40)
    screens = ['HUD', 'dialogue box', 'notebook', 'map', 'camera', 'case board', 'cards', 'title screen', 'options']
    for i, s in enumerate(screens):
        cx, cy = 1010 + (i % 3) * 270, 330 + (i // 3) * 95
        p.box(cx - 120, cy - 36, cx + 120, cy + 36, width=3, r=12)
        p.text(cx, cy, s, 30)
    # autoloads
    p.text(900, 1195, 'bottom row = autoloads: scripts Godot loads once at startup, so every scene can reach them', 32, GREY)
    autoloads = [(260, 'Story', 'plays the .story files'), (680, 'GameState', 'flags, places, clues, photos'),
                 (1100, 'Audio', 'music, sounds, voices'), (1520, 'EventLog', 'playtest log')]
    for cx, name, sub in autoloads:
        p.box(cx - 165, 860, cx + 165, 1010, width=5, r=20)
        p.text(cx, 910, name, 44)
        p.text(cx, 965, sub, 28, GREY)
    p.arrow(260, 625, 260, 855, width=5)
    p.text(150, 720, 'click:', 30)
    p.text(150, 755, 'run knot', 30)
    p.arrow(430, 935, 510, 935, width=5)
    p.text(470, 835, '~ set, ~ clue', 28, GREY)
    p.arrow(680, 855, 680, 625, width=5, dashed=True)
    p.text(820, 660, 'changed signal:', 30)
    p.text(820, 695, 'screens redraw', 30)
    p.wob([(260, 1015), (260, 1100), (1100, 1100)], 5)
    p.arrow(1100, 1100, 1100, 1015, width=5)
    p.text(680, 1130, '~ sfx, ~ voice', 30, GREY)
    p.arrow(1520, 625, 1520, 855, width=5, dashed=True)
    p.text(1640, 720, 'every step', 30)
    p.text(1640, 755, 'is logged', 30)
    p.im.save('docs/tdd/architecture_diagram.png')


def click_flow():
    p = Pen(1800, 1260)
    p.box(600, 40, 1200, 130, width=5, r=20)
    p.text(900, 85, 'the player clicks a Hotspot', 40)
    p.arrow(900, 135, 900, 205, width=5)
    p.box(650, 210, 1150, 300, width=5, r=20)
    p.text(900, 255, 'main.gd decides', 40)
    branches = [(350, ['poop mode is on:', 'the Hotspot is pooped on']),
                (900, ['it has a story knot:', 'Story.run(knot)']),
                (1450, ['anything else (quick exchange):', 'the detective asks, and it', 'answers in a speech bubble'])]
    for cx, rows in branches:
        p.arrow(900, 305, cx, 400, width=5)
        p.box(cx - 250, 405, cx + 250, 545, width=4, r=18)
        lines(p, cx, 475, rows, 32)
    p.arrow(900, 550, 900, 625, width=5)
    p.box(420, 630, 1380, 780, width=5, r=20)
    lines(p, 900, 705, ['Story plays the knot: lines go to the dialogue box,',
                         'commands (~ set, ~ clue, ~ goto ...) change GameState'], 34)
    p.arrow(900, 785, 900, 860, width=5)
    p.box(600, 865, 1200, 955, width=5, r=20)
    p.text(900, 910, 'GameState.changed signal', 40)
    p.arrow(900, 960, 900, 1035, width=5)
    p.box(380, 1040, 1420, 1190, width=5, r=20)
    lines(p, 900, 1115, ['locations show or hide Hotspots by their flags;',
                          'the HUD, map and notebook redraw'], 34)
    p.text(1560, 910, 'EventLog records', 30, GREY)
    p.text(1560, 945, 'each step', 30, GREY)
    p.im.save('docs/tdd/click_flow_diagram.png')


architecture()
click_flow()
print('saved')
