# Draws two maps of the placed chip: the PEs, and the clock tree
import re
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.collections import LineCollection, PolyCollection

hues = ["#2a78d6", "#eb6834", "#1baf7a", "#8a63d2"]        # one color per PE row
fade = [1.0, 0.78, 0.56, 0.38]                             # lighter for each PE column
boxes, colors, where, center = [], [], {}, {}
for line in open("pnr/runs/cells.csv"):
    name, kind, *p = line.strip().rsplit(",", 5)
    if "tapvpwrvgnd" in kind:
        continue
    x0, y0, x1, y1 = [int(v) / 1000 for v in p]            # database units to um
    center[name] = ((x0 + x1) / 2, (y0 + y1) / 2)
    boxes.append([(x0, y0), (x1, y0), (x1, y1), (x0, y1)])
    m = re.search(r"row\\?\[(\d)\\?\]\.col\\?\[(\d)\\?\]\.u_pe", name)
    if m:
        r, c = int(m[1]), int(m[2])
        colors.append(matplotlib.colors.to_rgba(hues[r], fade[c]))
        where.setdefault((r, c), []).append(((x0 + x1) / 2, (y0 + y1) / 2))
    else:
        colors.append("#c9c8c2")                           # controller, ReLU, registers, buffers

# Map 1: the PEs
fig, ax = plt.subplots(figsize=(8, 8.4), dpi=150)
ax.add_collection(PolyCollection(boxes, facecolors=colors, edgecolors="none"))
for (r, c), pts in where.items():
    xs, ys = sorted(p[0] for p in pts), sorted(p[1] for p in pts)
    ax.text(xs[len(xs) // 2], ys[len(ys) // 2], f"PE({r},{c})", ha="center", va="center",
            fontsize=9, color="#0b0b0b", bbox=dict(boxstyle="round", fc="white", ec="none", alpha=0.85))
ax.autoscale()
ax.set_aspect("equal")
ax.set_xlabel("µm")
ax.set_ylabel("µm")
ax.set_title("Where each PE was placed (gray: controller, ReLU, registers, buffers)", loc="left", fontsize=11)
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
fig.tight_layout()
fig.savefig("docs/images/layout_3_pe_map.png")

# Map 2: the clock tree, drawn as straight lines from each buffer to what it drives
links = [line.strip().rsplit(",", 1) for line in open("pnr/runs/clock.csv")]
drivers = {a for a, b in links}
fig, ax = plt.subplots(figsize=(8, 8.4), dpi=150)
ax.add_collection(PolyCollection(boxes, facecolors="#eceae4", edgecolors="none"))
trunk = [(center[a], center[b]) for a, b in links if a in center and b in drivers]
leaf  = [(center[a], center[b]) for a, b in links if a in center and b not in drivers]
ax.add_collection(LineCollection(leaf, colors="#1baf7a", linewidths=0.5, label="Last buffer to flip-flops"))
ax.add_collection(LineCollection(trunk, colors="#eb6834", linewidths=1.4, label="Buffer to buffer or clock gate"))
root = [b for a, b in links if a == "PIN"][0]
ax.plot(*center[root], "o", color="#0b0b0b", markersize=9, label="Start of the clock tree")
ax.autoscale()
ax.set_aspect("equal")
ax.set_xlabel("µm")
ax.set_ylabel("µm")
ax.set_title(f"Clock tree: {len(leaf)} clock inputs", loc="left", fontsize=11)
ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.08), ncol=3, frameon=False, fontsize=9)
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
fig.tight_layout()
fig.savefig("docs/images/layout_4_clock_tree.png")
