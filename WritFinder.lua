-- WritFinder: findet die guenstigsten Craftsman's Writs pro Reputation.
-- Scannt das Auktionshaus (Komplett-Scan, max. 1x pro 15 Minuten von Blizzard erlaubt)
-- und rechnet fuer jeden Writ: (Preis Writ + Preis verlangtes Item) / Reputation.
-- Nutzt Auctionator als Preisquelle, falls kein eigener Scan vorhanden ist.

local ADDON_NAME, NS = ...
local WF = {}
_G.WritFinder = WF

-- Seit dem Hotfix vom 8. Dezember 2026: mehr Ruf, jeder Writ nur einmal pro Charakter, Expert ab 20, Artisan ab 35
local REP = { J = 175, E = 225, A = 300 }
WF.TIER_LEVEL = { E = 20, A = 35 }
WF.QUEST_GOLD = { J = 10000, E = 25000, A = 60000 } -- hoechstens so viel Gold gibt die Writ-Quest
local TIER_NAME = { J = "Journeyman", E = "Expert", A = "Artisan" }
local TIER_COLOR = { J = "|cff1eff00", E = "|cff0070dd", A = "|cffa335ee" }
local SEALED = {
  { id = 262888, tier = "J" },
  { id = 262889, tier = "E" },
  { id = 262890, tier = "A" },
}
local FIRST_WRIT, LAST_WRIT = 264012, 264160
WF.WRIT_RANGE = { FIRST_WRIT, LAST_WRIT }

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

-- /writs debug: zeigt, was die AH-Suche sieht
function WF.Debug(msg)
  if WritFinderDB and WritFinderDB.debug then print("|cff888888WritFinder debug:|r " .. tostring(msg)) end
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

-- Wo liegt es: Taschen, Bank, Briefkasten (gekauft, noch nicht abgeholt)
function WF.Where(id)
  local all = BagCount(id)
  local bags = all
  if C_Item and C_Item.GetItemCount then bags = C_Item.GetItemCount(id, false) or 0
  elseif GetItemCount then bags = GetItemCount(id, false) or 0 end
  return bags, math.max(0, all - bags), MailCount(id)
end

-- "hast du" fuer eine Zelle: gruen, wenn genug in den Taschen ist, sonst blau mit dem Ort
function WF.HaveText(id, need, word)
  local bags, bank = WF.Where(id)
  need = need or 1
  if bags >= need then return "|cff00ff00" .. (word or "you have it") .. "|r" end
  local rest = need - bags
  local fromBank = math.min(bank, rest)
  local where
  if fromBank > 0 and rest > fromBank then where = "bank + mail"
  elseif fromBank > 0 then where = "bank" else where = "mail" end
  if bags > 0 then where = "bags + " .. where end
  return "|cff00ccffin " .. where .. "|r"
end

-- Mengenangabe "(have 12)", mit dem Teil, der nicht in den Taschen liegt
function WF.HaveCount(id, have)
  local bags, bank = WF.Where(id)
  local rest = have - math.min(bags, have)
  local b = math.min(bank, rest)
  local m = rest - b
  local out = "|cff999999(have " .. have .. "|r"
  if b > 0 then out = out .. "|cff999999, |r|cff00ccff" .. b .. " in bank|r" end
  if m > 0 then out = out .. "|cff999999, |r|cff00ccff" .. m .. " in mail|r" end
  return out .. "|cff999999)|r"
end

local function Money(c)
  if not c then return "|cff888888-|r" end
  if c <= -0.5 then return "-" .. Money(-c) end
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

-- Gerade bei einer AH-Suche als ausverkauft erkannt (und seitdem nicht wieder gesehen)
function WF.JustGone(id)
  local t = id and WritFinderDB.priceTime and WritFinderDB.priceTime[id]
  return t and not WritFinderDB.prices[id] and (time() - t) < STALE_AFTER or false
end

-- Writ ohne Item kaufen verhindern: Item weder in den Taschen noch im AH (oder herstellbar)
function WF.ItemMissing(r)
  return r and not r.haveItem and not r.itemPrice or false
end

function WF.WritTip(r)
  if WF.ItemMissing(r) then
    return "Search writ on AH\n|cffff6060Item not on the AH - buy the item first.|r"
  end
  return "Search writ on AH"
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
WF.CharKey = CharKey

-- Erledigt? Jeder Writ ist eine einmalige Quest (Quest-ID = Writ-ID - 169800), das weiss der Server.
-- Dazu kommen Writs, die gerade abgegeben (Server noch nicht aktuell) oder von Hand markiert wurden.
WF.WRIT_QUEST = 169800
function WF.QuestDone(qid)
  local f = (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) or IsQuestFlaggedCompleted
  if not f or not qid then return false end
  local ok, v = pcall(f, qid)
  return (ok and v) and true or false
end
function WF.MyDone()
  local k = CharKey()
  if k:find("?", 1, true) then return {} end
  local all = WritFinderDB.doneBy
  if not all then all = {}; WritFinderDB.doneBy = all end
  if not all[k] then all[k] = {} end
  return all[k]
end
local function IsDone(id)
  if WF.MyDone()[id] then return true end
  return WF.QuestDone(id - WF.WRIT_QUEST)
end
local function SetDone(id, on) WF.MyDone()[id] = on and true or nil end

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

-- Einkaufsliste: die eigene (WritFinderDB.shop) oder die Party-Liste (Sync.lua), je nach Auswahl
function WF.ShopList()
  local p = WritFinderDB.party
  if WritFinderDB.shopMode == "party" and p and p.ids then return p.ids end
  return WritFinderDB.shop
end
function WF.ShopIsParty() return WF.ShopList() ~= WritFinderDB.shop end
WF.IsDone = IsDone
-- Wie viele Writs dieser Charakter schon abgegeben hat (gesamt und je Stufe)
function WF.DoneCount()
  local n, all, per = 0, 0, { J = { 0, 0 }, E = { 0, 0 }, A = { 0, 0 } }
  for id = FIRST_WRIT, LAST_WRIT do
    local t = TierOf(id)
    if t and TargetName(id) then
      all = all + 1
      per[t][2] = per[t][2] + 1
      if IsDone(id) then n = n + 1; per[t][1] = per[t][1] + 1 end
    end
  end
  return n, all, per
end
function WF:InShop(id) return WF.ShopList()[id] and true or false end
function WF:SetShop(id, on)
  local list = WF.ShopList()
  local v = on and true or nil
  if list[id] == v then return end
  -- Party-Liste: Sync.lua aendert und schickt die Aenderung an die Gruppe
  if list ~= WritFinderDB.shop and WF.Sync then WF.Sync.Set(id, v) return end
  list[id] = v
end
function WF:ClearShop()
  local list = WF.ShopList()
  if next(list) == nil then return end
  if list ~= WritFinderDB.shop and WF.Sync then WF.Sync.Clear() return end
  wipe(list)
end
-- Gekauft = Writ und verlangtes Item (in der noetigen Menge) liegen in Taschen oder Bank
function WF:IsBought(id)
  if Count(id) < 1 then return false end
  local target = TargetName(id)
  local itemID = target and IDByName(target)
  if not itemID then return false end
  return Count(itemID) >= (QTY[id] or 1)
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
    f = { J = true, E = true, A = true, zones = {}, showMissing = false, hideHard = true }
    WritFinderDB.filter = f
  end
  if f.hideHard == nil then f.hideHard = true end
  if not f.zones then
    f.zones = {}
    if f.zone then f.zones[f.zone == "Unbekannt" and UNKNOWN_ZONE or f.zone] = true end
  end
  f.zone = nil
  return f
end

local PF = { off = false }   -- Preisfilter; PF.off: nicht anwenden (Preisskala, Rep-Tab)

-- ignoreZone = true fuer die Zaehlung im Zonen-Menue
function WF:Compute(ignoreZone)
  pcall(WF.LearnBags, WF)
  local f = Filter()
  local rows, missing, hidden = {}, {}, 0
  local check = not PF.off and PF.Check and PF.Check(f)
  local priceHidden, doneHidden, lowTiers = 0, 0, {}
  local level = UnitLevel and UnitLevel("player") or 60
  local gold = WritFinderDB.questGold and WF.QUEST_GOLD or {}
  for id = FIRST_WRIT, LAST_WRIT do
    local tier = TierOf(id)
    local target = tier and f[tier] and TargetName(id)
    if target and level < (WF.TIER_LEVEL[tier] or 0) then
      lowTiers[tier] = true
    elseif target and not f.showDone and IsDone(id) then
      if ignoreZone or next(f.zones) == nil or f.zones[Loc(id).zone or UNKNOWN_ZONE] then doneHidden = doneHidden + 1 end
    elseif target then
      do
        local loc = Loc(id)
        if ignoreZone or next(f.zones) == nil or f.zones[loc.zone or UNKNOWN_ZONE] then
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
                done = IsDone(id), shop = WF:InShop(id), gold = gold[tier],
              }
              if itemPrice then
                row.total = writPrice + itemPrice * qty
                row.net = row.total - (row.gold or 0)
                row.perRep = row.net / REP[tier]
              else
                row.writPerRep = (writPrice - (row.gold or 0)) / REP[tier]
              end
              if check and not check(row) then
                priceHidden = priceHidden + 1
              elseif itemPrice then
                rows[#rows + 1] = row
              else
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
  return rows, missing, hidden, priceHidden, doneHidden, lowTiers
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
  local saved = { J = f.J, E = f.E, A = f.A, zones = f.zones, hideHard = f.hideHard }
  f.J, f.E, f.A, f.zones, f.hideHard = true, true, true, {}, false
  local was = PF.off
  PF.off = true
  local ok, rows = pcall(WF.Compute, WF, true)
  PF.off = was
  f.J, f.E, f.A, f.zones, f.hideHard = saved.J, saved.E, saved.A, saved.zones, saved.hideHard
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

-- Preisfilter: f.maxPrice (Kupfer, Writ + Item) und f.rate[1..5] (false = Kategorie aus, 1 = Great)
function PF.RateOn(f)
  if not f.rate then return false end
  for i = 1, #RATING do if f.rate[i] == false then return true end end
  return false
end

function PF.On()
  local f = Filter()
  return (f.maxPrice ~= nil) or PF.RateOn(f)
end

function PF.Check(f)
  local max = f.maxPrice
  local rateOn = PF.RateOn(f)
  if not max and not rateOn then return nil end
  local list = rateOn and PerRepList() or nil
  return function(row)
    local cost = row.total or row.writPrice
    if max and cost and cost > max then return false end
    if list then
      local r = RatingFor(MarketPerRep(row.id), list)
      if r and f.rate[6 - r.bars] == false then return false end
    end
    return true
  end
end

function PF.Text()
  local f = Filter()
  local parts = {}
  if f.maxPrice then parts[#parts + 1] = "max " .. Money(f.maxPrice) end
  if PF.RateOn(f) then
    local on = {}
    for i, r in ipairs(RATING) do if f.rate[i] ~= false then on[#on + 1] = RatingShort(r) end end
    if #on == 0 then parts[#parts + 1] = "|cffff6060no rating|r"
    elseif #on <= 2 then parts[#parts + 1] = table.concat(on, ", ")
    else parts[#parts + 1] = #on .. " of " .. #RATING .. " ratings" end
  end
  return (#parts > 0) and table.concat(parts, ", ") or "any"
end

-- Rechte Spalte im Kontextmenue: Preis plus kurze Einordnung, oder Status
local function WritMenuRight(w, rankList)
  if w.done then return "|cff00ff00completed|r" end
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
    if w.done then right = "|cff00ff00completed|r"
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
    p.ring:SetVertexColor(0.2, 0.85, 0.25, 1)   -- alles erledigt: ganzer Ring gruen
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
  -- mit Fluegen und Schiffen: nach Reisezeit (Travel.lua)
  WF.routeTotal, WF.routeCost = nil, nil
  if #stops == 0 then return stops end
  if WF.Travel and WF.Travel.Enabled() then
    local ok, route = pcall(WF.Travel.OrderStops, stops)
    if ok and route then WF.routeTotal, WF.routeCost = WF.Travel.total, WF.Travel.totalCost; return route end
    WF.Debug(not ok and ("route error: " .. tostring(route)) or "route: no world position for a stop, ordering by distance")
  end
  for _, st in ipairs(stops) do st.legs, st.hint, st.secs = nil, nil, nil end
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
  local why = not WritFinderDB.shopRoute and "route is off" or (not WorldMapFrame:IsShown() and "WorldMapFrame not shown")
    or (#WF.routeStops < 1 and "no stops") or nil
  if why then
    if WritFinderDB.debug and why ~= WF.lastRouteInfo then WF.lastRouteInfo = why; WF.Debug("route not drawn: " .. why) end
    return
  end
  local stops = WF.routeStops
  local w, h = canvas:GetWidth(), canvas:GetHeight()
  local scale = (canvas.GetScale and canvas:GetScale()) or 1
  local thick = math.max(1, 3 * Look("routeWidth") / (scale > 0 and scale or 1))
  local alpha = Look("routeAlpha")
  local li = 0
  local miss = {}           -- /writs debug: was nicht gezeichnet werden konnte
  -- ein Strich (gestrichelt: Schiff, Zeppelin, Bahn)
  local function seg(x1, y1, x2, y2, r, g, b, dashed)
    local ax, ay, bx, by = x1 * w, -y1 * h, x2 * w, -y2 * h
    local pieces = 1
    if dashed then
      local len = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
      pieces = math.min(80, math.max(1, math.floor(len / (12 / (scale > 0 and scale or 1)))))
    end
    for k = 0, pieces - 1, dashed and 2 or 1 do
      local t1, t2 = k / pieces, (k + 1) / pieces
      li = li + 1
      local line = routeLines[li]
      if not line then
        line = routeFrame:CreateLine(nil, "OVERLAY")
        routeLines[li] = line
      end
      line:SetColorTexture(r, g, b, alpha)
      line:SetThickness(thick)
      line:SetStartPoint("TOPLEFT", canvas, ax + (bx - ax) * t1, ay + (by - ay) * t1)
      line:SetEndPoint("TOPLEFT", canvas, ax + (bx - ax) * t2, ay + (by - ay) * t2)
      line:Show()
    end
  end
  local TV = WF.Travel
  -- mit Fluegen und Schiffen: jeder Abschnitt fuer sich (gelb laufen, blau fliegen, gestrichelt fahren)
  local function legLines(legs)
    for _, l in ipairs(legs) do
      local m1, a1, b1 = TV.MapPos(l.a)
      local m2, a2, b2 = TV.MapPos(l.b)
      local x1, y1, x2, y2
      if m1 then x1, y1 = CanvasPos(m1, a1, b1) end
      if m2 then x2, y2 = CanvasPos(m2, a2, b2) end
      if x1 and x2 then
        if l.kind == "walk" then seg(x1, y1, x2, y2, 1, 0.82, 0)
        elseif l.kind == "fly" then seg(x1, y1, x2, y2, 0.35, 0.75, 1)
        else seg(x1, y1, x2, y2, 0.75, 0.9, 1, true) end
      end
      if not (x1 and x2) then
        miss[#miss + 1] = l.kind .. " " .. tostring(m1) .. (x1 and "" or "!") .. ">" .. tostring(m2) .. (x2 and "" or "!")
      end
    end
  end
  -- von dir zum ersten Stopp
  local first = stops[1]
  if first.legs and TV then
    legLines(first.legs)
  elseif C_Map and C_Map.GetBestMapForUnit then
    local pm = C_Map.GetBestMapForUnit("player")
    local pp = pm and C_Map.GetPlayerMapPosition(pm, "player")
    if pp then
      local px, py = pp:GetXY()
      local x1, y1
      if px then x1, y1 = CanvasPos(pm, px, py) end
      local x2, y2 = CanvasPos(first.mapID, first.x, first.y)
      if x1 and x2 then seg(x1, y1, x2, y2, 1, 0.82, 0) end
      if not (x1 and x2) then miss[#miss + 1] = "you " .. tostring(pm) .. (x1 and "" or "!") .. ">" .. tostring(first.mapID) .. (x2 and "" or "!") end
    end
  end
  for i = 1, #stops - 1 do
    local s1, s2 = stops[i], stops[i + 1]
    if s2.legs and TV then
      legLines(s2.legs)
    elseif s1.pt and s2.pt and s1.pt.inst == s2.pt.inst then
      local x1, y1 = CanvasPos(s1.mapID, s1.x, s1.y)
      local x2, y2 = CanvasPos(s2.mapID, s2.x, s2.y)
      if x1 and x2 then seg(x1, y1, x2, y2, 1, 0.82, 0) end
    end
  end
  if WritFinderDB.debug then
    local info = "route on map " .. tostring(WorldMapFrame:GetMapID())
      .. ((OM and OM.IsStitched and OM.IsStitched()) and " (OpenMap stitched)" or "")
      .. ": " .. #stops .. " stops, first via " .. (first.legs and (#first.legs .. " legs") or "a straight line")
      .. ", " .. li .. " lines" .. (WF.Travel and "" or ", no travel data")
      .. (#miss > 0 and (", not drawn: " .. table.concat(miss, ", ") .. " (! = not placeable)") or "")
    if info ~= WF.lastRouteInfo then WF.lastRouteInfo = info; WF.Debug(info) end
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
  if WF.QuestDone(id - WF.WRIT_QUEST) then
    e[#e + 1] = { title = true, text = "|cff00ff00Completed on this character|r" }
  else
    local done = IsDone(id)
    e[#e + 1] = { text = done and "Clear 'completed' mark" or "|TInterface\\RaidFrame\\ReadyCheck-Ready:12:12:0:0|t Mark as completed",
      func = function() SetDone(id, not done) end }
  end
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

WF.OpenMenu = OpenPinMenu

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
    for id in pairs(WF.ShopList()) do
      if not IsDone(id) and TargetName(id) then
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
      local done = IsDone(id)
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
  local nShop = 0
  for _ in pairs(shopIds) do nShop = nShop + 1 end
  stops = OrderStops(stops)
  if WritFinderDB.debug then
    local info = "pins: " .. nShop .. " shop writs, " .. #order .. " places, " .. #stops .. " route stops"
      .. (stops[1] and (stops[1].legs and (", travel route (" .. WF.Travel.Clock(WF.routeTotal) .. ")") or ", no travel route") or "")
      .. (hbd and "" or ", no HereBeDragons")
    if info ~= WF.lastStopInfo then WF.lastStopInfo = info; WF.Debug(info) end
  end
  for i, st in ipairs(stops) do st.group.routeIndex = i end
  WF.routeStops = stops
  WF.routeOrder, WF.routeStop = {}, {}
  for i, st in ipairs(stops) do
    for _, w in ipairs(st.group.writs) do
      if w.shop then WF.routeOrder[w.id], WF.routeStop[w.id] = i, st end
    end
  end

  -- (abgefangen: ein Fehler hier liess bisher Badges, Symbole und Linien still verschwinden)
  local okPins, errPins = pcall(function()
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
    -- Flugmeister und Anleger auf dem Weg (Travel.lua)
    if WF.Travel and #stops > 0 then
      local ok, n = pcall(WF.Travel.AddHubPins, hbd, WF, stops, showFlag)
      local info = "route: " .. #stops .. " stops, " .. (ok and tostring(n) or ("error " .. tostring(n))) .. " flight/ship icons"
        .. (stops[1].legs and "" or ", no travel route")
      if info ~= WF.lastPinInfo then WF.lastPinInfo = info; WF.Debug(info) end
    end
  end
  end)
  if not okPins then WF.Debug("map icons error: " .. tostring(errPins)) end
  HookRoute()
  local okDraw, errDraw = pcall(WF.DrawRoute, WF)
  if not okDraw then WF.Debug("route line error: " .. tostring(errDraw)) end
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
  -- Preisfilter: leuchtet, solange er aktiv ist; Klick oeffnet das Fenster an der Karte
  pcall(OM.RegisterMenuToggle, "WritFinder", {
    id = "writprice",
    label = "Price filter",
    get = function() return PF.On() end,
    set = function() WF:TogglePriceMenu() end,
    icon = "Interface\\Icons\\INV_Misc_Coin_01",
    tab = "show",
    section = "WritFinder",
    onRightClick = function() WF:ClearPriceFilter() end,
    rightClickTip = "clear the price filter",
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
  local id = questID and questID + WF.WRIT_QUEST
  if not (id and id >= FIRST_WRIT and id <= LAST_WRIT and TierOf(id) and TargetName(id)) then id = nil end
  if not id and questID and C_QuestLog and C_QuestLog.GetTitleForQuestID then
    local ok, title = pcall(C_QuestLog.GetTitleForQuestID, questID)
    if ok and title then id = WritIDByTitle(title) end
  end
  local p = WF.pendingWrit
  if not id and p and GetTime and (GetTime() - p.t) < 120 then id = p.id end
  WF.pendingWrit = nil
  if not id then return end
  SetDone(id, true)
  if WritFinderDB.shop[id] then
    WritFinderDB.shop[id] = nil
    Print((TargetName(id) or "Writ") .. " removed from your shopping list.")
  end
  WF:UpdatePins()
  local left = select(2, WF.DoneCount()) - WF.DoneCount()
  Print((TargetName(id) or "Writ") .. " completed. " .. left .. " writs left on this character.")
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
      WF:StartGoneCheck(list, fromShop, true)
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

function WF.WritClick(r)
  if not WF.ahOpen then Print("Open the auction house first.") return end
  if WF.ItemMissing(r) then
    Print((r.target or "The item") .. " is not on the AH - writ not searched, so you don't buy a writ without its item.")
    return
  end
  WF:SearchAH({ WritItemName(r) })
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

-- 1-Pixel-Rahmen fuer Popups
function WF.Outline(f)
  local sides = { { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }
  for i, s in ipairs(sides) do
    local t = f:CreateTexture(nil, "BORDER")
    t:SetColorTexture(0.6, 0.6, 0.6, 1)
    t:SetPoint(s[1])
    t:SetPoint(s[2])
    if i <= 2 then t:SetHeight(1) else t:SetWidth(1) end
  end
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
  local stop = WF.routeStop and WF.routeStop[r.id]
  if stop and stop.secs and WF.Travel then
    local from = (WF.routeOrder[r.id] == 1) and "from where you are" or "from the stop before"
    GameTooltip:AddLine("Getting there: " .. (stop.hint or "walk or ride") .. " (about " .. WF.Travel.Clock(stop.secs) .. " " .. from .. ")", 0.55, 0.8, 1, true)
    if stop.flyCost and stop.flyCost > 0 then GameTooltip:AddDoubleLine("Flight cost:", Money(stop.flyCost), 0.55, 0.8, 1, 1, 1, 1) end
  end
  if r.gold then GameTooltip:AddDoubleLine("Quest gold:", "up to " .. Money(r.gold) .. " (subtracted)", 1, 0.82, 0, 1, 1, 1) end
  if r.done then GameTooltip:AddLine("Completed: this character can't turn it in again.", 0.2, 1, 0.2, true) end
  if r.hard then GameTooltip:AddLine("Marked as HARD.", 1, 0.25, 0.25) end
  if r.haveWrit then GameTooltip:AddLine("You already have the writ: " .. WF.HaveText(r.id, 1, "in your bags"), 0, 1, 0) end
  if r.haveItem then
    local iid = IDByName(r.target)
    GameTooltip:AddLine("You already have the item: " .. (iid and WF.HaveText(iid, r.qty, "in your bags") or ""), 0, 1, 0)
  end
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
  row.btnWrit = ActionButton(746, WF.WritTip, WF.WritClick)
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
      if WF.QuestDone(r.id - WF.WRIT_QUEST) then
        Print(r.target .. " is completed on this character, so the mark can't be cleared.")
      else
        SetDone(r.id, not IsDone(r.id))
        Print(r.target .. (IsDone(r.id) and " marked as completed." or " is no longer marked as completed."))
      end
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
  local writOK = WF.ahOpen and not WF.ItemMissing(r)
  row.btnWrit.tex:SetDesaturated(not writOK)
  row.btnWrit:SetAlpha(writOK and 1 or 0.5)
  local itemID = IDByName(r.target)
  row.btnItem.tex:SetTexture(ItemIcon(itemID) or ICON_UNKNOWN)
  row.btnItem.tex:SetDesaturated(not WF.ahOpen)
  row.btnItem:SetAlpha(WF.ahOpen and 1 or 0.5)
  local grey = not r.total
  local dim = r.done and 0.45 or (grey and 0.6 or 1)
  for _, fs in pairs(row.cols) do fs:SetAlpha(dim) end
  row.icon:SetAlpha(dim)
  local c = row.cols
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
  c.writ:SetText(r.haveWrit and WF.HaveText(r.id, 1) or Money(r.writPrice))
  local itemTxt
  if r.haveItem then
    local iid = IDByName(r.target)
    itemTxt = iid and WF.HaveText(iid, r.qty) or "|cff00ff00you have it|r"
  elseif r.itemPrice then
    itemTxt = (r.crafted and ("|T" .. ProfIcon(r.craft and r.craft.prof) .. ":12:12:0:0:64:64:5:59:5:59|t ") or "") ..
      Money(r.itemPrice) .. (r.qty > 1 and (" x" .. r.qty) or "")
  elseif WF.JustGone(itemID) then itemTxt = "|cffff6060sold out|r"
  else itemTxt = "|cffff6060not on AH|r" end
  c.item:SetText(itemTxt)
  c.total:SetText(r.total and Money(r.total) or "|cff888888-|r")
  local loc = r.loc
  local zoneTxt = (loc.subzone and loc.subzone ~= loc.zone) and loc.subzone or (loc.zone or UNKNOWN_ZONE)
  local zc = (loc.source == "gelernt" or loc.source == "questie" or loc.source == "builtin") and "|cffffffff"
    or (loc.source == "ungefaehr" and "|cffffd100" or "|cff999999")
  c.zone:SetText(zc .. zoneTxt .. "|r")
end

------------------------------------------------------------------------
-- Preisfilter-Fenster (Writs-Tab und OpenMap)
------------------------------------------------------------------------

function WF:PriceFilterChanged()
  WF:Refresh()
  WF:UpdatePins()
  local OM = _G.OpenMapAPI
  if OM and OM.RefreshMenuToggles then pcall(OM.RefreshMenuToggles) end
  if PF.menu and PF.menu:IsShown() then PF.menu:Sync() end
end

function WF:ClearPriceFilter()
  local f = Filter()
  f.maxPrice, f.rate = nil, nil
  WF:PriceFilterChanged()
end

-- anchor = Button im Fenster; ohne anchor (von der Karte) an der Maus
function WF:TogglePriceMenu(anchor)
  if not PF.menu then
    local m = CreateFrame("Frame", "WritFinderPriceMenu", UIParent)
    m:SetFrameStrata("FULLSCREEN_DIALOG")
    m:SetClampedToScreen(true)
    m:EnableMouse(true)
    m:SetSize(300, 200)
    SetFlatBg(m, 0.05, 0.05, 0.05, 0.95)
    WF.Outline(m)
    local title = NewLabel(m, "GameFontNormal", "Price filter")
    title:SetPoint("TOPLEFT", 10, -9)
    local close = CreateFrame("Button", nil, m, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)

    -- Hoechstpreis
    local ml = NewLabel(m, "GameFontHighlightSmall", "Max per writ (writ + item):")
    ml:SetPoint("TOPLEFT", 10, -32)
    local eb = CreateFrame("EditBox", nil, m, "InputBoxTemplate")
    eb:SetSize(46, 18)
    eb:SetPoint("LEFT", ml, "RIGHT", 12, 0)
    eb:SetAutoFocus(false)
    eb:SetMaxLetters(6)
    local gl = NewLabel(m, "GameFontHighlightSmall", "g")
    gl:SetPoint("LEFT", eb, "RIGHT", 3, 0)
    eb:SetScript("OnEnterPressed", function(self)
      local g = tonumber(((self:GetText() or ""):gsub(",", ".")))
      Filter().maxPrice = (g and g > 0) and math.floor(g * 10000 + 0.5) or nil
      self:ClearFocus()
      WF:PriceFilterChanged()
    end)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus(); m:Sync() end)
    m.eb = eb
    local prev
    for _, g in ipairs({ 1, 2, 5, 10, false }) do
      local b = CreateFrame("Button", nil, m, "UIPanelButtonTemplate")
      b:SetSize(g and 44 or 50, 20)
      b:SetText(g and (g .. "g") or "any")
      if prev then b:SetPoint("LEFT", prev, "RIGHT", 4, 0) else b:SetPoint("TOPLEFT", 10, -52) end
      b:SetScript("OnClick", function()
        Filter().maxPrice = g and g * 10000 or nil
        WF:PriceFilterChanged()
      end)
      prev = b
    end

    -- Preiskategorien wie auf den Karten-Symbolen
    local rl = NewLabel(m, "GameFontHighlightSmall", "Price rating (gold per rep, compared to all writs):")
    rl:SetPoint("TOPLEFT", 10, -84)
    m.rate = {}
    for i, r in ipairs(RATING) do
      local cb = NewCheck(m, RatingShort(r), true, function(on)
        local f = Filter()
        f.rate = f.rate or {}
        f.rate[i] = on
        WF:PriceFilterChanged()
      end)
      cb:SetPoint("TOPLEFT", 6 + ((i - 1) % 3) * 96, -98 - math.floor((i - 1) / 3) * 22)
      m.rate[i] = cb
    end

    m.plan = NewCheck(m, "Show these writs on the map", false, function(on)
      WritFinderDB.planMode = on
      if frame and frame.planSwitch then frame.planSwitch:Update() end
      WF:PriceFilterChanged()
    end)
    m.plan:SetPoint("TOPLEFT", 6, -146)

    local reset = CreateFrame("Button", nil, m, "UIPanelButtonTemplate")
    reset:SetSize(80, 20)
    reset:SetPoint("BOTTOMRIGHT", -10, 8)
    reset:SetText("Reset")
    reset:SetScript("OnClick", function() WF:ClearPriceFilter() end)

    function m:Sync()
      local f = Filter()
      self.eb:SetText(f.maxPrice and tostring(f.maxPrice / 10000) or "")
      for i, cb in ipairs(self.rate) do cb:SetChecked(not (f.rate and f.rate[i] == false)) end
      self.plan:SetChecked(WritFinderDB.planMode and true or false)
    end
    tinsert(UISpecialFrames, "WritFinderPriceMenu")
    m:Hide()
    PF.menu = m
  end
  if PF.menu:IsShown() then PF.menu:Hide() return end
  if zoneMenu then zoneMenu:Hide() end
  if WF.donePopup then WF.donePopup:Hide() end
  if WF.planZoneMenu then WF.planZoneMenu:Hide() end
  PF.menu:ClearAllPoints()
  PF.menu.fromWindow = anchor and true or false
  if anchor then
    PF.menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
  else
    local x, y = GetCursorPosition()
    local s = UIParent:GetEffectiveScale()
    PF.menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s + 12, y / s - 12)
  end
  PF.menu:Sync()
  PF.menu:Show()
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
  GameTooltip:AddDoubleLine("Crate:", r.haveCrate and WF.HaveText(r.id, 1) or (r.cratePrice and Money(r.cratePrice) or "|cffff6060not on AH|r"), 1, 0.82, 0, 1, 1, 1)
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
  if r.haveCrate then GameTooltip:AddLine("You already have the crate: " .. WF.HaveText(r.id, 1, "in your bags"), 0, 1, 0) end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine("Bundles (one is enough):", 1, 0.82, 0)
  local partial
  for _, o in ipairs(r.opts) do
    local left = (o.isBest and "|cff00ff00> |r" or "   ") .. o.qty .. "x " .. ItemLabel(o.itemID)
    if o.have and o.have > 0 then left = left .. " " .. WF.HaveCount(o.itemID, math.min(o.have, o.qty)) end
    local right
    if o.broken then right = "|cffff6060bugged|r"
    elseif o.cost == 0 then right = WF.HaveText(o.itemID, o.qty)
    elseif o.cost and o.have and o.have > 0 then
      right = "|cffffd100" .. o.need .. "x|r " .. Money(o.cost)
      partial = partial or o
    elseif o.cost then right = Money(o.cost)
    else right = "|cffff6060not on AH|r" end
    GameTooltip:AddDoubleLine(left, right, 1, 1, 1, 1, 1, 1)
  end
  if partial then
    local unit = PriceByID(partial.itemID)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("|cffffd100Yellow amounts:|r only what you still need is counted, the rest is in your bags or bank.", 1, 1, 1, true)
    if unit then
      GameTooltip:AddDoubleLine("All " .. partial.qty .. "x on the AH would cost:", Money(unit * partial.qty), 1, 0.82, 0, 1, 1, 1)
    end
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
    if r.haveCrate then c.crateP:SetText(WF.HaveText(r.id, 1))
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
  if r.haveCrate then c.crateP:SetText(WF.HaveText(r.id, 1))
  elseif r.cratePrice then c.crateP:SetText(Money(r.cratePrice))
  else c.crateP:SetText("|cffff6060not on AH|r") end
  local b = r.best
  if b then
    if b.cost and b.cost > 0 and b.have and b.have > 0 then
      -- nur der Rest wird bezahlt: sichtbar machen, sonst wirkt das ganze Bundle so billig
      c.bundle:SetText(b.qty .. "x " .. ItemLabel(b.itemID) .. " " .. WF.HaveCount(b.itemID, b.have))
      c.bundleP:SetText("|cffffd100" .. b.need .. "x|r " .. Money(b.cost))
    else
      c.bundle:SetText(b.qty .. "x " .. ItemLabel(b.itemID))
      c.bundleP:SetText(b.cost == 0 and WF.HaveText(b.itemID, b.qty) or Money(b.cost))
    end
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
  frame.colBtn:SetShown(t == "writs" or t == "crates" or t == "shop")
  if frame.doneInfo then frame.doneInfo:SetShown(t == "writs" or t == "shop" or t == "rep") end
  WF:PlaceStatus()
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
  if WF.donePopup and not (t == "writs" or t == "shop" or t == "rep") then WF.donePopup:Hide() end
  WF:Refresh()
  WF:UpdatePins()
end

-- Filterleiste: in Writs, Crates und Shopping gleich gross und an derselben Stelle.
-- Zwei Zeilen; links die Bezeichnung, ab x=52 die Schalter, ab x=524 die rechte Gruppe.
WF.BAR_ROW = { -16, -41 }
function WF.FilterBar(p)
  local bar = WF.MakeCard(p, 0.6)
  bar:SetPoint("TOPLEFT", 14, -4)
  bar:SetPoint("TOPRIGHT", -14, -4)
  bar:SetHeight(58)
  local d = bar:CreateTexture(nil, "ARTWORK")
  d:SetColorTexture(1, 1, 1, 0.06)
  d:SetPoint("TOPLEFT", 8, -29)
  d:SetPoint("TOPRIGHT", -8, -29)
  d:SetHeight(1)
  p.filterFrame = bar
  return bar
end

function WF.BarName(bar, row, text)
  local l = NewLabel(bar, "GameFontNormalSmall", text)
  l:SetPoint("LEFT", bar, "TOPLEFT", 12, WF.BAR_ROW[row])
  return l
end

-- Schalter nacheinander in einer Zeile (prev = vorheriger Schalter, sonst ab x)
function WF.BarPlace(bar, row, cb, prev, x)
  if prev then
    cb:SetPoint("LEFT", prev.label, "RIGHT", 14, -1)
  else
    cb:SetPoint("LEFT", bar, "TOPLEFT", x or 52, WF.BAR_ROW[row])
  end
  return cb
end

function WF.BarTip(w, title, text)
  w:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
    GameTooltip:SetText(title, 1, 1, 1)
    local t = type(text) == "function" and text() or text
    if t then GameTooltip:AddLine(t, nil, nil, nil, true) end
    GameTooltip:Show()
  end)
  w:SetScript("OnLeave", function() GameTooltip:Hide() end)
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
    if PF.menu and PF.menu.fromWindow then PF.menu:Hide() end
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

  -- Fortschritt: wie viele Writs dieser Charakter schon abgegeben hat (jeder geht nur einmal).
  -- Mittig oben als Plakette; die gruene Fuellung zeigt den Anteil.
  local rs = WF.MakeCard(frame, 0.9)
  rs:SetSize(200, 24)
  rs:SetPoint("TOP", frame, "TOP", 0, -26)
  if rs.SetBackdropBorderColor then rs:SetBackdropBorderColor(1, 0.82, 0, 0.9) end
  rs.fill = rs:CreateTexture(nil, "BORDER")
  rs.fill:SetPoint("TOPLEFT", 4, -4)
  rs.fill:SetPoint("BOTTOMLEFT", 4, 4)
  rs.fill:SetColorTexture(0.15, 0.75, 0.25, 0.45)
  rs.icon = rs:CreateTexture(nil, "OVERLAY")
  rs.icon:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
  rs.icon:SetSize(14, 14)
  rs.text = rs:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  rs.text:SetPoint("CENTER", 9, 0)
  rs.icon:SetPoint("RIGHT", rs.text, "LEFT", -4, 0)
  function rs:Update()
    local n, all = WF.DoneCount()
    self.text:SetText(string.format("Writs done  |cffffffff%d|r |cff999999/ %d|r", n, all))
    local w = math.max(160, math.floor((self.text:GetStringWidth() or 120) + 48))
    self:SetWidth(w)
    local frac = (all > 0) and (n / all) or 0
    self.fill:SetWidth(math.max(0.01, (w - 8) * frac))
    self.fill:SetShown(frac > 0)
    if WF.donePopup and WF.donePopup:IsShown() then WF.donePopup.Paint() end
  end
  rs:SetScript("OnShow", function(self) self:Update() end)
  rs:EnableMouse(true)
  rs.hl = rs:CreateTexture(nil, "HIGHLIGHT")
  rs.hl:SetPoint("TOPLEFT", 3, -3)
  rs.hl:SetPoint("BOTTOMRIGHT", -3, 3)
  rs.hl:SetColorTexture(1, 0.82, 0, 0.12)
  rs:SetScript("OnMouseUp", function(self)
    GameTooltip:Hide()
    WF:ToggleDoneList(self)
  end)
  rs:SetScript("OnEnter", function(self)
    local n, all, per = WF.DoneCount()
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:SetText("Completed writs")
    GameTooltip:AddLine("Each Craftsman's Writ can be turned in once per character. Completed writs are hidden unless 'show completed' is ticked.", 1, 1, 1, true)
    for _, t in ipairs({ "J", "E", "A" }) do
      GameTooltip:AddDoubleLine(TIER_COLOR[t] .. TIER_NAME[t] .. "|r", per[t][1] .. " / " .. per[t][2], 1, 1, 1, 1, 1, 1)
    end
    GameTooltip:AddDoubleLine("All", n .. " / " .. all, 1, 0.82, 0, 1, 0.82, 0)
    GameTooltip:AddLine("Click to see the list.", 0.5, 0.8, 1)
    GameTooltip:Show()
  end)
  rs:SetScript("OnLeave", function() GameTooltip:Hide() end)
  rs:Update()
  frame.doneInfo = rs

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

  local sep = frame:CreateTexture(nil, "ARTWORK")
  sep:SetColorTexture(1, 0.82, 0, 0.25)
  sep:SetPoint("TOPLEFT", 14, -86)
  sep:SetPoint("TOPRIGHT", -14, -86)
  sep:SetHeight(1)

  local Bar, RowName, Place, Tip = WF.FilterBar, WF.BarName, WF.BarPlace, WF.BarTip
  local ROW = WF.BAR_ROW

  ----------------------------------------------------------------------
  -- Tab Writs
  ----------------------------------------------------------------------
  local wp = CreateFrame("Frame", nil, frame)
  wp:SetPoint("TOPLEFT", 0, -88)
  wp:SetPoint("BOTTOMRIGHT", 0, 0)
  frame.wp = wp

  local wpf = Bar(wp)
  RowName(wpf, 1, "Tier")
  local prev
  for _, t in ipairs({ "J", "E", "A" }) do
    prev = Place(wpf, 1, NewCheck(wpf, TIER_COLOR[t] .. TIER_NAME[t] .. "|r", f[t], function(on)
      Filter()[t] = on
      WF:Refresh()
      WF:UpdatePins()
    end), prev)
  end
  local doneCb = NewCheck(wpf, "show completed", f.showDone, function(on)
    Filter().showDone = on
    WF:Refresh()
    WF:UpdatePins()
  end)
  doneCb:SetPoint("LEFT", prev.label, "RIGHT", 28, -1)
  wp.doneCb = doneCb
  Tip(doneCb, "Show completed writs", "Each writ can only be turned in once per character. Completed ones are hidden in the list, on the map and on the shopping list; tick this to see them (dimmed, with a green check).")

  local priceBtn = CreateFrame("Button", nil, wpf, "UIPanelButtonTemplate")
  priceBtn:SetSize(150, 20)
  local pfs = priceBtn:GetFontString()
  if pfs then
    pfs:SetWidth(138)
    if pfs.SetWordWrap then pfs:SetWordWrap(false) end
  end
  priceBtn:SetPoint("RIGHT", wpf, "TOPRIGHT", -8, ROW[1])
  priceBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  priceBtn:SetScript("OnClick", function(self, button)
    if button == "RightButton" then WF:ClearPriceFilter() else WF:TogglePriceMenu(self) end
  end)
  priceBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:SetText("Price filter", 1, 1, 1)
    GameTooltip:AddLine("Now: " .. PF.Text(), 1, 0.82, 0)
    GameTooltip:AddLine("Only writs up to a price, or only some price ratings. Works for the list and for the writs on the map. Right-click to clear.", nil, nil, nil, true)
    GameTooltip:Show()
  end)
  priceBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  wp.priceBtn = priceBtn

  local zoneBtn = WF.ZoneButton(wpf, 20, function() return Filter().zones end, function(self) WF:ToggleZoneMenu(self) end)
  zoneBtn:SetPoint("RIGHT", priceBtn, "LEFT", -6, 0)
  wp.zoneBtn = zoneBtn

  RowName(wpf, 2, "Show")
  local missCb = Place(wpf, 2, NewCheck(wpf, "also without item on AH", f.showMissing, function(on)
    Filter().showMissing = on
    WF:Refresh()
    WF:UpdatePins()
  end))
  local hardCb = Place(wpf, 2, NewCheck(wpf, "hide hard turn-ins", f.hideHard, function(on)
    Filter().hideHard = on
    WF:Refresh()
    WF:UpdatePins()
  end), missCb)
  wp.hardCb = hardCb
  local craftCb = Place(wpf, 2, NewCheck(wpf, "|T" .. ICON_CRAFT .. ":14:14:0:0:64:64:5:59:5:59|t Use my crafting", WritFinderDB.useCrafting, function(on)
    WritFinderDB.useCrafting = on
    WF:Refresh()
    WF:UpdatePins()
  end), hardCb)
  wp.craftCb = craftCb
  Tip(craftCb, "Use my crafting", function()
    return "Uses the crafting cost when it is cheaper than the AH. Recipes known: " .. (craftCb.profs or "open your profession window once") .. "."
  end)

  -- rechts: Karte
  local mapCb = NewCheck(wpf, "Selection on map", WritFinderDB.mapPins, function(on)
    WritFinderDB.mapPins = on
    WF:UpdatePins()
    local OM = _G.OpenMapAPI
    if OM and OM.RefreshMenuToggles then pcall(OM.RefreshMenuToggles) end
  end)
  Place(wpf, 2, mapCb, nil, 524)
  Tip(mapCb, "Selection on map", "Shows WritFinder's icons on the map: the writ you picked, your shopping list and its route, and the arrow. Off hides all of them.")
  wp.mapCb = mapCb
  local sw = Place(wpf, 2, NewCheck(wpf, "Show all writs on map", WritFinderDB.planMode, function(on)
    WritFinderDB.planMode = on
    WF:UpdatePins()
    if PF.menu and PF.menu:IsShown() then PF.menu:Sync() end
    local OM = _G.OpenMapAPI
    if OM and OM.RefreshMenuToggles then pcall(OM.RefreshMenuToggles) end
  end), mapCb)
  function sw:Update() self:SetChecked(WritFinderDB.planMode and true or false) end
  Tip(sw, "Show all writs on map", "Every writ in the current list gets a badge on the world map, also with this window closed.")
  frame.planSwitch = sw

  local wh = MakeHeader(wp, COLS)
  wh:SetPoint("TOPLEFT", 14, -68)
  wp.header = wh
  wp.list = MakeList(wp, "WritFinderScroll")

  ----------------------------------------------------------------------
  -- Tab Crates
  ----------------------------------------------------------------------
  local cp = CreateFrame("Frame", nil, frame)
  cp:SetPoint("TOPLEFT", 0, -88)
  cp:SetPoint("BOTTOMRIGHT", 0, 0)
  frame.cp = cp

  local cpf = Bar(cp)
  RowName(cpf, 1, "Tier")
  prev = nil
  for _, t in ipairs({ "AP", "JM", "EX", "AR" }) do
    prev = Place(cpf, 1, NewCheck(cpf, CRATE_TIER_COLOR[t] .. CRATE_TIER_NAME[t] .. "|r", cf[t], function(on)
      CFilter()[t] = on
      WF:Refresh()
    end), prev)
  end
  local rcCb = NewCheck(cpf, "|cffffd100sort by crate price only|r", cf.receipt, function(on)
    CFilter().receipt = on
    WF:Refresh()
  end)
  Place(cpf, 1, rcCb, nil, 524)

  RowName(cpf, 2, "Show")
  prev = Place(cpf, 2, NewCheck(cpf, "gathered", cf.gathered, function(on)
    CFilter().gathered = on
    WF:Refresh()
  end))
  prev = Place(cpf, 2, NewCheck(cpf, "crafted", cf.crafted, function(on)
    CFilter().crafted = on
    WF:Refresh()
  end), prev)
  prev = Place(cpf, 2, NewCheck(cpf, "only for my level", cf.myLevel, function(on)
    CFilter().myLevel = on
    WF:Refresh()
  end), prev)
  Place(cpf, 2, NewCheck(cpf, "also crates not on AH", cf.showMissing, function(on)
    CFilter().showMissing = on
    WF:Refresh()
  end), prev)

  local ch = MakeHeader(cp, CCOLS)
  cp.header = ch
  ch:SetPoint("TOPLEFT", 14, -68)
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
  for _, p in ipairs({ frame.wp, frame.cp, frame.sp }) do
    p.filterFrame:SetShown(not collapsed)
    -- darunter: Ueberschrift (Status, z. B. Anzahl der Combos), Spaltenkoepfe, Liste
    local top = collapsed and -4 or -66
    p.header:ClearAllPoints()
    p.header:SetPoint("TOPLEFT", 14, top - 18)
    p.list.sf:ClearAllPoints()
    p.list.sf:SetPoint("TOPLEFT", 14, top - 38)
    p.list.sf:SetPoint("BOTTOMRIGHT", -34, p.listBottom or 40)
  end
  WF:PlaceStatus()
  if zoneMenu then zoneMenu:Hide() end
  if WF.planZoneMenu then WF.planZoneMenu:Hide() end
end

-- Liste der erledigten (oder offenen) Writs, aufgeklappt unter "Writs done"
function WF:ToggleDoneList(anchor)
  local m = WF.donePopup
  if m and m:IsShown() then m:Hide() return end
  if not m then
    local COLW, ROWH = 252, 16
    m = CreateFrame("Frame", "WritFinderDoneList", frame, BackdropTemplateMixin and "BackdropTemplate" or nil)
    m:SetFrameStrata("FULLSCREEN_DIALOG")
    m:EnableMouse(true)
    m:SetClampedToScreen(true)
    if m.SetBackdrop then
      m:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
      })
      m:SetBackdropColor(0.04, 0.04, 0.04, 1)
      m:SetBackdropBorderColor(1, 0.82, 0, 0.9)
    end
    local solid = m:CreateTexture(nil, "BACKGROUND", nil, -8)
    solid:SetPoint("TOPLEFT", 3, -3)
    solid:SetPoint("BOTTOMRIGHT", -3, 3)
    solid:SetColorTexture(0.04, 0.04, 0.04, 1)
    tinsert(UISpecialFrames, "WritFinderDoneList")
    m:SetSize(3 * COLW + 44, 420)

    m.title = NewLabel(m, "GameFontNormal")
    m.title:SetPoint("TOPLEFT", 12, -11)
    local close = CreateFrame("Button", nil, m, "UIPanelCloseButton")
    close:SetSize(24, 24)
    close:SetPoint("TOPRIGHT", -3, -3)

    -- Umschalter: erledigt / offen
    m.mode = "done"
    m.chips = {}
    local px = 12
    for i, key in ipairs({ "done", "open" }) do
      local c = CreateFrame("Button", nil, m, BackdropTemplateMixin and "BackdropTemplate" or nil)
      if c.SetBackdrop then
        c:SetBackdrop({
          bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
          edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
          tile = true, tileSize = 16, edgeSize = 10,
          insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
      end
      c.text = NewLabel(c, "GameFontHighlightSmall")
      c.text:SetPoint("CENTER")
      c:SetSize(110, 22)
      c:SetPoint("TOPLEFT", px, -32)
      px = px + 116
      local hl = c:CreateTexture(nil, "HIGHLIGHT")
      hl:SetPoint("TOPLEFT", 2, -2)
      hl:SetPoint("BOTTOMRIGHT", -2, 2)
      hl:SetColorTexture(1, 0.82, 0, 0.1)
      c.key = key
      c:SetScript("OnClick", function(self) m.mode = self.key; m.Paint() end)
      m.chips[i] = c
    end

    local sf = CreateFrame("ScrollFrame", "WritFinderDoneScroll", m, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 12, -64)
    sf:SetPoint("BOTTOMRIGHT", -30, 12)
    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(3 * COLW, 10)
    sf:SetScrollChild(content)
    m.heads, m.cols = {}, {}
    for c, t in ipairs({ "J", "E", "A" }) do
      local h = NewLabel(content, "GameFontNormalSmall")
      h:SetPoint("TOPLEFT", (c - 1) * COLW + 2, -2)
      m.heads[t] = h
      m.cols[t] = { x = (c - 1) * COLW, rows = {} }
    end
    function m.Row(t, i)
      local col = m.cols[t]
      local r = col.rows[i]
      if not r then
        r = {}
        r.name = NewLabel(content, "GameFontHighlightSmall")
        r.name:SetPoint("TOPLEFT", col.x + 2, -20 - (i - 1) * ROWH)
        r.name:SetWidth(COLW - 96)
        r.name:SetJustifyH("LEFT")
        if r.name.SetWordWrap then r.name:SetWordWrap(false) end
        r.zone = NewLabel(content, "GameFontDisableSmall")
        r.zone:SetPoint("TOPLEFT", col.x + COLW - 92, -20 - (i - 1) * ROWH)
        r.zone:SetWidth(84)
        r.zone:SetJustifyH("LEFT")
        if r.zone.SetWordWrap then r.zone:SetWordWrap(false) end
        col.rows[i] = r
      end
      return r
    end

    function m.Paint()
      local lists, nDone, nAll = { J = {}, E = {}, A = {} }, 0, 0
      for id = FIRST_WRIT, LAST_WRIT do
        local t, target = TierOf(id), TargetName(id)
        if t and target then
          local done = IsDone(id)
          nAll = nAll + 1
          if done then nDone = nDone + 1 end
          if done == (m.mode == "done") then
            local list = lists[t]
            list[#list + 1] = { name = target, zone = Loc(id).zone or UNKNOWN_ZONE }
          end
        end
      end
      m.title:SetText(m.mode == "done" and "Completed writs" or "Writs still open")
      for _, c in ipairs(m.chips) do
        local on = m.mode == c.key
        c.text:SetText(c.key == "done" and ("Done (" .. nDone .. ")") or ("Open (" .. (nAll - nDone) .. ")"))
        if c.SetBackdropColor then
          c:SetBackdropColor(on and 0.25 or 0.08, on and 0.2 or 0.08, on and 0.05 or 0.08, 1)
          c:SetBackdropBorderColor(on and 1 or 0.4, on and 0.82 or 0.4, on and 0 or 0.4, 1)
        end
      end
      local icon = m.mode == "done" and "|TInterface\\RaidFrame\\ReadyCheck-Ready:12:12:0:0|t " or ""
      local most = 0
      for _, t in ipairs({ "J", "E", "A" }) do
        local list = lists[t]
        table.sort(list, function(a, b) return a.name < b.name end)
        m.heads[t]:SetText(TIER_COLOR[t] .. TIER_NAME[t] .. "|r  |cff999999" .. #list .. "|r")
        for i, w in ipairs(list) do
          local r = m.Row(t, i)
          r.name:SetText(icon .. w.name)
          r.zone:SetText(w.zone)
          r.name:Show(); r.zone:Show()
        end
        for i = #list + 1, #m.cols[t].rows do
          m.cols[t].rows[i].name:Hide()
          m.cols[t].rows[i].zone:Hide()
        end
        if #list == 0 then
          local r = m.Row(t, 1)
          r.name:SetText("|cff888888" .. (m.mode == "done" and "none yet" or "all done") .. "|r")
          r.zone:SetText("")
          r.name:Show(); r.zone:Show()
        end
        most = math.max(most, #list, 1)
      end
      content:SetHeight(24 + most * ROWH)
    end
    m:Hide()
    WF.donePopup = m
  end
  if zoneMenu then zoneMenu:Hide() end
  if PF.menu then PF.menu:Hide() end
  if WF.planZoneMenu then WF.planZoneMenu:Hide() end
  m:ClearAllPoints()
  m:SetPoint("TOP", anchor, "BOTTOM", 0, -4)
  m.Paint()
  m:Show()
end

-- Status: in Writs, Crates und Shopping als kleine Ueberschrift unter den Filtern, sonst oben links
function WF:PlaceStatus()
  if not (frame and frame.status and frame.wp) then return end
  local p = ({ writs = frame.wp, crates = frame.cp, shop = frame.sp })[ActiveTab()]
  frame.status:ClearAllPoints()
  if p then
    frame.status:SetParent(p)
    frame.status:SetFontObject("GameFontNormal")
    frame.status:SetPoint("TOPLEFT", p, "TOPLEFT", 18, WritFinderDB.filtersCollapsed and -6 or -68)
  else
    frame.status:SetParent(frame)
    frame.status:SetFontObject("GameFontNormalSmall")
    frame.status:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -35)
  end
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
  wp.zoneBtn:SetText(WF.ZoneText(f.zones))
  wp.priceBtn:SetText("Price: " .. PF.Text())
  wp.mapCb:SetChecked(WritFinderDB.mapPins and true or false)
  wp.hardCb:SetChecked(f.hideHard and true or false)
  wp.doneCb:SetChecked(f.showDone and true or false)
  if frame.doneInfo then frame.doneInfo:Update() end
  wp.craftCb:SetChecked(WritFinderDB.useCrafting and true or false)
  local profs = WF:MyProfessions()
  wp.craftCb.profs = #profs > 0 and table.concat(profs, ", ") or nil

  local rows, missing, hidden, priceHidden, doneHidden, lowTiers = WF:Compute(false)
  local data = {}
  for _, r in ipairs(rows) do data[#data + 1] = r end
  for _, r in ipairs(missing) do
    -- gerade ausverkauft: ausgegraut stehen lassen, statt still zu verschwinden
    if f.showMissing or WF.JustGone(IDByName(r.target)) then data[#data + 1] = r end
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
  if priceHidden and priceHidden > 0 then extra[#extra + 1] = priceHidden .. " outside the price filter" end
  if doneHidden > 0 then extra[#extra + 1] = doneHidden .. " completed hidden" end
  for _, t in ipairs({ "E", "A" }) do
    if lowTiers[t] then extra[#extra + 1] = TIER_NAME[t] .. " from level " .. WF.TIER_LEVEL[t] end
  end
  WF:SetStatus(#rows .. " writ combos" .. (#extra > 0 and ("   |cff999999" .. table.concat(extra, "  ·  ") .. "|r") or ""))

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
    (#extra > 0 and ("   |cff999999" .. table.concat(extra, "  ·  ") .. "|r") or ""))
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
  { key = "J", label = "Journeyman writ", rep = REP.J },
  { key = "E", label = "Expert writ", rep = REP.E },
  { key = "A", label = "Artisan writ", rep = REP.A },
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
  local saved = { J = f.J, E = f.E, A = f.A, zones = f.zones }
  f.J, f.E, f.A, f.zones = true, true, true, {}
  local was = PF.off
  PF.off = true
  local ok, rows = pcall(WF.Compute, WF, true)
  PF.off = was
  f.J, f.E, f.A, f.zones = saved.J, saved.E, saved.A, saved.zones
  -- Billigste bestueckte Crate (fuer Shipping Label und You're Hired!)
  local cf = CFilter()
  local cs = { cf.AP, cf.JM, cf.EX, cf.AR, cf.crafted, cf.gathered, cf.myLevel }
  cf.AP, cf.JM, cf.EX, cf.AR, cf.crafted, cf.gathered, cf.myLevel = true, true, true, true, true, true, true
  local okC, crows = pcall(WF.ComputeCrates, WF)
  cf.AP, cf.JM, cf.EX, cf.AR, cf.crafted, cf.gathered, cf.myLevel = cs[1], cs[2], cs[3], cs[4], cs[5], cs[6], cs[7]
  if okC and crows then for _, c in ipairs(crows) do take("crate", c.total) end end
  -- Jeder Writ geht nur einmal: Liste der einzelnen offenen Angebote, guenstigste zuerst
  local offers = { J = {}, E = {}, A = {}, all = {} }
  if ok and rows then
    for _, r in ipairs(rows) do
      if not r.done then
        local o = { tier = r.tier, total = r.net or r.total, perRep = r.perRep, rep = REP[r.tier] }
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
  "Writs, Crates and Shopping have their filters and options in the same bar at the top. 'Hide filters' folds it away; the filters stay active. The gear button at the top right opens these settings and this help; click it again to go back.",
  "Minimap button: left-click opens or closes the window, right-click opens the shopping list. Drag it around the minimap to move it.",
  "Commands: /writs (window), /writs scan, /writs map (map icons on/off), /writs minimap (show/hide the minimap button), /writs reset (clear prices).",
  " ",
  "|cffffd100Writs tab|r",
  "Lists Craftsman's Writs sorted by gold per reputation: writ price plus the price of the requested item.",
  "Journeyman writs give 175 rep, Expert 225, Artisan 300. Each writ can be turned in only once per character. Expert writs need level 20, Artisan level 35; below that they are left out.",
  "Anything you already have (writ or item) counts as 0 gold. Green 'you have it' means it is in your bags; blue 'in bank' or 'in mail' (bought on the AH, not picked up yet) means you have to fetch it first. 'also without item on AH' shows writs whose item you would have to craft.",
  "'Writs done' at the top of the window shows how many writs this character has turned in; the green fill is your progress. Hover it for each tier, click it for the list of completed writs (or the ones still open). Completed writs are left out of the list, the map, the route and the shopping list; tick 'show completed' to see them.",
  "'Subtract quest gold' (settings above) takes the gold a writ quest pays off its price per rep: up to 1g for Journeyman, 2g 50s for Expert, 6g for Artisan. That is the most it pays, so the real price can be a bit higher. It counts here, in the Rep tab and in the generator.",
  "'Use my crafting': open your profession window once so WritFinder learns your recipes (per character). Then it compares the AH price of each requested item with the cost of crafting it and uses whichever is cheaper. Crafted items show your profession icon in the item column; the row tooltip lists the materials. Materials in your bags count as free, materials you can craft yourself (for example bars from ore) are priced by their cheapest way, and vendor materials use the price WritFinder or Auctionator saw at a vendor. Items you can craft but nobody sells on the AH now appear in the list too.",
  "Each row has three icons on the right: the map icon shows the turn-in on the world map and minimap (click again to hide it), the writ icon searches the writ on the AH, and the item icon searches the requested item on the AH. The AH icons only work while the auction house is open; otherwise they are grey. The writ icon also stays grey while the item is not on the AH and not in your bags, so you don't buy a writ without its item.",
  "Only the selected writ is shown on the map, and only while this window is open. The map badge shows the writ's icon in a blue ring (red for hard turn-ins).",
  "A green check on the right means this character already turned that writ in. WritFinder asks the game, so writs turned in before you installed it count too. Ctrl-click a row to set or clear the check by hand (only for writs the game doesn't list as done).",
  "Right-click a row: marks the turn-in as hard (on the map: right-click menu). 'hide hard turn-ins' removes them from the list. Hard turn-ins get a red circle on the map.",
  "'Price' opens the price filter: a maximum per writ (writ plus item, e.g. 5g) and/or only some price ratings (Great to High, the same scale as on the map). It works for the list and for 'Show all writs on map'; your shopping list is never filtered. With OpenMap the filter also has its own button on the map: click it to open the filter there, right-click to clear it.",
  "'Zones' picks where you want to turn in: one or more zones, or with one click all of Eastern Kingdoms or Kalimdor. The number next to each zone is how many writs it has. It works for the list and for 'Show all writs on map'.",
  "Turn-in locations: saved by you (whenever you talk to a writ customer), from Questie, approximate, or zone only (guide). The tooltip shows which.",
  " ",
  "|cffffd100Shopping tab (plan a route)|r",
  "Plan with the world map open (no auction house needed): tick 'Show all writs on map' (Writs tab, filter bar) to see every listed writ on the map. It stays on until you turn it off, even with this window closed.",
  "Button on the map: open the OpenMap menu, tab 'On the map', section 'WritFinder', and click the star next to 'Writs'. The button then sits on the map's edge next to OpenMap's other buttons: left-click turns the writs on the map on or off, right-click opens WritFinder.",
  "Badge colours: blue ring = normal, red ring = hard turn-in. The ring fills green clockwise from the top as writs there are completed (one of three = a third), fully green when all are done. Hovering a badge shows the total price (writ plus item) and a price rating with five bars: where that writ ranks by gold per rep among all writs on the AH right now (great, good, fair, increased, high price). The rating uses market prices: a writ or item you already carry does not make it look cheaper.",
  "Adding a writ to the shopping list from the map opens the shopping list.",
  "On the map, left-click a badge to put the writ on your shopping list (or take it off). Right-click a badge for a menu: shopping list, hard turn-in, completed, show in WritFinder and a TomTom waypoint. If one customer has several writs, pick the writ first. The menu lists each writ with its total price and a short price rating (Great, Good, Fair, Increased, High), the same scale as the bars in the hover tooltip.",
  "Add writs to your shopping list with the bag icon in a row, or with the badges on the map. Writs on the list get a gold background.",
  "To add several writs at once, press the mouse button on a bag icon, hold it and drag over the other bag icons. The first row decides: if it was not on the list, every row you drag over is added; if it was, they are all removed.",
  "The Shopping tab lists them in route order with what is still to buy. At the auction house, use the writ and item icons there to search.",
  "Anything an AH search from WritFinder does not find is checked once more directly with the auction house; if it really is gone, it counts as sold out. In the Writs tab such a combo stays in the list for a while, greyed out with a red 'sold out', instead of just disappearing. If a writ on your list loses its item (or the writ itself is gone), a short popup tells you, and after OK that writ is taken off the shopping list and the route. 'Show in AH' then searches the rest again, so the other half doesn't show up in the AH list.",
  "On the map, listed writs show a bag on their badge until you have both the writ and the item, then a green check. A yellow line links them in a short route starting near you, with numbers for the order.",
  "'Buy list' (auction house open) checks every writ and item on your list and shows them in a popup: writ on the left, item on the right, with the total. Combos where one half is sold out are skipped and taken off the list. After 'Buy', every purchase needs one click (Blizzard does not allow more), commodities two: buy, then confirm. The item is bought before its writ, so you never end up with a writ whose item is gone. If a price went up, you are asked first. You can bind a key to 'Buy next' under Key Bindings > AddOns > WritFinder. Bought things go to your mailbox and count as 'have' right away.",
  "The route and its badges stay on the map even when this window is closed ('Route on map'). 'Show route' turns the route on and opens the world map. Turned-in writs leave the list automatically.",
  "Party list: 'Share with party' (Shopping tab, top bar) offers a copy of your list to your group. Whoever accepts gets it as their party list, and every change to it is synced with everyone in it. Your own list ('My list') is never touched; switch between the two with the buttons next to it. The copy button next to them copies one list into the other, in either direction; it only adds writs, nothing is removed. Route, map, arrow, Buy list and the bag icons always use the list that is selected. You can also start and edit a party list without a group (click 'Party list'); changes made while you are not in a group are sent when you join one. 'Leave' stops syncing.",
  "With 'Flight paths' and 'Boats, zeppelins, tram' (top of the Shopping tab) the route is ordered by travel time instead of distance: it flies between the flight paths this character has learned and takes boats, zeppelins and the Deeprun Tram where that is faster. On the map, yellow is walking or riding, blue is a flight and dashed is a boat, zeppelin or tram. Flight masters and docks on the route have their own icons; hover one to see what to do there. In the list, a flight or ship icon before the zone means you fly or sail there; the row's tooltip says how and about how long it takes. Times are estimates: walking and riding use straight lines, so mountains and detours are not counted. WritFinder learns your flight paths when you open a flight master's map.",
  "The arrow (Shopping tab, or /writs arrow) points to the next place on your route and says what to do there: walk to a flight master and fly on, take a boat or zeppelin, or turn in. Green means straight ahead, red means behind you. On the world map a line leads from you to the first stop. Drag the arrow to move it, right-click it to hide it.",
  " ",
  "|cffffd100Crates tab|r",
  "Turning in: if you talk to the crate quartermaster (Dokimi for the Horde) with two or more sealed crates in your bags, WritFinder asks whether to turn them all in. Say yes and it accepts and completes the crate quests one after another, then posts a short summary in the chat: crates turned in, Merchant's Favor, reputation, money and items. Hold off by answering no; you can switch the question off in the settings.",
  "Lists Waylaid Crates sorted by gold per Merchant's Favor: crate price plus the cheapest bundle that fills it.",
  "You only need one bundle. What you have in your bags or bank is already subtracted: the bundle price then starts with the amount you still have to buy in yellow (e.g. '8x 5g 20s' for a 20x bundle), and the tooltip shows what the whole bundle would cost on the AH. The bugged 40 Linen Cloth bundle is skipped.",
  "Favor: gathered goods 5 / 10 / 15 / 20, crafted goods 10 / 20 / 30 / 40 (Apprentice to Artisan). A '?' means the Artisan value is expected, not confirmed.",
  "Filled crates give Favor and a little silver, but no reputation. Your very first crate gives a one-time Shipping Label quest: +50 Favor, +2000 rep. After it come You're Hired! (3 more filled crates: +3000 rep, +25 Favor) and Special Deliveries (3 writs: +4000 rep, +30 Favor).",
  "'also crates not on AH' shows what filling a crate would cost, for example one you looted yourself.",
  "'sort by crate price only' is for Forged Delivery Receipts: put one on an EMPTY crate and turn it in for +50 rep (no Favor). Only the crate price counts then, and the unlabeled Waylaid Crate is included. Each receipt also costs 15 Merchant's Favor; that is not included in this list.",
  "With the auction house open: click the Crate column to search the crate, the Bundle column to search the cheapest bundle, Shift-click the Bundle column to search all bundles.",
  "Turn-in: Dokimi near The Crossroads (Horde) or Marcy Baker in Three Corners (Alliance).",
  " ",
  "|cffffd100Rep tab|r",
  "Reads your reputation with your supply faction. Click 'Turn-ins needed' to open the table with how many receipts or writs you need for the next two tiers; closed, the bar shows the cheapest mix for the next tier.",
  "Each writ can be turned in only once, so the writ rows add up the cheapest different writs of that tier you haven't done yet. If there aren't enough on the AH, it says how many are available ('only 5 on AH') and what those cost.",
  "'One-time quests' shows which of Shipping Label, You're Hired! and Special Deliveries this character still has to do, what they need and what the crates cost. Hover the row for details. WritFinder recognizes them by their English names; if it misses one, click the row to tick it off by hand.",
  "Receipt estimates use the cheapest crate price for every receipt.",
  "'Cheapest mix' first counts the one-time quests you haven't done, then takes every writ that is cheaper per rep than a receipt (each once), then fills the rest with receipts. Art. = Artisan, Exp. = Expert, Jour. = Journeyman, rcpt. = receipts.",
  "Forged Delivery Receipts also show their Favor cost (15 Merchant's Favor each). Your current Favor and how many receipts it buys are shown next to 'Clear'.",
  "If your reputation can't be read, type the missing rep into 'Missing rep (manual)'.",
  "Tier limits used: Friendly 6000, Honored 12000, Revered 21000 (as in Classic).",
  "The 'Shopping List Generator' (Rep tab) builds a shopping list for you: click a goal (next tier, the one after, or type your own amount of rep), which tiers, where you want to turn in (one or more zones, or with one click all of Eastern Kingdoms or Kalimdor) and, if you like, a maximum price per writ. It counts the one-time quests you haven't done yet (and picks at least the 3 writs Special Deliveries needs), then takes the cheapest open writs per rep that fit, each once, and shows the number of writs, the rep, the total cost and the gold per rep before you click 'Create shopping list'. That replaces your shopping list, or adds to it with 'add to current list'; writs already on the list then count towards the goal. Receipts are not part of it, since they can't go on the shopping list.",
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
    { "Show completed writs", function() return Filter().showDone end,
      function(on) Filter().showDone = on; WF:UpdatePins() end },
    { "Subtract quest gold from writ prices (up to 1g / 2g 50s / 6g)", function() return WritFinderDB.questGold end,
      function(on) WritFinderDB.questGold = on; WF:UpdatePins() end },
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
  resetBtn:SetPoint("TOPLEFT", 18, -136)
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
  chead:SetPoint("TOPLEFT", 18, -170)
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
    s:SetPoint("TOPLEFT", 22 + col * 280, -200 - row * 46)
    s.key = key
    hp.sliders[#hp.sliders + 1] = s
  end
  local lookBtn = CreateFrame("Button", nil, hp, "UIPanelButtonTemplate")
  lookBtn:SetSize(120, 22)
  lookBtn:SetPoint("TOPLEFT", 22 + 2 * 280, -242)
  lookBtn:SetText("Reset look")
  lookBtn:SetScript("OnClick", function()
    wipe(WritFinderDB.style)
    for _, s in ipairs(hp.sliders) do s:SetValue(LOOK[s.key].def) end
    ApplyScale()
    WF:UpdatePins()
  end)

  local sep = hp:CreateTexture(nil, "ARTWORK")
  sep:SetColorTexture(1, 0.82, 0, 0.25)
  sep:SetPoint("TOPLEFT", 14, -286)
  sep:SetPoint("TOPRIGHT", -14, -286)
  sep:SetHeight(1)
  local hhead = NewLabel(hp, "GameFontNormalLarge", "Help")
  hhead:SetPoint("TOPLEFT", 18, -294)

  -- Hilfe
  local sf = CreateFrame("ScrollFrame", "WritFinderHelpScroll", hp, "UIPanelScrollFrameTemplate")
  sf:SetPoint("TOPLEFT", 16, -318)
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

-- Karte: dunkler Rahmen im Tooltip-Stil (wie die Rufbalken im Spiel)
function WF.MakeCard(parent, alpha, name)
  local c = CreateFrame("Frame", name, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  if c.SetBackdrop then
    c:SetBackdrop({
      bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 16, edgeSize = 14,
      insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    c:SetBackdropColor(0.06, 0.06, 0.06, alpha or 0.85)
    c:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
  end
  return c
end

function WF:CreateRepPanel(rp)
  ----------------------------------------------------------------------
  -- Kopf: Fraktion, Stand, Balken, manuelle Eingabe
  ----------------------------------------------------------------------
  local head = WF.MakeCard(rp)
  head:SetPoint("TOPLEFT", 14, -6)
  head:SetPoint("TOPRIGHT", -14, -6)
  head:SetHeight(84)
  rp.headCard = head

  rp.title = NewLabel(head, "GameFontNormalLarge")
  rp.title:SetPoint("TOPLEFT", 14, -12)
  rp.standing = NewLabel(head, "GameFontHighlight")
  rp.standing:SetPoint("LEFT", rp.title, "RIGHT", 14, 0)

  local holder = WF.MakeCard(head, 0.95)
  holder:SetHeight(24)
  holder:SetPoint("TOPLEFT", 10, -32)
  holder:SetPoint("TOPRIGHT", -126, -32)
  holder:SetBackdropBorderColor(0.75, 0.75, 0.75, 1)
  local bar = CreateFrame("StatusBar", nil, holder)
  bar:SetPoint("TOPLEFT", 4, -4)
  bar:SetPoint("BOTTOMRIGHT", -4, 4)
  bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  bar:SetMinMaxValues(0, 1)
  bar:SetValue(0)
  local bbg = bar:CreateTexture(nil, "BACKGROUND")
  bbg:SetAllPoints()
  bbg:SetColorTexture(0.15, 0.15, 0.15, 1)
  bar.text = NewLabel(bar, "GameFontHighlightSmall")
  bar.text:SetPoint("CENTER")
  if bar.text.SetShadowOffset then bar.text:SetShadowOffset(1, -1) end
  rp.bar = bar

  local calc = CreateFrame("Button", nil, head, "UIPanelButtonTemplate")
  calc:SetSize(104, 22)
  calc:SetPoint("LEFT", holder, "RIGHT", 8, 0)
  calc:SetText("Calculate")
  calc:SetScript("OnClick", function() WF:RefreshRep(true) end)

  local ml = NewLabel(head, "GameFontNormalSmall", "Missing rep (manual):")
  ml:SetPoint("TOPLEFT", 14, -64)
  local eb = CreateFrame("EditBox", nil, head, "InputBoxTemplate")
  eb:SetSize(70, 18)
  eb:SetPoint("LEFT", ml, "RIGHT", 10, 0)
  eb:SetAutoFocus(false)
  if eb.SetNumeric then eb:SetNumeric(true) end
  eb:SetScript("OnEnterPressed", function(self) self:ClearFocus(); WF:RefreshRep(true) end)
  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  rp.manual = eb
  local clr = CreateFrame("Button", nil, head, "UIPanelButtonTemplate")
  clr:SetSize(56, 18)
  clr:SetPoint("LEFT", eb, "RIGHT", 6, 0)
  clr:SetText("Clear")
  clr:SetScript("OnClick", function() eb:SetText(""); WF:RefreshRep(true) end)

  rp.favor = NewLabel(head, "GameFontHighlightSmall")
  rp.favor:SetPoint("LEFT", clr, "RIGHT", 20, 0)

  ----------------------------------------------------------------------
  -- "Turn-ins needed": zuklappbar (Standard: zu), zu sieht man die guenstigste Mischung
  ----------------------------------------------------------------------
  local sum = CreateFrame("Button", nil, rp)
  sum:SetHeight(24)
  sum:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -6)
  sum:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT", 0, -6)
  SetFlatBg(sum, 1, 0.82, 0, 0.10)
  local shl = sum:CreateTexture(nil, "HIGHLIGHT")
  shl:SetAllPoints()
  shl:SetColorTexture(1, 0.82, 0, 0.08)
  sum.icon = sum:CreateTexture(nil, "ARTWORK")
  sum.icon:SetSize(14, 14)
  sum.icon:SetPoint("LEFT", 8, 0)
  sum.title = NewLabel(sum, "GameFontNormal", "Turn-ins needed")
  sum.title:SetPoint("LEFT", sum.icon, "RIGHT", 6, 0)
  sum.info = NewLabel(sum, "GameFontHighlightSmall")
  sum.info:SetPoint("RIGHT", -10, 0)
  sum.info:SetPoint("LEFT", sum.title, "RIGHT", 16, 0)
  sum.info:SetJustifyH("RIGHT")
  if sum.info.SetWordWrap then sum.info:SetWordWrap(false) end
  sum:SetScript("OnClick", function()
    WritFinderDB.repTableOpen = not WritFinderDB.repTableOpen or nil
    WF:LayoutRep()
  end)
  rp.sum = sum

  local tbl = CreateFrame("Frame", nil, rp)
  tbl:SetPoint("TOPLEFT", sum, "BOTTOMLEFT", 0, -2)
  tbl:SetPoint("TOPRIGHT", sum, "BOTTOMRIGHT", 0, -2)
  tbl:SetHeight(20 + (#REP_METHODS + 2) * 20)
  rp.tbl = tbl
  local header = CreateFrame("Frame", nil, tbl)
  header:SetHeight(20)
  header:SetPoint("TOPLEFT")
  header:SetPoint("TOPRIGHT")
  SetFlatBg(header, 1, 1, 1, 0.06)
  rp.cols = {
    { x = 8,   w = 240 },
    { x = 252, w = 64 },
    { x = 320, w = 250 },
    { x = 574, w = 250 },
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
  for i = 1, #REP_METHODS + 2 do
    local row = CreateFrame("Frame", nil, tbl)
    row:SetHeight(20)
    row:SetPoint("TOPLEFT", 0, -20 - (i - 1) * 20)
    row:SetPoint("TOPRIGHT", 0, -20 - (i - 1) * 20)
    SetFlatBg(row, 1, 1, 1, (i % 2 == 0) and 0.04 or 0)
    row.cells = {}
    for j, c in ipairs(rp.cols) do
      local fs = NewLabel(row, "GameFontHighlightSmall")
      fs:SetPoint("LEFT", c.x, 0)
      fs:SetWidth(c.w)
      fs:SetJustifyH("LEFT")
      if fs.SetWordWrap then fs:SetWordWrap(false) end
      row.cells[j] = fs
    end
    rp.lines[i] = row
  end
  -- Zeile der Einmal-Quests: Tooltip mit dem Stand, Klick zum Abhaken von Hand
  local qrow = rp.lines[#REP_METHODS + 1]
  qrow:EnableMouse(true)
  local qhl = qrow:CreateTexture(nil, "HIGHLIGHT")
  qhl:SetAllPoints()
  qhl:SetColorTexture(1, 0.82, 0, 0.08)
  qrow:SetScript("OnEnter", function(self) if WF.Quests then WF.Quests.Tooltip(self) end end)
  qrow:SetScript("OnLeave", function() GameTooltip:Hide() end)
  qrow:SetScript("OnMouseUp", function()
    GameTooltip:Hide()
    if WF.Quests then WF.OpenMenu(WF.Quests.MenuEntries()) end
  end)

  WF:CreatePlanBox(rp)
  WF:LayoutRep(rp)
end

-- Tabelle auf/zu; der Generator nimmt den Rest
function WF:LayoutRep(rp)
  rp = rp or (frame and frame.rp)
  if not (rp and rp.sum) then return end
  local open = WritFinderDB.repTableOpen and true or false
  rp.tbl:SetShown(open)
  rp.sum.icon:SetTexture(open and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
  rp.sum.info:SetShown(not open)
  if rp.plan then
    rp.plan:ClearAllPoints()
    rp.plan:SetPoint("TOPLEFT", open and rp.tbl or rp.sum, "BOTTOMLEFT", 0, -8)
    rp.plan:SetPoint("BOTTOMRIGHT", rp, "BOTTOMRIGHT", -14, 10)
  end
end

------------------------------------------------------------------------
-- Rep-Ziel: Einkaufsliste automatisch erstellen
------------------------------------------------------------------------
function WF:PlanSettings()
  local p = WritFinderDB.plan
  if not p then
    p = { goal = "next", custom = 1000, J = true, E = true, A = true, zones = {}, hideHard = true }
    WritFinderDB.plan = p
  end
  p.zones = p.zones or {}
  return p
end

-- Writs, die zu den Bedingungen passen, guenstigste pro Rep zuerst (ignoreZones fuer die Zonen-Zaehlung)
function WF:PlanCandidates(ignoreZones)
  local p = WF:PlanSettings()
  local f = Filter()
  local saved = { f.J, f.E, f.A, f.zones, f.hideHard }
  f.J, f.E, f.A, f.zones, f.hideHard = true, true, true, {}, false
  local was = PF.off
  PF.off = true
  local ok, rows = pcall(WF.Compute, WF, true)
  PF.off = was
  f.J, f.E, f.A, f.zones, f.hideHard = saved[1], saved[2], saved[3], saved[4], saved[5]
  local list = {}
  if not ok or not rows then return list end
  local anyZone = next(p.zones) == nil
  for _, r in ipairs(rows) do
    if not r.done and p[r.tier] and r.total
      and (ignoreZones or anyZone or p.zones[r.zone or UNKNOWN_ZONE])
      and not (p.hideHard and r.hard)
      and not (p.maxPrice and r.total > p.maxPrice)
      and not (p.keep and WF:InShop(r.id)) then
      list[#list + 1] = r
    end
  end
  table.sort(list, function(a, b) return a.perRep < b.perRep end)
  return list
end

-- Auswahl fuer "need" Rep: nach Gold pro Rep, zum Schluss der billigste Writ, der den Rest abdeckt
function WF:PlanBuild(need)
  local p = WF:PlanSettings()
  local res = { picks = {}, rep = 0, cost = 0, kept = 0 }
  if p.keep then
    for id in pairs(WF.ShopList()) do
      local t = TierOf(id)
      if t and not IsDone(id) then
        res.rep = res.rep + REP[t]
        res.kept = res.kept + 1
        res.cost = res.cost + (WF:WritTotal(id) or 0) - ((WritFinderDB.questGold and WF.QUEST_GOLD[t]) or 0)
      end
    end
  end
  local cands = WF:PlanCandidates()
  -- Offene Einmal-Quests bringen ihren Ruf dazu; Special Deliveries braucht dafuer 3 Writs
  local _, qrep, _, qwrits = WF.QuestsFor(need - res.rep)
  res.questRep = qrep
  local left = need - res.rep - qrep
  if left > 0 then
    -- Billigste Auswahl, die mindestens "left" Rep bringt (Rep-Werte sind Vielfache von 25)
    local C = math.ceil(left / 25)
    local dp, from = { [0] = 0 }, {}
    for i, c in ipairs(cands) do
      local w, cost, f = REP[c.tier] / 25, c.net or c.total, {}
      for s = C, 0, -1 do
        if dp[s] then
          local ns = math.min(C, s + w)
          local v = dp[s] + cost
          if not dp[ns] or v < dp[ns] then dp[ns] = v; f[ns] = s end
        end
      end
      from[i] = f
    end
    local picks = {}
    if dp[C] then
      local s = C
      for i = #cands, 1, -1 do
        local prev = from[i][s]
        if prev then picks[#picks + 1] = cands[i]; s = prev end
      end
    else
      picks = cands   -- reicht nicht: alles, was passt
    end
    for _, c in ipairs(picks) do
      res.picks[#res.picks + 1] = c
      res.rep = res.rep + REP[c.tier]
      res.cost = res.cost + (c.net or c.total)
    end
  end
  -- fuer Special Deliveries mindestens qwrits Writs
  local chosen = {}
  for _, c in ipairs(res.picks) do chosen[c] = true end
  for _, c in ipairs(cands) do
    if #res.picks + res.kept >= qwrits then break end
    if not chosen[c] then
      res.picks[#res.picks + 1] = c
      res.rep = res.rep + REP[c.tier]
      res.cost = res.cost + (c.net or c.total)
    end
  end
  res.short = math.max(0, need - res.rep - qrep)
  return res
end

-- Benoetigte Rep fuers gewaehlte Ziel und ein Text dazu
function WF:PlanNeed()
  local p, rp = WF:PlanSettings(), frame and frame.rp
  if p.goal == "custom" then return p.custom or 0, (p.custom or 0) .. " rep" end
  if not rp then return nil end
  if p.goal == "after" then return rp.remAfter, rp.afterName and ("to " .. rp.afterName) or "tier after" end
  return rp.remNext, rp.nextName and ("to " .. rp.nextName) or "next tier"
end

function WF:CreatePlanBox(rp)
  local pb = WF.MakeCard(rp, 0.8)
  rp.plan = pb
  local p = WF:PlanSettings()
  local function Changed() WF:RefreshPlan() end
  local function RowLabel(text, y)
    local l = NewLabel(pb, "GameFontNormalSmall", text)
    l:SetPoint("TOPLEFT", 16, y)
    return l
  end

  -- Titelzeile
  local icon = pb:CreateTexture(nil, "ARTWORK")
  icon:SetSize(20, 20)
  icon:SetPoint("TOPLEFT", 12, -9)
  icon:SetTexture(ICON_SCROLL)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  local title = NewLabel(pb, "GameFontNormalLarge", "Shopping List Generator")
  title:SetPoint("LEFT", icon, "RIGHT", 8, 0)
  local hint = NewLabel(pb, "GameFontDisableSmall", "Picks the cheapest writs per rep that fit, each once a day.")
  hint:SetPoint("TOPRIGHT", -14, -14)
  local line = pb:CreateTexture(nil, "ARTWORK")
  line:SetColorTexture(1, 0.82, 0, 0.25)
  line:SetPoint("TOPLEFT", 10, -34)
  line:SetPoint("TOPRIGHT", -10, -34)
  line:SetHeight(1)

  -- Ziel: drei Kacheln, die gewaehlte gold umrandet
  RowLabel("Goal", -52)
  pb.goals = {}
  for i, key in ipairs({ "next", "after", "custom" }) do
    local b = CreateFrame("Button", nil, pb, BackdropTemplateMixin and "BackdropTemplate" or nil)
    if b.SetBackdrop then
      b:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
      })
    end
    b:SetSize(196, 36)
    b:SetPoint("TOPLEFT", 76 + (i - 1) * 204, -42)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", 3, -3)
    hl:SetPoint("BOTTOMRIGHT", -3, 3)
    hl:SetColorTexture(1, 0.82, 0, 0.08)
    b.title = NewLabel(b, "GameFontNormal")
    b.title:SetPoint("TOPLEFT", 10, -5)
    b.sub = NewLabel(b, "GameFontHighlightSmall")
    b.sub:SetPoint("TOPLEFT", 10, -20)
    b.key = key
    b:SetScript("OnClick", function()
      WF:PlanSettings().goal = key
      Changed()
    end)
    pb.goals[i] = b
  end
  -- eigener Wert: Eingabe in der dritten Kachel
  local ceb = CreateFrame("EditBox", nil, pb.goals[3], "InputBoxTemplate")
  ceb:SetSize(54, 18)
  ceb:SetPoint("RIGHT", -34, 0)
  ceb:SetAutoFocus(false)
  ceb:SetMaxLetters(6)
  if ceb.SetNumeric then ceb:SetNumeric(true) end
  ceb:SetText(tostring(p.custom or 1000))
  local function SetCustom(self)
    local n = tonumber(self:GetText() or "")
    local s = WF:PlanSettings()
    if n and n > 0 then s.custom = n; s.goal = "custom" end
    self:ClearFocus()
    Changed()
  end
  ceb:SetScript("OnEnterPressed", SetCustom)
  ceb:SetScript("OnEditFocusGained", function() WF:PlanSettings().goal = "custom"; Changed() end)
  ceb:SetScript("OnEditFocusLost", function(self) local n = tonumber(self:GetText() or "") if n and n > 0 then WF:PlanSettings().custom = n end Changed() end)
  ceb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  local repL = NewLabel(pb.goals[3], "GameFontHighlightSmall", "rep")
  repL:SetPoint("LEFT", ceb, "RIGHT", 4, 0)
  pb.custom = ceb

  -- Welche Writs
  RowLabel("Writs", -94)
  local prev
  for _, t in ipairs({ "J", "E", "A" }) do
    local cb = NewCheck(pb, TIER_COLOR[t] .. TIER_NAME[t] .. "|r", p[t], function(on)
      WF:PlanSettings()[t] = on
      Changed()
    end)
    if prev then cb:SetPoint("LEFT", prev.label, "RIGHT", 14, -1) else cb:SetPoint("TOPLEFT", 72, -88) end
    prev = cb
  end
  local hard = NewCheck(pb, "skip hard turn-ins", p.hideHard, function(on)
    WF:PlanSettings().hideHard = on
    Changed()
  end)
  hard:SetPoint("LEFT", prev.label, "RIGHT", 30, -1)

  -- Wo und wie teuer
  RowLabel("Where", -122)
  local zb = WF.ZoneButton(pb, 20, function() return WF:PlanSettings().zones end, function(self) WF:TogglePlanZones(self) end)
  zb:SetPoint("TOPLEFT", 76, -117)
  pb.zoneBtn = zb
  local ml = NewLabel(pb, "GameFontNormalSmall", "Max per writ")
  ml:SetPoint("LEFT", zb, "RIGHT", 24, 0)
  local meb = CreateFrame("EditBox", nil, pb, "InputBoxTemplate")
  meb:SetSize(44, 18)
  meb:SetPoint("LEFT", ml, "RIGHT", 10, 0)
  meb:SetAutoFocus(false)
  meb:SetMaxLetters(6)
  meb:SetText(p.maxPrice and tostring(p.maxPrice / 10000) or "")
  local function SetMax(self)
    local g = tonumber(((self:GetText() or ""):gsub(",", ".")))
    WF:PlanSettings().maxPrice = (g and g > 0) and math.floor(g * 10000 + 0.5) or nil
    self:ClearFocus()
    Changed()
  end
  meb:SetScript("OnEnterPressed", SetMax)
  meb:SetScript("OnEditFocusLost", SetMax)
  meb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  local gl = NewLabel(pb, "GameFontHighlightSmall", "g  |cff888888(empty = any)|r")
  gl:SetPoint("LEFT", meb, "RIGHT", 4, 0)

  -- Ergebnis: vier Zahlenkacheln
  pb.stats = {}
  for i, name in ipairs({ "Writs", "Reputation", "Total cost", "Gold per rep" }) do
    local s = CreateFrame("Frame", nil, pb)
    s:SetSize(150, 40)
    s:SetPoint("TOPLEFT", 16 + (i - 1) * 158, -148)
    SetFlatBg(s, 1, 1, 1, 0.05)
    local edge = s:CreateTexture(nil, "ARTWORK")
    edge:SetPoint("TOPLEFT")
    edge:SetPoint("BOTTOMLEFT")
    edge:SetWidth(2)
    edge:SetColorTexture(1, 0.82, 0, 0.6)
    s.label = NewLabel(s, "GameFontDisableSmall", name)
    s.label:SetPoint("TOPLEFT", 10, -5)
    s.value = NewLabel(s, "GameFontHighlightLarge")
    s.value:SetPoint("BOTTOMLEFT", 10, 5)
    pb.stats[i] = s
  end
  pb.res1 = NewLabel(pb, "GameFontHighlight")
  pb.res1:SetPoint("TOPLEFT", 16, -152)
  pb.res2 = NewLabel(pb, "GameFontHighlightSmall")
  pb.res2:SetPoint("TOPLEFT", 16, -196)
  pb.res3 = NewLabel(pb, "GameFontHighlightSmall")
  pb.res3:SetPoint("TOPLEFT", 16, -212)
  for _, fs in ipairs({ pb.res1, pb.res2, pb.res3 }) do
    fs:SetWidth(470)
    fs:SetJustifyH("LEFT")
  end
  pb.res1:SetWidth(640)

  local go = CreateFrame("Button", nil, pb, "UIPanelButtonTemplate")
  go:SetSize(180, 26)
  go:SetPoint("BOTTOMRIGHT", -12, 10)
  go:SetText("Create shopping list")
  go:SetScript("OnClick", function() WF:PlanCreate() end)
  pb.go = go
  local keep = NewCheck(pb, "add to current list", p.keep, function(on)
    WF:PlanSettings().keep = on
    Changed()
  end)
  keep:SetPoint("RIGHT", go, "LEFT", -120, 0)
  pb.keep = keep
end

-- Ergebnis zeigen: Kacheln mit Zahlen oder eine Meldung an ihrer Stelle
function WF.PlanStats(pb, values)
  for i, s in ipairs(pb.stats) do
    s:SetShown(values ~= nil)
    if values then s.value:SetText(values[i] or "") end
  end
  pb.res1:SetShown(values == nil)
end

function WF:RefreshPlan()
  local pb = frame and frame.rp and frame.rp.plan
  if not pb then return end
  local p = WF:PlanSettings()
  local rp = frame.rp
  local subs = {
    rp.nextName and (rp.nextName .. (rp.remNext and ("  |cff999999" .. rp.remNext .. " rep|r") or "")) or "|cff888888unknown|r",
    rp.afterName and (rp.afterName .. (rp.remAfter and ("  |cff999999" .. rp.remAfter .. " rep|r") or "")) or "|cff888888unknown|r",
    "",
  }
  local titles = { "Next tier", "Tier after", "Custom" }
  for i, b in ipairs(pb.goals) do
    local on = p.goal == b.key
    b.title:SetText(titles[i])
    b.sub:SetText(subs[i])
    b.title:SetTextColor(on and 1 or 0.75, on and 0.82 or 0.75, on and 0 or 0.75)
    if b.SetBackdropColor then
      if on then
        b:SetBackdropColor(0.25, 0.2, 0.05, 0.95)
        b:SetBackdropBorderColor(1, 0.82, 0, 1)
      else
        b:SetBackdropColor(0.06, 0.06, 0.06, 0.9)
        b:SetBackdropBorderColor(0.4, 0.4, 0.4, 1)
      end
    end
  end
  pb.zoneBtn:SetText(WF.ZoneText(p.zones))

  local need = WF:PlanNeed()
  pb.res2:SetText("")
  pb.res3:SetText("")
  if not need then
    WF.PlanStats(pb, nil)
    pb.res1:SetText("|cff888888Your reputation could not be read. Enter the missing rep above or pick 'Custom'.|r")
    pb.go:Disable()
    return
  end
  if need <= 0 then
    WF.PlanStats(pb, nil)
    pb.res1:SetText("|cff00ff00Goal reached.|r")
    pb.go:Disable()
    return
  end
  local res = WF:PlanBuild(need)
  pb.result = res
  local n = #res.picks
  if n == 0 and res.kept == 0 and res.questRep > 0 and res.short == 0 then
    WF.PlanStats(pb, nil)
    pb.res1:SetText("|cff00ff00The one-time quests you haven't done yet cover this goal (+" .. res.questRep .. " rep).|r")
    pb.res2:SetText("|cff999999See 'One-time quests' under 'Turn-ins needed'. No writs needed.|r")
    pb.go:Disable()
    return
  end
  if n == 0 and res.kept == 0 then
    WF.PlanStats(pb, nil)
    pb.res1:SetText("|cffff8080No writs on the AH fit these conditions.|r")
    pb.res2:SetText("|cff999999Allow more tiers or zones, or raise the max price.|r")
    pb.go:Disable()
    return
  end
  WF.PlanStats(pb, {
    tostring(n + res.kept),
    "|cff00ff00+" .. res.rep .. "|r",
    Money(res.cost),
    res.rep > 0 and Money(res.cost / res.rep) or "-",
  })
  local counts = { A = 0, E = 0, J = 0 }
  local zones = {}
  for _, r in ipairs(res.picks) do
    counts[r.tier] = counts[r.tier] + 1
    zones[r.zone or UNKNOWN_ZONE] = true
  end
  local parts = {}
  for _, t in ipairs({ "A", "E", "J" }) do
    if counts[t] > 0 then parts[#parts + 1] = TIER_COLOR[t] .. counts[t] .. " " .. TIER_NAME[t] .. "|r" end
  end
  if res.kept > 0 then parts[#parts + 1] = "|cffffd100" .. res.kept .. " already on your list|r" end
  if res.questRep > 0 then parts[#parts + 1] = "|cffffd100+" .. res.questRep .. " from one-time quests|r" end
  local nz = 0
  for _ in pairs(zones) do nz = nz + 1 end
  pb.res2:SetText(table.concat(parts, ", ") .. (nz > 0 and ("   |cff999999" .. nz .. (nz == 1 and " zone" or " zones") .. "|r") or ""))
  if res.short > 0 then
    pb.res3:SetText(string.format("|cffff8080%d rep missing:|r |cff999999not enough matching open writs on the AH. The rest could come from %d receipts.|r",
      res.short, math.ceil(res.short / RECEIPT_REP)))
  end
  pb.go:SetEnabled(n > 0)
end

function WF:PlanCreate()
  local pb = frame and frame.rp and frame.rp.plan
  local res = pb and pb.result
  if not res or #res.picks == 0 then return end
  if not WF:PlanSettings().keep then WF:ClearShop() end
  for _, r in ipairs(res.picks) do WF:SetShop(r.id, true) end
  Print(string.format("Shopping list: %d writs for +%d rep, about %s.", #res.picks + res.kept, res.rep, Money(res.cost)))
  WF:UpdatePins()
  WF:OpenShopList()
end

-- Kontinent einer Zonenkarte: 0 = Eastern Kingdoms, 1 = Kalimdor
WF.CONT_NAME = { [0] = "Eastern Kingdoms", [1] = "Kalimdor" }
function WF.MapContinent(mapID)
  if C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D then
    local ok, c = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(0.5, 0.5))
    if ok and (c == 0 or c == 1) then return c end
  end
  if mapID == 1411 or mapID == 1412 or mapID == 1413 or mapID == 1454 or mapID == 1456 or mapID == 1457
    or mapID == 2482 or (mapID >= 1438 and mapID <= 1452) then return 1 end
  if (mapID >= 1415 and mapID <= 1437) or mapID == 1453 or mapID == 1455 or mapID == 1458 or mapID == 2548 then return 0 end
end

-- Abgabezonen nach Kontinent: { [0] = {...}, [1] = {...}, other = {...} }
function WF.ZoneSets()
  if WF.zoneSets then return WF.zoneSets end
  local mapOf = {}
  for id = FIRST_WRIT, LAST_WRIT do
    if TargetName(id) then
      local l = Loc(id)
      if l.zone and l.mapID and not mapOf[l.zone] then mapOf[l.zone] = l.mapID end
    end
  end
  local sets = { [0] = {}, [1] = {}, other = {} }
  for _, z in ipairs(ZoneList()) do
    local c = mapOf[z] and WF.MapContinent(mapOf[z])
    local list = c and sets[c] or sets.other
    list[#list + 1] = z
  end
  WF.zoneSets = sets
  return sets
end

-- "all", 0 oder 1, wenn die Auswahl genau einem Kontinent entspricht; sonst nil und die Anzahl
function WF.ZoneMode(zones)
  if next(zones) == nil then return "all" end
  local n = 0
  for _ in pairs(zones) do n = n + 1 end
  local sets = WF.ZoneSets()
  for c = 0, 1 do
    if #sets[c] > 0 and #sets[c] == n then
      local all = true
      for _, z in ipairs(sets[c]) do if not zones[z] then all = false break end end
      if all then return c end
    end
  end
  return nil, n
end

-- Kurzer Text fuer den Zonen-Knopf
function WF.ZoneText(zones)
  local mode, n = WF.ZoneMode(zones)
  if mode == "all" then return "Zones: All" end
  if mode == 0 then return "Zones: E. Kingdoms" end
  if mode == 1 then return "Zones: Kalimdor" end
  if n == 1 then
    local z = next(zones)
    if #z <= 18 then return z end
  end
  return "Zones: " .. n
end

-- Zonen-Knopf: 140 breit, Tooltip mit den gewaehlten Zonen
function WF.ZoneButton(parent, height, getZones, onClick)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(140, height)
  b:SetScript("OnClick", onClick)
  b:SetScript("OnEnter", function(self)
    local zs = {}
    for z in pairs(getZones()) do zs[#zs + 1] = z end
    table.sort(zs)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Turn-in zones")
    GameTooltip:AddLine(#zs == 0 and "All zones" or table.concat(zs, ", "), 1, 1, 1, true)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

-- Zonen-Popup: Mehrfachauswahl, nach Kontinent, mit Schnellwahl
function WF.MakeZonePopup(name, parent, getZones, onChange)
  local COLW, ROWH = 150, 18
  local sets = WF.ZoneSets()
  local m = CreateFrame("Frame", name, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  m:SetFrameStrata("FULLSCREEN_DIALOG")
  m:EnableMouse(true)
  m:SetClampedToScreen(true)
  if m.SetBackdrop then
    m:SetBackdrop({
      bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 16, edgeSize = 14,
      insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    m:SetBackdropColor(0.04, 0.04, 0.04, 1)
    m:SetBackdropBorderColor(0.7, 0.7, 0.7, 1)
  end
  -- fester Grund, damit nichts durchscheint
  local solid = m:CreateTexture(nil, "BACKGROUND", nil, -8)
  solid:SetPoint("TOPLEFT", 3, -3)
  solid:SetPoint("BOTTOMRIGHT", -3, 3)
  solid:SetColorTexture(0.04, 0.04, 0.04, 1)
  tinsert(UISpecialFrames, name)

  local title = NewLabel(m, "GameFontNormal", "Turn-in zones")
  title:SetPoint("TOPLEFT", 12, -11)
  local tip = NewLabel(m, "GameFontDisableSmall", "Click zones to pick several.")
  tip:SetPoint("LEFT", title, "RIGHT", 12, 0)
  local close = CreateFrame("Button", nil, m, "UIPanelCloseButton")
  close:SetSize(24, 24)
  close:SetPoint("TOPRIGHT", -3, -3)

  local function Changed()
    m.Paint()
    onChange()
  end

  -- Schnellwahl: alle, ein Kontinent
  m.chips = {}
  local px = 12
  for i, key in ipairs({ "all", 0, 1 }) do
    local c = CreateFrame("Button", nil, m, BackdropTemplateMixin and "BackdropTemplate" or nil)
    if c.SetBackdrop then
      c:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
      })
    end
    c.text = NewLabel(c, "GameFontHighlightSmall", key == "all" and "All zones" or (WF.CONT_NAME[key] .. " only"))
    c.text:SetPoint("CENTER")
    c:SetSize(c.text:GetStringWidth() + 28, 22)
    c:SetPoint("TOPLEFT", px, -32)
    px = px + c:GetWidth() + 6
    local hl = c:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", 2, -2)
    hl:SetPoint("BOTTOMRIGHT", -2, 2)
    hl:SetColorTexture(1, 0.82, 0, 0.1)
    c.key = key
    c:SetScript("OnClick", function(self)
      local zones = getZones()
      wipe(zones)
      if self.key ~= "all" then
        for _, z in ipairs(sets[self.key]) do zones[z] = true end
      end
      Changed()
    end)
    m.chips[i] = c
  end

  local function Row(z)
    local b = CreateFrame("Button", nil, m)
    b:SetSize(COLW - 4, ROWH)
    b.bg = SetFlatBg(b, 1, 0.82, 0, 0)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.1)
    b.box = b:CreateTexture(nil, "ARTWORK")
    b.box:SetSize(16, 16)
    b.box:SetPoint("LEFT", 0, 0)
    b.box:SetTexture("Interface\\Buttons\\UI-CheckBox-Up")
    b.check = b:CreateTexture(nil, "OVERLAY")
    b.check:SetAllPoints(b.box)
    b.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    b.count = NewLabel(b, "GameFontDisableSmall")
    b.count:SetPoint("RIGHT", -4, 0)
    b.name = NewLabel(b, "GameFontHighlightSmall", z)
    b.name:SetPoint("LEFT", 18, 0)
    b.name:SetPoint("RIGHT", b.count, "LEFT", -4, 0)
    b.name:SetJustifyH("LEFT")
    if b.name.SetWordWrap then b.name:SetWordWrap(false) end
    b.zone = z
    b:SetScript("OnClick", function(self)
      local zones = getZones()
      zones[self.zone] = (not zones[self.zone]) or nil
      Changed()
    end)
    return b
  end

  -- Zwei Bloecke nebeneinander, je zwei Spalten
  m.rows, m.heads = {}, {}
  local perCol = math.max(math.ceil(#sets[0] / 2), math.ceil(#sets[1] / 2), 1)
  local top = -66
  for c = 0, 1 do
    local x0 = 12 + c * (2 * COLW + 18)
    local h = NewLabel(m, "GameFontNormalSmall")
    h:SetPoint("TOPLEFT", x0, top)
    m.heads[c] = h
    for i, z in ipairs(sets[c]) do
      local b = Row(z)
      b:SetPoint("TOPLEFT", x0 + math.floor((i - 1) / perCol) * COLW, top - 16 - ((i - 1) % perCol) * ROWH)
      m.rows[#m.rows + 1] = b
    end
  end
  local line = m:CreateTexture(nil, "ARTWORK")
  line:SetColorTexture(1, 0.82, 0, 0.2)
  line:SetWidth(1)
  line:SetPoint("TOPLEFT", 12 + 2 * COLW + 8, top + 2)
  line:SetHeight(16 + perCol * ROWH)
  local bottom = top - 16 - perCol * ROWH
  if #sets.other > 0 then
    local h = NewLabel(m, "GameFontNormalSmall", "Other")
    h:SetPoint("TOPLEFT", 12, bottom - 8)
    for i, z in ipairs(sets.other) do
      local b = Row(z)
      b:SetPoint("TOPLEFT", 12 + ((i - 1) % 4) * COLW, bottom - 24 - math.floor((i - 1) / 4) * ROWH)
      m.rows[#m.rows + 1] = b
    end
    bottom = bottom - 24 - math.ceil(#sets.other / 4) * ROWH
  end
  m:SetSize(24 + 4 * COLW + 18, -bottom + 12)

  function m.Paint()
    local zones = getZones()
    local mode = WF.ZoneMode(zones)
    for _, c in ipairs(m.chips) do
      local on = mode == c.key
      if c.SetBackdropColor then
        c:SetBackdropColor(on and 0.25 or 0.08, on and 0.2 or 0.08, on and 0.05 or 0.08, 1)
        c:SetBackdropBorderColor(on and 1 or 0.45, on and 0.82 or 0.45, on and 0 or 0.45, 1)
      end
      c.text:SetTextColor(on and 1 or 0.85, on and 0.82 or 0.85, on and 0 or 0.85)
    end
    local counts = m.counts or {}
    for c = 0, 1 do
      local n = 0
      for _, z in ipairs(sets[c]) do n = n + (counts[z] or 0) end
      m.heads[c]:SetText(WF.CONT_NAME[c] .. "  |cff888888" .. n .. (n == 1 and " writ|r" or " writs|r"))
    end
    local any = mode == "all"
    for _, b in ipairs(m.rows) do
      local on = zones[b.zone] and true or false
      local n = counts[b.zone] or 0
      b.check:SetShown(on or any)
      b.check:SetAlpha(on and 1 or 0.35)
      b.bg:SetColorTexture(1, 0.82, 0, on and 0.12 or 0)
      b.count:SetText(n)
      if n > 0 then b.name:SetTextColor(1, 1, 1) else b.name:SetTextColor(0.5, 0.5, 0.5) end
    end
  end
  m:Hide()
  return m
end

-- Popup zeigen: counts = Writs je Zone, above = ueber dem Knopf statt darunter
function WF.ShowZonePopup(m, anchor, counts, above)
  m.counts = counts
  m.Paint()
  m:ClearAllPoints()
  if above then
    m:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 2)
  else
    m:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
  end
  m:Show()
end

-- Zonen fuer den Generator
function WF:TogglePlanZones(anchor)
  local m = WF.planZoneMenu
  if m and m:IsShown() then m:Hide() return end
  if not m then
    m = WF.MakeZonePopup("WritFinderPlanZones", frame.rp,
      function() return WF:PlanSettings().zones end,
      function() WF:RefreshPlan() end)
    WF.planZoneMenu = m
  end
  if PF.menu then PF.menu:Hide() end
  if WF.donePopup then WF.donePopup:Hide() end
  local counts = {}
  for _, r in ipairs(WF:PlanCandidates(true)) do
    local z = r.zone or UNKNOWN_ZONE
    counts[z] = (counts[z] or 0) + 1
  end
  WF.ShowZonePopup(m, anchor, counts, true)
end

-- Zonenfilter im Writs-Tab
function WF:ToggleZoneMenu(anchor)
  if zoneMenu and zoneMenu:IsShown() then zoneMenu:Hide() return end
  if not zoneMenu then
    zoneMenu = WF.MakeZonePopup("WritFinderZoneMenu", frame,
      function() return Filter().zones end,
      function() WF:Refresh(); WF:UpdatePins() end)
  end
  if PF.menu then PF.menu:Hide() end
  if WF.donePopup then WF.donePopup:Hide() end
  local counts = {}
  local rows, missing = WF:Compute(true)
  for _, r in ipairs(rows) do
    local z = r.zone or UNKNOWN_ZONE
    counts[z] = (counts[z] or 0) + 1
  end
  if Filter().showMissing then
    for _, r in ipairs(missing) do
      local z = r.zone or UNKNOWN_ZONE
      counts[z] = (counts[z] or 0) + 1
    end
  end
  WF.ShowZonePopup(zoneMenu, anchor, counts, false)
end

-- Writs: die n guenstigsten verschiedenen offenen Angebote dieser Stufe (jeder Writ geht nur einmal)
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
  return txt .. "  |cffff8080(only " .. avail .. " on AH, ~" .. Money(sum) .. ")|r"
end

-- Offene Einmal-Quests, die fuer "rem" Rep noetig sind: Anzahl, Rep, Crates, Writs
function WF.QuestsFor(rem)
  local n, rep, crates, writs = 0, 0, 0, 0
  for _, q in ipairs(WF.Quests and WF.Quests.Open() or {}) do
    if rep >= rem then break end
    n = n + 1
    rep = rep + q.rep
    crates = crates + (q.crates or 0)
    writs = math.max(writs, q.writs or 0)
  end
  return n, rep, crates, writs
end

local function QuestText(rem, cheap)
  if not rem or rem <= 0 then return "|cff00ff00done|r" end
  local n, rep, crates, writs = WF.QuestsFor(rem)
  if n == 0 then return "|cff00ff00all done|r" end
  local need = {}
  if crates > 0 then need[#need + 1] = crates .. (crates == 1 and " crate" or " crates") .. (cheap.crate and (" ~" .. Money(crates * cheap.crate)) or "") end
  if writs > 0 then need[#need + 1] = writs .. " writs" end
  return "|cffffffff" .. n .. "x|r  |cff999999(+" .. rep .. "; " .. table.concat(need, ", ") .. ")|r"
end

-- Guenstigste Mischung: erst die offenen Einmal-Quests, dann Writs, die pro Rep billiger als ein Receipt sind (je einmal), Rest mit Receipts
local function MixText(rem, cheap)
  if not rem or rem <= 0 then return "|cff00ff00done|r" end
  local offers = cheap.offers and cheap.offers.all or {}
  local rUnit = cheap.receipt and (cheap.receipt * RECEIPT_REP) or nil
  local left, cost, counts = rem, 0, { J = 0, E = 0, A = 0 }
  local qn, qrep, crates, needWrits = WF.QuestsFor(rem)
  left = left - qrep
  if crates > 0 and cheap.crate then cost = cost + crates * cheap.crate end
  local taken = 0
  for _, o in ipairs(offers) do
    if taken >= needWrits then
      if left <= 0 then break end
      if cheap.receipt and o.perRep >= cheap.receipt then break end
    end
    counts[o.tier] = counts[o.tier] + 1
    cost = cost + o.total
    left = left - o.rep
    taken = taken + 1
  end
  local receipts = 0
  if left > 0 and rUnit then
    receipts = math.ceil(left / RECEIPT_REP)
    cost = cost + receipts * rUnit
    left = 0
  end
  local parts = {}
  if qn > 0 then parts[#parts + 1] = "|cffffd100" .. qn .. (qn == 1 and " quest" or " quests") .. "|r" end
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
  local qc = rp.lines[#REP_METHODS + 1].cells
  local open = WF.Quests and WF.Quests.Open() or {}
  local openRep = 0
  for _, q in ipairs(open) do openRep = openRep + q.rep end
  qc[1]:SetText("|cffffd100One-time quests|r  |cff999999(" .. (#open == 0 and "all done" or (#open .. " open")) .. ")|r")
  qc[2]:SetText(openRep > 0 and ("+" .. openRep) or "")
  qc[3]:SetText(remNext and QuestText(remNext, cheap) or "|cff888888-|r")
  qc[4]:SetText(remAfter and QuestText(remAfter, cheap) or "|cff888888-|r")
  local mix = rp.lines[#REP_METHODS + 2].cells
  mix[1]:SetText("|cff00ff00Cheapest mix|r")
  mix[2]:SetText("")
  mix[3]:SetText(remNext and MixText(remNext, cheap) or "|cff888888-|r")
  mix[4]:SetText(remAfter and MixText(remAfter, cheap) or "|cff888888-|r")
  rp.sum.info:SetText(remNext and ((nextSt and ("To " .. nextSt.name .. ": ") or "") .. MixText(remNext, cheap)) or "|cff888888Click to show how many turn-ins you need|r")

  local favor = GetFavor()
  if favor then
    rp.favor:SetText("|cffffd100Merchant's Favor:|r " .. favor .. "   |cff999999(enough for " ..
      math.floor(favor / REP_METHODS[1].favor) .. " receipts = " .. math.floor(favor / REP_METHODS[1].favor) * REP_METHODS[1].rep .. " rep)|r")
  else
    rp.favor:SetText("")
  end

  rp.remNext, rp.remAfter = remNext, remAfter
  rp.nextName, rp.afterName = nextSt and nextSt.name, afterSt and afterSt.name
  WF:RefreshPlan()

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
  for id in pairs(WF.ShopList()) do
    local target = TargetName(id)
    local tier = TierOf(id)
    if target and tier and (Filter().showDone or not IsDone(id)) then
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
        hard = IsHard(id), done = IsDone(id), shop = true,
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
  row.btnWrit = Btn(722, WF.WritTip, WF.WritClick)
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
  if r.haveWrit then c.writ:SetText(WF.HaveText(r.id, 1, "have"))
  elseif r.writPrice then c.writ:SetText(Money(r.writPrice))
  else c.writ:SetText("|cffff6060not on AH|r") end
  if r.haveItem then c.item:SetText(r.itemID and WF.HaveText(r.itemID, r.qty, "have") or "|cff00ff00have|r")
  elseif r.itemPrice then c.item:SetText(Money(r.itemPrice) .. (r.qty > 1 and (" x" .. r.qty) or ""))
  else c.item:SetText("|cffff6060not on AH|r") end
  local st
  if r.done then st = "|cff888888completed|r"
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
  local zoneTxt = (loc.subzone and loc.subzone ~= loc.zone) and loc.subzone or (loc.zone or UNKNOWN_ZONE)
  -- Flug oder Schiff noetig: Symbol davor, der Weg steht im Tooltip
  local stop = WF.routeStop and WF.routeStop[r.id]
  if stop and stop.hint and not r.done then
    local icon = stop.hint:find("^fly") and "Interface\\TaxiFrame\\UI-Taxi-Icon-Green" or "Interface\\Icons\\INV_Misc_Spyglass_02"
    zoneTxt = "|T" .. icon .. ":12:12|t " .. zoneTxt
  end
  c.zone:SetText(zoneTxt)
  local hasLoc = loc.mapID and loc.x
  row.btnMap.tex:SetTexture(ICON_MAP)
  row.btnMap.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  row.btnMap.tex:SetDesaturated(not hasLoc)
  row.btnMap:SetAlpha(hasLoc and 1 or 0.5)
  row.btnWrit.tex:SetTexture(ItemIcon(r.id) or ICON_SCROLL)
  row.btnWrit.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  local writOK = WF.ahOpen and not r.haveWrit and not WF.ItemMissing(r)
  row.btnWrit.tex:SetDesaturated(not writOK)
  row.btnWrit:SetAlpha(writOK and 1 or 0.5)
  row.btnItem.tex:SetTexture(ItemIcon(r.itemID) or ICON_UNKNOWN)
  row.btnItem.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  row.btnItem.tex:SetDesaturated(not WF.ahOpen or r.haveItem)
  row.btnItem:SetAlpha((WF.ahOpen and not r.haveItem) and 1 or 0.5)
  row.btnDel.tex:SetTexture("Interface\\RaidFrame\\ReadyCheck-NotReady")
  local dim = r.done and 0.45 or 1
  for _, fs in pairs(row.cols) do fs:SetAlpha(dim) end
end

function WF:CreateShopPanel(sp)
  local ROW = WF.BAR_ROW
  local Place, Tip = WF.BarPlace, WF.BarTip
  local bar = WF.FilterBar(sp)
  local function Btn(text, w, onClick)
    local b = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
    b:SetSize(w, 20)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    b:SetMotionScriptsWhileDisabled(true)
    return b
  end

  -- Zeile 1: welche Liste (Sync.lua), rechts Kaufen und Leeren
  WF.BarName(bar, 1, "List")
  local clear = Btn("Clear list", 80, function()
    WF:ClearShop()
    WF:UpdatePins()
    WF:Refresh()
  end)
  clear:SetPoint("RIGHT", bar, "TOPRIGHT", -8, ROW[1])
  Tip(clear, "Clear list", "Removes every writ from the selected list. For the party list this clears it for the whole group.")
  local upd = Btn("Show in AH", 90, function() WF:RefreshShopPrices() end)
  upd:SetPoint("RIGHT", clear, "LEFT", -4, 0)
  Tip(upd, "Show in AH", "Searches the list on the auction house and updates its prices.")
  sp.updBtn = upd
  local buy = Btn("Buy list", 76, function() WF:StartAutoBuy() end)
  buy:SetPoint("RIGHT", upd, "LEFT", -4, 0)
  Tip(buy, "Buy list", "Checks every writ and item on the AH and shows what it would cost. Writs whose item (or the writ itself) is sold out are skipped. Then one click per purchase.")
  sp.buyBtn = buy

  -- Zeile 2: Route
  WF.BarName(bar, 2, "Route")
  local function travelChanged() WF:UpdatePins(); WF:Refresh() end
  local routeCb = Place(bar, 2, NewCheck(bar, "Route on map", WritFinderDB.shopRoute, function(on)
    WritFinderDB.shopRoute = on
    WF:UpdatePins()
  end))
  Tip(routeCb, "Route on map", "Draws the shopping list on the world map as one route, with numbered stops. It stays there when this window is closed.")
  sp.routeCb = routeCb
  sp.flyCb = Place(bar, 2, NewCheck(bar, "Flight paths", true, function(on) WritFinderDB.travelFly = on; travelChanged() end), routeCb)
  Tip(sp.flyCb, "Flight paths", "The route counts in flights between the flight paths this character has learned. WritFinder learns them when you open a flight master's map.")
  sp.boatCb = Place(bar, 2, NewCheck(bar, "Boats, zeppelins, tram", true, function(on) WritFinderDB.travelBoat = on; travelChanged() end), sp.flyCb)
  Tip(sp.boatCb, "Boats, zeppelins, tram", "The route may take a boat, a zeppelin or the Deeprun Tram, with a few minutes for waiting.")
  sp.arrowCb = Place(bar, 2, NewCheck(bar, "Arrow", true, function(on)
    WritFinderDB.arrow = on
    if WF.Arrow then WF.Arrow.Check() end
  end), sp.boatCb)
  Tip(sp.arrowCb, "Arrow", "A small arrow on your screen that points to the next place on the route and says what to do there: walk to a flight master, fly, take a boat or turn in. Drag it to move it, right-click it to hide it.")

  local show = Btn("Show route", 96, function() WF:ShowRoute() end)
  show:SetPoint("RIGHT", bar, "TOPRIGHT", -8, ROW[2])
  Tip(show, "Show route", "Turns the route on and opens the world map.")
  sp.routeBtn = show

  -- kurz: Zeit und Flugkosten, Einzelheiten im Tooltip
  local ri = CreateFrame("Frame", nil, bar)
  ri:SetSize(240, 18)
  ri:SetPoint("RIGHT", show, "LEFT", -10, 0)
  ri:EnableMouse(true)
  ri.text = NewLabel(ri, "GameFontHighlightSmall")
  ri.text:SetPoint("RIGHT")
  ri.text:SetWidth(240)
  ri.text:SetJustifyH("RIGHT")
  if ri.text.SetWordWrap then ri.text:SetWordWrap(false) end
  Tip(ri, "Route", function() return ri.tip end)
  sp.routeInfo = ri

  -- unten: Zusammenfassung, rechts der Hinweis auf alte Preise
  sp.summary = NewLabel(sp, "GameFontHighlight")
  sp.summary:SetPoint("BOTTOMLEFT", 16, 16)
  sp.summary:SetWidth(470)
  sp.summary:SetJustifyH("LEFT")
  if sp.summary.SetWordWrap then sp.summary:SetWordWrap(false) end

  local h = MakeHeader(sp, SCOLS)
  h:SetPoint("TOPLEFT", 14, -68)
  sp.header = h
  sp.list = MakeList(sp, "WritFinderShopScroll")
  sp.list.footer:ClearAllPoints()
  sp.list.footer:SetPoint("BOTTOMRIGHT", -16, 17)
  sp.list.footer:SetWidth(340)
  sp.list.footer:SetJustifyH("RIGHT")
  if sp.list.footer.SetWordWrap then sp.list.footer:SetWordWrap(false) end
  if WF.Sync then WF.Sync.BuildUI(sp) end
end

-- Route einschalten und die Weltkarte oeffnen
function WF:ShowRoute()
  WritFinderDB.shopRoute = true
  WritFinderDB.mapPins = true
  WF:UpdatePins()
  WF:Refresh()
  local OM = _G.OpenMapAPI
  if OM and OM.RefreshMenuToggles then pcall(OM.RefreshMenuToggles) end
  if WorldMapFrame and not WorldMapFrame:IsShown() then
    if ToggleWorldMap then ToggleWorldMap() else ShowUIPanel(WorldMapFrame) end
  end
  -- ohne OpenMap: Kontinent des ersten Stopps zeigen
  if OM and OM.major == 1 and OM.IsStitched and OM.IsStitched() then return end
  local first
  for id, n in pairs(WF.routeOrder or {}) do
    if n == 1 then first = id end
  end
  local loc = first and Loc(first)
  local c = loc and loc.mapID and WF.MapContinent(loc.mapID)
  if c then
    C_Timer.After(0.1, function()
      if WorldMapFrame and WorldMapFrame.SetMapID then WorldMapFrame:SetMapID(c == 1 and 1414 or 1415) end
    end)
  end
end

function WF:RefreshShop()
  local sp = frame.sp
  sp.routeCb:SetChecked(WritFinderDB.shopRoute and true or false)
  local TV = WF.Travel
  sp.flyCb:SetChecked(WritFinderDB.travelFly ~= false)
  sp.boatCb:SetChecked(WritFinderDB.travelBoat ~= false)
  sp.arrowCb:SetChecked(WritFinderDB.arrow ~= false)
  sp.updBtn:SetEnabled(WF.ahOpen and true or false)
  sp.buyBtn:SetEnabled(WF.ahOpen and true or false)
  local data = WF:ShopRows()
  sp.routeBtn:SetEnabled(#data > 0)
  local anyOpen = false
  for _, r in ipairs(data) do if not r.done then anyOpen = true break end end

  -- Route kurz: Zeit und Flugkosten (nur mit offenen Writs, sonst stuende die alte Route da)
  local info, tip = "", nil
  local noFlights = TV and TV.UseFlights() and not TV.HasLearned()
  if TV and WritFinderDB.shopRoute and anyOpen and WF.routeTotal and WF.routeTotal > 0 then
    local parts = { "~" .. TV.Clock(WF.routeTotal) }
    local lines = { "About " .. TV.Clock(WF.routeTotal) .. ". Walking and riding use straight lines, so mountains and detours are not counted." }
    if noFlights then
      parts[#parts + 1] = "|cffff8060learn flight paths|r"
      lines[#lines + 1] = "|cffff8060Open a flight master's map once so WritFinder knows your flight paths.|r"
    elseif TV.UseFlights() then
      if WF.routeCost and WF.routeCost > 0 then
        parts[#parts + 1] = "flights " .. Money(WF.routeCost)
        lines[#lines + 1] = "Flights on this route: about " .. Money(WF.routeCost)
      else
        lines[#lines + 1] = "No flights on this route."
      end
    end
    info = table.concat(parts, "  ·  ") .. (noFlights and "" or "  |cff777777(no mountains)|r")
    tip = table.concat(lines, "\n")
  elseif noFlights then
    info = "|cffff8060learn flight paths|r"
    tip = "Open a flight master's map once so WritFinder knows your flight paths."
  end
  sp.routeInfo.text:SetText(info)
  sp.routeInfo.tip = tip
  sp.routeInfo:SetShown(info ~= "")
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
    sp.summary:SetText(WF.ShopIsParty() and "The party list is empty." or "Your shopping list is empty.")
    list.empty:SetText("Add writs with the bag icon in the Writs tab, or left-click a badge on the map in plan mode.")
    list.empty:Show()
  else
    sp.summary:SetText(open .. " writs   |cff00ff00" .. ready .. " ready|r   still to buy: " .. Money(cost) ..
      (unknown and " |cffff6060+ items not on AH|r" or "") .. "   rep: |cffffd100+" .. rep .. "|r")
    list.empty:Hide()
  end
  list.footer:SetText(stale and "|cffff9933Some prices are over 30 min old: 'Show in AH' updates them.|r" or "")
  if WF.Sync then pcall(WF.Sync.UpdateUI) end
  WF:SetStatus(WF.ShopIsParty() and "Party shopping list" or "Shopping list")
end

function WF:UpdateShopTab()
  if not frame or not frame.tabs or not frame.tabs.shop then return end
  local n = 0
  for id in pairs(WF.ShopList()) do if not IsDone(id) then n = n + 1 end end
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
      for id in pairs(WF.ShopList()) do
        if not IsDone(id) then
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
  if WF.verify then WF:VerifyOnEvent(event, arg1) end
  local C = C_AuctionHouse
  if event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then
    if not (C and C.GetBrowseResults) then return end
    for _, r in ipairs(C.GetBrowseResults() or {}) do
      local id = r.itemKey and r.itemKey.itemID
      -- Varianten mit Suffix ("... of the Owl") sind nicht das gesuchte Item
      local plain = not r.itemKey.itemSuffix or r.itemKey.itemSuffix == 0
      if id and WritFinderDB.debug and WF.goneCheck and WF.goneCheck.ids[id] then
        WF.Debug("AH lists " .. id .. " at " .. tostring(r.minPrice) .. " (ilvl " .. tostring(r.itemKey.itemLevel)
          .. ", suffix " .. tostring(r.itemKey.itemSuffix) .. ", count " .. tostring(r.totalQuantity) .. ")")
      end
      if id and plain and r.minPrice and r.minPrice > 0 then WF:SetLivePrice(id, r.minPrice) end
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
-- sure = die Suche lief sicher (Auctionator); bleibt das AH dann stumm, gibt es nichts
function WF:StartGoneCheck(names, fromShop, sure)
  local chk = WF.goneCheck
  if not chk then
    chk = { ids = {}, events = 0 }
    WF.goneCheck = chk
    chk.ticker = C_Timer.NewTicker(0.5, function()
      local ok, err = pcall(WF.TickGoneCheck, WF)
      if not ok then WF:CancelGoneCheck(); WF.Debug("error: " .. tostring(err)) end
    end)
  end
  local now = GetTime()
  chk.started, chk.last = now, now
  chk.fromShop = chk.fromShop or fromShop
  chk.sure = chk.sure or sure
  for _, n in ipairs(names) do
    local id = IDByName(n)
    WF.Debug("search started: " .. n .. " = " .. tostring(id))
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
  WF.verify = nil
end

function WF:TickGoneCheck()
  local chk = WF.goneCheck
  if not chk then return end
  local now = GetTime()
  if now - chk.last < GONE_QUIET and now - chk.started < GONE_MAX then return end
  WF:CancelGoneCheck()
  local unseen = {}
  local pt = WritFinderDB.priceTime or {}
  for id, e in pairs(chk.ids) do
    if not pt[id] or pt[id] < e.t0 then unseen[#unseen + 1] = id
    else WF.Debug("search: saw " .. e.name .. " (" .. id .. ") at " .. tostring(WritFinderDB.prices[id])) end
  end
  local ran = chk.events > 0 or chk.sure or false
  WF.Debug("search done: " .. chk.events .. " AH answers, " .. #unseen .. " not seen")
  if #unseen == 0 then return end
  -- Nicht gesehen heisst noch nicht ausverkauft: direkt beim AH nachfragen
  local C = C_AuctionHouse
  if C and C.SendSearchQuery and WF.ItemKey and not WF.ABBusy() then
    WF:VerifyGone(unseen, ran, chk.fromShop)
  elseif ran then
    -- (ohne jede Antwort ist die Suche wohl gar nicht gelaufen: dann nichts markieren)
    WF:MarkGone(unseen, chk.fromShop)
  end
end

-- Eine nach der anderen direkt suchen; was dabei nichts liefert, ist wirklich weg
function WF:VerifyGone(ids, fallback, fromShop)
  WF.verify = { list = ids, i = 0, gone = {}, unknown = {}, fallback = fallback, fromShop = fromShop }
  WF:VerifyNext()
end

function WF:VerifyNext()
  local v = WF.verify
  if not v then return end
  v.i = v.i + 1
  local id = v.list[v.i]
  if not id then
    WF.verify = nil
    local gone = {}
    for _, g in ipairs(v.gone) do gone[#gone + 1] = g end
    -- ohne Antwort: wie bisher nach der Auctionator-Suche entscheiden
    if v.fallback then for _, u in ipairs(v.unknown) do gone[#gone + 1] = u end end
    if #gone > 0 then WF:MarkGone(gone, v.fromShop) else WF:Refresh() end
    return
  end
  v.id, v.tries, v.alt, v.waitSaid = id, 0, false, nil
  WF.Debug("verify " .. id .. " (" .. (GetName(id) or "?") .. "): asking the AH directly")
  local token = {}
  v.token = token
  WF:VerifySend()
  C_Timer.After(8, function()
    if WF.verify == v and v.token == token then
      WF.Debug("verify " .. id .. ": no answer from the AH")
      v.unknown[#v.unknown + 1] = id
      WF:VerifyNext()
    end
  end)
end

function WF:VerifySend()
  local v = WF.verify
  if not v or not v.id or not WF.ahOpen then return end
  local C = C_AuctionHouse
  local id = v.id
  local key, gear = WF.ItemKey(id, v.alt)
  v.gear = gear
  if (C.IsThrottledMessageSystemReady and not C.IsThrottledMessageSystemReady())
    or (C.GetItemKeyInfo and not C.GetItemKeyInfo(key)) then
    if not v.waitSaid then v.waitSaid = true; WF.Debug("verify " .. id .. ": waiting for the AH / item info") end
    C_Timer.After(0.2, function() if WF.verify == v and v.id == id then WF:VerifySend() end end)
    return
  end
  pcall(C.SendSearchQuery, key, { { sortOrder = 0, reverseSort = false } }, false)
end

function WF:VerifyOnEvent(event, arg1)
  local v = WF.verify
  if not v or not v.id then return end
  local C = C_AuctionHouse
  local id = v.id
  local has, full, qty, n
  if event == "COMMODITY_SEARCH_RESULTS_UPDATED" and arg1 == id then
    has = C.HasSearchResults and C.HasSearchResults(C.MakeItemKey(id))
    full = C.HasFullCommoditySearchResults and C.HasFullCommoditySearchResults(id)
    qty = C.GetCommoditySearchResultsQuantity and C.GetCommoditySearchResultsQuantity(id)
    n = C.GetNumCommoditySearchResults and C.GetNumCommoditySearchResults(id) or 0
  elseif event == "ITEM_SEARCH_RESULTS_UPDATED" and type(arg1) == "table" and arg1.itemID == id then
    has = C.HasSearchResults and C.HasSearchResults(arg1)
    full = C.HasFullItemSearchResults and C.HasFullItemSearchResults(arg1)
    qty = C.GetItemSearchResultsQuantity and C.GetItemSearchResultsQuantity(arg1)
    n = C.GetNumItemSearchResults and C.GetNumItemSearchResults(arg1) or 0
  else
    return
  end
  local function Next() v.token = nil; v.id = nil; C_Timer.After(0.1, function() WF:VerifyNext() end) end
  WF.Debug("verify " .. id .. (v.alt and " (no ilvl)" or "") .. ": has=" .. tostring(has) .. " full=" .. tostring(full)
    .. " qty=" .. tostring(qty) .. " n=" .. tostring(n) .. " try=" .. v.tries)
  if n > 0 then Next() return end   -- gibt es noch, den Preis setzt OnLiveResults
  -- leere Antwort: kann "noch nicht da" heissen, darum ein paar Mal nachfragen.
  -- Bleibt sie leer, hat das AH geantwortet: es gibt keins.
  if ((has == false) or (has and full == false and (qty or 0) == 0)) and v.tries < 3 then
    v.tries = v.tries + 1
    C_Timer.After(0.5, function() if WF.verify == v and v.id == id then WF:VerifySend() end end)
    return
  end
  if v.gear and not v.alt then        -- Ausruestung: einmal ohne Itemlevel probieren
    v.alt, v.tries = true, 0
    WF:VerifySend()
    return
  end
  v.gone[#v.gone + 1] = id
  Next()
end

-- Als ausverkauft markieren; Einkaufsliste: Popup fuer Writs, denen jetzt eine Haelfte fehlt
function WF:MarkGone(ids, fromShop)
  local gone, names = {}, {}
  for _, id in ipairs(ids) do
    WF:SetLivePrice(id, nil)
    gone[id] = true
    names[#names + 1] = GetName(id) or ("item " .. id)
  end
  if #names > 0 then Print("Not on the AH: " .. table.concat(names, ", ")) end
  WF.liveChanged = false

  -- Einkaufsliste: Writs, bei denen jetzt Writ oder Item fehlt (selbst herstellbar zaehlt nicht als fehlend)
  local rowIDs, lines = {}, {}
  for _, r in ipairs(WF:ShopRows()) do
    if not r.done and not r.bought then
      local iid = IDByName(r.target)
      if not r.haveItem and not r.itemPrice and iid and gone[iid] then
        rowIDs[#rowIDs + 1] = r.id
        lines[#lines + 1] = r.target .. " |cff999999(item sold out)|r"
      elseif not r.haveWrit and not r.writPrice and gone[r.id] then
        rowIDs[#rowIDs + 1] = r.id
        lines[#lines + 1] = r.target .. " |cff999999(writ sold out)|r"
      end
    end
  end
  WF:Refresh()
  WF:UpdatePins()
  if #rowIDs > 0 then WF:ShowGonePopup(rowIDs, lines, fromShop) end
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
  -- erst verstecken, dann OnHide setzen: sonst bricht das erste Oeffnen den Lauf gleich wieder ab
  f:Hide()
  f:SetScript("OnHide", function() WF:ABStop() end)
  tinsert(UISpecialFrames, "WritFinderBuyFrame")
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
  if not need then
    if part == "writ" then return WF.HaveText(c.writID, 1, "have") end
    return c.itemID and WF.HaveText(c.itemID, c.r.qty, "have") or "|cff00ff00have|r"
  end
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

-- Ausruestung steht im AH unter Item + Itemlevel; alt = ohne Itemlevel suchen
function AB.Key(id, alt)
  local C = C_AuctionHouse
  local classID = select(6, GetItemInfoInstant(id))
  if not alt and (classID == 2 or classID == 4) then
    local lvl = select(4, GetItemInfo(id))
    if lvl and lvl > 0 then return C.MakeItemKey(id, lvl), true end
  end
  return C.MakeItemKey(id), false
end

function WF:ABNextQuery()
  if AB.state ~= "scan" then return end
  AB.qi = AB.qi + 1
  local id = AB.queue[AB.qi]
  if not id then WF:ABReview() return end
  AB.waitID, AB.tries, AB.altKey = id, 0, false
  local token = {}
  AB.waitToken = token
  local f = ABFrame()
  f.buy:SetText(string.format("Checking the AH... %d/%d", AB.qi, #AB.queue))
  WF:ABSend()
  -- keine Antwort: als "unbekannt" weiter, nicht als ausverkauft
  C_Timer.After(10, function()
    if AB.state == "scan" and AB.waitToken == token then
      AB.market[id] = { timeout = true }
      WF:ABNextQuery()
    end
  end)
end

-- Die Suche wird vom Server ignoriert, solange das Item nicht im Cache ist (wie bei Auctionator)
function WF:ABSend()
  if AB.state ~= "scan" then return end
  local C = C_AuctionHouse
  local id = AB.waitID
  local key, gear = AB.Key(id, AB.altKey)
  AB.gearKey = gear
  if (C.IsThrottledMessageSystemReady and not C.IsThrottledMessageSystemReady())
    or (C.GetItemKeyInfo and not C.GetItemKeyInfo(key)) then
    C_Timer.After(0.2, function() if AB.waitID == id then WF:ABSend() end end)
    return
  end
  pcall(C.SendSearchQuery, key, SortPrice(), false)
end

-- Manchmal kommt eine leere Antwort, obwohl es Angebote gibt: dann nochmal suchen
WF.ItemKey = AB.Key
function WF.ABBusy() return AB.state == "scan" or AB.state == "buying" end

function AB.Retry(id, has, full, qty)
  local odd = (has == false) or (has and full == false and (qty or 0) == 0)
  if not odd then return false end
  if AB.tries < 3 then
    AB.tries = AB.tries + 1
    C_Timer.After(0.5, function() if AB.waitID == id then WF:ABSend() end end)
  else
    AB.market[id] = { timeout = true }
    AB.waitToken = nil
    C_Timer.After(0.1, function() WF:ABNextQuery() end)
  end
  return true
end

function WF:ABOnSearch(event, arg1)
  local id = AB.waitID
  local C = C_AuctionHouse
  local list = {}
  if event == "COMMODITY_SEARCH_RESULTS_UPDATED" then
    if arg1 ~= id then return end
    if AB.Retry(id, C.HasSearchResults and C.HasSearchResults(C.MakeItemKey(id)),
      C.HasFullCommoditySearchResults and C.HasFullCommoditySearchResults(id),
      C.GetCommoditySearchResultsQuantity and C.GetCommoditySearchResultsQuantity(id)) then return end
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
    if AB.Retry(id, C.HasSearchResults and C.HasSearchResults(arg1),
      C.HasFullItemSearchResults and C.HasFullItemSearchResults(arg1),
      C.GetItemSearchResultsQuantity and C.GetItemSearchResultsQuantity(arg1)) then return end
    for i = 1, C.GetNumItemSearchResults(arg1) or 0 do
      local info = C.GetItemSearchResultInfo(arg1, i)
      if info and info.auctionID and info.buyoutAmount and info.buyoutAmount > 0 and not info.containsOwnerItem then
        list[#list + 1] = { auctionID = info.auctionID, price = info.buyoutAmount, qty = info.quantity or 1 }
      end
    end
    -- Ausruestung mit Itemlevel nichts gefunden: einmal ohne Itemlevel probieren
    if #list == 0 and AB.gearKey and not AB.altKey then
      AB.altKey, AB.tries = true, 0
      WF:ABSend()
      return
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

-- Naechste Crate-Quest waehlen. Der Server bietet die Quest fuer die naechste Crate manchmal
-- erst kurz nach dem neuen Gossip-Fenster an: dann ein paar Mal nachschauen
function WF:CrateRunNext(tries)
  local run = WF.crateRun
  if not run then return end
  local sel = FindCrateQuest()
  if sel then sel() return end
  tries = tries or 0
  local list = (GossipFrame and GossipFrame:IsShown())
    or (QuestFrameGreetingPanel and QuestFrameGreetingPanel:IsShown())
  if tries < 8 and list and CountSealedCrates() > 0 then
    C_Timer.After(0.5, function()
      if WF.crateRun == run then WF:CrateRunNext(tries + 1) end
    end)
  end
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
    if not open then WF:FinishCrateRun() return end
    -- Fenster offen, aber keine Quest gewaehlt: nochmal nach der naechsten Crate schauen
    if (GossipFrame and GossipFrame:IsShown()) or (QuestFrameGreetingPanel and QuestFrameGreetingPanel:IsShown()) then
      WF:CrateRunNext()
    end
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
    WF:CrateRunNext()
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
    WritFinderDB.done = nil -- Tages-Markierungen von vor dem Hotfix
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
    Filter()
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
    if next(WF.ShopList()) then WF:UpdatePins() end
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
  elseif msg == "arrow" then
    if WF.Arrow then WF.Arrow.Toggle() end
  elseif msg == "debug" then
    WritFinderDB.debug = not WritFinderDB.debug or nil
    Print("Debug output: " .. (WritFinderDB.debug and "on" or "off"))
  elseif msg == "help" then
    Print("/writs = toggle window (tabs Writs and Crates), /writs scan = scan AH (AH must be open), /writs buy = buy the shopping list (AH must be open), /writs map = toggle map icons, /writs minimap = show/hide the minimap button, /writs reset = clear prices, /writs arrow = show/hide the route arrow, /writs debug = show what AH searches find")
  else
    WF:Toggle()
  end
end
