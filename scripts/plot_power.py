# Draws the power chart. "power" = before layout, "layout_power" = after layout
import csv
import sys
import matplotlib
matplotlib.use("Agg")                    # draw to a file, no window needed
import matplotlib.pyplot as plt

name = sys.argv[1]
when = "after" if name == "layout_power" else "before"
rows = list(csv.DictReader(open(f"reports/{name}.csv")))
off = [float(r["off_mW"]) for r in rows]
on  = [float(r["on_mW"]) for r in rows]
x   = range(len(rows))
w   = 0.34

fig, ax = plt.subplots(figsize=(8, 4.8), dpi=150)
ax.bar([i - 0.18 for i in x], off, w, color="#2a78d6", label="Zero-skipping OFF")
ax.bar([i + 0.18 for i in x], on,  w, color="#eb6834", label="Zero-skipping ON")
for i in x:
    ax.text(i - 0.18, off[i] + 0.1, f"{off[i]:.1f}", ha="center", color="#52514e")
    ax.text(i + 0.18, on[i] + 0.1, f"{on[i]:.1f}\n(-{100*(off[i]-on[i])/off[i]:.0f}%)",
            ha="center", color="#0b0b0b")

ax.set_xticks(list(x))
ax.set_xticklabels([r["zeros"] + "%" for r in rows])
ax.set_xlabel("Zeros in matrix A")
ax.set_ylabel("Total power (mW)")
ax.set_ylim(0, max(off) * 1.25)
ax.set_title(f"Power at 100 MHz, {when} layout", loc="left")
ax.grid(axis="y", color="#e1e0d9", linewidth=0.8)
ax.set_axisbelow(True)
ax.tick_params(length=0)
for side in ("top", "right", "left"):
    ax.spines[side].set_visible(False)
ax.legend(frameon=False, loc="upper right", ncol=2)
fig.tight_layout()
fig.savefig(f"docs/images/{name}_chart.png")
