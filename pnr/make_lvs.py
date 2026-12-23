# Reference netlist for LVS: transistors of the gates we use + our design
import re
import sys

cells, design, out = sys.argv[1:4]
chip = open(design).read().replace("\n+", " ")
# Diodes and taps contain no transistors, so there is nothing to compare
chip = "\n".join(l for l in chip.splitlines() if not re.search(r"__(diode|tapvpwrvgnd)_\d$", l)) + "\n"
used = set(re.findall(r"sky130_fd_sc_hd__\w+", chip))

with open(out, "w") as f:
    for m in re.finditer(r"^\.SUBCKT (\S+).*?^\.ENDS[^\n]*\n", open(cells).read(), re.S | re.M):
        if m[1] not in used:
            continue
        lines = [l for l in m[0].replace("\n+", " ").splitlines() if not l.startswith("*")]
        # These two gates are drawn as two separate pairs of transistors in series.
        # The library netlist joins the pairs in the middle. Both work the same,
        # so write the reference the way it is drawn
        if re.search(r"__a21(bo|o)i_2$", m[1]):
            pairs = [l for l in lines if "sndA1" in l]
            lines = [l.replace("m=2", "m=1") if l in pairs else l for l in lines]
            lines[1:1] = [l.replace("MMNA", "MMNX").replace("sndA1", "sndX").replace("m=2", "m=1") for l in pairs]
        f.write("\n".join(lines) + "\n")
    f.write(chip)
