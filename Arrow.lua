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

-- Farbe nach Richtung: geradeaus gruen, seitlich gold, hinter dir rot (weich ineinander)
local AHEAD, SIDE, BEHIND = { 0.45, 0.95, 0.55 }, { 1, 0.82, 0.3 }, { 1, 0.45, 0.38 }
local function DirColor(off)   -- off: 0 = geradeaus, 1 = genau hinter dir
  local a, b, t
  if off < 0.5 then a, b, t = AHEAD, SIDE, off * 2 else a, b, t = SIDE, BEHIND, (off - 0.5) * 2 end
  return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
end

local function Build()
  frame = CreateFrame("Button", "WritFinderArrow", UIParent)
  frame:SetSize(180, 74)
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
  frame.arrow:SetSize(40, 40)
  frame.arrow:SetPoint("TOP", 0, 0)
  frame.arrow:SetTexture(ARROW_TEX)
  -- Symbol statt Pfeil (Flugmeister, Anleger, angekommen): rund ausgeschnitten
  frame.icon = frame:CreateTexture(nil, "ARTWORK")
  frame.icon:SetSize(26, 26)
  frame.icon:SetPoint("CENTER", frame.arrow, "CENTER")
  frame.icon:Hide()

  local function Text(size, y)
    local fs = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    local f = fs:GetFont()
    if f then fs:SetFont(f, size, "") end
    fs:SetShadowColor(0, 0, 0, 1)
    fs:SetShadowOffset(1, -1)
    fs:SetPoint("TOP", frame.arrow, "BOTTOM", 0, y)
    fs:SetWidth(320)
    fs:SetJustifyH("CENTER")
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    return fs
  end
  frame.title = Text(12, -1)
  frame.sub = Text(10, -16)
  frame.sub:SetTextColor(0.78, 0.78, 0.78)

  -- Drehung weich nachfuehren, Inhalt alle 0,05 s neu
  frame.elapsed, frame.cur, frame.want = 0, 0, 0
  frame:SetScript("OnUpdate", function(self, dt)
    dt = dt or 0
    local diff = (self.want - self.cur + math.pi) % PI2 - math.pi
    self.cur = (self.cur + diff * math.min(1, dt * 14)) % PI2
    self.arrow:SetRotation(self.cur)
    self.elapsed = self.elapsed + dt
    if self.elapsed < 0.05 then return end
    self.elapsed = 0
    A.Update()
  end)
end

local function ShowIcon(tex)
  frame.arrow:Hide()
  if frame.icon.tex ~= tex then
    frame.icon:SetTexture(tex)
    frame.icon.tex = tex
    if frame.icon.SetMask and tex ~= ICON_DONE then
      pcall(frame.icon.SetMask, frame.icon, "Interface\\CharacterFrame\\TempPortraitAlphaMask")
    end
  end
  frame.icon:Show()
end

local function ShowArrow()
  frame.icon:Hide()
  frame.arrow:Show()
end

-- zweite Zeile: wo, wie weit, wie lange; gekauft fehlt noch -> rot
local function SubLine(where, d, secs, missing)
  local parts = {}
  if where and where ~= "" then parts[#parts + 1] = where end
  if d then parts[#parts + 1] = "|cffffffff" .. math.floor(d + 0.5) .. " yd|r" end
  if secs and secs > 60 then parts[#parts + 1] = "~" .. WF.Travel.Clock(secs) end
  if missing then parts[#parts + 1] = "|cffff6b6bnot bought|r" end
  return table.concat(parts, "  ·  ")
end

function A.Update()
  local st = FirstStop()
  local T = WF.Travel
  if not (st and T) then frame:Hide() return end
  local me = T.PlayerPoint()

  if UnitOnTaxi and UnitOnTaxi("player") then
    ShowIcon(ICON_TAXI)
    frame.title:SetText("Flying")
    frame.sub:SetText("then " .. (StopText(st)))
    return
  end
  if not me then
    frame.arrow:Hide(); frame.icon:Hide()
    frame.title:SetText((StopText(st)))
    frame.sub:SetText("no position here")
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
  frame.title:SetTextColor(1, 0.82, 0)
  if step.final and d and d <= ARRIVED then
    ShowIcon(ICON_DONE)
    frame.title:SetTextColor(0.45, 0.95, 0.55)
    frame.sub:SetText(SubLine(step.sub, nil, nil, step.missing))
  elseif not step.final and d and d <= AT_HUB then
    ShowIcon(step.icon or ICON_TAXI)
    frame.sub:SetText(SubLine((step.sub or "") .. "  |cff73f28c(here)|r", nil, nil, step.missing))
  elseif d then
    ShowArrow()
    -- Richtung: Welt-x zeigt nach Norden, Welt-y nach Westen; Blickrichtung 0 = Norden, gegen den Uhrzeigersinn
    local facing = GetPlayerFacing and GetPlayerFacing()
    if facing then
      local ang = (math.atan2(goal.y - me.y, goal.x - me.x) - facing) % PI2
      frame.want = ang
      local off = math.abs(ang > math.pi and ang - PI2 or ang) / math.pi
      frame.arrow:SetVertexColor(DirColor(off))
      frame.arrow:SetAlpha(1)
    else
      frame.want = 0
      frame.arrow:SetVertexColor(0.8, 0.8, 0.8)
      frame.arrow:SetAlpha(0.5)
    end
    frame.sub:SetText(SubLine(step.sub, d, step.secs, step.missing))
  else
    -- Ziel auf einem anderen Kontinent und kein Weg dorthin
    ShowIcon(ICON_SHIP)
    frame.sub:SetText(SubLine((step.sub or "") .. "  |cffff8060(other continent)|r", nil, nil, step.missing))
  end
end

-- An oder aus, je nach Einstellung und Route; jede Sekunde nachsehen
function A.Check()
  local want = Enabled() and FirstStop() and not (IsInInstance and IsInInstance())
  if want then
    if not frame then Build() end
    if not frame:IsShown() then
      step, lastStop = nil, nil
      frame:Show()
      if UIFrameFadeIn then pcall(UIFrameFadeIn, frame, 0.25, 0, 1) end
    end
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
