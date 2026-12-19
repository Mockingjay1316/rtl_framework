# Usage: klayout -b -r gds_info.py -rd gds=<path> [-rd out=<png/oas path>]
import pya
ly = pya.Layout()
ly.read(gds)
top = ly.top_cell()
dbu = ly.dbu
bb = top.bbox()
print(f"top_cell={top.name} dbu={dbu} bbox_um=({bb.left*dbu:.3f},{bb.bottom*dbu:.3f})-({bb.right*dbu:.3f},{bb.top*dbu:.3f})")
print(f"cells={ly.cells()} layers={ly.layers()}")
n = 0
for li in ly.layer_indexes():
    it = top.begin_shapes_rec(li)
    while not it.at_end():
        n += 1
        it.next()
print(f"total_flat_shapes={n}")
try:
    out
except NameError:
    out = None
if out:
    ly.write(out)
    print(f"wrote {out}")
