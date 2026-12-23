# Joins the routed design (DEF) with the real drawings of the gates (GDS)
import os
import sys
import klayout.db as db

lib, deffile, out = [os.path.abspath(p) for p in sys.argv[1:4]]
tech = db.Technology()
tech.load(lib + "/sky130hd.lyt")
opt = tech.load_layout_options
opt.lefdef_config.read_lef_with_def = False
opt.lefdef_config.lef_files = [lib + "/sky130_fd_sc_hd.tlef", lib + "/sky130_fd_sc_hd_merged.lef"]

chip = db.Layout()
chip.read(deffile, opt)
top = chip.cell("systolic_top")

# Empty the gate outlines, then fill them from the library drawings
for c in chip.each_cell():
    if c.cell_index() != top.cell_index() and not c.name.startswith("VIA") and c.name.startswith("sky130_"):
        c.clear()
chip.read(lib + "/sky130_fd_sc_hd.gds")

final = db.Layout()                      # keep only the cells that the chip uses
final.dbu = chip.dbu
t = final.create_cell("systolic_top")
t.copy_tree(top)
empty = [c.name for c in final.each_cell() if c.is_empty()]
if empty:
    sys.exit("Cells without a drawing: %s" % empty)

# Metal 3 pieces must be at least 0.24 um2. The router leaves some short ones
# smaller, so make each of them a little bigger where there is free space
um = 1 / final.dbu
met3 = final.layer(70, 20)
shapes = db.Region(t.begin_shapes_rec(met3)).merged()
added = 0
for p in shapes.with_area(0, int(0.24 * um * um), False).each():
    b = p.bbox()
    dy = int(round((0.245 * um * um / b.width() - b.height()) / 5 + 0.5)) * 5
    dx = int(round((0.245 * um * um / b.height() - b.width()) / 5 + 0.5)) * 5
    for new in (db.Box(b.left, b.bottom, b.right, b.top + dy), db.Box(b.left, b.bottom - dy, b.right, b.top),
                db.Box(b.left, b.bottom, b.right + dx, b.top), db.Box(b.left - dx, b.bottom, b.right, b.top)):
        near = shapes.interacting(db.Region(new.enlarged(int(0.3 * um) - 1, int(0.3 * um) - 1)))
        if near.count() == 1:            # only itself is within the 0.3 um spacing
            t.shapes(met3).insert(new)
            added += 1
            break
    else:
        print("No free space next to", b)
print("Small metal 3 pieces made bigger:", added)

final.write(out)
b = t.dbbox()
print("GDSII written: %d cell types, chip size %.0f x %.0f um" % (final.cells(), b.width(), b.height()))
