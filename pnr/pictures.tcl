# Pictures of each layout step, and the position of every gate for the two maps
set R pnr/runs
set I docs/images
read_db $R/$::env(STEP).odb
switch $::env(STEP) {
    2_floorplan { save_image -width 1200 $I/layout_1_floorplan.png }
    4_clock {
        save_image -width 1200 -display_option {Nets/Power false} \
            -display_option {Nets/Ground false} $I/layout_2_placement.png
        set f [open $R/cells.csv w]
        foreach inst [[ord::get_db_block] getInsts] {
            set b [$inst getBBox]
            puts $f "[$inst getName],[[$inst getMaster] getName],[$b xMin],[$b yMin],[$b xMax],[$b yMax]"
        }
        close $f
        # Clock wires: from each clock buffer to the cells it drives
        set f [open $R/clock.csv w]
        foreach net [[ord::get_db_block] getNets] {
            if {[$net getSigType] ne "CLOCK"} continue
            set out [$net getFirstOutput]
            set from [expr {$out eq "NULL" ? "PIN" : [[$out getInst] getName]}]
            foreach pin [$net getITerms] {
                if {[$pin isInputSignal]} { puts $f "$from,[[$pin getInst] getName]" }
            }
        }
        close $f
    }
    5_route {
        save_image -width 1200 $I/layout_5_routing.png
    }
}
