-- WritFinder: Pfeil zum naechsten Ziel der Einkaufsliste. Zeigt in die Richtung des naechsten
-- Wegpunkts (Flugmeister, Anleger oder Abgabe) und sagt darunter, was als Naechstes zu tun ist.

local WF = _G.WritFinder
if not WF then return end

local A = {}
WF.Arrow = A

local ARROW_TEX = "Interface\\AddOns\\WritFinder\\Media\\Arrow"
local ICON_DONE = "Interface\\RaidFrame\\ReadyCheck-Ready"
local ICON_TAXI = "Interface\\TaxiFrame\\UI-Taxi-Icon-Green"
local ICON_SHIP = "Interface\\Icons\\INV_Misc_Spyglass_02"
local ARRIVED = 12          -- Yards: am Ziel
local AT_HUB = 25           -- Yards: beim Flugmeister / am Anleger
local PI2 = math.pi * 2

local frame
local step                  -- was gerade zu tun ist (aus Recompute)
local lastPt, lastStop, lastCalc = nil, nil, 0

local function Enabled()
  local db = WritFinderDB
  return db and db.arrow ~= false and db.shopRoute and db.mapPins
end

-- Der Stopp, zu dem es als Naechstes geht
local function FirstStop()
  local stops = WF.routeStops
  return stops and stops[1]
end

-- Was ist dort abzugeben?
local function StopText(st)
  local g = st.group
  local names = {}
  for _, w in ipairs(g and g.writs or {}) do
    if w.shop and not w.done then names[#names + 1] = w.target or "?" end
  end
  local title = #names == 1 and ("Turn in: " .. names[1]) or ("Turn in " .. #names .. " writs")
  local who = g and g.npc or (g and g.loc and g.loc.zone) or "?"
  return title, who, g and not g.bought
end

local function Dist(a, b)
  if not (a and b) or a.c ~= b.c then return nil end
  local dx, dy = a.x - b.x, a.y - b.y
  return math.sqrt(dx * dx + dy * dy)
end

-- Weg neu rechnen, wenn man sich bewegt hat oder das Ziel ein anderes ist
local function Recompute(me, st)
  local T = WF.Travel
  local target = T and T.Point(st.mapID, st.x, st.y)
  if not target then step = nil return end
  local legs, secs
  if T.Enabled() then legs, secs = T.PathFrom(me, target) end
  if not legs then legs = { { kind = "walk", a = me, b = target } } end
  -- die Linie auf der Karte folgt dem neuen Weg
  st.legs, st.hint, st.flyCost = legs, T.Hint(legs), T.LegsCost(legs)

  local first, nextLeg = legs[1], legs[2]
  local s = { goal = first.b, stop = st, target = target, missing = st.group and not st.group.bought }
  if first.kind ~= "walk" then
    -- schon am Flugmeister / Anleger
    s.goal, nextLeg = first.a, first
  end
  if not nextLeg then
    s.title, s.sub = StopText(st)
    s.final = true
  elseif nextLeg.kind == "fly" then
    s.title = "Fly to " .. T.NodeName(nextLeg.b.id)
    if nextLeg.cost and nextLeg.cost > 0 and GetCoinTextureString then
      s.title = s.title .. "  |cffffffff" .. GetCoinTextureString(nextLeg.cost) .. "|r"
    end
    s.sub = "Flight master " .. T.NodeName(nextLeg.a.id)
    s.icon = ICON_TAXI
  else
    local kind = nextLeg.kind == "tram" and "Deeprun Tram" or nextLeg.kind
    s.title = "Take the " .. kind .. " to " .. T.PlaceName(nextLeg.b)
    s.sub = "Board at " .. T.PlaceName(nextLeg.a)
    s.icon = ICON_SHIP
  end
  s.secs = secs
  step = s
  if WorldMapFrame and WorldMapFrame:IsShown() and WF.DrawRoute then WF:DrawRoute() end
end

------------------------------------------------------------------------
-- Fenster
------------------------------------------------------------------------
local function SavePos()
  local p, _, rp, x, y = frame:GetPoint()
  WritFinderDB.arrowPos = { p, rp, x, y }
end

local function ShowTip(self)
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:SetText("WritFinder arrow", 1, 1, 1)
  local st = FirstStop()
  if st then
    local title, who = StopText(st)
    GameTooltip:AddLine("Next stop: " .. title .. " (" .. who .. ")", 1, 0.82, 0, true)
    if st.hint then GameTooltip:AddLine("Getting there: " .. st.hint, 0.55, 0.8, 1, true) end
  end
  if WF.routeStops and #WF.routeStops > 1 then
    GameTooltip:AddLine((#WF.routeStops - 1) .. " more stops after this one.", 0.8, 0.8, 0.8)
  end
  GameTooltip:AddLine("Distances are straight lines: mountains and detours are not counted.", 0.5, 0.5, 0.5, true)
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine("Drag to move. Right-click to hide (/writs arrow shows it again).", 0.6, 0.6, 0.6, true)
  GameTooltip:Show()
end

local function Build()
  frame = CreateFrame("Button", "WritFinderArrow", UIParent)
  frame:SetSize(200, 92)
  frame:SetFrameStrata("MEDIUM")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:RegisterForClicks("RightButtonUp")
  frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
  frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); SavePos() end)
  frame:SetScript("OnClick", function(_, button)
    if button == "RightButton" then
      WritFinderDB.arrow = false
      frame:Hide()
      print("|cff33ff99WritFinder:|r Arrow hidden. /writs arrow shows it again.")
      if WF.Refresh then WF:Refresh() end
    end
  end)
  frame:SetScript("OnEnter", ShowTip)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
  local pos = WritFinderDB.arrowPos
  if pos then frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
  else frame:SetPoint("TOP", UIParent, "TOP", 0, -140) end

  frame.arrow = frame:CreateTexture(nil, "ARTWORK")
  frame.arrow:SetSize(48, 48)
  frame.arrow:SetPoint("TOP", 0, 0)
  frame.arrow:SetTexture(ARROW_TEX)
  frame.icon = frame:CreateTexture(nil, "ARTWORK")
  frame.icon:SetSize(34, 34)
  frame.icon:SetPoint("CENTER", frame.arrow, "CENTER")
  frame.icon:Hide()

  local function Text(font, size, y)
    local fs = frame:CreateFontString(nil, "OVERLAY", font)
    local f = fs:GetFont()
    if f then fs:SetFont(f, size, "OUTLINE") end
    fs:SetPoint("TOP", frame.arrow, "BOTTOM", 0, y)
    fs:SetWidth(260)
    fs:SetJustifyH("CENTER")
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    return fs
  end
  frame.title = Text("GameFontNormal", 13, -2)
  frame.sub = Text("GameFontHighlightSmall", 11, -18)
  frame.note = Text("GameFontHighlightSmall", 10, -32)

  frame.elapsed = 0
  frame:SetScript("OnUpdate", function(self, dt)
    self.elapsed = self.elapsed + dt
    if self.elapsed < 0.05 then return end
    self.elapsed = 0
    A.Update()
  end)
end

local function ShowIcon(tex)
  frame.arrow:Hide()
  frame.icon:SetTexture(tex)
  frame.icon:Show()
end

local function ShowArrow()
  frame.icon:Hide()
  frame.arrow:Show()
end

function A.Update()
  local st = FirstStop()
  local T = WF.Travel
  if not (st and T) then frame:Hide() return end
  local me = T.PlayerPoint()

  if UnitOnTaxi and UnitOnTaxi("player") then
    local title = StopText(st)
    ShowIcon(ICON_TAXI)
    frame.title:SetText("Flying...")
    frame.sub:SetText("Then: " .. title)
    frame.note:SetText("")
    return
  end
  if not me then
    frame.arrow:Hide(); frame.icon:Hide()
    frame.title:SetText(StopText(st))
    frame.sub:SetText("|cff999999no position here|r")
    frame.note:SetText("")
    return
  end

  -- neu rechnen: anderes Ziel, 20 Yards bewegt oder alle 3 Sekunden
  local now = GetTime()
  local moved = not lastPt or lastPt.c ~= me.c or (Dist(lastPt, me) or 1e9) > 20
  if st ~= lastStop or moved or now - lastCalc > 3 or not step then
    lastPt, lastStop, lastCalc = me, st, now
    Recompute(me, st)
  end
  if not step then frame:Hide() return end

  local goal = step.goal
  local d = Dist(me, goal)
  frame.title:SetText(step.title or "")
  local where = step.sub or ""
  if step.final and d and d <= ARRIVED then
    ShowIcon(ICON_DONE)
    frame.title:SetText("You're there: " .. (step.title or ""))
    frame.sub:SetText(where)
  elseif not step.final and d and d <= AT_HUB then
    ShowIcon(step.icon or ICON_TAXI)
    frame.sub:SetText(where .. " |cff00ff00(here)|r")
  elseif d then
    ShowArrow()
    -- Richtung: Welt-x zeigt nach Norden, Welt-y nach Westen; Blickrichtung 0 = Norden, gegen den Uhrzeigersinn
    local facing = GetPlayerFacing and GetPlayerFacing()
    if facing then
      local ang = math.atan2(goal.y - me.y, goal.x - me.x) - facing
      ang = ang % PI2
      frame.arrow:SetRotation(ang)
      -- gruen geradeaus, gelb seitlich, rot hinter dir
      local off = math.abs(ang > math.pi and ang - PI2 or ang) / math.pi
      local r = math.min(1, off * 2)
      local g = math.min(1, 2 - off * 2)
      frame.arrow:SetVertexColor(r, g, 0.15)
      frame.arrow:SetAlpha(1)
    else
      frame.arrow:SetRotation(0)
      frame.arrow:SetAlpha(0.4)
    end
    frame.sub:SetText(where .. "  |cffffffff" .. math.floor(d + 0.5) .. " yd|r")
  else
    -- Ziel auf einem anderen Kontinent und kein Weg dorthin
    ShowIcon(ICON_SHIP)
    frame.sub:SetText(where .. "  |cffff8060(other continent)|r")
  end
  local note = ""
  if step.missing then note = "|cffff6060not everything bought yet|r" end
  if step.secs and step.secs > 60 then
    note = (note ~= "" and (note .. "   ") or "") .. "|cffaaaaaaabout " .. T.Clock(step.secs) .. " to the stop|r"
  end
  frame.note:SetText(note)
end

-- An oder aus, je nach Einstellung und Route; jede Sekunde nachsehen
function A.Check()
  local want = Enabled() and FirstStop() and not (IsInInstance and IsInInstance())
  if want then
    if not frame then Build() end
    if not frame:IsShown() then step, lastStop = nil, nil; frame:Show() end
  elseif frame and frame:IsShown() then
    frame:Hide()
  end
end

function A.Toggle()
  WritFinderDB.arrow = WritFinderDB.arrow == false
  A.Check()
  print("|cff33ff99WritFinder:|r Arrow " .. (WritFinderDB.arrow ~= false and "on" or "off") ..
    ((WritFinderDB.arrow ~= false and not FirstStop()) and " (shows once your shopping list has a route)" or "") .. ".")
  if WF.Refresh then WF:Refresh() end
end

if C_Timer and C_Timer.NewTicker then
  C_Timer.NewTicker(1, function() pcall(A.Check) end)
end
