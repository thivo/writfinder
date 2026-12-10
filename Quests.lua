-- WritFinder: die einmaligen Quests der Versorgungs-Fraktion (seit dem Hotfix vom 8. Dezember 2026)
--   Shipping Label       erste bestueckte Crate            +2000 Rep, +50 Favor
--   You're Hired!        3 weitere bestueckte Crates       +3000 Rep, +25 Favor
--   Special Deliveries   3 Craftsman's Writs               +4000 Rep, +30 Favor
-- Ihre Quest-IDs sind nicht bekannt. WritFinder erkennt die Quests am (englischen) Titel:
-- im Questlog, beim Annehmen und Abgeben und unter den abgeschlossenen Quests, und merkt sich die IDs
-- (WritFinderDB.questIDs). Erledigt ist eine Quest, wenn der Server sie als abgeschlossen fuehrt,
-- wenn sie hier abgegeben wurde oder wenn man sie von Hand abhakt (beides je Charakter in WF.MyDone()).

local WF = _G.WritFinder
if not WF then return end

local Q = {}
WF.Quests = Q

Q.LIST = {
  { key = "label",   name = "Shipping Label",     rep = 2000, favor = 50, crates = 1, find = "shipping label",
    need = "Your first filled Waylaid Crate" },
  { key = "hired",   name = "You're Hired!",      rep = 3000, favor = 25, crates = 3, find = "you.-re hired",
    need = "3 more filled crates, after Shipping Label" },
  { key = "special", name = "Special Deliveries", rep = 4000, favor = 30, writs = 3,  find = "special deliver",
    need = "3 Craftsman's Writs, after You're Hired!" },
}

local ICON_DONE = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12:12:0:0|t "
local ICON_ACTIVE = "|TInterface\\RaidFrame\\ReadyCheck-Waiting:12:12:0:0|t "
local ICON_OPEN = "|TInterface\\Buttons\\UI-CheckBox-Up:14:14:0:0|t "

local function KeyOf(title)
  if type(title) ~= "string" then return nil end
  local t = title:lower()
  for _, q in ipairs(Q.LIST) do
    if t:find(q.find) then return q.key end
  end
end

local function Title(qid)
  if C_QuestLog and C_QuestLog.GetTitleForQuestID then
    local ok, t = pcall(C_QuestLog.GetTitleForQuestID, qid)
    if ok and t and t ~= "" then return t end
  end
  if C_QuestLog and C_QuestLog.GetQuestInfo then
    local ok, t = pcall(C_QuestLog.GetQuestInfo, qid)
    if ok and type(t) == "string" and t ~= "" then return t end
  end
end

local refreshQueued = false
local function Changed()
  if refreshQueued or not C_Timer then return end
  refreshQueued = true
  C_Timer.After(0.3, function()
    refreshQueued = false
    if WF.Refresh then pcall(WF.Refresh, WF) end
  end)
end

-- Quest-ID zu einem Titel merken; true, wenn sie neu war
local function Learn(qid, title)
  local key = qid and KeyOf(title)
  if not key then return nil end
  local all = WritFinderDB.questIDs
  if not all then all = {}; WritFinderDB.questIDs = all end
  all[key] = all[key] or {}
  if all[key][qid] then return key end
  all[key][qid] = true
  Changed()
  return key
end

local function InLog(qid)
  if C_QuestLog and C_QuestLog.IsOnQuest then
    local ok, v = pcall(C_QuestLog.IsOnQuest, qid)
    if ok and v then return true end
  end
  if GetQuestLogIndexByID then
    local ok, v = pcall(GetQuestLogIndexByID, qid)
    if ok and v and v > 0 then return true end
  end
  return false
end

-- "done", "active" oder "open"; zweiter Wert: nur von Hand abgehakt
function Q.State(q)
  local ids = WritFinderDB.questIDs and WritFinderDB.questIDs[q.key]
  if ids then
    for qid in pairs(ids) do
      if WF.QuestDone(qid) then return "done", false end
    end
  end
  if WF.MyDone()["q:" .. q.key] then return "done", true end
  if ids then
    for qid in pairs(ids) do
      if InLog(qid) then return "active", false end
    end
  end
  return "open", false
end

-- Offene Quests in ihrer Reihenfolge
function Q.Open()
  local list = {}
  if not WritFinderDB then return list end
  for _, q in ipairs(Q.LIST) do
    if Q.State(q) ~= "done" then list[#list + 1] = q end
  end
  return list
end

function Q.Tooltip(owner)
  GameTooltip:SetOwner(owner, "ANCHOR_CURSOR")
  GameTooltip:SetText("One-time quests")
  GameTooltip:AddLine("Each gives a lot of rep, once per character. Get and turn them in at Dokimi (Horde) or Marcy Baker (Alliance).", 1, 1, 1, true)
  GameTooltip:AddLine(" ")
  for _, q in ipairs(Q.LIST) do
    local st, byHand = Q.State(q)
    local icon = (st == "done" and ICON_DONE) or (st == "active" and ICON_ACTIVE) or ICON_OPEN
    local right = (st == "done" and (byHand and "|cff00ff00ticked off|r" or "|cff00ff00done|r"))
      or (st == "active" and "|cffffd100in your quest log|r") or "|cff999999open|r"
    GameTooltip:AddDoubleLine(icon .. q.name .. "  |cff999999+" .. q.rep .. " rep, +" .. q.favor .. " Favor|r", right, 1, 0.82, 0, 1, 1, 1)
    GameTooltip:AddLine("      " .. q.need, 0.7, 0.7, 0.7)
  end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine("Click to tick one off by hand if WritFinder missed it.", 0.5, 0.8, 1, true)
  GameTooltip:Show()
end

function Q.MenuEntries()
  local e = { { title = true, text = "One-time quests" } }
  local mine = WF.MyDone()
  for _, q in ipairs(Q.LIST) do
    local st, byHand = Q.State(q)
    if st == "done" and not byHand then
      e[#e + 1] = { text = ICON_DONE .. q.name, right = "|cff00ff00done|r", disabled = true, func = function() end }
    else
      e[#e + 1] = { text = (byHand and ICON_DONE or ICON_OPEN) .. q.name,
        right = byHand and "|cff999999ticked off|r" or ("|cff999999+" .. q.rep .. "|r"),
        func = function() mine["q:" .. q.key] = (not byHand) or nil end }
    end
  end
  e[#e + 1] = { text = "|cff999999Close|r", func = function() end }
  return e
end

------------------------------------------------------------------------
-- IDs lernen
------------------------------------------------------------------------
local pending = {}

local function ScanLog()
  if not GetNumQuestLogEntries or not GetQuestLogTitle then return end
  local n = GetNumQuestLogEntries() or 0
  for i = 1, n do
    local title, _, _, isHeader, _, _, _, qid = GetQuestLogTitle(i)
    if not isHeader and qid then Learn(qid, title) end
  end
end

local function CompletedIDs()
  local list = {}
  if C_QuestLog and C_QuestLog.GetAllCompletedQuestIDs then
    local ok, t = pcall(C_QuestLog.GetAllCompletedQuestIDs)
    if ok and type(t) == "table" then
      for _, id in ipairs(t) do list[#list + 1] = id end
      if #list > 0 then return list end
    end
  end
  if GetQuestsCompleted then
    local ok, t = pcall(GetQuestsCompleted)
    if ok and type(t) == "table" then
      for id in pairs(t) do list[#list + 1] = id end
    end
  end
  return list
end

-- Abgeschlossene Quests ab 90000 (die neuen Forever-Quests) durchsehen, ohne die Writs selbst
local function ScanCompleted()
  local lo = WF.WRIT_RANGE[1] - WF.WRIT_QUEST
  local hi = WF.WRIT_RANGE[2] - WF.WRIT_QUEST
  for _, qid in ipairs(CompletedIDs()) do
    if type(qid) == "number" and qid >= 90000 and (qid < lo or qid > hi) then
      local t = Title(qid)
      if t then
        Learn(qid, t)
      elseif not pending[qid] and C_QuestLog and C_QuestLog.RequestLoadQuestByID then
        pending[qid] = true
        pcall(C_QuestLog.RequestLoadQuestByID, qid)
      end
    end
  end
end

-- Gerade offenes Questfenster (annehmen, Fortschritt, abgeben)
local function LearnHere()
  local qid = GetQuestID and GetQuestID()
  local title = GetTitleText and GetTitleText()
  if qid and qid > 0 then return Learn(qid, title) end
end

local lastKey
local logQueued = false
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("QUEST_DETAIL")
ev:RegisterEvent("QUEST_PROGRESS")
ev:RegisterEvent("QUEST_COMPLETE")
ev:RegisterEvent("QUEST_TURNED_IN")
ev:RegisterEvent("QUEST_LOG_UPDATE")
pcall(ev.RegisterEvent, ev, "QUEST_DATA_LOAD_RESULT")
ev:SetScript("OnEvent", function(_, event, a1)
  if not WritFinderDB then return end
  if event == "PLAYER_LOGIN" then
    C_Timer.After(4, function() pcall(ScanLog); pcall(ScanCompleted) end)
    C_Timer.After(20, function() pcall(ScanCompleted) end)
  elseif event == "QUEST_DETAIL" or event == "QUEST_PROGRESS" or event == "QUEST_COMPLETE" then
    local ok, key = pcall(LearnHere)
    if ok and key then lastKey = key end
  elseif event == "QUEST_TURNED_IN" then
    local key = a1 and Learn(a1, Title(a1))
    if not key and lastKey and GetQuestID and GetQuestID() == a1 then key = lastKey end
    if key then
      WF.MyDone()["q:" .. key] = true
      Changed()
    end
  elseif event == "QUEST_LOG_UPDATE" then
    if logQueued or not C_Timer then return end
    logQueued = true
    C_Timer.After(1, function()
      logQueued = false
      pcall(ScanLog)
    end)
  elseif event == "QUEST_DATA_LOAD_RESULT" then
    if a1 and pending[a1] then
      pending[a1] = nil
      Learn(a1, Title(a1))
    end
  end
end)
