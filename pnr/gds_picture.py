# Pictures of the finished chip: the whole chip and a close-up
import sys
import klayout.db as db
import klayout.lay as lay

gds, folder = sys.argv[1:3]
view = lay.LayoutView()
view.load_layout(gds, True)
view.max_hier()
view.clear_layers()
for layer, color, solid in ((64, 0x1b2a41, True), (65, 0x3f7d4e, True), (66, 0xc0392b, True),
                            (67, 0x8e7cc3, False), (68, 0x4a90e2, False), (69, 0xe056c1, False),
                            (70, 0x2ec4b6, False), (71, 0xf2c94c, False), (72, 0xf2994a, False)):
    p = lay.LayerPropertiesNode()        # wells, silicon, gates, then metals from bottom to top
    p.source = "%d/20" % layer
    p.fill_color = p.frame_color = color
    p.dither_pattern = 0 if solid else 4
    view.insert_layer(view.end_layers(), p)
view.set_config("background-color", "#000000")
view.set_config("text-visible", "false")
view.set_config("grid-visible", "false")
view.set_config("cell-box-visible", "false")
view.zoom_fit()
view.save_image_with_options(folder + "/layout_6_chip.png", 1400, 1400, 1, 2, 0, db.DBox(), False)
box = view.active_cellview().layout().top_cell().dbbox()
x, y = box.left + box.width() * 0.25, box.bottom + box.height() * 0.8
view.zoom_box(db.DBox(x - 14, y - 10.5, x + 14, y + 10.5))
view.save_image_with_options(folder + "/layout_7_closeup.png", 1400, 1050, 1, 2, 0, db.DBox(), False)
