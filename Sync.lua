-- WritFinder: Einkaufsliste mit der Gruppe teilen
-- Neben der eigenen Liste (WritFinderDB.shop) gibt es eine Party-Liste (WritFinderDB.party).
-- Wer sie annimmt, bekommt jede Aenderung daran mit. Die eigene Liste bleibt dabei unberuehrt.
--
-- Nachrichten (Addon-Kanal PARTY oder RAID), Felder mit "|" getrennt:
--   S|sid|ver|author|bits|pver|pauthor   Angebot: so sieht die Liste aus, bitte annehmen
--   F|sid|ver|author|bits|pver|pauthor   Stand nach einer Aenderung
--   J|sid                                hat angenommen
--   L|sid                                hat die Party-Liste verlassen
-- bits: ein Bit pro Writ (FIRST_WRIT..LAST_WRIT) als Hex-Text.
-- Jeder Stand hat (ver, author); der groessere gewinnt, so landen alle beim selben Stand.
-- (pver, pauthor) ist der neueste fremde Stand, den der Absender kannte. Kommt ein neuerer Stand,
-- der eigene Aenderungen noch nicht kannte, werden genau diese darauf neu angewendet.

local WF = _G.WritFinder
if not WF then return end
local S = {}
WF.Sync = S

local PREFIX = "WritFinder"

local function Say(msg)
  print("|cff33ff99WritFinder:|r " .. tostring(msg))
end

local function Me()
  return (UnitName and UnitName("player")) or "?"
end

local function ShortName(sender)
  if not sender then return nil end
  if Ambiguate then
    local ok, n = pcall(Ambiguate, sender, "none")
    if ok and n then return n end
  end
  return (sender:match("^[^%-]+")) or sender
end

-- Gruppe aus der echten Welt (keine Schlachtfeld-Gruppe)
local function Channel()
  local home = LE_PARTY_CATEGORY_HOME
  local function call(fn)
    if not fn then return false end
    local ok, v
    if home then ok, v = pcall(fn, home) else ok, v = pcall(fn) end
    return ok and v
  end
  if call(IsInRaid) then return "RAID" end
  if call(IsInGroup) then return "PARTY" end
  return nil
end
S.Channel = Channel

local function Send(msg)
  local ch = Channel()
  if not ch then return false end
  local api = C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage
  if not api then return false end
  local ok = pcall(api, PREFIX, msg, ch)
  return ok
end

------------------------------------------------------------------------
-- Liste <-> Hex-Text
------------------------------------------------------------------------
local function Range()
  local r = WF.WRIT_RANGE
  return r[1], r[2]
end

local function Encode(set)
  local first, last = Range()
  local out = {}
  for base = first, last, 4 do
    local v = 0
    for j = 0, 3 do
      local id = base + j
      if id <= last and set[id] then v = v + 2 ^ j end
    end
    out[#out + 1] = string.format("%x", v)
  end
  return table.concat(out)
end

local function Decode(hex)
  local first, last = Range()
  local need = math.ceil((last - first + 1) / 4)
  if type(hex) ~= "string" or #hex ~= need or not hex:match("^%x+$") then return nil end
  local set = {}
  for i = 1, need do
    local v = tonumber(hex:sub(i, i), 16)
    for j = 0, 3 do
      local id = first + (i - 1) * 4 + j
      if id <= last and math.floor(v / 2 ^ j) % 2 == 1 then set[id] = true end
    end
  end
  return set
end

local function Count(set)
  local n = 0
  for _ in pairs(set or {}) do n = n + 1 end
  return n
end

local function Copy(set)
  local c = {}
  for id, v in pairs(set or {}) do if v then c[id] = true end end
  return c
end

local function NewSid()
  local t = time and time() or 0
  return string.format("%x%04x", t % 0x1000000, math.random(0, 0xffff))
end

-- Ist (ver, author) neuer als der Stand p?
local function Newer(p, ver, author)
  if ver ~= p.ver then return ver > (p.ver or 0) end
  return author > (p.author or "")
end

-- (v1, a1) aelter als (v2, a2)?
local function Older(v1, a1, v2, a2)
  if v1 ~= v2 then return v1 < v2 end
  return a1 < a2
end

local function StateMsg(kind, p)
  return table.concat({ kind, p.sid, tostring(p.ver), p.author or Me(), Encode(p.ids),
    tostring(p.pver or 0), p.pauthor or "-" }, "|")
end

local function Party()
  return WritFinderDB and WritFinderDB.party
end

local function Redraw()
  pcall(WF.UpdatePins, WF)
  pcall(WF.Refresh, WF)
end

------------------------------------------------------------------------
-- Aendern und senden
------------------------------------------------------------------------
local function Schedule()
  if S.pending then return end
  S.pending = true
  C_Timer.After(0.5, function()
    S.pending = false
    local q = Party()
    if q then q.unsent = not Send(StateMsg("F", q)) or nil end
  end)
end

-- Eigene Aenderungen an der Party-Liste. Jede wird mit ihrer Version gemerkt (p.ops),
-- bis ein Stand von aussen kommt, der sie kennt.
local function Bump(p)
  p.ver = (p.ver or 0) + 1
  p.author = Me()
  p.ops = p.ops or {}
end

function S.Set(id, v)
  local p = Party()
  if not p then return end
  Bump(p)
  p.ids[id] = v and true or nil
  p.ops[id] = { v = v and true or false, ver = p.ver }
  Schedule()
end

function S.Clear()
  local p = Party()
  if not p then return end
  Bump(p)
  for id in pairs(p.ids) do p.ops[id] = { v = false, ver = p.ver } end
  wipe(p.ids)
  Schedule()
end

-- Neueren Stand von aussen uebernehmen. (pver, pauthor) = neuester Stand, den der Absender kannte:
-- eigene Aenderungen, die danach kamen, kannte er nicht; sie werden darauf neu angewendet.
local function Adopt(p, ver, author, ids, pver, pauthor)
  local keep, changed = {}, false
  for id, op in pairs(p.ops or {}) do
    if Older(pver, pauthor, op.ver, Me()) then
      local cur = ids[id] and true or false
      if cur ~= op.v then
        ids[id] = op.v or nil
        keep[id] = op
        changed = true
      end
    end
  end
  p.ids = ids
  p.pver, p.pauthor = ver, author
  if changed then
    p.ver, p.author = ver + 1, Me()
    for _, op in pairs(keep) do op.ver = p.ver end
    p.ops = keep
    Schedule()
  else
    p.ver, p.author = ver, author
    p.ops = nil
  end
end

-- Liste der Gruppe anbieten. Ohne Party-Liste wird sie aus der eigenen Liste erstellt.
function S.Share()
  if not Channel() then
    Say("You are not in a group.")
    return
  end
  local p = Party()
  if not p or WritFinderDB.shopMode ~= "party" then
    p = { sid = NewSid(), ver = 1, author = Me(), by = Me(), ids = Copy(WritFinderDB.shop), members = {} }
    WritFinderDB.party = p
    WritFinderDB.shopMode = "party"
  end
  if Send(StateMsg("S", p)) then p.unsent = nil end
  Say(string.format("Shared %d writs with your group. Changes to the party list are synced with everyone who accepts.", Count(p.ids)))
  Redraw()
end

function S.Leave()
  local p = Party()
  if not p then return end
  Send("L|" .. p.sid)
  WritFinderDB.party = nil
  WritFinderDB.shopMode = "mine"
  Say("You left the party list. Your own list is back.")
  Redraw()
end

-- Wie viele Writs aus "from" fehlen in "to"?
local function Missing(from, to)
  local n = 0
  for id in pairs(from or {}) do if not (to and to[id]) then n = n + 1 end end
  return n
end

-- Kopieren zwischen den Listen, nur hinzufuegen: dir = "toParty" oder "toMine"
function S.Copy(dir)
  local p = Party()
  if dir == "toParty" then
    if not p then
      p = { sid = NewSid(), ver = 1, author = Me(), by = Me(), ids = {}, members = {} }
      WritFinderDB.party = p
    end
  elseif not p then
    return
  end
  local from = dir == "toParty" and WritFinderDB.shop or p.ids
  local n = 0
  for id in pairs(from) do
    if dir == "toParty" then
      if not p.ids[id] then S.Set(id, true); n = n + 1 end
    elseif not WritFinderDB.shop[id] then
      WritFinderDB.shop[id] = true
      n = n + 1
    end
  end
  if n == 0 then
    Say("Nothing to copy: every writ is already on that list.")
  else
    Say(string.format("Copied %d writs from your %s to your %s.", n,
      dir == "toParty" and "private list" or "party list", dir == "toParty" and "party list" or "private list"))
  end
  Redraw()
end

-- Kleines Popup am Kopier-Knopf: Richtung waehlen, mit Hinweis
local copyPop
function S.ToggleCopy(anchor)
  if copyPop and copyPop:IsShown() then copyPop:Hide() return end
  if not copyPop then
    copyPop = WF.MakeCard(anchor:GetParent(), 1, "WritFinderCopyPopup")
    if UISpecialFrames then tinsert(UISpecialFrames, "WritFinderCopyPopup") end
    copyPop:SetSize(270, 134)
    copyPop:SetFrameStrata("FULLSCREEN_DIALOG")
    copyPop:EnableMouse(true)
    copyPop:SetClampedToScreen(true)
    local solid = copyPop:CreateTexture(nil, "BACKGROUND", nil, -8)
    solid:SetPoint("TOPLEFT", 3, -3)
    solid:SetPoint("BOTTOMRIGHT", -3, 3)
    solid:SetColorTexture(0.06, 0.06, 0.06, 1)
    local title = copyPop:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText("Copy list")
    local function Dir(y, dir)
      local b = CreateFrame("Button", nil, copyPop, "UIPanelButtonTemplate")
      b:SetSize(246, 20)
      b:SetPoint("TOPLEFT", 12, y)
      b:SetScript("OnClick", function()
        copyPop:Hide()
        S.Copy(dir)
      end)
      return b
    end
    copyPop.toParty = Dir(-30, "toParty")
    copyPop.toMine = Dir(-54, "toMine")
    copyPop.warn = copyPop:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    copyPop.warn:SetPoint("TOPLEFT", 12, -80)
    copyPop.warn:SetWidth(246)
    copyPop.warn:SetJustifyH("LEFT")
    copyPop.warn:SetText("|cffff9933Only adds writs, nothing is removed. Changes to the party list are sent to everyone in it.|r")
    local cancel = CreateFrame("Button", nil, copyPop, "UIPanelButtonTemplate")
    cancel:SetSize(80, 20)
    cancel:SetPoint("BOTTOMRIGHT", -12, 10)
    cancel:SetText("Cancel")
    cancel:SetScript("OnClick", function() copyPop:Hide() end)
  end
  local p = Party()
  local nParty = Missing(WritFinderDB.shop, p and p.ids)
  local nMine = p and Missing(p.ids, WritFinderDB.shop) or 0
  copyPop.toParty:SetText("My list  to  party list  (+" .. nParty .. ")")
  copyPop.toParty:SetEnabled(nParty > 0)
  copyPop.toMine:SetText("Party list  to  my list  (+" .. nMine .. ")")
  copyPop.toMine:SetEnabled(nMine > 0)
  copyPop:ClearAllPoints()
  copyPop:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4)
  copyPop:Show()
end

function S.SetMode(mode)
  if mode == "party" and not Party() then
    WritFinderDB.party = { sid = NewSid(), ver = 1, author = Me(), by = Me(), ids = {}, members = {} }
  end
  WritFinderDB.shopMode = mode
  Redraw()
end

------------------------------------------------------------------------
-- Angebot annehmen
------------------------------------------------------------------------
local dialog

local function Accept()
  local o = S.offer
  if not o then return end
  S.offer = nil
  if dialog then dialog:Hide() end
  WritFinderDB.party = { sid = o.sid, ver = o.ver, author = o.author, by = o.from, ids = o.ids, members = { [o.from] = true },
    pver = o.ver, pauthor = o.author }
  WritFinderDB.shopMode = "party"
  Send("J|" .. o.sid)
  Say(string.format("Party list from %s accepted (%d writs). Your own list stays as it is.", o.from, Count(o.ids)))
  Redraw()
end

local function Decline()
  S.offer = nil
  if dialog then dialog:Hide() end
end

local function ShowDialog()
  local o = S.offer
  if not o then return end
  if not dialog then
    dialog = WF.MakeCard(UIParent, 0.97)
    dialog:SetSize(380, 116)
    dialog:SetPoint("TOP", 0, -160)
    dialog:SetFrameStrata("DIALOG")
    dialog:EnableMouse(true)
    dialog:SetMovable(true)
    dialog:RegisterForDrag("LeftButton")
    dialog:SetScript("OnDragStart", dialog.StartMoving)
    dialog:SetScript("OnDragStop", dialog.StopMovingOrSizing)
    local icon = dialog:CreateTexture(nil, "ARTWORK")
    icon:SetSize(28, 28)
    icon:SetPoint("TOPLEFT", 14, -14)
    icon:SetTexture("Interface\\Icons\\INV_Scroll_03")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    dialog.title = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    dialog.title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 10, -1)
    dialog.title:SetPoint("RIGHT", -14, 0)
    dialog.title:SetJustifyH("LEFT")
    dialog.text = dialog:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dialog.text:SetPoint("TOPLEFT", dialog.title, "BOTTOMLEFT", 0, -6)
    dialog.text:SetPoint("RIGHT", -14, 0)
    dialog.text:SetJustifyH("LEFT")
    local yes = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
    yes:SetSize(110, 22)
    yes:SetPoint("BOTTOMRIGHT", dialog, "BOTTOM", -4, 12)
    yes:SetText("Accept")
    yes:SetScript("OnClick", Accept)
    local no = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
    no:SetSize(110, 22)
    no:SetPoint("BOTTOMLEFT", dialog, "BOTTOM", 4, 12)
    no:SetText("Decline")
    no:SetScript("OnClick", Decline)
  end
  dialog.title:SetText(o.from .. " shares a shopping list")
  local extra = Party() and " It replaces your current party list." or ""
  dialog.text:SetText(string.format("%d writs. It goes into your party list and stays synced with the group; your own list is not changed.%s", Count(o.ids), extra))
  dialog:Show()
  if PlaySound and SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPEN then pcall(PlaySound, SOUNDKIT.IG_MAINMENU_OPEN) end
end

------------------------------------------------------------------------
-- Empfangen
------------------------------------------------------------------------
local function OnMessage(msg, channel, sender)
  if channel ~= "PARTY" and channel ~= "RAID" then return end
  local from = ShortName(sender)
  if not from or from == Me() then return end
  local parts = {}
  for field in string.gmatch(msg, "[^|]+") do parts[#parts + 1] = field end
  local kind, sid = parts[1], parts[2]
  if not kind or not sid or not sid:match("^%w+$") then return end
  local p = Party()

  if kind == "S" or kind == "F" then
    local ver, author, ids = tonumber(parts[3]), parts[4], Decode(parts[5])
    local pver, pauthor = tonumber(parts[6]) or 0, parts[7] or "-"
    if not ver or ver < 1 or not author or not ids then return end
    if p and p.sid == sid then
      p.members = p.members or {}
      p.members[from] = true
      if Newer(p, ver, author) then
        Adopt(p, ver, author, ids, pver, pauthor)
        if WritFinderDB.shopMode == "party" then Redraw() end
      end
    elseif kind == "S" then
      S.offer = { from = from, sid = sid, ver = ver, author = author, ids = ids }
      Say(from .. " shares a shopping list with your group.")
      ShowDialog()
    elseif S.offer and S.offer.sid == sid then
      -- Angebot noch offen: neueren Stand merken
      local o = S.offer
      if Newer(o, ver, author) then o.ver, o.author, o.ids = ver, author, ids end
    end
  elseif kind == "J" then
    if p and p.sid == sid then
      p.members = p.members or {}
      p.members[from] = true
      Say(from .. " joined the party list.")
      -- der Neue bekommt den aktuellen Stand (vom Ersteller oder vom letzten, der etwas geaendert hat)
      if p.author == Me() or p.by == Me() then Send(StateMsg("F", p)) end
      pcall(WF.Refresh, WF)
    end
  elseif kind == "L" then
    if p and p.sid == sid and p.members then
      p.members[from] = nil
      Say(from .. " left the party list.")
      pcall(WF.Refresh, WF)
    end
  end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:RegisterEvent("GROUP_ROSTER_UPDATE")
ev:SetScript("OnEvent", function(_, event, prefix, msg, channel, sender)
  if not WritFinderDB then return end
  if event == "CHAT_MSG_ADDON" then
    if prefix ~= PREFIX or type(msg) ~= "string" then return end
    local ok, err = pcall(OnMessage, msg, channel, sender)
    if not ok and WF.Debug then WF.Debug("sync error: " .. tostring(err)) end
  elseif event == "GROUP_ROSTER_UPDATE" then
    -- ohne Gruppe geaendert: jetzt nachschicken
    local p = Party()
    if p and p.unsent and Channel() then Schedule() end
    pcall(S.UpdateUI)
  end
end)
if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
  C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
elseif RegisterAddonMessagePrefix then
  RegisterAddonMessagePrefix(PREFIX)
end

------------------------------------------------------------------------
-- Shopping-Tab: Umschalter und Knoepfe unten links
------------------------------------------------------------------------
local function Chip(parent, onClick)
  local c = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  if c.SetBackdrop then
    c:SetBackdrop({
      bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 16, edgeSize = 10,
      insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
  end
  c:SetHeight(20)
  c.text = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  c.text:SetPoint("CENTER")
  local hl = c:CreateTexture(nil, "HIGHLIGHT")
  hl:SetPoint("TOPLEFT", 2, -2)
  hl:SetPoint("BOTTOMRIGHT", -2, 2)
  hl:SetColorTexture(1, 0.82, 0, 0.1)
  c:SetScript("OnClick", onClick)
  c:SetMotionScriptsWhileDisabled(true)
  function c:Paint(on, enabled)
    if self.SetBackdropColor then
      self:SetBackdropColor(on and 0.25 or 0.08, on and 0.2 or 0.08, on and 0.05 or 0.08, 1)
      self:SetBackdropBorderColor(on and 1 or 0.45, on and 0.82 or 0.45, on and 0 or 0.45, 1)
    end
    if not enabled then self.text:SetTextColor(0.5, 0.5, 0.5)
    elseif on then self.text:SetTextColor(1, 0.82, 0)
    else self.text:SetTextColor(0.85, 0.85, 0.85) end
    self:SetWidth(self.text:GetStringWidth() + 26)
  end
  return c
end

local function Tip(w, fn)
  w:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    fn(GameTooltip)
    GameTooltip:Show()
  end)
  w:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

function S.BuildUI(sp)
  -- in der Filterleiste, erste Zeile hinter "List"
  local bar = sp.filterFrame or sp
  local mine = Chip(bar, function() S.SetMode("mine") end)
  mine:SetPoint("LEFT", bar, "TOPLEFT", 52, WF.BAR_ROW and WF.BAR_ROW[1] or -16)
  Tip(mine, function(tt)
    tt:SetText("My list", 1, 1, 1)
    tt:AddLine("Your own shopping list. Party lists never change it.", nil, nil, nil, true)
  end)
  local party = Chip(bar, function() S.SetMode("party") end)
  party:SetPoint("LEFT", mine, "RIGHT", 4, 0)
  Tip(party, function(tt)
    tt:SetText("Party list", 1, 1, 1)
    local p = Party()
    if not p then
      tt:AddLine("No party list yet. Click to start an empty one (works without a group too), use 'Share with party', or accept one from your group.", nil, nil, nil, true)
      return
    end
    tt:AddLine("Started by " .. (p.by or "?") .. ". Every change is synced with the group; changes made without a group are sent when you join one.", nil, nil, nil, true)
    local names = {}
    for n in pairs(p.members or {}) do names[#names + 1] = n end
    table.sort(names)
    tt:AddLine(#names > 0 and ("Synced with: " .. table.concat(names, ", ")) or "Nobody else has accepted it yet.", 1, 0.82, 0, true)
  end)
  local copy = CreateFrame("Button", nil, bar)
  copy:SetSize(20, 20)
  copy:SetPoint("LEFT", party, "RIGHT", 4, 0)
  copy:SetMotionScriptsWhileDisabled(true)
  copy:SetScript("OnClick", function(self) S.ToggleCopy(self) end)
  copy.lines = {}
  local function Sheet(x, y, w, h, filled)
    if filled then
      local bg = copy:CreateTexture(nil, "ARTWORK", nil, 1)
      bg:SetColorTexture(0.08, 0.08, 0.08, 1)
      bg:SetPoint("TOPLEFT", x, -y)
      bg:SetSize(w, h)
    end
    local layer = filled and 2 or 0
    for _, e in ipairs({ { x, -y, w, 1 }, { x, -(y + h - 1), w, 1 }, { x, -y, 1, h }, { x + w - 1, -y, 1, h } }) do
      local t = copy:CreateTexture(nil, "ARTWORK", nil, layer)
      t:SetPoint("TOPLEFT", e[1], e[2])
      t:SetSize(e[3], e[4])
      copy.lines[#copy.lines + 1] = t
    end
  end
  Sheet(7, 3, 9, 11, false)   -- hinten
  Sheet(4, 6, 9, 11, true)    -- vorne
  function copy:Paint(enabled, hover)
    local r, g, b = 0.85, 0.85, 0.85
    if not enabled then r, g, b = 0.4, 0.4, 0.4 elseif hover then r, g, b = 1, 0.82, 0 end
    for _, t in ipairs(self.lines) do t:SetColorTexture(r, g, b, 1) end
  end
  copy:SetScript("OnEnter", function(self)
    self:Paint(self:IsEnabled(), true)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Copy list", 1, 1, 1)
    GameTooltip:AddLine("Copy private list to the party list, or copy party list to your private list.", nil, nil, nil, true)
    GameTooltip:Show()
  end)
  copy:SetScript("OnLeave", function(self)
    self:Paint(self:IsEnabled(), false)
    GameTooltip:Hide()
  end)

  local share = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
  share:SetSize(110, 20)
  share:SetPoint("LEFT", copy, "RIGHT", 6, 0)
  share:SetText("Share with party")
  share:SetScript("OnClick", S.Share)
  share:SetMotionScriptsWhileDisabled(true)
  Tip(share, function(tt)
    tt:SetText("Share with party", 1, 1, 1)
    if not Channel() then tt:AddLine("Join a group first.", 1, 0.4, 0.4) return end
    if Party() and WritFinderDB.shopMode == "party" then
      tt:AddLine("Offers the party list again, for group members who haven't accepted it yet.", nil, nil, nil, true)
    else
      tt:AddLine("Turns a copy of your list into a party list and offers it to your group. Your own list stays as it is." .. (Party() and " This replaces your current party list; switch to it first to share that one instead." or ""), nil, nil, nil, true)
    end
  end)
  local leave = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
  leave:SetSize(54, 20)
  leave:SetPoint("LEFT", share, "RIGHT", 4, 0)
  leave:SetText("Leave")
  leave:SetScript("OnClick", S.Leave)
  Tip(leave, function(tt)
    tt:SetText("Leave party list", 1, 1, 1)
    tt:AddLine("Removes the party list here and stops syncing. The others keep theirs.", nil, nil, nil, true)
  end)
  sp.sync = { mine = mine, party = party, copy = copy, share = share, leave = leave }
end

function S.UpdateUI()
  local f = _G.WritFinderFrame
  local sp = f and f.sp
  local u = sp and sp.sync
  if not u or not WritFinderDB then return end
  local p = Party()
  local isParty = WritFinderDB.shopMode == "party" and p ~= nil
  local function open(set)
    local n = 0
    for id in pairs(set or {}) do
      if not (WF.IsDoneToday and WF.IsDoneToday(id)) then n = n + 1 end
    end
    return n
  end
  u.mine.text:SetText("My list (" .. open(WritFinderDB.shop) .. ")")
  u.mine:Paint(not isParty, true)
  u.party.text:SetText(p and ("Party list (" .. open(p.ids) .. ")") or "Party list")
  u.party:Paint(isParty, true)
  u.share:SetEnabled(Channel() ~= nil)
  u.leave:SetShown(p ~= nil)
  -- Kopieren geht, wenn eine der beiden Listen etwas hat
  local can = next(WritFinderDB.shop) ~= nil or (p ~= nil and next(p.ids) ~= nil)
  u.copy:SetEnabled(can)
  u.copy:Paint(can, false)
end
