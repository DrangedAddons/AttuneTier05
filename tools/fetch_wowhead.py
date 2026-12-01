"""Fetch names, icons and objective text for every item, quest and NPC in the chain
from wowhead.com/forever's tooltip endpoint into wowhead.json. check.py reads that file."""
import urllib.request, json, re, html, time, os, sys
from concurrent.futures import ThreadPoolExecutor
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "wowhead.json")
D1 = {
 "HUNTER": [16680,16681,16676,16675,16679,16677,16674,16678], "MAGE": [16685,16683,16684,16682,16689,16686,16688,16687],
 "DRUID": [16716,16714,16717,16715,16718,16720,16706,16719], "WARRIOR": [16736,16735,16737,16734,16733,16731,16730,16732],
 "PRIEST": [16696,16697,16692,16691,16695,16693,16690,16694], "WARLOCK": [16702,16703,16705,16704,16701,16698,16700,16699],
 "PALADIN": [16723,16722,16724,16725,16729,16727,16726,16728], "ROGUE": [16713,16710,16712,16711,16708,16707,16721,16709],
 "SHAMAN": [16673,16671,16672,16670,16669,16667,16666,16668]}
ITEMS = [21928,22381,16006,16203,13423,22338,21937,21936,21935,21938,21939,11371,12810,14342,15407,21982,22224,14344,20520,22047,21987,21988,279415,22014,22227,22226,22229,22228,21984,22046,22094,13512,22138,22115,22056,22048,22057,9061,21946,21986,21983,22049,22050,22051,22052,22137]
ITEMS += [i for v in D1.values() for i in v]
QUESTS = list(range(84147, 84211)) + [97411,97412,97413,97414,97447,97448,97449,97450] + [8922,8923,8921,8924,8925,8928,8977,8978,8929,8930,8945,8946,8947,8948,8949,8950,9015,8960,9032,8961] + list(range(8962,8971)) + list(range(8985,8993)) + [8994,8995,8996,8997,8998]
NPCS = [230319,230317,16014,16016,16031,16032,16033,16073,16043,16015,10440,16059,16042,270451,9017,9816,16080,16097,16101,16102,16118]
def get(kind, i):
    u = "https://nether.wowhead.com/forever/tooltip/%s/%d" % (kind, i)
    for attempt in range(3):
        try:
            req = urllib.request.Request(u, headers={"User-Agent": "Mozilla/5.0 (tooltip-client)"})
            return kind, i, json.loads(urllib.request.urlopen(req, timeout=25).read())
        except Exception as e:
            err = str(e); time.sleep(1.5)
    return kind, i, {"error": err}
def text(t):
    t = re.sub(r"<br\s*/?>", "\n", t or ""); t = re.sub(r"<[^>]+>", "", t); return html.unescape(t).strip()
jobs = [("item", i) for i in ITEMS] + [("quest", q) for q in QUESTS] + [("npc", n) for n in NPCS]
res = {"item": {}, "quest": {}, "npc": {}}
with ThreadPoolExecutor(5) as ex:
    for kind, i, d in ex.map(lambda j: get(*j), jobs):
        if "error" in d: res[kind][i] = {"error": d["error"]}; continue
        e = {"name": d.get("name")}
        if kind == "item": e["icon"] = d.get("icon"); e["quality"] = d.get("quality")
        if kind == "quest": e["text"] = text(d.get("tooltip"))
        if kind == "npc": e["text"] = text(d.get("tooltip")); e["map"] = d.get("map")
        res[kind][i] = e
json.dump(res, open(OUT, "w", encoding="utf-8"), indent=0)
print({k: len(v) for k, v in res.items()}, "errors:", [(k, i) for k in res for i, e in res[k].items() if "error" in e or not e.get("name")])
