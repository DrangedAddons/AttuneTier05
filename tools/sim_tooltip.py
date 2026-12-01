"""Runs Tooltip.lua against stand-in frames: placement beside the window and the How to get it lines.
Usage: python -I sim_tooltip.py <folder holding lupa>
"""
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
function UnitFactionGroup() return "Alliance" end
function UnitClass() return "Druid", "DRUID" end
function IsLoggedIn() return false end
function run(path, name, ...) local f = assert(io.open(path, 'rb')); local s = f:read('*a'); f:close()
  return assert(loadstring(s, '=' .. name))(...) end

-- frames with a box on screen
local function frame(name, left, right, parent, scale)
  local f = { left = left, right = right, parent = parent, scale = scale or 1, shown = true, points = {}, lines = {}, scripts = {} }
  function f:GetParent() return self.parent end
  function f:GetLeft() return self.left end
  function f:GetRight() return self.right end
  function f:GetWidth() return self.right - self.left end
  function f:GetEffectiveScale() return self.scale end
  function f:IsShown() return self.shown end
  function f:ClearAllPoints() self.points = {} end
  function f:SetPoint(p, rel, rp, x, y) self.points[#self.points + 1] = p .. " -> " .. rel.name .. "." .. rp .. " " .. tostring(x) end
  function f:GetScript(k) return self.scripts[k] end
  function f:SetScript(k, fn) self.scripts[k] = fn end
  function f:HookScript(k, fn) local old = self.scripts[k]; self.scripts[k] = function(...) if old then old(...) end fn(...) end end
  function f:GetOwner() return self.owner end
  function f:AddLine(text) self.lines[#self.lines + 1] = text end
  f.name = name
  return f
end
UIParent = frame("UIParent", 0, 4266)
window = frame("AttuneWindow", 1500, 2700, UIParent)
graph = frame("graph", 1600, 2600, window, 0.78)
GameTooltip = frame("GameTooltip", 0, 400, UIParent)
shop1 = frame("Shopping1", 0, 380, UIParent); shop2 = frame("Shopping2", 0, 380, UIParent); shop2.shown = false
GameTooltip.shoppingTooltips = { shop1, shop2 }
hooks = {}
function hooksecurefunc(a, b, c) if type(a) == "table" then hooks[b] = c else hooks[a] = b end end
function Attune_CreateNode(step) end
TooltipComparisonManager = { AnchorShoppingTooltips = function() end, tooltip = GameTooltip }
Enum = { TooltipDataType = { Item = 0 } }
TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn) itemPostCall = fn end }
function GetMoneyString(c) return math.floor(c / 10000) .. "g " .. (math.floor(c / 100) % 100) .. "s" end
Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(caller, id) if id == 16716 then return 142000 end return nil end } } }
C_Timer = { After = function(t, f) end }
""")
run = rt.globals().run
run(os.path.join(A, "Attune", "Locales", "enUS.lua"), "enUS.lua")
rt.execute('AttuneLang = LibStub("AceLocale-3.0"):GetLocale("Attune")')
for f in ("AttuneData.lua", "AttuneQuestGivers.lua", "AttuneClassQuests.lua"):
    run(os.path.join(A, "Attune", f), f)
NS = rt.eval("{}")
for f in ("Data.lua", "Core.lua", "Tooltip.lua"):
    run(os.path.join(A, "AttuneTier05", f), f, "AttuneTier05", NS)
rt.globals().NS = NS
print(rt.eval(r"""(function()
  local out = {}
  local function say(s) out[#out + 1] = s end
  local function stepFor(id) for step, item in pairs(NS.itemSteps) do if item == id then return step end end end
  local function hover(step)
    local cell = _G["Attune_Node_" .. step.ID]
    if not cell then cell = (function() local f = GameTooltip end)() end
    return cell
  end
  say("hooks: " .. tostring(hooks.Attune_CreateNode ~= nil) .. " " .. tostring(hooks.AnchorShoppingTooltips ~= nil) .. " post call: " .. tostring(itemPostCall ~= nil))

  -- a cell frame as Attune makes it: one per step ID, OnEnter set on each draw
  local spaulders = stepFor(16718)
  local cellName = "Attune_Node_" .. spaulders.ID
  local cell = { name = cellName, parent = graph, scripts = {} }
  setmetatable(cell, { __index = GameTooltip })   -- borrow the frame methods
  cell.points, cell.lines = {}, {}
  _G[cellName] = cell
  local function draw(step)
    cell.scripts = {}
    _G["Attune_Node_" .. step.ID] = cell   -- the test uses one frame for every step
    cell:SetScript("OnEnter", function() GameTooltip.owner = cell; GameTooltip.points = { "attune's own point" }; GameTooltip.lines = {}; itemPostCall(GameTooltip) end)
    hooks.Attune_CreateNode(step)
  end
  local function enter() cell.scripts.OnEnter(cell) end

  draw(spaulders); enter()
  say("BoP boss piece, room on the right:")
  say("  tooltip: " .. table.concat(GameTooltip.points, "; "))
  say("  equipped: " .. table.concat(shop1.points, "; "))
  say("  lines: " .. table.concat(GameTooltip.lines, " | "))

  draw(spaulders); draw(spaulders)
  local n = 0
  local old = arrangeCount
  enter()
  say("drawn three times, tooltip points after one hover: " .. #GameTooltip.points)

  window.left, window.right = 2900, 4100   -- window near the right edge: 166 free on the right, 2900 on the left
  shop1.points = {}
  draw(stepFor(16716)); enter()
  say("BoE trash piece, window at the right edge:")
  say("  tooltip: " .. table.concat(GameTooltip.points, "; "))
  say("  equipped: " .. table.concat(shop1.points, "; "))
  say("  lines: " .. table.concat(GameTooltip.lines, " | "))

  UIParent.right = 1920; window.left, window.right = 360, 1560   -- an ordinary screen: no room either side
  shop1.points = { "the game's own point" }
  draw(stepFor(16714)); enter()
  say("no room outside the window: tooltip " .. table.concat(GameTooltip.points, "; ") .. " / equipped " .. table.concat(shop1.points, "; "))
  say("  lines: " .. table.concat(GameTooltip.lines, " | "))

  draw(stepFor(13512)); enter()
  say("material: " .. table.concat(GameTooltip.lines, " | "))
  draw(stepFor(22014)); enter()
  say("vendor item: " .. table.concat(GameTooltip.lines, " | "))

  -- the same frame now shows another chain's step
  draw({ ID = spaulders.ID, TYPE = "Item", ID_WOWHEAD = "12562" }); enter()
  say("someone else's step on the same frame: tooltip " .. table.concat(GameTooltip.points, "; ") .. ", lines " .. #GameTooltip.lines)
  return table.concat(out, string.char(10))
end)()"""))
