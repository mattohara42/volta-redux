"""Audits 1, 2, 4, 5 and 7 from a run's frames.tsv, text.tsv and skips.json."""
import csv, json, re, sys
from collections import defaultdict

d = sys.argv[1]
frames = list(csv.DictReader(open(d + "/frames.tsv"), delimiter="\t"))
texts = []
for row in csv.DictReader(open(d + "/text.tsv"), delimiter="\t"):
    texts.append((int(row["frame"]), float(row["t"]), json.loads(row["items"])))
skips = json.load(open(d + "/skips.json"))
FPS = 60
SCREEN = 640 * 360  # text rects are in design px (the 640x360 canvas)
out = {}

# Per-frame visible text (alpha > 0.05), carried forward from text.tsv changes.
vis = {}
cur = []
ti = 0
for f in range(1, len(frames) + 1):
    while ti < len(texts) and texts[ti][0] <= f:
        cur = [e for e in texts[ti][2] if e["alpha"] > 0.05]
        ti += 1
    vis[f] = cur

# Appearances: a text string becoming visible after not being visible.
appear = []
shown = {}
for f in range(1, len(frames) + 1):
    now = {e["text"]: e for e in vis[f]}
    for t, e in now.items():
        if t not in shown:
            shown[t] = {"text": t, "start": f, "size": e["size"], "layer": e["layer"], "alphas": []}
        shown[t]["alphas"].append((f, e["alpha"]))
    for t in list(shown):
        if t not in now:
            s = shown.pop(t)
            s["end"] = f
            appear.append(s)
for s in shown.values():
    s["end"] = len(frames)
    appear.append(s)
appear.sort(key=lambda s: s["start"])

fr = {int(r["frame"]): r for r in frames}

def paused(f):
    return fr[f]["paused"] == "true"

def dead(f):
    return fr[f]["dead"] == "true"

# 1. Prompt count per minute: text items on screen at once, plus the HUD.
per_min = []
for m in range(10):
    lo, hi = m * 60 * FPS + 1, min((m + 1) * 60 * FPS, len(frames))
    if lo > len(frames):
        break
    best, best_f = -1, lo
    for f in range(lo, hi + 1):
        n = len(vis[f])
        if n > best:
            best, best_f = n, f
    names = sorted({e["text"] for f in range(lo, hi + 1) for e in vis[f]})
    rooms = sorted({fr[f]["room"] for f in range(lo, hi + 1)})
    per_min.append({"minute": m + 1, "max_text_at_once": best, "texts_seen": names, "rooms": rooms})
out["prompt_count"] = per_min

# 2. Reading load at 1, 5 and 10 minutes.
def words(t):
    return len(re.findall(r"[A-Za-z0-9']+", t))
reading = {}
for mins in (1, 5, 10):
    cut = mins * 60 * FPS
    seen = [s for s in appear if s["start"] <= cut]
    w = sum(words(s["text"]) for s in seen)
    lens = [words(s["text"]) for s in seen]
    # A block a player reads before they can act: text up while the room is
    # paused or the hero is dead (input does nothing).
    blocking = [s for s in seen if any(paused(f) or dead(f) for f in range(s["start"], min(s["end"], len(frames)) + 1))]
    reading[mins] = {"appearances": len(seen), "words": w,
                     "avg_words_per_line": round(sum(lens) / len(lens), 1) if lens else 0,
                     "longest_line": max(lens) if lens else 0,
                     "longest_before_act": max((words(s["text"]) for s in blocking), default=0),
                     "distinct_lines": len({s["text"] for s in seen})}
out["reading"] = reading

# 4. Text on screen at once, in play (not paused).
play = [f for f in vis if not paused(f)]
with_text = [f for f in play if vis[f]]
areas = [sum(e["w"] * e["h"] for e in vis[f]) / SCREEN * 100 for f in play]
out["density"] = {"play_frames": len(play), "frames_with_text": len(with_text),
                  "pct_frames_with_text": round(len(with_text) / len(play) * 100, 1),
                  "max_items": max(len(vis[f]) for f in play),
                  "max_area_pct": round(max(areas), 2),
                  "mean_area_pct_when_text": round(sum(areas[i] for i, f in enumerate(play) if vis[f]) / max(len(with_text), 1), 2)}

# 5. Motion log: each appearance, time to full alpha and time from leaving
# full alpha to gone, and whether input was blocked during it.
log = []
for s in appear:
    a = s["alphas"]
    full = [f for f, al in a if al > 0.99]
    t_in = (full[0] - s["start"]) / FPS if full else None
    t_out = (s["end"] - full[-1]) / FPS if full else None
    blk = sum(1 for f in range(s["start"], min(s["end"], len(frames)) + 1) if paused(f) or dead(f))
    log.append({"t": round(s["start"] / FPS, 2), "text": s["text"], "size": s["size"], "layer": s["layer"],
                "in_s": round(t_in, 2) if t_in is not None else None, "out_s": round(t_out, 2) if t_out is not None else None,
                "on_s": round((s["end"] - s["start"]) / FPS, 2), "blocked_s": round(blk / FPS, 2)})
out["motion"] = log

# Room arrivals: frames from a room change to the hero first moving.
arrivals = []
prev = None
for f in range(1, len(frames) + 1):
    room = fr[f]["room"]
    if room and room != prev and prev is not None:
        x0 = float(fr[f]["x"])
        g = f
        while g < len(frames) and abs(float(fr[g]["x"]) - x0) < 0.5:
            g += 1
        arrivals.append({"t": round(f / FPS, 2), "room": room, "first_move_s": round((g - f) / FPS, 2)})
    prev = room
out["arrivals"] = arrivals

# 7. Dead air in the first 5 minutes: stretches where input does nothing
# (room paused under a card, hero dead or frozen), any length, and the
# longest gaps between new presses.
def stretches(pred, lo, hi):
    res, start = [], None
    for f in range(lo, hi + 1):
        if pred(f) and start is None:
            start = f
        elif not pred(f) and start is not None:
            res.append((start, f))
            start = None
    if start is not None:
        res.append((start, hi))
    return res
hi5 = min(5 * 60 * FPS, len(frames))
blocked = [(a / FPS, b / FPS, ("card" if paused(a) else "death")) for a, b in stretches(lambda f: paused(f) or dead(f), 1, hi5)]
presses = [f for f in range(1, hi5 + 1) if fr[f]["pressed"]]
newtext = [s["start"] for s in appear if s["start"] <= hi5]
events = sorted(set(presses + newtext + [1, hi5]))
gaps = [(a / FPS, b / FPS) for a, b in zip(events, events[1:]) if (b - a) / FPS > 10]
out["dead_air"] = {"blocked": [{"from": round(a, 2), "to": round(b, 2), "s": round(b - a, 2), "why": w} for a, b, w in blocked],
                   "blocked_total_s": round(sum(b - a for a, b, _ in blocked), 2),
                   "gaps_over_10s_without_press_or_new_text": [{"from": round(a, 2), "to": round(b, 2), "s": round(b - a, 2)} for a, b in gaps]}

out["run"] = {"seconds": round(len(frames) / FPS, 1), "deaths": int(fr[len(frames)]["deaths"]),
              "skips": skips, "rooms": sorted({fr[f]["room"] for f in fr if fr[f]["room"]})}
deaths_by_room = defaultdict(int)
for f in range(2, len(frames) + 1):
    if fr[f]["deaths"] != fr[f - 1]["deaths"] and fr[f]["room"] == fr[f - 1]["room"]:
        deaths_by_room[fr[f]["room"]] += 1
out["run"]["deaths_by_room"] = deaths_by_room
time_by_room = defaultdict(int)
for f in fr:
    time_by_room[fr[f]["room"]] += 1
out["run"]["seconds_by_room"] = {k: round(v / FPS, 1) for k, v in time_by_room.items()}
print(json.dumps(out, indent=1))
