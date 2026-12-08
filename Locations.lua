-- Abgabeorte der Craftsman's Writs, nach Writ-Item-ID.
-- mapID = uiMapID der Zonenkarte, x/y von 0 bis 1 auf dieser Karte.
-- Quelle: QuestieDB (https://github.com/Questie/QuestieDB), GPLv3.

local _, NS = ...
NS.LOCATIONS = {
  [264012] = { mapID = 1417, x = 0.4868, y = 0.5578, zone = "Arathi Highlands", npc = "Muggol Breezebeard" }, -- quest 94212, npc 257296
  [264013] = { mapID = 1440, x = 0.6024, y = 0.7266, zone = "Ashenvale", npc = "Ash'alari" }, -- quest 94213, npc 257315
  [264014] = { mapID = 1431, x = 0.8182, y = 0.1977, zone = "Duskwood", npc = "Kzixx" }, -- quest 94214, npc 3134
  [264015] = { mapID = 1424, x = 0.6240, y = 0.6923, zone = "Hillsbrad Foothills", npc = "Webbed Mudsnout Gnoll" }, -- quest 94215, npc 261928
  [264016] = { mapID = 1442, x = 0.5899, y = 0.6260, zone = "Stonetalon Mountains", npc = "Ziz Fizziks" }, -- quest 94216, npc 4201
  [264017] = { mapID = 1434, x = 0.2959, y = 0.4738, zone = "Stranglethorn Vale", npc = "Short John Mithril" }, -- quest 94217, npc 14508
  [264018] = { mapID = 1441, x = 0.7722, y = 0.7740, zone = "Thousand Needles", npc = "Rizzle Brassbolts" }, -- quest 94218, npc 4720
  [264019] = { mapID = 1437, x = 0.5020, y = 0.3774, zone = "Wetlands", npc = "Kixxle" }, -- quest 94219, npc 8305
  [264020] = { mapID = 1416, x = 0.3062, y = 0.6102, zone = "Alterac Mountains", npc = "Alan Sneeks" }, -- quest 94220, npc 257282
  [264021] = { mapID = 1417, x = 0.4868, y = 0.5578, zone = "Arathi Highlands", npc = "Muggol Breezebeard" }, -- quest 94221, npc 257296
  [264022] = { mapID = 1440, x = 0.7847, y = 0.6889, zone = "Ashenvale", npc = "Cowardly Peon" }, -- quest 94222, npc 257316
  [264023] = { mapID = 1431, x = 0.2627, y = 0.3619, zone = "Duskwood", npc = "Battered Trunk" }, -- quest 94223, object 642320
  [264024] = { mapID = 1424, x = 0.8002, y = 0.4847, zone = "Hillsbrad Foothills", npc = "Gorgrash" }, -- quest 94224, npc 261932
  [264025] = { mapID = 1442, x = 0.5899, y = 0.6260, zone = "Stonetalon Mountains", npc = "Ziz Fizziks" }, -- quest 94225, npc 4201
  [264026] = { mapID = 1434, x = 0.2778, y = 0.7707, zone = "Stranglethorn Vale", npc = "\"Sea Wolf\" MacKinley" }, -- quest 94226, npc 2501
  [264027] = { mapID = 1441, x = 0.7961, y = 0.7563, zone = "Thousand Needles", npc = "\"Plucky\" Johnson" }, -- quest 94227, npc 6626
  [264028] = { mapID = 1437, x = 0.5020, y = 0.3774, zone = "Wetlands", npc = "Kixxle" }, -- quest 94228, npc 8305
  [264029] = { mapID = 1416, x = 0.3062, y = 0.6102, zone = "Alterac Mountains", npc = "Alan Sneeks" }, -- quest 94229, npc 257282
  [264030] = { mapID = 1417, x = 0.3398, y = 0.2332, zone = "Arathi Highlands", npc = "Alyce" }, -- quest 94230, npc 257304
  [264031] = { mapID = 1440, x = 0.8213, y = 0.5099, zone = "Ashenvale", npc = "Grembly" }, -- quest 94231, npc 257317
  [264032] = { mapID = 1431, x = 0.8182, y = 0.1977, zone = "Duskwood", npc = "Kzixx" }, -- quest 94232, npc 3134
  [264033] = { mapID = 1424, x = 0.8002, y = 0.4847, zone = "Hillsbrad Foothills", npc = "Gorgrash" }, -- quest 94233, npc 261932
  [264034] = { mapID = 1442, x = 0.5899, y = 0.6260, zone = "Stonetalon Mountains", npc = "Ziz Fizziks" }, -- quest 94234, npc 4201
  [264035] = { mapID = 1434, x = 0.2760, y = 0.7748, zone = "Stranglethorn Vale", npc = "Scooty" }, -- quest 94235, npc 7853
  [264036] = { mapID = 1441, x = 0.8033, y = 0.7609, zone = "Thousand Needles", npc = "Razzeric" }, -- quest 94236, npc 4706
  [264037] = { mapID = 1437, x = 0.5020, y = 0.3774, zone = "Wetlands", npc = "Kixxle" }, -- quest 94237, npc 8305
  [264038] = { mapID = 1416, x = 0.3840, y = 0.6113, zone = "Alterac Mountains", npc = "Sos'mol" }, -- quest 94238, npc 257281
  [264039] = { mapID = 1417, x = 0.3398, y = 0.2332, zone = "Arathi Highlands", npc = "Alyce" }, -- quest 94239, npc 257304
  [264040] = { mapID = 1440, x = 0.6477, y = 0.8015, zone = "Ashenvale", npc = "Murache" }, -- quest 94240, npc 257322
  [264041] = { mapID = 1431, x = 0.8182, y = 0.1977, zone = "Duskwood", npc = "Kzixx" }, -- quest 94241, npc 3134
  [264042] = { mapID = 1424, x = 0.8014, y = 0.3889, zone = "Hillsbrad Foothills", npc = "Kris Legace" }, -- quest 94242, npc 3536
  [264043] = { mapID = 1442, x = 0.5899, y = 0.6260, zone = "Stonetalon Mountains", npc = "Ziz Fizziks" }, -- quest 94243, npc 4201
  [264044] = { mapID = 1434, x = 0.2813, y = 0.7442, zone = "Stranglethorn Vale", npc = "Narkk" }, -- quest 94244, npc 2663
  [264045] = { mapID = 1441, x = 0.7990, y = 0.7674, zone = "Thousand Needles", npc = "Goblin Pit Boss" }, -- quest 94245, npc 4496
  [264046] = { mapID = 1437, x = 0.5020, y = 0.3774, zone = "Wetlands", npc = "Kixxle" }, -- quest 94246, npc 8305
  [264047] = { mapID = 1416, x = 0.3062, y = 0.6102, zone = "Alterac Mountains", npc = "Alan Sneeks" }, -- quest 94247, npc 257282
  [264048] = { mapID = 1417, x = 0.3398, y = 0.2332, zone = "Arathi Highlands", npc = "Alyce" }, -- quest 94248, npc 257304
  [264049] = { mapID = 1440, x = 0.7847, y = 0.6889, zone = "Ashenvale", npc = "Cowardly Peon" }, -- quest 94249, npc 257316
  [264050] = { mapID = 1431, x = 0.8182, y = 0.1977, zone = "Duskwood", npc = "Kzixx" }, -- quest 94250, npc 3134
  [264051] = { mapID = 1416, x = 0.8050, y = 0.6692, zone = "Alterac Mountains", npc = "Bath'rah the Windwatcher" }, -- quest 94251, npc 6176
  [264052] = { mapID = 1442, x = 0.5899, y = 0.6260, zone = "Stonetalon Mountains", npc = "Ziz Fizziks" }, -- quest 94252, npc 4201
  [264053] = { mapID = 1434, x = 0.5066, y = 0.1926, zone = "Stranglethorn Vale", npc = "Hekshi" }, -- quest 94253, npc 261961
  [264054] = { mapID = 1441, x = 0.7829, y = 0.7570, zone = "Thousand Needles", npc = "Magus Tirth" }, -- quest 94254, npc 6548
  [264055] = { mapID = 1437, x = 0.5020, y = 0.3774, zone = "Wetlands", npc = "Kixxle" }, -- quest 94255, npc 8305
  [264056] = { mapID = 1418, x = 0.2595, y = 0.4487, zone = "Badlands", npc = "Lotwil Veriatus" }, -- quest 94256, npc 2921
  [264057] = { mapID = 1443, x = 0.5042, y = 0.8665, zone = "Desolace", npc = "Centaur Pariah" }, -- quest 94257, npc 13717
  [264058] = { mapID = 1445, x = 0.3515, y = 0.3826, zone = "Dustwallow Marsh", npc = "Mudcrush Durtfeet" }, -- quest 94258, npc 4503
  [264059] = { mapID = 1448, x = 0.5121, y = 0.8211, zone = "Felwood", npc = "Greta Mosshoof" }, -- quest 94259, npc 10922
  [264060] = { mapID = 1444, x = 0.7241, y = 0.5247, zone = "Feralas", npc = "Scout Raroul" }, -- quest 94260, npc 262143
  [264061] = { mapID = 1450, x = 0.5621, y = 0.3064, zone = "Moonglade", npc = "Dendrite Starblaze" }, -- quest 94261, npc 11802
  [264062] = { mapID = 2548, x = 0.7691, y = 0.5407, zone = "Riverglades", npc = "Spek" }, -- quest 94262, npc 262284
  [264063] = { mapID = 1427, x = 0.4106, y = 0.5829, zone = "Searing Gorge", npc = "Durganon" }, -- quest 94263, npc 262294
  [264064] = { mapID = 1435, x = 0.6239, y = 0.5285, zone = "Swamp of Sorrows", npc = "Mukomonji" }, -- quest 94264, npc 262306
  [264065] = { mapID = 1446, x = 0.5089, y = 0.2696, zone = "Tanaris", npc = "Alchemist Pestlezugg" }, -- quest 94265, npc 5594
  [264066] = { mapID = 1425, x = 0.8013, y = 0.5539, zone = "The Hinterlands", npc = "Juo" }, -- quest 94266, npc 262388
  [264067] = { mapID = 1449, x = 0.4350, y = 0.0742, zone = "Un'Goro Crater", npc = "Spark Nilminer" }, -- quest 94267, npc 9272
  [264068] = { mapID = 1418, x = 0.4429, y = 0.1142, zone = "Badlands", npc = "Furious Shadowforge Digger" }, -- quest 94268, npc 257429
  [264069] = { mapID = 1443, x = 0.6233, y = 0.3899, zone = "Desolace", npc = "Bibbly F'utzbuckle" }, -- quest 94269, npc 11438
  [264070] = { mapID = 1445, x = 0.4099, y = 0.2788, zone = "Dustwallow Marsh", npc = "Ugbert" }, -- quest 94270, npc 270919
  [264071] = { mapID = 1448, x = 0.5089, y = 0.8162, zone = "Felwood", npc = "Taronn Redfeather" }, -- quest 94271, npc 10921
  [264072] = { mapID = 1444, x = 0.7241, y = 0.5247, zone = "Feralas", npc = "Scout Raroul" }, -- quest 94272, npc 262143
  [264073] = { mapID = 1450, x = 0.5118, y = 0.4231, zone = "Moonglade", npc = "Meliri" }, -- quest 94273, npc 12024
  [264074] = { mapID = 2548, x = 0.7691, y = 0.5407, zone = "Riverglades", npc = "Spek" }, -- quest 94274, npc 262284
  [264075] = { mapID = 1427, x = 0.3880, y = 0.2851, zone = "Searing Gorge", npc = "Master Smith Burninate" }, -- quest 94275, npc 14624
  [264076] = { mapID = 1435, x = 0.6239, y = 0.5285, zone = "Swamp of Sorrows", npc = "Mukomonji" }, -- quest 94276, npc 262306
  [264077] = { mapID = 1446, x = 0.5249, y = 0.2845, zone = "Tanaris", npc = "Spigot Operator Luglunket" }, -- quest 94277, npc 7408
  [264078] = { mapID = 1425, x = 0.2671, y = 0.4859, zone = "The Hinterlands", npc = "Gilveradin Sunchaser" }, -- quest 94278, npc 7801
  [264079] = { mapID = 1449, x = 0.7164, y = 0.7596, zone = "Un'Goro Crater", npc = "Torwa Pathfinder" }, -- quest 94279, npc 9619
  [264080] = { mapID = 1418, x = 0.6769, y = 0.5170, zone = "Badlands", npc = "Garyanne Fleezlebop" }, -- quest 94280, npc 257437
  [264081] = { mapID = 1443, x = 0.6233, y = 0.3899, zone = "Desolace", npc = "Bibbly F'utzbuckle" }, -- quest 94281, npc 11438
  [264082] = { mapID = 1445, x = 0.5400, y = 0.5648, zone = "Dustwallow Marsh", npc = "The Ravenous" }, -- quest 94282, npc 262072
  [264083] = { mapID = 1448, x = 0.5135, y = 0.8201, zone = "Felwood", npc = "Jessir Moonbow" }, -- quest 94283, npc 11019
  [264084] = { mapID = 1444, x = 0.7241, y = 0.5247, zone = "Feralas", npc = "Scout Raroul" }, -- quest 94284, npc 262143
  [264085] = { mapID = 1450, x = 0.5334, y = 0.4270, zone = "Moonglade", npc = "Narianna" }, -- quest 94285, npc 12029
  [264086] = { mapID = 2548, x = 0.7691, y = 0.5407, zone = "Riverglades", npc = "Spek" }, -- quest 94286, npc 262284
  [264087] = { mapID = 1427, x = 0.4106, y = 0.5829, zone = "Searing Gorge", npc = "Durganon" }, -- quest 94287, npc 262294
  [264088] = { mapID = 1435, x = 0.6998, y = 0.4160, zone = "Swamp of Sorrows", npc = "Bullets Bigblast" }, -- quest 94288, npc 262379
  [264089] = { mapID = 1446, x = 0.5230, y = 0.2689, zone = "Tanaris", npc = "Jhordy Lapforge" }, -- quest 94289, npc 14743
  [264090] = { mapID = 1425, x = 0.2694, y = 0.4859, zone = "The Hinterlands", npc = "Rhapsody Shindigger" }, -- quest 94290, npc 5634
  [264091] = { mapID = 1449, x = 0.4410, y = 0.0719, zone = "Un'Goro Crater", npc = "Gibbert" }, -- quest 94291, npc 3000
  [264092] = { mapID = 1418, x = 0.6194, y = 0.5426, zone = "Badlands", npc = "Garek" }, -- quest 94292, npc 2888
  [264093] = { mapID = 1443, x = 0.3888, y = 0.2716, zone = "Desolace", npc = "Azore Aldamort" }, -- quest 94293, npc 11863
  [264094] = { mapID = 1445, x = 0.5400, y = 0.5648, zone = "Dustwallow Marsh", npc = "The Ravenous" }, -- quest 94294, npc 262072
  [264095] = { mapID = 1448, x = 0.5096, y = 0.8158, zone = "Felwood", npc = "Ivy Leafrunner" }, -- quest 94295, npc 10924
  [264096] = { mapID = 1444, x = 0.7241, y = 0.5247, zone = "Feralas", npc = "Scout Raroul" }, -- quest 94296, npc 262143
  [264097] = { mapID = 1450, x = 0.5334, y = 0.4270, zone = "Moonglade", npc = "Narianna" }, -- quest 94297, npc 12029
  [264098] = { mapID = 2548, x = 0.7691, y = 0.5407, zone = "Riverglades", npc = "Spek" }, -- quest 94298, npc 262284
  [264099] = { mapID = 1427, x = 0.3835, y = 0.2774, zone = "Searing Gorge", npc = "Evonice Sootsmoker" }, -- quest 94299, npc 14628
  [264100] = { mapID = 1435, x = 0.6239, y = 0.5285, zone = "Swamp of Sorrows", npc = "Mukomonji" }, -- quest 94300, npc 262306
  [264101] = { mapID = 1446, x = 0.6699, y = 0.2236, zone = "Tanaris", npc = "Yeh'kinya" }, -- quest 94301, npc 8579
  [264102] = { mapID = 1425, x = 0.8013, y = 0.5539, zone = "The Hinterlands", npc = "Juo" }, -- quest 94302, npc 262388
  [264103] = { mapID = 1449, x = 0.4327, y = 0.0773, zone = "Un'Goro Crater", npc = "Nergal" }, -- quest 94303, npc 12959
  [264104] = { mapID = 1418, x = 0.4239, y = 0.5293, zone = "Badlands", npc = "Rigglefuzz" }, -- quest 94304, npc 2817
  [264105] = { mapID = 1443, x = 0.6220, y = 0.3963, zone = "Desolace", npc = "Willow" }, -- quest 94305, npc 13656
  [264106] = { mapID = 1445, x = 0.4606, y = 0.5709, zone = "Dustwallow Marsh", npc = "Tabetha" }, -- quest 94306, npc 6546
  [264107] = { mapID = 1448, x = 0.5135, y = 0.8151, zone = "Felwood", npc = "Eridan Bluewind" }, -- quest 94307, npc 9116
  [264108] = { mapID = 1448, x = 0.4136, y = 0.4502, zone = "Felwood", npc = "Impsy" }, -- quest 94308, npc 14470
  [264109] = { mapID = 1450, x = 0.5177, y = 0.3258, zone = "Moonglade", npc = "Mylentha Riverbend" }, -- quest 94309, npc 11795
  [264110] = { mapID = 2548, x = 0.7691, y = 0.5407, zone = "Riverglades", npc = "Spek" }, -- quest 94310, npc 262284
  [264111] = { mapID = 1427, x = 0.3774, y = 0.2656, zone = "Searing Gorge", npc = "Lookout Captain Lolo Longstriker" }, -- quest 94311, npc 14634
  [264112] = { mapID = 1435, x = 0.6998, y = 0.4160, zone = "Swamp of Sorrows", npc = "Bullets Bigblast" }, -- quest 94312, npc 262379
  [264113] = { mapID = 1446, x = 0.5101, y = 0.2736, zone = "Tanaris", npc = "Vizzklick" }, -- quest 94313, npc 6568
  [264114] = { mapID = 1425, x = 0.3375, y = 0.7521, zone = "The Hinterlands", npc = "Atal'ai Exile" }, -- quest 94314, npc 5598
  [264115] = { mapID = 1449, x = 0.4370, y = 0.0724, zone = "Un'Goro Crater", npc = "Petra Grossen" }, -- quest 94315, npc 9273
  [264116] = { mapID = 1447, x = 0.2925, y = 0.4021, zone = "Azshara", npc = "Archmage Xylem" }, -- quest 94316, npc 8379
  [264117] = { mapID = 1419, x = 0.5198, y = 0.3565, zone = "Blasted Lands", npc = "Kum'isha the Collector" }, -- quest 94317, npc 7363
  [264118] = { mapID = 1428, x = 0.1244, y = 0.3163, zone = "Burning Steppes", npc = "Gorzeeki Wildeyes" }, -- quest 94318, npc 14437
  [264119] = { mapID = 1430, x = 0.4699, y = 0.7532, zone = "Deadwind Pass", npc = "Hastings" }, -- quest 94319, npc 257743
  [264120] = { mapID = 1423, x = 0.5092, y = 0.1148, zone = "Eastern Plaguelands", npc = "Adon" }, -- quest 94320, npc 11706
  [264121] = { mapID = 1452, x = 0.5398, y = 0.9039, zone = "Winterspring", npc = "Earthcaller Franzahl" }, -- quest 94321, npc 14348
  [264122] = { mapID = 1451, x = 0.8205, y = 0.1808, zone = "Silithus", npc = "Jarund Stoutstrider" }, -- quest 94322, npc 11805
  [264123] = { mapID = 1422, x = 0.5957, y = 0.5315, zone = "Western Plaguelands", npc = "Kirala Fairgrass" }, -- quest 94323, npc 262024
  [264124] = { mapID = 1452, x = 0.6484, y = 0.3322, zone = "Winterspring", npc = "Bor'dorc" }, -- quest 94324, npc 262041
  [264125] = { mapID = 1447, x = 0.3001, y = 0.4018, zone = "Azshara", npc = "Rayan Dawnrisen" }, -- quest 94325, npc 11705
  [264126] = { mapID = 1419, x = 0.5198, y = 0.3565, zone = "Blasted Lands", npc = "Kum'isha the Collector" }, -- quest 94326, npc 7363
  [264127] = { mapID = 1428, x = 0.3842, y = 0.3544, zone = "Burning Steppes", npc = "Ugkragg" }, -- quest 94327, npc 257673
  [264128] = { mapID = 1430, x = 0.4835, y = 0.6872, zone = "Deadwind Pass", npc = "Calliard" }, -- quest 94328, npc 257750
  [264129] = { mapID = 1423, x = 0.6299, y = 0.4324, zone = "Eastern Plaguelands", npc = "Injured Soldier" }, -- quest 94329, npc 261992
  [264131] = { mapID = 1451, x = 0.5645, y = 0.3628, zone = "Silithus", npc = "Cenarion Hold Berserker" }, -- quest 94331, npc 261998
  [264133] = { mapID = 1452, x = 0.6080, y = 0.3860, zone = "Winterspring", npc = "Xizzer Fizzbolt" }, -- quest 94333, npc 11185
  [264134] = { mapID = 1447, x = 0.3001, y = 0.4018, zone = "Azshara", npc = "Rayan Dawnrisen" }, -- quest 94334, npc 11705
  [264135] = { mapID = 1419, x = 0.5198, y = 0.3565, zone = "Blasted Lands", npc = "Kum'isha the Collector" }, -- quest 94335, npc 7363
  [264136] = { mapID = 1428, x = 0.3842, y = 0.3544, zone = "Burning Steppes", npc = "Ugkragg" }, -- quest 94336, npc 257673
  [264137] = { mapID = 1430, x = 0.4699, y = 0.7532, zone = "Deadwind Pass", npc = "Hastings" }, -- quest 94337, npc 257743
  [264138] = { mapID = 1423, x = 0.6993, y = 0.5372, zone = "Eastern Plaguelands", npc = "Caretaker Alen" }, -- quest 94338, npc 11038
  [264139] = { mapID = 2482, x = 0.6010, y = 0.6118, zone = "Mount Hyjal", npc = "Kaylaena Springwhisper" }, -- quest 94339, npc 249235
  [264140] = { mapID = 1451, x = 0.4867, y = 0.3700, zone = "Silithus", npc = "Khur Hornstriker" }, -- quest 94340, npc 15175
  [264141] = { mapID = 1422, x = 0.6574, y = 0.7610, zone = "Western Plaguelands", npc = "Suspicious Adventurer" }, -- quest 94341, npc 262033
  [264144] = { mapID = 1419, x = 0.5198, y = 0.3565, zone = "Blasted Lands", npc = "Kum'isha the Collector" }, -- quest 94344, npc 7363
  [264146] = { mapID = 1430, x = 0.4699, y = 0.7532, zone = "Deadwind Pass", npc = "Hastings" }, -- quest 94346, npc 257743
  [264147] = { mapID = 1423, x = 0.7179, y = 0.5025, zone = "Eastern Plaguelands", npc = "Quartermaster Miranda Breechlock" }, -- quest 94347, npc 11536
  [264148] = { mapID = 1452, x = 0.5398, y = 0.9039, zone = "Winterspring", npc = "Earthcaller Franzahl" }, -- quest 94348, npc 14348
  [264150] = { mapID = 1422, x = 0.3820, y = 0.7241, zone = "Western Plaguelands", npc = "Fallen Adventurer" }, -- quest 94350, npc 262016
  [264151] = { mapID = 1452, x = 0.6167, y = 0.3783, zone = "Winterspring", npc = "Blixxrak" }, -- quest 94351, npc 11183
  [264152] = { mapID = 1447, x = 0.3002, y = 0.4014, zone = "Azshara", npc = "Joy Ar'nareth" }, -- quest 94352, npc 11707
  [264153] = { mapID = 1419, x = 0.5198, y = 0.3565, zone = "Blasted Lands", npc = "Kum'isha the Collector" }, -- quest 94353, npc 7363
  [264154] = { mapID = 1428, x = 0.1244, y = 0.3163, zone = "Burning Steppes", npc = "Gorzeeki Wildeyes" }, -- quest 94354, npc 14437
  [264155] = { mapID = 1430, x = 0.4699, y = 0.7532, zone = "Deadwind Pass", npc = "Hastings" }, -- quest 94355, npc 257743
  [264156] = { mapID = 1423, x = 0.1136, y = 0.2660, zone = "Eastern Plaguelands", npc = "Egan" }, -- quest 94356, npc 11140
  [264158] = { mapID = 1451, x = 0.6719, y = 0.6976, zone = "Silithus", npc = "Hermit Ortell" }, -- quest 94358, npc 15194
  [264159] = { mapID = 1422, x = 0.4988, y = 0.7750, zone = "Western Plaguelands", npc = "An Old Tombstone" }, -- quest 94359, object 642497
  [264160] = { mapID = 1452, x = 0.5762, y = 0.8808, zone = "Winterspring", npc = "Zelizax" }, -- quest 94360, npc 262044
}
