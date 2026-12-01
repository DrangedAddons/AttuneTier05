"""Runs the keep-listed override and the link marking against a cut-down copy of Attune's list builder.
Usage: python -I sim_list.py <folder holding lupa>
"""
# Load as a Horde druid with stand-ins for the game and for Attune's list builder,
# then check the keep-in-section override and the link sync.
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, sys.argv[1])
import lupa.lua51 as lua51
A = os.path.dirname(os.path.dirname(HERE))
rt = lua51.LuaRuntime(unpack_returned_tuples=True)
rt.execute(r"""
Attune_Data = {}
local apps = {}
local silent = { __index = function(self, key) rawset(self, key, key) return key end }
local lib = {}
function lib:NewLocale(app, locale) apps[app] = apps[app] or setmetatable({}, silent)
  if locale ~= 'enUS' then return nil end
  return setmetatable({}, { __newindex = function(_, k, v) rawset(apps[app], k, v == true and k or v) end }) end
function lib:GetLocale(app) return apps[app] end
function LibStub() return lib end
function UnitFactionGroup() return "Horde", "Horde" end
function UnitClass() return "Druid", "DRUID", 11 end
function UnitName() return "Testy", "McTest" end
function IsLoggedIn() return false end
flagged = {}
function Attune_QuestFlaggedCompleted(q) return flagged[tonumber(q)] end
timers = {}
C_Timer = { After = function(t, f) timers[#timers + 1] = f end }
frames = {}
function CreateFrame() local f = { events = {} }
  function f:RegisterEvent(e) self.events[e] = true end
  function f:UnregisterEvent(e) self.events[e] = nil end
  function f:SetScript(_, fn) self.handler = fn end
  frames[#frames + 1] = f return f end
Attune_DB = { archiveCompleted = true, toons = { ["Testy McTest"] = { done = {}, attuned = {}, skip = {} } } }
toon = Attune_DB.toons["Testy McTest"]
calls = {}
function Attune_CheckComplete() calls[#calls + 1] = "complete" end
function Attune_ForceAttuneTabRefresh() calls[#calls + 1] = "refresh" end
-- Attune's own two functions, cut down to the lines that decide where a chain is listed.
function Attune_IsSkipped(id) return toon.skip[id] == true end
function Attune_LoadTree()
  listed, archived = {}, {}
  for _, a in ipairs(Attune_Data.attunes) do
    if a.FACTION == "Horde" or a.FACTION == "Both" then
      local skipped = Attune_IsSkipped(a.ID)
      local done = (a.CLASS == nil or a.CLASS == "DRUID") and (toon.attuned[a.ID] or 0) >= 100
      if skipped then elseif Attune_DB.archiveCompleted and done then archived[#archived + 1] = a.ID
      else listed[#listed + 1] = a.ID end
    end
  end
end
function run(path, name, ...) local f = assert(io.open(path, 'rb')); local s = f:read('*a'); f:close()
  if s:sub(1,3) == '\239\187\191' then s = s:sub(4) end
  return assert(loadstring(s, '=' .. name))(...) end
""")
run = rt.globals().run
run(os.path.join(A, "Attune", "Locales", "enUS.lua"), "enUS.lua")
rt.execute('AttuneLang = LibStub("AceLocale-3.0"):GetLocale("Attune")')
for f in ("AttuneData.lua", "AttuneQuestGivers.lua", "AttuneClassQuests.lua"):
    run(os.path.join(A, "Attune", f), f)
NS = rt.eval("{}")
run(os.path.join(A, "AttuneTier05", "Data.lua"), "Data.lua", "AttuneTier05", NS)
run(os.path.join(A, "AttuneTier05", "Core.lua"), "Core.lua", "AttuneTier05", NS)
print(rt.eval(r"""(function()
  local out = {}
  local function has(t, v) for _, x in ipairs(t) do if x == v then return true end end return false end
  local function say(s) out[#out + 1] = s end
  -- Horde druid block: class 1, faction 2 -> base 8010. Bracers 8011, Belt 8012, Gloves 8013, overview 8019.
  toon.attuned["8011"] = 100; toon.attuned["8012"] = 100; toon.attuned["8013"] = 100
  toon.attuned["160"] = 100   -- Ragefire Chasm, a Horde dungeon chain: must still be archived
  Attune_LoadTree()
  say("set unfinished: bracers listed=" .. tostring(has(listed, "8011")) .. " belt listed=" .. tostring(has(listed, "8012"))
    .. " RFC archived=" .. tostring(has(archived, "160")) .. " setting after=" .. tostring(Attune_DB.archiveCompleted))
  flagged[84203] = true       -- Saving the Best for Last, Horde druid
  Attune_LoadTree()
  say("set finished:   bracers archived=" .. tostring(has(archived, "8011")) .. " RFC archived=" .. tostring(has(archived, "160")))
  flagged[84203] = nil
  Attune_DB.archiveCompleted = false
  Attune_LoadTree()
  say("archiving off:  bracers listed=" .. tostring(has(listed, "8011")) .. " RFC listed=" .. tostring(has(listed, "160")) .. " setting after=" .. tostring(Attune_DB.archiveCompleted))
  Attune_DB.archiveCompleted = true
  -- link sync: a hand-in turned in
  local f = frames[1]
  f.handler(f, "PLAYER_ENTERING_WORLD")
  f.handler(f, "QUEST_TURNED_IN", 84171)   -- Just Compensation, Horde druid
  f.handler(f, "QUEST_TURNED_IN", 12345)
  say("timers queued: " .. #timers .. ", login event still registered: " .. tostring(f.events.PLAYER_ENTERING_WORLD))
  timers[2]()
  local n = 0
  local keys = {}
  for k in pairs(toon.done) do n = n + 1; keys[#keys + 1] = k end
  table.sort(keys)
  say("link steps marked done: " .. n .. " -> " .. table.concat(keys, ", "))
  say("attune calls: " .. table.concat(calls, ", "))
  calls = {}
  timers[1]()
  say("second sync changes nothing: " .. #calls .. " calls")
  return table.concat(out, string.char(10))
end)()"""))
