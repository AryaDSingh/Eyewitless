# Find the target (crowd search playtest)

Where's-Waldo style test: Jason shows someone on a polaroid (top right), the player clicks them in a crowd. Open `find_target.tscn` and press F6.

## Flow

1. Start screen: type the player number, then Start (blocked until a number is typed).
2. Finds run back to back, each with a fresh crowd (and a new target where the scene has several). There are no fixed rounds.
3. The facilitator ends the session in F10. The player rates "How easy was it to find the target?" (1 to 5). The log uploads (Download fallback on the web), then Next player reloads the scene with the settings kept.

## Scenes

- **Plaza** (default): ~90 small birds on the placeholder plaza. The target is one accessory pigeon (bread, glasses, feather, necklace, scarf); other accessory pigeons are the lookalikes.
- **Park**: the park background layers stacked still, in one of two layouts (F10 **Layout**, see the A/B test below).
- **Park, Samantha layout** (default, `story` in the data): Samantha's own composition from her mock-up. Every park person drawing appears exactly once (Alex, the four lookalikes and the nine fillers), big: near people about 320 to 470 px tall (30 to 44% of the screen, 400 px x 0.95–1.12 x a random 0.85–1.05), middle-band people 0.55x to 0.65x of 400 px (190 to 270 px). About 40% stand on the field (middle band), the rest on the path and lawn; nobody on the hills. The tree climber is always on the trunk (fixed spot, drawn in front of the trunk, no shadow). The dog walker always stands on the path with two dogs at the ends of her leashes; three more animals go anywhere (five in all, no animal twice). People keep their feet at least 160 px apart sideways (at similar depth) and nobody may hide more than a quarter of another's face (the last 50 near tries may break this rather than not place someone; a full middle band sends them to the path instead). People are kept (where a spot exists) at most 40% behind the bushes or the trunk, and Alex is at least 60% visible (bushes, trunk and people in front counted). Crowd size and Lookalikes don't apply here; Zoom still multiplies the sizes.
- **Park, Crowded layout**: park people (duplicates allowed, random flip and size) plus dogs, cats, maras and ducks. The target is Alex walking the dogs (`art/people/alex_dogs.png`, Samantha's "Alex in park"). Lookalikes, used in this order (hardest last): the tree climber, the phone guy, the face-covering person, then the overalls guy (only at 4+).
  - **Three bands** (`band_share` in the data): about 25% of the crowd on the hills, 25% in the middle band, the rest on the near ground (path, lawn, pavement from y 805). Alex uses the same split (`target_band_share`). Animals go in the middle band and on the near ground, never on the hills. If no spot in a band fits, that sprite stands on the near ground instead.
  - **Hills**: people at 0.25x (hill top) to 0.4x (hill foot) of a near person, at least 35 px tall (Alex 45 px). Their feet must be on visible hill surface (opaque in `bg_park_hills`, not covered by a nearer layer, 5 px around too, 15+ px below the hill's top edge, x 260 to 1450 so nobody stands in the hills layer's own trees). They are drawn after the hills but behind the field, lake, bushes and tree, with smaller, lighter shadows.
  - **Middle band**: the field between the hills and the path (left of the tree, right of the lake, and the shore strip in front of the lake), feet y 645 to 800, at 0.42x to 0.6x, people at least 45 px tall (Alex 55 px; animals keep their size). Feet must be on opaque `bg_park_field` with no lake, bush or tree pixel within 10 px, so nobody stands in the water. Middle-band feet are kept at least 45 px apart sideways (or 25 px in depth) so the small patches of field don't pile up. They are drawn in front of the field and the lake (bodies rise over the water behind them) but behind the bushes and the tree (`bg_front`), with medium shadows.

The target always appears exactly once (asserted). Further back is smaller (per-scene `far`/`near` scale). Everyone gets a soft ground shadow and a per-scene tint so the white fill matches the background. The park has front layers (the bush by the lake, the tree trunk and the front bushes) drawn over anyone standing behind them, for hill people also the field, lake, bushes and tree layers, and for the middle band the bushes and tree; the target is re-rolled until at most 40% of it is hidden. Nobody stands in Jason's corner, on the card or on the Ask Jason button, and the target never stands under Jason's speech bubble (so the hint wiggle and the reveal are never hidden). Sprites in front of the target may not cover its middle. The card shows the target facing the same way as in the crowd (sprites are flipped at random).

## A/B test: Samantha vs Crowded

Samantha (who drew the characters) worried that in the crowded park the characters are so small that their little stories get lost. To compare: set Scene to park, then switch **Layout** in F10 between players (e.g. odd player numbers Samantha, even Crowded). It applies from the next find and is logged in `test_start` settings, every `find_start` and `param_changed`, so the results can be split by `layout`.

## Clicks and hints

- Correct click: Jason cheers, the target bounces, and the next find starts after 2 s.
- Wrong click: the person shakes. Park people and animals say their own line in a bubble over their head for 2.5 s; birds get one of Jason's grumbles. Clicks are then ignored for the wrong-click pause (logged as `click_ignored`). When the guesses run out, Jason reveals the target (it wiggles) and the next find starts after 3 s.
- Hints: level 1 is Jason describing the target, level 2 is the target wiggling. On a timer, or with the Ask Jason button (greyed out after both hints or once the find is over).
- Clicks hit the front-most sprite with an opaque pixel under the cursor. A front layer that is opaque there (bush, trunk, for middle-band people the bushes and tree layers, for hill people the field and anything else in front of the hills) takes the click, so it picks nobody. For the Samantha triplets (one drawing), the left, middle or right third picks whose line is shown.

## Facilitator panel (F10, Esc closes)

Scene, layout, crowd size, zoom, lookalikes and reference apply from the next find; time, guesses, wrong-click pause and hints apply at once, to the find on screen. So change them between finds or players. Every change is logged as `param_changed`. The panel doesn't pause the find, and clicks outside it still reach the crowd.

| Setting | Values (default) |
|---|---|
| Scene | plaza / park (plaza) |
| Layout (park) | samantha / crowded (samantha). Plaza ignores it. |
| Crowd size | 10–150, kept per scene (90 / 40); park: crowded layout only |
| Zoom | 0.5–1.5 x the scene's base size (1.0) |
| Lookalikes | 0–10, kept per scene (8 / 3); park: crowded layout only |
| Reference | clean / blurry / cropped (head and shoulders) |
| Time per find | off / 60 / 90 / 120 s (90). On timeout Jason reveals and the find counts as not found. |
| Guesses per find | 1–5 / unlimited (3) |
| Wrong-click pause | 0–3 s (1.5) |
| Hints | off / slow (45 s and 90 s) / normal (30 s and 60 s) / fast (15 s and 30 s) / button (Ask Jason, bottom left) |

The panel also has two buttons: Skip find and End session.

## Log events

`test_start {player, settings}`, `find_start {n, target, target_band: hills|middle|near, target_px, scene, layout: samantha|crowded, crowd, ...settings}`, `wrong_click {n, clicked, seconds}`, `click_ignored {n, clicked, seconds}` (during the wrong-click pause), `hint_shown {n, level, seconds, asked}`, `found {n, seconds, wrong, hints}`, `revealed {n, reason: guesses|timeout, seconds, wrong, hints}`, `skipped {n, reason: skip|end_session, seconds, wrong, hints}`, `param_changed {param, value}`, `ease_rating {value}`, `test_end {player, found, of, revealed, skipped}`. `seconds` counts from when the find appears; `hints` is the hint level reached (0 to 2). In `test_end`, `of` is found + revealed; skipped finds (including the one running at End session) are counted separately in `skipped`.

## Self-check

`godot --headless --path . res://prototypes/find_target/find_target.tscn -- --self-check` builds the plaza and both park layouts five times each. It checks that the target appears exactly once, the crowd size, that the target is on screen, clear of Jason, the card, the Ask button and Jason's bubble, and at most 40% behind front layers, that every wrong person in the park has a line, that every hill and middle-band sprite's feet pass that band's walkable test (hill surface; field, not lake, bushes or tree) at the band's least height (hills: Alex 45 px, others 35 px; middle: Alex 55 px, other people 45 px), and that no animal is on the hills. In the Samantha layout it checks every person drawing appears exactly once (no duplicates) instead of the crowd size, and that Alex is at most 40% hidden counting people in front too.

## Files

- `find_target.gd`: flow, crowd placement, clicks, UI.
- `find_target_data.gd`: scenes, sprite heights, hint lines and wrong-click lines.
- `art/`: sliced from the teammate's two line-art sheets (pigeons; chickens, parrot, goose).
- `art/fg_park_*.png`: front layers cut from `bg_park_bushes` (the bush by the lake) and `bg_park_tree` (trunk and crown above the path, plus the front bushes) so the ground stays behind the crowd.
- `art/people/`: the teammate's park drawings, cut out from the white background by flood-filling from the edges. The Samantha triplets overlap, so they are one sprite.

Plaza has no background art yet, so it's a flat wall and ground.
