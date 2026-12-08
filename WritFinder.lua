-- WritFinder: findet die guenstigsten Craftsman's Writs pro Reputation.
-- Scannt das Auktionshaus (Komplett-Scan, max. 1x pro 15 Minuten von Blizzard erlaubt)
-- und rechnet fuer jeden Writ: (Preis Writ + Preis verlangtes Item) / Reputation.
-- Nutzt Auctionator als Preisquelle, falls kein eigener Scan vorhanden ist.

local ADDON_NAME, NS = ...
local WF = {}
_G.WritFinder = WF

local REP = { J = 75, E = 125, A = 200 }
local TIER_NAME = { J = "Journeyman", E = "Expert", A = "Artisan" }
local TIER_COLOR = { J = "|cff1eff00", E = "|cff0070dd", A = "|cffa335ee" }
local SEALED = {
  { id = 262888, tier = "J" },
  { id = 262889, tier = "E" },
  { id = 262890, tier = "A" },
}
local FIRST_WRIT, LAST_WRIT = 264012, 264160

local function TierOf(id)
  if id >= 264012 and id <= 264055 then return "J" end
  if id >= 264056 and id <= 264115 then return "E" end
  if id >= 264116 and id <= 264160 then return "A" end
end

-- Writs, die mehr als 1 Stueck verlangen
local QTY = { [264037] = 200 }

-- Bekannte Writs: [WritID] = { verlangtes Item, Beruf + Skill, Ort (Kunde) }
-- Der Item-Name wird im Spiel aus dem Writ-Namen gelesen, diese Liste ist nur Ersatz und fuer den Ort.
local KNOWN = {
  -- Journeyman
  [264016] = { "Elixir of Lesser Agility", "Alchemy 165", "Stonetalon Mountains (Ziz Fizziks)" },
  [264025] = { "Rough Bronze Leggings", "Blacksmithing 120", "Stonetalon Mountains (Ziz Fizziks)" },
  [264034] = { "Shadow Goggles", "Engineering 145", "Stonetalon Mountains (Ziz Fizziks)" },
  [264043] = { "Heavy Quiver", "Leatherworking 145", "Stonetalon Mountains (Ziz Fizziks)" },
  [264052] = { "Red Woolen Boots", "Tailoring 80", "Stonetalon Mountains (Ziz Fizziks)" },
  [264019] = { "Draught of Water Breathing", "Alchemy 120", "Wetlands (Kixxle)" },
  [264028] = { "Green Iron Boots", "Blacksmithing 150", "Wetlands (Kixxle)" },
  [264037] = { "Crafted Solid Shot", "Engineering 125", "Wetlands (Kixxle)" },
  [264046] = { "Red Whelp Gloves", "Leatherworking 120", "Wetlands (Kixxle)" },
  [264055] = { "Spider Silk Slippers", "Tailoring 135", "Wetlands (Kixxle)" },
  [264014] = { "Shadow Protection Potion", "Alchemy 160", "Duskwood (Kzixx)" },
  [264032] = { "Minor Recombobulator", "Engineering 165", "Duskwood (Kzixx)" },
  [264041] = { "Dark Leather Tunic", "Leatherworking 100", "Duskwood (Kzixx)" },
  [264050] = { "Small Silk Pack", "Tailoring 145", "Duskwood (Kzixx)" },
  [264023] = { "Silver Skeleton Key", "Blacksmithing 75", "Duskwood (Battered Trunk)" },
  [264018] = { "Elixir of Defense", "Alchemy 215", "Thousand Needles (Rizzle Brassbolts)" },
  [264027] = { "Big Bronze Knife", "Blacksmithing 110", "Thousand Needles (\"Plucky\" Johnson)" },
  [264036] = { "Big Bronze Bomb", "Engineering 140", "Thousand Needles (Razzeric)" },
  [264045] = { "Barbaric Gloves", "Leatherworking 150", "Thousand Needles (Goblin Pit Boss)" },
  [264054] = { "Greater Adept's Robe", "Tailoring 115", "Thousand Needles (Magus Tirth)" },
  [264012] = { "Elixir of Wisdom", "Alchemy 120", "Arathi Highlands (Muggol Breezebeard)" },
  [264021] = { "Golden Rod", "Blacksmithing 130", "Arathi Highlands (Muggol Breezebeard)" },
  [264030] = { "Explosive Sheep", "Engineering 175", "Arathi Highlands (Alyce)" },
  [264039] = { "Fine Leather Pants", "Leatherworking 105", "Arathi Highlands (Alyce)" },
  [264048] = { "Blue Overalls", "Tailoring 100", "Arathi Highlands (Alyce)" },
  [264013] = { "Lesser Mana Potion", "Alchemy 145", "Ashenvale (Ash'alari)" },
  [264022] = { "Iridescent Hammer", "Blacksmithing 145", "Ashenvale (Cowardly Peon)" },
  [264049] = { "Azure Silk Hood", "Tailoring 130", "Ashenvale (Cowardly Peon)" },
  [264031] = { "Moonsight Rifle", "Engineering 170", "Ashenvale (Grembly)" },
  [264040] = { "Herbalist's Gloves", "Leatherworking 135", "Ashenvale (Murache)" },
  [264017] = { "Lesser Troll's Blood Elixir", "Alchemy 150", "Stranglethorn Vale (Short John Mithril)" },
  [264026] = { "Green Iron Gauntlets", "Blacksmithing 155", "Stranglethorn Vale (\"Sea Wolf\" MacKinley)" },
  [264035] = { "Gnomish Universal Remote", "Engineering 150", "Stranglethorn Vale (Scooty)" },
  [264044] = { "Dark Leather Shoulders", "Leatherworking 140", "Stranglethorn Vale (Narkk)" },
  [264053] = { "Colorful Kilt", "Tailoring 95", "Stranglethorn Vale (Hekshi)" },
  [264020] = { "Pearl-Handled Dagger", "Blacksmithing 115", "Alterac Mountains (Alan Sneeks)" },
  [264029] = { "Ornate Spyglass", "Engineering 160", "Alterac Mountains (Alan Sneeks)" },
  [264047] = { "Lesser Wizard's Robe", "Tailoring 130", "Alterac Mountains (Alan Sneeks)" },
  [264038] = { "Heavy Leather Ball", "Leatherworking 125", "Alterac Mountains (Sos'mol)" },
  [264051] = { "Phoenix Pants", "Tailoring 125", "Alterac Mountains (Bath'rah the Windwatcher)" },
  [264015] = { "Free Action Potion", "Alchemy 175", "Hillsbrad Foothills (Webbed Mudsnout Gnoll)" },
  [264024] = { "Heavy Bronze Mace", "Blacksmithing 135", "Hillsbrad Foothills (Gorgrash)" },
  [264033] = { "Practice Lock", "Engineering 115", "Hillsbrad Foothills (Gorgrash)" },
  [264042] = { "Pilferer's Gloves", "Leatherworking 140", "Hillsbrad Foothills (Kris Legace)" },
  -- Expert
  [264057] = { "Lesser Invisibility Potion", "Alchemy 185", "Desolace (Centaur Pariah)" },
  [264069] = { "Inlaid Mithril Cylinder", "Blacksmithing 200", "Desolace (Bibbly F'utzbuckle)" },
  [264081] = { "Advanced Target Dummy", "Engineering 185", "Desolace (Bibbly F'utzbuckle)" },
  [264093] = { "Guardian Cloak", "Leatherworking 180", "Desolace (Azore Aldamort)" },
  [264105] = { "Shadoweave Gloves", "Tailoring 205", "Desolace (Willow)" },
  [264058] = { "Lesser Stoneshield Potion", "Alchemy 230", "Dustwallow Marsh (Mudcrush Durtfeet)" },
  [264070] = { "Steel Weapon Chain", "Blacksmithing 190", "Dustwallow Marsh (Ugbert)" },
  [264082] = { "Craftsman's Monocle", "Engineering 205", "Dustwallow Marsh (The Ravenous)" },
  [264094] = { "Dusky Bracers", "Leatherworking 180", "Dustwallow Marsh (The Ravenous)" },
  [264106] = { "Crimson Silk Robe", "Tailoring 185", "Dustwallow Marsh (Tabetha)" },
  [264059] = { "Nature Protection Potion", "Alchemy 210", "Felwood (Greta Mosshoof)" },
  [264071] = { "Ornate Mithril Shoulders", "Blacksmithing 220", "Felwood (Taronn Redfeather)" },
  [264083] = { "Goblin Land Mine", "Engineering 215", "Felwood (Jessir Moonbow)" },
  [264095] = { "Wild Leather Helmet", "Leatherworking 220", "Felwood (Ivy Leafrunner)" },
  [264107] = { "Shadoweave Robe", "Tailoring 195", "Felwood (Eridan Bluewind)" },
  [264061] = { "Great Rage Potion", "Alchemy 195", "Moonglade (Dendrite Starblaze)" },
  [264073] = { "Moonsteel Broadsword", "Blacksmithing 180", "Moonglade (Meliri)" },
  [264085] = { "Unstable Trigger", "Engineering 200", "Moonglade (Narianna)" },
  [264097] = { "Quickdraw Quiver", "Leatherworking 220", "Moonglade (Narianna)" },
  [264109] = { "Star Belt", "Tailoring 185", "Moonglade (Mylentha Riverbend)" },
  [264062] = { "Mana Potion", "Alchemy 180", "Riverglades (Spek)" },
  [264074] = { "Golden Scale Coif", "Blacksmithing 190", "Riverglades (Spek)" },
  [264086] = { "Flash Bomb", "Engineering 185", "Riverglades (Spek)" },
  [264098] = { "Swift Boots", "Leatherworking 195", "Riverglades (Spek)" },
  [264110] = { "Black Mageweave Vest", "Tailoring 185", "Riverglades (Spek)" },
  [264063] = { "Fire Protection Potion", "Alchemy 210", "Searing Gorge (Durganon)" },
  [264075] = { "Solid Sharpening Stone", "Blacksmithing 175", "Searing Gorge (Master Smith Burninate)" },
  [264087] = { "Fire Goggles", "Engineering 225", "Searing Gorge (Durganon)" },
  [264099] = { "Nightscape Shoulders", "Leatherworking 205", "Searing Gorge (Evonice Sootsmoker)" },
  [264111] = { "Red Mageweave Pants", "Tailoring 195", "Searing Gorge (Lookout Captain Lolo Longstriker)" },
  [264065] = { "Goblin Rocket Fuel", "Alchemy 225", "Tanaris (Alchemist Pestlezugg)" },
  [264077] = { "Truesilver Rod", "Blacksmithing 180", "Tanaris (Spigot Operator Luglunket)" },
  [264089] = { "Gyromatic Micro-Adjuster", "Engineering 175", "Tanaris (Jhordy Lapforge)" },
  [264101] = { "Big Voodoo Robe", "Leatherworking 210", "Tanaris (Yeh'kinya)" },
  [264113] = { "White Bandit Mask", "Tailoring 185", "Tanaris (Vizzklick)" },
  [264056] = { "Frost Protection Potion", "Alchemy 205", "Badlands (Lotwil Veriatus)" },
  [264068] = { "Steel Plate Helm", "Blacksmithing 210", "Badlands (Furious Shadowforge Digger)" },
  [264092] = { "Comfortable Leather Hat", "Leatherworking 195", "Badlands (Garek)" },
  [264104] = { "Mageweave Bag", "Tailoring 205", "Badlands (Rigglefuzz)" },
  [264064] = { "Shadow Oil", "Alchemy 190", "Swamp of Sorrows (Mukomonji)" },
  [264088] = { "Mithril Frag Bomb", "Engineering 215", "Swamp of Sorrows (Bullets Bigblast)" },
  [264100] = { "Big Voodoo Mask", "Leatherworking 215", "Swamp of Sorrows (Mukomonji)" },
  [264112] = { "Orange Martial Shirt", "Tailoring 190", "Swamp of Sorrows (Bullets Bigblast)" },
  [264066] = { "Elixir of Agility", "Alchemy 205", "The Hinterlands (Juo)" },
  [264090] = { "Mechanical Repair Kit", "Engineering 200", "The Hinterlands (Rhapsody Shindigger)" },
  [264102] = { "Turtle Scale Breastplate", "Leatherworking 205", "The Hinterlands (Juo)" },
  [264114] = { "Cindercloth Robe", "Tailoring 205", "The Hinterlands (Atal'ai Exile)" },
  [264067] = { "Wildvine Potion", "Alchemy 225", "Un'Goro Crater (Spark Nilminer)" },
  [264079] = { "Heavy Mithril Axe", "Blacksmithing 210", "Un'Goro Crater (Torwa Pathfinder)" },
  [264103] = { "Thick Leather Ammo Pouch", "Leatherworking 220", "Un'Goro Crater (Nergal)" },
  [264115] = { "Earthen Silk Belt", "Tailoring 180", "Un'Goro Crater (Petra Grossen)" },
  [264060] = { "Catseye Draught", "Alchemy 220", "Feralas (Scout Raroul)" },
  [264072] = { "Blue Glittering Axe", "Blacksmithing 220", "Feralas (Scout Raroul)" },
  [264084] = { "Catseye Ultra Goggles", "Engineering 240", "Feralas (Scout Raroul)" },
  [264080] = { "Mechanical Dragonling", "Engineering", "Badlands? (unconfirmed)" },
  [264096] = { "Wild Leather Shoulders", "Leatherworking", "Feralas? (unconfirmed)" },
  [264108] = { "Enchanted Mageweave Pouch", "Tailoring", "Felwood? (unconfirmed)" },
  [264076] = { "Wicked Mithril Blade", "Blacksmithing", "?" },
  [264078] = { "Golden Scale Gauntlets", "Blacksmithing", "?" },
  [264091] = { "Dark Iron Bomb", "Engineering", "?" },
  -- Artisan
  [264117] = { "Dreamless Sleep Potion", "Alchemy 245", "Blasted Lands (Kum'isha the Collector)" },
  [264126] = { "Radiant Belt", "Blacksmithing 255", "Blasted Lands (Kum'isha the Collector)" },
  [264153] = { "Runecloth Bag", "Tailoring 230", "Blasted Lands (Kum'isha the Collector)" },
  [264119] = { "Draught of Detect Demon", "Alchemy 265", "Deadwind Pass (Hastings)" },
  [264146] = { "Runic Leather Headband", "Leatherworking 285", "Deadwind Pass (Hastings)" },
  [264155] = { "Tuxedo Jacket", "Tailoring 155", "Deadwind Pass (Hastings)" },
  [264120] = { "Gift of Arthas", "Alchemy 255", "Eastern Plaguelands (Adon)" },
  [264147] = { "Wicked Leather Bracers", "Leatherworking 260", "Eastern Plaguelands (Quartermaster Miranda Breechlock)" },
  [264140] = { "Truesilver Transformer", "Engineering 270", "Silithus (Khur Hornstriker)" },
  [264158] = { "Shadoweave Mask", "Tailoring 215", "Silithus (Hermit Ortell)" },
  [264116] = { "Potion of Demonslaying", "Alchemy 265", "Azshara (Archmage Xylem)" },
  [264154] = { "Runecloth Boots", "Tailoring 250", "Burning Steppes (Gorzeeki Wildeyes)" },
  [264150] = { "Runic Leather Bracers", "Leatherworking 270", "Western Plaguelands (Fallen Adventurer)" },
  [264128] = { "Mithril Spurs", "Blacksmithing", "Deadwind Pass? (unconfirmed)" },
  [264160] = { "Soul Pouch", "Tailoring", "Winterspring? (unconfirmed)" },
}

------------------------------------------------------------------------
-- Hilfsfunktionen
------------------------------------------------------------------------
local function Print(msg)
  print("|cff33ff99WritFinder:|r " .. tostring(msg))
end

local function GetName(id)
  if C_Item and C_Item.GetItemNameByID then
    local n = C_Item.GetItemNameByID(id)
    if n and n ~= "" then return n end
  end
  if GetItemInfo then
    local n = GetItemInfo(id)
    if n and n ~= "" then return n end
  end
end

local function RequestLoad(id)
  if C_Item and C_Item.RequestLoadItemDataByID then
    pcall(C_Item.RequestLoadItemDataByID, id)
  elseif GetItemInfo then
    GetItemInfo(id)
  end
end

local function BagCount(id)
  if C_Item and C_Item.GetItemCount then
    return C_Item.GetItemCount(id, true) or 0
  end
  if GetItemCount then return GetItemCount(id, true) or 0 end
  return 0
end

-- Im AH gekauft, liegt aber noch im Briefkasten: zaehlt schon als "hast du"
local MAIL_KEEP = 30 * 86400
local function MailCount(id)
  local m = WritFinderDB and WritFinderDB.inMail and WritFinderDB.inMail[id]
  if not m then return 0 end
  -- was seit dem Kauf in Taschen/Bank dazukam, ist aus dem Briefkasten geholt
  local left = math.min(m.n, m.n - (BagCount(id) - m.base))
  if left <= 0 or time() - m.t > MAIL_KEEP then
    WritFinderDB.inMail[id] = nil
    return 0
  end
  return left
end

local function AddToMail(id, n)
  if not (id and n and n > 0 and WritFinderDB) then return end
  WritFinderDB.inMail = WritFinderDB.inMail or {}
  WritFinderDB.inMail[id] = { n = MailCount(id) + n, base = BagCount(id), t = time() }
end

local function Count(id)
  if not id then return 0 end
  return BagCount(id) + MailCount(id)
end

local function Money(c)
  if not c then return "|cff888888-|r" end
  c = math.floor(c + 0.5)
  local g = math.floor(c / 10000)
  local s = math.floor((c % 10000) / 100)
  local cu = c % 100
  if g > 0 then return string.format("|cffffd700%dg|r %02ds", g, s) end
  if s > 0 then return string.format("|cffc7c7cf%ds|r %02dc", s, cu) end
  return string.format("|cffeda55f%dc|r", cu)
end

local function AuctionatorPrice(id)
  local api = Auctionator and Auctionator.API and Auctionator.API.v1
  if api and api.GetAuctionPriceByItemID then
    local ok, p = pcall(api.GetAuctionPriceByItemID, ADDON_NAME or "WritFinder", id)
    if ok and type(p) == "number" and p > 0 then return p end
  end
end

-- Zeitpunkt, zu dem der eigene Preis gesehen wurde (Live-Suche oder Scan)
local function PriceTime(id)
  return (WritFinderDB.priceTime and WritFinderDB.priceTime[id]) or WritFinderDB.scanTime
end

local function AuctionatorAgeDays(id)
  local api = Auctionator and Auctionator.API and Auctionator.API.v1
  if api and api.GetAuctionAgeByItemID then
    local ok, d = pcall(api.GetAuctionAgeByItemID, ADDON_NAME or "WritFinder", id)
    if ok and type(d) == "number" then return d end
  end
end

local STALE_AFTER = 30 * 60
-- Preis und Quelle: eigener Preis, solange er frisch ist; sonst Auctionator, wenn der von heute ist
local function PriceSource(id)
  if not id then return nil end
  local own = WritFinderDB.prices[id]
  local ownT = own and PriceTime(id)
  local fresh = own and ownT and (time() - ownT) < STALE_AFTER
  if fresh then return own, "own", ownT end
  -- gerade live gesehen und ausverkauft: nicht auf alte Preise zurueckfallen
  local liveT = WritFinderDB.priceTime and WritFinderDB.priceTime[id]
  if not own and liveT and (time() - liveT) < STALE_AFTER then return nil end
  local a = AuctionatorPrice(id)
  if a and (not own or AuctionatorAgeDays(id) == 0) then return a, "auctionator" end
  if own then return own, "own", ownT end
  return a, a and "auctionator" or nil
end

local function PriceByID(id)
  return (PriceSource(id))
end

local function IDByName(name)
  if not name then return nil end
  local id = WritFinderDB.names[name:lower()]
  if id then return id end
  if GetItemInfoInstant then
    local ok, iid = pcall(GetItemInfoInstant, name)
    if ok and type(iid) == "number" then return iid end
  end
end

local function TargetName(writID)
  local wname = GetName(writID)
  if wname then
    local t = wname:match(":%s*(.+)$")
    if t and t ~= "" then return t end
  else
    RequestLoad(writID)
  end
  local k = KNOWN[writID]
  return k and k[1]
end

------------------------------------------------------------------------
-- Auktionshaus-Scan (Komplett-Scan ueber ReplicateItems)
------------------------------------------------------------------------
local scan = { active = false, processing = false }

function WF:StartScan()
  if not (C_AuctionHouse and C_AuctionHouse.ReplicateItems and C_AuctionHouse.GetNumReplicateItems) then
    Print("This client has no full scan. Using Auctionator prices only (if installed).")
    WF:Refresh()
    return
  end
  if not WF.ahOpen then
    Print("Please open the auction house first, then scan again.")
    return
  end
  if scan.active then
    Print("Scan already running.")
    return
  end
  local wait = 900 - (time() - (WritFinderDB.lastScanRequest or 0))
  if wait > 0 then
    Print(string.format("Blizzard only allows a full scan every 15 minutes. Next scan in %d:%02d. Use 'Show in AH' on the Shopping tab meanwhile.", math.floor(wait / 60), wait % 60))
    return
  end
  scan.active = true
  scan.gotEvent = false
  WritFinderDB.lastScanRequest = time()
  WF:SetStatus("Scan started, please wait...")
  Print("Scan started. This can take up to a minute depending on the server. Keep the auction house open.")
  C_AuctionHouse.ReplicateItems()
  C_Timer.After(90, function()
    if scan.active and not scan.gotEvent then
      scan.active = false
      WF:SetStatus("No response from the auction house.")
      Print("No response from the auction house. Probably the 15 minute cooldown. Try again later.")
    end
  end)
end

function WF:ProcessReplicate()
  if not scan.active or scan.processing then return end
  scan.gotEvent = true
  scan.processing = true
  local n = C_AuctionHouse.GetNumReplicateItems() or 0
  local prices, missing = {}, {}
  local names = WritFinderDB.names
  local i = 0
  local function finish()
    WritFinderDB.prices = prices
    WritFinderDB.scanTime = time()
    WritFinderDB.priceTime = {}
    local resolved = 0
    for id in pairs(missing) do
      local nm = GetName(id)
      if nm then names[nm:lower()] = id; resolved = resolved + 1 else RequestLoad(id) end
    end
    scan.active = false
    scan.processing = false
    Print(string.format("Scan done: %d auctions, %d different items.", n, WF:CountKeys(prices)))
    WF:SetStatus("Scan done.")
    -- Namen, die noch nachgeladen werden, nach ein paar Sekunden zuordnen
    C_Timer.After(5, function()
      for id in pairs(missing) do
        local nm = GetName(id)
        if nm then names[nm:lower()] = id end
      end
      WF:Refresh()
    end)
    WF:Show()
  end
  local function chunk()
    local stop = math.min(i + 4000, n)
    while i < stop do
      local name, _, count, _, _, _, _, _, _, buyout, _, _, _, _, _, _, itemID = C_AuctionHouse.GetReplicateItemInfo(i)
      if itemID and buyout and buyout > 0 then
        if not count or count < 1 then count = 1 end
        local unit = buyout / count
        if not prices[itemID] or unit < prices[itemID] then prices[itemID] = unit end
        if name and name ~= "" then
          names[name:lower()] = itemID
        else
          missing[itemID] = true
        end
      end
      i = i + 1
    end
    WF:SetStatus(string.format("Processing auctions %d / %d ...", i, n))
    if i < n then C_Timer.After(0, chunk) else finish() end
  end
  chunk()
end

function WF:CountKeys(t)
  local c = 0
  for _ in pairs(t) do c = c + 1 end
  return c
end

------------------------------------------------------------------------
-- Abgabeorte: selbst gelernt > Questie > eingebaut (Locations.lua) > Startwerte > Guide
------------------------------------------------------------------------
local UNKNOWN_ZONE = "Unknown"

-- Startwerte, die wir schon wissen (werden durch Gelerntes ersetzt)
local SEED_LOC = {
  [264160] = { zone = "Winterspring", subzone = "Darkwhisper Gorge", mapID = 1452, x = 0.51, y = 0.86, approx = true },
}
local SEED_HARD = { [264160] = true }

local function GuideZone(id)
  local k = KNOWN[id]
  if not k then return nil, nil end
  local w = k[3]
  local z = w:match("^(.-)%s*%(") or w
  z = (z:gsub("%?$", ""))
  if z == "" then z = nil end
  local cust = w:match("%((.-)%)")
  return z, cust
end

local function MapName(mapID)
  if mapID and C_Map and C_Map.GetMapInfo then
    local info = C_Map.GetMapInfo(mapID)
    if info and info.name then return info.name end
  end
end

local function AreaToUiMap(areaID)
  local loader = _G.QuestieLoader
  if loader and loader.ImportModule then
    local ok, ZoneDB = pcall(loader.ImportModule, loader, "ZoneDB")
    if ok and ZoneDB and ZoneDB.GetUiMapIdByAreaId then
      local ok2, mapID = pcall(ZoneDB.GetUiMapIdByAreaId, ZoneDB, areaID)
      if ok2 and type(mapID) == "number" and mapID > 0 then return mapID end
    end
  end
end

local function AreaName(areaID)
  if C_Map and C_Map.GetAreaInfo then
    local ok, n = pcall(C_Map.GetAreaInfo, areaID)
    if ok and type(n) == "string" and n ~= "" then return n end
  end
end

local qcache = {}
local function QuestieLoc(id)
  if qcache[id] ~= nil then return qcache[id] or nil end
  local QDB, NDB = _G.QuestDB, _G.NpcDB
  if not (QDB and QDB.IdsByName and QDB.finishedBy and NDB and NDB.spawns) then return nil end
  local wname = GetName(id)
  if not wname then return nil end -- spaeter nochmal versuchen
  qcache[id] = false
  local ok, qids = pcall(QDB.IdsByName, wname)
  if not ok or type(qids) ~= "table" then return nil end
  for _, qid in ipairs(qids) do
    local okf, fin = pcall(QDB.finishedBy, qid)
    local npcs = okf and type(fin) == "table" and fin[1]
    if type(npcs) == "table" then
      for _, npcID in ipairs(npcs) do
        local oks, spawns = pcall(NDB.spawns, npcID)
        if oks and type(spawns) == "table" then
          for areaID, coords in pairs(spawns) do
            local c = type(coords) == "table" and coords[1]
            if type(c) == "table" and c[1] and c[2] then
              local mapID = AreaToUiMap(areaID)
              local okn, npcName = pcall(NDB.name, npcID)
              local res = {
                npc = okn and npcName or nil, npcID = npcID, questID = qid,
                mapID = mapID, x = c[1] / 100, y = c[2] / 100,
                zone = MapName(mapID) or AreaName(areaID),
                subzone = (AreaName(areaID) ~= MapName(mapID)) and AreaName(areaID) or nil,
                source = "questie",
              }
              if not res.mapID then res.x, res.y = nil, nil end
              qcache[id] = res
              return res
            end
          end
        end
      end
    end
  end
  return nil
end

-- Liefert { zone, subzone, npc, mapID, x, y, source, approx }
local function Loc(id)
  local learned = WritFinderDB.locations and WritFinderDB.locations[id]
  if learned then
    local l = {}
    for k, v in pairs(learned) do l[k] = v end
    l.source = "gelernt"
    return l
  end
  local q = QuestieLoc(id)
  if q then return q end
  -- Eingebaute Orte (Locations.lua, aus QuestieDB): funktionieren auch ohne Questie
  local b = NS and NS.LOCATIONS and NS.LOCATIONS[id]
  if b then
    return { zone = MapName(b.mapID) or b.zone, subzone = b.subzone, npc = b.npc,
             mapID = b.mapID, x = b.x, y = b.y, source = "builtin" }
  end
  local s = SEED_LOC[id]
  local gz, gc = GuideZone(id)
  if s then
    return { zone = s.zone, subzone = s.subzone, mapID = s.mapID, x = s.x, y = s.y,
             npc = gc, approx = s.approx, source = "ungefaehr" }
  end
  return { zone = gz or UNKNOWN_ZONE, npc = gc, source = gz and "Guide" or "unbekannt" }
end

local function IsHard(id) return WritFinderDB.hard[id] and true or false end

local function SetHard(id, on)
  WritFinderDB.hard[id] = on and true or nil
end

-- Heute schon abgegeben? (zaehlt erst nach dem taeglichen Reset wieder)
local function NextReset()
  local secs
  if C_DateAndTime and C_DateAndTime.GetSecondsUntilDailyReset then
    local ok, v = pcall(C_DateAndTime.GetSecondsUntilDailyReset)
    if ok then secs = v end
  end
  if not secs and GetQuestResetTime then
    local ok, v = pcall(GetQuestResetTime)
    if ok then secs = v end
  end
  if type(secs) == "number" and secs > 0 and secs <= 90000 then return time() + secs end
  local now = time()
  return now - (now % 86400) + 86400 -- Ersatz: naechste Mitternacht UTC
end

local function IsDoneToday(id)
  local e = WritFinderDB.done and WritFinderDB.done[id]
  if not e then return false end
  if time() < e then return true end
  WritFinderDB.done[id] = nil
  return false
end

local function SetDoneToday(id, on)
  WritFinderDB.done[id] = on and NextReset() or nil
end

------------------------------------------------------------------------
-- Use my crafting: Rezepte aus dem Berufsfenster lernen, Herstellkosten
------------------------------------------------------------------------
local PROF_ICON = {
  Blacksmithing = "Interface\\Icons\\Trade_BlackSmithing",
  Engineering = "Interface\\Icons\\Trade_Engineering",
  Leatherworking = "Interface\\Icons\\Trade_LeatherWorking",
  Tailoring = "Interface\\Icons\\Trade_Tailoring",
  Alchemy = "Interface\\Icons\\Trade_Alchemy",
  Mining = "Interface\\Icons\\Trade_Mining",
  Cooking = "Interface\\Icons\\INV_Misc_Food_15",
  ["First Aid"] = "Interface\\Icons\\Spell_Holy_SealOfSacrifice",
}
local ICON_CRAFT = PROF_ICON.Blacksmithing
local function ProfIcon(prof) return PROF_ICON[prof or ""] or ICON_CRAFT end

local function CharKey()
  local n = UnitName and UnitName("player") or "?"
  local r = GetRealmName and GetRealmName() or "?"
  return (n or "?") .. "-" .. (r or "?")
end

local function MyRecipes()
  local all = WritFinderDB.recipes
  return all and all[CharKey()]
end

-- Liste der Berufe dieses Charakters, aus den gelernten Rezepten
function WF:MyProfessions()
  local set, list = {}, {}
  local rec = MyRecipes()
  if rec then
    for _, r in pairs(rec) do
      if r.prof and not set[r.prof] then set[r.prof] = true; list[#list + 1] = r.prof end
    end
  end
  table.sort(list)
  return list
end

local function UseCrafting() return WritFinderDB.useCrafting and true or false end

local function ItemIDFromLink(link)
  return link and tonumber(link:match("item:(%d+)"))
end

local function TradeSkillName()
  if C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo then
    local ok, info = pcall(C_TradeSkillUI.GetBaseProfessionInfo)
    if ok and type(info) == "table" and info.professionName and info.professionName ~= "" then return info.professionName end
  end
  if GetTradeSkillLine then
    local n = GetTradeSkillLine()
    if n and n ~= "" and n ~= "UNKNOWN" then return n end
  end
end

-- Liest alle sichtbaren Rezepte des offenen Berufsfensters
function WF:ScanTradeSkill()
  if C_TradeSkillUI and C_TradeSkillUI.IsTradeSkillLinked then
    local ok, linked = pcall(C_TradeSkillUI.IsTradeSkillLinked)
    if ok and linked then return end -- Fenster eines anderen Spielers
  end
  local prof = TradeSkillName()
  if not prof then return end
  WritFinderDB.recipes = WritFinderDB.recipes or {}
  local key = CharKey()
  local rec = WritFinderDB.recipes[key] or {}
  WritFinderDB.recipes[key] = rec
  local n = 0

  if C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs and C_TradeSkillUI.GetRecipeSchematic then
    local ok, ids = pcall(C_TradeSkillUI.GetAllRecipeIDs)
    for _, rid in ipairs((ok and ids) or {}) do
      local info = C_TradeSkillUI.GetRecipeInfo and C_TradeSkillUI.GetRecipeInfo(rid)
      if not info or info.learned ~= false then
        local okS, s = pcall(C_TradeSkillUI.GetRecipeSchematic, rid, false)
        if okS and s and s.outputItemID then
          local rg = {}
          for _, slot in ipairs(s.reagentSlotSchematics or {}) do
            local r1 = slot.reagents and slot.reagents[1]
            if slot.required ~= false and r1 and r1.itemID and (slot.quantityRequired or 0) > 0 then
              rg[#rg + 1] = { r1.itemID, slot.quantityRequired }
            end
          end
          if #rg > 0 then
            rec[s.outputItemID] = { prof = prof, made = math.max(1, s.quantityMin or 1), reagents = rg }
            if info and info.name then WritFinderDB.names[info.name:lower()] = s.outputItemID end
            n = n + 1
          end
        end
      end
    end
  end

  if n == 0 and GetNumTradeSkills then
    for i = 1, (GetNumTradeSkills() or 0) do
      local name, kind = GetTradeSkillInfo(i)
      if kind and kind ~= "header" and kind ~= "subheader" then
        local out = ItemIDFromLink(GetTradeSkillItemLink(i))
        if out then
          local rg, ok = {}, true
          for r = 1, (GetTradeSkillNumReagents(i) or 0) do
            local rname, _, count = GetTradeSkillReagentInfo(i, r)
            local rid = ItemIDFromLink(GetTradeSkillReagentItemLink(i, r)) or IDByName(rname)
            if rid and count then rg[#rg + 1] = { rid, count } else ok = false end
          end
          if ok and #rg > 0 then
            local made = GetTradeSkillNumMade and GetTradeSkillNumMade(i) or 1
            rec[out] = { prof = prof, made = math.max(1, made or 1), reagents = rg }
            if name then WritFinderDB.names[name:lower()] = out end
            n = n + 1
          end
        end
      end
    end
  end
  WF.lastTradeScan = { prof = prof, n = n }
  return n
end

-- Haendlerpreise lernen (Kaufpreis pro Stueck, nur unbegrenzte Ware ohne Sonderwaehrung)
function WF:LearnMerchant()
  local num = GetMerchantNumItems and GetMerchantNumItems() or 0
  WritFinderDB.vendor = WritFinderDB.vendor or {}
  for i = 1, num do
    local price, qty, avail, ext
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
      local ok, info = pcall(C_MerchantFrame.GetItemInfo, i)
      if ok and type(info) == "table" then
        price, qty, avail, ext = info.price, info.stackCount, info.numAvailable, info.hasExtendedCost
      end
    end
    if not price and GetMerchantItemInfo then
      local _, _, p, q, a, _, e = GetMerchantItemInfo(i)
      price, qty, avail, ext = p, q, a, e
    end
    local id = (GetMerchantItemID and GetMerchantItemID(i)) or ItemIDFromLink(GetMerchantItemLink and GetMerchantItemLink(i))
    if id and price and price > 0 and not ext and (avail == nil or avail < 0) then
      WritFinderDB.vendor[id] = price / math.max(1, qty or 1)
    end
  end
end

local function VendorPrice(id)
  local v = WritFinderDB.vendor and WritFinderDB.vendor[id]
  if v then return v end
  local api = Auctionator and Auctionator.API and Auctionator.API.v1
  if api and api.GetVendorPriceByItemID then
    local ok, p = pcall(api.GetVendorPriceByItemID, "WritFinder", id)
    if ok and type(p) == "number" and p > 0 then return p end
  end
end

-- Kosten, um n Stueck zu bekommen: erst aus den Taschen, dann billigstes aus Haendler, AH oder selbst herstellen
local function ObtainCost(id, n, depth, visiting, noBags)
  local have = noBags and 0 or Count(id)
  local fromBags = math.min(have, n)
  local need = n - fromBags
  if need <= 0 then return 0, "bags", fromBags end
  local v, a = VendorPrice(id), PriceByID(id)
  local unit = (v and a) and math.min(v, a) or (v or a)
  local best = unit and unit * need
  local how = unit and ((v and unit == v) and "vendor" or "ah")
  local rec = MyRecipes()
  local r = rec and rec[id]
  if r and depth < 3 and not visiting[id] then
    visiting[id] = true
    local crafts = math.ceil(need / (r.made or 1))
    local total = 0
    for _, rg in ipairs(r.reagents) do
      local c = ObtainCost(rg[1], rg[2] * crafts, depth + 1, visiting, noBags)
      if not c then total = nil break end
      total = total + c
    end
    visiting[id] = nil
    if total and (not best or total < best) then best, how = total, "craft" end
  end
  return best, how, fromBags
end

-- Herstellkosten fuer qty Stueck des verlangten Items; nil wenn kein Rezept oder ein Preis fehlt
function WF:CraftFor(itemID, qty, noBags)
  if not UseCrafting() or not itemID then return nil end
  local rec = MyRecipes()
  local r = rec and rec[itemID]
  if not r then return nil end
  local crafts = math.ceil(qty / (r.made or 1))
  local res = { prof = r.prof, crafts = crafts, parts = {}, total = 0 }
  for _, rg in ipairs(r.reagents) do
    local n = rg[2] * crafts
    local c, how, fromBags = ObtainCost(rg[1], n, 1, { [itemID] = true }, noBags)
    res.parts[#res.parts + 1] = { id = rg[1], n = n, cost = c, how = how, fromBags = fromBags }
    if c and res.total then res.total = res.total + c elseif not c then res.unknown = true end
  end
  if res.unknown then res.total = nil end
  return res
end

-- Preis pro Stueck fuer das verlangte Item: AH oder selbst hergestellt, was billiger ist
local function ItemUnitPrice(itemID, qty)
  local ah = itemID and PriceByID(itemID)
  local craft = WF:CraftFor(itemID, qty)
  if craft and craft.total and (not ah or craft.total < ah * qty) then
    return craft.total / qty, craft, ah
  end
  return ah, craft, ah
end

-- Marktpreis eines Writs fuer die Preisskala: was es kosten wuerde, ohne Taschen-Inhalt
function WF:MarketTotal(id)
  local target = TargetName(id)
  if not target then return nil end
  local qty = QTY[id] or 1
  local wp = PriceByID(id)
  local itemID = IDByName(target)
  local ip = itemID and PriceByID(itemID)
  local craft = itemID and WF:CraftFor(itemID, qty, true)
  if craft and craft.total and (not ip or craft.total < ip * qty) then ip = craft.total / qty end
  if wp and ip then return wp + ip * qty end
end

local function MarketPerRep(id)
  local t = WF:MarketTotal(id)
  local tier = TierOf(id)
  if t and tier then return t / REP[tier] end
end

-- Gesamtpreis eines Writs: Writ + verlangtes Item (was du schon hast, zaehlt 0), nil wenn etwas fehlt
function WF:WritTotal(id)
  local target = TargetName(id)
  if not target then return nil end
  local qty = QTY[id] or 1
  local wp = (Count(id) > 0) and 0 or PriceByID(id)
  local itemID = IDByName(target)
  local ip, craft
  if itemID and Count(itemID) >= qty then ip = 0 else ip, craft = ItemUnitPrice(itemID, qty) end
  if wp and ip then return wp + ip * qty, (craft and craft.total and ip * qty == craft.total) and craft or nil end
end

-- Einkaufsliste
function WF:InShop(id) return WritFinderDB.shop[id] and true or false end
function WF:SetShop(id, on)
  WritFinderDB.shop[id] = on and true or nil
end
-- Gekauft = Writ und verlangtes Item (in der noetigen Menge) liegen in Taschen oder Bank
function WF:IsBought(id)
  if Count(id) < 1 then return false end
  local target = TargetName(id)
  local itemID = target and IDByName(target)
  if not itemID then return false end
  return Count(itemID) >= (QTY[id] or 1)
end

local function ResetInText(id)
  local e = WritFinderDB.done and WritFinderDB.done[id]
  if not e then return "" end
  local left = math.max(0, e - time())
  return string.format("%dh %02dm", math.floor(left / 3600), math.floor((left % 3600) / 60))
end

------------------------------------------------------------------------
-- Berechnung
------------------------------------------------------------------------
-- Items in den Taschen lernen, damit "hast du" auch ohne AH-Angebot klappt
function WF:LearnBags()
  local numSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local itemID = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
  if not numSlots or not itemID then return end
  for bag = 0, (NUM_BAG_SLOTS or 4) do
    local n = numSlots(bag) or 0
    for slot = 1, n do
      local id = itemID(bag, slot)
      if id then
        local nm = GetName(id)
        if nm then WritFinderDB.names[nm:lower()] = id end
      end
    end
  end
end

local function Filter()
  local f = WritFinderDB.filter
  if not f then
    f = { J = true, E = true, A = true, zone = nil, showMissing = false, hideHard = true }
    WritFinderDB.filter = f
  end
  if f.hideHard == nil then f.hideHard = true end
  return f
end

-- ignoreZone = true fuer die Zaehlung im Zonen-Menue
function WF:Compute(ignoreZone)
  pcall(WF.LearnBags, WF)
  local f = Filter()
  local rows, missing, hidden = {}, {}, 0
  for id = FIRST_WRIT, LAST_WRIT do
    local tier = TierOf(id)
    if tier and f[tier] then
      local target = TargetName(id)
      if target then
        local loc = Loc(id)
        if ignoreZone or not f.zone or f.zone == loc.zone then
          local qty = QTY[id] or 1
          local haveWrit = Count(id) > 0
          local writPrice
          if haveWrit then writPrice = 0 else writPrice = PriceByID(id) end
          if writPrice then
            if f.hideHard and IsHard(id) then
              hidden = hidden + 1
            else
              local itemID = IDByName(target)
              local haveItem = itemID and Count(itemID) >= qty
              local itemPrice, craft, ahPrice
              if haveItem then itemPrice = 0 else itemPrice, craft, ahPrice = ItemUnitPrice(itemID, qty) end
              local k = KNOWN[id]
              local row = {
                id = id, tier = tier, target = target, qty = qty,
                writPrice = writPrice, itemPrice = itemPrice,
                ahItemPrice = ahPrice, craft = craft,
                crafted = (craft and craft.total and itemPrice and math.abs(itemPrice * qty - craft.total) < 0.5) and true or false,
                haveWrit = haveWrit, haveItem = haveItem,
                prof = k and k[2] or "?", loc = loc, zone = loc.zone, hard = IsHard(id),
                done = IsDoneToday(id), shop = WF:InShop(id),
              }
              if itemPrice then
                row.total = writPrice + itemPrice * qty
                row.perRep = row.total / REP[tier]
                rows[#rows + 1] = row
              else
                row.writPerRep = writPrice / REP[tier]
                missing[#missing + 1] = row
              end
            end
          end
        end
      end
    end
  end
  table.sort(rows, function(a, b)
    if a.done ~= b.done then return not a.done end
    return a.perRep < b.perRep
  end)
  table.sort(missing, function(a, b)
    if a.done ~= b.done then return not a.done end
    return a.writPerRep < b.writPerRep
  end)
  return rows, missing, hidden
end

local function ZoneList()
  local seen, list = {}, {}
  for id = FIRST_WRIT, LAST_WRIT do
    if TargetName(id) then
      local z = Loc(id).zone or UNKNOWN_ZONE
      if not seen[z] and z ~= UNKNOWN_ZONE then seen[z] = true; list[#list + 1] = z end
    end
  end
  table.sort(list)
  list[#list + 1] = UNKNOWN_ZONE
  return list
end

local function LocText(loc)
  local parts = {}
  if loc.subzone and loc.subzone ~= "" and loc.subzone ~= loc.zone then
    parts[#parts + 1] = loc.subzone .. ", " .. (loc.zone or "?")
  else
    parts[#parts + 1] = loc.zone or "?"
  end
  if loc.x and loc.y then
    parts[#parts + 1] = string.format("(%.1f, %.1f)%s", loc.x * 100, loc.y * 100, loc.approx and " approx." or "")
  end
  return table.concat(parts, " ")
end

------------------------------------------------------------------------
-- Karte: Symbole ueber HereBeDragons (OpenMap zeigt sie automatisch an)
------------------------------------------------------------------------
local HBD
local worldPins, miniPins = {}, {}
local ICON_TURNIN = "Interface\\GossipFrame\\ActiveQuestIcon"
local ICON_SKULL = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull"
local ICON_CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local ICON_MAP = "Interface\\Icons\\INV_Misc_Map_01"
local ICON_SCROLL = "Interface\\Icons\\INV_Scroll_03"
local ICON_UNKNOWN = "Interface\\Icons\\INV_Misc_QuestionMark"

local function ItemIcon(id)
  if not id then return nil end
  if C_Item and C_Item.GetItemIconByID then
    local ok, t = pcall(C_Item.GetItemIconByID, id)
    if ok and t then return t end
  end
  if GetItemIcon then
    local ok, t = pcall(GetItemIcon, id)
    if ok and t then return t end
  end
end

local function GetHBD()
  if HBD then return HBD end
  if LibStub then HBD = LibStub("HereBeDragons-Pins-2.0", true) end
  return HBD
end

local ICON_VENDOR = "Interface\\GossipFrame\\VendorGossipIcon"
local ICON_READY = "Interface\\RaidFrame\\ReadyCheck-Ready"

-- Preisskala wie bei Auto-Boersen: Platz des Writs nach Gold/Rep unter allen verfuegbaren Writs
local RATING = {
  { bars = 5, text = "Great price",     short = "Great",     rgb = { 46, 184, 77 } },
  { bars = 4, text = "Good price",      short = "Good",      rgb = { 46, 184, 77 } },
  { bars = 3, text = "Fair price",      short = "Fair",      rgb = { 64, 150, 255 } },
  { bars = 2, text = "Increased price", short = "Increased", rgb = { 255, 150, 40 } },
  { bars = 1, text = "High price",      short = "High",      rgb = { 230, 60, 60 } },
}

local function PerRepList()
  local f = Filter()
  local saved = { J = f.J, E = f.E, A = f.A, zone = f.zone, hideHard = f.hideHard }
  f.J, f.E, f.A, f.zone, f.hideHard = true, true, true, nil, false
  local ok, rows = pcall(WF.Compute, WF, true)
  f.J, f.E, f.A, f.zone, f.hideHard = saved.J, saved.E, saved.A, saved.zone, saved.hideHard
  local list = {}
  if ok and rows then
    for _, r in ipairs(rows) do
      if not r.done then
        local m = MarketPerRep(r.id)
        if m then list[#list + 1] = m end
      end
    end
  end
  table.sort(list)
  return list
end

local function RatingFor(perRep, list)
  if not perRep or not list or #list < 2 then return nil end
  local below = 0
  for _, v in ipairs(list) do if v < perRep - 1e-6 then below = below + 1 else break end end
  local p = below / (#list - 1)
  if p > 1 then p = 1 end
  local idx = math.min(5, math.floor(p * 5) + 1)
  return RATING[idx]
end

local SEG = "Interface\\Buttons\\WHITE8X8"
local function RatingBar(rating)
  local parts = {}
  for i = 1, 5 do
    local c = (i <= rating.bars) and rating.rgb or { 80, 80, 80 }
    parts[#parts + 1] = string.format("|T%s:7:20:0:0:8:8:0:8:0:8:%d:%d:%d|t", SEG, c[1], c[2], c[3])
  end
  local hex = string.format("|cff%02x%02x%02x", rating.rgb[1], rating.rgb[2], rating.rgb[3])
  return table.concat(parts, " ") .. "  " .. hex .. rating.text .. "|r"
end

local function RatingShort(rating)
  if not rating then return "" end
  return string.format("|cff%02x%02x%02x%s|r", rating.rgb[1], rating.rgb[2], rating.rgb[3], rating.short)
end

-- Rechte Spalte im Kontextmenue: Preis plus kurze Einordnung, oder Status
local function WritMenuRight(w, rankList)
  if w.done then return "|cff00ff00turned in today|r" end
  local parts = {}
  if w.shop and w.bought then parts[#parts + 1] = "|cff00ff00ready|r"
  elseif w.carried then parts[#parts + 1] = "|cff00ff00carried|r"
  elseif w.total then parts[#parts + 1] = (w.crafted and ("|T" .. ICON_CRAFT .. ":12:12|t ") or "") .. Money(w.total) end
  local r = RatingFor(MarketPerRep(w.id), rankList)
  if r then parts[#parts + 1] = RatingShort(r) end
  return table.concat(parts, "  ")
end

local function PinTooltip(pin)
  local g = pin.group
  if not g then return end
  local rankList = PerRepList()
  GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
  GameTooltip:SetText((g.routeIndex and ("|cffffd100" .. g.routeIndex .. ".|r ") or "") ..
    "Writ turn-in" .. (g.npc and (": " .. g.npc) or ""), 1, 0.82, 0)
  GameTooltip:AddLine(LocText(g.loc), 1, 1, 1)
  for _, w in ipairs(g.writs) do
    local right
    if w.done then right = "|cff00ff00turned in today|r"
    elseif w.shop and w.bought then right = "|cff00ff00ready|r"
    elseif w.shop then right = "|cffffd100to buy|r"
    elseif w.carried then right = "|cff00ff00carried|r"
    elseif w.total then right = (w.crafted and ("|T" .. ICON_CRAFT .. ":12:12|t ") or "") .. Money(w.total)
    else right = "" end
    GameTooltip:AddDoubleLine((w.hard and "|cffff4040[hard]|r " or "") .. TIER_COLOR[w.tier] .. w.target .. "|r", right, 1, 1, 1, 1, 1, 1)
    if not w.done then
      local rating = RatingFor(MarketPerRep(w.id), rankList)
      if rating then GameTooltip:AddLine("   " .. RatingBar(rating), 1, 1, 1) end
    end
  end
  GameTooltip:Show()
end

local ARC_DOTS = 48
-- Darstellung (Settings > Customization)
-- Stufe 0..10, gespeichert in WritFinderDB.style; Stufe 5 = mid
local LOOK = {
  worldPin   = { lo = 0.5, mid = 1, hi = 2, def = 5 },
  miniPin    = { lo = 0.5, mid = 1, hi = 2, def = 5 },
  uiScale    = { lo = 0.7, mid = 1, hi = 1.3, def = 5 },
  routeWidth = { lo = 0.3, mid = 1, hi = 3, def = 5 },
  routeAlpha = { lo = 0.1, mid = 0.55, hi = 1, def = 9 },
}
local function LookLevel(k)
  local n = WritFinderDB and WritFinderDB.style and WritFinderDB.style[k]
  return n or LOOK[k].def
end
local function Look(k)
  local d, n = LOOK[k], LookLevel(k)
  if n <= 5 then return d.lo + (d.mid - d.lo) * n / 5 end
  return d.mid + (d.hi - d.mid) * (n - 5) / 5
end

local function MakePin(pool, index, parent)
  local p = pool[index]
  if p then return p end
  p = CreateFrame("Button", nil, parent or UIParent)
  p:SetSize(20, 20)
  -- runde Badge: Schatten, weisser Rand, farbiger Ring, rund ausgeschnittenes Symbol
  p.shadow = p:CreateTexture(nil, "BACKGROUND", nil, 0)
  p.shadow:SetTexture(ICON_CIRCLE)
  p.shadow:SetVertexColor(0, 0, 0, 0.55)
  p.border = p:CreateTexture(nil, "BACKGROUND", nil, 1)
  p.border:SetTexture(ICON_CIRCLE)
  p.border:SetVertexColor(1, 1, 1, 1)
  p.border:SetPoint("CENTER")
  p.ring = p:CreateTexture(nil, "BORDER")
  p.ring:SetTexture(ICON_CIRCLE)
  p.ring:SetPoint("CENTER")
  -- gruener Fortschritt (heute abgegeben) als Kreis-Ausschnitt ab 12 Uhr, nur auf dem Ring
  -- aus vielen kleinen runden Punkten auf dem Ring, im Uhrzeigersinn
  p.arc = {}
  for i = 1, ARC_DOTS do
    local d = p:CreateTexture(nil, "ARTWORK")
    d:SetTexture(ICON_CIRCLE)
    d:SetVertexColor(0.2, 0.9, 0.3, 1)
    d:Hide()
    p.arc[i] = d
  end
  p.arcFrac = 0
  -- Symbol und Overlays liegen ueber dem Fortschritt
  p.top = CreateFrame("Frame", nil, p)
  p.top:SetAllPoints()
  p.top:SetFrameLevel(p:GetFrameLevel() + 3)
  p.icon = p.top:CreateTexture(nil, "ARTWORK")
  p.icon:SetPoint("CENTER")
  if p.top.CreateMaskTexture and p.icon.AddMaskTexture then
    p.mask = p.top:CreateMaskTexture()
    p.mask:SetTexture(ICON_CIRCLE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    p.mask:SetAllPoints(p.icon)
    p.icon:AddMaskTexture(p.mask)
  else
    p.icon:SetTexCoord(0.1, 0.9, 0.1, 0.9)
  end
  -- Overlays: Haendler-Tasche (noch kaufen) oder gruener Haken (bereit), Routen-Nummer
  p.vendor = p.top:CreateTexture(nil, "OVERLAY", nil, 1)
  p.vendor:SetTexture(ICON_VENDOR)
  p.vendor:Hide()
  p.ready = p.top:CreateTexture(nil, "OVERLAY", nil, 2)
  p.ready:SetTexture(ICON_READY)
  p.ready:Hide()
  p.numBg = p.top:CreateTexture(nil, "OVERLAY", nil, 3)
  p.numBg:SetTexture(ICON_CIRCLE)
  p.numBg:SetVertexColor(1, 0.82, 0, 1)
  p.numBg:Hide()
  p.num = p.top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.num:SetTextColor(0, 0, 0, 1)
  p.num:Hide()
  p:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  p:SetScript("OnEnter", function(self)
    self:SetSize(self.baseSize + 4, self.baseSize + 4)
    self:Layout()
    PinTooltip(self)
  end)
  p:SetScript("OnLeave", function(self)
    self:SetSize(self.baseSize, self.baseSize)
    self:Layout()
    GameTooltip:Hide()
  end)
  p:SetScript("OnClick", function(self, button)
    local g = self.group
    if not g then return end
    if button == "RightButton" then
      GameTooltip:Hide()
      WF:ShowPinMenu(self)
      return
    else
      -- Linksklick: in die Einkaufsliste bzw. wieder raus
      local anyShop = false
      for _, w in ipairs(g.writs) do if w.shop then anyShop = true end end
      for _, w in ipairs(g.writs) do WF:SetShop(w.id, not anyShop) end
      if not anyShop then WF:OpenShopList() end
    end
    GameTooltip:Hide()
    WF:Refresh()
    WF:UpdatePins()
  end)
  function p:Layout()
    local size = self:GetWidth()
    self.shadow:ClearAllPoints()
    self.shadow:SetPoint("CENTER", 0, -1)
    self.shadow:SetSize(size + 2, size + 2)
    self.border:SetSize(size, size)
    self.ring:SetSize(size - 2, size - 2)
    -- Punkte mittig auf dem farbigen Ring (zwischen Symbol und weissem Rand)
    local r = (size - 4) / 2
    local ds = math.max(2.4, size * 0.12)
    for i, d in ipairs(self.arc) do
      local a = (i - 0.5) / ARC_DOTS * 2 * math.pi
      d:SetSize(ds, ds)
      d:ClearAllPoints()
      d:SetPoint("CENTER", self, "CENTER", r * math.sin(a), r * math.cos(a))
      d:SetShown(self.arcFrac > 0 and (i - 0.5) / ARC_DOTS < self.arcFrac)
    end
    self.icon:SetSize(size - 6, size - 6)
    local o = math.floor(size * 0.5 + 0.5)
    self.vendor:SetSize(o, o)
    self.vendor:ClearAllPoints()
    self.vendor:SetPoint("CENTER", self, "TOPRIGHT", -2, -2)
    self.ready:SetSize(o + 2, o + 2)
    self.ready:ClearAllPoints()
    self.ready:SetPoint("CENTER", self, "TOPRIGHT", -2, -2)
    self.numBg:SetSize(o + 1, o + 1)
    self.numBg:ClearAllPoints()
    self.numBg:SetPoint("CENTER", self, "BOTTOMLEFT", 2, 2)
    self.num:ClearAllPoints()
    self.num:SetPoint("CENTER", self.numBg, "CENTER", 0, 0)
  end
  pool[index] = p
  return p
end

local function StylePin(p, g, big)
  local hard = false
  for _, w in ipairs(g.writs) do if w.hard then hard = true end end
  local first = g.writs[1]
  p.icon:SetTexture((first and ItemIcon(first.id)) or ICON_SCROLL)
  p.icon:SetDesaturated(false)
  local total, doneN = #g.writs, 0
  for _, w in ipairs(g.writs) do if w.done then doneN = doneN + 1 end end
  local frac = (total > 0) and (doneN / total) or 0
  if frac >= 1 then
    p.ring:SetVertexColor(0.2, 0.85, 0.25, 1)   -- alles heute abgegeben: ganzer Ring gruen
  elseif hard then
    p.ring:SetVertexColor(0.85, 0.15, 0.15, 1)  -- schwierig: rot
  else
    p.ring:SetVertexColor(0.15, 0.5, 1, 1)      -- normal: blau
  end
  p.arcFrac = (frac > 0 and frac < 1) and frac or 0
  p.baseSize = math.floor((big and 22 or 18) * Look(big and "worldPin" or "miniPin") + 0.5)
  if g.planOnly then p.baseSize = math.max(8, p.baseSize - 4) end
  p:SetSize(p.baseSize, p.baseSize)
  p:Layout()
  p:SetAlpha(g.planOnly and 0.8 or 1)
  -- Einkaufsliste: Tasche bis alles gekauft ist, dann gruener Haken
  if g.shop and g.bought then
    p.ready:Show(); p.vendor:Hide()
  elseif g.shop then
    p.vendor:Show(); p.ready:Hide()
  else
    p.vendor:Hide(); p.ready:Hide()
  end
  if g.routeIndex then
    p.num:SetText(tostring(g.routeIndex))
    p.num:Show(); p.numBg:Show()
  else
    p.num:Hide(); p.numBg:Hide()
  end
  p.group = g
end

------------------------------------------------------------------------
-- Route: Reihenfolge der Abgabeorte (naechster Nachbar ab Spieler + 2-opt)
------------------------------------------------------------------------
local HBDCore
local function GetHBDCore()
  if HBDCore then return HBDCore end
  if LibStub then HBDCore = LibStub("HereBeDragons-2.0", true) end
  return HBDCore
end

-- Ein Punkt in einem gemeinsamen Koordinatensystem: OpenMap-Welt (u, v) oder HereBeDragons-Welt (Yards)
local function WorldPoint(mapID, x, y)
  local OM = _G.OpenMapAPI
  if OM and OM.major == 1 and OM.WorldFromMap then
    local ok, u, v = pcall(OM.WorldFromMap, mapID, x, y)
    if ok and u and v then return { a = u, b = v, inst = "om" } end
  end
  local hbd = GetHBDCore()
  if hbd and hbd.GetWorldCoordinatesFromZone then
    local ok, wx, wy, inst = pcall(hbd.GetWorldCoordinatesFromZone, hbd, x, y, mapID)
    if ok and wx and wy then return { a = wx, b = wy, inst = inst or 0 } end
  end
end

local function Dist(p, q)
  if not p or not q then return 1e12 end
  if p.inst ~= q.inst then return 1e9 end
  local dx, dy = p.a - q.a, p.b - q.b
  return math.sqrt(dx * dx + dy * dy)
end

local function PlayerPoint()
  if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return nil end
  local mapID = C_Map.GetBestMapForUnit("player")
  if not mapID then return nil end
  local pos = C_Map.GetPlayerMapPosition(mapID, "player")
  if not pos then return nil end
  local x, y = pos:GetXY()
  if not x then return nil end
  return WorldPoint(mapID, x, y)
end

-- stops: { {key=..., pt=...}, ... } -> gleiche Liste in Routen-Reihenfolge
local function OrderStops(stops)
  local n = #stops
  if n <= 1 then return stops end
  local start = PlayerPoint()
  local left, route = {}, {}
  for i = 1, n do left[i] = stops[i] end
  local cur = start
  if not cur then
    cur = left[1].pt
    route[1] = table.remove(left, 1)
  end
  while #left > 0 do
    local bi, bd = 1, math.huge
    for i, st in ipairs(left) do
      local d = Dist(cur, st.pt)
      if d < bd then bi, bd = i, d end
    end
    local st = table.remove(left, bi)
    route[#route + 1] = st
    cur = st.pt
  end
  -- 2-opt: Kreuzungen aufloesen (offener Weg, Start beim Spieler)
  local function pt(i) if i == 0 then return start or route[1].pt end return route[i].pt end
  local improved, guard = true, 0
  while improved and guard < 50 do
    improved, guard = false, guard + 1
    for i = (start and 1 or 2), n - 1 do
      for k = i + 1, n do
        local a, b = pt(i - 1), pt(i)
        local c, d = pt(k), (k < n) and pt(k + 1) or nil
        local before = Dist(a, b) + (d and Dist(c, d) or 0)
        local after = Dist(a, c) + (d and Dist(b, d) or 0)
        if after + 1e-9 < before then
          local x, y = i, k
          while x < y do route[x], route[y] = route[y], route[x]; x, y = x + 1, y - 1 end
          improved = true
        end
      end
    end
  end
  return route
end

------------------------------------------------------------------------
-- Gelbe Linie auf der Weltkarte
------------------------------------------------------------------------
local routeFrame, routeLines, routeHooked = nil, {}, false
WF.routeStops = {}

local function CanvasPos(mapID, x, y)
  if not (WorldMapFrame and WorldMapFrame.GetMapID) then return nil end
  local host = WorldMapFrame:GetMapID()
  if not host then return nil end
  local OM = _G.OpenMapAPI
  if OM and OM.major == 1 and OM.IsStitched and OM.IsStitched() and OM.WorldFromMap and OM.MapFromWorld then
    local ok, u, v = pcall(OM.WorldFromMap, mapID, x, y)
    if ok and u then
      local ok2, mx, my = pcall(OM.MapFromWorld, host, u, v)
      if ok2 and mx then return mx, my end
    end
  end
  if mapID == host then return x, y end
  local hbd = GetHBDCore()
  if hbd and hbd.TranslateZoneCoordinates then
    local ok, mx, my = pcall(hbd.TranslateZoneCoordinates, hbd, x, y, mapID, host, true)
    if ok and mx then return mx, my end
  end
end

function WF:DrawRoute()
  if not (WorldMapFrame and WorldMapFrame.GetCanvas) then return end
  local canvas = WorldMapFrame:GetCanvas()
  if not canvas then return end
  if not routeFrame then
    routeFrame = CreateFrame("Frame", nil, canvas)
    routeFrame:SetAllPoints(canvas)
  end
  local OM = _G.OpenMapAPI
  local top = (OM and OM.ArtTopLevel and OM.ArtTopLevel()) or canvas:GetFrameLevel()
  routeFrame:SetFrameLevel((top or 1) + 5)
  for _, l in ipairs(routeLines) do l:Hide() end
  if not WritFinderDB.shopRoute or not WorldMapFrame:IsShown() then return end
  local stops = WF.routeStops
  if #stops < 2 then return end
  local w, h = canvas:GetWidth(), canvas:GetHeight()
  local scale = (canvas.GetScale and canvas:GetScale()) or 1
  local thick = math.max(1, 3 * Look("routeWidth") / (scale > 0 and scale or 1))
  local alpha = Look("routeAlpha")
  local li = 0
  for i = 1, #stops - 1 do
    local s1, s2 = stops[i], stops[i + 1]
    if s1.pt and s2.pt and s1.pt.inst == s2.pt.inst then
      local x1, y1 = CanvasPos(s1.mapID, s1.x, s1.y)
      local x2, y2 = CanvasPos(s2.mapID, s2.x, s2.y)
      if x1 and x2 then
        li = li + 1
        local line = routeLines[li]
        if not line then
          line = routeFrame:CreateLine(nil, "OVERLAY")
          routeLines[li] = line
        end
        line:SetColorTexture(1, 0.82, 0, alpha)
        line:SetThickness(thick)
        line:SetStartPoint("TOPLEFT", canvas, x1 * w, -y1 * h)
        line:SetEndPoint("TOPLEFT", canvas, x2 * w, -y2 * h)
        line:Show()
      end
    end
  end
end

local function HookRoute()
  if routeHooked or not WorldMapFrame then return end
  routeHooked = true
  if WorldMapFrame.OnMapChanged then hooksecurefunc(WorldMapFrame, "OnMapChanged", function() WF:DrawRoute() end) end
  WorldMapFrame:HookScript("OnShow", function() WF:UpdatePins() end)
  WorldMapFrame:HookScript("OnHide", function() WF.HidePinMenu() end)
  local canvas = WorldMapFrame.GetCanvas and WorldMapFrame:GetCanvas()
  if canvas then canvas:HookScript("OnSizeChanged", function() WF:DrawRoute() end) end
  local OM = _G.OpenMapAPI
  if OM and OM.RegisterCallback then
    pcall(OM.RegisterCallback, WF, "OpenMap_ViewChanged", function() WF:DrawRoute() end)
    pcall(OM.RegisterCallback, WF, "OpenMap_StitchedChanged", function() WF:DrawRoute() end)
  end
end
WF.HookRoute = HookRoute

------------------------------------------------------------------------
-- Kontextmenue fuer Badges (Rechtsklick)
------------------------------------------------------------------------
local pinMenu, pinCatcher

local function HidePinMenu()
  if pinMenu then pinMenu:Hide() end
  if pinCatcher then pinCatcher:Hide() end
end
WF.HidePinMenu = HidePinMenu

local function EnsurePinMenu()
  if pinMenu then return end
  pinCatcher = CreateFrame("Button", "WritFinderPinMenuCatcher", UIParent)
  pinCatcher:SetAllPoints(UIParent)
  pinCatcher:SetFrameStrata("FULLSCREEN_DIALOG")
  pinCatcher:SetFrameLevel(1)
  pinCatcher:RegisterForClicks("AnyUp")
  pinCatcher:SetScript("OnClick", HidePinMenu)
  pinCatcher:Hide()

  pinMenu = CreateFrame("Frame", "WritFinderPinMenu", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  pinMenu:SetFrameStrata("FULLSCREEN_DIALOG")
  pinMenu:SetFrameLevel(50)
  pinMenu:SetClampedToScreen(true)
  pinMenu:EnableMouse(true)
  if pinMenu.SetBackdrop then
    pinMenu:SetBackdrop({
      bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 16, edgeSize = 14,
      insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    pinMenu:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
    pinMenu:SetBackdropBorderColor(0.8, 0.8, 0.8, 1)
  end
  pinMenu.buttons = {}
  pinMenu:Hide()
  if UISpecialFrames then table.insert(UISpecialFrames, "WritFinderPinMenu") end
  pinMenu:SetScript("OnHide", function() if pinCatcher then pinCatcher:Hide() end end)
end

-- entries: { text=, func=, title=true, disabled=true }
local function OpenPinMenu(entries, keepPos)
  EnsurePinMenu()
  local width = 120
  for i, e in ipairs(entries) do
    local b = pinMenu.buttons[i]
    if not b then
      b = CreateFrame("Button", nil, pinMenu)
      b:SetHeight(18)
      b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      b.label:SetPoint("LEFT", 8, 0)
      b.label:SetJustifyH("LEFT")
      b.right = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      b.right:SetPoint("RIGHT", -8, 0)
      b.right:SetJustifyH("RIGHT")
      b.hl = b:CreateTexture(nil, "HIGHLIGHT")
      b.hl:SetAllPoints()
      b.hl:SetColorTexture(1, 0.82, 0, 0.2)
      b:SetScript("OnClick", function(self)
        local fn = self.func
        if not fn then return end
        local keep = fn()
        if not keep then HidePinMenu() end
        WF:Refresh()
        WF:UpdatePins()
      end)
      pinMenu.buttons[i] = b
    end
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", 4, -6 - (i - 1) * 18)
    b:SetPoint("RIGHT", pinMenu, "RIGHT", -4, 0)
    b.label:SetFontObject(e.title and "GameFontNormalSmall" or "GameFontHighlightSmall")
    b.label:SetText(e.text)
    b.right:SetText(e.right or "")
    b.func = (not e.title and not e.disabled) and e.func or nil
    b:EnableMouse(b.func ~= nil)
    b.hl:SetShown(b.func ~= nil)
    b.label:SetAlpha(e.disabled and 0.4 or 1)
    b:Show()
    local tw = (b.label:GetStringWidth() or 100) + 24
    if e.right and e.right ~= "" then tw = tw + (b.right:GetStringWidth() or 60) + 16 end
    if tw > width then width = tw end
  end
  for i = #entries + 1, #pinMenu.buttons do pinMenu.buttons[i]:Hide() end
  pinMenu:SetSize(width + 8, #entries * 18 + 12)
  if not keepPos then
    local x, y = GetCursorPosition()
    local sc = UIParent:GetEffectiveScale()
    pinMenu:ClearAllPoints()
    pinMenu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / sc + 4, y / sc - 4)
  end
  pinCatcher:Show()
  pinMenu:Show()
end

local function WritMenuEntries(w, g)
  local id = w.id
  local target = w.target or TargetName(id) or "?"
  local e = {}
  e[#e + 1] = { title = true, text = TIER_COLOR[w.tier or TierOf(id)] .. target .. "|r",
    right = WritMenuRight(w, PerRepList()) }
  local loc = (g and g.loc) or Loc(id)
  e[#e + 1] = { title = true, text = "|cff999999" .. ((loc.npc and (loc.npc .. ", ")) or "") .. LocText(loc) .. "|r" }
  local inShop = WF:InShop(id)
  e[#e + 1] = { text = inShop and "Remove from shopping list" or "|TInterface\\GossipFrame\\VendorGossipIcon:12:12:0:0|t Add to shopping list",
    func = function()
      WF:SetShop(id, not inShop)
      if not inShop then WF:OpenShopList() end
    end }
  local hard = IsHard(id)
  e[#e + 1] = { text = hard and "Remove hard mark" or "|cffff6060Mark as hard turn-in|r",
    func = function() SetHard(id, not hard) end }
  local done = IsDoneToday(id)
  e[#e + 1] = { text = done and "Clear 'turned in today'" or "|TInterface\\RaidFrame\\ReadyCheck-Ready:12:12:0:0|t Mark as turned in today",
    func = function() SetDoneToday(id, not done) end }
  e[#e + 1] = { text = "Show in WritFinder", func = function()
    WF:Show()
    WF:SetTab("writs")
    WF.focusID = id
  end }
  if TomTom and TomTom.AddWaypoint and loc.mapID and loc.x then
    e[#e + 1] = { text = "Set TomTom waypoint", func = function()
      pcall(TomTom.AddWaypoint, TomTom, loc.mapID, loc.x, loc.y, { title = target .. (loc.npc and (" (" .. loc.npc .. ")") or "") })
    end }
  end
  e[#e + 1] = { text = "|cff999999Close|r", func = function() end }
  return e
end

function WF:OpenShopList()
  WF:Show()
  WF:SetTab("shop")
end

function WF:ShowPinMenu(pin)
  local g = pin.group
  if not g then return end
  if #g.writs == 1 then
    OpenPinMenu(WritMenuEntries(g.writs[1], g))
    return
  end
  local e = {}
  e[#e + 1] = { title = true, text = (g.npc or "Writ turn-in") }
  e[#e + 1] = { title = true, text = "|cff999999" .. LocText(g.loc) .. "|r" }
  local rankList = PerRepList()
  for _, w in ipairs(g.writs) do
    local mark = (w.shop and " |TInterface\\GossipFrame\\VendorGossipIcon:12:12:0:0|t" or "") .. (w.hard and " |cffff6060[hard]|r" or "")
    e[#e + 1] = { text = TIER_COLOR[w.tier] .. w.target .. "|r" .. mark,
      right = WritMenuRight(w, rankList) .. "  |cff999999>|r", func = function()
      OpenPinMenu(WritMenuEntries(w, g), true)
      return true -- Menue offen lassen
    end }
  end
  local anyShop = false
  for _, w in ipairs(g.writs) do if w.shop then anyShop = true end end
  e[#e + 1] = { text = anyShop and "Remove all from shopping list" or "Add all to shopping list", func = function()
    for _, w in ipairs(g.writs) do WF:SetShop(w.id, not anyShop) end
    if not anyShop then WF:OpenShopList() end
  end }
  e[#e + 1] = { text = "|cff999999Close|r", func = function() end }
  OpenPinMenu(e)
end

------------------------------------------------------------------------
-- Welche Badges auf die Karte kommen
------------------------------------------------------------------------
function WF:UpdatePins()
  local hbd = GetHBD()
  WF.routeStops = {}
  if hbd then
    hbd:RemoveAllWorldMapIcons(WF)
    hbd:RemoveAllMinimapIcons(WF)
  end
  if not WritFinderDB.mapPins then WF:DrawRoute() return end

  local open = WF.IsOpen and WF:IsOpen()
  local tab = WritFinderDB.tab or "writs"
  local wanted = {}

  -- 1) Plan-Modus: alle Writs der aktuellen Liste (an/aus auch ueber den Schalter an der Karte)
  if WritFinderDB.planMode then
    local rows, missing = WF:Compute(true)
    local f = Filter()
    for _, r in ipairs(rows) do wanted[r.id] = r end
    if f.showMissing then for _, r in ipairs(missing) do wanted[r.id] = r end end
  end
  -- 2) angeklickter Writ (nur bei offenem Fenster, Writs- oder Shopping-Tab)
  if open and WF.focusID and (tab == "writs" or tab == "shop") then
    local id = WF.focusID
    if not wanted[id] and TargetName(id) then
      wanted[id] = { id = id, tier = TierOf(id), target = TargetName(id), loc = Loc(id), hard = IsHard(id) }
    end
  end
  -- 3) Einkaufsliste: immer, solange die Route eingeschaltet ist
  local shopIds = {}
  if WritFinderDB.shopRoute then
    for id in pairs(WritFinderDB.shop) do
      if not IsDoneToday(id) and TargetName(id) then
        shopIds[id] = true
        if not wanted[id] then
          wanted[id] = { id = id, tier = TierOf(id), target = TargetName(id), loc = Loc(id), hard = IsHard(id) }
        end
      end
    end
  end

  -- Nach Ort gruppieren
  local groups, order = {}, {}
  for id, r in pairs(wanted) do
    local loc = r.loc or Loc(id)
    if loc.mapID and loc.x and loc.y then
      local key = string.format("%d:%.2f:%.2f", loc.mapID, loc.x, loc.y)
      local g = groups[key]
      if not g then
        g = { loc = loc, npc = loc.npc, writs = {}, carried = false, shop = false, bought = true, planOnly = true, done = true }
        groups[key] = g
        order[#order + 1] = g
      end
      local carried = Count(id) > 0
      local inShop = shopIds[id] and true or false
      local bought = inShop and WF:IsBought(id)
      if carried then g.carried = true end
      if inShop then
        g.shop = true
        if not bought then g.bought = false end
      end
      if inShop or id == WF.focusID then g.planOnly = false end
      local done = IsDoneToday(id)
      if not done then g.done = false end
      local tot, wcraft = r.total, r.crafted
      if not tot then local t2, c2 = WF:WritTotal(id); tot, wcraft = t2, c2 and true end
      local tierX = r.tier or TierOf(id)
      g.writs[#g.writs + 1] = { id = id, tier = tierX, target = r.target or TargetName(id),
                                perRep = r.perRep or (tot and tierX and tot / REP[tierX]),
                                total = tot,
                                hard = IsHard(id), carried = carried, shop = inShop, bought = bought, done = done,
                                crafted = wcraft and true or false }
    end
  end
  for _, g in ipairs(order) do if not g.shop then g.bought = false end end

  -- Route ueber die Gruppen mit Einkaufslisten-Writs
  local stops = {}
  for _, g in ipairs(order) do
    if g.shop then
      local pt = WorldPoint(g.loc.mapID, g.loc.x, g.loc.y)
      stops[#stops + 1] = { group = g, pt = pt, mapID = g.loc.mapID, x = g.loc.x, y = g.loc.y }
    end
  end
  stops = OrderStops(stops)
  for i, st in ipairs(stops) do st.group.routeIndex = i end
  WF.routeStops = stops
  WF.routeOrder = {}
  for i, st in ipairs(stops) do
    for _, w in ipairs(st.group.writs) do if w.shop then WF.routeOrder[w.id] = i end end
  end

  if hbd then
    local showFlag = HBD_PINS_WORLDMAP_SHOW_CONTINENT or 2
    local wi, mi = 0, 0
    for _, g in ipairs(order) do
      table.sort(g.writs, function(a, b) return (a.perRep or 0) < (b.perRep or 0) end)
      wi = wi + 1
      local wp = MakePin(worldPins, wi)
      StylePin(wp, g, true)
      pcall(hbd.AddWorldMapIconMap, hbd, WF, wp, g.loc.mapID, g.loc.x, g.loc.y, showFlag)
      if not g.planOnly then
        mi = mi + 1
        local mp = MakePin(miniPins, mi, Minimap)
        StylePin(mp, g, false)
        pcall(hbd.AddMinimapIconMap, hbd, WF, mp, g.loc.mapID, g.loc.x, g.loc.y, true, true)
      end
    end
  end
  HookRoute()
  WF:DrawRoute()
end

function WF:ShowOnMap(r)
  local loc = r.loc or Loc(r.id)
  WF.focusID = r.id
  WF:UpdatePins()
  if not (loc.mapID and loc.x and loc.y) then
    Print(r.target .. ": exact turn-in location still unknown (" .. (loc.zone or "?") .. "). It will be saved as soon as you turn it in there.")
    return
  end
  if WorldMapFrame and not WorldMapFrame:IsShown() then
    if ToggleWorldMap then ToggleWorldMap() else ShowUIPanel(WorldMapFrame) end
  end
  C_Timer.After(0.1, function()
    local OM = _G.OpenMapAPI
    local done = false
    if OM and OM.major == 1 and OM.IsStitched and OM.IsStitched() then
      local u, v = OM.WorldFromMap(loc.mapID, loc.x, loc.y)
      if u then done = OM.ShowWorld(u, v, 6) end
    end
    if not done and WorldMapFrame and WorldMapFrame.SetMapID then
      WorldMapFrame:SetMapID(loc.mapID)
    end
  end)
  if TomTom and TomTom.AddWaypoint then
    pcall(TomTom.AddWaypoint, TomTom, loc.mapID, loc.x, loc.y, { title = r.target .. (loc.npc and (" (" .. loc.npc .. ")") or "") })
  end
  Print(r.target .. ": " .. (loc.npc and (loc.npc .. ", ") or "") .. LocText(loc))
end

local function RegisterOpenMap()
  local OM = _G.OpenMapAPI
  if not (OM and OM.major == 1 and OM.RegisterMenuToggle) then return end
  pcall(OM.RegisterMenuToggle, "WritFinder", {
    id = "writplan",
    label = "Writs",
    get = function() return WritFinderDB.planMode and true or false end,
    set = function(on)
      WritFinderDB.planMode = on and true or false
      WF:UpdatePins()
      WF:Refresh()
    end,
    icon = ItemIcon(264126) or "Interface\\Icons\\INV_Scroll_03",
    tab = "show",
    section = "WritFinder",
    onRightClick = function() WF:Toggle() end,
    rightClickTip = "open WritFinder",
  })
end

------------------------------------------------------------------------
-- Abgabeorte selbst lernen (beim Gespraech mit dem Kunden)
------------------------------------------------------------------------
local writByName
local function WritIDByTitle(title)
  if not title or title == "" then return nil end
  local t = title:lower()
  writByName = writByName or {}
  for id = FIRST_WRIT, LAST_WRIT do
    local n = GetName(id)
    if n then writByName[n:lower()] = id end
  end
  if writByName[t] then return writByName[t] end
  -- Ersatz: Titel im Writ-Format ("...: Item") mit dem Namen des verlangten Items
  if not t:find(":", 1, true) then return nil end
  for id = FIRST_WRIT, LAST_WRIT do
    local target = TargetName(id)
    if target and t:find(target:lower(), 1, true) then return id end
  end
end

function WF:LearnHere()
  local title = GetTitleText and GetTitleText()
  local id = WritIDByTitle(title)
  if not id then return end
  WF.pendingWrit = { id = id, t = GetTime and GetTime() or 0 }
  local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  local x, y
  if mapID and C_Map.GetPlayerMapPosition then
    local pos = C_Map.GetPlayerMapPosition(mapID, "player")
    if pos then x, y = pos:GetXY() end
  end
  local npc = UnitName("npc") or UnitName("target")
  local entry = {
    zone = MapName(mapID) or (GetZoneText and GetZoneText()) or UNKNOWN_ZONE,
    subzone = GetSubZoneText and GetSubZoneText() or nil,
    npc = npc, mapID = mapID, x = x, y = y, time = time(),
  }
  if entry.subzone == "" then entry.subzone = nil end
  local old = WritFinderDB.locations[id]
  WritFinderDB.locations[id] = entry
  if not old or old.mapID ~= entry.mapID or math.abs((old.x or 0) - (x or 0)) > 0.01 then
    Print("Turn-in location saved: " .. (TargetName(id) or "?") .. " at " .. (npc or "?") .. ", " .. LocText(entry))
  end
  WF:Refresh()
  WF:UpdatePins()
end

function WF:OnQuestTurnedIn(questID)
  local id
  if questID and C_QuestLog and C_QuestLog.GetTitleForQuestID then
    local ok, title = pcall(C_QuestLog.GetTitleForQuestID, questID)
    if ok and title then id = WritIDByTitle(title) end
  end
  local p = WF.pendingWrit
  if not id and p and GetTime and (GetTime() - p.t) < 120 then id = p.id end
  WF.pendingWrit = nil
  if not id then return end
  SetDoneToday(id, true)
  if WF:InShop(id) then
    WF:SetShop(id, nil)
    Print((TargetName(id) or "Writ") .. " removed from your shopping list.")
  end
  WF:UpdatePins()
  Print((TargetName(id) or "Writ") .. " turned in. It gives rep again after the daily reset (in " .. ResetInText(id) .. ").")
  WF:Refresh()
end

------------------------------------------------------------------------
-- Fenster
------------------------------------------------------------------------
local frame, zoneMenu
local ROW_H = 18

------------------------------------------------------------------------
-- Suche im Auktionshaus (Auctionator, sonst Blizzard-Suchleiste)
------------------------------------------------------------------------
function WF:SearchAH(names, fromShop)
  if not WF.ahOpen then return false end
  local list = {}
  for _, n in ipairs(names) do if n and n ~= "" then list[#list + 1] = n end end
  if #list == 0 then return false end
  local api = Auctionator and Auctionator.API and Auctionator.API.v1
  if api and api.MultiSearchExact then
    local ok = pcall(api.MultiSearchExact, "WritFinder", list)
    if ok then
      Print("Searching the AH: " .. table.concat(list, ", "))
      WF:StartGoneCheck(list, fromShop)
      return true
    end
  end
  local ahf = _G.AuctionHouseFrame
  if ahf and ahf:IsShown() and ahf.SearchBar and ahf.SearchBar.SearchBox then
    if ahf.SetDisplayMode and _G.AuctionHouseFrameDisplayMode then
      pcall(ahf.SetDisplayMode, ahf, _G.AuctionHouseFrameDisplayMode.Buy)
    end
    ahf.SearchBar.SearchBox:SetText(list[1])
    pcall(ahf.SearchBar.StartSearch, ahf.SearchBar)
    Print("Searching the AH: " .. list[1])
    WF:StartGoneCheck({ list[1] })
    return true
  end
  if _G.BrowseName and _G.AuctionFrameBrowse_Search then
    _G.BrowseName:SetText(list[1])
    pcall(_G.AuctionFrameBrowse_Search)
    Print("Searching the AH: " .. list[1])
    WF:StartGoneCheck({ list[1] })
    return true
  end
  Print("Could not start an AH search.")
  return false
end

-- Welche Spalte liegt unter dem Mauszeiger?
local function ColumnAt(row, cols)
  if not (GetCursorPosition and row.GetLeft and row:GetLeft()) then return nil end
  local cx = GetCursorPosition()
  local x = cx / (row:GetEffectiveScale() or 1) - row:GetLeft()
  for _, c in ipairs(cols) do
    if x >= c.x and x < c.x + c.w then return c.key end
  end
end

local function WritItemName(r)
  return GetName(r.id) or ("Craftsman's Writ: " .. r.target)
end
local COLS = {
  { key = "perRep", title = "Gold/Rep", x = 22,  w = 70 },
  { key = "tier",   title = "Tier",    x = 94,  w = 70 },
  { key = "target", title = "Requested item", x = 166, w = 178 },
  { key = "writ",   title = "Writ",     x = 346, w = 74 },
  { key = "item",   title = "Item",     x = 422, w = 92 },
  { key = "total",  title = "Total",   x = 516, w = 74 },
  { key = "zone",   title = "Turn-in",   x = 592, w = 106 },
  { key = "actions", title = "List Map AH", x = 702, w = 86 },
}
local LIST_W = 812

local function NewLabel(parent, font, text)
  local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormalSmall")
  if text then fs:SetText(text) end
  return fs
end

local function SetFlatBg(f, r, g, b, a)
  local t = f:CreateTexture(nil, "BACKGROUND")
  t:SetAllPoints()
  t:SetColorTexture(r, g, b, a)
  return t
end

local function NewCheck(parent, label, checked, onClick)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetChecked(checked and true or false)
  cb:SetScript("OnClick", function(self) onClick(self:GetChecked() and true or false) end)
  local lbl = NewLabel(parent, "GameFontHighlightSmall", label)
  lbl:SetPoint("LEFT", cb, "RIGHT", 0, 1)
  cb.label = lbl
  return cb
end

-- Schieberegler 0..10, rastet auf ganze Stufen ein; onChange(n, dragging)
local function NewSlider(parent, label, value, onChange)
  local W, THUMB = 200, 32
  local s = CreateFrame("Slider", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  s:SetOrientation("HORIZONTAL")
  s:SetSize(W, 15)
  s:SetHitRectInsets(0, 0, -6, -6)
  if s.SetBackdrop then
    s:SetBackdrop({
      bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
      edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
      tile = true, tileSize = 8, edgeSize = 8,
      insets = { left = 3, right = 3, top = 6, bottom = 6 },
    })
  end
  s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
  s:GetThumbTexture():SetSize(THUMB, THUMB)
  s:SetMinMaxValues(0, 10)
  s:SetValueStep(1)
  if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
  s:SetValue(value)
  -- Markierungen fuer jede Stufe, 0 / 5 / 10 laenger und beschriftet
  for i = 0, 10 do
    local x = THUMB / 2 + i * (W - THUMB) / 10
    local major = (i % 5 == 0)
    local t = s:CreateTexture(nil, "ARTWORK")
    t:SetColorTexture(1, 1, 1, major and 0.7 or 0.4)
    t:SetSize(1, major and 6 or 4)
    t:SetPoint("TOP", s, "BOTTOMLEFT", x, -1)
    if major then
      local n = NewLabel(s, "GameFontDisableSmall", tostring(i))
      n:SetPoint("TOP", t, "BOTTOM", 0, -1)
    end
  end
  local lbl = NewLabel(parent, "GameFontHighlightSmall", label)
  lbl:SetPoint("BOTTOMLEFT", s, "TOPLEFT", 2, 3)
  local val = NewLabel(parent, "GameFontNormal")
  val:SetPoint("LEFT", s, "RIGHT", 8, 0)
  local last = math.floor(value + 0.5)
  val:SetText(last)
  s:SetScript("OnValueChanged", function(self, v)
    local n = math.floor(v + 0.5)
    if v ~= n then self:SetValue(n) return end
    val:SetText(n)
    if n ~= last then
      last = n
      onChange(n, IsMouseButtonDown("LeftButton"))
    end
  end)
  s:SetScript("OnMouseUp", function(self) onChange(math.floor(self:GetValue() + 0.5), false) end)
  s:EnableMouseWheel(true)
  s:SetScript("OnMouseWheel", function(self, d) self:SetValue(math.max(0, math.min(10, math.floor(self:GetValue() + 0.5) + d))) end)
  s.label = lbl
  return s
end

local SOURCE_TEXT = {
  gelernt = "|cff00ff00saved by you|r",
  questie = "|cff00ccfffrom Questie|r",
  builtin = "|cff00ccffbuilt in|r",
  ungefaehr = "|cffffd100approximate|r",
  Guide = "|cffaaaaaazone only (guide)|r",
  unbekannt = "|cffff6060unknown|r",
}

local function PriceAgeText(id)
  local p, src, t = PriceSource(id)
  if not p then return nil end
  if src == "auctionator" then return "|cff999999from Auctionator|r", false end
  local m = math.floor((time() - (t or 0)) / 60)
  local txt = (m < 1) and "just now" or (m < 60 and (m .. " min ago") or string.format("%dh %02dm ago", math.floor(m / 60), m % 60))
  local stale = (time() - (t or 0)) >= STALE_AFTER
  return (stale and "|cffff9933" or "|cff66ff66") .. txt .. "|r", stale
end

local function ShowRowTooltip(row)
  local r = row.data
  if not r then return end
  local loc = r.loc
  GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
  local ok = pcall(GameTooltip.SetItemByID, GameTooltip, r.id)
  if not ok then GameTooltip:SetText(GetName(r.id) or r.target) end
  GameTooltip:AddLine(" ")
  GameTooltip:AddDoubleLine("Turn-in:", LocText(loc), 1, 0.82, 0, 1, 1, 1)
  GameTooltip:AddDoubleLine("Customer:", loc.npc or "?", 1, 0.82, 0, 1, 1, 1)
  GameTooltip:AddDoubleLine("Location source:", SOURCE_TEXT[loc.source] or "?", 1, 0.82, 0, 1, 1, 1)
  GameTooltip:AddDoubleLine("Profession:", r.prof, 1, 0.82, 0, 1, 1, 1)
  GameTooltip:AddDoubleLine("Reputation:", REP[r.tier] .. " (" .. TIER_NAME[r.tier] .. ")", 1, 0.82, 0, 1, 1, 1)
  if r.qty > 1 then GameTooltip:AddDoubleLine("Quantity:", r.qty .. "x " .. r.target, 1, 0.82, 0, 1, 1, 1) end
  if WF:InShop(r.id) then GameTooltip:AddLine("On your shopping list" .. ((WF.routeOrder and WF.routeOrder[r.id]) and (" (stop " .. WF.routeOrder[r.id] .. ")") or "") .. ".", 1, 0.82, 0) end
  if r.done then GameTooltip:AddLine("Turned in today: no rep until the daily reset (in " .. ResetInText(r.id) .. ").", 0.2, 1, 0.2, true) end
  if r.hard then GameTooltip:AddLine("Marked as HARD.", 1, 0.25, 0.25) end
  if r.haveWrit then GameTooltip:AddLine("You already have the writ.", 0, 1, 0) end
  if r.haveItem then GameTooltip:AddLine("You already have the item.", 0, 1, 0) end
  local wAge = not r.haveWrit and PriceAgeText(r.id)
  local itemIDx = IDByName(r.target)
  local iAge = not r.haveItem and not r.crafted and itemIDx and PriceAgeText(itemIDx)
  if wAge or iAge then
    GameTooltip:AddLine(" ")
    if wAge then GameTooltip:AddDoubleLine("Writ price seen:", wAge, 1, 0.82, 0, 1, 1, 1) end
    if iAge then GameTooltip:AddDoubleLine("Item price seen:", iAge, 1, 0.82, 0, 1, 1, 1) end
  end
  if r.craft and not r.haveItem then
    local cr = r.craft
    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine("|T" .. ProfIcon(cr.prof) .. ":14:14|t Craft it yourself (" .. (cr.prof or "?") .. "):",
      cr.total and Money(cr.total) or "|cffff6060price unknown|r", 1, 0.82, 0, 1, 1, 1)
    for _, pt in ipairs(cr.parts) do
      local how = pt.how == "craft" and " |cff999999(crafted)|r" or (pt.how == "vendor" and " |cff999999(vendor)|r" or "")
      local bags = (pt.fromBags and pt.fromBags > 0) and (" |cff00ff00" .. pt.fromBags .. " in bags|r") or ""
      GameTooltip:AddDoubleLine("   " .. pt.n .. "x " .. (GetName(pt.id) or ("item " .. pt.id)) .. bags .. how,
        pt.cost and Money(pt.cost) or "|cffff6060no price|r", 0.9, 0.9, 0.9, 1, 1, 1)
    end
    GameTooltip:AddDoubleLine("Buy on the AH:", r.ahItemPrice and Money(r.ahItemPrice * r.qty) or "|cffff6060not on AH|r", 1, 0.82, 0, 1, 1, 1)
    if r.crafted then
      GameTooltip:AddLine("Crafting is cheaper; the list uses the crafting cost.", 0.2, 1, 0.2, true)
    elseif cr.total then
      GameTooltip:AddLine("Buying is cheaper; the list uses the AH price.", 0.8, 0.8, 0.8, true)
    else
      GameTooltip:AddLine("A material has no known price: scan the AH or visit a vendor that sells it.", 1, 0.4, 0.4, true)
    end
  elseif not r.itemPrice then GameTooltip:AddLine("Item not on the AH.", 1, 0.4, 0.4) end
  GameTooltip:Show()
end

-- Einkaufsliste per Ziehen: auf eine Tasche klicken, Taste halten und ueber die
-- Taschen der anderen Zeilen ziehen. Die erste Zeile bestimmt, ob alle
-- ueberstrichenen Writs hinzugefuegt oder entfernt werden.
local function ShowShopState(row, inShop)
  if inShop then row.shopBg:Show() else row.shopBg:Hide() end
  row.btnShop.tex:SetDesaturated(not inShop)
  row.btnShop:SetAlpha(inShop and 1 or 0.55)
end

local shopPaint = CreateFrame("Frame")
shopPaint:Hide()

-- Alle Zeilen, deren Tasche der Mauszeiger seit dem letzten Frame ueberstrichen hat
-- (auch bei schneller Bewegung wird keine Zeile uebersprungen)
function shopPaint:Sweep()
  local content = self.content
  local sf = content and content:GetParent()
  if not sf then return end
  local cx, cy = GetCursorPosition()
  local s = content:GetEffectiveScale()
  local x, y = cx / s, cy / s
  local y0 = self.lastY or y
  self.lastY = y
  local lo, hi = math.min(y0, y), math.max(y0, y)
  local sfTop, sfBottom = sf:GetTop(), sf:GetBottom()
  if not (sfTop and sfBottom) then return end
  for _, row in ipairs(self.rows) do
    local r = row.data
    if r and row.btnShop and row:IsShown() and not self.done[r.id] then
      local left, right = row.btnShop:GetLeft(), row.btnShop:GetRight()
      local top, bottom = row:GetTop(), row:GetBottom()
      if left and right and top and bottom then
        local mid = (top + bottom) / 2
        local inColumn = x >= left - 8 and x <= right + 8
        local visible = mid <= sfTop and mid >= sfBottom
        if inColumn and visible and bottom <= hi and top >= lo then
          self.done[r.id] = true
          WF:SetShop(r.id, self.target)
          ShowShopState(row, self.target)
        end
      end
    end
  end
end

shopPaint:SetScript("OnUpdate", function(self)
  self:Sweep()
  if not IsMouseButtonDown("LeftButton") then
    self:Hide()
    self.content, self.rows, self.done = nil, nil, nil
    WF:Refresh()
    WF:UpdatePins()
  end
end)

local function StartShopPaint(btn)
  local row = btn:GetParent()
  local r = row and row.data
  if not r then return end
  local content = row:GetParent()
  shopPaint.target = not WF:InShop(r.id)
  shopPaint.content = content
  shopPaint.rows = { content:GetChildren() }
  shopPaint.done = { [r.id] = true }
  shopPaint.lastY = nil
  WF:SetShop(r.id, shopPaint.target)
  ShowShopState(row, shopPaint.target)
  GameTooltip:Hide()
  shopPaint:Show()
end

local function CreateRow(parent, index)
  local row = CreateFrame("Button", nil, parent)
  row:SetSize(LIST_W, ROW_H)
  row:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_H)
  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  row.bg = SetFlatBg(row, 1, 1, 1, (index % 2 == 0) and 0.05 or 0)
  row.sel = row:CreateTexture(nil, "ARTWORK")
  row.sel:SetAllPoints()
  row.sel:SetColorTexture(0.15, 0.55, 1, 0.3)
  row.sel:Hide()
  local hl = row:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.12)
  row.icon = row:CreateTexture(nil, "OVERLAY")
  row.icon:SetSize(14, 14)
  row.icon:SetPoint("LEFT", 4, 0)
  row.check = row:CreateTexture(nil, "OVERLAY")
  row.check:SetSize(16, 16)
  row.check:SetPoint("RIGHT", -4, 0)
  row.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
  row.check:Hide()

  -- drei kleine Aktions-Icons: Karte, Writ im AH, Item im AH
  local function ActionButton(xOff, tip, onClick)
    local b = CreateFrame("Button", nil, row)
    b:SetSize(16, 16)
    b:SetPoint("LEFT", xOff, 0)
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints()
    b.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.3)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(tip(self:GetParent().data), 1, 1, 1)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self)
      local r = self:GetParent().data
      if r then onClick(r) end
    end)
    return b
  end
  row.shopBg = row:CreateTexture(nil, "BACKGROUND", nil, 1)
  row.shopBg:SetAllPoints()
  row.shopBg:SetColorTexture(1, 0.82, 0, 0.10)
  row.shopBg:Hide()
  row.btnShop = ActionButton(702, function(r)
    return (r and WF:InShop(r.id)) and "Remove from shopping list" or "Add to shopping list"
  end, function() end)
  -- Umschalten schon beim Druecken; mit gehaltener Taste ueber weitere Taschen ziehen
  row.btnShop:SetScript("OnClick", nil)
  row.btnShop:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" then StartShopPaint(self) end
  end)
  row.btnMap = ActionButton(724, function(r)
    return (r and WF.focusID == r.id) and "Hide on map" or "Show on map"
  end, function(r)
    if WF.focusID == r.id then
      WF.focusID = nil
      WF:UpdatePins()
    else
      WF:ShowOnMap(r)
    end
    WF:Refresh()
  end)
  row.btnWrit = ActionButton(746, function() return "Search writ on AH" end, function(r)
    if not WF.ahOpen then Print("Open the auction house first.") return end
    WF:SearchAH({ WritItemName(r) })
  end)
  row.btnItem = ActionButton(768, function() return "Search item on AH" end, function(r)
    if not WF.ahOpen then Print("Open the auction house first.") return end
    WF:SearchAH({ r.target })
  end)
  row.cols = {}
  for _, c in ipairs(COLS) do
    local fs = NewLabel(row, "GameFontHighlightSmall")
    fs:SetPoint("LEFT", c.x, 0)
    fs:SetWidth(c.w)
    fs:SetJustifyH("LEFT")
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    row.cols[c.key] = fs
  end
  row:SetScript("OnEnter", ShowRowTooltip)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row:SetScript("OnClick", function(self, button)
    local r = self.data
    if not r then return end
    if IsControlKeyDown and IsControlKeyDown() then
      SetDoneToday(r.id, not IsDoneToday(r.id))
      Print(r.target .. (IsDoneToday(r.id) and " marked as turned in today." or " is no longer marked as turned in today."))
      GameTooltip:Hide()
      WF:Refresh()
      return
    end
    if button == "RightButton" then
      SetHard(r.id, not IsHard(r.id))
      Print(r.target .. (IsHard(r.id) and " is now marked as hard." or " is no longer marked as hard."))
      GameTooltip:Hide()
      WF:Refresh()
      WF:UpdatePins()
    end
  end)
  return row
end

local function FillRow(row, r)
  row.data = r
  if WF.focusID == r.id then row.sel:Show() else row.sel:Hide() end
  if r.done then row.check:Show() else row.check:Hide() end
  row.btnShop.tex:SetTexture(ICON_VENDOR)
  row.btnShop.tex:SetTexCoord(0, 1, 0, 1)
  ShowShopState(row, WF:InShop(r.id))
  local hasLoc = r.loc and r.loc.mapID and r.loc.x
  row.btnMap.tex:SetTexture(ICON_MAP)
  row.btnMap.tex:SetDesaturated(not hasLoc)
  row.btnMap:SetAlpha(hasLoc and 1 or 0.5)
  row.btnWrit.tex:SetTexture(ItemIcon(r.id) or ICON_SCROLL)
  row.btnWrit.tex:SetDesaturated(not WF.ahOpen)
  row.btnWrit:SetAlpha(WF.ahOpen and 1 or 0.5)
  local itemID = IDByName(r.target)
  row.btnItem.tex:SetTexture(ItemIcon(itemID) or ICON_UNKNOWN)
  row.btnItem.tex:SetDesaturated(not WF.ahOpen)
  row.btnItem:SetAlpha(WF.ahOpen and 1 or 0.5)
  local dim = r.done and 0.45 or 1
  for _, fs in pairs(row.cols) do fs:SetAlpha(dim) end
  row.icon:SetAlpha(dim)
  local c = row.cols
  local grey = not r.total
  if r.hard then
    row.icon:SetTexture(ICON_SKULL)
    row.icon:Show()
  elseif r.loc.mapID and r.loc.x then
    row.icon:SetTexture(ICON_TURNIN)
    row.icon:Show()
  else
    row.icon:Hide()
  end
  c.perRep:SetText(r.perRep and ("|cffffffff" .. Money(r.perRep) .. "|r") or "|cff888888-|r")
  c.tier:SetText(TIER_COLOR[r.tier] .. TIER_NAME[r.tier] .. "|r")
  local nameColor = r.hard and "|cffff6060" or (grey and "|cff999999" or "|cffffffff")
  c.target:SetText(nameColor .. r.target .. "|r")
  c.writ:SetText(r.haveWrit and "|cff00ff00you have it|r" or Money(r.writPrice))
  local itemTxt
  if r.haveItem then itemTxt = "|cff00ff00you have it|r"
  elseif r.itemPrice then
    itemTxt = (r.crafted and ("|T" .. ProfIcon(r.craft and r.craft.prof) .. ":12:12:0:0:64:64:5:59:5:59|t ") or "") ..
      Money(r.itemPrice) .. (r.qty > 1 and (" x" .. r.qty) or "")
  else itemTxt = "|cffff6060not on AH|r" end
  c.item:SetText(itemTxt)
  c.total:SetText(r.total and Money(r.total) or "|cff888888-|r")
  local loc = r.loc
  local zoneTxt = (loc.subzone and loc.subzone ~= loc.zone) and loc.subzone or (loc.zone or UNKNOWN_ZONE)
  local zc = (loc.source == "gelernt" or loc.source == "questie" or loc.source == "builtin") and "|cffffffff"
    or (loc.source == "ungefaehr" and "|cffffd100" or "|cff999999")
  c.zone:SetText(zc .. zoneTxt .. "|r")
end

function WF:ToggleZoneMenu(anchor)
  if not zoneMenu then
    zoneMenu = CreateFrame("Frame", "WritFinderZoneMenu", frame)
    zoneMenu:SetFrameStrata("FULLSCREEN_DIALOG")
    zoneMenu:EnableMouse(true)
    SetFlatBg(zoneMenu, 0.05, 0.05, 0.05, 0.95)
    zoneMenu.buttons = {}
  end
  if zoneMenu:IsShown() then zoneMenu:Hide() return end

  local entries = { "" }
  for _, z in ipairs(ZoneList()) do entries[#entries + 1] = z end
  local perCol = math.ceil(#entries / 3)

  local counts, total = {}, 0
  local rows, missing = WF:Compute(true)
  local f = Filter()
  for _, r in ipairs(rows) do counts[r.zone] = (counts[r.zone] or 0) + 1; total = total + 1 end
  if f.showMissing then
    for _, r in ipairs(missing) do counts[r.zone] = (counts[r.zone] or 0) + 1; total = total + 1 end
  end

  for i, key in ipairs(entries) do
    local b = zoneMenu.buttons[i]
    if not b then
      b = CreateFrame("Button", nil, zoneMenu)
      b:SetSize(180, 18)
      local hl = b:CreateTexture(nil, "HIGHLIGHT")
      hl:SetAllPoints()
      hl:SetColorTexture(1, 1, 1, 0.15)
      b.label = NewLabel(b, "GameFontHighlightSmall")
      b.label:SetPoint("LEFT", 4, 0)
      b:SetScript("OnClick", function(self)
        Filter().zone = (self.zoneKey ~= "") and self.zoneKey or nil
        zoneMenu:Hide()
        WF:Refresh()
        WF:UpdatePins()
      end)
      zoneMenu.buttons[i] = b
    end
    local col = math.floor((i - 1) / perCol)
    local rowi = (i - 1) % perCol
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", 8 + col * 184, -8 - rowi * 18)
    b.zoneKey = key
    local z = (key ~= "") and key or nil
    local n = z and (counts[z] or 0) or total
    local color = (n > 0) and "|cffffffff" or "|cff777777"
    local mark = (f.zone == z) and "|cffffd100> |r" or ""
    b.label:SetText(mark .. color .. (z or "All zones") .. " (" .. n .. ")|r")
    b:Show()
  end
  for i = #entries + 1, #zoneMenu.buttons do zoneMenu.buttons[i]:Hide() end
  zoneMenu:SetSize(8 + 3 * 184, 16 + perCol * 18)
  zoneMenu:ClearAllPoints()
  zoneMenu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
  zoneMenu:Show()
end

------------------------------------------------------------------------
-- Crates: Daten und Berechnung
------------------------------------------------------------------------
local CRATE_TIER_NAME = { AP = "Apprentice", JM = "Journeyman", EX = "Expert", AR = "Artisan" }
local CRATE_TIER_COLOR = { AP = "|cffffffff", JM = "|cff1eff00", EX = "|cff0070dd", AR = "|cffa335ee" }
local CRATE_TIER_LEVEL = { AP = 10, JM = 10, EX = 20, AR = 35 }
local CRATE_FAVOR_G = { AP = 5, JM = 10, EX = 15, AR = 20 }   -- gesammelte Waren; hergestellte Waren das Doppelte
local CRATE_CRAFTED = { Fabrics = true, Ingots = true, Parts = true }
local CRATE_KIND_DE = {
  Herbs = "Herbs", Ore = "Ore", Textiles = "Cloth/Leather", Curiosities = "Enchanting",
  Fabrics = "Bolts/Hides", Ingots = "Bars", Parts = "Engineering parts",
}
local GENERIC_CRATE = 248549

-- { CrateID, Stufe, Art, Name, { {ItemID, Menge [, kaputt]}, ... } }
local CRATES = {
  { 248682, "AP", "Herbs", "Apprentice Herbs", { {2447,20}, {765,20}, {2449,10}, {785,10}, {2450,10} } },
  { 248683, "AP", "Ore", "Apprentice Ore", { {2770,20}, {2771,20} } },
  { 248684, "AP", "Textiles", "Apprentice Textiles", { {2589,40,true}, {2318,20} } },
  { 248685, "AP", "Curiosities", "Apprentice Curiosities", { {10940,20}, {10939,4}, {10978,6}, {11084,2} } },
  { 248702, "AP", "Fabrics", "Apprentice Fabrics", { {4231,2}, {2996,20} } },
  { 248703, "AP", "Ingots", "Apprentice Ingots", { {2840,20}, {3576,20}, {2841,10} } },
  { 248704, "AP", "Parts", "Apprentice Parts", { {4359,16}, {4361,16}, {4363,4} } },
  { 248686, "JM", "Herbs", "Journeyman Herbs", { {3820,10}, {2453,10}, {3355,10}, {3369,10}, {3356,10} } },
  { 248687, "JM", "Ore", "Journeyman Ore", { {2775,10}, {2772,20} } },
  { 248688, "JM", "Textiles", "Journeyman Textiles", { {2592,20}, {4306,40}, {2319,20} } },
  { 248689, "JM", "Curiosities", "Journeyman Curiosities", { {11083,20}, {11082,4}, {11138,6}, {11139,2} } },
  { 248705, "JM", "Fabrics", "Journeyman Fabrics", { {2997,6}, {4305,10}, {4233,2} } },
  { 248706, "JM", "Ingots", "Journeyman Ingots", { {2842,10}, {3575,20} } },
  { 248707, "JM", "Parts", "Journeyman Parts", { {4371,8}, {4375,7}, {4382,4}, {10558,45} } },
  { 248690, "EX", "Herbs", "Earthly Expert Herbs", { {3357,20}, {3818,10}, {3821,10}, {3358,10} } },
  { 248691, "EX", "Herbs", "Flowering Expert Herbs", { {3819,10}, {4625,10}, {8831,20}, {8836,10} } },
  { 248692, "EX", "Ore", "Expert Ore", { {2776,10}, {3858,20} } },
  { 248693, "EX", "Textiles", "Expert Textiles", { {4338,40}, {4234,20} } },
  { 248694, "EX", "Curiosities", "Expert Curiosities", { {11137,20}, {11135,4}, {11177,6}, {11178,2} } },
  { 248708, "EX", "Fabrics", "Expert Fabrics", { {4339,8}, {4236,2} } },
  { 248709, "EX", "Ingots", "Expert Ingots", { {3860,20}, {3859,15}, {3577,10} } },
  { 248710, "EX", "Parts", "Expert Parts", { {4387,8}, {10559,5}, {10560,12}, {10561,5} } },
  { 248695, "AR", "Herbs", "Earthly Artisan Herbs", { {13464,10}, {8838,20}, {8839,10}, {8845,10}, {8846,10} } },
  { 248696, "AR", "Herbs", "Flowering Artisan Herbs", { {13463,20}, {13465,20}, {13466,20}, {13467,20} } },
  { 248697, "AR", "Ore", "Artisan Ore", { {7911,10}, {10620,20}, {11370,20} } },
  { 248698, "AR", "Textiles", "Artisan Textiles", { {14047,40}, {4304,20}, {8170,20} } },
  { 248699, "AR", "Curiosities", "Artisan Curiosities", { {11176,20}, {11175,4}, {14343,6}, {14344,2} } },
  { 248711, "AR", "Fabrics", "Artisan Fabrics", { {14048,8}, {8172,2} } },
  { 248712, "AR", "Ingots", "Artisan Ingots", { {11371,2}, {6037,10}, {12359,20} } },
  { 248713, "AR", "Parts", "Artisan Parts", { {15994,5}, {18631,5}, {16000,2} } },
}

local function CrateFavor(tier, kind)
  local f = CRATE_FAVOR_G[tier]
  if CRATE_CRAFTED[kind] then f = f * 2 end
  return f
end

local function CFilter()
  local f = WritFinderDB.cfilter
  if not f then
    f = { AP = true, JM = true, EX = true, AR = true, gathered = true, crafted = true,
          myLevel = true, showMissing = false, receipt = false }
    WritFinderDB.cfilter = f
  end
  return f
end

local function ItemLabel(id)
  local n = GetName(id)
  if not n then RequestLoad(id) end
  return n or ("Item " .. id)
end

-- Kosten eines Bundles: nur was dir noch fehlt (Taschen und Bank zaehlen)
local function BundleCost(itemID, qty)
  local have = Count(itemID)
  local need = qty - have
  if need <= 0 then return 0, have, 0 end
  local unit = PriceByID(itemID)
  if not unit then return nil, have, need end
  return unit * need, have, need
end

local RECEIPT_REP = 50

-- Modus "Forged Delivery Receipt": nur der Preis der leeren Crate zaehlt, +50 Ruf, kein Favor
function WF:ComputeReceipt()
  local f = CFilter()
  local level = UnitLevel and UnitLevel("player") or 60
  local rows, missing, hidden = {}, {}, 0
  local function consider(id, tier, kind, name)
    local haveCrate = Count(id) > 0
    local price
    if haveCrate then price = 0 else price = PriceByID(id) end
    local row = { id = id, tier = tier, kind = kind, name = name, receipt = true,
                  haveCrate = haveCrate, cratePrice = price }
    if price then
      row.total = price
      row.perRep = price / RECEIPT_REP
      rows[#rows + 1] = row
    elseif f.showMissing then
      row.sortKey = math.huge
      missing[#missing + 1] = row
    else
      hidden = hidden + 1
    end
  end
  consider(GENERIC_CRATE, nil, nil, "Waylaid Crate (unlabeled)")
  for _, c in ipairs(CRATES) do
    local id, tier, kind, name = c[1], c[2], c[3], c[4]
    local crafted = CRATE_CRAFTED[kind] and true or false
    local okKind = (crafted and f.crafted) or (not crafted and f.gathered)
    local okLevel = (not f.myLevel) or level >= CRATE_TIER_LEVEL[tier]
    if f[tier] and okKind and okLevel then consider(id, tier, kind, name) end
  end
  table.sort(rows, function(a, b) return a.total < b.total end)
  return rows, missing, hidden
end

function WF:ComputeCrates()
  local f = CFilter()
  local level = UnitLevel and UnitLevel("player") or 60
  local rows, missing, hidden = {}, {}, 0
  for _, c in ipairs(CRATES) do
    local id, tier, kind, name, bundles = c[1], c[2], c[3], c[4], c[5]
    local crafted = CRATE_CRAFTED[kind] and true or false
    local okKind = (crafted and f.crafted) or (not crafted and f.gathered)
    local okLevel = (not f.myLevel) or level >= CRATE_TIER_LEVEL[tier]
    if f[tier] and okKind and okLevel then
      local haveCrate = Count(id) > 0
      local cratePrice
      if haveCrate then cratePrice = 0 else cratePrice = PriceByID(id) end
      -- alle Bundles bewerten
      local opts, best = {}, nil
      for _, b in ipairs(bundles) do
        local itemID, qty, broken = b[1], b[2], b[3]
        local cost, have, need = BundleCost(itemID, qty)
        local o = { itemID = itemID, qty = qty, broken = broken, cost = cost, have = have, need = need }
        opts[#opts + 1] = o
        if not broken and cost and (not best or cost < best.cost) then best = o end
      end
      local favor = CrateFavor(tier, kind)
      local row = {
        id = id, tier = tier, kind = kind, name = name, favor = favor,
        haveCrate = haveCrate, cratePrice = cratePrice, opts = opts, best = best,
      }
      if best then best.isBest = true end
      if cratePrice and best then
        row.total = cratePrice + best.cost
        row.perFavor = row.total / favor
        rows[#rows + 1] = row
      elseif f.showMissing then
        -- Crate nicht im AH (oder kein Bundle kaufbar): zeigen, was die Fuellung kosten wuerde
        row.sortKey = best and (best.cost / favor) or math.huge
        missing[#missing + 1] = row
      else
        hidden = hidden + 1
      end
    end
  end
  table.sort(rows, function(a, b) return a.perFavor < b.perFavor end)
  table.sort(missing, function(a, b) return a.sortKey < b.sortKey end)
  return rows, missing, hidden
end

------------------------------------------------------------------------
-- Fenster mit Tabs
------------------------------------------------------------------------
local CCOLS = {
  { key = "perFavor", title = "Gold/Favor", x = 6,   w = 76 },
  { key = "tier",     title = "Tier",      x = 84,  w = 72 },
  { key = "crate",    title = "Crate",      x = 158, w = 156 },
  { key = "favor",    title = "Favor",      x = 316, w = 40 },
  { key = "crateP",   title = "Crate price", x = 358, w = 80 },
  { key = "bundle",   title = "Cheapest bundle", x = 440, w = 190 },
  { key = "bundleP",  title = "Bundle",     x = 632, w = 82 },
  { key = "total",    title = "Total",     x = 716, w = 90 },
}

local function ShowReceiptTooltip(row, r)
  GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
  local ok = pcall(GameTooltip.SetItemByID, GameTooltip, r.id)
  if not ok then GameTooltip:SetText(r.name) end
  GameTooltip:AddLine(" ")
  GameTooltip:AddDoubleLine("With Forged Delivery Receipt:", "+" .. RECEIPT_REP .. " rep, no Favor", 1, 0.82, 0, 1, 1, 1)
  GameTooltip:AddDoubleLine("Crate:", r.haveCrate and "|cff00ff00you have it|r" or (r.cratePrice and Money(r.cratePrice) or "|cffff6060not on AH|r"), 1, 0.82, 0, 1, 1, 1)
  if r.perRep then GameTooltip:AddDoubleLine("Gold per rep:", Money(r.perRep), 1, 0.82, 0, 1, 1, 1) end
  if r.tier then GameTooltip:AddDoubleLine("Min. level:", tostring(CRATE_TIER_LEVEL[r.tier]), 1, 0.82, 0, 1, 1, 1) end
  GameTooltip:Show()
end

local function ShowCrateTooltip(row)
  local r = row.data
  if not r then return end
  if r.receipt then return ShowReceiptTooltip(row, r) end
  GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
  local ok = pcall(GameTooltip.SetItemByID, GameTooltip, r.id)
  if not ok then GameTooltip:SetText("Waylaid Crate: " .. r.name) end
  GameTooltip:AddLine(" ")
  GameTooltip:AddDoubleLine("Favor:", r.favor .. ((r.tier == "AR") and " (expected, not confirmed)" or ""), 1, 0.82, 0, 1, 1, 1)
  GameTooltip:AddDoubleLine("Plus silver:", Money(r.favor * 50), 1, 0.82, 0, 1, 1, 1)
  GameTooltip:AddDoubleLine("Min. level:", tostring(CRATE_TIER_LEVEL[r.tier]), 1, 0.82, 0, 1, 1, 1)
  GameTooltip:AddDoubleLine("Type:", (CRATE_KIND_DE[r.kind] or r.kind) .. (CRATE_CRAFTED[r.kind] and " (crafted)" or " (gathered)"), 1, 0.82, 0, 1, 1, 1)
  if r.haveCrate then GameTooltip:AddLine("You already have the crate.", 0, 1, 0) end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine("Bundles (one is enough):", 1, 0.82, 0)
  for _, o in ipairs(r.opts) do
    local left = (o.isBest and "|cff00ff00> |r" or "   ") .. o.qty .. "x " .. ItemLabel(o.itemID)
    if o.have and o.have > 0 then left = left .. " |cff999999(have " .. o.have .. ")|r" end
    local right
    if o.broken then right = "|cffff6060bugged|r"
    elseif o.cost == 0 then right = "|cff00ff00you have it|r"
    elseif o.cost then right = Money(o.cost)
    else right = "|cffff6060not on AH|r" end
    GameTooltip:AddDoubleLine(left, right, 1, 1, 1, 1, 1, 1)
  end
  GameTooltip:Show()
end

local function CreateCrateRow(parent, index)
  local row = CreateFrame("Button", nil, parent)
  row:SetSize(LIST_W, ROW_H)
  row:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_H)
  row.bg = SetFlatBg(row, 1, 1, 1, (index % 2 == 0) and 0.05 or 0)
  local hl = row:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.12)
  row.cols = {}
  for _, c in ipairs(CCOLS) do
    local fs = NewLabel(row, "GameFontHighlightSmall")
    fs:SetPoint("LEFT", c.x, 0)
    fs:SetWidth(c.w)
    fs:SetJustifyH("LEFT")
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    row.cols[c.key] = fs
  end
  row:SetScript("OnEnter", ShowCrateTooltip)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row:RegisterForClicks("LeftButtonUp")
  row:SetScript("OnClick", function(self)
    local r = self.data
    if not r then return end
    if not WF.ahOpen then
      Print("Open the auction house to search for crates and bundles.")
      return
    end
    local crateName = GetName(r.id) or (r.receipt and r.id == GENERIC_CRATE and "Waylaid Crate") or ("Waylaid Crate: " .. r.name)
    local col = ColumnAt(self, CCOLS)
    if (col == "bundle" or col == "bundleP") and not r.receipt then
      if IsShiftKeyDown and IsShiftKeyDown() then
        local names = {}
        local missingName = false
        for _, o in ipairs(r.opts) do
          if not o.broken then
            local n = GetName(o.itemID)
            if n then names[#names + 1] = n else RequestLoad(o.itemID); missingName = true end
          end
        end
        if missingName then Print("Some item names are still loading, click again in a second for all of them.") end
        WF:SearchAH(names)
      elseif r.best then
        local n = GetName(r.best.itemID)
        if n then WF:SearchAH({ n })
        else RequestLoad(r.best.itemID); Print("Item name is still loading, click again in a second.") end
      end
      return
    end
    WF:SearchAH({ crateName })
  end)
  return row
end

local function FillCrateRow(row, r)
  row.data = r
  local c = row.cols
  if r.receipt then
    c.perFavor:SetText(r.perRep and ("|cffffffff" .. Money(r.perRep) .. "|r") or "|cff888888-|r")
    c.tier:SetText(r.tier and (CRATE_TIER_COLOR[r.tier] .. CRATE_TIER_NAME[r.tier] .. "|r") or "|cffffd100any|r")
    c.crate:SetText((r.total and "|cffffffff" or "|cff999999") .. r.name .. "|r")
    c.favor:SetText("+" .. RECEIPT_REP)
    if r.haveCrate then c.crateP:SetText("|cff00ff00you have it|r")
    elseif r.cratePrice then c.crateP:SetText(Money(r.cratePrice))
    else c.crateP:SetText("|cffff6060not on AH|r") end
    c.bundle:SetText("|cff999999empty + Forged Delivery Receipt|r")
    c.bundleP:SetText("|cff888888-|r")
    c.total:SetText(r.total and Money(r.total) or "|cff888888-|r")
    return
  end
  local grey = not r.total
  c.perFavor:SetText(r.perFavor and ("|cffffffff" .. Money(r.perFavor) .. "|r") or "|cff888888-|r")
  c.tier:SetText(CRATE_TIER_COLOR[r.tier] .. CRATE_TIER_NAME[r.tier] .. "|r")
  c.crate:SetText((grey and "|cff999999" or "|cffffffff") .. r.name .. "|r")
  c.favor:SetText(tostring(r.favor) .. ((r.tier == "AR") and "?" or ""))
  if r.haveCrate then c.crateP:SetText("|cff00ff00you have it|r")
  elseif r.cratePrice then c.crateP:SetText(Money(r.cratePrice))
  else c.crateP:SetText("|cffff6060not on AH|r") end
  local b = r.best
  if b then
    c.bundle:SetText(b.qty .. "x " .. ItemLabel(b.itemID))
    c.bundleP:SetText(b.cost == 0 and "|cff00ff00you have it|r" or Money(b.cost))
  else
    c.bundle:SetText("|cffff6060no bundle on AH|r")
    c.bundleP:SetText("|cff888888-|r")
  end
  c.total:SetText(r.total and Money(r.total) or "|cff888888-|r")
end

local function MakeHeader(parent, cols)
  local header = CreateFrame("Frame", nil, parent)
  header:SetSize(LIST_W, 18)
  SetFlatBg(header, 1, 0.82, 0, 0.12)
  header.titles = {}
  for _, c in ipairs(cols) do
    local fs = NewLabel(header, "GameFontNormalSmall", c.title)
    fs:SetPoint("LEFT", c.x, 0)
    fs:SetWidth(c.w)
    fs:SetJustifyH("LEFT")
    header.titles[c.key] = fs
  end
  return header
end

local function MakeList(parent, name)
  local sf = CreateFrame("ScrollFrame", name, parent, "UIPanelScrollFrameTemplate")
  sf:SetPoint("TOPLEFT", 14, -78)
  sf:SetPoint("BOTTOMRIGHT", -34, 40)
  local content = CreateFrame("Frame", nil, sf)
  content:SetSize(LIST_W, 10)
  sf:SetScrollChild(content)
  local empty = NewLabel(parent, "GameFontDisable")
  empty:SetPoint("TOP", sf, "TOP", 0, -40)
  empty:SetWidth(600)
  local footer = NewLabel(parent, "GameFontHighlightSmall")
  footer:SetPoint("BOTTOMLEFT", 16, 16)
  footer:SetJustifyH("LEFT")
  footer:SetWidth(820)
  return { sf = sf, content = content, rows = {}, empty = empty, footer = footer }
end

local SHOP_TAB_TEXT = "|TInterface\\GossipFrame\\VendorGossipIcon:14:14:0:0|t Shopping"
local ICON_WRIT_ITEM = 264126   -- irgendein Writ, alle haben dasselbe Symbol

local TAB_LABELS = { writs = "Writs", crates = "Crates", rep = "Rep", help = "Help", shop = "Shopping" }
local function TabIcon(key)
  if key == "writs" then return ItemIcon(ICON_WRIT_ITEM) or ICON_SCROLL end
  if key == "crates" then return ItemIcon(GENERIC_CRATE) or ICON_UNKNOWN end
  if key == "rep" then return "Interface\\Icons\\INV_Shirt_GuildTabard_01" end
  if key == "help" then return "Interface\\Icons\\INV_Misc_Book_09" end
  if key == "shop" then return "Interface\\GossipFrame\\VendorGossipIcon" end
end
local function TabText(key, suffix)
  local icon = TabIcon(key)
  local crop = (key == "shop") and "" or ":64:64:5:59:5:59"
  return "|T" .. tostring(icon) .. ":14:14:0:0" .. crop .. "|t " .. TAB_LABELS[key] .. (suffix or "")
end

local function ActiveTab()
  local t = WritFinderDB.tab
  if t == "crates" or t == "rep" or t == "help" or t == "shop" then return t end
  return "writs"
end

function WF:SetTab(t)
  WritFinderDB.tab = t
  if not frame then return end
  frame.wp:SetShown(t == "writs")
  frame.cp:SetShown(t == "crates")
  frame.rp:SetShown(t == "rep")
  frame.hp:SetShown(t == "help")
  if frame.gear then
    local nt = frame.gear:GetNormalTexture()
    if nt then nt:SetVertexColor(t == "help" and 1 or 0.85, t == "help" and 0.82 or 0.85, t == "help" and 0 or 0.85) end
  end
  frame.sp:SetShown(t == "shop")
  frame.colBtn:SetShown(t == "writs" or t == "crates")
  if frame.resetTimer then frame.resetTimer:SetShown(t == "writs" or t == "shop") end
  for key, btn in pairs(frame.tabs) do
    if key == t then
      btn:LockHighlight()
      btn.line:Show()
    else
      btn:UnlockHighlight()
      btn.line:Hide()
    end
  end
  if zoneMenu then zoneMenu:Hide() end
  WF:Refresh()
  WF:UpdatePins()
end

function WF:CreateUI()
  if frame then return end
  local f = Filter()
  local cf = CFilter()
  frame = CreateFrame("Frame", "WritFinderFrame", UIParent, "BasicFrameTemplateWithInset")
  frame:SetSize(860, 590)
  frame:SetPoint("CENTER")
  frame:SetScale(Look("uiScale"))
  frame:SetFrameStrata("DIALOG")
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  frame:SetScript("OnHide", function()
    if zoneMenu then zoneMenu:Hide() end
    WF:UpdatePins()
  end)
  if UISpecialFrames then table.insert(UISpecialFrames, "WritFinderFrame") end

  local gear = CreateFrame("Button", nil, frame)
  gear:SetSize(18, 18)
  gear:SetPoint("TOPRIGHT", -28, -3)
  gear:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
  gear:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
  gear:SetScript("OnClick", function()
    if ActiveTab() == "help" then
      WF:SetTab(WF.lastTab or "writs")
    else
      WF.lastTab = ActiveTab()
      WF:SetTab("help")
    end
  end)
  gear:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
    GameTooltip:SetText("Settings and help", 1, 1, 1)
    GameTooltip:Show()
  end)
  gear:SetScript("OnLeave", function() GameTooltip:Hide() end)
  frame.gear = gear

  local title = NewLabel(frame, "GameFontHighlight", "WritFinder: Writs and Crates")
  title:SetPoint("TOP", 0, -5)

  -- Oben: ein Scan fuer beide Tabs
  local scanBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
  scanBtn:SetSize(110, 22)
  scanBtn:SetPoint("TOPLEFT", 14, -59)
  scanBtn:SetText("Scan AH")
  scanBtn:SetScript("OnClick", function() WF:StartScan() end)
  frame.scanBtn = scanBtn
  -- 15-Minuten-Sperre von Blizzard: Restzeit auf dem Knopf
  local function ScanWait() return 900 - (time() - (WritFinderDB.lastScanRequest or 0)) end
  function scanBtn:UpdateCooldown()
    local wait = ScanWait()
    if wait > 0 then
      self:SetText(string.format("Scan AH %d:%02d", math.floor(wait / 60), wait % 60))
      self:SetEnabled(false)
    else
      self:SetText("Scan AH")
      self:SetEnabled(true)
    end
  end
  scanBtn.elapsed = 0
  scanBtn:SetScript("OnUpdate", function(self, dt)
    self.elapsed = self.elapsed + (dt or 0)
    if self.elapsed < 1 then return end
    self.elapsed = 0
    self:UpdateCooldown()
  end)
  scanBtn:SetMotionScriptsWhileDisabled(true)
  scanBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:SetText("Scan AH")
    GameTooltip:AddLine("Loads every auction at once. Blizzard allows one full scan every 15 minutes.", 1, 1, 1, true)
    local wait = ScanWait()
    if wait > 0 then
      GameTooltip:AddLine(string.format("Next scan possible in %d:%02d.", math.floor(wait / 60), wait % 60), 1, 0.6, 0.2)
      GameTooltip:AddLine("Until then, 'Show in AH' on the Shopping tab searches your list and updates its prices.", 0.8, 0.8, 0.8, true)
    else
      GameTooltip:AddLine("Ready.", 0.2, 1, 0.2)
    end
    GameTooltip:Show()
  end)
  scanBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  scanBtn:UpdateCooldown()

  frame.status = NewLabel(frame, "GameFontNormalSmall")
  frame.status:SetPoint("TOPLEFT", 18, -35)

  frame.lastScan = NewLabel(frame, "GameFontDisableSmall")
  frame.lastScan:SetPoint("TOPRIGHT", -148, -36)

  -- Countdown bis zum taeglichen Reset (Writs geben dann wieder Rep)
  local rs = CreateFrame("Frame", nil, frame)
  local rsLastNext
  rs:SetSize(150, 16)
  rs:SetPoint("RIGHT", frame.lastScan, "LEFT", -18, 0)
  rs.text = rs:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  rs.text:SetPoint("RIGHT")
  rs.text:SetJustifyH("RIGHT")
  rs.icon = rs:CreateTexture(nil, "OVERLAY")
  rs.icon:SetTexture("Interface\\Icons\\INV_Misc_PocketWatch_01")
  rs.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  rs.icon:SetSize(13, 13)
  rs.icon:SetPoint("RIGHT", rs.text, "LEFT", -4, 0)
  function rs:Update()
    local left = math.max(0, NextReset() - time())
    local h, m = math.floor(left / 3600), math.floor((left % 3600) / 60)
    self.text:SetText(string.format("|cff66ccffDaily reset in %dh %02dm|r", h, m))
    -- Reset vorbei: Liste neu, damit abgegebene Writs wieder zaehlen
    local nr = NextReset()
    if rsLastNext and nr - rsLastNext > 3600 then
      WF:Refresh()
      WF:UpdatePins()
    end
    rsLastNext = nr
  end
  rs.elapsed = 0
  rs:SetScript("OnUpdate", function(self, dt)
    self.elapsed = self.elapsed + (dt or 0)
    if self.elapsed < 5 then return end
    self.elapsed = 0
    self:Update()
  end)
  rs:SetScript("OnShow", function(self) self:Update() end)
  rs:EnableMouse(true)
  rs:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:SetText("Daily reset")
    GameTooltip:AddLine("Each Craftsman's Writ gives reputation once per day. After the reset, writs you turned in today count again.", 1, 1, 1, true)
    GameTooltip:AddLine("Next reset: " .. date("%a %H:%M", NextReset()), 0.4, 0.8, 1)
    GameTooltip:Show()
  end)
  rs:SetScript("OnLeave", function() GameTooltip:Hide() end)
  rs:Update()
  frame.resetTimer = rs

  -- Tabs
  frame.tabs = {}
  local prevTab
  for _, t in ipairs({ { "writs", TabText("writs") }, { "crates", TabText("crates") }, { "rep", TabText("rep") }, { "shop", TabText("shop") } }) do
    local btn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    btn:SetSize(120, 24)
    -- vier Tabs je 120 breit + 3 Luecken je 4 = 492: zentriert
    if prevTab then btn:SetPoint("LEFT", prevTab, "RIGHT", 4, 0) else btn:SetPoint("TOPLEFT", frame, "TOP", -246, -58) end
    btn:SetText(t[2])
    btn.line = btn:CreateTexture(nil, "OVERLAY")
    btn.line:SetColorTexture(1, 0.82, 0, 1)
    btn.line:SetPoint("BOTTOMLEFT", 4, -3)
    btn.line:SetPoint("BOTTOMRIGHT", -4, -3)
    btn.line:SetHeight(2)
    btn:SetScript("OnClick", function() WF:SetTab(t[1]) end)
    frame.tabs[t[1]] = btn
    prevTab = btn
  end
  local colBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
  colBtn:SetSize(120, 22)
  colBtn:SetPoint("TOPRIGHT", -16, -31)
  colBtn:SetScript("OnClick", function()
    WritFinderDB.filtersCollapsed = not WritFinderDB.filtersCollapsed
    WF:ApplyFilterCollapse()
  end)
  frame.colBtn = colBtn

  -- Schiebeschalter "Writs on map" rechts in der Tab-Zeile
  local sw = CreateFrame("Button", "WritFinderPlanSwitch", frame)
  sw:SetSize(36, 18)
  sw:SetPoint("TOPRIGHT", -18, -61)
  sw.capL = sw:CreateTexture(nil, "BACKGROUND")
  sw.capL:SetTexture(ICON_CIRCLE)
  sw.capL:SetSize(18, 18)
  sw.capL:SetPoint("LEFT")
  sw.capR = sw:CreateTexture(nil, "BACKGROUND")
  sw.capR:SetTexture(ICON_CIRCLE)
  sw.capR:SetSize(18, 18)
  sw.capR:SetPoint("RIGHT")
  sw.mid = sw:CreateTexture(nil, "BACKGROUND")
  sw.mid:SetPoint("TOPLEFT", 9, 0)
  sw.mid:SetPoint("BOTTOMRIGHT", -9, 0)
  sw.knob = sw:CreateTexture(nil, "ARTWORK")
  sw.knob:SetTexture(ICON_CIRCLE)
  sw.knob:SetSize(14, 14)
  sw.knob:SetVertexColor(1, 1, 1, 1)
  sw.label = NewLabel(frame, "GameFontNormalSmall", "Writs on map")
  sw.label:SetPoint("RIGHT", sw, "LEFT", -6, 0)
  function sw:Update()
    local on = WritFinderDB.planMode and true or false
    local r, g, b = 0.35, 0.35, 0.35
    if on then r, g, b = 0.2, 0.75, 0.25 end
    self.capL:SetVertexColor(r, g, b, 1)
    self.capR:SetVertexColor(r, g, b, 1)
    self.mid:SetColorTexture(r, g, b, 1)
    self.knob:ClearAllPoints()
    if on then self.knob:SetPoint("RIGHT", -2, 0) else self.knob:SetPoint("LEFT", 2, 0) end
    self.label:SetTextColor(on and 1 or 0.7, on and 0.82 or 0.7, on and 0 or 0.7)
  end
  sw:SetScript("OnClick", function(self)
    WritFinderDB.planMode = not WritFinderDB.planMode
    self:Update()
    WF:UpdatePins()
    local OM = _G.OpenMapAPI
    if OM and OM.RefreshMenuToggles then pcall(OM.RefreshMenuToggles) end
  end)
  sw:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
    GameTooltip:SetText("All listed writs on the map", 1, 1, 1)
    GameTooltip:Show()
  end)
  sw:SetScript("OnLeave", function() GameTooltip:Hide() end)
  sw:Update()
  frame.planSwitch = sw

  local sep = frame:CreateTexture(nil, "ARTWORK")
  sep:SetColorTexture(1, 0.82, 0, 0.25)
  sep:SetPoint("TOPLEFT", 14, -86)
  sep:SetPoint("TOPRIGHT", -14, -86)
  sep:SetHeight(1)

  ----------------------------------------------------------------------
  -- Tab Writs
  ----------------------------------------------------------------------
  local wp = CreateFrame("Frame", nil, frame)
  wp:SetPoint("TOPLEFT", 0, -88)
  wp:SetPoint("BOTTOMRIGHT", 0, 0)
  frame.wp = wp

  local wpf = CreateFrame("Frame", nil, wp)
  wpf:SetPoint("TOPLEFT", 0, 0)
  wpf:SetPoint("TOPRIGHT", 0, 0)
  wpf:SetHeight(52)
  wp.filterFrame = wpf

  local stufe = NewLabel(wpf, "GameFontNormal", "Tier:")
  stufe:SetPoint("TOPLEFT", 16, -10)
  local prev = stufe
  for _, t in ipairs({ "J", "E", "A" }) do
    local cb = NewCheck(wpf, TIER_COLOR[t] .. TIER_NAME[t] .. "|r", f[t], function(on)
      Filter()[t] = on
      WF:Refresh()
      WF:UpdatePins()
    end)
    cb:SetPoint("LEFT", prev, "RIGHT", (prev == stufe) and 6 or 4, (prev == stufe) and 0 or -1)
    prev = cb.label
  end

  local zoneBtn = CreateFrame("Button", nil, wpf, "UIPanelButtonTemplate")
  zoneBtn:SetSize(220, 22)
  zoneBtn:SetPoint("LEFT", prev, "RIGHT", 24, -1)
  zoneBtn:SetScript("OnClick", function(self) WF:ToggleZoneMenu(self) end)
  wp.zoneBtn = zoneBtn

  local missCb = NewCheck(wpf, "also without item on AH", f.showMissing, function(on)
    Filter().showMissing = on
    WF:Refresh()
    WF:UpdatePins()
  end)
  missCb:SetPoint("TOPLEFT", 12, -30)

  local hardCb
  hardCb = NewCheck(wpf, "hide hard turn-ins", f.hideHard, function(on)
    Filter().hideHard = on
    WF:Refresh()
    WF:UpdatePins()
  end)
  hardCb:SetPoint("LEFT", missCb.label, "RIGHT", 20, -1)
  wp.hardCb = hardCb

  local mapCb = NewCheck(wpf, "Selection on map", WritFinderDB.mapPins, function(on)
    WritFinderDB.mapPins = on
    WF:UpdatePins()
    local OM = _G.OpenMapAPI
    if OM and OM.RefreshMenuToggles then pcall(OM.RefreshMenuToggles) end
  end)
  mapCb:SetPoint("LEFT", hardCb.label, "RIGHT", 20, -1)
  wp.mapCb = mapCb

  local craftCb = NewCheck(wpf, "|T" .. ICON_CRAFT .. ":14:14:0:0:64:64:5:59:5:59|t Use my crafting", WritFinderDB.useCrafting, function(on)
    WritFinderDB.useCrafting = on
    WF:Refresh()
    WF:UpdatePins()
  end)
  craftCb:SetPoint("LEFT", mapCb.label, "RIGHT", 20, -1)
  wp.craftCb = craftCb
  craftCb.info = NewLabel(wpf, "GameFontDisableSmall", "")
  craftCb.info:SetPoint("LEFT", craftCb.label, "RIGHT", 6, 0)



  local wh = MakeHeader(wp, COLS)
  wh:SetPoint("TOPLEFT", 14, -58)
  wp.header = wh
  wp.list = MakeList(wp, "WritFinderScroll")

  ----------------------------------------------------------------------
  -- Tab Crates
  ----------------------------------------------------------------------
  local cp = CreateFrame("Frame", nil, frame)
  cp:SetPoint("TOPLEFT", 0, -88)
  cp:SetPoint("BOTTOMRIGHT", 0, 0)
  frame.cp = cp

  local cpf = CreateFrame("Frame", nil, cp)
  cpf:SetPoint("TOPLEFT", 0, 0)
  cpf:SetPoint("TOPRIGHT", 0, 0)
  cpf:SetHeight(52)
  cp.filterFrame = cpf

  local cst = NewLabel(cpf, "GameFontNormal", "Tier:")
  cst:SetPoint("TOPLEFT", 16, -10)
  prev = cst
  for _, t in ipairs({ "AP", "JM", "EX", "AR" }) do
    local cb = NewCheck(cpf, CRATE_TIER_COLOR[t] .. CRATE_TIER_NAME[t] .. "|r", cf[t], function(on)
      CFilter()[t] = on
      WF:Refresh()
    end)
    cb:SetPoint("LEFT", prev, "RIGHT", (prev == cst) and 6 or 4, (prev == cst) and 0 or -1)
    prev = cb.label
  end

  local gCb = NewCheck(cpf, "gathered", cf.gathered, function(on)
    CFilter().gathered = on
    WF:Refresh()
  end)
  gCb:SetPoint("TOPLEFT", 12, -30)
  local crCb = NewCheck(cpf, "crafted", cf.crafted, function(on)
    CFilter().crafted = on
    WF:Refresh()
  end)
  crCb:SetPoint("LEFT", gCb.label, "RIGHT", 16, -1)
  local lvCb = NewCheck(cpf, "only for my level", cf.myLevel, function(on)
    CFilter().myLevel = on
    WF:Refresh()
  end)
  lvCb:SetPoint("LEFT", crCb.label, "RIGHT", 16, -1)

  local rcCb = NewCheck(cpf, "|cffffd100sort by crate price only|r", cf.receipt, function(on)
    CFilter().receipt = on
    WF:Refresh()
  end)
  rcCb:SetPoint("LEFT", lvCb.label, "RIGHT", 24, -1)

  local cmCb = NewCheck(cpf, "also crates not on AH", cf.showMissing, function(on)
    CFilter().showMissing = on
    WF:Refresh()
  end)
  cmCb:SetPoint("LEFT", prev, "RIGHT", 24, -1)

  local ch = MakeHeader(cp, CCOLS)
  cp.header = ch
  ch:SetPoint("TOPLEFT", 14, -58)
  cp.list = MakeList(cp, "WritFinderCrateScroll")

  ----------------------------------------------------------------------
  -- Tab Rep
  ----------------------------------------------------------------------
  local rp = CreateFrame("Frame", nil, frame)
  rp:SetPoint("TOPLEFT", 0, -88)
  rp:SetPoint("BOTTOMRIGHT", 0, 0)
  frame.rp = rp
  WF:CreateRepPanel(rp)

  ----------------------------------------------------------------------
  -- Tab Help
  ----------------------------------------------------------------------
  local hp = CreateFrame("Frame", nil, frame)
  hp:SetPoint("TOPLEFT", 0, -88)
  hp:SetPoint("BOTTOMRIGHT", 0, 0)
  frame.hp = hp
  WF:CreateHelpPanel(hp)

  ----------------------------------------------------------------------
  -- Tab Shopping
  ----------------------------------------------------------------------
  local sp = CreateFrame("Frame", nil, frame)
  sp:SetPoint("TOPLEFT", 0, -88)
  sp:SetPoint("BOTTOMRIGHT", 0, 0)
  frame.sp = sp
  WF:CreateShopPanel(sp)

  frame:Hide()
  WF:ApplyFilterCollapse()
  WF:SetTab(ActiveTab())
end

function WF:ApplyFilterCollapse()
  if not frame then return end
  local collapsed = WritFinderDB.filtersCollapsed and true or false
  frame.colBtn:SetText(collapsed and "Show filters" or "Hide filters")
  for _, p in ipairs({ frame.wp, frame.cp }) do
    p.filterFrame:SetShown(not collapsed)
    local top = collapsed and -8 or -58
    p.header:ClearAllPoints()
    p.header:SetPoint("TOPLEFT", 14, top)
    p.list.sf:ClearAllPoints()
    p.list.sf:SetPoint("TOPLEFT", 14, top - 20)
    p.list.sf:SetPoint("BOTTOMRIGHT", -34, 40)
  end
  if zoneMenu then zoneMenu:Hide() end
end

function WF:SetStatus(msg)
  if frame and frame.status then frame.status:SetText(msg or "") end
end

local function FillList(list, data, createFn, fillFn)
  for i, r in ipairs(data) do
    local row = list.rows[i]
    if not row then
      row = createFn(list.content, i)
      list.rows[i] = row
    end
    fillFn(row, r)
    row:Show()
  end
  for i = #data + 1, #list.rows do
    list.rows[i]:Hide()
    list.rows[i].data = nil
  end
  list.content:SetHeight(math.max(10, #data * ROW_H))
end

function WF:RefreshWrits()
  local f = Filter()
  local wp = frame.wp
  wp.zoneBtn:SetText("Zone: " .. (f.zone or "All"))
  wp.mapCb:SetChecked(WritFinderDB.mapPins and true or false)
  wp.hardCb:SetChecked(f.hideHard and true or false)
  wp.craftCb:SetChecked(WritFinderDB.useCrafting and true or false)
  local profs = WF:MyProfessions()
  wp.craftCb.info:SetText(#profs > 0 and ("(" .. table.concat(profs, ", ") .. ")") or "(open your profession window once)")

  local rows, missing, hidden = WF:Compute(false)
  local data = {}
  for _, r in ipairs(rows) do data[#data + 1] = r end
  if f.showMissing then
    for _, r in ipairs(missing) do data[#data + 1] = r end
  end
  local list = wp.list
  FillList(list, data, CreateRow, FillRow)

  if #data == 0 then
    if not WritFinderDB.scanTime and not (Auctionator and Auctionator.API) then
      list.empty:SetText("No prices yet.\nOpen the auction house and click 'Scan AH'.")
    elseif #missing > 0 and not f.showMissing then
      list.empty:SetText("No complete combo with these filters (" .. #missing .. " writs without item on AH).")
    else
      list.empty:SetText("No writs on the AH with these filters.")
    end
    list.empty:Show()
  else
    list.empty:Hide()
  end

  local extra = {}
  if #missing > 0 and not f.showMissing then extra[#extra + 1] = "+" .. #missing .. " without item on AH" end
  if hidden > 0 then extra[#extra + 1] = hidden .. " hard ones hidden" end
  local doneN = 0
  for _, r in ipairs(rows) do if r.done then doneN = doneN + 1 end end
  if doneN > 0 then extra[#extra + 1] = doneN .. " done today" end
  WF:SetStatus(#rows .. " writ combos" .. (#extra > 0 and ("  (" .. table.concat(extra, ", ") .. ")") or ""))

  local parts = {}
  for _, s in ipairs(SEALED) do
    local p = PriceByID(s.id)
    if not GetName(s.id) then RequestLoad(s.id) end
    parts[#parts + 1] = TIER_COLOR[s.tier] .. TIER_NAME[s.tier] .. "|r " ..
      (p and (Money(p) .. " |cff999999(" .. Money(p / REP[s.tier]) .. "/Rep)|r") or "|cff888888not on AH|r")
  end
  list.footer:SetText("|cffffd100Sealed Writs:|r  " .. table.concat(parts, "   "))
end

function WF:RefreshCrates()
  local cf = CFilter()
  local receipt = cf.receipt and true or false
  local rows, missing, hidden
  if receipt then rows, missing, hidden = WF:ComputeReceipt() else rows, missing, hidden = WF:ComputeCrates() end
  local ht = frame.cp.header.titles
  ht.perFavor:SetText(receipt and "Gold/Rep" or "Gold/Favor")
  ht.favor:SetText(receipt and "Rep" or "Favor")
  ht.bundle:SetText(receipt and "Fill" or "Cheapest bundle")
  local data = {}
  for _, r in ipairs(rows) do data[#data + 1] = r end
  for _, r in ipairs(missing) do data[#data + 1] = r end
  local list = frame.cp.list
  FillList(list, data, CreateCrateRow, FillCrateRow)

  if #data == 0 then
    if not WritFinderDB.scanTime and not (Auctionator and Auctionator.API) then
      list.empty:SetText("No prices yet.\nOpen the auction house and click 'Scan AH'.")
    elseif hidden > 0 and receipt then
      list.empty:SetText("No crate on the AH with these filters.")
    elseif hidden > 0 then
      list.empty:SetText("No crate on the AH with these filters.")
    else
      list.empty:SetText("No crates with these filters.")
    end
    list.empty:Show()
  else
    list.empty:Hide()
  end

  local extra = {}
  if #missing > 0 then extra[#extra + 1] = #missing .. " without crate on AH" end
  if hidden > 0 then extra[#extra + 1] = "+" .. hidden .. " not on AH hidden" end
  WF:SetStatus(#rows .. " Crates" .. (receipt and " |cffffd100(crate price only)|r" or "") ..
    (#extra > 0 and ("  (" .. table.concat(extra, ", ") .. ")") or ""))
  if receipt then
    list.footer:SetText("")
    return
  end

  local gp = PriceByID(GENERIC_CRATE)
  local gTxt = gp and Money(gp) or "|cff888888not on AH|r"
  local haveGeneric = Count(GENERIC_CRATE)
  if haveGeneric > 0 then gTxt = gTxt .. " |cff00ff00(you have " .. haveGeneric .. ")|r" end
  list.footer:SetText("|cffffd100Unlabeled Waylaid Crate:|r " .. gTxt)
end

------------------------------------------------------------------------
-- Rep-Rechner
------------------------------------------------------------------------
local FACTION_ID = { Horde = 2587, Alliance = 2586 }
local FACTION_NAME = { Horde = "Durotar Supply and Logistics", Alliance = "Azeroth Commerce Authority" }
-- Gesamtwert, ab dem eine Stufe beginnt
local STANDINGS = {
  { id = 4, name = "Neutral",  min = 0,     color = "|cffffff00", rgb = { 1, 1, 0 } },
  { id = 5, name = "Friendly", min = 3000,  color = "|cff00ff00", rgb = { 0, 0.8, 0 } },
  { id = 6, name = "Honored",  min = 9000,  color = "|cff00ff88", rgb = { 0, 0.75, 0.45 } },
  { id = 7, name = "Revered",  min = 21000, color = "|cff00ccff", rgb = { 0, 0.6, 0.9 } },
  { id = 8, name = "Exalted",  min = 42000, color = "|cffa335ee", rgb = { 0.64, 0.21, 0.93 } },
}
local REP_METHODS = {
  { key = "receipt", label = "Forged Delivery Receipt (empty crate)", rep = 50, favor = 15 },
  { key = "J", label = "Journeyman writ", rep = 75 },
  { key = "E", label = "Expert writ", rep = 125 },
  { key = "A", label = "Artisan writ", rep = 200 },
}

local function FindFactionByName(name)
  if C_Reputation and C_Reputation.GetNumFactions and C_Reputation.GetFactionDataByIndex then
    for i = 1, C_Reputation.GetNumFactions() do
      local d = C_Reputation.GetFactionDataByIndex(i)
      if d and d.name == name then return d.factionID end
    end
  elseif GetNumFactions and GetFactionInfo then
    for i = 1, GetNumFactions() do
      local n, _, _, _, _, _, _, _, _, _, _, _, _, fid = GetFactionInfo(i)
      if n == name then return fid end
    end
  end
end

-- Liefert Name und Gesamtwert des Rufs, oder nil
local function ReadRep()
  local side = UnitFactionGroup and UnitFactionGroup("player") or "Horde"
  if side ~= "Alliance" then side = "Horde" end
  local ids = { FACTION_ID[side] }
  local byName = FindFactionByName(FACTION_NAME[side])
  if byName and byName ~= ids[1] then ids[#ids + 1] = byName end
  for _, fid in ipairs(ids) do
    if C_Reputation and C_Reputation.GetFactionDataByID then
      local ok, d = pcall(C_Reputation.GetFactionDataByID, fid)
      if ok and d and d.name and d.currentStanding then return d.name, d.currentStanding end
    end
    if GetFactionInfoByID then
      local ok, name, _, _, _, _, value = pcall(GetFactionInfoByID, fid)
      if ok and name and value then return name, value end
    end
  end
  return FACTION_NAME[side], nil
end

local function StandingIndex(total)
  local idx = 1
  for i, st in ipairs(STANDINGS) do if total >= st.min then idx = i end end
  return idx
end

-- Billigstes Gold pro Rep je Methode aus dem letzten Scan (Filter werden ignoriert, nur "schwierig" bleibt aus)
function WF:CheapestPerRep()
  local best = {}
  local function take(key, v) if v and (not best[key] or v < best[key]) then best[key] = v end end
  -- Receipts: nur der Crate-Preis zaehlt
  -- Kaufpreise aus dem AH (was du schon hast, zaehlt hier nicht als gratis)
  local p = PriceByID(GENERIC_CRATE)
  if p then take("receipt", p / RECEIPT_REP) end
  for _, c in ipairs(CRATES) do
    p = PriceByID(c[1])
    if p then take("receipt", p / RECEIPT_REP) end
  end
  -- Writs: alle Stufen und Zonen
  local f = Filter()
  local saved = { J = f.J, E = f.E, A = f.A, zone = f.zone }
  f.J, f.E, f.A, f.zone = true, true, true, nil
  local ok, rows = pcall(WF.Compute, WF, true)
  f.J, f.E, f.A, f.zone = saved.J, saved.E, saved.A, saved.zone
  -- Jeder Writ zaehlt nur einmal am Tag: Liste der einzelnen Angebote, guenstigste zuerst
  local offers = { J = {}, E = {}, A = {}, all = {} }
  if ok and rows then
    for _, r in ipairs(rows) do
      if not r.done then
        local o = { tier = r.tier, total = r.total, perRep = r.perRep, rep = REP[r.tier] }
        table.insert(offers[r.tier], o)
        table.insert(offers.all, o)
        if not r.haveWrit and not r.haveItem then take(r.tier, r.perRep) end
      end
    end
  end
  for _, key in ipairs({ "J", "E", "A" }) do table.sort(offers[key], function(a, b) return a.total < b.total end) end
  table.sort(offers.all, function(a, b) return a.perRep < b.perRep end)
  best.offers = offers
  return best
end

local HELP_TEXT = table.concat({
  "|cffffd100General|r",
  "Open the auction house and click 'Scan AH'. One scan gives prices for writs and crates. Blizzard only allows a full scan every 15 minutes.",
  "Prices are saved, so the lists also work away from the auction house. Without a scan, Auctionator prices are used if available.",
  "A full scan is a snapshot: listings bought since then still show up, so cheap outliers can be gone. Every AH search updates the prices of what it finds (WritFinder's AH icons, Auctionator's shopping list, or the normal AH search), and an item that is sold out drops off. On the Shopping tab, 'Show in AH' searches everything left on your list at once, so you can buy it right there, and updates those prices. Prices older than 30 minutes give way to today's Auctionator price, and the row tooltip shows how old each price is.",
  "'Hide filters' folds the filter rows away; the filters stay active. The gear button at the top right opens these settings and this help; click it again to go back.",
  "Minimap button: left-click opens or closes the window, right-click opens the shopping list. Drag it around the minimap to move it.",
  "Commands: /writs (window), /writs scan, /writs map (map icons on/off), /writs minimap (show/hide the minimap button), /writs reset (clear prices).",
  " ",
  "|cffffd100Writs tab|r",
  "Lists Craftsman's Writs sorted by gold per reputation: writ price plus the price of the requested item.",
  "Journeyman writs give 75 rep, Expert 125, Artisan 200. Each order only counts once per day.",
  "Anything you already have (writ or item) counts as 0 gold. 'also without item on AH' shows writs whose item you would have to craft.",
  "The clock at the top of the Writs and Shopping tabs counts down to the daily reset. After it, writs you turned in today give rep again and the list updates by itself.",
  "'Use my crafting': open your profession window once so WritFinder learns your recipes (per character). Then it compares the AH price of each requested item with the cost of crafting it and uses whichever is cheaper. Crafted items show your profession icon in the item column; the row tooltip lists the materials. Materials in your bags count as free, materials you can craft yourself (for example bars from ore) are priced by their cheapest way, and vendor materials use the price WritFinder or Auctionator saw at a vendor. Items you can craft but nobody sells on the AH now appear in the list too.",
  "Each row has three icons on the right: the map icon shows the turn-in on the world map and minimap (click again to hide it), the writ icon searches the writ on the AH, and the item icon searches the requested item on the AH. The AH icons only work while the auction house is open; otherwise they are grey.",
  "Only the selected writ is shown on the map, and only while this window is open. The map badge shows the writ's icon in a blue ring (red for hard turn-ins).",
  "A green check on the right means you turned that writ in today: it gives no rep until the daily reset, so it is dimmed and moved to the end. This is detected automatically; Ctrl-click a row to set or clear the check by hand.",
  "Right-click a row: marks the turn-in as hard (on the map: right-click menu). 'hide hard turn-ins' removes them from the list. Hard turn-ins get a red circle on the map.",
  "Turn-in locations: saved by you (whenever you talk to a writ customer), from Questie, approximate, or zone only (guide). The tooltip shows which.",
  " ",
  "|cffffd100Shopping tab (plan a route)|r",
  "Plan with the world map open (no auction house needed): turn on the 'Writs on map' switch at the top right to see every listed writ on the map. It stays on until you turn it off, even with this window closed.",
  "Button on the map: open the OpenMap menu, tab 'On the map', section 'WritFinder', and click the star next to 'Writs'. The button then sits on the map's edge next to OpenMap's other buttons: left-click turns the writs on the map on or off, right-click opens WritFinder.",
  "Badge colours: blue ring = normal, red ring = hard turn-in. The ring fills green clockwise from the top as writs there are turned in today (one of three = a third), fully green when all are done. Hovering a badge shows the total price (writ plus item) and a price rating with five bars: where that writ ranks by gold per rep among all writs on the AH right now (great, good, fair, increased, high price). The rating uses market prices: a writ or item you already carry does not make it look cheaper.",
  "Adding a writ to the shopping list from the map opens the shopping list.",
  "On the map, left-click a badge to put the writ on your shopping list (or take it off). Right-click a badge for a menu: shopping list, hard turn-in, turned in today, show in WritFinder and a TomTom waypoint. If one customer has several writs, pick the writ first. The menu lists each writ with its total price and a short price rating (Great, Good, Fair, Increased, High), the same scale as the bars in the hover tooltip.",
  "Add writs to your shopping list with the bag icon in a row, or with the badges on the map. Writs on the list get a gold background.",
  "To add several writs at once, press the mouse button on a bag icon, hold it and drag over the other bag icons. The first row decides: if it was not on the list, every row you drag over is added; if it was, they are all removed.",
  "The Shopping tab lists them in route order with what is still to buy. At the auction house, use the writ and item icons there to search.",
  "Anything an AH search from WritFinder does not find counts as sold out. If a writ on your list loses its item (or the writ itself is gone), a short popup tells you, and after OK that writ is taken off the shopping list and the route. 'Show in AH' then searches the rest again, so the other half doesn't show up in the AH list.",
  "On the map, listed writs show a bag on their badge until you have both the writ and the item, then a green check. A yellow line links them in a short route starting near you, with numbers for the order.",
  "'Buy list' (auction house open) checks every writ and item on your list and shows them in a popup: writ on the left, item on the right, with the total. Combos where one half is sold out are skipped and taken off the list. After 'Buy', every purchase needs one click (Blizzard does not allow more), commodities two: buy, then confirm. The item is bought before its writ, so you never end up with a writ whose item is gone. If a price went up, you are asked first. You can bind a key to 'Buy next' under Key Bindings > AddOns > WritFinder. Bought things go to your mailbox and count as 'have' right away.",
  "The route and its badges stay on the map even when this window is closed ('Route on map'). Turned-in writs leave the list automatically.",
  " ",
  "|cffffd100Crates tab|r",
  "Turning in: if you talk to the crate quartermaster (Dokimi for the Horde) with two or more sealed crates in your bags, WritFinder asks whether to turn them all in. Say yes and it accepts and completes the crate quests one after another, then posts a short summary in the chat: crates turned in, Merchant's Favor, reputation, money and items. Hold off by answering no; you can switch the question off in the settings.",
  "Lists Waylaid Crates sorted by gold per Merchant's Favor: crate price plus the cheapest bundle that fills it.",
  "You only need one bundle. What you have in your bags or bank is already subtracted. The bugged 40 Linen Cloth bundle is skipped.",
  "Favor: gathered goods 5 / 10 / 15 / 20, crafted goods 10 / 20 / 30 / 40 (Apprentice to Artisan). A '?' means the Artisan value is expected, not confirmed.",
  "Filled crates give Favor and a little silver, but no reputation. Your very first crate gives a one-time Shipping Label quest: +50 Favor, +2000 rep.",
  "'also crates not on AH' shows what filling a crate would cost, for example one you looted yourself.",
  "'sort by crate price only' is for Forged Delivery Receipts: put one on an EMPTY crate and turn it in for +50 rep (no Favor). Only the crate price counts then, and the unlabeled Waylaid Crate is included. Each receipt also costs 15 Merchant's Favor; that is not included in this list.",
  "With the auction house open: click the Crate column to search the crate, the Bundle column to search the cheapest bundle, Shift-click the Bundle column to search all bundles.",
  "Turn-in: Dokimi near The Crossroads (Horde) or Marcy Baker in Three Corners (Alliance).",
  " ",
  "|cffffd100Rep tab|r",
  "Reads your reputation with your supply faction and shows how many receipts or writs you need for the next two tiers.",
  "Each writ order only counts once per day, so the writ rows add up the cheapest different writs of that tier on the AH. If there aren't enough today, it says how many are available ('only 5 today') and what those cost.",
  "Receipt estimates use the cheapest crate price for every receipt.",
  "'Cheapest mix today' first takes every writ that is cheaper per rep than a receipt (each once), then fills the rest with receipts. Art. = Artisan, Exp. = Expert, Jour. = Journeyman, rcpt. = receipts.",
  "Forged Delivery Receipts also show their Favor cost (15 Merchant's Favor each). Your current Favor and how many receipts it buys are shown next to 'Clear'.",
  "If your reputation can't be read, type the missing rep into 'Missing rep (manual)'.",
  "Tier limits used: Friendly 6000, Honored 12000, Revered 21000 (as in Classic).",
  " ",
  "|cffffd100Customization|r",
  "The sliders above change the size of the map and minimap icons, the window size, and how thick and visible the route line is. Each goes from 0 to 10 and snaps to whole steps; 5 is the default (route opacity: 9). Mouse wheel works too. 'Reset look' puts everything back.",
}, "\n")

function WF:CreateHelpPanel(hp)
  -- Einstellungen
  local head = NewLabel(hp, "GameFontNormalLarge", "Settings")
  head:SetPoint("TOPLEFT", 18, -10)
  hp.checks = {}
  local items = {
    { "Minimap button", function() return not (WritFinderDB.minimap and WritFinderDB.minimap.hide) end,
      function(on) if (not (WritFinderDB.minimap and WritFinderDB.minimap.hide)) ~= on then WF:ToggleMinimap() end end },
    { "Show the selected writ on the map", function() return WritFinderDB.mapPins end,
      function(on) WritFinderDB.mapPins = on; WF:UpdatePins() end },
    { "Shopping route on the map (also with the window closed)", function() return WritFinderDB.shopRoute end,
      function(on) WritFinderDB.shopRoute = on; WF:UpdatePins() end },
    { "Hide hard turn-ins", function() return Filter().hideHard end,
      function(on) Filter().hideHard = on end },
    { "Fold filter rows away", function() return WritFinderDB.filtersCollapsed end,
      function(on) WritFinderDB.filtersCollapsed = on; WF:ApplyFilterCollapse() end },
    { "Offer to turn in all sealed crates at once", function() return WritFinderDB.crateAsk ~= false end,
      function(on) WritFinderDB.crateAsk = on end },
  }
  for i, it in ipairs(items) do
    local cb = NewCheck(hp, it[1], it[2](), function(on)
      it[3](on)
      local OM = _G.OpenMapAPI
      if OM and OM.RefreshMenuToggles then pcall(OM.RefreshMenuToggles) end
    end)
    local col = (i - 1) % 2
    local row = math.floor((i - 1) / 2)
    cb:SetPoint("TOPLEFT", 14 + col * 410, -34 - row * 24)
    cb.get = it[2]
    hp.checks[#hp.checks + 1] = cb
  end
  local resetBtn = CreateFrame("Button", nil, hp, "UIPanelButtonTemplate")
  resetBtn:SetSize(150, 22)
  resetBtn:SetPoint("TOPLEFT", 18, -112)
  resetBtn:SetText("Clear saved prices")
  resetBtn:SetScript("OnClick", function()
    WritFinderDB.prices = {}
    WritFinderDB.scanTime = nil
    Print("Saved prices cleared.")
    WF:Refresh()
  end)
  local hardBtn = CreateFrame("Button", nil, hp, "UIPanelButtonTemplate")
  hardBtn:SetSize(150, 22)
  hardBtn:SetPoint("LEFT", resetBtn, "RIGHT", 8, 0)
  hardBtn:SetText("Clear hard marks")
  hardBtn:SetScript("OnClick", function()
    wipe(WritFinderDB.hard)
    Print("All hard marks cleared.")
    WF:Refresh()
    WF:UpdatePins()
  end)

  -- Darstellung
  local chead = NewLabel(hp, "GameFontNormal", "Customization")
  chead:SetPoint("TOPLEFT", 18, -146)
  local function ApplyScale()
    local v = Look("uiScale")
    if frame then frame:SetScale(v) end
    local bf = _G.WritFinderBuyFrame
    if bf then bf:SetScale(v) end
  end
  local sliders = {
    { "World map icon size", "worldPin", function() WF:UpdatePins() end },
    { "Minimap icon size", "miniPin", function() WF:UpdatePins() end },
    { "Window size", "uiScale", function(dragging) if not dragging then ApplyScale() end end },
    { "Route line width", "routeWidth", function() WF:DrawRoute() end },
    { "Route opacity", "routeAlpha", function() WF:DrawRoute() end },
  }
  hp.sliders = {}
  for i, it in ipairs(sliders) do
    local key, apply = it[2], it[3]
    local s = NewSlider(hp, it[1], LookLevel(key), function(n, dragging)
      WritFinderDB.style[key] = n
      apply(dragging)
    end)
    local col = (i - 1) % 3
    local row = math.floor((i - 1) / 3)
    s:SetPoint("TOPLEFT", 22 + col * 280, -176 - row * 46)
    s.key = key
    hp.sliders[#hp.sliders + 1] = s
  end
  local lookBtn = CreateFrame("Button", nil, hp, "UIPanelButtonTemplate")
  lookBtn:SetSize(120, 22)
  lookBtn:SetPoint("TOPLEFT", 22 + 2 * 280, -218)
  lookBtn:SetText("Reset look")
  lookBtn:SetScript("OnClick", function()
    wipe(WritFinderDB.style)
    for _, s in ipairs(hp.sliders) do s:SetValue(LOOK[s.key].def) end
    ApplyScale()
    WF:UpdatePins()
  end)

  local sep = hp:CreateTexture(nil, "ARTWORK")
  sep:SetColorTexture(1, 0.82, 0, 0.25)
  sep:SetPoint("TOPLEFT", 14, -262)
  sep:SetPoint("TOPRIGHT", -14, -262)
  sep:SetHeight(1)
  local hhead = NewLabel(hp, "GameFontNormalLarge", "Help")
  hhead:SetPoint("TOPLEFT", 18, -270)

  -- Hilfe
  local sf = CreateFrame("ScrollFrame", "WritFinderHelpScroll", hp, "UIPanelScrollFrameTemplate")
  sf:SetPoint("TOPLEFT", 16, -294)
  sf:SetPoint("BOTTOMRIGHT", -34, 16)
  local content = CreateFrame("Frame", nil, sf)
  content:SetSize(790, 10)
  sf:SetScrollChild(content)
  local fs = NewLabel(content, "GameFontHighlight")
  fs:SetPoint("TOPLEFT", 4, -4)
  fs:SetWidth(780)
  fs:SetJustifyH("LEFT")
  fs:SetJustifyV("TOP")
  if fs.SetSpacing then fs:SetSpacing(3) end
  fs:SetText(HELP_TEXT)
  content:SetHeight((fs:GetStringHeight() or 600) + 20)
  hp.text = fs
end

function WF:CreateRepPanel(rp)
  rp.title = NewLabel(rp, "GameFontNormalLarge")
  rp.title:SetPoint("TOPLEFT", 20, -14)

  rp.standing = NewLabel(rp, "GameFontHighlight")
  rp.standing:SetPoint("TOPLEFT", 20, -40)

  -- Rahmen wie bei den Rufbalken im Spiel: dunkler Hintergrund, abgerundeter Rand
  local holder = CreateFrame("Frame", nil, rp, BackdropTemplateMixin and "BackdropTemplate" or nil)
  holder:SetSize(528, 26)
  holder:SetPoint("TOPLEFT", 16, -58)
  if holder.SetBackdrop then
    holder:SetBackdrop({
      bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 16, edgeSize = 14,
      insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    holder:SetBackdropColor(0.06, 0.06, 0.06, 0.95)
    holder:SetBackdropBorderColor(0.75, 0.75, 0.75, 1)
  end
  local bar = CreateFrame("StatusBar", nil, holder)
  bar:SetPoint("TOPLEFT", 4, -4)
  bar:SetPoint("BOTTOMRIGHT", -4, 4)
  bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  bar:SetMinMaxValues(0, 1)
  bar:SetValue(0)
  local bbg = bar:CreateTexture(nil, "BACKGROUND")
  bbg:SetAllPoints()
  bbg:SetColorTexture(0.15, 0.15, 0.15, 1)   -- der leere Teil ist sichtbar
  bar.text = NewLabel(bar, "GameFontHighlightSmall")
  bar.text:SetPoint("CENTER")
  if bar.text.SetShadowOffset then bar.text:SetShadowOffset(1, -1) end
  rp.bar = bar

  local calc = CreateFrame("Button", nil, rp, "UIPanelButtonTemplate")
  calc:SetSize(140, 24)
  calc:SetPoint("LEFT", holder, "RIGHT", 12, 0)
  calc:SetText("Calculate")
  calc:SetScript("OnClick", function() WF:RefreshRep(true) end)

  local ml = NewLabel(rp, "GameFontNormalSmall", "Missing rep (manual):")
  ml:SetPoint("TOPLEFT", 20, -96)
  local eb = CreateFrame("EditBox", nil, rp, "InputBoxTemplate")
  eb:SetSize(80, 20)
  eb:SetPoint("LEFT", ml, "RIGHT", 12, 0)
  eb:SetAutoFocus(false)
  if eb.SetNumeric then eb:SetNumeric(true) end
  eb:SetScript("OnEnterPressed", function(self) self:ClearFocus(); WF:RefreshRep(true) end)
  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  rp.manual = eb
  local clr = CreateFrame("Button", nil, rp, "UIPanelButtonTemplate")
  clr:SetSize(60, 20)
  clr:SetPoint("LEFT", eb, "RIGHT", 8, 0)
  clr:SetText("Clear")
  clr:SetScript("OnClick", function() eb:SetText(""); WF:RefreshRep(true) end)

  rp.favor = NewLabel(rp, "GameFontHighlightSmall")
  rp.favor:SetPoint("LEFT", clr, "RIGHT", 24, 0)

  -- Tabelle
  local header = CreateFrame("Frame", nil, rp)
  header:SetSize(LIST_W, 20)
  header:SetPoint("TOPLEFT", 14, -128)
  SetFlatBg(header, 1, 0.82, 0, 0.12)
  rp.cols = {
    { x = 6,   w = 240 },
    { x = 250, w = 64 },
    { x = 318, w = 244 },
    { x = 566, w = 244 },
  }
  rp.head = {}
  for i, c in ipairs(rp.cols) do
    local fs = NewLabel(header, "GameFontNormalSmall")
    fs:SetPoint("LEFT", c.x, 0)
    fs:SetWidth(c.w)
    fs:SetJustifyH("LEFT")
    rp.head[i] = fs
  end
  rp.head[1]:SetText("Method")
  rp.head[2]:SetText("Rep each")

  rp.lines = {}
  for i = 1, #REP_METHODS + 1 do
    local row = CreateFrame("Frame", nil, rp)
    row:SetSize(LIST_W, 24)
    row:SetPoint("TOPLEFT", 14, -148 - (i - 1) * 24)
    SetFlatBg(row, 1, 1, 1, (i % 2 == 0) and 0.05 or 0)
    row.cells = {}
    for j, c in ipairs(rp.cols) do
      local fs = NewLabel(row, "GameFontHighlight")
      fs:SetPoint("LEFT", c.x, 0)
      fs:SetWidth(c.w)
      fs:SetJustifyH("LEFT")
      if fs.SetWordWrap then fs:SetWordWrap(false) end
      row.cells[j] = fs
    end
    rp.lines[i] = row
  end

end

-- Writs: die n guenstigsten verschiedenen Angebote dieser Stufe (jedes nur einmal am Tag)
local function WritCountText(rem, each, list)
  if not rem or rem <= 0 then return "|cff00ff00done|r" end
  local n = math.ceil(rem / each)
  local txt = "|cffffffff" .. n .. "x|r"
  local avail = list and #list or 0
  if avail == 0 then return txt .. "  |cff888888(none on AH)|r" end
  local sum = 0
  for i = 1, math.min(n, avail) do sum = sum + list[i].total end
  if n <= avail then
    return txt .. "  |cff999999(~" .. Money(sum) .. ")|r"
  end
  return txt .. "  |cffff8080(only " .. avail .. " today, ~" .. Money(sum) .. ")|r"
end

-- Guenstigste Mischung heute: Writs, die pro Rep billiger als ein Receipt sind (je einmal), Rest mit Receipts
local function MixText(rem, cheap)
  if not rem or rem <= 0 then return "|cff00ff00done|r" end
  local offers = cheap.offers and cheap.offers.all or {}
  local rUnit = cheap.receipt and (cheap.receipt * RECEIPT_REP) or nil
  local left, cost, counts = rem, 0, { J = 0, E = 0, A = 0 }
  for _, o in ipairs(offers) do
    if left <= 0 then break end
    if cheap.receipt and o.perRep >= cheap.receipt then break end
    counts[o.tier] = counts[o.tier] + 1
    cost = cost + o.total
    left = left - o.rep
  end
  local receipts = 0
  if left > 0 and rUnit then
    receipts = math.ceil(left / RECEIPT_REP)
    cost = cost + receipts * rUnit
    left = 0
  end
  local parts = {}
  if counts.A > 0 then parts[#parts + 1] = TIER_COLOR.A .. counts.A .. " Art.|r" end
  if counts.E > 0 then parts[#parts + 1] = TIER_COLOR.E .. counts.E .. " Exp.|r" end
  if counts.J > 0 then parts[#parts + 1] = TIER_COLOR.J .. counts.J .. " Jour.|r" end
  if receipts > 0 then parts[#parts + 1] = "|cffffd100" .. receipts .. " rcpt.|r" end
  if #parts == 0 then return "|cff888888no offers on AH|r" end
  local txt = table.concat(parts, " + ") .. "  |cff999999(~" .. Money(cost)
  if receipts > 0 then txt = txt .. " + " .. (receipts * 15) .. " Favor" end
  txt = txt .. ")|r"
  if left > 0 then txt = txt .. " |cffff8080+" .. left .. " rep later|r" end
  return txt
end

local function CountText(rem, each, perRep, favorEach)
  if not rem or rem <= 0 then return "|cff00ff00done|r" end
  local n = math.ceil(rem / each)
  local txt = "|cffffffff" .. n .. "x|r"
  local parts = {}
  if perRep then parts[#parts + 1] = "~" .. Money(perRep * rem) end
  if favorEach then parts[#parts + 1] = "|cffffd100" .. (n * favorEach) .. " Favor|r" end
  if #parts > 0 then txt = txt .. "  |cff999999(" .. table.concat(parts, " + ") .. ")|r" end
  return txt
end

-- Aktueller Merchant's Favor (Waehrung), oder nil
local function GetFavor()
  if C_CurrencyInfo and C_CurrencyInfo.GetCurrencyListSize and C_CurrencyInfo.GetCurrencyListInfo then
    for i = 1, C_CurrencyInfo.GetCurrencyListSize() do
      local ok, info = pcall(C_CurrencyInfo.GetCurrencyListInfo, i)
      if ok and info and info.name == "Merchant's Favor" then return info.quantity end
    end
  end
  if GetCurrencyListSize and GetCurrencyListInfo then
    for i = 1, GetCurrencyListSize() do
      local ok, name, _, _, _, _, count = pcall(GetCurrencyListInfo, i)
      if ok and name == "Merchant's Favor" then return count end
    end
  end
end

function WF:RefreshRep(fromButton)
  local rp = frame.rp
  local name, total = ReadRep()
  rp.title:SetText(name or "Supply faction")

  local manual = tonumber(rp.manual:GetText() or "")
  local idx, cur, nextSt, afterSt
  if total then
    idx = StandingIndex(total)
    cur = STANDINGS[idx]
    nextSt = STANDINGS[idx + 1]
    afterSt = STANDINGS[idx + 2]
  end

  local remNext, remAfter
  if manual and manual > 0 then
    remNext = manual
    if nextSt and afterSt then remAfter = manual + (afterSt.min - nextSt.min) end
  elseif total and nextSt then
    remNext = nextSt.min - total
    if afterSt then remAfter = afterSt.min - total end
  end

  -- Kopfzeile, Balken
  if total and cur then
    local upper = nextSt and nextSt.min or (cur.min + 999)
    local size = upper - cur.min
    local inTier = math.min(total - cur.min, size)
    rp.standing:SetText(cur.color .. cur.name .. "|r   " .. inTier .. " / " .. size ..
      (nextSt and ("   |cffffffff" .. (nextSt.min - total) .. " to " .. nextSt.name .. "|r") or ""))
    rp.bar:SetMinMaxValues(0, size)
    rp.bar:SetValue(inTier)
    rp.bar:SetStatusBarColor(cur.rgb[1], cur.rgb[2], cur.rgb[3])
    rp.bar.text:SetText(inTier .. " / " .. size .. "  (" .. math.floor(inTier / size * 100 + 0.5) .. "%)")
  else
    rp.standing:SetText("|cffff8080Could not read your reputation. Enter the missing rep above.|r")
    rp.bar:SetMinMaxValues(0, 1)
    rp.bar:SetValue(0)
    rp.bar.text:SetText("")
  end

  rp.head[3]:SetText(nextSt and ("to " .. nextSt.name .. (remNext and (" (" .. remNext .. ")") or "")) or (manual and ("next tier (" .. manual .. ")") or "next tier"))
  rp.head[4]:SetText(afterSt and ("to " .. afterSt.name .. (remAfter and (" (" .. remAfter .. ")") or "")) or "tier after")

  local cheap = WF:CheapestPerRep()
  for i, m in ipairs(REP_METHODS) do
    local cells = rp.lines[i].cells
    local color = (m.key == "receipt") and "|cffffd100" or TIER_COLOR[m.key]
    cells[1]:SetText(color .. m.label .. "|r")
    cells[2]:SetText("+" .. m.rep)
    if m.key == "receipt" then
      cells[3]:SetText(remNext and CountText(remNext, m.rep, cheap[m.key], m.favor) or "|cff888888-|r")
      cells[4]:SetText(remAfter and CountText(remAfter, m.rep, cheap[m.key], m.favor) or "|cff888888-|r")
    else
      local list = cheap.offers and cheap.offers[m.key]
      cells[3]:SetText(remNext and WritCountText(remNext, m.rep, list) or "|cff888888-|r")
      cells[4]:SetText(remAfter and WritCountText(remAfter, m.rep, list) or "|cff888888-|r")
    end
  end
  local mix = rp.lines[#REP_METHODS + 1].cells
  mix[1]:SetText("|cff00ff00Cheapest mix today|r")
  mix[2]:SetText("")
  mix[3]:SetText(remNext and MixText(remNext, cheap) or "|cff888888-|r")
  mix[4]:SetText(remAfter and MixText(remAfter, cheap) or "|cff888888-|r")

  local favor = GetFavor()
  if favor then
    rp.favor:SetText("|cffffd100Merchant's Favor:|r " .. favor .. "   |cff999999(enough for " ..
      math.floor(favor / REP_METHODS[1].favor) .. " receipts = " .. math.floor(favor / REP_METHODS[1].favor) * REP_METHODS[1].rep .. " rep)|r")
  else
    rp.favor:SetText("")
  end

  WF:SetStatus(fromButton and "Reputation recalculated." or "Rep calculator")
end

------------------------------------------------------------------------
-- Shopping-Tab
------------------------------------------------------------------------
local SCOLS = {
  { key = "idx",    title = "#",              x = 6,   w = 22 },
  { key = "tier",   title = "Tier",           x = 30,  w = 70 },
  { key = "target", title = "Requested item", x = 102, w = 176 },
  { key = "writ",   title = "Writ",           x = 280, w = 80 },
  { key = "item",   title = "Item",           x = 362, w = 92 },
  { key = "status", title = "Status",         x = 456, w = 90 },
  { key = "zone",   title = "Turn-in",        x = 548, w = 148 },
  { key = "actions", title = "Map AH  Del",   x = 700, w = 100 },
}

function WF:ShopRows()
  local list = {}
  for id in pairs(WritFinderDB.shop) do
    local target = TargetName(id)
    local tier = TierOf(id)
    if target and tier then
      local qty = QTY[id] or 1
      local haveWrit = Count(id) > 0
      local itemID = IDByName(target)
      local haveItem = itemID and Count(itemID) >= qty
      local k = KNOWN[id]
      local loc = Loc(id)
      list[#list + 1] = {
        id = id, tier = tier, target = target, qty = qty,
        haveWrit = haveWrit, haveItem = haveItem,
        writPrice = haveWrit and 0 or PriceByID(id),
        itemPrice = haveItem and 0 or (itemID and ItemUnitPrice(itemID, qty)),
        itemID = itemID, prof = k and k[2] or "?", loc = loc, zone = loc.zone,
        hard = IsHard(id), done = IsDoneToday(id), shop = true,
        bought = haveWrit and haveItem,
        order = WF.routeOrder and WF.routeOrder[id],
      }
    end
  end
  table.sort(list, function(a, b)
    if a.done ~= b.done then return not a.done end
    local ao, bo = a.order or 999, b.order or 999
    if ao ~= bo then return ao < bo end
    return a.target < b.target
  end)
  return list
end

local function CreateShopRow(parent, index)
  local row = CreateFrame("Button", nil, parent)
  row:SetSize(LIST_W, ROW_H + 2)
  row:SetPoint("TOPLEFT", 0, -(index - 1) * (ROW_H + 2))
  row:RegisterForClicks("RightButtonUp")
  row.bg = SetFlatBg(row, 1, 1, 1, (index % 2 == 0) and 0.05 or 0)
  local hl = row:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.12)
  row.cols = {}
  for _, c in ipairs(SCOLS) do
    local fs = NewLabel(row, "GameFontHighlightSmall")
    fs:SetPoint("LEFT", c.x, 0)
    fs:SetWidth(c.w)
    fs:SetJustifyH("LEFT")
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    row.cols[c.key] = fs
  end
  local function Btn(xOff, tip, onClick)
    local b = CreateFrame("Button", nil, row)
    b:SetSize(16, 16)
    b:SetPoint("LEFT", xOff, 0)
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints()
    local bhl = b:CreateTexture(nil, "HIGHLIGHT")
    bhl:SetAllPoints()
    bhl:SetColorTexture(1, 1, 1, 0.3)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(tip(self:GetParent().data), 1, 1, 1)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self) local r = self:GetParent().data; if r then onClick(r) end end)
    return b
  end
  row.btnMap = Btn(700, function(r) return (r and WF.focusID == r.id) and "Hide on map" or "Show on map" end, function(r)
    if WF.focusID == r.id then WF.focusID = nil; WF:UpdatePins() else WF:ShowOnMap(r) end
    WF:Refresh()
  end)
  row.btnWrit = Btn(722, function() return "Search writ on AH" end, function(r)
    if not WF.ahOpen then Print("Open the auction house first.") return end
    WF:SearchAH({ WritItemName(r) })
  end)
  row.btnItem = Btn(744, function() return "Search item on AH" end, function(r)
    if not WF.ahOpen then Print("Open the auction house first.") return end
    WF:SearchAH({ r.target })
  end)
  row.btnDel = Btn(772, function() return "Remove from shopping list" end, function(r)
    WF:SetShop(r.id, nil)
    WF:UpdatePins()
    WF:Refresh()
  end)
  row:SetScript("OnEnter", ShowRowTooltip)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row:SetScript("OnClick", function(self, button)
    local r = self.data
    if r and button == "RightButton" then
      SetHard(r.id, not IsHard(r.id))
      WF:Refresh()
      WF:UpdatePins()
    end
  end)
  return row
end

local function FillShopRow(row, r)
  row.data = r
  local c = row.cols
  c.idx:SetText(r.order and ("|cffffd100" .. r.order .. "|r") or "|cff888888-|r")
  c.tier:SetText(TIER_COLOR[r.tier] .. TIER_NAME[r.tier] .. "|r")
  c.target:SetText((r.hard and "|cffff6060" or "|cffffffff") .. r.target .. "|r")
  if r.haveWrit then c.writ:SetText("|cff00ff00have|r")
  elseif r.writPrice then c.writ:SetText(Money(r.writPrice))
  else c.writ:SetText("|cffff6060not on AH|r") end
  if r.haveItem then c.item:SetText("|cff00ff00have|r")
  elseif r.itemPrice then c.item:SetText(Money(r.itemPrice) .. (r.qty > 1 and (" x" .. r.qty) or ""))
  else c.item:SetText("|cffff6060not on AH|r") end
  local st
  if r.done then st = "|cff888888turned in|r"
  elseif r.bought then st = "|cff00ff00ready|r"
  -- eins von beiden ist weg: das andere besser nicht kaufen
  elseif not r.haveItem and not r.itemPrice then
    st = r.haveWrit and "|cffff6060item missing|r" or "|cffff6060don't buy writ|r"
  elseif not r.haveWrit and not r.writPrice then
    st = r.haveItem and "|cffff6060writ missing|r" or "|cffff6060don't buy item|r"
  elseif not r.haveWrit and not r.haveItem then st = "|cffffd100buy both|r"
  elseif not r.haveWrit then st = "|cffffd100buy writ|r"
  else st = "|cffffd100buy item|r" end
  c.status:SetText(st)
  local loc = r.loc
  c.zone:SetText((loc.subzone and loc.subzone ~= loc.zone) and loc.subzone or (loc.zone or UNKNOWN_ZONE))
  local hasLoc = loc.mapID and loc.x
  row.btnMap.tex:SetTexture(ICON_MAP)
  row.btnMap.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  row.btnMap.tex:SetDesaturated(not hasLoc)
  row.btnMap:SetAlpha(hasLoc and 1 or 0.5)
  row.btnWrit.tex:SetTexture(ItemIcon(r.id) or ICON_SCROLL)
  row.btnWrit.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  row.btnWrit.tex:SetDesaturated(not WF.ahOpen or r.haveWrit)
  row.btnWrit:SetAlpha((WF.ahOpen and not r.haveWrit) and 1 or 0.5)
  row.btnItem.tex:SetTexture(ItemIcon(r.itemID) or ICON_UNKNOWN)
  row.btnItem.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  row.btnItem.tex:SetDesaturated(not WF.ahOpen or r.haveItem)
  row.btnItem:SetAlpha((WF.ahOpen and not r.haveItem) and 1 or 0.5)
  row.btnDel.tex:SetTexture("Interface\\RaidFrame\\ReadyCheck-NotReady")
  local dim = r.done and 0.45 or 1
  for _, fs in pairs(row.cols) do fs:SetAlpha(dim) end
end

function WF:CreateShopPanel(sp)
  sp.summary = NewLabel(sp, "GameFontHighlight")
  sp.summary:SetPoint("TOPLEFT", 16, -12)

  local clear = CreateFrame("Button", nil, sp, "UIPanelButtonTemplate")
  clear:SetSize(100, 22)
  clear:SetPoint("TOPRIGHT", -16, -8)
  clear:SetText("Clear list")
  clear:SetScript("OnClick", function()
    wipe(WritFinderDB.shop)
    WF:UpdatePins()
    WF:Refresh()
  end)

  local upd = CreateFrame("Button", nil, sp, "UIPanelButtonTemplate")
  upd:SetSize(110, 22)
  upd:SetPoint("RIGHT", clear, "LEFT", -6, 0)
  upd:SetText("Show in AH")
  upd:SetScript("OnClick", function() WF:RefreshShopPrices() end)
  sp.updBtn = upd

  local buy = CreateFrame("Button", nil, sp, "UIPanelButtonTemplate")
  buy:SetSize(90, 22)
  buy:SetPoint("RIGHT", upd, "LEFT", -6, 0)
  buy:SetText("Buy list")
  buy:SetScript("OnClick", function() WF:StartAutoBuy() end)
  buy:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Buy list", 1, 1, 1)
    GameTooltip:AddLine("Checks every writ and item on the AH and shows what it would cost. Writs whose item (or the writ itself) is sold out are skipped. Then one click per purchase.", nil, nil, nil, true)
    GameTooltip:Show()
  end)
  buy:SetScript("OnLeave", function() GameTooltip:Hide() end)
  sp.buyBtn = buy

  local routeCb = NewCheck(sp, "Route on map", WritFinderDB.shopRoute, function(on)
    WritFinderDB.shopRoute = on
    WF:UpdatePins()
  end)
  routeCb:SetPoint("RIGHT", buy, "LEFT", -110, 0)
  sp.routeCb = routeCb

  local h = MakeHeader(sp, SCOLS)
  h:SetPoint("TOPLEFT", 14, -38)
  sp.list = MakeList(sp, "WritFinderShopScroll")
  sp.list.sf:ClearAllPoints()
  sp.list.sf:SetPoint("TOPLEFT", 14, -58)
  sp.list.sf:SetPoint("BOTTOMRIGHT", -34, 40)
end

function WF:RefreshShop()
  local sp = frame.sp
  sp.routeCb:SetChecked(WritFinderDB.shopRoute and true or false)
  sp.updBtn:SetEnabled(WF.ahOpen and true or false)
  sp.buyBtn:SetEnabled(WF.ahOpen and true or false)
  local data = WF:ShopRows()
  local list = sp.list
  for i, r in ipairs(data) do
    local row = list.rows[i]
    if not row then
      row = CreateShopRow(list.content, i)
      list.rows[i] = row
    end
    FillShopRow(row, r)
    row:Show()
  end
  for i = #data + 1, #list.rows do list.rows[i]:Hide(); list.rows[i].data = nil end
  list.content:SetHeight(math.max(10, #data * (ROW_H + 2)))

  local open, ready, cost, unknown, rep, stale = 0, 0, 0, false, 0, false
  for _, r in ipairs(data) do
    if not r.done then
      if not r.haveWrit and select(2, PriceAgeText(r.id)) then stale = true end
      local iid = not r.haveItem and IDByName(r.target)
      if iid and select(2, PriceAgeText(iid)) then stale = true end
      open = open + 1
      rep = rep + REP[r.tier]
      if r.bought then ready = ready + 1 end
      if not r.haveWrit then if r.writPrice then cost = cost + r.writPrice else unknown = true end end
      if not r.haveItem then if r.itemPrice then cost = cost + r.itemPrice * r.qty else unknown = true end end
    end
  end
  if #data == 0 then
    sp.summary:SetText("Your shopping list is empty.")
    list.empty:SetText("Add writs with the bag icon in the Writs tab, or left-click a badge on the map in plan mode.")
    list.empty:Show()
  else
    sp.summary:SetText(open .. " writs   |cff00ff00" .. ready .. " ready|r   still to buy: " .. Money(cost) ..
      (unknown and " |cffff6060+ items not on AH|r" or "") .. "   rep: |cffffd100+" .. rep .. "|r")
    list.empty:Hide()
  end
  list.footer:SetText(stale and "|cffff9933Some prices are older than 30 minutes. Click 'Show in AH' at the auction house for current prices.|r" or "")
  WF:SetStatus("Shopping list")
end

function WF:UpdateShopTab()
  if not frame or not frame.tabs or not frame.tabs.shop then return end
  local n = 0
  for id in pairs(WritFinderDB.shop) do if not IsDoneToday(id) then n = n + 1 end end
  frame.tabs.shop:SetText(TabText("shop", n > 0 and (" (" .. n .. ")") or ""))
  -- Item-Icons koennen erst nach dem Laden kommen: Tabs auffrischen
  for _, key in ipairs({ "writs", "crates", "rep" }) do
    if frame.tabs[key] then frame.tabs[key]:SetText(TabText(key)) end
  end
  if WF.ldb then
    local ic = ItemIcon(ICON_WRIT_ITEM)
    if ic and WF.ldb.icon ~= ic then WF.ldb.icon = ic end
  end
end

------------------------------------------------------------------------
-- Minimap-Knopf (LibDataBroker + LibDBIcon)
------------------------------------------------------------------------
function WF:SetupMinimap()
  local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
  local DBIcon = LibStub and LibStub("LibDBIcon-1.0", true)
  if not (LDB and DBIcon) or WF.ldb then return end
  WritFinderDB.minimap = WritFinderDB.minimap or { hide = false }
  WF.ldb = LDB:NewDataObject("WritFinder", {
    type = "launcher",
    text = "WritFinder",
    icon = ItemIcon(ICON_WRIT_ITEM) or "Interface\\Icons\\INV_Scroll_03",
    OnClick = function(_, button)
      if button == "RightButton" then
        WF:Show()
        WF:SetTab("shop")
      else
        WF:Toggle()
      end
    end,
    OnTooltipShow = function(tt)
      tt:AddLine("WritFinder")
      local open, ready = 0, 0
      for id in pairs(WritFinderDB.shop) do
        if not IsDoneToday(id) then
          open = open + 1
          if WF:IsBought(id) then ready = ready + 1 end
        end
      end
      if open > 0 then
        tt:AddLine("Shopping list: " .. open .. " writs, |cff00ff00" .. ready .. " ready|r", 1, 1, 1)
      end
      tt:AddLine("Left-click: window   Right-click: shopping list", 0.6, 0.6, 0.6)
    end,
  })
  if WF.ldb then DBIcon:Register("WritFinder", WF.ldb, WritFinderDB.minimap) end
end

function WF:ToggleMinimap()
  local DBIcon = LibStub and LibStub("LibDBIcon-1.0", true)
  if not DBIcon then return end
  WritFinderDB.minimap.hide = not WritFinderDB.minimap.hide
  if WritFinderDB.minimap.hide then DBIcon:Hide("WritFinder") else DBIcon:Show("WritFinder") end
  Print("Minimap button " .. (WritFinderDB.minimap.hide and "hidden" or "shown") .. ".")
end

function WF:Refresh()
  if not frame or not frame:IsShown() then return end
  WF:UpdateShopTab()
  if frame.planSwitch then frame.planSwitch:Update() end
  if WritFinderDB.scanTime then
    frame.lastScan:SetText("Last scan: " .. date("%d.%m. %H:%M", WritFinderDB.scanTime))
  else
    frame.lastScan:SetText("No scan yet")
  end
  local tab = ActiveTab()
  if tab == "crates" then WF:RefreshCrates()
  elseif tab == "rep" then WF:RefreshRep()
  elseif tab == "help" then
    for _, cb in ipairs(frame.hp.checks or {}) do cb:SetChecked(cb.get() and true or false) end
    WF:SetStatus("Settings")
  elseif tab == "shop" then WF:RefreshShop()
  else WF:RefreshWrits() end
end

function WF:IsOpen()
  return frame and frame:IsShown() and true or false
end

function WF:Show()
  WF:CreateUI()
  frame:Show()
  WF:SetTab(ActiveTab())
end

function WF:Toggle()
  WF:CreateUI()
  if frame:IsShown() then frame:Hide() else WF:Show() end
end

function WF:PreloadCrateItems()
  RequestLoad(GENERIC_CRATE)
  for _, c in ipairs(CRATES) do
    RequestLoad(c[1])
    for _, b in ipairs(c[5]) do RequestLoad(b[1]) end
  end
end

------------------------------------------------------------------------
-- Live-Preise: jede AH-Suche (auch ueber Auctionator) aktualisiert die Preise
------------------------------------------------------------------------
function WF:SetLivePrice(id, unit)
  if not id then return end
  WritFinderDB.priceTime = WritFinderDB.priceTime or {}
  if unit and unit > 0 then
    WritFinderDB.prices[id] = unit
  else
    WritFinderDB.prices[id] = nil -- ausverkauft
  end
  WritFinderDB.priceTime[id] = time()
  WF.liveChanged = true
end

local liveBatch = {}
function WF:OnLiveResults(event, arg1)
  WF:NoteAHResult()
  local C = C_AuctionHouse
  if event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then
    if not (C and C.GetBrowseResults) then return end
    for _, r in ipairs(C.GetBrowseResults() or {}) do
      local id = r.itemKey and r.itemKey.itemID
      if id and r.minPrice and r.minPrice > 0 then WF:SetLivePrice(id, r.minPrice) end
    end
  elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" then
    local id = arg1
    if not (id and C and C.GetNumCommoditySearchResults) then return end
    local n = C.GetNumCommoditySearchResults(id) or 0
    local best
    for i = 1, math.min(n, 50) do
      local info = C.GetCommoditySearchResultInfo(id, i)
      if info and info.unitPrice and (not best or info.unitPrice < best) then best = info.unitPrice end
    end
    if best then WF:SetLivePrice(id, best)
    elseif n == 0 and C.HasFullCommoditySearchResults and C.HasFullCommoditySearchResults(id) then WF:SetLivePrice(id, nil) end
  elseif event == "ITEM_SEARCH_RESULTS_UPDATED" then
    local key = arg1
    if not (key and key.itemID and C and C.GetNumItemSearchResults) then return end
    local n = C.GetNumItemSearchResults(key) or 0
    local best
    for i = 1, math.min(n, 50) do
      local info = C.GetItemSearchResultInfo(key, i)
      local q = (info and info.quantity and info.quantity > 0) and info.quantity or 1
      local b = info and info.buyoutAmount
      if b and b > 0 and (not best or b / q < best) then best = b / q end
    end
    if best then WF:SetLivePrice(key.itemID, best)
    elseif n == 0 and C.HasFullItemSearchResults and C.HasFullItemSearchResults(key) then WF:SetLivePrice(key.itemID, nil) end
  elseif event == "AUCTION_ITEM_LIST_UPDATE" then
    -- Altes Auktionshaus: Seite fuer Seite, Minimum je Item ueber eine Suche hinweg
    if not (GetNumAuctionItems and GetAuctionItemInfo) then return end
    local now = GetTime and GetTime() or time()
    for i = 1, (GetNumAuctionItems("list") or 0) do
      local _, _, count, _, _, _, _, _, _, buyout, _, _, _, _, _, _, id = GetAuctionItemInfo("list", i)
      if id and buyout and buyout > 0 then
        local unit = buyout / math.max(1, count or 1)
        local b = liveBatch[id]
        if not b or now - b.t > 10 or unit < b.p then liveBatch[id] = { p = unit, t = now } end
        WF:SetLivePrice(id, liveBatch[id].p)
      end
    end
  end
  if WF.liveChanged then
    WF.liveChanged = false
    if not WF.liveRefreshQueued then
      WF.liveRefreshQueued = true
      C_Timer.After(0.5, function()
        WF.liveRefreshQueued = false
        WF:Refresh()
      end)
    end
  end
end

-- Alle offenen Writs und Items der Einkaufsliste im AH nachschauen
function WF:RefreshShopPrices()
  if not WF.ahOpen then Print("Open the auction house first.") return end
  local names, seen = {}, {}
  local function add(n) if n and n ~= "" and not seen[n] then seen[n] = true; names[#names + 1] = n end end
  for _, r in ipairs(WF:ShopRows()) do
    if not r.done then
      if not r.haveWrit then add(GetName(r.id)) end
      if not r.haveItem then add(r.target) end
    end
  end
  if #names == 0 then Print("Nothing left to buy.") return end
  WF:SearchAH(names, true)
end

------------------------------------------------------------------------
-- Ausverkauft erkennen: eine AH-Suche liefert fuer ausverkaufte Items einfach
-- nichts. Darum merken wir uns, was gesucht wurde, und werten aus, sobald ein
-- paar Sekunden keine Ergebnisse mehr kommen. Was dann nicht gesehen wurde, ist weg.
------------------------------------------------------------------------
local GONE_QUIET = 4     -- Sekunden ohne neue Ergebnisse = Suche fertig
local GONE_MAX = 60      -- spaetestens dann auswerten

-- fromShop = Suche kam von "Show in AH": nach dem Entfernen die Restliste neu suchen
function WF:StartGoneCheck(names, fromShop)
  local chk = WF.goneCheck
  if not chk then
    chk = { ids = {}, events = 0 }
    WF.goneCheck = chk
    chk.ticker = C_Timer.NewTicker(0.5, function() WF:TickGoneCheck() end)
  end
  local now = GetTime()
  chk.started, chk.last = now, now
  chk.fromShop = chk.fromShop or fromShop
  for _, n in ipairs(names) do
    local id = IDByName(n)
    if id then chk.ids[id] = { name = n, t0 = time() } end
  end
end

-- Jede Antwort des AH zaehlt als "Suche laeuft noch"
function WF:NoteAHResult()
  local chk = WF.goneCheck
  if chk then
    chk.events = chk.events + 1
    chk.last = GetTime()
  end
end

function WF:CancelGoneCheck()
  local chk = WF.goneCheck
  if chk and chk.ticker then chk.ticker:Cancel() end
  WF.goneCheck = nil
end

function WF:TickGoneCheck()
  local chk = WF.goneCheck
  if not chk then return end
  local now = GetTime()
  if now - chk.last < GONE_QUIET and now - chk.started < GONE_MAX then return end
  WF:CancelGoneCheck()
  -- ohne jede Antwort ist die Suche wohl gar nicht gelaufen: nichts als ausverkauft markieren
  if chk.events == 0 then return end
  local gone = {}
  local pt = WritFinderDB.priceTime or {}
  for id, e in pairs(chk.ids) do
    if not pt[id] or pt[id] < e.t0 then
      WF:SetLivePrice(id, nil)
      gone[id] = true
    end
  end
  WF.liveChanged = false
  if not next(gone) then return end

  -- Einkaufsliste: Writs, bei denen jetzt Writ oder Item fehlt (selbst herstellbar zaehlt nicht als fehlend)
  local ids, lines = {}, {}
  for _, r in ipairs(WF:ShopRows()) do
    if not r.done and not r.bought then
      local iid = IDByName(r.target)
      if not r.haveItem and not r.itemPrice and iid and gone[iid] then
        ids[#ids + 1] = r.id
        lines[#lines + 1] = r.target .. " |cff999999(item sold out)|r"
      elseif not r.haveWrit and not r.writPrice and gone[r.id] then
        ids[#ids + 1] = r.id
        lines[#lines + 1] = r.target .. " |cff999999(writ sold out)|r"
      end
    end
  end
  WF:Refresh()
  WF:UpdatePins()
  if #ids > 0 then WF:ShowGonePopup(ids, lines, chk.fromShop) end
end

-- Kurzes Popup: was weg ist, fliegt nach OK aus Einkaufsliste und Route
StaticPopupDialogs["WRITFINDER_GONE"] = {
  text = "%s",
  button1 = OKAY or "OK",
  OnAccept = function(_, data) WF:RemoveGone(data) end,
  OnCancel = function(_, data) WF:RemoveGone(data) end,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
  preferredIndex = 3,
}

function WF:ShowGonePopup(ids, lines, searchAgain)
  local text = "|cffff6060No longer on the AH:|r\n\n" .. table.concat(lines, "\n") ..
    "\n\nThese writs are removed from your shopping list and route."
  if PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then pcall(PlaySound, SOUNDKIT.RAID_WARNING) end
  StaticPopup_Show("WRITFINDER_GONE", text, nil, { ids = ids, searchAgain = searchAgain })
end

function WF:RemoveGone(data)
  if not data or data.done then return end
  data.done = true
  for _, id in ipairs(data.ids) do WF:SetShop(id, nil) end
  WF:UpdatePins()
  WF:Refresh()
  -- Restliste neu suchen, damit die andere Haelfte nicht mehr in der AH-Liste steht
  if data.searchAgain and WF.ahOpen then WF:RefreshShopPrices() end
end

------------------------------------------------------------------------
-- Autokauf: Einkaufsliste im AH nachschauen, Popup mit Writ links und Item
-- rechts, dann pro Klick ein Kauf (Blizzard erlaubt Kaeufe nur per Klick/Taste).
-- Fehlt eine Haelfte, wird die ganze Kombi nicht gekauft.
------------------------------------------------------------------------
local AB = {}               -- Zustand: nil, "scan", "review", "buying", "done"
local AB_MAX = 20           -- so viele Kombis pro Durchgang
local AB_TOLERANCE = 1.02   -- Commodity-Preis darf so viel hoeher sein, ohne nachzufragen

local function SortPrice()
  local o = Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price or 0
  return { { sortOrder = o, reverseSort = false } }
end

-- Plan fuer n Stueck aus den gefundenen Angeboten; commit = Angebote verbrauchen
local function ABPlan(id, n, commit)
  local m = AB.market and AB.market[id]
  if not m or not m.list then return nil, (m and m.timeout) and "no answer" or "sold out" end
  if m.kind == "commodity" then
    local left, cost, used = n, 0, {}
    for _, l in ipairs(m.list) do
      if left <= 0 then break end
      local take = math.min(l.qty, left)
      if take > 0 then
        cost = cost + take * l.unit
        left = left - take
        used[#used + 1] = { l, take }
      end
    end
    if left > 0 then return nil, "sold out" end
    if commit then for _, u in ipairs(used) do u[1].qty = u[1].qty - u[2] end end
    return cost, { kind = "commodity", id = id, qty = n, total = cost }
  end
  local picks, got, cost = {}, 0, 0
  for _, l in ipairs(m.list) do
    if got >= n then break end
    if not l.used then
      picks[#picks + 1] = l
      got = got + l.qty
      cost = cost + l.price
    end
  end
  if got < n then return nil, "sold out" end
  if commit then for _, l in ipairs(picks) do l.used = true end end
  return cost, { kind = "item", id = id, auctions = picks, total = cost }
end

------------------------------------------------------------------------
-- Fenster
------------------------------------------------------------------------
local ABC = { wName = 20, wPrice = 214, iName = 300, iPrice = 494, total = 580 }

local function ABFrame()
  if AB.frame then return AB.frame end
  local f = CreateFrame("Frame", "WritFinderBuyFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  f:SetSize(660, 200)
  f:SetPoint("CENTER", 0, 60)
  f:SetScale(Look("uiScale"))
  f:SetFrameStrata("DIALOG")
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  if f.SetBackdrop then
    f:SetBackdrop({
      bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
      tile = true, tileSize = 32, edgeSize = 32,
      insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
  end
  f.title = NewLabel(f, "GameFontNormalLarge", "Buy shopping list")
  f.title:SetPoint("TOP", 0, -18)
  local function Head(x, w, text, right)
    local fs = NewLabel(f, "GameFontNormalSmall", text)
    fs:SetPoint("TOPLEFT", x, -46)
    fs:SetWidth(w)
    fs:SetJustifyH(right and "RIGHT" or "LEFT")
  end
  Head(ABC.wName, 190, "Writ")
  Head(ABC.wPrice, 70, "", true)
  Head(ABC.iName, 190, "Item")
  Head(ABC.iPrice, 76, "", true)
  Head(ABC.total, 60, "Total", true)
  f.lines = {}
  f.sum = NewLabel(f, "GameFontHighlight")
  f.info = NewLabel(f, "GameFontHighlightSmall")
  f.info:SetWidth(620)
  f.info:SetJustifyH("LEFT")

  f.buy = CreateFrame("Button", "WritFinderBuyNext", f, "UIPanelButtonTemplate")
  f.buy:SetSize(330, 24)
  f.buy:RegisterForClicks("AnyDown")
  f.buy:SetScript("OnClick", function() WF:ABClick() end)
  f.skip = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  f.skip:SetSize(80, 24)
  f.skip:SetText("Skip")
  f.skip:SetScript("OnClick", function() WF:ABSkip() end)
  f.cancel = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  f.cancel:SetSize(100, 24)
  f.cancel:SetText("Cancel")
  f.cancel:SetScript("OnClick", function() f:Hide() end)
  f:SetScript("OnHide", function() WF:ABStop() end)
  tinsert(UISpecialFrames, "WritFinderBuyFrame")
  f:Hide()
  AB.frame = f
  return f
end

local function ABLine(f, i)
  local l = f.lines[i]
  if l then return l end
  l = {}
  local y = -64 - (i - 1) * 18
  local function Cell(x, w, right)
    local fs = NewLabel(f, "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetWidth(w)
    fs:SetJustifyH(right and "RIGHT" or "LEFT")
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    return fs
  end
  l.wName = Cell(ABC.wName, 190)
  l.wPrice = Cell(ABC.wPrice, 70, true)
  l.iName = Cell(ABC.iName, 190)
  l.iPrice = Cell(ABC.iPrice, 76, true)
  l.total = Cell(ABC.total, 60, true)
  f.lines[i] = l
  return l
end

local function Icon(id) local t = ItemIcon(id); return t and ("|T" .. t .. ":14:14|t ") or "" end
local ICON_OK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12:12|t"
local ICON_FAIL = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:12:12|t"

-- Zellentext fuer eine Haelfte (Writ oder Item)
local function PartText(c, part)
  local need, cost, st
  if part == "writ" then need, cost, st = c.needWrit, c.writCost, c.writState
  else need, cost, st = c.needItem, c.itemCost, c.itemState end
  if not need then return "|cff00ff00have|r" end
  if AB.state == "scan" then return "|cff888888...|r" end
  if part == "item" and c.useCraft then return "|cff00ccffcraft|r" end
  if st == "done" then return ICON_OK .. " " .. Money(cost) end
  if st == "failed" then return ICON_FAIL .. " |cffff6060failed|r" end
  if not cost then return "|cffff6060" .. (part == "writ" and c.writWhy or c.itemWhy or "sold out") .. "|r" end
  return Money(cost)
end

function WF:ABRender()
  local f = ABFrame()
  for i, c in ipairs(AB.combos) do
    local l = ABLine(f, i)
    local r = c.r
    local dim = (c.skip or c.failed) and "|cff808080" or ""
    l.wName:SetText(Icon(c.writID) .. TIER_COLOR[r.tier] .. TIER_NAME[r.tier] .. "|r " .. dim .. r.target .. (dim ~= "" and "|r" or ""))
    l.iName:SetText(Icon(c.itemID) .. dim .. r.target .. (c.itemQty and c.itemQty > 1 and (" x" .. c.itemQty) or "") .. (dim ~= "" and "|r" or ""))
    l.wPrice:SetText(PartText(c, "writ"))
    l.iPrice:SetText(PartText(c, "item"))
    if AB.state == "scan" then l.total:SetText("")
    elseif c.skip then l.total:SetText("|cff808080skipped|r")
    else l.total:SetText(Money((c.writCost or 0) + (c.itemCost or 0))) end
    for _, fs in pairs(l) do fs:Show() end
  end
  for i = #AB.combos + 1, #f.lines do for _, fs in pairs(f.lines[i]) do fs:Hide() end end

  local bottom = -64 - #AB.combos * 18 - 10
  f.sum:ClearAllPoints()
  f.sum:SetPoint("TOPLEFT", ABC.wName, bottom)
  local ws, is, nw, ni, skipped = 0, 0, 0, 0, 0
  for _, c in ipairs(AB.combos) do
    if c.skip then skipped = skipped + 1
    else
      if c.writCost then ws = ws + c.writCost; nw = nw + 1 end
      if c.itemCost then is = is + c.itemCost; ni = ni + 1 end
    end
  end
  AB.total = ws + is
  local money = GetMoney and GetMoney() or 0
  local short = AB.total > money
  if AB.state == "scan" then
    f.sum:SetText("|cff888888Checking prices on the AH...|r")
  else
    f.sum:SetText(string.format("%d writs: %s     %d items: %s     Total: %s%s",
      nw, Money(ws), ni, Money(is), Money(AB.total),
      short and "   |cffff6060not enough gold|r" or ""))
  end
  local info = {}
  if skipped > 0 then info[#info + 1] = "|cffff6060" .. skipped .. " sold out:|r these writs are taken off your shopping list and route." end
  if AB.state == "review" then
    info[#info + 1] = "Each purchase needs one click (commodities two: buy, then confirm). You can bind a key to 'Buy next' under Key Bindings > AddOns."
  elseif AB.state == "buying" or AB.state == "done" then
    info[#info + 1] = "Bought items go to your mailbox. They already count as 'have' on the shopping list."
  end
  f.info:ClearAllPoints()
  f.info:SetPoint("TOPLEFT", ABC.wName, bottom - 22)
  f.info:SetText(table.concat(info, "\n"))
  local h = -bottom + 22 + (f.info:GetStringHeight() or 12) + 56
  f:SetHeight(math.max(180, h))

  f.buy:ClearAllPoints()
  f.buy:SetPoint("BOTTOMLEFT", 20, 18)
  f.skip:ClearAllPoints()
  f.skip:SetPoint("LEFT", f.buy, "RIGHT", 6, 0)
  f.cancel:ClearAllPoints()
  f.cancel:SetPoint("BOTTOMRIGHT", -20, 18)
  WF:ABUpdateButtons(short)
end

function WF:ABUpdateButtons(short)
  local f = ABFrame()
  f.skip:Hide()
  f.cancel:SetText("Cancel")
  if AB.state == "scan" then
    f.buy:SetText("Checking the AH...")
    f.buy:Disable()
  elseif AB.state == "review" then
    local any = AB.total and AB.total > 0
    f.buy:SetText(any and ("Buy for " .. Money(AB.total)) or "Nothing to buy")
    f.buy:SetEnabled(any and not short)
  elseif AB.state == "buying" then
    local s = AB.steps[AB.si]
    if not s then return end
    local name = GetName(s.id) or ("Item " .. s.id)
    local qty = (s.qty and s.qty > 1) and (" x" .. s.qty) or ""
    local txt
    if AB.busy then
      txt = "Please wait..."
    elseif s.kind == "commodity" and s.confirm then
      txt = (s.priceUp and "|cffff6060Price rose!|r Confirm " or "Confirm ") .. name .. qty .. ": " .. Money(s.newTotal)
    else
      txt = string.format("Buy next (%d/%d): %s%s - %s", AB.si, #AB.steps, name, qty, Money(s.total))
    end
    f.buy:SetText(txt)
    f.buy:SetEnabled(not AB.busy)
    f.skip:Show()
    f.skip:SetEnabled(not AB.busy)
  elseif AB.state == "done" then
    f.buy:SetText("Done")
    f.buy:Disable()
    f.cancel:SetText("Close")
  end
end

------------------------------------------------------------------------
-- 1) Suchen
------------------------------------------------------------------------
function WF:StartAutoBuy()
  if not WF.ahOpen then Print("Open the auction house first.") return end
  local C = C_AuctionHouse
  if not (C and C.SendSearchQuery and C.MakeItemKey and C.PlaceBid) then
    Print("Auto buy is not available on this auction house.")
    return
  end
  if AB.state == "scan" or AB.state == "buying" then return end
  local combos, ids, seen = {}, {}, {}
  local function want(id) if id and not seen[id] then seen[id] = true; ids[#ids + 1] = id end end
  for _, r in ipairs(WF:ShopRows()) do
    if not r.done and not r.bought and #combos < AB_MAX then
      local c = { r = r, writID = r.id, itemID = r.itemID, needWrit = not r.haveWrit, needItem = not r.haveItem }
      if c.needItem then
        c.itemQty = r.qty - math.min(Count(r.itemID), r.qty)
        local craft = WF:CraftFor(r.itemID, c.itemQty)
        if craft and craft.total then c.craft = craft.total end
        want(r.itemID)
      end
      if c.needWrit then want(r.id) end
      combos[#combos + 1] = c
    end
  end
  if #combos == 0 then Print("Nothing left to buy.") return end
  AB.combos, AB.queue, AB.market, AB.qi = combos, ids, {}, 0
  AB.state = "scan"
  AB.busy = false
  local f = ABFrame()
  WF:ABRender()
  f:Show()
  WF:ABNextQuery()
end

function WF:ABNextQuery()
  if AB.state ~= "scan" then return end
  local C = C_AuctionHouse
  if C.IsThrottledMessageSystemReady and not C.IsThrottledMessageSystemReady() then
    C_Timer.After(0.3, function() WF:ABNextQuery() end)
    return
  end
  AB.qi = AB.qi + 1
  local id = AB.queue[AB.qi]
  if not id then WF:ABReview() return end
  AB.waitID = id
  local token = {}
  AB.waitToken = token
  local f = ABFrame()
  f.buy:SetText(string.format("Checking the AH... %d/%d", AB.qi, #AB.queue))
  pcall(C.SendSearchQuery, C.MakeItemKey(id), SortPrice(), false)
  -- keine Antwort: als "unbekannt" weiter, nicht als ausverkauft
  C_Timer.After(6, function()
    if AB.state == "scan" and AB.waitToken == token then
      AB.market[id] = { timeout = true }
      WF:ABNextQuery()
    end
  end)
end

function WF:ABOnSearch(event, arg1)
  local id = AB.waitID
  local C = C_AuctionHouse
  local list = {}
  if event == "COMMODITY_SEARCH_RESULTS_UPDATED" then
    if arg1 ~= id then return end
    for i = 1, C.GetNumCommoditySearchResults(id) or 0 do
      local info = C.GetCommoditySearchResultInfo(id, i)
      if info and info.unitPrice and info.quantity then
        local q = info.quantity - (info.numOwnerItems or 0)
        if q > 0 then list[#list + 1] = { unit = info.unitPrice, qty = q } end
      end
    end
    table.sort(list, function(a, b) return a.unit < b.unit end)
    AB.market[id] = { kind = "commodity", list = (#list > 0) and list or nil }
  elseif event == "ITEM_SEARCH_RESULTS_UPDATED" then
    if not (arg1 and arg1.itemID == id) then return end
    for i = 1, C.GetNumItemSearchResults(arg1) or 0 do
      local info = C.GetItemSearchResultInfo(arg1, i)
      if info and info.auctionID and info.buyoutAmount and info.buyoutAmount > 0 and not info.containsOwnerItem then
        list[#list + 1] = { auctionID = info.auctionID, price = info.buyoutAmount, qty = info.quantity or 1 }
      end
    end
    table.sort(list, function(a, b) return a.price / a.qty < b.price / b.qty end)
    AB.market[id] = { kind = "item", list = (#list > 0) and list or nil }
  else
    return
  end
  if not AB.market[id].list then WF:SetLivePrice(id, nil) end
  AB.waitToken = nil
  C_Timer.After(0.1, function() WF:ABNextQuery() end)
end

------------------------------------------------------------------------
-- 2) Popup: was gekauft wird
------------------------------------------------------------------------
function WF:ABReview()
  for _, c in ipairs(AB.combos) do
    local wOK, iOK = true, true
    if c.needWrit then
      c.writCost, c.writWhy = ABPlan(c.writID, 1, false)
      wOK = c.writCost ~= nil
    end
    if c.needItem then
      if not c.itemID then
        iOK, c.itemWhy = false, "unknown"
      else
        c.itemCost, c.itemWhy = ABPlan(c.itemID, c.itemQty, false)
        if c.craft and (not c.itemCost or c.craft < c.itemCost) then
          c.useCraft, c.itemCost = true, nil
        end
        iOK = c.itemCost ~= nil or c.useCraft
      end
    end
    if wOK and iOK then
      if c.needWrit then c.writCost, c.writPlan = ABPlan(c.writID, 1, true) end
      if c.needItem and not c.useCraft then c.itemCost, c.itemPlan = ABPlan(c.itemID, c.itemQty, true) end
    else
      -- eine Haelfte fehlt: die ganze Kombi nicht kaufen
      c.skip = true
      if not wOK then c.writCost = nil end
      if not iOK then c.itemCost = nil end
    end
  end
  AB.state = "review"
  WF:ABRender()
end

------------------------------------------------------------------------
-- 3) Kaufen, ein Schritt pro Klick
------------------------------------------------------------------------
local function ABAddSteps(steps, c, plan)
  if not plan then return end
  if plan.kind == "commodity" then
    steps[#steps + 1] = { kind = "commodity", id = plan.id, qty = plan.qty, total = plan.total, combo = c }
  else
    for _, a in ipairs(plan.auctions) do
      steps[#steps + 1] = { kind = "item", id = plan.id, qty = a.qty, auctionID = a.auctionID, total = a.price, combo = c }
    end
  end
end

function WF:ABStartBuying()
  -- ausverkaufte Kombis fliegen aus Einkaufsliste und Route
  local removed = 0
  for _, c in ipairs(AB.combos) do
    if c.skip then WF:SetShop(c.writID, nil); removed = removed + 1 end
  end
  if removed > 0 then WF:UpdatePins() end
  -- Item zuerst: ist es weg, wird der Writ gar nicht erst gekauft
  local steps = {}
  for _, c in ipairs(AB.combos) do
    if not c.skip then
      ABAddSteps(steps, c, c.itemPlan)
      ABAddSteps(steps, c, c.writPlan)
    end
  end
  AB.steps, AB.si, AB.spent, AB.bought = steps, 1, 0, 0
  AB.state = "buying"
  WF:ABAdvance()
end

-- naechster Schritt, Schritte von gescheiterten Kombis ueberspringen
function WF:ABAdvance()
  while AB.steps[AB.si] and AB.steps[AB.si].combo.failed do AB.si = AB.si + 1 end
  if not AB.steps[AB.si] then WF:ABFinish() return end
  WF:ABRender()
end

function WF:ABClick()
  if AB.state == "review" then WF:ABStartBuying() return end
  if AB.state ~= "buying" or AB.busy then return end
  local s = AB.steps[AB.si]
  if not s then return end
  local C = C_AuctionHouse
  if s.kind == "item" then
    C.PlaceBid(s.auctionID, s.total)
  elseif s.confirm then
    C.ConfirmCommoditiesPurchase(s.id, s.qty)
  else
    C.StartCommoditiesPurchase(s.id, s.qty)
  end
  AB.busy = true
  local token = {}
  AB.busyToken = token
  C_Timer.After(8, function()
    if AB.state == "buying" and AB.busyToken == token and AB.busy then WF:ABStepDone(false, "no answer") end
  end)
  WF:ABUpdateButtons()
end

function WF:ABStepDone(ok, why)
  local s = AB.steps[AB.si]
  if not s then return end
  AB.busy, AB.busyToken = false, nil
  local c = s.combo
  local part = (s.id == c.writID) and "writ" or "item"
  if ok then
    AddToMail(s.id, s.qty)
    AB.spent = AB.spent + (s.newTotal or s.total)
    AB.bought = AB.bought + 1
    -- Kombi-Haelfte fertig, wenn kein weiterer Schritt fuer dieselbe Haelfte kommt
    local more = false
    for i = AB.si + 1, #AB.steps do
      local n = AB.steps[i]
      if n.combo == c and n.id == s.id then more = true end
    end
    if not more then c[part .. "State"] = "done" end
  else
    c[part .. "State"] = "failed"
    c.failed = true
    if s.kind == "commodity" and s.confirm == nil then pcall(C_AuctionHouse.CancelCommoditiesPurchase) end
    Print("|cffff6060Could not buy " .. (GetName(s.id) or s.id) .. "|r" .. (why and (" (" .. why .. ")") or "") ..
      (part == "item" and c.needWrit and c.writState ~= "done" and " - the writ is skipped too." or ""))
  end
  AB.si = AB.si + 1
  WF:ABAdvance()
end

function WF:ABSkip()
  if AB.state ~= "buying" or AB.busy then return end
  local s = AB.steps[AB.si]
  if not s then return end
  if s.kind == "commodity" and s.confirm then pcall(C_AuctionHouse.CancelCommoditiesPurchase) end
  s.combo.failed = true
  local part = (s.id == s.combo.writID) and "writ" or "item"
  s.combo[part .. "State"] = "failed"
  AB.si = AB.si + 1
  WF:ABAdvance()
end

function WF:ABOnBuyEvent(event, arg1, arg2)
  local s = AB.steps and AB.steps[AB.si]
  if not s then return end
  if event == "COMMODITY_PRICE_UPDATED" and s.kind == "commodity" and AB.busy and not s.confirm then
    -- Preis vom Server: bei Aufschlag nachfragen, sonst direkt "Confirm"
    AB.busy, AB.busyToken = false, nil
    s.confirm = true
    s.newTotal = arg2 or s.total
    s.priceUp = s.newTotal > s.total * AB_TOLERANCE + 1
    WF:ABUpdateButtons()
  elseif event == "COMMODITY_PRICE_UNAVAILABLE" and s.kind == "commodity" then
    WF:ABStepDone(false, "sold out")
  elseif event == "COMMODITY_PURCHASE_SUCCEEDED" and s.kind == "commodity" then
    WF:ABStepDone(true)
  elseif event == "COMMODITY_PURCHASE_FAILED" and s.kind == "commodity" then
    WF:ABStepDone(false, "purchase failed")
  elseif event == "AUCTION_HOUSE_PURCHASE_COMPLETED" and s.kind == "item" and arg1 == s.auctionID then
    WF:ABStepDone(true)
  elseif event == "AUCTION_HOUSE_SHOW_ERROR" and s.kind == "item" and AB.busy then
    WF:ABStepDone(false, "already sold")
  end
end

function WF:ABFinish()
  AB.state = "done"
  local failed = 0
  for _, c in ipairs(AB.combos) do if c.failed then failed = failed + 1 end end
  Print(string.format("Auto buy done: %d purchases for %s%s. Everything is in your mailbox.",
    AB.bought or 0, Money(AB.spent or 0), failed > 0 and (", " .. failed .. " writs skipped") or ""))
  WF:ABRender()
  WF:Refresh()
  WF:UpdatePins()
end

function WF:ABStop()
  if AB.state == "buying" then
    local s = AB.steps[AB.si]
    if s and s.kind == "commodity" and s.confirm then pcall(C_AuctionHouse.CancelCommoditiesPurchase) end
    Print("Auto buy stopped.")
    WF:Refresh()
    WF:UpdatePins()
  end
  AB.state, AB.busy, AB.waitToken, AB.busyToken = nil, false, nil, nil
  if AB.frame and AB.frame:IsShown() then AB.frame:Hide() end
end

local abEv = CreateFrame("Frame")
for _, e in ipairs({ "COMMODITY_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_UPDATED",
  "COMMODITY_PRICE_UPDATED", "COMMODITY_PRICE_UNAVAILABLE", "COMMODITY_PURCHASE_SUCCEEDED",
  "COMMODITY_PURCHASE_FAILED", "AUCTION_HOUSE_PURCHASE_COMPLETED", "AUCTION_HOUSE_SHOW_ERROR",
  "AUCTION_HOUSE_CLOSED" }) do
  pcall(abEv.RegisterEvent, abEv, e)
end
abEv:SetScript("OnEvent", function(_, event, arg1, arg2)
  if event == "AUCTION_HOUSE_CLOSED" then
    if AB.state then WF:ABStop() end
  elseif AB.state == "scan" then
    WF:ABOnSearch(event, arg1)
  elseif AB.state == "buying" then
    WF:ABOnBuyEvent(event, arg1, arg2)
  end
end)

BINDING_HEADER_WRITFINDER = "WritFinder"
_G["BINDING_NAME_CLICK WritFinderBuyNext:LeftButton"] = "Auto buy: buy next"

------------------------------------------------------------------------
-- Alle versiegelten Crates auf einmal abgeben (wie Questie-Autoquesting)
------------------------------------------------------------------------
local function IsCrateTitle(t)
  if not t then return false end
  t = t:lower()
  return t:find("sealed", 1, true) and t:find("crate", 1, true) and true or false
end

local function CountSealedCrates()
  local numSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local getID = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
  local getInfo = (C_Container and C_Container.GetContainerItemInfo) or GetContainerItemInfo
  if not numSlots or not getID then return 0 end
  local n = 0
  for bag = 0, (NUM_BAG_SLOTS or 4) do
    for slot = 1, (numSlots(bag) or 0) do
      local id = getID(bag, slot)
      if id then
        local nm = GetName(id)
        if nm and IsCrateTitle(nm) then
          local cnt = 1
          if getInfo then
            local a, b = getInfo(bag, slot)
            if type(a) == "table" then cnt = a.stackCount or 1 elseif type(b) == "number" then cnt = b end
          end
          n = n + cnt
        end
      end
    end
  end
  return n
end

-- Crate-Quests im Gossip- oder Begruessungsfenster: aktive (fertige) zuerst, dann verfuegbare
local function FindCrateQuest()
  if C_GossipInfo and C_GossipInfo.GetActiveQuests and GossipFrame and GossipFrame:IsShown() then
    for _, q in ipairs(C_GossipInfo.GetActiveQuests() or {}) do
      if IsCrateTitle(q.title) and q.isComplete ~= false then
        return function() C_GossipInfo.SelectActiveQuest(q.questID) end
      end
    end
    for _, q in ipairs(C_GossipInfo.GetAvailableQuests() or {}) do
      if IsCrateTitle(q.title) then
        return function() C_GossipInfo.SelectAvailableQuest(q.questID) end
      end
    end
  end
  if GetNumActiveQuests and QuestFrame and QuestFrame:IsShown() then
    for i = 1, (GetNumActiveQuests() or 0) do
      if IsCrateTitle(GetActiveTitle(i)) then return function() SelectActiveQuest(i) end end
    end
    for i = 1, (GetNumAvailableQuests() or 0) do
      if IsCrateTitle(GetAvailableTitle(i)) then return function() SelectAvailableQuest(i) end end
    end
  end
end

local function ShortMoney(c)
  return (GetCoinTextureString and GetCoinTextureString(c)) or Money(c)
end

function WF:FinishCrateRun()
  local run = WF.crateRun
  if not run then return end
  WF.crateRun = nil
  WF.crateAsked = nil
  if run.done == 0 then return end
  local _, rep = ReadRep()
  local favor = GetFavor()
  local gold = (GetMoney and GetMoney() or run.money) - run.money
  local parts = {}
  if favor and run.favor then parts[#parts + 1] = "|cffffd100+" .. (favor - run.favor) .. " Merchant's Favor|r" end
  if rep and run.rep then parts[#parts + 1] = "|cff00ff00+" .. (rep - run.rep) .. " reputation|r" end
  if gold > 0 then parts[#parts + 1] = ShortMoney(gold) end
  Print("Turned in " .. run.done .. " sealed crate" .. (run.done == 1 and "" or "s") .. ": " ..
    (#parts > 0 and table.concat(parts, ", ") or "done") .. ".")
  if #run.items > 0 then
    local cnt, order = {}, {}
    for _, it in ipairs(run.items) do
      if not cnt[it[1]] then cnt[it[1]] = 0; order[#order + 1] = it[1] end
      cnt[it[1]] = cnt[it[1]] + it[2]
    end
    local out = {}
    for _, nm in ipairs(order) do out[#out + 1] = nm .. (cnt[nm] > 1 and (" x" .. cnt[nm]) or "") end
    Print("Items: " .. table.concat(out, ", "))
  end
  local left = CountSealedCrates()
  if left > 0 then Print(left .. " sealed crate" .. (left == 1 and "" or "s") .. " left. Talk to the quartermaster again to continue.") end
end

-- Nach jeder Abgabe: weitermachen oder abschliessen
local function CheckCrateRun()
  local run = WF.crateRun
  if not run then return end
  local token = {}
  run.token = token
  C_Timer.After(1.2, function()
    if WF.crateRun ~= run or run.token ~= token then return end
    if CountSealedCrates() == 0 then WF:FinishCrateRun() return end
    local open = (GossipFrame and GossipFrame:IsShown()) or (QuestFrame and QuestFrame:IsShown())
    if not open then WF:FinishCrateRun() end
    -- sonst weiter warten: GOSSIP_SHOW / QUEST_GREETING setzt fort, Schliessen beendet
  end)
end

function WF:StartCrateRun()
  local _, rep = ReadRep()
  WF.crateRun = { done = 0, favor = GetFavor(), rep = rep, money = GetMoney and GetMoney() or 0, items = {} }
  local sel = FindCrateQuest()
  if sel then sel() else WF:FinishCrateRun() end
end

if StaticPopupDialogs then
  StaticPopupDialogs["WRITFINDER_CRATES"] = {
    text = "You have %d sealed crates.\nTurn them all in?",
    button1 = YES or "Yes",
    button2 = NO or "No",
    OnAccept = function() WF:StartCrateRun() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
  }
end

-- Wird bei GOSSIP_SHOW / QUEST_GREETING aufgerufen
function WF:OnQuestNPC()
  if WF.crateRun then
    local sel = FindCrateQuest()
    if sel then sel() end
    return
  end
  if WritFinderDB.crateAsk == false or WF.crateAsked then return end
  if not FindCrateQuest() then return end
  local n = CountSealedCrates()
  if n >= 2 and StaticPopup_Show then
    WF.crateAsked = true
    StaticPopup_Show("WRITFINDER_CRATES", n)
  end
end

function WF:OnCrateQuestEvent(event)
  local run = WF.crateRun
  if event == "GOSSIP_CLOSED" or event == "QUEST_FINISHED" then
    if not run then
      C_Timer.After(0.5, function()
        local open = (GossipFrame and GossipFrame:IsShown()) or (QuestFrame and QuestFrame:IsShown())
        if not open then
          WF.crateAsked = nil
          if StaticPopup_Hide then StaticPopup_Hide("WRITFINDER_CRATES") end
        end
      end)
    else
      CheckCrateRun()
    end
    return
  end
  if not run then return end
  local title = GetTitleText and GetTitleText()
  if not IsCrateTitle(title) then return end
  if event == "QUEST_DETAIL" then
    AcceptQuest()
  elseif event == "QUEST_PROGRESS" then
    if IsQuestCompletable and IsQuestCompletable() then CompleteQuest() else WF:FinishCrateRun() end
  elseif event == "QUEST_COMPLETE" then
    if (GetNumQuestChoices and GetNumQuestChoices() or 0) > 1 then
      Print("This crate offers a choice of rewards; pick one, the rest continues afterwards.")
      return
    end
    GetQuestReward(1)
  end
end

function WF:OnCrateTurnedIn()
  local run = WF.crateRun
  if not run then return end
  run.done = run.done + 1
  CheckCrateRun()
end

function WF:OnLootMsg(msg)
  local run = WF.crateRun
  if not run or not msg then return end
  local item, n = msg:match("You receive item: (.-)x(%d+)%.?$")
  if not item then item = msg:match("You receive item: (.-)%.?$") end
  if item then
    item = item:gsub("%s+$", "")
    run.items[#run.items + 1] = { item, tonumber(n) or 1 }
  end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("AUCTION_HOUSE_SHOW")
ev:RegisterEvent("AUCTION_HOUSE_CLOSED")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:RegisterEvent("QUEST_PROGRESS")
ev:RegisterEvent("QUEST_COMPLETE")
ev:RegisterEvent("UPDATE_FACTION")
ev:RegisterEvent("QUEST_TURNED_IN")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
ev:RegisterEvent("TRADE_SKILL_SHOW")
pcall(ev.RegisterEvent, ev, "TRADE_SKILL_LIST_UPDATE")
ev:RegisterEvent("MERCHANT_SHOW")
for _, e in ipairs({ "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED",
  "COMMODITY_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_UPDATED", "AUCTION_ITEM_LIST_UPDATE" }) do
  pcall(ev.RegisterEvent, ev, e)
end
for _, e in ipairs({ "GOSSIP_SHOW", "GOSSIP_CLOSED", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_FINISHED", "CHAT_MSG_LOOT" }) do
  pcall(ev.RegisterEvent, ev, e)
end
pcall(ev.RegisterEvent, ev, "REPLICATE_ITEM_LIST_UPDATE")

local refreshQueued = false
local function QueueRefresh()
  if refreshQueued then return end
  refreshQueued = true
  C_Timer.After(1, function()
    refreshQueued = false
    WF:Refresh()
    WF:UpdatePins()
  end)
end

ev:SetScript("OnEvent", function(_, event, arg1)
  if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
    WritFinderDB = WritFinderDB or {}
    WritFinderDB.prices = WritFinderDB.prices or {}
    WritFinderDB.names = WritFinderDB.names or {}
    WritFinderDB.locations = WritFinderDB.locations or {}
    WritFinderDB.hard = WritFinderDB.hard or {}
    WritFinderDB.done = WritFinderDB.done or {}
    WritFinderDB.shop = WritFinderDB.shop or {}
    WritFinderDB.inMail = WritFinderDB.inMail or {}
    WritFinderDB.look = nil
    WritFinderDB.style = WritFinderDB.style or {}
    if WritFinderDB.shopRoute == nil then WritFinderDB.shopRoute = true end
    if WritFinderDB.mapPins == nil then WritFinderDB.mapPins = true end
    if (WritFinderDB.seedVersion or 0) < 1 then
      for id in pairs(SEED_HARD) do WritFinderDB.hard[id] = true end
      WritFinderDB.seedVersion = 1
    end
    local fz = Filter()
    if fz.zone == "Unbekannt" then fz.zone = "Unknown" end
  elseif event == "PLAYER_LOGIN" then
    for id = FIRST_WRIT, LAST_WRIT do RequestLoad(id) end
    for _, s in ipairs(SEALED) do RequestLoad(s.id) end
    WF:PreloadCrateItems()
    RegisterOpenMap()
    pcall(WF.SetupMinimap, WF)
    C_Timer.After(5, function() WF:UpdatePins() end)
  elseif event == "AUCTION_HOUSE_SHOW" then
    WF.ahOpen = true
    Print("Auction house open. /writs scan starts the scan, /writs shows the list.")
    WF:Refresh()
  elseif event == "AUCTION_HOUSE_CLOSED" then
    WF.ahOpen = false
    WF:CancelGoneCheck()
    WF:Refresh()
  elseif event == "REPLICATE_ITEM_LIST_UPDATE" then
    WF:ProcessReplicate()
  elseif event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE" then
    if not WF.tradeScanQueued then
      WF.tradeScanQueued = true
      C_Timer.After(0.5, function()
        WF.tradeScanQueued = false
        local ok, n = pcall(WF.ScanTradeSkill, WF)
        if ok and n and n > 0 then QueueRefresh() end
      end)
    end
  elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED"
      or event == "COMMODITY_SEARCH_RESULTS_UPDATED" or event == "ITEM_SEARCH_RESULTS_UPDATED"
      or event == "AUCTION_ITEM_LIST_UPDATE" then
    if not scan.active then pcall(WF.OnLiveResults, WF, event, arg1) end
  elseif event == "MERCHANT_SHOW" then
    pcall(WF.LearnMerchant, WF)
  elseif event == "ZONE_CHANGED_NEW_AREA" then
    if next(WritFinderDB.shop) then WF:UpdatePins() end
  elseif event == "QUEST_TURNED_IN" then
    pcall(WF.OnQuestTurnedIn, WF, arg1)
    pcall(WF.OnCrateTurnedIn, WF)
  elseif event == "QUEST_PROGRESS" or event == "QUEST_COMPLETE" then
    pcall(WF.LearnHere, WF)
    pcall(WF.OnCrateQuestEvent, WF, event)
  elseif event == "GOSSIP_SHOW" or event == "QUEST_GREETING" then
    pcall(WF.OnQuestNPC, WF)
  elseif event == "QUEST_DETAIL" or event == "GOSSIP_CLOSED" or event == "QUEST_FINISHED" then
    pcall(WF.OnCrateQuestEvent, WF, event)
  elseif event == "CHAT_MSG_LOOT" then
    pcall(WF.OnLootMsg, WF, arg1)
  elseif event == "GET_ITEM_INFO_RECEIVED" or event == "BAG_UPDATE_DELAYED" or event == "UPDATE_FACTION" then
    QueueRefresh()
  end
end)

SLASH_WRITFINDER1 = "/writs"
SLASH_WRITFINDER2 = "/writfinder"
SlashCmdList["WRITFINDER"] = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "scan" then
    WF:StartScan()
  elseif msg == "buy" then
    WF:StartAutoBuy()
  elseif msg == "minimap" then
    WF:ToggleMinimap()
  elseif msg == "map" then
    WritFinderDB.mapPins = not WritFinderDB.mapPins
    Print("Selection on the map: " .. (WritFinderDB.mapPins and "on" or "off"))
    WF:UpdatePins()
    WF:Refresh()
  elseif msg == "reset" then
    WritFinderDB.prices = {}
    WritFinderDB.scanTime = nil
    Print("Saved prices cleared.")
    WF:Refresh()
  elseif msg == "help" then
    Print("/writs = toggle window (tabs Writs and Crates), /writs scan = scan AH (AH must be open), /writs buy = buy the shopping list (AH must be open), /writs map = toggle map icons, /writs minimap = show/hide the minimap button, /writs reset = clear prices")
  else
    WF:Toggle()
  end
end
