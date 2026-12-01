"""Read QuestieDB's baked TOC store into Python dicts.

QuestieDB_Forever.toc holds every quest, NPC, item and object as base64 CBOR in
"## X-Quest-<id>-<field>: ..." lines. Field numbers are in QuestieDB/src/meta/*Meta.lua.
Usage: python -I questiedb.py Quest=84148 Npc=230319 Item=279415
"""
import base64
import re
import struct
import sys
from pathlib import Path

TOC = Path(__file__).resolve().parents[2] / "QuestieDB" / "QuestieDB_Forever.toc"
CACHE = None


def cbor(data, pos=0):
    b = data[pos]
    major, info = b >> 5, b & 31
    pos += 1
    if major == 7:
        if info == 20:
            return False, pos
        if info == 21:
            return True, pos
        if info in (22, 23):
            return None, pos
        if info == 25:
            return struct.unpack(">e", data[pos:pos + 2])[0], pos + 2
        if info == 26:
            return struct.unpack(">f", data[pos:pos + 4])[0], pos + 4
        if info == 27:
            return struct.unpack(">d", data[pos:pos + 8])[0], pos + 8
        raise ValueError("simple %d" % info)
    if info < 24:
        n = info
    elif info == 24:
        n = data[pos]; pos += 1
    elif info == 25:
        n = int.from_bytes(data[pos:pos + 2], "big"); pos += 2
    elif info == 26:
        n = int.from_bytes(data[pos:pos + 4], "big"); pos += 4
    elif info == 27:
        n = int.from_bytes(data[pos:pos + 8], "big"); pos += 8
    else:
        raise ValueError("indefinite length")
    if major == 0:
        return n, pos
    if major == 1:
        return -1 - n, pos
    if major == 2:
        return data[pos:pos + n], pos + n
    if major == 3:
        return data[pos:pos + n].decode("utf-8", "replace"), pos + n
    if major == 4:
        out = []
        for _ in range(n):
            v, pos = cbor(data, pos)
            out.append(v)
        return out, pos
    if major == 5:
        out = {}
        for _ in range(n):
            k, pos = cbor(data, pos)
            v, pos = cbor(data, pos)
            out[k] = v
        return out, pos
    if major == 6:
        return cbor(data, pos)
    raise ValueError(major)


def load():
    raw = {}
    rx = re.compile(r"^## X-(Quest|Npc|Item|Object)-(\d+)-([0-9A-Za-z-]+): (.*)$")
    for line in TOC.read_text(encoding="utf-8").splitlines():
        m = rx.match(line)
        if m:
            raw[(m.group(1), int(m.group(2)), m.group(3))] = m.group(4)
    db = {"Quest": {}, "Npc": {}, "Item": {}, "Object": {}}
    for (kind, eid, field), val in raw.items():
        if "-" in field:
            continue  # chunk part, joined below
        cm = re.match(r"^~(\d+)~$", val)
        if cm:
            val = "".join(raw[(kind, eid, "%s-%d" % (field, i))] for i in range(1, int(cm.group(1)) + 1))
        try:
            dec, _ = cbor(base64.b64decode(val))
        except Exception as e:  # keep going, report
            dec = "ERR %s" % e
        ent = db[kind].setdefault(eid, {})
        if field == "S":
            if isinstance(dec, dict):
                ent.update(dec)
        else:
            ent[int(field)] = dec[0] if isinstance(dec, list) and len(dec) == 1 else dec
    return db


if __name__ == "__main__":
    db = load()
    print({k: len(v) for k, v in db.items()})
    for arg in sys.argv[1:]:
        kind, eid = arg.split("=")
        print(arg, db[kind][int(eid)])
