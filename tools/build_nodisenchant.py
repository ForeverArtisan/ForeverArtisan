#!/usr/bin/env python3
"""Builds ForeverArtisan_Core/NoDisenchantData.lua: the weapons and armor the game won't disenchant
(the wands enchanters make, PvP rank gear, some quest items), from the game's own item data. The
"can't be disenchanted" flag (ItemSparse Flags_0, 0x8000) isn't something addons can ask for in game,
so without this the tooltips offer a disenchant the game then refuses.

  python3 tools/build_nodisenchant.py <ItemSparse.csv> <Item.csv> [repo folder]

Get both CSVs for the current Forever build from
  https://wago.tools/db2/ItemSparse/csv?build=<build>
  https://wago.tools/db2/Item/csv?build=<build>
(the build is on the login screen, bottom left, or in "World of Warcraft/.build.info"; product wowf).
Only green, blue and purple weapons and armor are kept (the only items FA offers a disenchant for).
Rerun after a patch. Never edit the output by hand.
"""
import csv, os, re, sys

NO_DISENCHANT = 0x8000

def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    sparse, item, repo = sys.argv[1], sys.argv[2], (sys.argv[3] if len(sys.argv) > 3 else ".")
    build = re.search(r"(\d+\.\d+\.\d+\.\d+)", os.path.basename(sparse))
    with open(item, newline="", encoding="utf-8") as f:
        cls = {int(r["ID"]): int(r["ClassID"] or 0) for r in csv.DictReader(f)}
    ids = []
    with open(sparse, newline="", encoding="utf-8") as f:
        for r in csv.DictReader(f):
            i = int(r["ID"])
            if int(r["OverallQualityID"] or 0) in (2, 3, 4) and cls.get(i) in (2, 4) \
                    and int(r["Flags_0"] or 0) & NO_DISENCHANT:
                ids.append(i)
    ids.sort()
    out = os.path.join(repo, "ForeverArtisan_Core", "NoDisenchantData.lua")
    with open(out, "w", encoding="utf-8", newline="\n") as w:
        w.write("-- Copyright (c) 2026 ForeverArtisan. All rights reserved.\n")
        w.write("-- ForeverArtisan: Core: weapons and armor the game won't disenchant, from the game's item data\n")
        w.write("-- (ItemSparse%s, the \"can't be disenchanted\" flag). [item id] = true.\n" % (", build " + build.group(1) if build else ""))
        w.write("-- Made by tools/build_nodisenchant.py. Never edit by hand; rerun it after a patch.\n")
        w.write("ForeverArtisan.NoDisenchantData = {\n")
        for k in range(0, len(ids), 12):
            w.write("  " + " ".join("[%d]=true," % i for i in ids[k:k + 12]) + "\n")
        w.write("}\n")
    print("%d items the game won't disenchant -> %s" % (len(ids), out))

if __name__ == "__main__":
    main()
