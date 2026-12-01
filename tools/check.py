"""Load Attune's real data files plus AttuneTier05 in Lua 5.1 and check the result.

Usage: python -I check.py <folder holding lupa> [CLASS] [Alliance|Horde]
  python -m pip install lupa --target <folder>   (once)

Checks every step against wowhead.json (see fetch_wowhead.py), runs Attune's own
Attune_BuildStepIndex over the merged data, and prints one class's chains as rows.
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, sys.argv[1])
import lupa.lua51 as lua51

ADDONS = os.path.dirname(os.path.dirname(HERE))
ATTUNE = os.path.join(ADDONS, "Attune")
MINE = os.path.dirname(HERE)

rt = lua51.LuaRuntime(unpack_returned_tuples=True)
rt.execute(r"""
Attune_Data = {}
printed = {}
function print(...) local t = {} for i = 1, select('#', ...) do t[#t+1] = tostring(select(i, ...)) end printed[#printed+1] = table.concat(t, ' ') end
local apps = {}
local silent = { __index = function(self, key) rawset(self, key, key) return key end }
local lib = {}
function lib:NewLocale(app, locale, isDefault)
  apps[app] = apps[app] or setmetatable({}, silent)
  if locale ~= 'enUS' then return nil end
  return setmetatable({}, { __newindex = function(_, k, v) rawset(apps[app], k, v == true and k or v) end, __index = function(_, k) return rawget(apps[app], k) end })
end
function lib:GetLocale(app) return apps[app] end
function LibStub() return lib end
function run(path, name, ...)
  local f = assert(io.open(path, 'rb')); local src = f:read('*a'); f:close()
  if src:sub(1, 3) == '\239\187\191' then src = src:sub(4) end
  local chunk = assert(loadstring(src, '=' .. name))
  return chunk(...)
end
""")
run = rt.globals().run
run(os.path.join(ATTUNE, "Locales", "enUS.lua"), "enUS.lua")
rt.execute('AttuneLang = LibStub("AceLocale-3.0"):GetLocale("Attune")')
for f in ("AttuneData.lua", "AttuneQuestGivers.lua", "AttuneClassQuests.lua", "AttuneQuestRewards.lua"):
    run(os.path.join(ATTUNE, f), f)

before = rt.eval("{ #Attune_Data.attunes, #Attune_Data.steps }")
NS = rt.eval("{}")
run(os.path.join(MINE, "Data.lua"), "Data.lua", "AttuneTier05", NS)
run(os.path.join(MINE, "Core.lua"), "Core.lua", "AttuneTier05", NS)
after = rt.eval("{ #Attune_Data.attunes, #Attune_Data.steps }")
print("attunes %d -> %d, steps %d -> %d" % (before[1], after[1], before[2], after[2]))
print("printed:", list(rt.globals().printed.values()))

G = rt.globals()
attunes = [dict(a) for a in G.Attune_Data.attunes.values()]
steps = [dict(s) for s in G.Attune_Data.steps.values()]
lang = G.AttuneLang
quests, givers, npcs = G.Attune_Data.quests, G.Attune_Data.questGivers, G.Attune_Data.npcs
errors = []


def err(msg):
    errors.append(msg)


# 1. unique attune IDs, and each class's chains sit in one run of the list
ids = [a["ID"] for a in attunes]
dup = {i for i in ids if ids.count(i) > 1}
if dup:
    err("duplicate attune IDs: %s" % sorted(dup))
runs = []
for a in attunes:
    key = (a["EXPAC"], a["GROUP"])
    if not runs or runs[-1] != key:
        runs.append(key)
if len(runs) != len(set(runs)):
    err("a group is split into more than one run: %s" % [r for r in runs if runs.count(r) > 1])

mine = [a for a in attunes if 8000 < int(a["ID"]) < 8200]
print("my attunes:", len(mine))
by_attune = {}
for s in steps:
    by_attune.setdefault(s["ID_ATTUNE"], []).append(s)

wh = json.load(open(os.path.join(HERE, "wowhead.json"), encoding="utf-8"))
SETNAMES = {"DRUID": "Wildheart", "HUNTER": "Beaststalker", "MAGE": "Magister", "PALADIN": "Lightforge", "PRIEST": "Devout",
            "ROGUE": "Shadowcraft", "SHAMAN": "Elements", "WARLOCK": "Dreadmist", "WARRIOR": "Valor"}
seen_quests = set()
for a in mine:
    chain = by_attune.get(a["ID"], [])
    sid = {s["ID"] for s in chain}
    if len(sid) != len(chain):
        err("%s duplicate step IDs" % a["ID"])
    ends = [s for s in chain if s["TYPE"] == "End"]
    if len(ends) != 1:
        err("%s has %d End steps" % (a["ID"], len(ends)))
    for s in chain:
        for k in ("ID_ATTUNE", "ID", "TYPE", "STEP", "LOCATION", "ID_WOWHEAD", "ICON", "FOLLOWS", "STAGE"):
            if s.get(k) is None:
                err("%s-%s missing %s" % (a["ID"], s["ID"], k))
        f = s["FOLLOWS"]
        if f != "0":
            if "|" in f and "&" in f:
                err("%s-%s mixed FOLLOWS %s" % (a["ID"], s["ID"], f))
            for p in re.split(r"[|&]", f):
                if p not in sid:
                    err("%s-%s follows missing step %s" % (a["ID"], s["ID"], p))
                elif int(next(x for x in chain if x["ID"] == p)["STAGE"]) >= int(s["STAGE"]):
                    err("%s-%s follows a step that is not above it" % (a["ID"], s["ID"]))
        t, w = s["TYPE"], s["ID_WOWHEAD"]
        if t in ("Quest", "Pick Up", "Turn In"):
            name = lang["Q1_" + w]
            if name == "Q1_" + w:
                err("no quest name for %s" % w)
            if lang["Q2_" + w] == "Q2_" + w:
                err("no quest text for %s" % w)
            first = int(w.split("|")[0])
            if quests[first] is None:
                err("no quest info for %s" % first)
            if givers[first] is None:
                err("no quest giver for %s" % first)
            for q in w.split("|"):
                seen_quests.add(int(q))
                whq = wh["quest"].get(q)
                if whq is None:
                    err("quest %s was never checked against wowhead" % q)
                elif whq["name"] != name:
                    err("quest %s name %r != wowhead %r" % (q, name, whq["name"]))
            # class hand-ins: wowhead's requirement text must name this class's set, and the faction's giver
            if int(w.split("|")[0]) > 84000:
                txt = wh["quest"][w]["text"]
                if SETNAMES[a["CLASS"]] not in txt:
                    err("quest %s is not a %s quest: %s" % (w, a["CLASS"], txt[-120:]))
                giver = "Deliana" if a["FACTION"] == "Alliance" else "Mokvar"
                if giver not in txt:
                    err("quest %s is not a %s quest" % (w, a["FACTION"]))
        elif t == "Item":
            name = lang["I_" + w]
            if name == "I_" + w:
                err("no item name for %s" % w)
            elif wh["item"][w]["name"] != name:
                err("item %s name %r != wowhead %r" % (w, name, wh["item"][w]["name"]))
            if s["ICON"].lower() != ("Interface\\Icons\\" + wh["item"][w]["icon"]).lower():
                err("item %s icon mismatch" % w)
        elif t == "Kill":
            if lang["N1_" + w] == "N1_" + w:
                err("no npc name for %s" % w)
            if npcs[int(w)] is None:
                err("no npc info for %s" % w)
        elif t == "Attune":
            if w not in ids:
                err("%s links to unknown attune %s" % (a["ID"], w))
    # every item a class hand-in asks for (per wowhead) has a step in the chain
    for s in chain:
        if s["TYPE"] == "Turn In":
            req = wh["quest"][s["ID_WOWHEAD"].split("|")[0]]["text"].split("Requirements:")
            if len(req) > 1:
                have = {lang["I_" + x["ID_WOWHEAD"]]: x.get("COUNT") or 1 for x in chain if x["TYPE"] == "Item"}
                for line in req[1].split("\n"):
                    m = re.match(r"\s*-\s*(.+?)(?:\s+x\s+(\d+))?\s*$", line)
                    if not m or m.group(1).startswith("Money"):
                        continue
                    nm, cnt = m.group(1), int(m.group(2) or 1)
                    if nm in have:
                        if have[nm] != cnt:
                            err("%s: %s needs %d, chain says %d" % (s["ID_WOWHEAD"], nm, cnt, have[nm]))
                    else:
                        pass  # an event or kill objective, shown as a Kill step or left to the quest text

# Attune's back-fill: a finished step ticks every step above it (Attune_recursePreviousSteps
# follows "&" links and stops at an "|" row). Finish every step a character can have done
# before touching the chain (level, reputation, items owned ahead of time), run that
# back-fill, and nothing else may come out ticked.
SOURCES, MATERIALS, AHEAD = NS.SOURCES, NS.MATERIALS, NS.AHEAD
def owned_ahead(item):
    m = MATERIALS[item]
    return SOURCES[item] is not None or AHEAD[item] is not None or (m is not None and m[2] is True)
for a in mine:
    chain = {s["ID"]: s for s in by_attune[a["ID"]]}
    done = set()
    for s in chain.values():
        early = s["TYPE"] in ("Level", "Rep") or (s["TYPE"] == "Item" and owned_ahead(int(s["ID_WOWHEAD"])))
        if early:
            done.add(s["ID"])
            if s["TYPE"] != "Level" and s["FOLLOWS"] != "0":
                err("%s-%s can be done early but follows %s" % (a["ID"], s["ID"], s["FOLLOWS"]))
    start = set(done)
    queue = list(done)
    while queue:
        s = chain[queue.pop()]
        f = s["FOLLOWS"]
        if f == "0" or "|" in f:
            continue
        for p in f.split("&"):
            if p not in done:
                done.add(p)
                queue.append(p)
    for extra in sorted(done - start, key=int):
        err("%s (%s): owning things early ticks step %s %s %s" % (a["ID"], a["NAME"], extra, chain[extra]["TYPE"], chain[extra]["ID_WOWHEAD"]))
    # and the chain still hangs together: every step but the first row leads up to a root or the row above
    for s in chain.values():
        if s["FOLLOWS"] == "0" and s["TYPE"] in ("Quest", "Pick Up", "Turn In", "Kill", "End"):
            err("%s-%s %s has nothing above it" % (a["ID"], s["ID"], s["TYPE"]))

missing = set(int(q) for q in wh["quest"]) - seen_quests
print("wowhead chain quests not used by any step:", sorted(missing))
print("errors:", len(errors))
for e in errors[:40]:
    print("  ", e)

# Draw one class's chains the way Attune lays them out: rows by STAGE, right to left by ID.
show = sys.argv[2] if len(sys.argv) > 2 else "HUNTER"
fac = sys.argv[3] if len(sys.argv) > 3 else "Alliance"
i0 = next(i for i, a in enumerate(attunes) if a.get("CLASS") == show)
print()
print("headings in list order:", [g for (e, g) in runs])
print("entries for", show, fac, [(a["NAME"], a.get("SHORT")) for a in mine if a["CLASS"] == show and a["FACTION"] == fac])
for a in mine:
    if a["CLASS"] != show or a["FACTION"] != fac:
        continue
    print("\n== %s  %s  (%s, %s) icon=%s" % (a["ID"], a["NAME"], a["CLASS"], a["FACTION"], a["ICON"]))
    rows = {}
    for s in by_attune[a["ID"]]:
        rows.setdefault(int(s["STAGE"]), []).append(s)
    for st in sorted(rows):
        cells = []
        for s in sorted(rows[st], key=lambda x: -int(x["ID"])):
            t, w = s["TYPE"], s["ID_WOWHEAD"]
            if t in ("Quest", "Pick Up", "Turn In"):
                label = lang["Q1_" + w]
            elif t == "Item":
                label = ("%dx " % s["COUNT"] if s.get("COUNT") else "") + lang["I_" + w]
            elif t == "Kill":
                label = lang["N1_" + w]
            else:
                label = s["STEP"]
            loc = (" @" + s["LOCATION"]) if s["LOCATION"] and t != "Rep" else ""
            cells.append("[%s: %s%s%s]" % (t, label, loc, "*" if s.get("MARKER") else ""))
        sep = "  OR  " if rows[st][0].get("OR") else "   "
        print("  %3d <-%-11s %s" % (st, rows[st][0]["FOLLOWS"], sep.join(cells)))

# Run Attune's own Attune_BuildStepIndex (copied out of Attune.lua at test time) over the merged data.
src = open(os.path.join(ATTUNE, "Attune.lua"), encoding="utf-8", errors="replace").read()
m = re.search(r"\nfunction Attune_BuildStepIndex\(\).*?\nend\n", src, re.S)
rt.execute(m.group(0))
rt.execute("Attune_BuildStepIndex()")
idx = rt.eval("""(function()
  local D = Attune_Data
  local function n(t) local c = 0 for _ in pairs(t or {}) do c = c + 1 end return c end
  local out = {}
  out[#out+1] = 'pickup 84148: ' .. n(D.stepsByPickup[84148]) .. ', turnin 84148: ' .. n(D.stepsByTurnIn[84148])
  out[#out+1] = 'turnin 8960: ' .. n(D.stepsByTurnIn[8960]) .. ', turnin 9032: ' .. n(D.stepsByTurnIn[9032])
  out[#out+1] = 'pickup 8961: ' .. n(D.stepsByPickup[8961]) .. ', kill 16042: ' .. n(D.stepsByKill['16042']) .. ', item 279415: ' .. n(D.stepsByItem['279415'])
  out[#out+1] = 'class of 8011: ' .. tostring(D.attuneClass['8011']) .. ', chain 8018 steps: ' .. n(D.stepsByAttune['8018'])
  local g = D.questGivers
  out[#out+1] = 'giver 84148: ' .. table.concat({tostring(g[84148][1]), g[84148][2], g[84148][3], g[84148][4]}, ' ')
  out[#out+1] = 'giver 9032: ' .. g[9032][4] .. ', giver 8960: ' .. g[8960][4] .. ', giver 8946: ' .. tostring(g[8946][1]) .. ' ' .. g[8946][4] .. ', giver 84180: ' .. g[84180][4]
  out[#out+1] = 'Q1_9032|8960 = ' .. AttuneLang['Q1_9032|8960']
  out[#out+1] = 'Q2_84148 = ' .. AttuneLang['Q2_84148']
  out[#out+1] = 'Q2_97414 = ' .. AttuneLang['Q2_97414']
  out[#out+1] = 'N1_10440 = ' .. AttuneLang['N1_10440'] .. ' | npc 16042 = ' .. table.concat(D.npcs[16042], ' ') .. ' | npc 10440 = ' .. table.concat(D.npcs[10440], ' ')
  return table.concat(out, string.char(10))
end)()""")
print("\n-- index and text spot checks")
print(idx)
