"""Audit 6: colour and value separation, from color_pass.json and its shots.

Per touchable thing: median CIE L* inside its screen rect, against the median
L* of a ring of RING px around it that is in no other element's rect (so the
ring is what is behind it, not the floor it sits on). Prints JSON.
"""
import json, sys
import numpy as np
from PIL import Image

RING = 8
SCALE = 2.0  # screen px per design px
# Live node rects are re-centred: the run stored pos-(16,32)..pos+(16,0).
SIZES = {"scorpion": (30, 34), "bat": (34, 34), "ant": (22, 16), "eyeball": (24, 24), "skeleton": (24, 40)}
HUD = (1200, 0, 1280, 80)  # sword counter and ward, top right
SKIP_THINGS = {"scorpion", "bat", "ant", "eyeball", "sill", "coal", "cage", "beacon"}
SOLID = {"ground", "wall", "castle", "wood", "ladder", "falling", "spikes", "lava", "ground_face",
         "wall_face", "castle_face"}
REPORT = {"ground_face", "castle_face", "wood", "ladder", "falling", "spikes", "lava", "switch",
          "gate", "portal", "plate", "lift", "slab", "sword", "chest", "brazier", "enemy", "hero"}


def lstar(rgb):
    c = rgb / 255.0
    lin = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    y = lin @ np.array([0.2126, 0.7152, 0.0722])
    return np.where(y > 216 / 24389, 116 * np.cbrt(y) - 16, y * 24389 / 27)


def fix(it):
    k = it["kind"]
    x0, y0, x1, y1 = it["rect"]
    if k.startswith("enemy:"):
        name = k.split(":")[2].lower()
        cx, cy = (x0 + x1) / 2, y1
        w, h = next((v for p, v in SIZES.items() if p in name), (28, 28))
        return "enemy", name, [cx - w, cy - h, cx + w, cy + h]
    if k == "hero":
        cx, cy = (x0 + x1) / 2, y1
        return "hero", "hero", [cx - 20, cy - 36, cx + 20, cy + 36]
    return k, k, [min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1)]


def main(d):
    shots = json.load(open(d + "/color_pass.json"))
    rows = []
    for s in shots:
        im = np.asarray(Image.open(d + "/" + s["file"]).convert("RGB")).astype(float)
        H, W, _ = im.shape
        L = lstar(im.reshape(-1, 3)).reshape(H, W)
        items = [fix(it) for it in s["items"] if it["kind"] not in SKIP_THINGS]
        occupied = np.zeros((H, W), bool)
        hx0, hy0, hx1, hy1 = HUD
        occupied[hy0:hy1, hx0:hx1] = True
        for kind, _, r in items:
            x0, y0, x1, y1 = [int(round(v)) for v in r]
            occupied[max(y0, 0):max(min(y1, H), 0), max(x0, 0):max(min(x1, W), 0)] = True
        for kind, name, r in items:
            if kind not in REPORT:
                continue
            x0, y0, x1, y1 = [int(round(v)) for v in r]
            cx0, cy0, cx1, cy1 = max(x0, 0), max(y0, 0), min(x1, W), min(y1, H)
            if cx1 - cx0 < 4 or cy1 - cy0 < 4:
                continue  # off screen
            inner = L[cy0:cy1, cx0:cx1]
            inner_rgb = im[cy0:cy1, cx0:cx1].reshape(-1, 3)
            rx0, ry0, rx1, ry1 = max(x0 - RING, 0), max(y0 - RING, 0), min(x1 + RING, W), min(y1 + RING, H)
            ring = np.zeros((H, W), bool)
            ring[ry0:ry1, rx0:rx1] = True
            ring[cy0:cy1, cx0:cx1] = False
            ring &= ~occupied
            if ring.sum() < 20:
                continue
            li, lr = float(np.percentile(inner, 90)), float(np.median(L[ring]))
            rows.append({"room": s["room"], "at": s["at"], "file": s["file"], "kind": kind, "name": name,
                         "rect": [cx0, cy0, cx1, cy1], "L_thing": round(li, 1), "L_behind": round(lr, 1),
                         "dL": round(abs(li - lr), 1),
                         "rgb_thing": [int(v) for v in np.median(inner_rgb, axis=0)],
                         "rgb_behind": [int(v) for v in np.median(im[ring], axis=0)]})
    # Dominant colours across all shots, outside the HUD: 4-bit-per-channel bins.
    allpix = []
    for s in shots:
        im = np.asarray(Image.open(d + "/" + s["file"]).convert("RGB"))
        px = im.copy()
        px[0:80, 1200:1280] = 0
        allpix.append(px[::2, ::2].reshape(-1, 3))
    allpix = np.concatenate(allpix)
    q = (allpix // 32).astype(int)
    keys = q[:, 0] * 64 + q[:, 1] * 8 + q[:, 2]
    counts = np.bincount(keys, minlength=512)
    top = np.argsort(counts)[::-1][:10]
    dom = []
    for k in top:
        m = keys == k
        mean = allpix[m].mean(axis=0)
        dom.append({"hex": "#%02x%02x%02x" % tuple(int(v) for v in mean), "share": round(counts[k] / len(keys) * 100, 1),
                    "L": round(float(lstar(mean[None, :])[0]), 1)})
    print(json.dumps({"rows": rows, "dominant": dom}, indent=1))


if len(sys.argv) == 2:
    main(sys.argv[1])


def nodes(d):
    """Live nodes: the thing's pixels are where the shot changed when its
    sprites were hidden; behind is the hidden shot at those same pixels."""
    shots = json.load(open(d + "/color_pass.json"))
    out = []
    for s in shots:
        base = np.asarray(Image.open(d + "/" + s["file"]).convert("RGB")).astype(float)
        H, W, _ = base.shape
        for n in s["nodes"]:
            hid = np.asarray(Image.open(d + "/" + n["hidden_file"]).convert("RGB")).astype(float)
            cx, cy = n["centre"]
            x0, y0, x1, y1 = int(max(cx - 96, 0)), int(max(cy - 96, 0)), int(min(cx + 96, W)), int(min(cy + 96, H))
            a, b = base[y0:y1, x0:x1], hid[y0:y1, x0:x1]
            diff = np.abs(a - b).sum(axis=2)
            mask = diff > 24
            if mask.sum() < 12:
                out.append({"room": s["room"], "file": s["file"], "class": n["class"], "name": n["name"],
                            "pixels": int(mask.sum()), "note": "no visible change when hidden"})
                continue
            la = lstar(a[mask]); lb = lstar(b[mask])
            out.append({"room": s["room"], "file": s["file"], "class": n["class"], "name": n["name"],
                        "pixels": int(mask.sum()), "centre": [round(cx), round(cy)],
                        "L_thing": round(float(np.median(la)), 1), "L_behind": round(float(np.median(lb)), 1),
                        "dL": round(float(abs(np.median(la) - np.median(lb))), 1),
                        "rgb_thing": [int(v) for v in np.median(a[mask], axis=0)],
                        "rgb_behind": [int(v) for v in np.median(b[mask], axis=0)]})
    return out


if len(sys.argv) > 2 and sys.argv[2] == "nodes":
    print(json.dumps(nodes(sys.argv[1]), indent=1))
