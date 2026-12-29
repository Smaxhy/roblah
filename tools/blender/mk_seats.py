"""HOW EACH BEAST IS SAT ON, measured on its own model (mk_fam_mounts.tack: no part of the beast is in the
rider's torso or legs), written into src/shared/Hunter/Rides.luau (Rides.SEAT: lift, z, legs, bow).
Run it whenever a mount's body, size or saddle changed:   python mk_seats.py
tests/ride_seat_check.luau checks the two against each other in the game's own pose."""
import os
import re

import mk_kinds as mk
import mk_fam_rides  # noqa: F401
import mk_fam_mounts as M

HERE = os.path.dirname(os.path.abspath(__file__))
P = os.path.join(HERE, "..", "..", "src", "shared", "Hunter", "Rides.luau")
s = open(P, encoding="utf8").read()
for i in [i for i in mk.BOSSES if i.startswith("mount_") and i in mk.DESIGNS]:
    mk.make(i)
    q = M.SEATS[i]
    row = re.search(r"\t%s = \{[^\n]*\},\n" % i, s)
    assert row, i
    r = row.group(0)
    r = re.sub(r"\blift = [\d.]+", "lift = %.2f" % q["lift"], r)
    r = re.sub(r"\by = [-\d.]+", "y = 0", r)
    r = re.sub(r"\bz = [-\d.]+", "z = %.2f" % q["z"], r) if re.search(r"\bz = ", r) else r.replace("y = 0,", "y = 0, z = %.2f," % q["z"])
    r = re.sub(r"\blegs = \{[^}]*\}", "legs = { %d, %d }" % q["legs"], r)
    r = re.sub(r"\bbow = [-\d.]+", "bow = %d" % q["bow"], r)
    s = s.replace(row.group(0), r)
    print(i, q)
open(P, "w", encoding="utf8").write(s)
