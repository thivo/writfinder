-- WritFinder: Reisezeiten fuer die Route. Statt Luftlinie zaehlt, wie lange man wirklich
-- braucht: laufen/reiten, fliegen zwischen gelernten Flugpunkten, Schiffe und Zeppeline.
-- Positionen in Welt-Yards pro Kontinent (0 Oestliche Koenigreiche, 1 Kalimdor).

local _, NS = ...
local WF = _G.WritFinder
local D = NS.TravelData
if not (WF and D) then return end

local T = {}
WF.Travel = T

local FLY_SPEED = 30        -- Yards pro Sekunde im Flug (grob, Classic)
local FLY_EXTRA = 25        -- Flugmeister ansprechen, Start und Landung
local DETOUR = 1.3          -- am Boden geht es selten gerade
local WAIT = 120            -- im Schnitt auf Schiff/Zeppelin warten
local RIDE_SEA = 150        -- Ueberfahrt zwischen den Kontinenten
local FAR = 1e9

-- goblinische Haefen fahren fuer beide Fraktionen, Zeppeline fuer die Horde, der Rest fuer die Allianz
local NEUTRAL = { ["Booty Bay - Ratchet"] = true, ["Steamwheedle Port - Powderfuse Port"] = true }
-- die Tiefenbahn steht nicht in den Tabellen: Eingang Stormwind und Eingang Ironforge
local TRAM = { "tram", "Deeprun Tram", 0, -8349.2, 517.3, 0, -4838.6, -1318.9 }
local CONT_MAP = { [0] = 1415, [1] = 1414 }

local LEARNED = { CURRENT = true, REACHABLE = true, UNREACHABLE = true }

------------------------------------------------------------------------
-- Einstellungen und gelernte Flugpunkte (pro Charakter)
------------------------------------------------------------------------
local function CharKey()
  return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
end

local function KnownTable()
  local db = WritFinderDB and WritFinderDB.flights
  return db and db[CharKey()]
end

function T.UseFlights() return WritFinderDB and WritFinderDB.travelFly ~= false end
function T.UseBoats() return WritFinderDB and WritFinderDB.travelBoat ~= false end
function T.Enabled() return T.UseFlights() or T.UseBoats() end
function T.HasLearned() local k = KnownTable(); return k and next(k) ~= nil end

local function FactionBit()
  local f = UnitFactionGroup("player")
  return f == "Horde" and 2 or (f == "Alliance" and 1 or 3)
end

local function Usable(id)
  local n = D.nodes[id]
  if not n or bit.band(n[5], FactionBit()) == 0 then return false end
  return not n[6] or n[6] == select(2, UnitClass("player"))
end

local function TransportOK(t)
  if t[1] == "zeppelin" then return FactionBit() ~= 1 end
  if t[1] == "airship" or NEUTRAL[t[2]] then return true end
  return FactionBit() ~= 2
end

-- Name eines Flugpunkts in der Sprache des Spiels (vom Spiel gelernt), sonst aus den Daten
local localName = {}
local function NodeName(id)
  local n = localName[id] or (D.nodes[id] and D.nodes[id][1]) or "?"
  return n:match("^[^,]+") or n
end


-- Beim Flugmeister: was die Flugkarte als gelernt zeigt, merken
local function OnTaxiMap()
  -- Name -> Knoten-IDs (Booty Bay gibt es zweimal, je Fraktion)
  local byName = {}
  local function add(name, id)
    if not name or name == "" then return end
    byName[name] = byName[name] or {}
    byName[name][#byName[name] + 1] = id
  end
  for id, n in pairs(D.nodes) do add(n[1], id) end
  if C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap then
    for _, mapID in pairs(CONT_MAP) do
      local ok, list = pcall(C_TaxiMap.GetTaxiNodesForMap, mapID)
      if ok and type(list) == "table" then
        for _, info in ipairs(list) do
          if type(info) == "table" and info.nodeID and D.nodes[info.nodeID] and info.name then
            localName[info.nodeID] = info.name
            add(info.name, info.nodeID)
          end
        end
      end
    end
  end
  WritFinderDB.flights = WritFinderDB.flights or {}
  local key = CharKey()
  local known = WritFinderDB.flights[key] or {}
  local seen = {}
  for i = 1, (NumTaxiNodes and NumTaxiNodes() or 0) do
    local name, kind = TaxiNodeName(i), TaxiNodeGetType(i)
    for _, id in ipairs(byName[name] or {}) do
      if Usable(id) then
        if LEARNED[kind] then seen[id] = true
        elseif kind == "DISTANT" and seen[id] == nil then seen[id] = false end
      end
    end
  end
  local changed = false
  for id, on in pairs(seen) do
    local v = on or nil
    if known[id] ~= v then known[id] = v; changed = true end
  end
  WritFinderDB.flights[key] = known
  if changed then
    if WF.UpdatePins then WF:UpdatePins() end
    if WF.Refresh then WF:Refresh() end
  end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("TAXIMAP_OPENED")
ev:SetScript("OnEvent", function() pcall(OnTaxiMap) end)

------------------------------------------------------------------------
-- Positionen
------------------------------------------------------------------------
-- Kartenpunkt -> { c, x, y } in Welt-Yards
function T.Point(mapID, x, y)
  if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
  local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(x, y))
  if not ok or not cont or not pos then return nil end
  local wx, wy = pos:GetXY()
  if not wx then return nil end
  return { c = cont, x = wx, y = wy, mapID = mapID, mx = x, my = y }
end

function T.PlayerPoint()
  if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return nil end
  local mapID = C_Map.GetBestMapForUnit("player")
  local pos = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
  if not pos then return nil end
  local x, y = pos:GetXY()
  if not x then return nil end
  return T.Point(mapID, x, y)
end

-- Ecken einer Karte in Welt-Yards (wie HereBeDragons: links oben und die Mitte)
local bounds = {}
local function Bounds(m)
  if bounds[m] ~= nil then return bounds[m] end
  local b = false
  local ok1, _, tl = pcall(C_Map.GetWorldPosFromMapPos, m, CreateVector2D(0, 0))
  local ok2, _, mid = pcall(C_Map.GetWorldPosFromMapPos, m, CreateVector2D(0.5, 0.5))
  if ok1 and ok2 and tl and mid then
    local top, left = tl:GetXY()
    local midX, midY = mid:GetXY()
    if top and midX and top ~= midX and left ~= midY then
      b = { top = top, left = left, h = (top - midX) * 2, w = (left - midY) * 2 }
    end
  end
  bounds[m] = b
  return b
end

-- Weltpunkt -> Zonenkarte, in der er liegt (sonst die Karte des Kontinents). Zonen, weil
-- andere Kartenaddons (OpenMap) Zonenkoordinaten sicher umrechnen, Kontinente nicht immer.
function T.MapPos(p)
  if p.mapID then return p.mapID, p.mx, p.my end
  local m = CONT_MAP[p.c]
  local b = m and Bounds(m)
  if b then
    local cx, cy = (b.left - p.y) / b.w, (b.top - p.x) / b.h
    p.mapID, p.mx, p.my = m, cx, cy
    if C_Map.GetMapInfoAtPosition then
      local ok, info = pcall(C_Map.GetMapInfoAtPosition, m, cx, cy)
      local zb = ok and info and info.mapID and info.mapID ~= m and Bounds(info.mapID)
      if zb then
        p.mapID, p.mx, p.my = info.mapID, (zb.left - p.y) / zb.w, (zb.top - p.x) / zb.h
      end
    end
    return p.mapID, p.mx, p.my
  end
  if not (m and C_Map.GetMapPosFromWorldPos) then return nil end
  local ok, _, pos = pcall(C_Map.GetMapPosFromWorldPos, p.c, CreateVector2D(p.x, p.y), m)
  if not ok or not pos then return nil end
  p.mapID, p.mx, p.my = m, pos:GetXY()
  return p.mapID, p.mx, p.my
end

local function GroundSpeed()
  local lvl = UnitLevel("player") or 1
  if lvl >= 60 then return 13 elseif lvl >= 40 then return 11.2 end
  return 7
end

------------------------------------------------------------------------
-- Netz: Flugpunkte und Anleger; Flugzeiten zwischen gelernten Punkten
------------------------------------------------------------------------
local net, netKey

-- Kennung fuer alles, was das Netz veraendert (gelernte Flugpunkte, Schalter, Fraktion)
local function NetKey()
  local sum, n = 0, 0
  for id in pairs(KnownTable() or {}) do sum, n = sum + id, n + 1 end
  return n .. ":" .. sum .. ":" .. tostring(T.UseFlights()) .. ":" .. tostring(T.UseBoats()) .. ":" .. FactionBit() .. ":" .. CharKey()
end

local function BuildNet()
  local key = NetKey()
  if net and netKey == key then return net end
  local hubs = {}                -- { c, x, y, kind = "fp"|"dock", id | name }
  local known = KnownTable() or {}
  local fpIndex = {}
  if T.UseFlights() then
    for id, n in pairs(D.nodes) do
      if known[id] and Usable(id) then
        hubs[#hubs + 1] = { c = n[2], x = n[3], y = n[4], kind = "fp", id = id }
        fpIndex[id] = #hubs
      end
    end
  end
  -- Flugzeiten: kuerzeste Wege ueber gelernte Flugpunkte (Floyd-Warshall, wenige Dutzend Knoten)
  local fly, cost = {}, {}       -- Sekunden und Kupfer zwischen zwei Flugpunkten
  for _, i in pairs(fpIndex) do fly[i], cost[i] = {}, {} end
  for _, p in ipairs(D.paths) do
    local a, b = fpIndex[p[1]], fpIndex[p[2]]
    if a and b then
      local t = p[3] / FLY_SPEED
      if not fly[a][b] or t < fly[a][b] then fly[a][b], cost[a][b] = t, p[4] or 0 end
    end
  end
  local list = {}
  for _, i in pairs(fpIndex) do list[#list + 1] = i end
  for _, k in ipairs(list) do
    local fk, ck = fly[k], cost[k]
    for _, i in ipairs(list) do
      local ik = fly[i][k]
      if ik then
        for _, j in ipairs(list) do
          local kj = fk[j]
          if kj and i ~= j and (not fly[i][j] or ik + kj < fly[i][j]) then
            fly[i][j], cost[i][j] = ik + kj, cost[i][k] + ck[j]
          end
        end
      end
    end
  end
  -- Schiffe und Zeppeline: je Richtung ein Eintrag
  local ride = {}                -- hub -> { { to, secs, kind, name } }
  if T.UseBoats() then
    local all = {}
    for _, t in ipairs(D.transports) do all[#all + 1] = t end
    all[#all + 1] = TRAM
    all[#all + 1] = { TRAM[1], TRAM[2], TRAM[6], TRAM[7], TRAM[8], TRAM[3], TRAM[4], TRAM[5] }
    for _, t in ipairs(all) do
      if TransportOK(t) and CONT_MAP[t[3]] and CONT_MAP[t[6]] then
        hubs[#hubs + 1] = { c = t[3], x = t[4], y = t[5], kind = "dock", name = t[2] }
        local a = #hubs
        hubs[#hubs + 1] = { c = t[6], x = t[7], y = t[8], kind = "dock", name = t[2] }
        local b = #hubs
        local secs
        if t[1] == "tram" then secs = 90
        elseif t[3] ~= t[6] then secs = WAIT + RIDE_SEA
        else
          local dx, dy = t[4] - t[7], t[5] - t[8]
          secs = WAIT + 40 + math.sqrt(dx * dx + dy * dy) / 15
        end
        ride[a] = { { b, secs, t[1], t[2] } }
      end
    end
  end
  net = { hubs = hubs, fly = fly, cost = cost, ride = ride }
  netKey = key
  return net
end

------------------------------------------------------------------------
-- Kuerzeste Wege: Knoten = Punkte (Spieler, Stopps) + Netz
------------------------------------------------------------------------
-- pts: Liste von { c, x, y }; liefert dist[i][j] (nur Punkte) und Vorgaenger fuer die Wege
local function Graph(pts)
  local N = BuildNet()
  local nodes = {}
  for i, p in ipairs(pts) do nodes[i] = p end
  local np = #pts
  for i, h in ipairs(N.hubs) do nodes[np + i] = h end
  local V = #nodes
  local speed = GroundSpeed()
  -- Bodenzeiten einmal ausrechnen
  local ground = {}
  for i = 1, V do
    local a, row = nodes[i], {}
    for j = 1, V do
      local b = nodes[j]
      if i ~= j and a.c == b.c then
        local dx, dy = a.x - b.x, a.y - b.y
        row[j] = math.sqrt(dx * dx + dy * dy) * DETOUR / speed
      end
    end
    ground[i] = row
  end
  return { nodes = nodes, np = np, V = V, ground = ground, N = N }
end

local function Dijkstra(G, src)
  local V, np, N, ground, nodes = G.V, G.np, G.N, G.ground, G.nodes
  local dist, prev, how, done = {}, {}, {}, {}
  for i = 1, V do dist[i] = FAR end
  dist[src] = 0
  for _ = 1, V do
    local u, du = nil, FAR
    for i = 1, V do
      if not done[i] and dist[i] < du then u, du = i, dist[i] end
    end
    if not u then break end
    done[u] = true
    local function relax(v, t, kind)
      local nd = du + t
      if nd < dist[v] then dist[v], prev[v], how[v] = nd, u, kind end
    end
    for v, t in pairs(ground[u]) do if not done[v] then relax(v, t, "walk") end end
    local h = u - np
    if h > 0 then
      local fl = N.fly[h]
      if fl then
        for j, t in pairs(fl) do relax(np + j, t + FLY_EXTRA, "fly") end
      end
      for _, r in ipairs(N.ride[h] or {}) do relax(np + r[1], r[2], r[3]) end
    end
  end
  return dist, prev, how
end

-- Weg von src nach dst als Abschnitte { kind, a, b }
local function Legs(G, prev, how, src, dst)
  local seq = {}
  local v = dst
  while v and v ~= src do
    local s = { kind = how[v], a = G.nodes[prev[v]], b = G.nodes[v] }
    if s.kind == "fly" then
      local c = G.N.cost[prev[v] - G.np]
      s.cost = c and c[v - G.np] or 0
    end
    table.insert(seq, 1, s)
    v = prev[v]
  end
  if v ~= src then return nil end
  -- aufeinanderfolgende Fussstrecken zusammenfassen
  local legs = {}
  for _, s in ipairs(seq) do
    local last = legs[#legs]
    if last and last.kind == "walk" and s.kind == "walk" then last.b = s.b
    else legs[#legs + 1] = s end
  end
  return legs
end

------------------------------------------------------------------------
-- Reihenfolge: naechster Nachbar, dann 2-opt und Verschieben (Kosten in beide Richtungen verschieden)
------------------------------------------------------------------------
local function Cost(M, order, start)
  local c, prev = 0, start
  for _, s in ipairs(order) do
    if prev then c = c + M[prev][s] end
    prev = s
  end
  return c
end

local function Improve(M, order, start)
  local best = Cost(M, order, start)
  local n = #order
  local first = start and 1 or 2
  local improved, guard = true, 0
  while improved and guard < 30 do
    improved, guard = false, guard + 1
    -- 2-opt: Abschnitt umdrehen
    for i = first, n - 1 do
      for k = i + 1, n do
        local x, y = i, k
        while x < y do order[x], order[y] = order[y], order[x]; x, y = x + 1, y - 1 end
        local c = Cost(M, order, start)
        if c + 1e-6 < best then best, improved = c, true
        else
          x, y = i, k
          while x < y do order[x], order[y] = order[y], order[x]; x, y = x + 1, y - 1 end
        end
      end
    end
    -- einen Stopp an eine andere Stelle setzen
    for i = first, n do
      for k = first, n do
        if k ~= i then
          local s = table.remove(order, i)
          table.insert(order, k, s)
          local c = Cost(M, order, start)
          if c + 1e-6 < best then best, improved = c, true
          else
            table.remove(order, k)
            table.insert(order, i, s)
          end
        end
      end
    end
  end
  return best
end

-- Name des Ortes an einem Anleger: der naechste Flugpunkt in der Naehe, sonst die Linie
local function PlaceName(p)
  local best, bd = nil, 1500 * 1500
  for id, n in pairs(D.nodes) do
    if n[2] == p.c then
      local dx, dy = n[3] - p.x, n[4] - p.y
      local d = dx * dx + dy * dy
      if d < bd then best, bd = id, d end
    end
  end
  return best and NodeName(best) or p.name or "?"
end

-- Kurzer Text: wie man hinkommt (nur wenn geflogen oder gefahren wird)
function T.Hint(legs)
  if not legs then return nil end
  local parts = {}
  for _, l in ipairs(legs) do
    if l.kind == "fly" then
      parts[#parts + 1] = "fly " .. NodeName(l.a.id) .. " > " .. NodeName(l.b.id)
    elseif l.kind ~= "walk" then
      parts[#parts + 1] = l.kind .. " " .. PlaceName(l.a) .. " > " .. PlaceName(l.b)
    end
  end
  if #parts == 0 then return nil end
  return table.concat(parts, ", ")
end

T.NodeName, T.PlaceName = NodeName, PlaceName

-- Flugkosten eines Weges in Kupfer (nil = kein Flug)
function T.LegsCost(legs)
  local c
  for _, l in ipairs(legs or {}) do
    if l.kind == "fly" then c = (c or 0) + (l.cost or 0) end
  end
  return c
end

-- Weg von a nach b (Punkte { c, x, y }): Abschnitte und Sekunden; fuer den Pfeil
function T.PathFrom(a, b)
  local G = Graph({ a, b })
  local dist, prev, how = Dijkstra(G, 1)
  if dist[2] >= FAR then return nil end
  return Legs(G, prev, how, 1, 2), dist[2]
end

------------------------------------------------------------------------
-- Symbole auf der Weltkarte: Flugmeister und Anleger, die die Route benutzt
------------------------------------------------------------------------
local ICON_TAXI = "Interface\\TaxiFrame\\UI-Taxi-Icon-Green"
local ICON_SHIP = "Interface\\Icons\\INV_Misc_Spyglass_02"
local KIND_NAME = { boat = "Boat", zeppelin = "Zeppelin", tram = "Deeprun Tram", airship = "Airship" }
local hubPins = {}

local function HubTip(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:SetText(self.title or "", 1, 0.82, 0)
  for _, line in ipairs(self.lines or {}) do GameTooltip:AddLine(line, 1, 1, 1, true) end
  GameTooltip:AddLine("WritFinder route", 0.6, 0.6, 0.6)
  GameTooltip:Show()
end

local function HubPin(i)
  local pin = hubPins[i]
  if pin then return pin end
  pin = CreateFrame("Frame", nil, UIParent)
  pin:SetSize(20, 20)
  pin:EnableMouse(true)
  pin.bg = pin:CreateTexture(nil, "BACKGROUND")
  pin.bg:SetPoint("CENTER")
  pin.bg:SetSize(22, 22)
  pin.bg:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
  pin.bg:SetVertexColor(0, 0, 0, 0.75)
  pin.icon = pin:CreateTexture(nil, "ARTWORK")
  pin.icon:SetPoint("CENTER")
  pin.icon:SetSize(16, 16)
  pin:SetScript("OnEnter", HubTip)
  pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
  hubPins[i] = pin
  return pin
end

-- hbd: HereBeDragons-Pins, owner: wem die Symbole gehoeren, stops: Route mit .legs
function T.AddHubPins(hbd, owner, stops, flag)
  local n, seen = 0, {}
  local function add(p, icon, title, line)
    local m, x, y = T.MapPos(p)
    if not m then return end
    local key = math.floor(p.x) .. ":" .. math.floor(p.y)
    local pin = seen[key]
    if pin then pin.lines[#pin.lines + 1] = line return end
    n = n + 1
    pin = HubPin(n)
    pin.icon:SetTexture(icon)
    if icon == ICON_SHIP then pin.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) else pin.icon:SetTexCoord(0, 1, 0, 1) end
    pin.title, pin.lines = title, { line }
    seen[key] = pin
    pcall(hbd.AddWorldMapIconMap, hbd, owner, pin, m, x, y, flag)
  end
  for i, st in ipairs(stops) do
    for _, l in ipairs(st.legs or {}) do
      if l.kind == "fly" then
        local from, to = NodeName(l.a.id), NodeName(l.b.id)
        add(l.a, ICON_TAXI, "Flight master " .. from, "Stop " .. i .. ": fly to " .. to)
        add(l.b, ICON_TAXI, "Flight master " .. to, "Stop " .. i .. ": land here (from " .. from .. ")")
      elseif l.kind ~= "walk" then
        local kind = KIND_NAME[l.kind] or l.kind
        local from, to = PlaceName(l.a), PlaceName(l.b)
        add(l.a, ICON_SHIP, kind .. " at " .. from, "Stop " .. i .. ": take the " .. kind:lower() .. " to " .. to)
        add(l.b, ICON_SHIP, kind .. " at " .. to, "Stop " .. i .. ": arrive here (from " .. from .. ")")
      end
    end
  end
  return n
end

function T.Clock(secs)
  if not secs or secs >= FAR then return "?" end
  local m = math.floor(secs / 60 + 0.5)
  if m < 1 then return "<1 min" end
  if m < 60 then return m .. " min" end
  return math.floor(m / 60) .. " h " .. (m % 60) .. " min"
end

-- stops: { { mapID, x, y, ... }, ... } -> gleiche Liste in Routen-Reihenfolge;
-- jeder Stopp bekommt .legs (Weg vom vorherigen Punkt), .hint und .secs. nil = nicht moeglich
local cache = {}
function T.OrderStops(stops)
  local n = #stops
  if n == 0 then return stops end
  local pts = {}
  local start = T.PlayerPoint()
  local off = start and 1 or 0
  if start then pts[1] = start end
  local keyParts = { NetKey(), GroundSpeed() }
  if start then keyParts[#keyParts + 1] = string.format("%d:%d:%d", start.c, math.floor(start.x / 100), math.floor(start.y / 100)) end
  for i, st in ipairs(stops) do
    local p = T.Point(st.mapID, st.x, st.y)
    if not p then return nil end
    pts[off + i] = p
    keyParts[#keyParts + 1] = string.format("%d:%.3f:%.3f", st.mapID, st.x, st.y)
  end
  local key = table.concat(keyParts, "|")

  local result = cache.key == key and cache.result
  if not result then
    local G = Graph(pts)
    local M, P, H = {}, {}, {}
    for i = 1, #pts do
      local dist, prev, how = Dijkstra(G, i)
      M[i], P[i], H[i] = dist, prev, how
    end
    -- naechster Nachbar
    local left, order = {}, {}
    for i = 1, n do left[i] = off + i end
    local cur = start and 1 or nil
    if not cur then cur = table.remove(left, 1); order[1] = cur end
    while #left > 0 do
      local bi, bd = 1, math.huge
      for i, s in ipairs(left) do
        if M[cur][s] < bd then bi, bd = i, M[cur][s] end
      end
      cur = table.remove(left, bi)
      order[#order + 1] = cur
    end
    local total = Improve(M, order, start and 1 or nil)
    -- Wege fuer die Anzeige
    local legs, secs = {}, {}
    local prev = start and 1 or nil
    for _, s in ipairs(order) do
      if prev then
        legs[s] = Legs(G, P[prev], H[prev], prev, s)
        secs[s] = M[prev][s]
      end
      prev = s
    end
    result = { order = order, legs = legs, secs = secs, total = total }
    cache.key, cache.result = key, result
  end

  local route = {}
  T.total, T.totalCost = result.total, nil
  for i, s in ipairs(result.order) do
    local st = stops[s - off]
    st.legs, st.secs = result.legs[s], result.secs[s]
    st.hint = T.Hint(st.legs)
    st.flyCost = T.LegsCost(st.legs)
    if st.flyCost then T.totalCost = (T.totalCost or 0) + st.flyCost end
    route[i] = st
  end
  return route
end
