# OpenROAD keeps names such as "u_array/row[0]/x". OpenSTA reads the "/" as a level
# of the design and cannot match the wires, so write plain names in both files
import re
import sys

vfile, sfile = sys.argv[1:3]
v, s = open(vfile).read(), open(sfile).read()
new = {}

def plain(m):
    new[m[1]] = re.sub(r"\W", "_", m[1])
    return new[m[1]] + " "

v = re.sub(r"\\(\S+)\s", plain, v)
if len(set(new.values())) != len(new):
    sys.exit("Two names became the same")

def in_map(m):
    name = m[2].replace("\\", "")
    base, bit = re.match(r"(.*?)(\[\d+\])?$", name).groups()
    if name in new:                      # a gate or a single wire
        name = new[name]
    elif bit and base in new:            # one bit of a bus
        name = new[base] + bit
    return "%s %s\n" % (m[1], name)

start, end = s.index("*NAME_MAP"), s.index("*D_NET")
s = s[:start] + re.sub(r"^(\*\d+) (\S+)\n", in_map, s[start:end], flags=re.M) + s[end:]
open(vfile, "w").write(v)
open(sfile, "w").write(s)
print("Names changed:", len(new))
