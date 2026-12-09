"""Compile playtest logs (the .jsonl files the game uploads) into one CSV row per
session plus totals. Usage: python tools/compile_playtest.py <folder with .jsonl> <out.csv>"""
import csv, glob, json, os, statistics, sys, collections

ANIMALS = {"Cat1", "Cat2", "Mara1", "Mara2", "Dog1", "Dog2", "Dog3", "Dog4", "Dog5", "Duck1", "Duck2", "Duck3", "Duck4"}
SPOTS = {"Poster", "Cafe", "Pint", "Bottles", "MirrorSpot", "Taps"}


def load(path):
    with open(path, encoding="utf-8") as f:
        return [json.loads(line) for line in f if line.strip()]


def first(events, test, after=0.0):
    for e in events:
        if e["t"] >= after and test(e):
            return e["t"]
    return None


def session(path):
    ev = load(path)
    t = lambda test, after=0.0: first(ev, test, after)
    start = t(lambda e: e["event"] == "tutorial_start")
    solved = t(lambda e: e["event"] == "case_solved")
    arrive = lambda place: t(lambda e: e["event"] == "travel" and e["to"] == place)
    shop, park, bar, pond, plaza = (arrive(p) for p in ("flower_shop", "park", "bar", "pond", "plaza"))
    alex_clue = t(lambda e: e["event"] == "clue_added" and e["clue"] == "felix_in_photo")
    pond_lead = t(lambda e: e["event"] == "location_unlocked" and e["location"] == "pond")
    sober = t(lambda e: e["event"] == "knot" and e["knot"] == "felix_ducks")
    found = t(lambda e: e["event"] == "knot" and e["knot"] == "pigeon_found")
    span = lambda a, b: round(b - a, 1) if a is not None and b is not None else ""
    card = lambda art: next((e["seconds"] for e in ev if e["event"] == "card_closed" and e["art"] == art), "")
    clicks = [e for e in ev if e["event"] == "hotspot_clicked"]
    plaza_clicks = [e["hotspot"] for e in clicks if e["location"] == "plaza" and found and e["t"] < found]
    wrong = [h for h in plaza_clicks if h.startswith("Pigeon")]
    travels = [e for e in ev if e["event"] == "travel"]
    after_pond = [e["to"] for e in travels if pond and sober and pond < e["t"] < sober]
    cam_open = t(lambda e: e["event"] == "camera_opened")
    cam_close = t(lambda e: e["event"] == "camera_closed")
    held = [e["clue"] for e in ev if e["event"] == "clue_held"]
    return {
        "session": os.path.basename(path)[:3],
        "title_s": round(start, 1) if start is not None else "",
        "playtime_s": span(start, solved),
        "welcome_letter_s": card("welcome_letter"),
        "arya_letter_s": card("arya_letter"),
        "office_to_shop_s": span(start, shop),
        "shop_to_park_s": span(shop, park),
        "park_to_alex_clue_s": span(park, alex_clue),
        "alex_clue_to_bar_s": span(alex_clue, bar),
        "pond_lead_to_pond_s": span(pond_lead, pond),
        "pond_to_sober_felix_s": span(pond, sober),
        "places_visited_pond_to_felix": " > ".join(after_pond),
        "plaza_to_pigeon_s": span(plaza, found),
        "wrong_pigeon_clicks": len(wrong),
        "different_wrong_pigeons": len(set(wrong)),
        "held_up_pigeon_photo_in_plaza": any(e["event"] == "clue_held" and e["clue"] == "pigeon_photo" and plaza and e["t"] > plaza and (not found or e["t"] < found) for e in ev),
        "clues_held": ",".join(held),
        "felix_75kg": any(e["event"] == "felix_nonsense_branch" for e in ev),
        "nudges": sum(e["event"] == "nudge" for e in ev),
        "nudge_places": ",".join(e["location"] for e in ev if e["event"] == "nudge"),
        "met_regina": any(e["event"] == "character_met" and e["character"] == "regina" for e in ev),
        "met_marwan": any(e["event"] == "character_met" and e["character"] == "marwan" for e in ev),
        "animal_clicks": sum(e["hotspot"] in ANIMALS for e in clicks),
        "object_spot_clicks": sum(e["hotspot"] in SPOTS for e in clicks),
        "map_opens": sum(e["event"] == "map_opened" for e in ev),
        "notebook_opens": sum(e["event"] == "notebook_opened" for e in ev),
        "clue_views": sum(e["event"] == "clue_viewed" for e in ev),
        "travels": len(travels),
        "options_opened": sum(e["event"] == "options_opened" for e in ev),
        "camera_s": span(cam_open, cam_close),
        "session_s": round(ev[-1]["t"], 1),
    }, collections.Counter((e["location"], e["hotspot"]) for e in clicks)


def main(folder, out):
    rows, hotspots = [], collections.Counter()
    for path in sorted(glob.glob(os.path.join(folder, "*.jsonl"))):
        row, counts = session(path)
        rows.append(row)
        hotspots += counts
    with open(out, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)
    print(f"{len(rows)} sessions -> {out}")
    for key in ["playtime_s", "title_s", "welcome_letter_s", "arya_letter_s", "office_to_shop_s", "shop_to_park_s",
                "park_to_alex_clue_s", "alex_clue_to_bar_s", "pond_lead_to_pond_s", "pond_to_sober_felix_s",
                "plaza_to_pigeon_s", "wrong_pigeon_clicks", "animal_clicks", "object_spot_clicks", "map_opens",
                "notebook_opens", "clue_views", "travels", "camera_s"]:
        v = sorted(r[key] for r in rows if r[key] != "")
        q = statistics.quantiles(v, n=4)
        print(f"{key:24} n={len(v):2} min={v[0]:7} q1={q[0]:7.1f} median={statistics.median(v):7.1f} q3={q[2]:7.1f} max={v[-1]:7}")
    for key in ["felix_75kg", "met_regina", "met_marwan", "held_up_pigeon_photo_in_plaza"]:
        print(f"{key:24} {sum(r[key] for r in rows)}/{len(rows)}")
    print("sessions with nudges", sum(r["nudges"] > 0 for r in rows), "total", sum(r["nudges"] for r in rows),
          collections.Counter(p for r in rows for p in r["nudge_places"].split(",") if p))
    print("wrong pigeon >0:", sum(r["wrong_pigeon_clicks"] > 0 for r in rows))
    print("HOTSPOTS", hotspots.most_common())


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
