-- BystanderView - nazwy potworow rare i rare elite, plik tworzy tools/build_ranks.py
local ADDON, ns = ...

ns.rares = {}
local function add(rank, names)
    for name in names:gmatch("[^|\n]+") do ns.rares[name] = rank end
end

add("rare", [[
7:XT|Accursed Slitherblade|Achellios the Banished|Akkrilus|Akubar the Seer|Alshirr Banebreath|
Ambassador Bloodrage|Ambassador Jerrikar|Antilos|Antilus the Soarer|Apothecary Falthis|Araga|Arash-ethis|
Azzere the Skyblade|Barnabus|Baron Bloodbane|Bayne|Big Samras|Bjarn|Blackmoss the Fetid|Bloodroar the Stalker|
Boahn|Bog Lurker|Bone Witch|Boss Galgosh|Boulderheart|Brack|Brainwashed Noble|Branch Snapper|
Bro'Gaz the Clanless|Broken Tooth|Brokespear|Burgle Eye|Carnivous the Breaker|Chatter|
Chief Engineer Lorthander|Clack the Reaver|Clutchmother Zavas|Coilfang Emissary|Collidus the Warp-Watcher|
Commander Felstrom|Cranky Benj|Creepthess|Crippler|Crusty|Cursed Centaur|Cyclok the Mad|Dalaran Spellscribe|
Darkmist Widow|Dart|Death Flayer|Death Howl|Death Knight Soulbearer|Deatheye|Deathmaw|Deathspeaker Selendre|
Deeb|Diamond Head|Digger Flameforge|Dishu|Doomsayer Jurim|Dr. Whitherlimb|Dragonmaw Battlemaster|Dreadscorn|
Dreadwhisper|Dreamwatcher Forktongue|Drogoth the Roamer|Duggan Wildhammer|Duke Ragereaver|Duskstalker|Eck'alom|
Edan the Howler|Eldinarcus|Enforcer Emilgund|Engineer Whirleygig|Ever-Core the Punisher|Farmer Solliden|
Faulty War Golem|Fedfennel|Felendor the Accuser|Fellicent's Shade|Fenissa the Assassin|Fenros|Fingat|
Firecaller Radison|Flagglemurk the Cruel|Foe Reaper 4000|Foreman Grills|Foreman Marcrid|Foulmane|Fulgorge|
Fury Shelda|Garneg Charskull|Gatekeeper Rageroar|General Fangferror|Geolord Mottle|Geomancer Flintdagger|
Geopriest Gukk'rok|Ghost Howl|Gibblesnik|Gibblewilt|Giggler|Gilmorian|Gish the Unmoving|Gluggle|
Gnarl Leafbrother|Gnawbone|Gorefang|Goretooth|Gorgon'och|Gravis Slipknot|Great Father Arctikus|
Greater Firebird|Gretheer|Grimmaw|Grizlak|Grizzle Snowpaw|Grubthor|Gruff Swiftbite|Gruklash|Grunter|
Haarka the Ravenous|Hahk'Zor|Hammerspine|Harb Foulmountain|Hayoc|Hed'mush the Rotting|Heggin Stonewhisker|
Hemathion|Hissperak|Huricanian|Icehorn|Ironback|Jade|Jalinde Summerdrake|Jimmy the Bleeder|Kaskk|Kazon|
Kelemis the Lifeless|Kovork|Kraator|Kregg Keelhaul|Krellack|Krethis Shadowspinner|Kurmokk|Lady Moongazer|
Lady Sesspira|Lady Szallah|Lady Vespia|Lady Vespira|Lady Zephris|Large Loch Crocolisk|Leech Widow|Leprithus|
Licillin|Lo'Grosh|Lord Angler|Lord Condar|Lord Darkscythe|Lord Malathrom|Lord Maldazzar|Lord Sakrasis|
Lord Sinslayer|Lost One Chieftain|Lost One Cook|Lost Soul|Lumbering Horror|Lupos|Ma'ruk Wyrmscale|
Magister Hawkhelm|Magosh|Magronos the Unyielding|Malfunctioning Reaver|Malgin Barleybrew|Marisa du'Paige|
Marticar|Master Digger|Master Feardred|Mazzranache|Mekthorg the Wild|Mezzir the Howler|Mirelow|Mist Howler|
Mojo the Twisted|Molok the Crusher|Molt Thorn|Mongress|Morcrush|Morgaine the Sly|Mother Fang|Muad|Mugglefin|
Murderous Blisterpaw|Nal'taszar|Naraxis|Narg the Taskmaster|Nefaru|Nimar the Slayer|Oakpaw|Okrek|
Old Cliff Jumper|Old Grizzlegut|Old Vicejaw|Olm the Wise|Omgorn the Lost|Oozeworm|Pridewing Patriarch|
Prince Kellen|Prince Nazjak|Prince Raze|Qirot|Quest - Northrend BG - Gate Kill|
Quest - Wintergrasp - Bridge Kill|Quest - Wintergrasp - Gate Kill|Quest - Wintergrasp - PvP Kill - Alliance|
Quest - Wintergrasp - PvP Kill - Fire|Quest - Wintergrasp - PvP Kill - Horde|
Quest - Wintergrasp - PvP Kill - Life|Quest - Wintergrasp - PvP Kill - Shadow|
Quest - Wintergrasp - PvP Kill - Vehicle|Quest - Wintergrasp - PvP Kill - Water|
Quest - Wintergrasp - Southern Tower Kill|Quest - Wintergrasp - Structure Kill|
Quest - Wintergrasp - Tower Kill|Quest - Wintergrasp - Vehicle Protected|Quest - Wintergrasp - Wall Kill|
Quest - Wintergrasp - Workshop Kill|Ragepaw|Rak'shiri|Ranger Lord Hawkspear|Rathorian|Ravage|
Ravasaur Matriarch|Ravenclaw Regent|Razormaw Matriarch|Razortalon|Rekk'tilac|Ressan the Needler|
Retherokk the Berserker|Ribchaser|Rippa|Ripscale|Ro'Bark|Rohh the Silent|Roloch|Rorgish Jowl|Rot Hide Bruiser|
Rumbler|Scald|Scale Belly|Scargil|Scarlet Judge|Scarlet Smith|Scarshield Quartermaster|Seeker Aqualon|
Sergeant Brashclaw|Sewer Beast|Shadowclaw|Shadowforge Commander|Shanda the Spinner|Shleipnarr|
Silithid Harvester|Silithid Ravager|Singer|Skhowl|Slark|Slave Master Blackheart|Sludge Beast|Sludginn|Smoldar|
Snagglespear|Snarler|Snarlflare|Snarlmane|Snort the Heckler|Soriid the Devourer|Sorrow Wing|Speaker Mar'grom|
Spirit of the Damned|Spiteflayer|Squiddic|Sri'skulk|Staggon|Stone Fury|Stonearm|Strider Clutchmother|
Terrorspark|Terrowulf Packlord|Thauris Balgarr|The Behemoth|The Evalcharr|The Husk|The Ongar|The Rake|The Reak|
The Rot|Threggil|Thunderstomp|Thuros Lightfingers|Timber|Tormented Spirit|Tregla|Trigore the Lasher|
Twilight Lord Everun|Uhk'loc|Ursol'lok|Uruson|Varo'then's Ghost|Vengeful Ancient|Verifonix|Vern|
Veyzhak the Cannibal|Voidhunter Yar|Vorakem Doomspeaker|Vultros|War Golem|Warlord Kolkanis|Warlord Thresh'jin|
Watch Commander Zalaphil|Wep|Witherheart the Stalker|Yor <UNUSED>|Zalas Witherbark|Zekkis|Zul'Brin Warpbranch|
Zul'arek Hatefowler|[UNUSED] Ancient Guardian|[UNUSED] Wrathtail Tide Princess|
]])

add("rareelite", [[
Aean Swiftriver|Anathemus|Aotona|Arcturis|Azshir the Sleepless|Azurous|Bannok Grimaxe|Baron Aquanis|Ben|
Berylgos|Blind Hunter|Brimgore|Brontus|Brother Ravenoak|Bruegal Ironknuckle|Burning Felguard|Capo the Mean|
Captain Armistice|Captain Flat Tusk|Captain Gerogg Hammertoe|Captain Greshkil|Christmas Goraluk Anvilcrack|
Craig Steele|Craig Steele (1)|Craig Steele (2)|Craig Steele2|Craig Steele2 (1)|Craig Steele3|
Crazed Indu'le Survivor|Crystal Fang|Darbel Montrose|Dark Iron Ambassador|Deathsworn Captain|Dessecus|
Deviate Faerie Dragon|Digmaster Shovelphlange|Dirkee|Dustwraith|Earthcaller Halmgar|Elder Mystic Razorsnout|
Emogg the Crusher|Fallen Champion|Felweaver Scornn|Fjordune the Greater|Fjordune the Greater (1)|
Fjordune the Greater (2)|Fjordune the Greater (3)|Foreman Jerris|Foreman Rigger|Foulbelly|Fumblub Gearwind|
Gash'nak the Cannibal|Gash'nak the Cannibal (1)|Gash'nak the Cannibal (2)|Gash'nak the Cannibal (3)|
General Colbatann|Gesharahan|Ghok Bashguud|Gondria|Goraluk Anvilcrack|Grash Thunderbrew|Griegen|Grimungous|
Grocklar|Gruff|Hagg Taurenbane|Hannah Bladeleaf|Heartrazor|Hematos|High Priestess Hai'watna|High Thane Jorfus|
Highlord Mastrogonde|Hildana Deathstealer|Humar the Pridelord|Hyakiss the Lurker|Immolatus|
Ironeye the Invincible|Ironspine|Jed Runewatcher|Jin'Zallah the Sandbringer|Kashoch the Reaver|King Krush|
King Mosh|King Ping|Lady Hederine|Lapress|Lizzle Sprysprocket|Loque'nahak|Lord Captain Wyrmak|Lord Hel'nurath|
Lorgus Jett|Marcus Bel|Meshlok the Harvester|Miner Johnson|Mith'rethis the Enchanter|Monnos the Elder|Mushgog|
Narillasanz|Nerubian Overseer|Netherstorm Rare Chimaera UNUSED|Nuramoc|Old Crystalbark|Panzor the Invincible|
Perobas the Bloodthirster|Priestess of Elune|Putridius|Putridus the Ancient|Pyromancer Loregrain|
QA Test Dummy 82 High Damage|QA Test Dummy 83 High Damage|Ragglesnout|Razorfen Spearhide|Rex Ashil|Rezrelek|
Rezrelek (1)|Rezrelek (2)|Rezrelek (3)|Rocklance|Rokad the Ravager|Ruul Onestone|Sandarr Dunereaver|Sandworm|
Scalebeard|Scarlet Executioner|Scarlet High Clerist|Scarlet Highlord Daion|Scarlet Interrogator|
Scillia Daggerquil|Scott Keenan|Seething Hate|Sentinel Amarassan|Serra Mountainhome|Setis|Shadikith the Glider|
Siege Golem|Sister Hatelash|Sister Rathtalon|Sister Riven|Skarr the Unbreakable|Skoll|Skul|Sleeping Dragon|
Soul of Tanaris|Spawn of Hakkar|Spirestone Battle Lord|Spirestone Butcher|Spirestone Lord Magus|Stonespine|
Swiftmane|Swinegart Spearhide|Syreian the Bonecarver|Takk the Leaper|Tamra Stormpike|Taskmaster Whipfang|
Tatterhide|Tatterhide (1)|Tatterhide (2)|Tatterhide (3)|Tepolar|Terror Spinner|The Razza|Thora Feathermoon|
Thurmonde the Devout|Time-Lost Proto Drake|Tsu'zee|Tukemuth|Ushalac the Gloomdweller|
Ushalac the Gloomdweller (1)|Ushalac the Gloomdweller (2)|Ushalac the Gloomdweller (3)|Verek|
Vigdis the War Maiden|Vile Sting|Volchan|Vyragosa|Warder Stilgiss|Warleader Krazzilak|Zaricotl|Zerillis|Zora|
Zul'drak Sentinel|[UNUSED] Deathcaller Majestis|[UNUSED] Kern the Enforcer|[UNUSED] Kolkar Observer|
]])
