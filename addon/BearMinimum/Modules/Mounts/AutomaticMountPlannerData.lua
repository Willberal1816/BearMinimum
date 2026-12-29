-- TT-127: static factual acquisition identities from saved Mount Route Planner research.
-- No external addon code; unresolved paths retain their evidence ref and cannot become ready.
BearMinimum = BearMinimum or {}
BearMinimum = BearMinimum or {}
local Data = {schema=1, catalogCount=1658, pathCount=1398}
BearMinimum.AutomaticMountPlannerData = Data
Data.catalog = {
    [458]={id=6,item=5656,name="Brown Horse"}, -- CROW 458:6
    [470]={id=9,item=2411,name="Black Stallion"}, -- CROW 470:9
    [472]={id=11,item=2414,name="Pinto"}, -- CROW 472:11
    [580]={id=14,item=1132,name="Timber Wolf"}, -- CROW 580:14
    [3363]={id=16,item=260916,name="Nether-Swept Drake"}, -- CROW 3363:16
    [5784]={id=17,name="Felsteed"}, -- CROW 5784:17
    [6648]={id=18,item=5655,name="Chestnut Mare"}, -- CROW 6648:18
    [6653]={id=19,item=5665,name="Dire Wolf"}, -- CROW 6653:19
    [6654]={id=20,item=5668,name="Brown Wolf"}, -- CROW 6654:20
    [6777]={id=21,item=5864,name="Gray Ram"}, -- CROW 6777:21
    [6898]={id=24,item=5873,name="White Ram"}, -- CROW 6898:24
    [6899]={id=25,item=5872,name="Brown Ram"}, -- CROW 6899:25
    [8394]={id=26,item=8631,name="Striped Frostsaber"}, -- CROW 8394:26
    [8395]={id=27,item=8588,name="Emerald Raptor"}, -- CROW 8395:27
    [10789]={id=31,item=8632,name="Spotted Frostsaber"}, -- CROW 10789:31
    [10790]={id=32,item=8630,name="Tiger"}, -- CROW 10790:32
    [10793]={id=34,item=8629,name="Striped Nightsaber"}, -- CROW 10793:34
    [10796]={id=36,item=8591,name="Turquoise Raptor"}, -- CROW 10796:36
    [10799]={id=38,item=8592,name="Violet Raptor"}, -- CROW 10799:38
    [10873]={id=39,item=8563,name="Red Mechanostrider"}, -- CROW 10873:39
    [10969]={id=40,item=8595,name="Blue Mechanostrider"}, -- CROW 10969:40
    [13819]={id=41,name="Warhorse"}, -- CROW 13819:41
    [15779]={id=42,item=13326,name="White Mechanostrider Mod B"}, -- CROW 15779:42
    [16055]={id=45,item=12303,name="Black Nightsaber"}, -- CROW 16055:45
    [16056]={id=46,item=12302,name="Ancient Frostsaber"}, -- CROW 16056:46
    [16080]={id=50,item=12330,name="Red Wolf"}, -- CROW 16080:50
    [16081]={id=51,item=12351,name="Arctic Wolf"}, -- CROW 16081:51
    [16082]={id=52,item=12354,name="Palomino"}, -- CROW 16082:52
    [16083]={id=53,item=12353,name="White Stallion"}, -- CROW 16083:53
    [16084]={id=54,item=8586,name="Mottled Red Raptor"}, -- CROW 16084:54
    [17229]={id=55,item=13086,name="Winterspring Frostsaber"}, -- CROW 17229:55
    [17450]={id=56,item=13317,name="Ivory Raptor"}, -- CROW 17450:56
    [17453]={id=57,item=13321,name="Green Mechanostrider"}, -- CROW 17453:57
    [17454]={id=58,item=13322,name="Unpainted Mechanostrider"}, -- CROW 17454:58
    [17459]={id=62,item=13327,name="Icy Blue Mechanostrider Mod A"}, -- CROW 17459:62
    [17460]={id=63,item=13329,name="Frost Ram"}, -- CROW 17460:63
    [17461]={id=64,item=13328,name="Black Ram"}, -- CROW 17461:64
    [17462]={id=65,item=13331,name="Red Skeletal Horse"}, -- CROW 17462:65
    [17463]={id=66,item=13332,name="Blue Skeletal Horse"}, -- CROW 17463:66
    [17464]={id=67,item=13333,name="Brown Skeletal Horse"}, -- CROW 17464:67
    [17465]={id=68,item=13334,name="Green Skeletal Warhorse"}, -- CROW 17465:68
    [17481]={id=69,item=13335,name="Rivendare's Deathcharger"}, -- CROW 17481:69
    [18989]={id=71,item=15277,name="Gray Kodo"}, -- CROW 18989:71
    [18990]={id=72,item=15290,name="Brown Kodo"}, -- CROW 18990:72
    [18991]={id=73,item=15292,name="Green Kodo"}, -- CROW 18991:73
    [18992]={id=74,item=15293,name="Teal Kodo"}, -- CROW 18992:74
    [22717]={id=75,item=29468,name="Black War Steed"}, -- CROW 22717:75
    [22718]={id=76,item=29466,name="Black War Kodo"}, -- CROW 22718:76
    [22719]={id=77,item=29465,name="Black Battlestrider"}, -- CROW 22719:77
    [22720]={id=78,item=29467,name="Black War Ram"}, -- CROW 22720:78
    [22721]={id=79,item=29472,name="Black War Raptor"}, -- CROW 22721:79
    [22722]={id=80,item=29470,name="Red Skeletal Warhorse"}, -- CROW 22722:80
    [22723]={id=81,item=29471,name="Black War Tiger"}, -- CROW 22723:81
    [22724]={id=82,item=29469,name="Black War Wolf"}, -- CROW 22724:82
    [23161]={id=83,name="Dreadsteed"}, -- CROW 23161:83
    [23214]={id=84,name="Charger"}, -- CROW 23214:84
    [23219]={id=85,item=18767,name="Swift Mistsaber"}, -- CROW 23219:85
    [23221]={id=87,item=18766,name="Swift Frostsaber"}, -- CROW 23221:87
    [23222]={id=88,item=18774,name="Swift Yellow Mechanostrider"}, -- CROW 23222:88
    [23223]={id=89,item=18773,name="Swift White Mechanostrider"}, -- CROW 23223:89
    [23225]={id=90,item=18772,name="Swift Green Mechanostrider"}, -- CROW 23225:90
    [23227]={id=91,item=18776,name="Swift Palomino"}, -- CROW 23227:91
    [23228]={id=92,item=18778,name="Swift White Steed"}, -- CROW 23228:92
    [23229]={id=93,item=18777,name="Swift Brown Steed"}, -- CROW 23229:93
    [23238]={id=94,item=18786,name="Swift Brown Ram"}, -- CROW 23238:94
    [23239]={id=95,item=18787,name="Swift Gray Ram"}, -- CROW 23239:95
    [23240]={id=96,item=18785,name="Swift White Ram"}, -- CROW 23240:96
    [23241]={id=97,item=18788,name="Swift Blue Raptor"}, -- CROW 23241:97
    [23242]={id=98,item=18789,name="Swift Olive Raptor"}, -- CROW 23242:98
    [23243]={id=99,item=18790,name="Swift Orange Raptor"}, -- CROW 23243:99
    [23246]={id=100,item=18791,name="Purple Skeletal Warhorse"}, -- CROW 23246:100
    [23247]={id=101,item=18793,name="Great White Kodo"}, -- CROW 23247:101
    [23248]={id=102,item=18795,name="Great Gray Kodo"}, -- CROW 23248:102
    [23249]={id=103,item=18794,name="Great Brown Kodo"}, -- CROW 23249:103
    [23250]={id=104,item=18796,name="Swift Brown Wolf"}, -- CROW 23250:104
    [23251]={id=105,item=18797,name="Swift Timber Wolf"}, -- CROW 23251:105
    [23252]={id=106,item=18798,name="Swift Gray Wolf"}, -- CROW 23252:106
    [23338]={id=107,item=18902,name="Swift Stormsaber"}, -- CROW 23338:107
    [23509]={id=108,item=19029,name="Frostwolf Howler"}, -- CROW 23509:108
    [23510]={id=109,item=19030,name="Stormpike Battle Charger"}, -- CROW 23510:109
    [24242]={id=110,item=19872,name="Swift Razzashi Raptor"}, -- CROW 24242:110
    [24252]={id=111,item=19902,name="Swift Zulian Tiger"}, -- CROW 24252:111
    [25863]={id=116,name="Black Qiraji Battle Tank"}, -- CROW 25863:116
    [25953]={id=117,item=21218,name="Blue Qiraji Battle Tank"}, -- CROW 25953:117
    [26054]={id=118,item=21321,name="Red Qiraji Battle Tank"}, -- CROW 26054:118
    [26055]={id=119,item=21324,name="Yellow Qiraji Battle Tank"}, -- CROW 26055:119
    [26056]={id=120,item=21323,name="Green Qiraji Battle Tank"}, -- CROW 26056:120
    [26655]={id=121,name="Black Qiraji Battle Tank"}, -- CROW 26655:121
    [26656]={id=122,item=21176,name="Black Qiraji Battle Tank"}, -- CROW 26656:122
    [30174]={id=125,item=23720,name="Riding Turtle"}, -- CROW 30174:125
    [32235]={id=129,item=25470,name="Golden Gryphon"}, -- CROW 32235:129
    [32239]={id=130,item=25471,name="Ebon Gryphon"}, -- CROW 32239:130
    [32240]={id=131,item=25472,name="Snowy Gryphon"}, -- CROW 32240:131
    [32242]={id=132,item=25473,name="Swift Blue Gryphon"}, -- CROW 32242:132
    [32243]={id=133,item=25474,name="Tawny Wind Rider"}, -- CROW 32243:133
    [32244]={id=134,item=25475,name="Blue Wind Rider"}, -- CROW 32244:134
    [32245]={id=135,item=25476,name="Green Wind Rider"}, -- CROW 32245:135
    [32246]={id=136,item=25477,name="Swift Red Wind Rider"}, -- CROW 32246:136
    [32289]={id=137,item=25527,name="Swift Red Gryphon"}, -- CROW 32289:137
    [32290]={id=138,item=25528,name="Swift Green Gryphon"}, -- CROW 32290:138
    [32292]={id=139,item=25529,name="Swift Purple Gryphon"}, -- CROW 32292:139
    [32295]={id=140,item=25531,name="Swift Green Wind Rider"}, -- CROW 32295:140
    [32296]={id=141,item=25532,name="Swift Yellow Wind Rider"}, -- CROW 32296:141
    [32297]={id=142,item=25533,name="Swift Purple Wind Rider"}, -- CROW 32297:142
    [33660]={id=146,item=28936,name="Swift Pink Hawkstrider"}, -- CROW 33660:146
    [34406]={id=147,item=28481,name="Brown Elekk"}, -- CROW 34406:147
    [34767]={id=149,name="Thalassian Charger"}, -- CROW 34767:149
    [34769]={id=150,name="Thalassian Warhorse"}, -- CROW 34769:150
    [34790]={id=151,item=29228,name="Dark War Talbuk"}, -- CROW 34790:151
    [34795]={id=152,item=28927,name="Red Hawkstrider"}, -- CROW 34795:152
    [34896]={id=153,item=29227,name="Cobalt War Talbuk"}, -- CROW 34896:153
    [34897]={id=154,item=29231,name="White War Talbuk"}, -- CROW 34897:154
    [34898]={id=155,item=29229,name="Silver War Talbuk"}, -- CROW 34898:155
    [34899]={id=156,item=29230,name="Tan War Talbuk"}, -- CROW 34899:156
    [35018]={id=157,item=29222,name="Purple Hawkstrider"}, -- CROW 35018:157
    [35020]={id=158,item=29220,name="Blue Hawkstrider"}, -- CROW 35020:158
    [35022]={id=159,item=29221,name="Black Hawkstrider"}, -- CROW 35022:159
    [35025]={id=160,item=29223,name="Swift Green Hawkstrider"}, -- CROW 35025:160
    [35027]={id=161,item=29224,name="Swift Purple Hawkstrider"}, -- CROW 35027:161
    [35028]={id=162,item=34129,name="Swift Warstrider"}, -- CROW 35028:162
    [35710]={id=163,item=29744,name="Gray Elekk"}, -- CROW 35710:163
    [35711]={id=164,item=29743,name="Purple Elekk"}, -- CROW 35711:164
    [35712]={id=165,item=29746,name="Great Green Elekk"}, -- CROW 35712:165
    [35713]={id=166,item=29745,name="Great Blue Elekk"}, -- CROW 35713:166
    [35714]={id=167,item=29747,name="Great Purple Elekk"}, -- CROW 35714:167
    [36702]={id=168,item=30480,name="Fiery Warhorse"}, -- CROW 36702:168
    [37015]={id=169,item=30609,name="Swift Nether Drake"}, -- CROW 37015:169
    [39315]={id=170,item=31830,name="Cobalt Riding Talbuk"}, -- CROW 39315:170
    [39316]={id=171,item=28915,name="Dark Riding Talbuk"}, -- CROW 39316:171
    [39317]={id=172,item=31832,name="Silver Riding Talbuk"}, -- CROW 39317:172
    [39318]={id=173,item=31834,name="Tan Riding Talbuk"}, -- CROW 39318:173
    [39319]={id=174,item=31836,name="White Riding Talbuk"}, -- CROW 39319:174
    [39798]={id=176,item=32314,name="Green Riding Nether Ray"}, -- CROW 39798:176
    [39800]={id=177,item=32317,name="Red Riding Nether Ray"}, -- CROW 39800:177
    [39801]={id=178,item=32316,name="Purple Riding Nether Ray"}, -- CROW 39801:178
    [39802]={id=179,item=32318,name="Silver Riding Nether Ray"}, -- CROW 39802:179
    [39803]={id=180,item=32319,name="Blue Riding Nether Ray"}, -- CROW 39803:180
    [40192]={id=183,item=32458,name="Ashes of Al'ar"}, -- CROW 40192:183
    [41252]={id=185,item=32768,name="Raven Lord"}, -- CROW 41252:185
    [41513]={id=186,item=32857,name="Onyx Netherwing Drake"}, -- CROW 41513:186
    [41514]={id=187,item=32858,name="Azure Netherwing Drake"}, -- CROW 41514:187
    [41515]={id=188,item=32859,name="Cobalt Netherwing Drake"}, -- CROW 41515:188
    [41516]={id=189,item=32860,name="Purple Netherwing Drake"}, -- CROW 41516:189
    [41517]={id=190,item=32861,name="Veridian Netherwing Drake"}, -- CROW 41517:190
    [41518]={id=191,item=32862,name="Violet Netherwing Drake"}, -- CROW 41518:191
    [42776]={id=196,item=49283,name="Spectral Tiger"}, -- CROW 42776:196
    [42777]={id=197,item=49284,name="Swift Spectral Tiger"}, -- CROW 42777:197
    [43688]={id=199,item=33809,name="Amani War Bear"}, -- CROW 43688:199
    [43899]={id=201,item=33976,name="Brewfest Ram"}, -- CROW 43899:201
    [43900]={id=202,item=33977,name="Swift Brewfest Ram"}, -- CROW 43900:202
    [43927]={id=203,item=33999,name="Cenarion War Hippogryph"}, -- CROW 43927:203
    [44151]={id=204,item=34061,name="Turbo-Charged Flying Machine"}, -- CROW 44151:204
    [44153]={id=205,item=34060,name="Flying Machine"}, -- CROW 44153:205
    [44744]={id=207,item=34092,name="Merciless Nether Drake"}, -- CROW 44744:207
    [46197]={id=211,item=49285,name="X-51 Nether-Rocket"}, -- CROW 46197:211
    [46199]={id=212,item=49286,name="X-51 Nether-Rocket X-TREME"}, -- CROW 46199:212
    [46628]={id=213,item=35513,name="Swift White Hawkstrider"}, -- CROW 46628:213
    [48025]={id=219,item=37012,name="Headless Horseman's Mount"}, -- CROW 48025:219
    [48027]={id=220,item=35906,name="Black War Elekk"}, -- CROW 48027:220
    [48778]={id=221,name="Acherus Deathcharger"}, -- CROW 48778:221
    [49193]={id=223,item=37676,name="Vengeful Nether Drake"}, -- CROW 49193:223
    [49322]={id=224,item=37719,name="Swift Zhevra"}, -- CROW 49322:224
    [49379]={id=226,item=37828,name="Great Brewfest Kodo"}, -- CROW 49379:226
    [51412]={id=230,item=49282,name="Big Battle Bear"}, -- CROW 51412:230
    [54729]={id=236,item=40775,name="Winged Steed of the Ebon Blade"}, -- CROW 54729:236
    [54753]={id=237,item=43962,name="White Polar Bear"}, -- CROW 54753:237
    [55531]={id=240,item=41508,name="Mechano-Hog"}, -- CROW 55531:240
    [58615]={id=241,item=43516,name="Brutal Nether Drake"}, -- CROW 58615:241
    [58983]={id=243,item=43599,name="Big Blizzard Bear"}, -- CROW 58983:243
    [59567]={id=246,item=43952,name="Azure Drake"}, -- CROW 59567:246
    [59568]={id=247,item=43953,name="Blue Drake"}, -- CROW 59568:247
    [59569]={id=248,item=43951,name="Bronze Drake"}, -- CROW 59569:248
    [59570]={id=249,item=43955,name="Red Drake"}, -- CROW 59570:249
    [59571]={id=250,item=43954,name="Twilight Drake"}, -- CROW 59571:250
    [59650]={id=253,item=43986,name="Black Drake"}, -- CROW 59650:253
    [59785]={id=254,item=43956,name="Black War Mammoth"}, -- CROW 59785:254
    [59788]={id=255,item=44077,name="Black War Mammoth"}, -- CROW 59788:255
    [59791]={id=256,item=44230,name="Wooly Mammoth"}, -- CROW 59791:256
    [59793]={id=257,item=44231,name="Wooly Mammoth"}, -- CROW 59793:257
    [59797]={id=258,item=44080,name="Ice Mammoth"}, -- CROW 59797:258
    [59799]={id=259,item=43958,name="Ice Mammoth"}, -- CROW 59799:259
    [59961]={id=262,item=44160,name="Red Proto-Drake"}, -- CROW 59961:262
    [59976]={id=263,item=44164,name="Black Proto-Drake"}, -- CROW 59976:263
    [59996]={id=264,item=44151,name="Blue Proto-Drake"}, -- CROW 59996:264
    [60002]={id=265,item=44168,name="Time-Lost Proto-Drake"}, -- CROW 60002:265
    [60021]={id=266,item=44175,name="Plagued Proto-Drake"}, -- CROW 60021:266
    [60024]={id=267,item=44177,name="Violet Proto-Drake"}, -- CROW 60024:267
    [60025]={id=268,item=44178,name="Albino Drake"}, -- CROW 60025:268
    [60114]={id=269,item=44225,name="Armored Brown Bear"}, -- CROW 60114:269
    [60116]={id=270,item=44226,name="Armored Brown Bear"}, -- CROW 60116:270
    [60118]={id=271,item=44223,name="Black War Bear"}, -- CROW 60118:271
    [60119]={id=272,item=44224,name="Black War Bear"}, -- CROW 60119:272
    [60424]={id=275,item=44413,name="Mekgineer's Chopper"}, -- CROW 60424:275
    [61229]={id=276,item=44689,name="Armored Snowy Gryphon"}, -- CROW 61229:276
    [61230]={id=277,item=44690,name="Armored Blue Wind Rider"}, -- CROW 61230:277
    [61294]={id=278,item=44707,name="Green Proto-Drake"}, -- CROW 61294:278
    [61309]={id=279,item=44558,name="Magnificent Flying Carpet"}, -- CROW 61309:279
    [61425]={id=280,item=44235,name="Traveler's Tundra Mammoth"}, -- CROW 61425:280
    [61447]={id=284,item=44234,name="Traveler's Tundra Mammoth"}, -- CROW 61447:284
    [61451]={id=285,item=44554,name="Flying Carpet"}, -- CROW 61451:285
    [61465]={id=286,item=43959,name="Grand Black War Mammoth"}, -- CROW 61465:286
    [61467]={id=287,item=44083,name="Grand Black War Mammoth"}, -- CROW 61467:287
    [61469]={id=288,item=44086,name="Grand Ice Mammoth"}, -- CROW 61469:288
    [61470]={id=289,item=43961,name="Grand Ice Mammoth"}, -- CROW 61470:289
    [61996]={id=291,item=44843,name="Blue Dragonhawk"}, -- CROW 61996:291
    [61997]={id=292,item=44842,name="Red Dragonhawk"}, -- CROW 61997:292
    [62048]={id=293,item=186469,name="Illidari Doomhawk"}, -- CROW 62048:293
    [63232]={id=294,item=45125,name="Stormwind Steed"}, -- CROW 63232:294
    [63635]={id=295,item=45593,name="Darkspear Raptor"}, -- CROW 63635:295
    [63636]={id=296,item=45586,name="Ironforge Ram"}, -- CROW 63636:296
    [63637]={id=297,item=45591,name="Darnassian Nightsaber"}, -- CROW 63637:297
    [63638]={id=298,item=45589,name="Gnomeregan Mechanostrider"}, -- CROW 63638:298
    [63639]={id=299,item=45590,name="Exodar Elekk"}, -- CROW 63639:299
    [63640]={id=300,item=45595,name="Orgrimmar Wolf"}, -- CROW 63640:300
    [63641]={id=301,item=45592,name="Thunder Bluff Kodo"}, -- CROW 63641:301
    [63642]={id=302,item=45596,name="Silvermoon Hawkstrider"}, -- CROW 63642:302
    [63643]={id=303,item=45597,name="Forsaken Warhorse"}, -- CROW 63643:303
    [63796]={id=304,item=45693,name="Mimiron's Head"}, -- CROW 63796:304
    [63844]={id=305,item=45725,name="Argent Hippogryph"}, -- CROW 63844:305
    [63956]={id=306,item=45801,name="Ironbound Proto-Drake"}, -- CROW 63956:306
    [63963]={id=307,item=45802,name="Rusted Proto-Drake"}, -- CROW 63963:307
    [64657]={id=309,item=46100,name="White Kodo"}, -- CROW 64657:309
    [64658]={id=310,item=46099,name="Black Wolf"}, -- CROW 64658:310
    [64659]={id=311,item=46102,name="Venomhide Ravasaur"}, -- CROW 64659:311
    [64731]={id=312,item=46109,name="Sea Turtle"}, -- CROW 64731:312
    [64927]={id=313,item=46708,name="Deadly Gladiator's Frost Wyrm"}, -- CROW 64927:313
    [64977]={id=314,item=46308,name="Black Skeletal Horse"}, -- CROW 64977:314
    [65439]={id=317,item=46171,name="Furious Gladiator's Frost Wyrm"}, -- CROW 65439:317
    [65637]={id=318,item=46745,name="Great Red Elekk"}, -- CROW 65637:318
    [65638]={id=319,item=46744,name="Swift Moonsaber"}, -- CROW 65638:319
    [65639]={id=320,item=46751,name="Swift Red Hawkstrider"}, -- CROW 65639:320
    [65640]={id=321,item=46752,name="Swift Gray Steed"}, -- CROW 65640:321
    [65641]={id=322,item=46750,name="Great Golden Kodo"}, -- CROW 65641:322
    [65642]={id=323,item=46747,name="Turbostrider"}, -- CROW 65642:323
    [65643]={id=324,item=46748,name="Swift Violet Ram"}, -- CROW 65643:324
    [65644]={id=325,item=46743,name="Swift Purple Raptor"}, -- CROW 65644:325
    [65645]={id=326,item=46746,name="White Skeletal Warhorse"}, -- CROW 65645:326
    [65646]={id=327,item=46749,name="Swift Burgundy Wolf"}, -- CROW 65646:327
    [65917]={id=328,item=49290,name="Magic Rooster"}, -- CROW 65917:328
    [66087]={id=329,item=46813,name="Silver Covenant Hippogryph"}, -- CROW 66087:329
    [66088]={id=330,item=46814,name="Sunreaver Dragonhawk"}, -- CROW 66088:330
    [66090]={id=331,item=46815,name="Quel'dorei Steed"}, -- CROW 66090:331
    [66091]={id=332,item=46816,name="Sunreaver Hawkstrider"}, -- CROW 66091:332
    [66846]={id=336,item=47101,name="Ochre Skeletal Warhorse"}, -- CROW 66846:336
    [66847]={id=337,item=47100,name="Striped Dawnsaber"}, -- CROW 66847:337
    [66906]={id=338,item=47179,name="Argent Charger"}, -- CROW 66906:338
    [67336]={id=340,item=47840,name="Relentless Gladiator's Frost Wyrm"}, -- CROW 67336:340
    [67466]={id=341,item=47180,name="Argent Warhorse"}, -- CROW 67466:341
    [68056]={id=342,item=49046,name="Swift Horde Wolf"}, -- CROW 68056:342
    [68057]={id=343,item=49044,name="Swift Alliance Steed"}, -- CROW 68057:343
    [68187]={id=344,item=49096,name="Crusader's White Warhorse"}, -- CROW 68187:344
    [68188]={id=345,item=49098,name="Crusader's Black Warhorse"}, -- CROW 68188:345
    [69395]={id=349,item=49636,name="Onyxian Drake"}, -- CROW 69395:349
    [69820]={id=350,name="Sunwalker Kodo"}, -- CROW 69820:350
    [69826]={id=351,name="Great Sunwalker Kodo"}, -- CROW 69826:351
    [71342]={id=352,item=50250,name="X-45 Heartbreaker"}, -- CROW 71342:352
    [71810]={id=358,item=50435,name="Wrathful Gladiator's Frost Wyrm"}, -- CROW 71810:358
    [72286]={id=363,item=50818,name="Invincible"}, -- CROW 72286:363
    [72807]={id=364,item=51955,name="Icebound Frostbrood Vanquisher"}, -- CROW 72807:364
    [72808]={id=365,item=51954,name="Bloodbathed Frostbrood Vanquisher"}, -- CROW 72808:365
    [73313]={id=366,item=52200,name="Crimson Deathcharger"}, -- CROW 73313:366
    [73629]={id=367,name="Exarch's Elekk"}, -- CROW 73629:367
    [73630]={id=368,name="Great Exarch's Elekk"}, -- CROW 73630:368
    [74856]={id=371,item=54069,name="Blazing Hippogryph"}, -- CROW 74856:371
    [74918]={id=372,item=54068,name="Wooly White Rhino"}, -- CROW 74918:372
    [75207]={id=373,item=54465,name="Vashj'ir Seahorse"}, -- CROW 75207:373
    [75596]={id=375,item=54797,name="Frosty Flying Carpet"}, -- CROW 75596:375
    [75614]={id=376,item=54811,name="Celestial Steed"}, -- CROW 75614:376
    [75973]={id=382,item=54860,name="X-53 Touring Rocket"}, -- CROW 75973:382
    [84751]={id=386,item=60954,name="Fossilized Raptor"}, -- CROW 84751:386
    [87090]={id=388,item=62461,name="Goblin Trike"}, -- CROW 87090:388
    [87091]={id=389,item=62462,name="Goblin Turbo-Trike"}, -- CROW 87091:389
    [88331]={id=391,item=62900,name="Volcanic Stone Drake"}, -- CROW 88331:391
    [88335]={id=392,item=62901,name="Drake of the East Wind"}, -- CROW 88335:392
    [88718]={id=393,item=63042,name="Phosphorescent Stone Drake"}, -- CROW 88718:393
    [88741]={id=394,item=65356,name="Drake of the West Wind"}, -- CROW 88741:394
    [88742]={id=395,item=63040,name="Drake of the North Wind"}, -- CROW 88742:395
    [88744]={id=396,item=63041,name="Drake of the South Wind"}, -- CROW 88744:396
    [88746]={id=397,item=63043,name="Vitreous Stone Drake"}, -- CROW 88746:397
    [88748]={id=398,item=63044,name="Brown Riding Camel"}, -- CROW 88748:398
    [88749]={id=399,item=63045,name="Tan Riding Camel"}, -- CROW 88749:399
    [88750]={id=400,item=63046,name="Grey Riding Camel"}, -- CROW 88750:400
    [88990]={id=401,item=63125,name="Dark Phoenix"}, -- CROW 88990:401
    [90621]={id=403,item=62298,name="Golden King"}, -- CROW 90621:403
    [92155]={id=404,item=64883,name="Ultramarine Qiraji Battle Tank"}, -- CROW 92155:404
    [92231]={id=405,item=64998,name="Spectral Steed"}, -- CROW 92231:405
    [92232]={id=406,item=64999,name="Spectral Wolf"}, -- CROW 92232:406
    [93326]={id=407,item=65891,name="Sandstone Drake"}, -- CROW 93326:407
    [93623]={id=408,item=68008,name="Mottled Drake"}, -- CROW 93623:408
    [93644]={id=409,item=67107,name="Kor'kron Annihilator"}, -- CROW 93644:409
    [96491]={id=410,item=68823,name="Armored Razzashi Raptor"}, -- CROW 96491:410
    [96499]={id=411,item=68824,name="Swift Zulian Panther"}, -- CROW 96499:411
    [96503]={id=412,item=68825,name="Amani Dragonhawk"}, -- CROW 96503:412
    [97359]={id=413,item=69213,name="Flameward Hippogryph"}, -- CROW 97359:413
    [97493]={id=415,item=69224,name="Pureblood Fire Hawk"}, -- CROW 97493:415
    [97501]={id=416,item=69226,name="Felfire Hawk"}, -- CROW 97501:416
    [97560]={id=417,item=69230,name="Corrupted Fire Hawk"}, -- CROW 97560:417
    [97581]={id=418,item=69228,name="Savage Raptor"}, -- CROW 97581:418
    [98204]={id=419,item=69747,name="Amani Battle Bear"}, -- CROW 98204:419
    [98718]={id=420,item=67151,name="Subdued Seahorse"}, -- CROW 98718:420
    [98727]={id=421,item=69846,name="Winged Guardian"}, -- CROW 98727:421
    [100332]={id=422,item=70909,name="Vicious War Steed"}, -- CROW 100332:422
    [100333]={id=423,item=70910,name="Vicious War Wolf"}, -- CROW 100333:423
    [101282]={id=424,item=71339,name="Vicious Gladiator's Twilight Drake"}, -- CROW 101282:424
    [101542]={id=425,item=71665,name="Flametalon of Alysrazor"}, -- CROW 101542:425
    [101573]={id=426,item=71718,name="Swift Shorestrider"}, -- CROW 101573:426
    [101821]={id=428,item=71954,name="Ruthless Gladiator's Twilight Drake"}, -- CROW 101821:428
    [102346]={id=429,item=72140,name="Swift Forest Strider"}, -- CROW 102346:429
    [102349]={id=430,item=72145,name="Swift Springstrider"}, -- CROW 102349:430
    [102350]={id=431,item=72146,name="Swift Lovebird"}, -- CROW 102350:431
    [102488]={id=432,item=72575,name="White Riding Camel"}, -- CROW 102488:432
    [102514]={id=433,item=72582,name="Corrupted Hippogryph"}, -- CROW 102514:433
    [103081]={id=434,item=73766,name="Darkmoon Dancing Bear"}, -- CROW 103081:434
    [103195]={id=435,item=73838,name="Mountain Horse"}, -- CROW 103195:435
    [103196]={id=436,item=73839,name="Swift Mountain Horse"}, -- CROW 103196:436
    [107203]={id=439,item=76755,name="Tyrael's Charger"}, -- CROW 107203:439
    [107516]={id=440,item=76889,name="Spectral Gryphon"}, -- CROW 107516:440
    [107517]={id=441,item=76902,name="Spectral Wind Rider"}, -- CROW 107517:441
    [107842]={id=442,item=77067,name="Blazing Drake"}, -- CROW 107842:442
    [107844]={id=443,item=77068,name="Twilight Harbinger"}, -- CROW 107844:443
    [107845]={id=444,item=77069,name="Life-Binder's Handmaiden"}, -- CROW 107845:444
    [110039]={id=445,item=78919,name="Experiment 12-B"}, -- CROW 110039:445
    [110051]={id=446,item=78924,name="Heart of the Aspects"}, -- CROW 110051:446
    [113120]={id=447,item=79771,name="Feldrake"}, -- CROW 113120:447
    [113199]={id=448,item=79802,name="Jade Cloud Serpent"}, -- CROW 113199:448
    [118089]={id=449,item=81354,name="Azure Water Strider"}, -- CROW 118089:449
    [118737]={id=450,item=81559,name="Pandaren Kite"}, -- CROW 118737:450
    [120043]={id=451,item=82453,name="Jeweled Onyx Panther"}, -- CROW 120043:451
    [120395]={id=452,item=91004,name="Green Dragon Turtle"}, -- CROW 120395:452
    [120822]={id=453,item=91010,name="Great Red Dragon Turtle"}, -- CROW 120822:453
    [121820]={id=455,item=83086,name="Obsidian Nightwing"}, -- CROW 121820:455
    [121836]={id=456,item=83090,name="Sapphire Panther"}, -- CROW 121836:456
    [121837]={id=457,item=83088,name="Jade Panther"}, -- CROW 121837:457
    [121838]={id=458,item=83087,name="Ruby Panther"}, -- CROW 121838:458
    [121839]={id=459,item=83089,name="Sunstone Panther"}, -- CROW 121839:459
    [122708]={id=460,item=84101,name="Grand Expedition Yak"}, -- CROW 122708:460
    [123182]={id=462,item=84753,name="Kafa Yak"}, -- CROW 123182:462
    [123886]={id=463,item=85262,name="Amber Scorpion"}, -- CROW 123886:463
    [123992]={id=464,item=85430,name="Azure Cloud Serpent"}, -- CROW 123992:464
    [123993]={id=465,item=85429,name="Golden Cloud Serpent"}, -- CROW 123993:465
    [124408]={id=466,item=85666,name="Thundering Jade Cloud Serpent"}, -- CROW 124408:466
    [124550]={id=467,item=85785,name="Cataclysmic Gladiator's Twilight Drake"}, -- CROW 124550:467
    [124659]={id=468,item=85870,name="Imperial Quilen"}, -- CROW 124659:468
    [126507]={id=469,item=87250,name="Depleted-Kyparium Rocket"}, -- CROW 126507:469
    [126508]={id=470,item=87251,name="Geosynchronous World Spinner"}, -- CROW 126508:470
    [127154]={id=471,item=87768,name="Onyx Cloud Serpent"}, -- CROW 127154:471
    [127156]={id=472,item=87769,name="Crimson Cloud Serpent"}, -- CROW 127156:472
    [127158]={id=473,item=87771,name="Heavenly Onyx Cloud Serpent"}, -- CROW 127158:473
    [127161]={id=474,item=87773,name="Heavenly Crimson Cloud Serpent"}, -- CROW 127161:474
    [127164]={id=475,item=87774,name="Heavenly Golden Cloud Serpent"}, -- CROW 127164:475
    [127165]={id=476,item=87775,name="Yu'lei, Daughter of Jade"}, -- CROW 127165:476
    [127169]={id=477,item=87776,name="Heavenly Azure Cloud Serpent"}, -- CROW 127169:477
    [127170]={id=478,item=87777,name="Astral Cloud Serpent"}, -- CROW 127170:478
    [127174]={id=479,item=87781,name="Azure Riding Crane"}, -- CROW 127174:479
    [127176]={id=480,item=87782,name="Golden Riding Crane"}, -- CROW 127176:480
    [127177]={id=481,item=87783,name="Regal Riding Crane"}, -- CROW 127177:481
    [127178]={id=482,item=87784,name="Jungle Riding Crane"}, -- CROW 127178:482
    [127209]={id=484,item=87786,name="Black Riding Yak"}, -- CROW 127209:484
    [127213]={id=485,item=87787,name="Modest Expedition Yak"}, -- CROW 127213:485
    [127216]={id=486,item=87788,name="Grey Riding Yak"}, -- CROW 127216:486
    [127220]={id=487,item=87789,name="Blonde Riding Yak"}, -- CROW 127220:487
    [127271]={id=488,item=87791,name="Crimson Water Strider"}, -- CROW 127271:488
    [127286]={id=492,item=91008,name="Black Dragon Turtle"}, -- CROW 127286:492
    [127287]={id=493,item=91009,name="Blue Dragon Turtle"}, -- CROW 127287:493
    [127288]={id=494,item=91005,name="Brown Dragon Turtle"}, -- CROW 127288:494
    [127289]={id=495,item=91006,name="Purple Dragon Turtle"}, -- CROW 127289:495
    [127290]={id=496,item=91007,name="Red Dragon Turtle"}, -- CROW 127290:496
    [127293]={id=497,item=91012,name="Great Green Dragon Turtle"}, -- CROW 127293:497
    [127295]={id=498,item=91011,name="Great Black Dragon Turtle"}, -- CROW 127295:498
    [127302]={id=499,item=91013,name="Great Blue Dragon Turtle"}, -- CROW 127302:499
    [127308]={id=500,item=91014,name="Great Brown Dragon Turtle"}, -- CROW 127308:500
    [127310]={id=501,item=91015,name="Great Purple Dragon Turtle"}, -- CROW 127310:501
    [129552]={id=503,item=89154,name="Crimson Pandaren Phoenix"}, -- CROW 129552:503
    [129918]={id=504,item=89304,name="Thundering August Cloud Serpent"}, -- CROW 129918:504
    [129932]={id=505,item=89305,name="Green Shado-Pan Riding Tiger"}, -- CROW 129932:505
    [129934]={id=506,item=89307,name="Blue Shado-Pan Riding Tiger"}, -- CROW 129934:506
    [129935]={id=507,item=89306,name="Red Shado-Pan Riding Tiger"}, -- CROW 129935:507
    [130086]={id=508,item=89362,name="Brown Riding Goat"}, -- CROW 130086:508
    [130092]={id=509,item=89363,name="Red Flying Cloud"}, -- CROW 130092:509
    [130137]={id=510,item=89390,name="White Riding Goat"}, -- CROW 130137:510
    [130138]={id=511,item=89391,name="Black Riding Goat"}, -- CROW 130138:511
    [130965]={id=515,item=89783,name="Son of Galleon"}, -- CROW 130965:515
    [130985]={id=516,item=89785,name="Pandaren Kite"}, -- CROW 130985:516
    [132036]={id=517,item=90655,name="Thundering Ruby Cloud Serpent"}, -- CROW 132036:517
    [132117]={id=518,item=90710,name="Ashen Pandaren Phoenix"}, -- CROW 132117:518
    [132118]={id=519,item=90711,name="Emerald Pandaren Phoenix"}, -- CROW 132118:519
    [132119]={id=520,item=90712,name="Violet Pandaren Phoenix"}, -- CROW 132119:520
    [133023]={id=521,item=91802,name="Jade Pandaren Kite"}, -- CROW 133023:521
    [134359]={id=522,item=95416,name="Sky Golem"}, -- CROW 134359:522
    [134573]={id=523,item=92724,name="Swift Windsteed"}, -- CROW 134573:523
    [135416]={id=526,item=93168,name="Grand Armored Gryphon"}, -- CROW 135416:526
    [135418]={id=527,item=93169,name="Grand Armored Wyvern"}, -- CROW 135418:527
    [136163]={id=528,item=93385,name="Grand Gryphon"}, -- CROW 136163:528
    [136164]={id=529,item=93386,name="Grand Wyvern"}, -- CROW 136164:529
    [136400]={id=530,item=93662,name="Armored Skyscreamer"}, -- CROW 136400:530
    [136471]={id=531,item=93666,name="Spawn of Horridon"}, -- CROW 136471:531
    [136505]={id=532,item=93671,name="Ghastly Charger"}, -- CROW 136505:532
    [138423]={id=533,item=94228,name="Cobalt Primordial Direhorn"}, -- CROW 138423:533
    [138424]={id=534,item=94230,name="Amber Primordial Direhorn"}, -- CROW 138424:534
    [138425]={id=535,item=94229,name="Slate Primordial Direhorn"}, -- CROW 138425:535
    [138426]={id=536,item=94231,name="Jade Primordial Direhorn"}, -- CROW 138426:536
    [138640]={id=537,item=94290,name="Bone-White Primal Raptor"}, -- CROW 138640:537
    [138641]={id=538,item=94291,name="Red Primal Raptor"}, -- CROW 138641:538
    [138642]={id=539,item=94292,name="Black Primal Raptor"}, -- CROW 138642:539
    [138643]={id=540,item=94293,name="Green Primal Raptor"}, -- CROW 138643:540
    [139407]={id=541,item=95041,name="Malevolent Gladiator's Cloud Serpent"}, -- CROW 139407:541
    [139442]={id=542,item=95057,name="Thundering Cobalt Cloud Serpent"}, -- CROW 139442:542
    [139448]={id=543,item=95059,name="Clutch of Ji-Kun"}, -- CROW 139448:543
    [139595]={id=544,item=95341,name="Armored Bloodwing"}, -- CROW 139595:544
    [140249]={id=545,item=95564,name="Golden Primal Direhorn"}, -- CROW 140249:545
    [140250]={id=546,item=95565,name="Crimson Primal Direhorn"}, -- CROW 140250:546
    [142073]={id=547,item=98618,name="Hearthsteed"}, -- CROW 142073:547
    [142266]={id=548,item=98104,name="Armored Red Dragonhawk"}, -- CROW 142266:548
    [142478]={id=549,item=98259,name="Armored Blue Dragonhawk"}, -- CROW 142478:549
    [142515]={id=2982,item=274164,name="Hearthkeeper's Wandering Caravan"}, -- CROW 142515:2982
    [142641]={id=550,item=98405,name="Brawler's Burly Mushan Beast"}, -- CROW 142641:550
    [142878]={id=551,item=97989,name="Enchanted Fey Dragon"}, -- CROW 142878:551
    [142910]={id=552,item=129922,name="Ironbound Wraithcharger"}, -- CROW 142910:552
    [146615]={id=554,item=102514,name="Vicious Kaldorei Warsaber"}, -- CROW 146615:554
    [146622]={id=555,item=102533,name="Vicious Skeletal Warhorse"}, -- CROW 146622:555
    [148392]={id=557,item=104208,name="Spawn of Galakras"}, -- CROW 148392:557
    [148396]={id=558,item=104246,name="Kor'kron War Wolf"}, -- CROW 148396:558
    [148417]={id=559,item=104253,name="Kor'kron Juggernaut"}, -- CROW 148417:559
    [148428]={id=560,item=103638,name="Ashhide Mushan Beast"}, -- CROW 148428:560
    [148476]={id=561,item=104269,name="Thundering Onyx Cloud Serpent"}, -- CROW 148476:561
    [148618]={id=562,item=104325,name="Tyrannical Gladiator's Cloud Serpent"}, -- CROW 148618:562
    [148619]={id=563,item=104326,name="Grievous Gladiator's Cloud Serpent"}, -- CROW 148619:563
    [148620]={id=564,item=104327,name="Prideful Gladiator's Cloud Serpent"}, -- CROW 148620:564
    [149801]={id=568,item=106246,name="Emerald Hippogryph"}, -- CROW 149801:568
    [153489]={id=571,item=107951,name="Iron Skyreaver"}, -- CROW 153489:571
    [155741]={id=600,item=109013,name="Dread Raven"}, -- CROW 155741:600
    [163024]={id=593,item=112326,name="Warforged Nightmare"}, -- CROW 163024:593
    [163025]={id=594,item=112327,name="Grinning Reaver"}, -- CROW 163025:594
    [169952]={id=603,item=115363,name="Creeping Carpet"}, -- CROW 169952:603
    [170347]={id=606,item=115484,name="Core Hound"}, -- CROW 170347:606
    [171436]={id=607,item=116383,name="Gorestrider Gronnling"}, -- CROW 171436:607
    [171616]={id=608,item=116655,name="Witherhide Cliffstomper"}, -- CROW 171616:608
    [171617]={id=609,item=116656,name="Trained Icehoof"}, -- CROW 171617:609
    [171619]={id=611,item=116658,name="Tundra Icehoof"}, -- CROW 171619:611
    [171620]={id=612,item=116659,name="Bloodhoof Bull"}, -- CROW 171620:612
    [171621]={id=613,item=116660,name="Ironhoof Destroyer"}, -- CROW 171621:613
    [171622]={id=614,item=116661,name="Mottled Meadowstomper"}, -- CROW 171622:614
    [171623]={id=615,item=116662,name="Trained Meadowstomper"}, -- CROW 171623:615
    [171624]={id=616,item=116663,name="Shadowhide Pearltusk"}, -- CROW 171624:616
    [171625]={id=617,item=116664,name="Dusty Rockhide"}, -- CROW 171625:617
    [171626]={id=618,item=116665,name="Armored Irontusk"}, -- CROW 171626:618
    [171627]={id=619,item=116666,name="Blacksteel Battleboar"}, -- CROW 171627:619
    [171628]={id=620,item=116667,name="Rocktusk Battleboar"}, -- CROW 171628:620
    [171629]={id=621,item=116668,name="Armored Frostboar"}, -- CROW 171629:621
    [171630]={id=622,item=116669,name="Armored Razorback"}, -- CROW 171630:622
    [171632]={id=623,item=116670,name="Frostplains Battleboar"}, -- CROW 171632:623
    [171633]={id=624,item=116671,name="Wild Goretusk"}, -- CROW 171633:624
    [171634]={id=625,item=116672,name="Domesticated Razorback"}, -- CROW 171634:625
    [171635]={id=626,item=116673,name="Giant Coldsnout"}, -- CROW 171635:626
    [171636]={id=627,item=116674,name="Great Greytusk"}, -- CROW 171636:627
    [171637]={id=628,item=116675,name="Trained Rocktusk"}, -- CROW 171637:628
    [171638]={id=629,item=116676,name="Trained Riverwallow"}, -- CROW 171638:629
    [171824]={id=630,item=116767,name="Sapphire Riverbeast"}, -- CROW 171824:630
    [171825]={id=632,item=116768,name="Mosshide Riverwallow"}, -- CROW 171825:632
    [171826]={id=631,item=116769,name="Mudback Riverbeast"}, -- CROW 171826:631
    [171827]={id=633,item=137575,name="Hellfire Infernal"}, -- CROW 171827:633
    [171828]={id=634,item=116771,name="Solar Spirehawk"}, -- CROW 171828:634
    [171829]={id=635,item=116772,name="Shadowmane Charger"}, -- CROW 171829:635
    [171830]={id=636,item=116773,name="Swift Breezestrider"}, -- CROW 171830:636
    [171831]={id=637,item=116774,name="Trained Silverpelt"}, -- CROW 171831:637
    [171832]={id=638,item=116775,name="Breezestrider Stallion"}, -- CROW 171832:638
    [171833]={id=639,item=116776,name="Pale Thorngrazer"}, -- CROW 171833:639
    [171834]={id=640,item=116777,name="Vicious War Ram"}, -- CROW 171834:640
    [171835]={id=641,item=116778,name="Vicious War Raptor"}, -- CROW 171835:641
    [171836]={id=642,item=116779,name="Garn Steelmaw"}, -- CROW 171836:642
    [171837]={id=643,item=116780,name="Warsong Direfang"}, -- CROW 171837:643
    [171838]={id=644,item=116781,name="Armored Frostwolf"}, -- CROW 171838:644
    [171839]={id=645,item=116782,name="Ironside Warwolf"}, -- CROW 171839:645
    [171840]={id=646,item=137576,name="Coldflame Infernal"}, -- CROW 171840:646
    [171841]={id=647,item=116784,name="Trained Snarler"}, -- CROW 171841:647
    [171842]={id=648,item=116785,name="Swift Frostwolf"}, -- CROW 171842:648
    [171843]={id=649,item=116786,name="Smoky Direwolf"}, -- CROW 171843:649
    [171844]={id=650,item=108883,name="Dustmane Direwolf"}, -- CROW 171844:650
    [171845]={id=651,item=116788,name="Warlord's Deathwheel"}, -- CROW 171845:651
    [171846]={id=652,item=116789,name="Champion's Treadblade"}, -- CROW 171846:652
    [171847]={id=454,item=118515,name="Cindermane Charger"}, -- CROW 171847:454
    [171848]={id=654,item=116791,name="Challenger's War Yeti"}, -- CROW 171848:654
    [171849]={id=655,item=116792,name="Sunhide Gronnling"}, -- CROW 171849:655
    [171850]={id=656,item=137573,name="Llothien Prowler"}, -- CROW 171850:656
    [171851]={id=657,item=116794,name="Garn Nighthowl"}, -- CROW 171851:657
    [175700]={id=664,item=118676,name="Emerald Drake"}, -- CROW 175700:664
    [179244]={id=678,item=122703,name="Chauffeured Mechano-Hog"}, -- CROW 179244:678
    [179245]={id=679,item=120968,name="Chauffeured Mekgineer's Chopper"}, -- CROW 179245:679
    [179478]={id=682,item=121815,name="Voidtalon of the Dark Star"}, -- CROW 179478:682
    [180545]={id=741,item=122469,name="Mystic Runesaber"}, -- CROW 180545:741
    [182912]={id=751,item=123890,name="Felsteel Annihilator"}, -- CROW 182912:751
    [183117]={id=753,item=123974,name="Corrupted Dreadwing"}, -- CROW 183117:753
    [183889]={id=755,item=124089,name="Vicious War Mechanostrider"}, -- CROW 183889:755
    [185052]={id=756,item=124540,name="Vicious War Kodo"}, -- CROW 185052:756
    [186305]={id=758,item=127140,name="Infernal Direwolf"}, -- CROW 186305:758
    [186828]={id=759,item=128277,name="Primal Gladiator's Felblood Gronnling"}, -- CROW 186828:759
    [189043]={id=760,item=128281,name="Wild Gladiator's Felblood Gronnling"}, -- CROW 189043:760
    [189044]={id=761,item=128282,name="Warmongering Gladiator's Felblood Gronnling"}, -- CROW 189044:761
    [189364]={id=762,item=128311,name="Coalfist Gronnling"}, -- CROW 189364:762
    [189998]={id=763,item=128425,name="Illidari Felstalker"}, -- CROW 189998:763
    [189999]={id=764,item=128422,name="Grove Warden"}, -- CROW 189999:764
    [190690]={id=765,item=128480,name="Bristling Hellboar"}, -- CROW 190690:765
    [190977]={id=768,item=128526,name="Deathtusk Felboar"}, -- CROW 190977:768
    [191314]={id=769,item=128671,name="Minion of Grumpus"}, -- CROW 191314:769
    [191633]={id=772,item=128706,name="Soaring Skyterror"}, -- CROW 191633:772
    [193007]={id=773,item=141216,name="Grove Defiler"}, -- CROW 193007:773
    [193695]={id=775,item=129280,name="Prestigious War Steed"}, -- CROW 193695:775
    [194464]={id=778,item=129923,name="Eclipse Dragonhawk"}, -- CROW 194464:778
    [196681]={id=779,item=131734,name="Spirit of Eche'ro"}, -- CROW 196681:779
    [200175]={id=780,name="Felsaber"}, -- CROW 200175:780
    [201098]={id=781,item=133543,name="Infinite Timereaver"}, -- CROW 201098:781
    [204166]={id=784,item=143864,name="Prestigious War Wolf"}, -- CROW 204166:784
    [213115]={id=663,item=137570,name="Bloodfang Widow"}, -- CROW 213115:663
    [213134]={id=791,item=137574,name="Felblaze Infernal"}, -- CROW 213134:791
    [213158]={id=793,item=137577,name="Predatory Bloodgazer"}, -- CROW 213158:793
    [213163]={id=795,item=137578,name="Snowfeather Hunter"}, -- CROW 213163:795
    [213164]={id=794,item=137579,name="Brilliant Direbeak"}, -- CROW 213164:794
    [213165]={id=796,item=137580,name="Viridian Sharptalon"}, -- CROW 213165:796
    [213209]={id=797,item=137686,name="Steelbound Devourer"}, -- CROW 213209:797
    [213339]={id=854,item=129962,name="Great Northern Elderhorn"}, -- CROW 213339:854
    [213349]={id=799,item=137615,name="Flarecore Infernal"}, -- CROW 213349:799
    [213350]={id=1167,item=137614,name="Frostshard Infernal"}, -- CROW 213350:1167
    [214791]={id=800,item=138811,name="Brinedeep Bottom-Feeder"}, -- CROW 214791:800
    [215159]={id=802,item=138258,name="Long-Forgotten Hippogryph"}, -- CROW 215159:802
    [215545]={id=803,item=186479,name="Mastercraft Gravewing"}, -- CROW 215545:803
    [215558]={id=804,item=138387,name="Ratstallion"}, -- CROW 215558:804
    [222202]={id=826,item=140228,name="Prestigious Bronze Courser"}, -- CROW 222202:826
    [222236]={id=831,item=140230,name="Prestigious Royal Courser"}, -- CROW 222236:831
    [222237]={id=832,item=140232,name="Prestigious Forest Courser"}, -- CROW 222237:832
    [222238]={id=833,item=140233,name="Prestigious Ivory Courser"}, -- CROW 222238:833
    [222240]={id=834,item=140408,name="Prestigious Azure Courser"}, -- CROW 222240:834
    [222241]={id=836,item=140407,name="Prestigious Midnight Courser"}, -- CROW 222241:836
    [223018]={id=838,item=138201,name="Fathom Dweller"}, -- CROW 223018:838
    [223341]={id=841,item=140353,name="Vicious Gilnean Warhorse"}, -- CROW 223341:841
    [223354]={id=842,item=140354,name="Vicious War Trike"}, -- CROW 223354:842
    [223363]={id=843,item=140348,name="Vicious Warstrider"}, -- CROW 223363:843
    [223578]={id=844,item=140350,name="Vicious War Elekk"}, -- CROW 223578:844
    [223814]={id=845,item=140500,name="Mechanized Lumber Extractor"}, -- CROW 223814:845
    [225765]={id=846,item=141217,name="Leyfeather Hippogryph"}, -- CROW 225765:846
    [227956]={id=847,item=141713,name="Arcadian War Turtle"}, -- CROW 227956:847
    [227986]={id=848,item=141843,name="Vindictive Gladiator's Storm Dragon"}, -- CROW 227986:848
    [227988]={id=849,item=141844,name="Fearless Gladiator's Storm Dragon"}, -- CROW 227988:849
    [227989]={id=850,item=141845,name="Cruel Gladiator's Storm Dragon"}, -- CROW 227989:850
    [227991]={id=851,item=141846,name="Ferocious Gladiator's Storm Dragon"}, -- CROW 227991:851
    [227994]={id=852,item=141847,name="Fierce Gladiator's Storm Dragon"}, -- CROW 227994:852
    [227995]={id=853,item=141848,name="Dominant Gladiator's Storm Dragon"}, -- CROW 227995:853
    [228919]={id=855,item=142398,name="Darkwater Skate"}, -- CROW 228919:855
    [229376]={id=860,name="Archmage's Prismatic Disc"}, -- CROW 229376:860
    [229377]={id=861,name="High Priest's Lightsworn Seeker"}, -- CROW 229377:861
    [229385]={id=864,item=142225,name="Ban-Lu, Grandmaster's Companion"}, -- CROW 229385:864
    [229386]={id=865,item=142227,name="Huntmaster's Loyal Wolfhawk"}, -- CROW 229386:865
    [229387]={id=866,item=142231,name="Deathlord's Vilebrood Vanquisher"}, -- CROW 229387:866
    [229388]={id=867,item=142232,name="Battlelord's Bloodthirsty War Wyrm"}, -- CROW 229388:867
    [229417]={id=868,name="Slayer's Felbroken Shrieker"}, -- CROW 229417:868
    [229438]={id=870,item=142226,name="Huntmaster's Fierce Wolfhawk"}, -- CROW 229438:870
    [229439]={id=872,item=142228,name="Huntmaster's Dire Wolfhawk"}, -- CROW 229439:872
    [229486]={id=874,item=142235,name="Vicious War Bear"}, -- CROW 229486:874
    [229487]={id=873,item=142234,name="Vicious War Bear"}, -- CROW 229487:873
    [229499]={id=875,item=142236,name="Midnight"}, -- CROW 229499:875
    [229512]={id=876,item=142237,name="Vicious War Lion"}, -- CROW 229512:876
    [230401]={id=877,item=142369,name="Ivory Hawkstrider"}, -- CROW 230401:877
    [230844]={id=878,item=142403,name="Brawler's Burly Basilisk"}, -- CROW 230844:878
    [230987]={id=881,item=142436,name="Arcanist's Manasaber"}, -- CROW 230987:881
    [230988]={id=882,item=142437,name="Vicious War Scorpion"}, -- CROW 230988:882
    [231428]={id=883,item=142552,name="Smoldering Ember Wyrm"}, -- CROW 231428:883
    [231434]={id=884,item=143493,name="Shadowblade's Murderous Omen"}, -- CROW 231434:884
    [231435]={id=885,item=143502,name="Highlord's Golden Charger"}, -- CROW 231435:885
    [231442]={id=888,item=143489,name="Farseer's Raging Tempest"}, -- CROW 231442:888
    [231523]={id=889,item=143492,name="Shadowblade's Lethal Omen"}, -- CROW 231523:889
    [231524]={id=890,item=143491,name="Shadowblade's Baneful Omen"}, -- CROW 231524:890
    [231525]={id=891,item=143490,name="Shadowblade's Crimson Omen"}, -- CROW 231525:891
    [231587]={id=892,item=143503,name="Highlord's Vengeful Charger"}, -- CROW 231587:892
    [231588]={id=893,item=143504,name="Highlord's Vigilant Charger"}, -- CROW 231588:893
    [231589]={id=894,item=143505,name="Highlord's Valorous Charger"}, -- CROW 231589:894
    [232405]={id=896,item=143631,name="Primal Flamesaber"}, -- CROW 232405:896
    [232412]={id=898,name="Netherlord's Chaotic Wrathsteed"}, -- CROW 232412:898
    [232519]={id=899,item=143643,name="Abyss Worm"}, -- CROW 232519:899
    [232523]={id=900,item=143648,name="Vicious War Turtle"}, -- CROW 232523:900
    [232525]={id=901,item=143649,name="Vicious War Turtle"}, -- CROW 232525:901
    [233364]={id=905,item=143764,name="Leywoven Flying Carpet"}, -- CROW 233364:905
    [235764]={id=906,item=152843,name="Darkspore Mana Ray"}, -- CROW 235764:906
    [237286]={id=928,item=163576,name="Dune Scavenger"}, -- CROW 237286:928
    [237287]={id=926,item=161773,name="Alabaster Hyena"}, -- CROW 237287:926
    [238452]={id=930,item=143637,name="Netherlord's Brimstone Wrathsteed"}, -- CROW 238452:930
    [238454]={id=931,item=142233,name="Netherlord's Accursed Wrathsteed"}, -- CROW 238454:931
    [239013]={id=932,item=152788,name="Lightforged Warframe"}, -- CROW 239013:932
    [239049]={id=933,item=161215,name="Obsidian Krolusk"}, -- CROW 239049:933
    [239770]={id=937,name="Black Qiraji War Tank"}, -- CROW 239770:937
    [242305]={id=939,item=152791,name="Sable Ruinstrider"}, -- CROW 242305:939
    [242874]={id=941,item=147807,name="Highmountain Elderhorn"}, -- CROW 242874:941
    [242875]={id=942,item=147804,name="Wild Dreamrunner"}, -- CROW 242875:942
    [242881]={id=943,item=147806,name="Cloudwing Hippogryph"}, -- CROW 242881:943
    [242882]={id=944,item=147805,name="Valarjar Stormwing"}, -- CROW 242882:944
    [242896]={id=945,item=152870,name="Vicious War Fox"}, -- CROW 242896:945
    [242897]={id=946,item=152869,name="Vicious War Fox"}, -- CROW 242897:946
    [243025]={id=947,item=147835,name="Riddler's Mind-Worm"}, -- CROW 243025:947
    [243201]={id=948,item=153493,name="Demonic Gladiator's Storm Dragon"}, -- CROW 243201:948
    [243512]={id=949,item=147901,name="Luminous Starseeker"}, -- CROW 243512:949
    [243651]={id=954,item=152789,name="Shackled Ur'zul"}, -- CROW 243651:954
    [243652]={id=955,item=152790,name="Vile Fiend"}, -- CROW 243652:955
    [243795]={id=956,item=163575,name="Leaping Veinseeker"}, -- CROW 243795:956
    [244712]={id=958,item=161664,name="Spectral Pterrorwing"}, -- CROW 244712:958
    [245723]={id=959,item=151618,name="Stormwind Skychaser"}, -- CROW 245723:959
    [245725]={id=960,item=151617,name="Orgrimmar Interceptor"}, -- CROW 245725:960
    [247402]={id=961,item=151623,name="Lucid Nightmare"}, -- CROW 247402:961
    [247448]={id=962,item=153485,name="Darkmoon Dirigible"}, -- CROW 247448:962
    [250735]={id=963,item=163216,name="Bloodgorged Crawg"}, -- CROW 250735:963
    [253004]={id=964,item=152794,name="Amethyst Ruinstrider"}, -- CROW 253004:964
    [253005]={id=966,item=152795,name="Beryl Ruinstrider"}, -- CROW 253005:966
    [253006]={id=968,item=152793,name="Russet Ruinstrider"}, -- CROW 253006:968
    [253007]={id=965,item=152797,name="Cerulean Ruinstrider"}, -- CROW 253007:965
    [253008]={id=967,item=152796,name="Umber Ruinstrider"}, -- CROW 253008:967
    [253058]={id=970,item=152814,name="Maddened Chaosrunner"}, -- CROW 253058:970
    [253087]={id=972,item=152815,name="Antoran Gloomhound"}, -- CROW 253087:972
    [253088]={id=971,item=152816,name="Antoran Charhound"}, -- CROW 253088:971
    [253106]={id=974,item=152842,name="Vibrant Mana Ray"}, -- CROW 253106:974
    [253107]={id=973,item=152844,name="Lambent Mana Ray"}, -- CROW 253107:973
    [253108]={id=975,item=152841,name="Felglow Mana Ray"}, -- CROW 253108:975
    [253109]={id=976,item=152840,name="Scintillating Mana Ray"}, -- CROW 253109:976
    [253639]={id=978,item=152901,name="Violet Spellwing"}, -- CROW 253639:978
    [253660]={id=981,item=152903,name="Biletooth Gnasher"}, -- CROW 253660:981
    [253661]={id=979,item=152905,name="Crimson Slavermaw"}, -- CROW 253661:979
    [253662]={id=980,item=152904,name="Acid Belcher"}, -- CROW 253662:980
    [253711]={id=982,item=152912,name="Pond Nettle"}, -- CROW 253711:982
    [254069]={id=983,item=153042,name="Glorious Felcrusher"}, -- CROW 254069:983
    [254258]={id=984,item=153043,name="Blessed Felcrusher"}, -- CROW 254258:984
    [254259]={id=985,item=153044,name="Avenging Felcrusher"}, -- CROW 254259:985
    [254260]={id=986,item=153041,name="Bleakhoof Ruinstrider"}, -- CROW 254260:986
    [254811]={id=993,item=163586,name="Squawks"}, -- CROW 254811:993
    [254812]={id=994,item=233242,name="Royal Seafeather"}, -- CROW 254812:994
    [254813]={id=995,item=159842,name="Sharkbait"}, -- CROW 254813:995
    [255695]={id=996,item=153539,name="Seabraid Stallion"}, -- CROW 255695:996
    [255696]={id=997,item=153540,name="Gilded Ravasaur"}, -- CROW 255696:997
    [256123]={id=999,item=153594,name="Xiwyllag ATV"}, -- CROW 256123:999
    [258022]={id=1006,item=155656,name="Lightforged Felcrusher"}, -- CROW 258022:1006
    [258060]={id=1007,item=155662,name="Highmountain Thunderhoof"}, -- CROW 258060:1007
    [258845]={id=1008,item=156487,name="Nightborne Manasaber"}, -- CROW 258845:1008
    [259202]={id=1009,item=156486,name="Starcursed Voidstrider"}, -- CROW 259202:1009
    [259213]={id=1010,item=161911,name="Admiralty Stallion"}, -- CROW 259213:1010
    [259395]={id=1011,item=156564,name="Shu-Zen, the Divine Sentinel"}, -- CROW 259395:1011
    [259740]={id=1012,item=163183,name="Green Marsh Hopper"}, -- CROW 259740:1012
    [259741]={id=1013,item=170069,name="Honeyback Harvester"}, -- CROW 259741:1013
    [260172]={id=1015,item=161912,name="Dapple Gray"}, -- CROW 260172:1015
    [260173]={id=1016,item=161910,name="Smoky Charger"}, -- CROW 260173:1016
    [260174]={id=1018,item=163574,name="Terrified Pack Mule"}, -- CROW 260174:1018
    [260175]={id=1019,item=163573,name="Goldenmane"}, -- CROW 260175:1019
    [261395]={id=1025,item=156798,name="The Hivemind"}, -- CROW 261395:1025
    [261433]={id=1027,item=163122,name="Vicious War Basilisk"}, -- CROW 261433:1027
    [261434]={id=1026,item=163121,name="Vicious War Basilisk"}, -- CROW 261434:1026
    [261437]={id=1028,item=161134,name="Mecha-Mogul Mk2"}, -- CROW 261437:1028
    [262022]={id=1030,item=156879,name="Dread Gladiator's Proto-Drake"}, -- CROW 262022:1030
    [262023]={id=1031,item=156880,name="Sinister Gladiator's Proto-Drake"}, -- CROW 262023:1031
    [262024]={id=1032,item=156881,name="Notorious Gladiator's Proto-Drake"}, -- CROW 262024:1032
    [262027]={id=1035,item=156884,name="Corrupted Gladiator's Proto-Drake"}, -- CROW 262027:1035
    [263707]={id=1038,item=157870,name="Zandalari Direhorn"}, -- CROW 263707:1038
    [264058]={id=1039,item=163042,name="Mighty Caravan Brutosaur"}, -- CROW 264058:1039
    [266058]={id=1040,item=159921,name="Tomb Stalker"}, -- CROW 266058:1040
    [266925]={id=1042,item=166745,name="Siltwing Albatross"}, -- CROW 266925:1042
    [267270]={id=1043,item=159146,name="Kua'fon"}, -- CROW 267270:1043
    [267274]={id=1044,item=161330,name="Mag'har Direwolf"}, -- CROW 267274:1044
    [270560]={id=1045,item=163124,name="Vicious War Clefthoof"}, -- CROW 270560:1045
    [270562]={id=1046,name="Darkforge Ram"}, -- CROW 270562:1046
    [270564]={id=1047,name="Dawnforge Ram"}, -- CROW 270564:1047
    [271646]={id=1048,item=161331,name="Dark Iron Core Hound"}, -- CROW 271646:1048
    [272472]={id=1049,item=163128,name="Undercity Plaguebat"}, -- CROW 272472:1049
    [272481]={id=1050,item=163123,name="Vicious War Riverbeast"}, -- CROW 272481:1050
    [272770]={id=1051,item=160589,name="The Dreadwake"}, -- CROW 272770:1051
    [273541]={id=1053,item=160829,name="Underrot Crawg"}, -- CROW 273541:1053
    [274610]={id=1054,item=163127,name="Teldrassil Hippogryph"}, -- CROW 274610:1054
    [275623]={id=1057,item=161479,name="Nazjatar Blood Serpent"}, -- CROW 275623:1057
    [275837]={id=1058,item=161665,name="Cobalt Pterrordax"}, -- CROW 275837:1058
    [275838]={id=1059,item=161666,name="Captured Swampstalker"}, -- CROW 275838:1059
    [275840]={id=1060,item=161667,name="Voldunai Dunescraper"}, -- CROW 275840:1060
    [275841]={id=1061,item=161774,name="Expedition Bloodswarmer"}, -- CROW 275841:1061
    [275859]={id=1062,item=161908,name="Dusky Waycrest Gryphon"}, -- CROW 275859:1062
    [275866]={id=1063,item=161909,name="Stormsong Coastwatcher"}, -- CROW 275866:1063
    [275868]={id=1064,item=161879,name="Proudmoore Sea Scout"}, -- CROW 275868:1064
    [278803]={id=1166,item=163131,name="Great Sea Ray"}, -- CROW 278803:1166
    [278966]={id=1168,item=163186,name="Fiery Hearthsteed"}, -- CROW 278966:1168
    [278979]={id=1169,item=163585,name="Surf Jelly"}, -- CROW 278979:1169
    [279454]={id=1172,item=163577,name="Conqueror's Scythemaw"}, -- CROW 279454:1172
    [279456]={id=1174,item=163579,name="Highland Mustang"}, -- CROW 279456:1174
    [279457]={id=1173,item=163578,name="Broken Highland Mustang"}, -- CROW 279457:1173
    [279466]={id=1175,item=163584,name="Twilight Avenger"}, -- CROW 279466:1175
    [279467]={id=1176,item=163583,name="Craghorn Chasm-Leaper"}, -- CROW 279467:1176
    [279469]={id=1178,item=163582,name="Qinsho's Eternal Hound"}, -- CROW 279469:1178
    [279474]={id=1179,item=163589,name="Palehide Direhorn"}, -- CROW 279474:1179
    [279569]={id=1180,item=163644,name="Swift Albino Raptor"}, -- CROW 279569:1180
    [279608]={id=1182,item=163646,name="Lil' Donkey"}, -- CROW 279608:1182
    [279611]={id=1183,item=163645,name="Skullripper"}, -- CROW 279611:1183
    [279868]={id=1185,item=163706,name="Witherbark Direwing"}, -- CROW 279868:1185
    [280729]={id=1191,item=163981,name="Frenzied Feltalon"}, -- CROW 280729:1191
    [280730]={id=1190,item=163982,name="Pureheart Courser"}, -- CROW 280730:1190
    [281044]={id=1192,item=164250,name="Prestigious Bloodforged Courser"}, -- CROW 281044:1192
    [281554]={id=1193,item=164571,name="Meat Wagon"}, -- CROW 281554:1193
    [281887]={id=1195,item=165019,name="Vicious Black Warsaber"}, -- CROW 281887:1195
    [281888]={id=1194,item=173714,name="Vicious White Warsaber"}, -- CROW 281888:1194
    [281889]={id=1197,item=173713,name="Vicious White Bonesteed"}, -- CROW 281889:1197
    [281890]={id=1196,item=165020,name="Vicious Black Bonesteed"}, -- CROW 281890:1196
    [282682]={id=1198,item=164762,name="Kul Tiran Charger"}, -- CROW 282682:1198
    [288438]={id=1199,item=166438,name="Blackpaw"}, -- CROW 288438:1199
    [288495]={id=1200,item=166432,name="Ashenvale Chimaera"}, -- CROW 288495:1200
    [288499]={id=1201,item=166433,name="Frightened Kodo"}, -- CROW 288499:1201
    [288503]={id=1203,item=166434,name="Umber Nightsaber"}, -- CROW 288503:1203
    [288505]={id=1205,item=166435,name="Kaldorei Nightsaber"}, -- CROW 288505:1205
    [288506]={id=1204,item=166436,name="Sandy Nightsaber"}, -- CROW 288506:1204
    [288587]={id=1206,item=166442,name="Blue Marsh Hopper"}, -- CROW 288587:1206
    [288589]={id=1207,item=166443,name="Yellow Marsh Hopper"}, -- CROW 288589:1207
    [288711]={id=1208,item=166471,name="Saltwater Seahorse"}, -- CROW 288711:1208
    [288712]={id=1209,item=166470,name="Stonehide Elderhorn"}, -- CROW 288712:1209
    [288714]={id=1210,item=166469,name="Bloodthirsty Dreadwing"}, -- CROW 288714:1210
    [288720]={id=1211,item=166468,name="Bloodgorged Hunter"}, -- CROW 288720:1211
    [288721]={id=1212,item=166467,name="Island Thunderscale"}, -- CROW 288721:1212
    [288722]={id=1213,item=166466,name="Risen Mare"}, -- CROW 288722:1213
    [288735]={id=1215,item=166464,name="Rubyshell Krolusk"}, -- CROW 288735:1215
    [288736]={id=1214,item=166465,name="Azureshell Krolusk"}, -- CROW 288736:1214
    [288740]={id=1216,item=166463,name="Priestess' Moonsaber"}, -- CROW 288740:1216
    [289083]={id=1217,item=166518,name="G.M.O.D."}, -- CROW 289083:1217
    [289101]={id=1218,item=166539,name="Dazar'alor Windreaver"}, -- CROW 289101:1218
    [289555]={id=1219,item=166705,name="Glacial Tidestorm"}, -- CROW 289555:1219
    [289639]={id=1220,item=166724,name="Bruce"}, -- CROW 289639:1220
    [290132]={id=1223,item=166776,name="Sylverian Dreamer"}, -- CROW 290132:1223
    [290133]={id=1222,item=166775,name="Vulpine Familiar"}, -- CROW 290133:1222
    [290134]={id=1221,item=166774,name="Hogrus, Swine of Good Fortune"}, -- CROW 290134:1221
    [290328]={id=1224,item=169162,name="Wonderwing 2.0"}, -- CROW 290328:1224
    [290608]={id=1225,name="Crusader's Direhorn"}, -- CROW 290608:1225
    [290718]={id=1227,item=168830,name="Aerial Unit R-21/X"}, -- CROW 290718:1227
    [291492]={id=1229,item=168823,name="Rusty Mechanocrawler"}, -- CROW 291492:1229
    [291538]={id=1230,item=167170,name="Unshackled Waveray"}, -- CROW 291538:1230
    [292407]={id=1231,item=167167,name="Ankoan Waveray"}, -- CROW 292407:1231
    [292419]={id=1232,item=167171,name="Azshari Bloatray"}, -- CROW 292419:1232
    [294038]={id=1237,item=169198,name="Royal Snapdragon"}, -- CROW 294038:1237
    [294039]={id=1238,item=169194,name="Snapback Scuttler"}, -- CROW 294039:1238
    [294143]={id=1239,item=167751,name="X-995 Mechanocat"}, -- CROW 294143:1239
    [294197]={id=1240,item=172012,name="Obsidian Worldbreaker"}, -- CROW 294197:1240
    [294568]={id=1242,item=167894,name="Beastlord's Irontusk"}, -- CROW 294568:1242
    [294569]={id=1243,item=167895,name="Beastlord's Warwolf"}, -- CROW 294569:1243
    [295386]={id=1246,item=168056,name="Ironclad Frostclaw"}, -- CROW 295386:1246
    [295387]={id=1245,item=168055,name="Bloodflank Charger"}, -- CROW 295387:1245
    [296788]={id=1247,item=168329,name="Mechacycle Model W"}, -- CROW 296788:1247
    [297157]={id=1248,item=168370,name="Junkheap Drifter"}, -- CROW 297157:1248
    [297560]={id=1249,item=168408,name="Child of Torcali"}, -- CROW 297560:1249
    [298367]={id=1250,item=174842,name="Mollie"}, -- CROW 298367:1250
    [299158]={id=1252,item=168826,name="Mechagon Peacekeeper"}, -- CROW 299158:1252
    [299159]={id=1253,item=168827,name="Scrapforged Mechaspider"}, -- CROW 299159:1253
    [299170]={id=1254,item=168829,name="Rustbolt Resistor"}, -- CROW 299170:1254
    [300146]={id=1256,item=169199,name="Snapdragon Kelpstalker"}, -- CROW 300146:1256
    [300147]={id=1255,item=169200,name="Deepcoral Snapdragon"}, -- CROW 300147:1255
    [300149]={id=1257,item=169163,name="Silent Glider"}, -- CROW 300149:1257
    [300150]={id=1258,item=169201,name="Fabious"}, -- CROW 300150:1258
    [300151]={id=1262,item=169203,name="Inkscale Deepseeker"}, -- CROW 300151:1262
    [300153]={id=1260,item=169202,name="Crimson Tidestallion"}, -- CROW 300153:1260
    [300154]={id=1259,item=233243,name="Silver Tidestallion"}, -- CROW 300154:1259
    [302143]={id=1265,item=174862,name="Uncorrupted Voidwing"}, -- CROW 302143:1265
    [302361]={id=1266,item=207964,name="Alabaster Stormtalon"}, -- CROW 302361:1266
    [302362]={id=1267,item=207963,name="Alabaster Thunderwing"}, -- CROW 302362:1267
    [303767]={id=1277,name="Honeyback Hivemother"}, -- CROW 303767:1277
    [305182]={id=1282,item=174654,name="Black Serpent of N'Zoth"}, -- CROW 305182:1282
    [305592]={id=1283,item=174067,name="Mechagon Mechanostrider"}, -- CROW 305592:1283
    [306421]={id=1285,item=172023,name="Frostwolf Snarler"}, -- CROW 306421:1285
    [306423]={id=1286,item=174066,name="Caravan Hyena"}, -- CROW 306423:1286
    [307256]={id=1287,item=173299,name="Explorer's Jungle Hopper"}, -- CROW 307256:1287
    [307263]={id=1288,item=173297,name="Explorer's Dunetrekker"}, -- CROW 307263:1288
    [307932]={id=1289,name="Ensorcelled Everwyrm"}, -- CROW 307932:1289
    [308078]={id=1290,name="Squeakers, the Trickster"}, -- CROW 308078:1290
    [308087]={id=1291,name="Lucky Yun"}, -- CROW 308087:1291
    [308250]={id=1292,item=172022,name="Stormpike Battle Ram"}, -- CROW 308250:1292
    [308814]={id=1293,item=174872,name="Ny'alotha Allseer"}, -- CROW 308814:1293
    [312751]={id=1297,item=173887,name="Clutch of Ha-Li"}, -- CROW 312751:1297
    [312753]={id=1298,item=180581,name="Hopecrusher Gargon"}, -- CROW 312753:1298
    [312754]={id=1299,item=180948,name="Battle Gargon Vrednic"}, -- CROW 312754:1299
    [312759]={id=1302,item=180263,name="Dreamlight Runestag"}, -- CROW 312759:1302
    [312761]={id=1303,item=180721,name="Enchanted Dreamlight Runestag"}, -- CROW 312761:1303
    [312762]={id=1304,item=184167,name="Mawsworn Soulhunter"}, -- CROW 312762:1304
    [312763]={id=1305,item=183052,name="Darkwarren Hardshell"}, -- CROW 312763:1305
    [312765]={id=1307,item=180773,name="Sundancer"}, -- CROW 312765:1307
    [312767]={id=1306,item=180728,name="Swift Gloomhoof"}, -- CROW 312767:1306
    [312776]={id=1309,item=183617,name="Chittering Animite"}, -- CROW 312776:1309
    [312777]={id=1376,item=181316,name="Silvertip Dredwing"}, -- CROW 312777:1376
    [315014]={id=1311,item=174752,name="Ivory Cloud Serpent"}, -- CROW 315014:1311
    [315132]={id=1312,item=258423,name="Gargantuan Grrloc"}, -- CROW 315132:1312
    [315427]={id=1313,item=174649,name="Rajani Warserpent"}, -- CROW 315427:1313
    [315847]={id=1314,item=174641,name="Drake of the Four Winds"}, -- CROW 315847:1314
    [315987]={id=1315,item=174653,name="Mail Muncher"}, -- CROW 315987:1315
    [316275]={id=1317,item=174753,name="Waste Marauder"}, -- CROW 316275:1317
    [316276]={id=1318,item=174754,name="Wastewander Skyterror"}, -- CROW 316276:1318
    [316337]={id=1319,item=174769,name="Malevolent Drone"}, -- CROW 316337:1319
    [316339]={id=1320,item=174771,name="Shadowbarb Drone"}, -- CROW 316339:1320
    [316340]={id=1321,item=174770,name="Wicked Swarmer"}, -- CROW 316340:1321
    [316343]={id=1322,item=174861,name="Wriggling Parasite"}, -- CROW 316343:1322
    [316493]={id=1324,item=174860,name="Elusive Quickhoof"}, -- CROW 316493:1324
    [316637]={id=1326,item=174836,name="Awakened Mindborer"}, -- CROW 316637:1326
    [316722]={id=1327,item=174841,name="Ren's Stalwart Hound"}, -- CROW 316722:1327
    [316723]={id=1328,item=174840,name="Xinlao"}, -- CROW 316723:1328
    [316802]={id=1329,item=174859,name="Springfur Alpaca"}, -- CROW 316802:1329
    [317177]={id=1330,item=246698,name="Sunwarmed Furline"}, -- CROW 317177:1330
    [318051]={id=1332,item=180748,name="Silky Shimmermoth"}, -- CROW 318051:1332
    [326390]={id=1346,name="Steamscale Incinerator"}, -- CROW 326390:1346
    [327405]={id=1350,item=182081,name="Colossal Slaughterclaw"}, -- CROW 327405:1350
    [327407]={id=1351,item=184014,name="Vicious War Spider"}, -- CROW 327407:1351
    [327408]={id=1352,item=184013,name="Vicious War Spider"}, -- CROW 327408:1352
    [332243]={id=1354,item=180413,name="Shadeleaf Runestag"}, -- CROW 332243:1354
    [332244]={id=1355,item=180414,name="Wakener's Runestag"}, -- CROW 332244:1355
    [332245]={id=1356,item=180415,name="Winterborn Runestag"}, -- CROW 332245:1356
    [332246]={id=1357,item=180722,name="Enchanted Shadeleaf Runestag"}, -- CROW 332246:1357
    [332247]={id=1358,item=180723,name="Enchanted Wakener's Runestag"}, -- CROW 332247:1358
    [332248]={id=1359,item=180724,name="Enchanted Winterborn Runestag"}, -- CROW 332248:1359
    [332252]={id=1360,item=180727,name="Shimmermist Runner"}, -- CROW 332252:1360
    [332256]={id=1361,item=180729,name="Duskflutter Ardenmoth"}, -- CROW 332256:1361
    [332400]={id=1363,item=183937,name="Sinful Gladiator's Soul Eater"}, -- CROW 332400:1363
    [332455]={id=1364,item=182077,name="War-Bred Tauralus"}, -- CROW 332455:1364
    [332456]={id=1365,item=182076,name="Plaguerot Tauralus"}, -- CROW 332456:1365
    [332457]={id=1366,item=182075,name="Bonehoof Tauralus"}, -- CROW 332457:1366
    [332460]={id=1367,item=182074,name="Chosen Tauralus"}, -- CROW 332460:1367
    [332462]={id=1368,item=181822,name="Armored War-Bred Tauralus"}, -- CROW 332462:1368
    [332464]={id=1369,item=181821,name="Armored Plaguerot Tauralus"}, -- CROW 332464:1369
    [332466]={id=1370,item=181815,name="Armored Bonehoof Tauralus"}, -- CROW 332466:1370
    [332467]={id=1371,item=181820,name="Armored Chosen Tauralus"}, -- CROW 332467:1371
    [332478]={id=1372,item=182085,name="Blisterback Bloodtusk"}, -- CROW 332478:1372
    [332480]={id=1373,item=182084,name="Gorespine"}, -- CROW 332480:1373
    [332482]={id=1374,item=182083,name="Bonecleaver's Skullboar"}, -- CROW 332482:1374
    [332484]={id=1375,item=182082,name="Lurid Bloodtusk"}, -- CROW 332484:1375
    [332882]={id=1310,item=180461,name="Horrid Dredwing"}, -- CROW 332882:1310
    [332903]={id=1377,item=182596,name="Rampart Screecher"}, -- CROW 332903:1377
    [332904]={id=1378,item=185996,name="Harvester's Dredwing"}, -- CROW 332904:1378
    [332905]={id=1379,item=180582,name="Endmire Flyer"}, -- CROW 332905:1379
    [332923]={id=1382,item=182954,name="Inquisition Gargon"}, -- CROW 332923:1382
    [332927]={id=1384,item=183715,name="Sinfall Gargon"}, -- CROW 332927:1384
    [332932]={id=1385,item=180945,name="Crypt Gargon"}, -- CROW 332932:1385
    [332949]={id=1387,item=182209,name="Desire's Battle Gargon"}, -- CROW 332949:1387
    [333021]={id=1388,item=182332,name="Gravestone Battle Gargon"}, -- CROW 333021:1388
    [333023]={id=1389,item=183798,name="Battle Gargon Silessa"}, -- CROW 333023:1389
    [333027]={id=1391,item=182589,name="Loyal Gorger"}, -- CROW 333027:1391
    [334352]={id=1397,item=180731,name="Wildseed Cradle"}, -- CROW 334352:1397
    [334364]={id=1362,item=180725,name="Spinemaw Gladechewer"}, -- CROW 334364:1362
    [334365]={id=1392,item=180726,name="Pale Acidmaw"}, -- CROW 334365:1392
    [334366]={id=1393,item=180730,name="Wild Glimmerfur Prowler"}, -- CROW 334366:1393
    [334382]={id=1394,item=180761,name="Phalynx of Loyalty"}, -- CROW 334382:1394
    [334386]={id=1395,item=180762,name="Phalynx of Humility"}, -- CROW 334386:1395
    [334391]={id=1396,item=180763,name="Phalynx of Courage"}, -- CROW 334391:1396
    [334398]={id=1398,item=180764,name="Phalynx of Purity"}, -- CROW 334398:1398
    [334403]={id=1399,item=180765,name="Eternal Phalynx of Purity"}, -- CROW 334403:1399
    [334406]={id=1400,item=180766,name="Eternal Phalynx of Courage"}, -- CROW 334406:1400
    [334408]={id=1401,item=180767,name="Eternal Phalynx of Loyalty"}, -- CROW 334408:1401
    [334409]={id=1402,item=180768,name="Eternal Phalynx of Humility"}, -- CROW 334409:1402
    [334433]={id=1404,item=180772,name="Silverwind Larion"}, -- CROW 334433:1404
    [334482]={id=1405,item=192557,name="Restoration Deathwalker"}, -- CROW 334482:1405
    [336036]={id=1406,item=181819,name="Marrowfang"}, -- CROW 336036:1406
    [336038]={id=1407,item=181818,name="Callow Flayedwing"}, -- CROW 336038:1407
    [336039]={id=1408,item=181300,name="Gruesome Flayedwing"}, -- CROW 336039:1408
    [336041]={id=1409,item=182078,name="Bonesewn Fleshroc"}, -- CROW 336041:1409
    [336042]={id=1410,item=182079,name="Hulking Deathroc"}, -- CROW 336042:1410
    [336045]={id=1411,item=182080,name="Predatory Plagueroc"}, -- CROW 336045:1411
    [336064]={id=1413,item=181317,name="Dauntless Duskrunner"}, -- CROW 336064:1413
    [339588]={id=1414,item=182614,name="Sinrunner Blanchy"}, -- CROW 339588:1414
    [339632]={id=1415,item=182650,name="Arboreal Gulper"}, -- CROW 339632:1415
    [339956]={id=1416,item=186655,name="Mawsworn Charger"}, -- CROW 339956:1416
    [339957]={id=1417,item=186653,name="Hand of Hrestimorak"}, -- CROW 339957:1417
    [340068]={id=1419,item=182717,name="Sintouched Deathwalker"}, -- CROW 340068:1419
    [340503]={id=1420,item=183053,name="Umbral Scythehorn"}, -- CROW 340503:1420
    [341639]={id=1421,item=183518,name="Court Sinrunner"}, -- CROW 341639:1421
    [341766]={id=1422,item=183615,name="Warstitched Darkhound"}, -- CROW 341766:1422
    [341776]={id=1423,item=183618,name="Highwind Darkmane"}, -- CROW 341776:1423
    [341821]={id=1424,item=258428,name="Snowstorm"}, -- CROW 341821:1424
    [342334]={id=1425,item=183740,name="Gilded Prowler"}, -- CROW 342334:1425
    [342335]={id=1426,item=183741,name="Ascended Skymane"}, -- CROW 342335:1426
    [342666]={id=1428,item=183800,name="Amber Ardenmoth"}, -- CROW 342666:1428
    [342667]={id=1429,item=183801,name="Vibrant Flutterwing"}, -- CROW 342667:1429
    [342668]={id=1430,item=187666,name="Desertwing Hunter"}, -- CROW 342668:1430
    [342671]={id=1431,item=187639,name="Pale Regal Cervid"}, -- CROW 342671:1431
    [342678]={id=1433,item=187660,name="Vespoid Flutterer"}, -- CROW 342678:1433
    [342680]={id=1434,item=187676,name="Deepstar Aurelid"}, -- CROW 342680:1434
    [343550]={id=1436,item=186480,name="Battle-Hardened Aquilon"}, -- CROW 343550:1436
    [344228]={id=1437,item=184062,name="Battle-Bound Warhound"}, -- CROW 344228:1437
    [344574]={id=1438,item=184160,name="Bulbous Necroray"}, -- CROW 344574:1438
    [344575]={id=1440,item=184162,name="Pestilent Necroray"}, -- CROW 344575:1440
    [344576]={id=1439,item=184161,name="Infested Necroray"}, -- CROW 344576:1439
    [344577]={id=1441,item=184168,name="Bound Shadehound"}, -- CROW 344577:1441
    [344578]={id=1442,item=184166,name="Corridor Creeper"}, -- CROW 344578:1442
    [344659]={id=1443,item=184183,name="Voracious Gorger"}, -- CROW 344659:1443
    [346136]={id=1444,item=248090,name="Viridian Phase-Hunter"}, -- CROW 346136:1444
    [346141]={id=1445,name="Slime Serpent"}, -- CROW 346141:1445
    [346554]={id=1446,item=186637,name="Tazavesh Gearglider"}, -- CROW 346554:1446
    [346719]={id=1448,item=187669,name="Serenade"}, -- CROW 346719:1448
    [347250]={id=1449,item=186489,name="Lord of the Corpseflies"}, -- CROW 347250:1449
    [347251]={id=1450,item=186648,name="Soaring Razorwing"}, -- CROW 347251:1450
    [347255]={id=1451,item=187680,name="Vicious War Croaker"}, -- CROW 347255:1451
    [347256]={id=1452,item=187681,name="Vicious War Croaker"}, -- CROW 347256:1452
    [347536]={id=1454,item=186641,name="Tamed Mauler"}, -- CROW 347536:1454
    [347810]={id=1455,item=186644,name="Beryl Shardhide"}, -- CROW 347810:1455
    [347812]={id=1456,name="Sapphire Skyblazer"}, -- CROW 347812:1456
    [348162]={id=1458,item=258430,name="Wandering Ancient"}, -- CROW 348162:1458
    [348769]={id=1459,item=186179,name="Vicious War Gorm"}, -- CROW 348769:1459
    [348770]={id=1460,item=186178,name="Vicious War Gorm"}, -- CROW 348770:1460
    [349823]={id=1466,item=187642,name="Vicious Warstalker"}, -- CROW 349823:1466
    [349824]={id=1465,item=187644,name="Vicious Warstalker"}, -- CROW 349824:1465
    [349935]={id=1467,item=204382,name="Noble Bruffalon"}, -- CROW 349935:1467
    [349943]={id=1468,item=192766,name="Amber Skitterfly"}, -- CROW 349943:1468
    [350219]={id=1469,item=192777,name="Magmashell"}, -- CROW 350219:1469
    [350220]={id=1470,item=192778,name="Liquid Hot Magma Slug"}, -- CROW 350220:1470
    [351195]={id=1471,item=186642,name="Vengeance"}, -- CROW 351195:1471
    [351408]={id=1474,item=192792,name="Bestowed Thunderspine Packleader"}, -- CROW 351408:1474
    [352309]={id=1475,item=185973,name="Hand of Bahmethra"}, -- CROW 352309:1475
    [352441]={id=1476,item=186000,name="Wild Hunt Legsplitter"}, -- CROW 352441:1476
    [352742]={id=1477,item=186103,name="Undying Darkhound"}, -- CROW 352742:1477
    [352926]={id=1478,item=192800,name="Skyskin Hornstrider"}, -- CROW 352926:1478
    [353036]={id=1480,item=186177,name="Unchained Gladiator's Soul Eater"}, -- CROW 353036:1480
    [353263]={id=1481,item=186638,name="Cartel Master's Gearglider"}, -- CROW 353263:1481
    [353264]={id=1482,item=186639,name="Xy Trustee's Gearglider"}, -- CROW 353264:1482
    [353265]={id=1483,item=186640,name="Vandal's Gearglider"}, -- CROW 353265:1483
    [353856]={id=1484,item=186493,name="Ardenweald Wilderling"}, -- CROW 353856:1484
    [353857]={id=1485,item=186494,name="Autumnal Wilderling"}, -- CROW 353857:1485
    [353858]={id=1486,item=186495,name="Winter Wilderling"}, -- CROW 353858:1486
    [353859]={id=1487,item=186492,name="Summer Wilderling"}, -- CROW 353859:1487
    [353866]={id=1489,item=186478,name="Obsidian Gravewing"}, -- CROW 353866:1489
    [353872]={id=1490,item=186476,name="Sinfall Gravewing"}, -- CROW 353872:1490
    [353873]={id=1491,item=186477,name="Pale Gravewing"}, -- CROW 353873:1491
    [353875]={id=1492,item=186482,name="Elysian Aquilon"}, -- CROW 353875:1492
    [353877]={id=1493,item=186483,name="Forsworn Aquilon"}, -- CROW 353877:1493
    [353880]={id=1494,item=186485,name="Ascendant's Aquilon"}, -- CROW 353880:1494
    [353883]={id=1495,item=186487,name="Maldraxxian Corpsefly"}, -- CROW 353883:1495
    [353884]={id=1496,item=186488,name="Regal Corpsefly"}, -- CROW 353884:1496
    [353885]={id=1497,item=186490,name="Battlefield Swarmer"}, -- CROW 353885:1497
    [354351]={id=1500,item=186656,name="Sanctum Gloomcharger"}, -- CROW 354351:1500
    [354352]={id=1501,item=186657,name="Soulbound Gloomcharger"}, -- CROW 354352:1501
    [354353]={id=1502,item=186659,name="Fallen Charger"}, -- CROW 354353:1502
    [354354]={id=1503,item=186713,name="Hand of Nilganihmaht"}, -- CROW 354354:1503
    [354355]={id=1504,item=186654,name="Hand of Salaranga"}, -- CROW 354355:1504
    [354356]={id=1505,item=186647,name="Amber Shardhide"}, -- CROW 354356:1505
    [354357]={id=1506,item=186645,name="Crimson Shardhide"}, -- CROW 354357:1506
    [354358]={id=1507,item=186646,name="Darkmaul"}, -- CROW 354358:1507
    [354359]={id=1508,item=186649,name="Fierce Razorwing"}, -- CROW 354359:1508
    [354360]={id=1509,item=186652,name="Garnet Razorwing"}, -- CROW 354360:1509
    [354361]={id=1510,item=186651,name="Dusklight Razorwing"}, -- CROW 354361:1510
    [354362]={id=1511,item=186643,name="Maelie, the Wanderer"}, -- CROW 354362:1511
    [356488]={id=1513,item=258431,name="Sarge's Tale"}, -- CROW 356488:1513
    [356501]={id=1514,item=187183,name="Rampaging Mauler"}, -- CROW 356501:1514
    [358072]={id=1517,item=258427,name="Bound Blizzard"}, -- CROW 358072:1517
    [358319]={id=1520,item=187525,name="Soultwisted Deathwalker"}, -- CROW 358319:1520
    [359013]={id=1521,item=187595,name="Val'sharah Hippogryph"}, -- CROW 359013:1521
    [359229]={id=1522,item=187629,name="Heartlight Vombata"}, -- CROW 359229:1522
    [359230]={id=1523,item=187630,name="Curious Crystalsniffer"}, -- CROW 359230:1523
    [359231]={id=1524,item=187631,name="Darkened Vombata"}, -- CROW 359231:1524
    [359232]={id=1525,item=187632,name="Adorned Vombata"}, -- CROW 359232:1525
    [359276]={id=1529,item=187640,name="Anointed Protostag"}, -- CROW 359276:1529
    [359277]={id=1528,item=187641,name="Sundered Zerethsteed"}, -- CROW 359277:1528
    [359278]={id=1526,item=187638,name="Deathrunner"}, -- CROW 359278:1526
    [359317]={id=1531,name="Wen Lo, the River's Edge"}, -- CROW 359317:1531
    [359318]={id=1532,item=188674,name="Soaring Spelltome"}, -- CROW 359318:1532
    [359364]={id=1535,item=187663,name="Bronzewing Vespoid"}, -- CROW 359364:1535
    [359366]={id=1534,item=187665,name="Buzz"}, -- CROW 359366:1534
    [359367]={id=1533,item=187664,name="Forged Spiteflyer"}, -- CROW 359367:1533
    [359372]={id=1536,item=187667,name="Mawdapted Raptora"}, -- CROW 359372:1536
    [359373]={id=1537,item=187668,name="Raptora Swooper"}, -- CROW 359373:1537
    [359376]={id=1538,item=187670,name="Bronze Helicid"}, -- CROW 359376:1538
    [359377]={id=1539,item=187671,name="Unsuccessful Prototype Fleetpod"}, -- CROW 359377:1539
    [359378]={id=1540,item=187672,name="Scarlet Helicid"}, -- CROW 359378:1540
    [359379]={id=1549,item=187675,name="Shimmering Aurelid"}, -- CROW 359379:1549
    [359380]={id=1550,item=187674,name="Depthstalker"}, -- CROW 359380:1550
    [359381]={id=1551,item=187673,name="Cryptic Aurelid"}, -- CROW 359381:1551
    [359401]={id=1541,item=187677,name="Genesis Crawler"}, -- CROW 359401:1541
    [359402]={id=1542,item=187678,name="Tarachnid Creeper"}, -- CROW 359402:1542
    [359403]={id=1543,item=187679,name="Ineffable Skitterer"}, -- CROW 359403:1543
    [359407]={id=1544,item=187682,name="Wastewarped Deathwalker"}, -- CROW 359407:1544
    [359409]={id=1546,item=198871,name="Iskaara Trader's Ottuk"}, -- CROW 359409:1546
    [359413]={id=1547,item=187683,name="Goldplate Bufonid"}, -- CROW 359413:1547
    [359545]={id=1552,item=190771,name="Carcinized Zerethsteed"}, -- CROW 359545:1552
    [359622]={id=1553,item=201440,name="Liberated Slyvern"}, -- CROW 359622:1553
    [359843]={id=1556,item=248089,name="Tangled Dreamweaver"}, -- CROW 359843:1556
    [360954]={id=1563,item=194705,name="Highland Drake"}, -- CROW 360954:1563
    [363136]={id=1566,item=188696,name="Colossal Ebonclaw Mawrat"}, -- CROW 363136:1566
    [363178]={id=1565,item=188700,name="Colossal Umbrahide Mawrat"}, -- CROW 363178:1565
    [363297]={id=1564,item=188736,name="Colossal Soulshredder Mawrat"}, -- CROW 363297:1564
    [363613]={id=1568,name="Lightforged Ruinstrider"}, -- CROW 363613:1568
    [363701]={id=1569,item=188808,name="Patient Bufonid"}, -- CROW 363701:1569
    [363703]={id=1570,item=188809,name="Prototype Leaper"}, -- CROW 363703:1570
    [363706]={id=1571,item=188810,name="Russet Bufonid"}, -- CROW 363706:1571
    [365559]={id=1572,item=189507,name="Cosmic Gladiator's Soul Eater"}, -- CROW 365559:1572
    [366647]={id=1573,item=189978,name="Magenta Cloud Serpent"}, -- CROW 366647:1573
    [366789]={id=1574,item=190168,name="Crusty Crawler"}, -- CROW 366789:1574
    [366790]={id=1575,item=190169,name="Quawks"}, -- CROW 366790:1575
    [366791]={id=1576,item=190170,name="Jigglesworth Sr."}, -- CROW 366791:1576
    [366962]={id=1577,item=190231,name="Ash'adar, Harbinger of Dawn"}, -- CROW 366962:1577
    [367620]={id=1579,item=190539,name="Coral-Stalker Waveray"}, -- CROW 367620:1579
    [367673]={id=1580,item=190580,name="Heartbond Lupine"}, -- CROW 367673:1580
    [367676]={id=1581,item=190581,name="Nether-Gorged Greatwyrm"}, -- CROW 367676:1581
    [367826]={id=1582,item=190613,name="Savage Green Battle Turtle"}, -- CROW 367826:1582
    [367875]={id=1583,item=190636,name="Armored Siege Kodo"}, -- CROW 367875:1583
    [368105]={id=1584,item=190765,name="Colossal Plaguespew Mawrat"}, -- CROW 368105:1584
    [368126]={id=1586,item=190767,name="Armored Golden Pterrordax"}, -- CROW 368126:1586
    [368128]={id=1585,item=190766,name="Colossal Wraithbound Mawrat"}, -- CROW 368128:1585
    [368158]={id=1587,item=190768,name="Zereth Overseer"}, -- CROW 368158:1587
    [368893]={id=1588,item=204361,name="Winding Slitherdrake"}, -- CROW 368893:1588
    [368896]={id=1589,item=194034,name="Renewed Proto-Drake"}, -- CROW 368896:1589
    [368899]={id=1590,item=194549,name="Windborne Velocidrake"}, -- CROW 368899:1590
    [368901]={id=1591,item=194521,name="Cliffside Wylderdrake"}, -- CROW 368901:1591
    [369451]={id=1594,item=248088,name="Jade, Bright Foreseer"}, -- CROW 369451:1594
    [369476]={id=1596,item=191114,name="Amalgam of Rage"}, -- CROW 369476:1596
    [369480]={id=1595,item=191094,name="Cerulean Marsh Hopper"}, -- CROW 369480:1595
    [369666]={id=1597,item=191123,name="Grimhowl"}, -- CROW 369666:1597
    [370346]={id=1599,item=191290,name="Eternal Gladiator's Soul Eater"}, -- CROW 370346:1599
    [370620]={id=1600,item=191566,name="Elusive Emerald Hawkstrider"}, -- CROW 370620:1600
    [370770]={id=1602,item=258475,name="Tuskarr Shoreglider"}, -- CROW 370770:1602
    [371176]={id=1603,item=191838,name="Subterranean Magmammoth"}, -- CROW 371176:1603
    [372995]={id=1607,name="Swift Spectral Drake"}, -- CROW 372995:1607
    [373859]={id=1612,item=192601,name="Loyal Magmammoth"}, -- CROW 373859:1612
    [373967]={id=1614,item=192751,name="Stormtouched Bruffalon"}, -- CROW 373967:1614
    [374032]={id=1615,item=192761,name="Tamed Skitterfly"}, -- CROW 374032:1615
    [374034]={id=1616,item=192762,name="Azure Skitterfly"}, -- CROW 374034:1616
    [374048]={id=1617,item=192764,name="Verdant Skitterfly"}, -- CROW 374048:1617
    [374071]={id=1618,item=192765,name="Bestowed Sandskimmer"}, -- CROW 374071:1618
    [374090]={id=1619,item=192772,name="Ancient Salamanther"}, -- CROW 374090:1619
    [374097]={id=1621,item=192774,name="Coralscale Salamanther"}, -- CROW 374097:1621
    [374098]={id=1622,item=192775,name="Stormhide Salamanther"}, -- CROW 374098:1622
    [374138]={id=1623,item=192779,name="Seething Slug"}, -- CROW 374138:1623
    [374155]={id=1626,item=192784,name="Shellack"}, -- CROW 374155:1626
    [374157]={id=1627,item=192785,name="Gooey Snailemental"}, -- CROW 374157:1627
    [374162]={id=1629,item=192786,name="Scrappy Worldsnail"}, -- CROW 374162:1629
    [374172]={id=1633,item=192788,name="Bestowed Trawling Mammoth"}, -- CROW 374172:1633
    [374194]={id=1634,item=192790,name="Mossy Mammoth"}, -- CROW 374194:1634
    [374196]={id=1635,item=192791,name="Plainswalker Bearer"}, -- CROW 374196:1635
    [374204]={id=1638,item=192796,name="Explorer's Stonehide Packbeast"}, -- CROW 374204:1638
    [374247]={id=1639,item=192799,name="Lizi, Thunderspine Tramper"}, -- CROW 374247:1639
    [374275]={id=1644,item=192806,name="Raging Magmammoth"}, -- CROW 374275:1644
    [374278]={id=1645,item=192807,name="Renewed Magmammoth"}, -- CROW 374278:1645
    [376873]={id=1656,item=198870,name="Otto"}, -- CROW 376873:1656
    [376875]={id=1657,item=198872,name="Brown Scouting Ottuk"}, -- CROW 376875:1657
    [376879]={id=1658,item=198873,name="Ivory Trader's Ottuk"}, -- CROW 376879:1658
    [376880]={id=1659,item=200118,name="Yellow Scouting Ottuk"}, -- CROW 376880:1659
    [376898]={id=1651,item=211862,name="Bestowed Ottuk Vanguard"}, -- CROW 376898:1651
    [376910]={id=1653,item=201426,name="Brown War Ottuk"}, -- CROW 376910:1653
    [376912]={id=1654,item=198654,name="Otterworldly Ottuk Carrier"}, -- CROW 376912:1654
    [376913]={id=1655,item=201425,name="Yellow War Ottuk"}, -- CROW 376913:1655
    [377071]={id=1660,item=202086,name="Crimson Gladiator's Drake"}, -- CROW 377071:1660
    [381529]={id=1662,item=258477,name="Telix the Stormhorn"}, -- CROW 381529:1662
    [384963]={id=1664,item=198808,name="Guardian Vorquin"}, -- CROW 384963:1664
    [385115]={id=1668,item=198810,name="Majestic Armored Vorquin"}, -- CROW 385115:1668
    [385131]={id=1667,item=198809,name="Armored Vorquin Leystrider"}, -- CROW 385131:1667
    [385134]={id=1665,item=198811,name="Swift Armored Vorquin"}, -- CROW 385134:1665
    [385260]={id=1669,item=198822,name="Bestowed Ohuna Spotter"}, -- CROW 385260:1669
    [385262]={id=1671,item=198824,name="Duskwing Ohuna"}, -- CROW 385262:1671
    [385266]={id=1672,item=198825,name="Zenet Hatchling"}, -- CROW 385266:1672
    [385738]={id=1674,item=201454,name="Temperamental Skyclaw"}, -- CROW 385738:1674
    [386452]={id=1679,item=258476,name="Frostbrood Proto-Wyrm"}, -- CROW 386452:1679
    [387231]={id=1681,item=199412,name="Hailstorm Armoredon"}, -- CROW 387231:1681
    [394216]={id=1683,item=201702,name="Crimson Vorquin"}, -- CROW 394216:1683
    [394218]={id=1684,item=201704,name="Sapphire Vorquin"}, -- CROW 394218:1684
    [394219]={id=1685,item=201720,name="Bronze Vorquin"}, -- CROW 394219:1685
    [394220]={id=1686,item=201719,name="Obsidian Vorquin"}, -- CROW 394220:1686
    [394737]={id=1688,item=201789,name="Vicious Sabertooth"}, -- CROW 394737:1688
    [394738]={id=1689,item=201788,name="Vicious Sabertooth"}, -- CROW 394738:1689
    [395095]={id=1690,name="Whelpling"}, -- CROW 395095:1690
    [395644]={id=1545,name="Divine Kiss of Ohn'ahra"}, -- CROW 395644:1545
    [397406]={id=1692,item=206167,name="Wondrous Wavewhisker"}, -- CROW 397406:1692
    [400733]={id=1698,item=204091,name="Rocket Shredder 9001"}, -- CROW 400733:1698
    [400976]={id=1699,item=203727,name="Gleaming Moonbeast"}, -- CROW 400976:1699
    [404018]={id=1710,item=210140,name="Black-Furred Bakar"}, -- CROW 404018:1710
    [406637]={id=1725,item=204798,name="Inferno Armoredon"}, -- CROW 406637:1725
    [407555]={id=1727,item=206162,name="Tarecgosa's Visage"}, -- CROW 407555:1727
    [408313]={id=1729,item=205155,name="Big Slick in the City"}, -- CROW 408313:1729
    [408627]={id=1730,item=205197,name="Igneous Shalewing"}, -- CROW 408627:1730
    [408647]={id=1732,item=205203,name="Cobalt Shalewing"}, -- CROW 408647:1732
    [408648]={id=1733,name="Calescent Shalewing"}, -- CROW 408648:1733
    [408649]={id=1734,item=205205,name="Shadowflame Shalewing"}, -- CROW 408649:1734
    [408651]={id=1735,item=205204,name="Cataloged Shalewing"}, -- CROW 408651:1735
    [408653]={id=1736,item=205209,name="Boulder Hauler"}, -- CROW 408653:1736
    [408654]={id=1737,item=205208,name="Sandy Shalewing"}, -- CROW 408654:1737
    [408655]={id=1738,item=205207,name="Morsel Sniffer"}, -- CROW 408655:1738
    [408977]={id=1739,item=205233,name="Obsidian Gladiator's Slitherdrake"}, -- CROW 408977:1739
    [409032]={id=1741,item=205245,name="Vicious War Snail"}, -- CROW 409032:1741
    [409034]={id=1740,item=205246,name="Vicious War Snail"}, -- CROW 409034:1740
    [411565]={id=1742,item=206027,name="Felcrystal Scorpion"}, -- CROW 411565:1742
    [412088]={id=1744,item=206156,name="Grotto Netherwing Drake"}, -- CROW 412088:1744
    [413825]={id=1772,item=206566,name="Scarlet Pterrordax"}, -- CROW 413825:1772
    [413827]={id=1773,item=206567,name="Harbor Gryphon"}, -- CROW 413827:1773
    [413922]={id=1774,item=206585,name="Valiance"}, -- CROW 413922:1774
    [414316]={id=1776,item=206673,name="White War Wolf"}, -- CROW 414316:1776
    [414323]={id=1777,item=206674,name="Ravenous Black Gryphon"}, -- CROW 414323:1777
    [414324]={id=1778,item=206675,name="Gold-Toed Albatross"}, -- CROW 414324:1778
    [414326]={id=1779,item=206676,name="Felstorm Dragon"}, -- CROW 414326:1779
    [414327]={id=1781,item=206678,name="Sulfur Hound"}, -- CROW 414327:1781
    [414328]={id=1782,item=206679,name="Perfected Juggernaut"}, -- CROW 414328:1782
    [414334]={id=1783,item=206680,name="Scourgebound Vanquisher"}, -- CROW 414334:1783
    [414986]={id=1784,item=206976,name="Royal Swarmer"}, -- CROW 414986:1784
    [417245]={id=1785,item=207821,name="Ancestral Clefthoof"}, -- CROW 417245:1785
    [417888]={id=1792,item=258479,name="Algarian Stormrider"}, -- CROW 417888:1792
    [418078]={id=1794,item=208152,name="Pattie"}, -- CROW 418078:1794
    [418286]={id=1795,name="Auspicious Arborwyrm"}, -- CROW 418286:1795
    [419345]={id=1799,item=208598,name="Eve's Ghastly Rider"}, -- CROW 419345:1799
    [419567]={id=1797,item=258425,name="Ginormous Grrloc"}, -- CROW 419567:1797
    [420097]={id=1798,item=208572,name="Azure Worldchiller"}, -- CROW 420097:1798
    [422486]={id=1801,item=209060,name="Verdant Armoredon"}, -- CROW 422486:1801
    [423871]={id=1808,item=209947,name="Blossoming Dreamstag"}, -- CROW 423871:1808
    [423873]={id=1809,item=209949,name="Suntouched Dreamstag"}, -- CROW 423873:1809
    [423877]={id=1810,item=209950,name="Rekindled Dreamstag"}, -- CROW 423877:1810
    [423891]={id=1811,item=209951,name="Lunar Dreamstag"}, -- CROW 423891:1811
    [424009]={id=1812,item=210008,name="Runebound Firelord"}, -- CROW 424009:1812
    [424082]={id=1813,item=210022,name="Mimiron's Jumpjets"}, -- CROW 424082:1813
    [424474]={id=1814,item=210060,name="Shadow Dusk Dreamsaber"}, -- CROW 424474:1814
    [424476]={id=1815,item=210059,name="Winter Night Dreamsaber"}, -- CROW 424476:1815
    [424479]={id=1816,item=210058,name="Evening Sun Dreamsaber"}, -- CROW 424479:1816
    [424482]={id=1817,item=210057,name="Morning Flourish Dreamsaber"}, -- CROW 424482:1817
    [424484]={id=1818,item=210061,name="Anu'relos, Flame's Guidance"}, -- CROW 424484:1818
    [424534]={id=1819,item=210070,name="Vicious Moonbeast"}, -- CROW 424534:1819
    [424535]={id=1820,item=210069,name="Vicious Moonbeast"}, -- CROW 424535:1820
    [424539]={id=1822,item=210077,name="Draconic Gladiator's Drake"}, -- CROW 424539:1822
    [424601]={id=1824,item=210141,name="Brown-Furred Spiky Bakar"}, -- CROW 424601:1824
    [424607]={id=1825,item=210142,name="Taivan"}, -- CROW 424607:1825
    [425338]={id=1830,item=210412,name="Flourishing Whimsydrake"}, -- CROW 425338:1830
    [425416]={id=1831,item=210345,name="Verdant Gladiator's Slitherdrake"}, -- CROW 425416:1831
    [426955]={id=1833,item=210769,name="Springtide Dreamtalon"}, -- CROW 426955:1833
    [427041]={id=1834,item=210774,name="Ochre Dreamtalon"}, -- CROW 427041:1834
    [427043]={id=1835,item=210775,name="Snowfluff Dreamtalon"}, -- CROW 427043:1835
    [427222]={id=1837,item=210831,name="Delugen"}, -- CROW 427222:1837
    [427224]={id=1838,item=210833,name="Talont"}, -- CROW 427224:1838
    [427226]={id=1839,item=210945,name="Stargrazer"}, -- CROW 427226:1839
    [427435]={id=1841,item=210919,name="Crimson Glimmerfur"}, -- CROW 427435:1841
    [427546]={id=1938,item=210946,name="Mammyth"}, -- CROW 427546:1938
    [427549]={id=1939,item=210948,name="Imagiwing"}, -- CROW 427549:1939
    [427724]={id=1940,item=210969,name="Salatrancer"}, -- CROW 427724:1940
    [427777]={id=1941,item=210973,name="Heartseeker Mana Ray"}, -- CROW 427777:1941
    [428005]={id=1942,item=211074,name="Jeweled Copper Scarab"}, -- CROW 428005:1942
    [428013]={id=1943,item=229348,name="Incognitro, the Indecipherable Felcycle"}, -- CROW 428013:1943
    [428060]={id=1944,item=211084,name="Golden Regal Scarab"}, -- CROW 428060:1944
    [428062]={id=1945,item=211085,name="Jeweled Sapphire Scarab"}, -- CROW 428062:1945
    [428065]={id=1946,item=211086,name="Jeweled Jade Scarab"}, -- CROW 428065:1946
    [428067]={id=1947,item=211087,name="Hateforged Blazecycle"}, -- CROW 428067:1947
    [428068]={id=1948,item=211089,name="Voidfire Deathcycle"}, -- CROW 428068:1948
    [430225]={id=1949,item=211873,name="Gilnean Prowler"}, -- CROW 430225:1949
    [431357]={id=1956,item=212227,name="Fur-endship Fox"}, -- CROW 431357:1956
    [431359]={id=1957,item=212228,name="Soaring Sky Fox"}, -- CROW 431359:1957
    [431360]={id=1958,item=212229,name="Twilight Sky Prowler"}, -- CROW 431360:1958
    [431992]={id=1959,item=212522,name="Compass Rose"}, -- CROW 431992:1959
    [432455]={id=2023,item=212599,name="Noble Flying Carpet"}, -- CROW 432455:2023
    [432558]={id=2035,item=212630,name="Majestic Azure Peafowl"}, -- CROW 432558:2035
    [432562]={id=2036,item=212631,name="Brilliant Sunburst Peafowl"}, -- CROW 432562:2036
    [432610]={id=2038,item=212645,name="Clayscale Hornstrider"}, -- CROW 432610:2038
    [433281]={id=2039,item=212920,name="Savage Blue Battle Turtle"}, -- CROW 433281:2039
    [434462]={id=2055,item=213438,name="Infinite Armoredon"}, -- CROW 434462:2055
    [434470]={id=2056,item=213439,name="Vicious Dreamtalon"}, -- CROW 434470:2056
    [434477]={id=2057,item=213440,name="Vicious Dreamtalon"}, -- CROW 434477:2057
    [435044]={id=2060,item=213576,name="Golden Discus"}, -- CROW 435044:2060
    [435082]={id=2063,item=213584,name="Mogu Hazeblazer"}, -- CROW 435082:2063
    [435084]={id=2064,item=213582,name="Sky Surfer"}, -- CROW 435084:2064
    [435103]={id=2068,item=213598,name="Dashing Windsteed"}, -- CROW 435103:2068
    [435107]={id=2067,item=213597,name="Forest Windsteed"}, -- CROW 435107:2067
    [435108]={id=2065,item=213596,name="Daystorm Windsteed"}, -- CROW 435108:2065
    [435109]={id=2069,item=213595,name="Feathered Windsurfer"}, -- CROW 435109:2069
    [435115]={id=2070,item=213601,name="Guardian Quilen"}, -- CROW 435115:2070
    [435118]={id=2071,item=213600,name="Marble Quilen"}, -- CROW 435118:2071
    [435123]={id=2072,item=213602,name="Gilded Riding Crane"}, -- CROW 435123:2072
    [435124]={id=2076,item=213607,name="Luxurious Riding Crane"}, -- CROW 435124:2076
    [435125]={id=2077,item=213604,name="Tropical Riding Crane"}, -- CROW 435125:2077
    [435126]={id=2075,item=213606,name="Silver Riding Crane"}, -- CROW 435126:2075
    [435127]={id=2074,item=213605,name="Rose Riding Crane"}, -- CROW 435127:2074
    [435128]={id=2073,item=213603,name="Pale Riding Crane"}, -- CROW 435128:2073
    [435131]={id=2078,item=213608,name="Snowy Riding Goat"}, -- CROW 435131:2078
    [435133]={id=2080,item=213609,name="Little Red Riding Goat"}, -- CROW 435133:2080
    [435145]={id=2081,item=213623,name="Bloody Skyscreamer"}, -- CROW 435145:2081
    [435146]={id=2083,item=213622,name="Night Pterrorwing"}, -- CROW 435146:2083
    [435147]={id=2084,item=213621,name="Jade Pterrordax"}, -- CROW 435147:2084
    [435149]={id=2085,item=213624,name="Cobalt Juggernaut"}, -- CROW 435149:2085
    [435150]={id=2086,item=213625,name="Fel Iron Juggernaut"}, -- CROW 435150:2086
    [435153]={id=2087,item=213626,name="Purple Shado-Pan Riding Tiger"}, -- CROW 435153:2087
    [435160]={id=2088,item=213628,name="Riverwalker Mushan"}, -- CROW 435160:2088
    [435161]={id=2089,item=213627,name="Palehide Mushan Beast"}, -- CROW 435161:2089
    [437162]={id=2090,item=233240,name="Polly Roger"}, -- CROW 437162:2090
    [439138]={id=2091,item=217340,name="Voyaging Wilderling"}, -- CROW 439138:2091
    [440444]={id=2114,item=217612,name="Zovaal's Soul Eater"}, -- CROW 440444:2114
    [441324]={id=2116,item=217985,name="Remembered Golden Gryphon"}, -- CROW 441324:2116
    [441325]={id=2117,item=217987,name="Remembered Wind Rider"}, -- CROW 441325:2117
    [441794]={id=2118,item=218111,name="Amber Pterrordax"}, -- CROW 441794:2118
    [442358]={id=2119,item=221765,name="Stonevault Mechsuit"}, -- CROW 442358:2119
    [443660]={id=2140,item=219450,name="Charming Courier"}, -- CROW 443660:2140
    [446017]={id=2142,item=220766,name="August Phoenix"}, -- CROW 446017:2142
    [446022]={id=2143,item=220768,name="Astral Emperor's Serpent"}, -- CROW 446022:2143
    [446052]={id=2144,item=219391,name="Delver's Dirigible"}, -- CROW 446052:2144
    [446352]={id=2145,item=221270,name="Kickin' Kezan Waveshredder"}, -- CROW 446352:2145
    [447057]={id=2148,item=221753,name="Smoldering Cinderbee"}, -- CROW 447057:2148
    [447151]={id=2165,item=223153,name="Soaring Meaderbee"}, -- CROW 447151:2165
    [447160]={id=2167,item=223158,name="Raging Cinderbee"}, -- CROW 447160:2167
    [447173]={id=2161,item=222988,name="Elder Glowmite"}, -- CROW 447173:2161
    [447176]={id=2162,item=222989,name="Cyan Glowmite"}, -- CROW 447176:2162
    [447185]={id=2177,item=223264,name="Aquamarine Swarmite"}, -- CROW 447185:2177
    [447189]={id=2178,item=223265,name="Nesting Swarmite"}, -- CROW 447189:2178
    [447190]={id=2180,item=223266,name="Shadowed Swarmite"}, -- CROW 447190:2180
    [447195]={id=2181,item=223267,name="Swarmite Skyhunter"}, -- CROW 447195:2181
    [447213]={id=2176,item=223270,name="Alunira"}, -- CROW 447213:2176
    [447405]={id=2150,item=221813,name="Vicious Skyflayer"}, -- CROW 447405:2150
    [447413]={id=2152,item=221814,name="Pearlescent Goblin Wave Shredder"}, -- CROW 447413:2152
    [447957]={id=2184,item=223274,name="Ferocious Jawcrawler"}, -- CROW 447957:2184
    [448186]={id=2158,item=221967,name="Crowd Pummeler 2-30"}, -- CROW 448186:2158
    [448188]={id=2159,item=223269,name="Machine Defense Unit 1-11"}, -- CROW 448188:2159
    [448680]={id=2171,item=223276,name="Widow's Undercrawler"}, -- CROW 448680:2171
    [448685]={id=2172,item=223278,name="Heritage Undercrawler"}, -- CROW 448685:2172
    [448689]={id=2174,item=223279,name="Royal Court Undercrawler"}, -- CROW 448689:2174
    [448845]={id=2186,item=223282,name="Blue Old God Fish Mount"}, -- CROW 448845:2186
    [448849]={id=2187,item=223284,name="The Watcher in the Waves"}, -- CROW 448849:2187
    [448850]={id=2188,item=223286,name="Kah, Legend of the Deep"}, -- CROW 448850:2188
    [448851]={id=2189,item=223285,name="Underlight Corrupted Behemoth"}, -- CROW 448851:2189
    [448934]={id=2190,item=223313,name="Shadow of Doubt"}, -- CROW 448934:2190
    [448939]={id=2191,item=223314,name="Shackled Shadow"}, -- CROW 448939:2191
    [448941]={id=2192,item=223315,name="Beledar's Spawn"}, -- CROW 448941:2192
    [448978]={id=2193,item=223317,name="Vermillion Imperial Lynx"}, -- CROW 448978:2193
    [448979]={id=2194,item=223318,name="Dauntless Imperial Lynx"}, -- CROW 448979:2194
    [449126]={id=2198,item=223449,name="Kor'kron Warsaber"}, -- CROW 449126:2198
    [449132]={id=2199,item=223459,name="Blackrock Warsaber"}, -- CROW 449132:2199
    [449133]={id=2200,item=223460,name="[PH] Nightsaber Horde Mount White"}, -- CROW 449133:2200
    [449140]={id=2201,item=223469,name="Sentinel War Wolf"}, -- CROW 449140:2201
    [449141]={id=2202,item=223470,name="[PH] Alliance Wolf Mount"}, -- CROW 449141:2202
    [449142]={id=2203,item=223471,name="Kaldorei War Wolf"}, -- CROW 449142:2203
    [449258]={id=2205,item=223501,name="Ol' Mole Rufus"}, -- CROW 449258:2205
    [449264]={id=2204,item=225548,name="Wick"}, -- CROW 449264:2204
    [449269]={id=2209,item=223505,name="Crimson Mudnose"}, -- CROW 449269:2209
    [449325]={id=2211,item=223511,name="Vicious Skyflayer"}, -- CROW 449325:2211
    [449415]={id=2214,item=223572,name="Slatestone Ramolith"}, -- CROW 449415:2214
    [449418]={id=2213,item=223571,name="Shale Ramolith"}, -- CROW 449418:2213
    [449466]={id=2218,item=223586,name="Forged Gladiator's Fel Bat"}, -- CROW 449466:2218
    [451486]={id=2219,item=224147,name="Sureki Skyrazor"}, -- CROW 451486:2219
    [451487]={id=2220,item=224148,name="Retrained Skyrazor"}, -- CROW 451487:2220
    [451489]={id=2222,item=224150,name="Siesbarg"}, -- CROW 451489:2222
    [451491]={id=2223,item=224151,name="Ascendant Skyrazor"}, -- CROW 451491:2223
    [452643]={id=2224,item=224398,name="Frayfeather Hippogryph"}, -- CROW 452643:2224
    [452645]={id=2225,item=224399,name="Amani Hunting Bear"}, -- CROW 452645:2225
    [452779]={id=2230,item=224415,name="Ivory Goliathus"}, -- CROW 452779:2230
    [453255]={id=2232,item=224574,name="Savage Ebony Battle Turtle"}, -- CROW 453255:2232
    [453785]={id=2233,name="Earthen Ordinant's Ramolith"}, -- CROW 453785:2233
    [454682]={id=2235,item=225250,name="Startouched Furline"}, -- CROW 454682:2235
    [457485]={id=2237,name="Grizzly Hills Packmaster"}, -- CROW 457485:2237
    [457650]={id=2238,item=226040,name="Plunderlord's Golden Crocolisk"}, -- CROW 457650:2238
    [457654]={id=2239,item=226041,name="Keg Leg's Radiant Crocolisk"}, -- CROW 457654:2239
    [457656]={id=2240,item=226042,name="Plunderlord's Midnight Crocolisk"}, -- CROW 457656:2240
    [457659]={id=2241,item=226044,name="Plunderlord's Weathered Crocolisk"}, -- CROW 457659:2241
    [458335]={id=2244,item=226357,name="Diamond Mechsuit"}, -- CROW 458335:2244
    [459193]={id=2249,item=226506,name="Hand of Reshkigaal"}, -- CROW 459193:2249
    [459784]={id=2255,item=227362,name="Golden Ashes of Al'ar"}, -- CROW 459784:2255
    [463025]={id=2259,item=228751,name="Gigantic Grrloc"}, -- CROW 463025:2259
    [463133]={id=2261,item=228760,name="Coldflame Tempest"}, -- CROW 463133:2261
    [464443]={id=2262,item=229128,name="Harmonious Salutations Bear"}, -- CROW 464443:2262
    [465235]={id=2265,item=229418,name="Trader's Gilded Brutosaur"}, -- CROW 465235:2265
    [465999]={id=2272,item=229935,name="Crimson Armored Growler"}, -- CROW 465999:2272
    [466000]={id=2276,item=229924,name="Darkfuse Chompactor"}, -- CROW 466000:2276
    [466001]={id=2274,item=229937,name="Blackwater Bonecrusher"}, -- CROW 466001:2274
    [466002]={id=2277,item=229936,name="Violet Armored Growler"}, -- CROW 466002:2277
    [466011]={id=2278,item=229940,name="Flarendo the Furious"}, -- CROW 466011:2278
    [466012]={id=2279,item=229945,name="Thunderdrum Misfire"}, -- CROW 466012:2279
    [466013]={id=2284,item=229946,name="Ochre Delivery Rocket"}, -- CROW 466013:2284
    [466014]={id=2281,item=229943,name="Steamwheedle Supplier"}, -- CROW 466014:2281
    [466016]={id=2280,item=229944,name="The Topskimmer Special"}, -- CROW 466016:2280
    [466017]={id=2283,item=229941,name="Innovation Investigator"}, -- CROW 466017:2283
    [466018]={id=2287,item=229950,name="Darkfuse Demolisher"}, -- CROW 466018:2287
    [466019]={id=2286,item=229948,name="Blackwater Shredder Deluxe Mk 2"}, -- CROW 466019:2286
    [466020]={id=2288,item=229949,name="Personalized Goblin S.C.R.A.P.per"}, -- CROW 466020:2288
    [466021]={id=2303,item=229947,name="Violet Goblin Shredder"}, -- CROW 466021:2303
    [466022]={id=2289,item=229951,name="Venture Co-ordinator"}, -- CROW 466022:2289
    [466023]={id=2290,item=229952,name="Asset Advocator"}, -- CROW 466023:2290
    [466024]={id=2295,item=229957,name="Bilgewater Bombardier"}, -- CROW 466024:2295
    [466025]={id=2292,item=229954,name="Margin Manipulator"}, -- CROW 466025:2292
    [466026]={id=2291,item=229953,name="Salvaged Goblin Gazillionaire's Flying Machine"}, -- CROW 466026:2291
    [466027]={id=2293,item=229955,name="Darkfuse Spy-Eye"}, -- CROW 466027:2293
    [466028]={id=2294,item=229956,name="Mean Green Flying Machine"}, -- CROW 466028:2294
    [466133]={id=2296,item=229974,name="Delver's Gob-Trotter"}, -- CROW 466133:2296
    [466144]={id=2298,item=229987,name="Prized Gladiator's Fel Bat"}, -- CROW 466144:2298
    [466145]={id=2299,item=229988,name="Vicious Electro Eel"}, -- CROW 466145:2299
    [466146]={id=2300,item=229989,name="Vicious Electro Eel"}, -- CROW 466146:2300
    [466423]={id=2301,name="Unstable Rocket"}, -- CROW 466423:2301
    [466464]={id=2302,name="Unstable Rocket"}, -- CROW 466464:2302
    [466811]={id=2304,item=230184,name="Chaos-Forged Gryphon"}, -- CROW 466811:2304
    [466812]={id=2305,item=230185,name="Chaos-Forged Hippogryph"}, -- CROW 466812:2305
    [466838]={id=2307,item=230200,name="Chaos-Forged Dreadwing"}, -- CROW 466838:2307
    [466845]={id=2308,item=230201,name="Chaos-Forged Wind Rider"}, -- CROW 466845:2308
    [468068]={id=2313,item=231173,name="Junkmaestro's Magnetomech"}, -- CROW 468068:2313
    [468205]={id=2315,item=231297,name="Timbered Sky Snake"}, -- CROW 468205:2315
    [468353]={id=2317,item=231374,name="Enchanted Spellweave Carpet"}, -- CROW 468353:2317
    [471538]={id=2321,item=232624,name="Timely Buzzbee"}, -- CROW 471538:2321
    [471562]={id=2322,item=232639,name="Thrayir, Eyes of the Siren"}, -- CROW 471562:2322
    [471696]={id=2324,item=233241,name="Hooktalon"}, -- CROW 471696:2324
    [472157]={id=2326,item=232617,name="Astral Gladiator's Fel Bat"}, -- CROW 472157:2326
    [472253]={id=2327,item=232901,name="Lunar Launcher"}, -- CROW 472253:2327
    [472479]={id=2328,item=232926,name="Love Witch's Sweeper"}, -- CROW 472479:2328
    [472487]={id=2329,item=233023,name="Silvermoon Sweeper"}, -- CROW 472487:2329
    [472488]={id=2330,item=233020,name="Twilight Witch's Sweeper"}, -- CROW 472488:2330
    [472489]={id=2331,item=233019,name="Sky Witch's Sweeper"}, -- CROW 472489:2331
    [472752]={id=2332,item=232991,name="The Breaker's Song"}, -- CROW 472752:2332
    [473137]={id=2333,item=233058,name="Soweezi's Vintage Waveshredder"}, -- CROW 473137:2333
    [473188]={id=2334,item=233064,name="Bronze Goblin Waveshredder"}, -- CROW 473188:2334
    [473472]={id=2339,item=235515,name="Jani's Trashpile"}, -- CROW 473472:2339
    [473739]={id=2342,item=233282,name="Meeksi Rufflefur"}, -- CROW 473739:2342
    [473741]={id=2343,item=233283,name="Meeksi Softpaw"}, -- CROW 473741:2343
    [473743]={id=2344,item=233284,name="Meeksi Rollingpaw"}, -- CROW 473743:2344
    [473744]={id=2345,item=233285,name="Meeksi Teatuft"}, -- CROW 473744:2345
    [473745]={id=2346,item=233286,name="Meeksi Brewthief"}, -- CROW 473745:2346
    [473861]={id=2347,item=233354,name="Savage Alabaster Battle Turtle"}, -- CROW 473861:2347
    [474086]={id=2469,item=233489,name="Prismatic Snapdragon"}, -- CROW 474086:2469
    [1214920]={id=2470,item=234716,name="Nightfall Skyreaver"}, -- CROW 1214920:2470
    [1214940]={id=2471,item=234721,name="Ur'zul Fleshripper"}, -- CROW 1214940:2471
    [1214946]={id=2473,item=234730,name="Broodling of Sinestra"}, -- CROW 1214946:2473
    [1214974]={id=2474,item=234740,name="Copper-Maned Quilen"}, -- CROW 1214974:2474
    [1216422]={id=2476,item=235286,name="Sha-Warped Cloud Serpent"}, -- CROW 1216422:2476
    [1216430]={id=2477,item=235287,name="Sha-Warped Riding Tiger"}, -- CROW 1216430:2477
    [1216542]={id=2478,item=235344,name="Blazing Royal Fire Hawk"}, -- CROW 1216542:2478
    [1217235]={id=2480,item=235549,name="Crimson Shreddertank"}, -- CROW 1217235:2480
    [1217340]={id=2481,item=235554,name="Lost Mare of the Maddening Faire"}, -- CROW 1217340:2481
    [1217341]={id=2482,item=235555,name="Lively Darkmoon Charger"}, -- CROW 1217341:2482
    [1217342]={id=2483,item=235556,name="Violet Darkmoon Charger"}, -- CROW 1217342:2483
    [1217343]={id=2484,item=235557,name="Snowy Darkmoon Charger"}, -- CROW 1217343:2484
    [1217760]={id=2487,item=235626,name="The Big G"}, -- CROW 1217760:2487
    [1217965]={id=2488,item=235646,name="Shimmermist Free Runner"}, -- CROW 1217965:2488
    [1217994]={id=2489,item=235650,name="Pearlescent Butterfly"}, -- CROW 1217994:2489
    [1218012]={id=2491,item=235657,name="Ruby Butterfly"}, -- CROW 1218012:2491
    [1218013]={id=2492,item=235658,name="Spring Butterfly"}, -- CROW 1218013:2492
    [1218014]={id=2494,item=235659,name="Night Court Courier"}, -- CROW 1218014:2494
    [1218069]={id=2495,item=235662,name="Emerald Snail"}, -- CROW 1218069:2495
    [1218229]={id=2496,item=235700,name="Void-Scarred Gryphon"}, -- CROW 1218229:2496
    [1218305]={id=2497,item=235705,name="Void-Forged Stallion"}, -- CROW 1218305:2497
    [1218306]={id=2498,item=235706,name="Void-Scarred Pack Mother"}, -- CROW 1218306:2498
    [1218307]={id=2499,item=235707,name="Void-Scarred Windrider"}, -- CROW 1218307:2499
    [1218314]={id=2500,item=235709,name="Ny'alothan Shadow Worm"}, -- CROW 1218314:2500
    [1218316]={id=2501,item=235711,name="Corruption of the Aspects"}, -- CROW 1218316:2501
    [1218317]={id=2502,item=235712,name="Void-Crystal Panther"}, -- CROW 1218317:2502
    [1219705]={id=2504,item=236415,name="Spotted Black Riding Goat"}, -- CROW 1219705:2504
    [1221132]={id=2505,item=242713,name="Resplendent K'arroc"}, -- CROW 1221132:2505
    [1221155]={id=2507,item=236960,name="Prototype A.S.M.R."}, -- CROW 1221155:2507
    [1221694]={id=2508,item=237141,name="Enterprising Shreddertank"}, -- CROW 1221694:2508
    [1223187]={id=2510,item=237484,name="Terror of the Wastes"}, -- CROW 1223187:2510
    [1223191]={id=2511,item=237485,name="Terror of the Night"}, -- CROW 1223191:2511
    [1224048]={id=2512,item=238051,name="Delver's Mana-Skimmer"}, -- CROW 1224048:2512
    [1226144]={id=2518,item=238739,name="Chrono Corsair"}, -- CROW 1226144:2518
    [1226421]={id=2519,item=238829,name="Radiant Imperial Lynx"}, -- CROW 1226421:2519
    [1226511]={id=2520,item=238897,name="Spring Harvesthog"}, -- CROW 1226511:2520
    [1226531]={id=2521,item=238900,name="Enchanted Woodland Wanderer"}, -- CROW 1226531:2521
    [1226532]={id=2522,item=238901,name="Winter Harvesthog"}, -- CROW 1226532:2522
    [1226533]={id=2523,item=238902,name="Autumn Harvesthog"}, -- CROW 1226533:2523
    [1226740]={id=2524,item=238941,name="Coldflame Cormaera"}, -- CROW 1226740:2524
    [1226760]={id=2525,item=238943,name="Prophet's Great Raven"}, -- CROW 1226760:2525
    [1226851]={id=2526,item=238966,name="Felborn Cormaera"}, -- CROW 1226851:2526
    [1226855]={id=2527,item=238967,name="Molten Cormaera"}, -- CROW 1226855:2527
    [1226856]={id=2528,item=238968,name="Lavaborn Cormaera"}, -- CROW 1226856:2528
    [1226983]={id=2529,item=238994,name="Archmage's Great Raven"}, -- CROW 1226983:2529
    [1227076]={id=2531,item=239020,name="Tyrannotort"}, -- CROW 1227076:2531
    [1227192]={id=2532,item=239076,name="Herald of Sa'bak"}, -- CROW 1227192:2532
    [1228865]={id=2535,item=239563,name="Void-Scarred Lynx"}, -- CROW 1228865:2535
    [1229276]={id=2542,item=239665,name="Bloodhunter Fel Bat"}, -- CROW 1229276:2542
    [1229283]={id=2544,item=239667,name="Ashplague Fel Bat"}, -- CROW 1229283:2544
    [1229288]={id=2546,item=239687,name="Wretched Fel Bat"}, -- CROW 1229288:2546
    [1233511]={id=2549,item=242714,name="Umbral K'arroc"}, -- CROW 1233511:2549
    [1233516]={id=2550,item=242715,name="K'arroc Swiftwing"}, -- CROW 1233516:2550
    [1233518]={id=2552,item=242717,name="Lavender K'arroc"}, -- CROW 1233518:2552
    [1233542]={id=2555,item=242728,name="The Bone Freezer"}, -- CROW 1233542:2555
    [1233546]={id=2556,item=242729,name="Ruby Void Creeper"}, -- CROW 1233546:2556
    [1233547]={id=2557,item=242730,name="Acidic Void Creeper"}, -- CROW 1233547:2557
    [1233559]={id=2560,item=242733,name="Blue Barry"}, -- CROW 1233559:2560
    [1233561]={id=2561,item=242734,name="Curious Slateback"}, -- CROW 1233561:2561
    [1233925]={id=2566,item=242795,name="Lana'thel's Crimson Cascade"}, -- CROW 1233925:2566
    [1234303]={id=2567,item=243019,name="Voidwing Dragonhawk"}, -- CROW 1234303:2567
    [1234305]={id=2568,item=243020,name="Lightwing Dragonhawk"}, -- CROW 1234305:2568
    [1234573]={id=2569,item=243061,name="Unbound Star-Eater"}, -- CROW 1234573:2569
    [1234820]={id=2570,item=243157,name="Vicious Void Creeper"}, -- CROW 1234820:2570
    [1234821]={id=2571,item=243159,name="Vicious Void Creeper"}, -- CROW 1234821:2571
    [1234859]={id=2572,item=243593,name="Banshee's Chilling Charger"}, -- CROW 1234859:2572
    [1234971]={id=2573,item=243194,name="Grandiose Grrloc"}, -- CROW 1234971:2573
    [1235513]={id=2574,item=250721,name="Snowy Highmountain Eagle"}, -- CROW 1235513:2574
    [1235756]={id=2575,item=243572,name="Grandmaster's Prophetic Board"}, -- CROW 1235756:2575
    [1235763]={id=2576,item=243590,name="Grandmaster's Deep Board"}, -- CROW 1235763:2576
    [1235803]={id=2577,item=243591,name="Grandmaster's Royal Board"}, -- CROW 1235803:2577
    [1235806]={id=2578,item=243592,name="Grandmaster's Smokey Board"}, -- CROW 1235806:2578
    [1235817]={id=2579,item=243594,name="Forsaken's Grotesque Charger"}, -- CROW 1235817:2579
    [1235819]={id=2580,item=243596,name="Wailing Banshee's Charger"}, -- CROW 1235819:2580
    [1235820]={id=2581,item=243597,name="Faith-Cursed Courser"}, -- CROW 1235820:2581
    [1236262]={id=2582,name="Shaohao's Sage Serpent"}, -- CROW 1236262:2582
    [1237631]={id=2586,item=245695,name="Moonlit Nightsaber"}, -- CROW 1237631:2586
    [1237703]={id=2587,item=245694,name="Ivory Savagemane"}, -- CROW 1237703:2587
    [1238729]={id=2593,item=250423,name="Slag Basilisk"}, -- CROW 1238729:2593
    [1238827]={id=2595,name="Swift Spectral Dragonhawk"}, -- CROW 1238827:2595
    [1239138]={id=2598,item=245610,name="Voidlight Surger"}, -- CROW 1239138:2598
    [1240003]={id=2600,item=245936,name="Unarmored Deathtusk Felboar"}, -- CROW 1240003:2600
    [1240632]={id=2601,item=246067,name="Pearlescent Krolusk"}, -- CROW 1240632:2601
    [1241070]={id=2602,item=246159,name="Translocated Gorger"}, -- CROW 1241070:2602
    [1241076]={id=2603,item=246160,name="Sthaarbs's Last Lunch"}, -- CROW 1241076:2603
    [1241263]={id=2604,item=246237,name="OC91 Chariot"}, -- CROW 1241263:2604
    [1241429]={id=2605,item=246264,name="Inarius' Charger"}, -- CROW 1241429:2605
    [1242272]={id=2606,item=246445,name="Royal Voidwing"}, -- CROW 1242272:2606
    [1242904]={id=2607,item=246590,name="Ashes of Belo'ren"}, -- CROW 1242904:2607
    [1243003]={id=2608,item=246594,name="Light-Forged Mechsuit"}, -- CROW 1243003:2608
    [1243582]={id=2611,item=246731,name="Dusk Grimlynx"}, -- CROW 1243582:2611
    [1243589]={id=2612,item=246732,name="Void-Forged Overseer"}, -- CROW 1243589:2612
    [1243593]={id=2614,item=246734,name="Fierce Grimlynx"}, -- CROW 1243593:2614
    [1243597]={id=2615,item=246735,name="Rootstalker Grimlynx"}, -- CROW 1243597:2615
    [1243598]={id=2616,item=246736,name="Ivory Grimlynx"}, -- CROW 1243598:2616
    [1244247]={id=2618,item=246917,name="Thunder-Ridged Elekk"}, -- CROW 1244247:2618
    [1244259]={id=2619,item=246919,name="Cinder-Seared Elekk"}, -- CROW 1244259:2619
    [1244260]={id=2620,item=246920,name="Void-Razed Elekk"}, -- CROW 1244260:2620
    [1244261]={id=2621,item=246921,name="Legion-Forged Elekk"}, -- CROW 1244261:2621
    [1245197]={id=2622,item=247720,name="The Headless Horseman's Chilling Charger"}, -- CROW 1245197:2622
    [1245198]={id=2623,item=247721,name="The Headless Horseman's Ghoulish Charger"}, -- CROW 1245198:2623
    [1245202]={id=2624,item=247722,name="The Headless Horseman's Burning Charger"}, -- CROW 1245202:2624
    [1245205]={id=2625,item=247723,name="The Headless Horseman's Hallowed Charger"}, -- CROW 1245205:2625
    [1245357]={id=2626,item=247791,name="Adorned Northeron Gryphon"}, -- CROW 1245357:2626
    [1245358]={id=2627,item=247792,name="High Shaman's Aerie Gryphon"}, -- CROW 1245358:2627
    [1245359]={id=2628,item=247793,name="Cinder-Plumed Highland Gryphon"}, -- CROW 1245359:2628
    [1245361]={id=2629,item=247794,name="Emberwing Sky Guide"}, -- CROW 1245361:2629
    [1245370]={id=2630,item=247795,name="Ornery Breezestrider"}, -- CROW 1245370:2630
    [1245517]={id=2631,item=247822,name="Scarlet Void Flyer"}, -- CROW 1245517:2631
    [1245604]={id=2632,item=247848,name="Astral Aurochs"}, -- CROW 1245604:2632
    [1246781]={id=2633,item=248248,name="Azure Void Flyer"}, -- CROW 1246781:2633
    [1247422]={id=2634,item=248681,name="Scorching Valor"}, -- CROW 1247422:2634
    [1247662]={id=2640,item=248761,name="Brewfest Bomber"}, -- CROW 1247662:2640
    [1248309]={id=2645,item=248994,name="Kalu'ak Crest-Horn"}, -- CROW 1248309:2645
    [1250285]={id=2649,item=250105,name="Whaletested Crest-Horn"}, -- CROW 1250285:2649
    [1250287]={id=2650,item=250106,name="Floestrider Crest-Horn"}, -- CROW 1250287:2650
    [1250288]={id=2651,item=250108,name="Cragstepper Crest-Horn"}, -- CROW 1250288:2651
    [1250481]={id=2652,item=250191,name="Bilebound Ur'zul"}, -- CROW 1250481:2652
    [1250482]={id=2653,item=250192,name="Ghastly Ur'zul"}, -- CROW 1250482:2653
    [1250578]={id=2655,item=250240,name="Phase-Lost Slateback"}, -- CROW 1250578:2655
    [1250879]={id=2660,item=250424,name="Leystone Basilisk"}, -- CROW 1250879:2660
    [1250880]={id=2661,item=250425,name="Felslate Basilisk"}, -- CROW 1250880:2661
    [1250881]={id=2662,item=250426,name="Aquamarine Basilisk"}, -- CROW 1250881:2662
    [1250882]={id=2663,item=250428,name="Illidari Dreadstalker"}, -- CROW 1250882:2663
    [1250884]={id=2664,item=250427,name="Illidari Blightstalker"}, -- CROW 1250884:2664
    [1250886]={id=2665,item=250429,name="Highland Elderhorn"}, -- CROW 1250886:2665
    [1251255]={id=2666,item=250723,name="Treetop Highmountain Eagle"}, -- CROW 1251255:2666
    [1251265]={id=2670,item=250728,name="Arcberry Manasaber"}, -- CROW 1251265:2670
    [1251279]={id=2671,item=250745,name="Fel-Scarred Mana Ray"}, -- CROW 1251279:2671
    [1251281]={id=2672,item=250746,name="Bloodtooth Mana Ray"}, -- CROW 1251281:2672
    [1251283]={id=2673,item=250747,name="Albino Mana Ray"}, -- CROW 1251283:2673
    [1251284]={id=2674,item=250748,name="Luminous Mana Ray"}, -- CROW 1251284:2674
    [1251295]={id=2675,item=250751,name="Twilight Courser"}, -- CROW 1251295:2675
    [1251297]={id=2676,item=250752,name="Golden Sunrunner"}, -- CROW 1251297:2676
    [1251298]={id=2677,item=250756,name="Turquoise Courser"}, -- CROW 1251298:2677
    [1251300]={id=2678,item=250757,name="Gloomdark Nightmare"}, -- CROW 1251300:2678
    [1251305]={id=2679,item=250761,name="Bonesteed of Triumph"}, -- CROW 1251305:2679
    [1251307]={id=2681,item=250760,name="Bonesteed of Bloodshed"}, -- CROW 1251307:2681
    [1251309]={id=2682,item=250759,name="Bonesteed of Plague"}, -- CROW 1251309:2682
    [1251311]={id=2683,item=250758,name="Bonesteed of Oblivion"}, -- CROW 1251311:2683
    [1251396]={id=2686,item=250802,name="Longhorned Sable Talbuk"}, -- CROW 1251396:2686
    [1251397]={id=2688,item=250803,name="Garnet Ruinstrider"}, -- CROW 1251397:2688
    [1251398]={id=2689,item=250804,name="Longhorned Bleakhoof Talbuk"}, -- CROW 1251398:2689
    [1251399]={id=2690,item=250805,name="Longhorned Argussian Talbuk"}, -- CROW 1251399:2690
    [1251400]={id=2691,item=250806,name="Longhorned Beryl Talbuk"}, -- CROW 1251400:2691
    [1251433]={id=2693,item=250782,name="Amani Sunfeather"}, -- CROW 1251433:2693
    [1251630]={id=2694,item=250889,name="Amani Windcaller"}, -- CROW 1251630:2694
    [1251680]={id=2696,item=250926,name="Highlands Gobbler"}, -- CROW 1251680:2696
    [1251685]={id=2697,item=250927,name="Quirky Turkey"}, -- CROW 1251685:2697
    [1251689]={id=2698,item=250928,name="Aubergine Warturkey"}, -- CROW 1251689:2698
    [1251690]={id=2699,item=250929,name="Prized Turkey"}, -- CROW 1251690:2699
    [1251697]={id=2700,item=250930,name="Frostfall Groveglider"}, -- CROW 1251697:2700
    [1251762]={id=2701,item=250971,name="Cindertuft Groveglider"}, -- CROW 1251762:2701
    [1251764]={id=2702,item=250972,name="Gloombough Groveglider"}, -- CROW 1251764:2702
    [1251765]={id=2703,item=250973,name="Blossombranch Groveglider"}, -- CROW 1251765:2703
    [1253129]={id=2705,item=251796,name="Chestnut Courser"}, -- CROW 1253129:2705
    [1253130]={id=2706,item=251795,name="Brimstone Courser"}, -- CROW 1253130:2706
    [1253924]={id=2707,item=252011,name="Brilliant Petalwing"}, -- CROW 1253924:2707
    [1253927]={id=2708,item=252012,name="Vibrant Petalwing"}, -- CROW 1253927:2708
    [1253929]={id=2710,item=252014,name="Cerulean Sporeglider"}, -- CROW 1253929:2710
    [1253938]={id=2713,item=252017,name="Ruddy Sporeglider"}, -- CROW 1253938:2713
    [1255159]={id=2717,item=252679,name="Mechanical Prototype Panther MK-0"}, -- CROW 1255159:2717
    [1255179]={id=2718,item=252681,name="Steel Prototype Panther MK-0"}, -- CROW 1255179:2718
    [1255246]={id=2719,item=252950,name="Starspark Netherdrake"}, -- CROW 1255246:2719
    [1255264]={id=2720,item=252954,name="Felscorned Vilebrood Vanquisher"}, -- CROW 1255264:2720
    [1255431]={id=2721,item=253013,name="Slayer's Felscorned Shrieker"}, -- CROW 1255431:2721
    [1255456]={id=2723,item=253025,name="Felscorned Wolfhawk"}, -- CROW 1255456:2723
    [1255463]={id=2724,item=253026,name="Archmage's Felscorned Disc"}, -- CROW 1255463:2724
    [1255467]={id=2725,item=253027,name="Felscorned Grandmaster's Companion"}, -- CROW 1255467:2725
    [1255471]={id=2726,item=253028,name="Felscorned Highlord's Charger"}, -- CROW 1255471:2726
    [1255475]={id=2727,item=253029,name="High Priest's Felscorned Seeker"}, -- CROW 1255475:2727
    [1255477]={id=2728,item=253030,name="Shadowblade's Felscorned Omen"}, -- CROW 1255477:2728
    [1255478]={id=2729,item=253031,name="Farseer's Felscorned Tempest"}, -- CROW 1255478:2729
    [1255480]={id=2730,item=253032,name="Felscorned Netherlord's Dreadsteed"}, -- CROW 1255480:2730
    [1255482]={id=2731,item=253033,name="Felscorned War Wyrm"}, -- CROW 1255482:2731
    [1256677]={id=2732,item=253573,name="Cobalt Phase-Hunter"}, -- CROW 1256677:2732
    [1257058]={id=2733,item=262620,name="Calamitous Carrion"}, -- CROW 1257058:2733
    [1257081]={id=2734,item=262621,name="Convalescent Carrion"}, -- CROW 1257081:2734
    [1258573]={id=2742,item=254735,name="Thunderhoof Celestial"}, -- CROW 1258573:2742
    [1258574]={id=2743,item=254736,name="Stormgilded Celestial"}, -- CROW 1258574:2743
    [1260354]={id=2747,item=256423,name="Untainted Grove Crawler"}, -- CROW 1260354:2747
    [1260356]={id=2749,item=256424,name="Echo of Aln'sharan"}, -- CROW 1260356:2749
    [1261155]={id=2751,item=257085,name="Augmented Stormray"}, -- CROW 1261155:2751
    [1261291]={id=2753,item=257142,name="Fiery Dragonhawk"}, -- CROW 1261291:2753
    [1261293]={id=2754,item=257143,name="Peridot Dragonhawk"}, -- CROW 1261293:2754
    [1261296]={id=2755,item=257144,name="Umbral Dragonhawk"}, -- CROW 1261296:2755
    [1261298]={id=2756,item=257145,name="Crimson Dragonhawk"}, -- CROW 1261298:2756
    [1261302]={id=2758,item=257147,name="Cobalt Dragonhawk"}, -- CROW 1261302:2758
    [1261316]={id=2760,item=257152,name="Amani Sharptalon"}, -- CROW 1261316:2760
    [1261322]={id=2761,item=257154,name="Crimson Silvermoon Hawkstrider"}, -- CROW 1261322:2761
    [1261323]={id=2762,item=257156,name="Cerulean Hawkstrider"}, -- CROW 1261323:2762
    [1261332]={id=2764,item=257176,name="Duskbrute Harrower"}, -- CROW 1261332:2764
    [1261334]={id=2767,item=257180,name="Contained Stormarion Defender"}, -- CROW 1261334:2767
    [1261336]={id=2769,item=257191,name="Preyseeker's Hubris"}, -- CROW 1261336:2769
    [1261337]={id=2770,item=257192,name="Preyseeker's Wrath"}, -- CROW 1261337:2770
    [1261338]={id=2771,item=257193,name="Preyseeker's Nightmare"}, -- CROW 1261338:2771
    [1261348]={id=2772,item=257197,name="Blessed Amani Burrower"}, -- CROW 1261348:2772
    [1261349]={id=2773,item=257199,name="Giganto Manis"}, -- CROW 1261349:2773
    [1261351]={id=2775,item=257200,name="Witherbark Pango"}, -- CROW 1261351:2775
    [1261357]={id=2776,item=257219,name="Amani Blessed Bear"}, -- CROW 1261357:2776
    [1261360]={id=2778,item=257223,name="Ancestral War Bear"}, -- CROW 1261360:2778
    [1261362]={id=2779,item=257225,name="Witherbark Warbear Mother"}, -- CROW 1261362:2779
    [1261369]={id=2781,item=257232,name="Amani Hex Bear"}, -- CROW 1261369:2781
    [1261391]={id=2785,item=257240,name="Relinquished Scarlet Charger"}, -- CROW 1261391:2785
    [1261576]={id=2786,item=257444,name="Hexed Vilefeather Eagle"}, -- CROW 1261576:2786
    [1261579]={id=2789,item=257445,name="Ravenous Shredclaw"}, -- CROW 1261579:2789
    [1261583]={id=2790,item=257446,name="Insatiable Shredclaw"}, -- CROW 1261583:2790
    [1261584]={id=2791,item=257447,name="Prowling Shredclaw"}, -- CROW 1261584:2791
    [1261585]={id=2792,item=257448,name="Frenzied Shredclaw"}, -- CROW 1261585:2792
    [1261629]={id=2793,item=257502,name="Vicious Snaplizard"}, -- CROW 1261629:2793
    [1261648]={id=2794,item=257504,name="Vicious Snaplizard"}, -- CROW 1261648:2794
    [1261668]={id=2795,item=257511,name="Bronze Wilderling"}, -- CROW 1261668:2795
    [1261671]={id=2796,item=257513,name="Bronze Aquilon"}, -- CROW 1261671:2796
    [1261677]={id=2797,item=257514,name="Bronze Corpsefly"}, -- CROW 1261677:2797
    [1261681]={id=2798,item=257516,name="Bronze Gravewing"}, -- CROW 1261681:2798
    [1262840]={id=2801,item=260228,name="Galactic Gladiator's Goredrake"}, -- CROW 1262840:2801
    [1262886]={id=2802,item=258188,name="Geargrinder Mk. 11"}, -- CROW 1262886:2802
    [1263369]={id=2803,item=258488,name="Skypaw Glimmerfur"}, -- CROW 1263369:2803
    [1263387]={id=2804,item=258515,name="Crimson Lupine"}, -- CROW 1263387:2804
    [1263635]={id=2805,item=262914,name="Spectral Hawkstrider"}, -- CROW 1263635:2805
    [1264184]={id=2806,item=258884,name="Spawn of Vyranoth"}, -- CROW 1264184:2806
    [1264621]={id=2807,item=259227,name="Brawlin' Bruno"}, -- CROW 1264621:2807
    [1264643]={id=2808,item=259238,name="Ballistic Bronco"}, -- CROW 1264643:2808
    [1264988]={id=2815,item=259463,name="Snowpaw Glimmerfur Prowler"}, -- CROW 1264988:2815
    [1265784]={id=2817,item=260231,name="Lucent Hawkstrider"}, -- CROW 1265784:2817
    [1265785]={id=2818,item=260233,name="Emerald Hawkstrider"}, -- CROW 1265785:2818
    [1266211]={id=2821,item=275302,name="Venomous Gladiator's Goredrake"}, -- CROW 1266211:2821
    [1266248]={id=2823,item=260409,name="Savage Crimson Battle Turtle"}, -- CROW 1266248:2823
    [1266579]={id=2825,item=260580,name="Cloudborn Razorwing"}, -- CROW 1266579:2825
    [1266700]={id=2827,item=260635,name="Sanguine Harrower"}, -- CROW 1266700:2827
    [1266702]={id=2828,item=260696,name="Voidbound Stormray"}, -- CROW 1266702:2828
    [1266703]={id=2829,item=260697,name="Lab-Grown Stormray"}, -- CROW 1266703:2829
    [1266980]={id=2831,item=260887,name="Tenebrous Harrower"}, -- CROW 1266980:2831
    [1266982]={id=2832,item=269659,name="The Sire's Palanquin"}, -- CROW 1266982:2832
    [1266993]={id=2833,item=260893,name="Arboreal Pseudoshell"}, -- CROW 1266993:2833
    [1266997]={id=2834,item=260894,name="Cabbage Pseudoshell"}, -- CROW 1266997:2834
    [1267002]={id=2835,item=260895,name="Lavender Pseudoshell"}, -- CROW 1267002:2835
    [1267004]={id=2836,item=260896,name="Accented Pseudoshell"}, -- CROW 1267004:2836
    [1267077]={id=2837,item=262344,name="Scarlet Lady"}, -- CROW 1267077:2837
    [1268809]={id=2838,item=262438,name="Fantastical Goblin Waveshredder"}, -- CROW 1268809:2838
    [1268919]={id=2839,item=262496,name="Delver's Arcane Golem"}, -- CROW 1268919:2839
    [1268924]={id=2840,item=262500,name="Silvermoon's Arcane Defender"}, -- CROW 1268924:2840
    [1268926]={id=2841,item=262502,name="Elven Arcane Guardian"}, -- CROW 1268926:2841
    [1268949]={id=2842,item=263222,name="Arcanovoid Construct"}, -- CROW 1268949:2842
    [1269181]={id=2843,item=262661,name="Ghastropod"}, -- CROW 1269181:2843
    [1269273]={id=2845,item=262705,name="Vicious Snapvine"}, -- CROW 1269273:2845
    [1269277]={id=2846,item=262706,name="Ferocious Snapvine"}, -- CROW 1269277:2846
    [1269279]={id=2847,item=262707,name="Blooded Snapvine"}, -- CROW 1269279:2847
    [1269280]={id=2848,item=262708,name="Savage Snapvine"}, -- CROW 1269280:2848
    [1269556]={id=2849,item=262909,name="Hypo-Speed X6000"}, -- CROW 1269556:2849
    [1270520]={id=2850,item=263449,name="Fluffy Comfy Flying Quilt"}, -- CROW 1270520:2850
    [1270521]={id=2851,item=263450,name="Gruffy Comfy Flying Quilt"}, -- CROW 1270521:2851
    [1270522]={id=2852,item=263451,name="Comfy Bel'ameth Flying Quilt"}, -- CROW 1270522:2852
    [1270523]={id=2853,item=263452,name="Comfy Silvermoon Flying Quilt"}, -- CROW 1270523:2853
    [1270673]={id=2912,item=263579,name="Vivacious Chloroceros"}, -- CROW 1270673:2912
    [1270675]={id=2913,item=263580,name="Vivid Chloroceros"}, -- CROW 1270675:2913
    [1271549]={id=2914,item=264273,name="Fel Spirehawk"}, -- CROW 1271549:2914
    [1271698]={id=2915,item=264348,name="Unbound Manawyrm"}, -- CROW 1271698:2915
    [1276650]={id=2917,item=265656,name="Anu'shalla, Shadow's Guidance"}, -- CROW 1276650:2917
    [1279352]={id=2922,item=267078,name="Stoneforged Sentinel"}, -- CROW 1279352:2922
    [1282268]={id=2926,item=268360,name="Gilnean Iron Charger"}, -- CROW 1282268:2926
    [1282274]={id=2927,item=268362,name="Ambermill Traveler's Rouncey"}, -- CROW 1282274:2927
    [1282275]={id=2928,item=268363,name="Pyrewood Rebel's Rouncey"}, -- CROW 1282275:2928
    [1282276]={id=2929,item=268364,name="Gilneas Loyalist's Rouncey"}, -- CROW 1282276:2929
    [1282450]={id=2930,item=268472,name="Blossomback Arboon"}, -- CROW 1282450:2930
    [1282453]={id=2931,item=268474,name="Amberback Arboon"}, -- CROW 1282453:2931
    [1282471]={id=2933,item=268481,name="Magister's Spell Bee"}, -- CROW 1282471:2933
    [1282936]={id=2935,item=268578,name="Void-Touched Hawkstrider"}, -- CROW 1282936:2935
    [1283837]={id=2937,item=268833,name="Zothwing Darkseeker"}, -- CROW 1283837:2937
    [1283838]={id=2938,item=268834,name="Zothwing Deepseeker"}, -- CROW 1283838:2938
    [1283906]={id=2939,item=268878,name="[PH] Giant Eagle Sunwalker Mount Blue"}, -- CROW 1283906:2939
    [1283908]={id=2940,item=268877,name="Dusk-Painted Sun Roc"}, -- CROW 1283908:2940
    [1283910]={id=2941,item=268876,name="Flame-Painted Sun Roc"}, -- CROW 1283910:2941
    [1283911]={id=2942,item=268875,name="[PH] Giant Eagle Sunwalker Mount White"}, -- CROW 1283911:2942
    [1284640]={id=2948,item=269009,name="Golden Ashened Cataclysm"}, -- CROW 1284640:2948
    [1284679]={id=2949,item=269012,name="Sha-Warped Riding Wolf"}, -- CROW 1284679:2949
    [1284973]={id=2950,item=269240,name="Luminous Sporeglider"}, -- CROW 1284973:2950
    [1285897]={id=2951,item=269640,name="Sha-Warped Owl"}, -- CROW 1285897:2951
    [1286606]={id=2961,item=269828,name="Void-Corrupted Hex Eagle"}, -- CROW 1286606:2961
    [1287357]={id=2964,item=270041,name="Void-Touched Snapdragon"}, -- CROW 1287357:2964
    [1287359]={id=2965,item=270058,name="Void-Corrupted Lynx"}, -- CROW 1287359:2965
    [1291315]={id=2972,item=272920,name="Spring Panda"}, -- CROW 1291315:2972
    [1292102]={id=2973,item=273317,name="Blackwater X-TREME Firework Rocket"}, -- CROW 1292102:2973
    [1292342]={id=2974,item=273650,name="Green Rocket Mount [PH]"}, -- CROW 1292342:2974
    [1292344]={id=2975,item=273651,name="Bilgewater X-TREME Firework Rocket"}, -- CROW 1292344:2975
    [1292345]={id=2976,item=273652,name="Pink Rocket Mount [PH]"}, -- CROW 1292345:2976
    [1292356]={id=2977,item=273655,name="Sunflare Driftmoth"}, -- CROW 1292356:2977
    [1292668]={id=2980,item=273838,name="Spirit of Tok'jara"}, -- CROW 1292668:2980
    [1293028]={id=2981,item=274037,name="Tuskarr Hermit Crab"}, -- CROW 1293028:2981
    [1293456]={id=2984,item=274260,name="Rabbit'ath"}, -- CROW 1293456:2984
    [1294648]={id=2988,item=274649,name="Voidmancer's Starcarver"}, -- CROW 1294648:2988
    [1294663]={id=2990,item=274650,name="Netherforged Nullframe"}, -- CROW 1294663:2990
    [1294677]={id=2992,name="[PH] Horse with Hat"}, -- CROW 1294677:2992
    [1294767]={id=2994,item=274681,name="Badlands Buzzard"}, -- CROW 1294767:2994
    [1295958]={id=2999,name="Swift Spectral Eagle"}, -- CROW 1295958:2999
    [1296315]={id=3000,item=275255,name="Shadowbound Storybook"}, -- CROW 1296315:3000
    [1296670]={id=3002,item=275433,name="Vicious Lightbloom Boar"}, -- CROW 1296670:3002
    [1296672]={id=3003,item=275432,name="Vicious Lightbloom Boar"}, -- CROW 1296672:3003
    [1296724]={id=3004,item=275551,name="Autumnal Witchwick's Rider"}, -- CROW 1296724:3004
    [1296731]={id=3005,item=275440,name="Cerulean Deathwalker"}, -- CROW 1296731:3005
    [1296734]={id=3006,item=275442,name="Amethyst Mechsuit"}, -- CROW 1296734:3006
    [1296756]={id=3007,item=275444,name="Blue-Chip Shreddertank"}, -- CROW 1296756:3007
    [1296758]={id=3008,item=275445,name="Profit-Green Shreddertank"}, -- CROW 1296758:3008
    [1296759]={id=3010,item=275446,name="High-Yield Shreddertank"}, -- CROW 1296759:3010
    [1296760]={id=3009,item=275447,name="Speculative Shreddertank"}, -- CROW 1296760:3009
    [1296985]={id=3014,item=275570,name="Mossy Witchwick's Rider"}, -- CROW 1296985:3014
    [1296986]={id=3015,item=275571,name="Moonlit Witchwick's Rider"}, -- CROW 1296986:3015
    [1296987]={id=3016,item=275572,name="Scarlet Witchwick's Rider"}, -- CROW 1296987:3016
    [1296988]={id=3017,item=275573,name="Blushing Witchwick's Rider"}, -- CROW 1296988:3017
    [1296989]={id=3018,item=275574,name="Carmine Witchwick's Rider"}, -- CROW 1296989:3018
    [1297216]={id=3019,item=275653,name="Sea-Dwelling Isle Serpent"}, -- CROW 1297216:3019
    [1297217]={id=3020,item=275654,name="Caustic Venomfang"}, -- CROW 1297217:3020
    [1297220]={id=3021,item=275652,name="Crimson Venomfang"}, -- CROW 1297220:3021
    [1297224]={id=3023,item=275656,name="Auriferous Venomfang"}, -- CROW 1297224:3023
    [1297404]={id=3029,item=275657,name="Apophic Soul Crusher"}, -- CROW 1297404:3029
    [1297405]={id=3030,item=275658,name="Primeval Skyfriend"}, -- CROW 1297405:3030
    [1297407]={id=3031,item=275659,name="Hexflame Reaver"}, -- CROW 1297407:3031
    [1297408]={id=3032,item=275660,name="Preyhunter's Fury"}, -- CROW 1297408:3032
    [1297427]={id=3033,item=275664,name="Tortured Gorger"}, -- CROW 1297427:3033
    [1297808]={id=3034,item=275756,name="Living Heartsbane Cauldron"}, -- CROW 1297808:3034
    [1298439]={id=3036,item=275464,name="Sun Festival's Painted Roc"}, -- CROW 1298439:3036
    [1298808]={id=3043,item=276162,name="Corroded Soul Crusher"}, -- CROW 1298808:3043
    [1299156]={id=3044,item=276245,name="Shadow Spirehawk"}, -- CROW 1299156:3044
    [1299961]={id=3051,item=276549,name="Topaz Skyfang"}, -- CROW 1299961:3051
    [1299963]={id=3054,item=276551,name="Violet-Backed Skyfang"}, -- CROW 1299963:3054
    [1299965]={id=3053,item=276553,name="Emerald Skyfang"}, -- CROW 1299965:3053
    [1300776]={id=3058,item=276804,name="The Writhing Brood"}, -- CROW 1300776:3058
    [1300777]={id=3062,item=276801,name="Venomous Coiler"}, -- CROW 1300777:3062
    [1300778]={id=3060,item=276802,name="Indigo Coiled Horror"}, -- CROW 1300778:3060
    [1300779]={id=3061,item=276803,name="Ruby Writhe"}, -- CROW 1300779:3061
    [1301070]={id=3063,item=276881,name="Breath of Blight"}, -- CROW 1301070:3063
    [1301074]={id=3064,item=276882,name="Breath of Ruin"}, -- CROW 1301074:3064
    [1301331]={id=3066,item=276926,name="Corrupted Swarmer"}, -- CROW 1301331:3066
    [1301775]={id=3069,item=277192,name="Umbral Ashes"}, -- CROW 1301775:3069
    [1301817]={id=3070,item=277261,name="Whoofle Bramblewing"}, -- CROW 1301817:3070
    [1305204]={id=3102,item=278573,name="Crested Ember Leafmimic"}, -- CROW 1305204:3102
    [1305206]={id=3103,item=278574,name="Crested Aqua Leafmimic"}, -- CROW 1305206:3103
    [1305207]={id=3104,item=278575,name="Crested Verdant Leafmimic"}, -- CROW 1305207:3104
    [1305209]={id=3105,item=278576,name="Crested Violet Leafmimic"}, -- CROW 1305209:3105
    [1305612]={id=3106,item=278743,name="Giant Grrloc"}, -- CROW 1305612:3106
    [1309109]={id=3107,item=280519,name="Cerulean Prideclaw"}, -- CROW 1309109:3107
    [1309110]={id=3108,item=280520,name="[PH] Purple Cat Mount"}, -- CROW 1309110:3108
    [1309112]={id=3109,item=280521,name="[PH] Brown Cat Mount"}, -- CROW 1309112:3109
    [1309114]={id=3110,item=280522,name="[PH] White Blue Cat Mount"}, -- CROW 1309114:3110
    [1309340]={id=3119,item=280581,name="Wintry Witchwick's Rider"}, -- CROW 1309340:3119
    [1309376]={id=3125,item=280599,name="Veteran Adventurer's Loyal Companion"}, -- CROW 1309376:3125
    [1311627]={id=3133,item=281526,name="Black Malice"}, -- CROW 1311627:3133
    [1313280]={id=3134,item=282271,name="Stone-Carved Crusher"}, -- CROW 1313280:3134
    [1313284]={id=3135,item=282272,name="Autumn Dream Jumper"}, -- CROW 1313284:3135
    [1313363]={id=3136,item=282278,name="Shadowpaw Wood Watcher"}, -- CROW 1313363:3136
    [1313788]={id=3137,item=282414,name="Sporebearer Fungal Strider"}, -- CROW 1313788:3137
    [1314165]={id=3138,item=282646,name="Hot Motocross Bunmover 4000"}, -- CROW 1314165:3138
    [1314166]={id=3139,item=282647,name="Hot Motocross Bunmover 4200"}, -- CROW 1314166:3139
    [1314168]={id=3141,item=282648,name="Hot Motocross Bunmover 4400"}, -- CROW 1314168:3141
    [1314169]={id=3142,item=282649,name="Hot Motocross Bunmover 4600"}, -- CROW 1314169:3142
    [1314189]={id=3143,item=282657,name="Ashen Dreadglider"}, -- CROW 1314189:3143
    [1314715]={id=3144,item=283363,name="Loa-Blessed Wayfarer"}, -- CROW 1314715:3144
    [1320798]={id=3161,item=286632,name="Attuned Ancient Stegodon"}, -- CROW 1320798:3161
    [1320801]={id=3162,item=286633,name="Crackling Ancient Stegodon"}, -- CROW 1320801:3162
    [1320802]={id=3163,item=286634,name="Rumbling Jungle Stegodon"}, -- CROW 1320802:3163
    [1320803]={id=3164,item=286635,name="Thundering Primal Stegodon"}, -- CROW 1320803:3164
    [1321944]={id=3172,item=287092,name="Winterrrgl's Pine-Powered Candy Cane Contraption"}, -- CROW 1321944:3172
    [1323203]={id=3175,item=287513,name="Markeet of the Infinite"}, -- CROW 1323203:3175
    [1325226]={id=3176,item=288214,name="Reanimated Skeletal Raptor"}, -- CROW 1325226:3176
}
Data.paths = {
    {ref="4:81",spell=458,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4885,item=5656,points={{70,65.2,51.4}},costs={{"g",10000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:81:458:vendor
    {ref="4:108",spell=458,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=43694,item=5656,points={{84,77,67.8}},costs={{"g",10000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:108:458:vendor
    {ref="4:183",spell=458,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=384,item=5656,points={{37,84,65.4}},costs={{"g",10000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:183:458:vendor
    {ref="4:206",spell=458,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=1460,item=5656,points={{56,9.2,56.6}},costs={{"g",10000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:206:458:vendor
    {ref="4:107",spell=470,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=43694,item=2411,points={{84,77,67.8}},costs={{"g",10000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:107:470:vendor
    {ref="4:205",spell=470,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=1460,item=2411,points={{56,9.2,56.6}},costs={{"g",10000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:205:470:vendor
    {ref="4:83",spell=472,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4885,item=2414,points={{70,65.2,51.4}},costs={{"g",10000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:83:472:vendor
    {ref="4:110",spell=472,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=43694,item=2414,points={{84,77,67.8}},costs={{"g",10000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:110:472:vendor
    {ref="4:185",spell=472,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=384,item=2414,points={{37,84,65.4}},costs={{"g",10000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:185:472:vendor
    {ref="4:208",spell=472,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=1460,item=2414,points={{56,9.2,56.6}},costs={{"g",10000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:208:472:vendor
    {ref="4:31",spell=580,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=3362,item=1132,points={{85,61.6,35.6}},costs={{"g",10000}},reps={{76,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:31:580:vendor
    {ref="2:92",spell=3363,kind="fishing_source",scope="solo_scope_not_yet_individually_verified",rewardItem=260916,maps={2405},egg=268730,group="nether",detail="Fish eligible Voidstorm waters for Nether-Warped Egg; no fixed catch rate. Seven-day incubation is calendar time.",exp=12}, -- PROW 2:92:3363:fishing_source
    {ref="4:718",spell=3363,kind="fishing_source",scope="solo_scope_not_yet_individually_verified",rewardItem=260916,maps={2405},egg=268730,group="nether",detail="Fish eligible Voidstorm waters for Nether-Warped Egg; no fixed catch rate. Seven-day incubation is calendar time."}, -- PROW 4:718:3363:fishing_source
    {ref="2:60",spell=5784,kind="class_unlock",scope="solo_scope_not_yet_individually_verified",requiredClass=9,minLevel=10}, -- PROW 2:60:5784:class_unlock
    {ref="4:82",spell=6648,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4885,item=5655,points={{70,65.2,51.4}},costs={{"g",10000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:82:6648:vendor
    {ref="4:109",spell=6648,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=43694,item=5655,points={{84,77,67.8}},costs={{"g",10000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:109:6648:vendor
    {ref="4:184",spell=6648,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=384,item=5655,points={{37,84,65.4}},costs={{"g",10000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:184:6648:vendor
    {ref="4:207",spell=6648,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=1460,item=5655,points={{56,9.2,56.6}},costs={{"g",10000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:207:6648:vendor
    {ref="4:27",spell=6653,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=3362,item=5665,points={{85,61.6,35.6}},costs={{"g",10000}},reps={{76,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:27:6653:vendor
    {ref="4:26",spell=6654,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=3362,item=5668,points={{85,61.6,35.6}},costs={{"g",10000}},reps={{76,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:26:6654:vendor
    {ref="4:172",spell=6777,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=1261,item=5864,points={{27,70.6,48.9}},costs={{"g",10000}},reps={{47,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:172:6777:vendor
    {ref="4:173",spell=6898,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=1261,item=5873,points={{27,70.6,48.9}},costs={{"g",10000}},reps={{47,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:173:6898:vendor
    {ref="4:171",spell=6899,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=1261,item=5872,points={{27,70.6,48.9}},costs={{"g",10000}},reps={{47,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:171:6899:vendor
    {ref="4:10",spell=8394,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4730,item=8631,points={{89,42.6,32.8}},costs={{"g",10000}},reps={{69,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:10:8394:vendor
    {ref="4:73",spell=8395,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=7952,item=8588,points={{1,55.2,75.6}},costs={{"g",10000}},reps={{530,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:73:8395:vendor
    {ref="4:7",spell=10789,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4730,item=8632,points={{89,42.6,32.8}},costs={{"g",10000}},reps={{69,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:7:10789:vendor
    {ref="4:9",spell=10793,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4730,item=8629,points={{89,42.6,32.8}},costs={{"g",10000}},reps={{69,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:9:10793:vendor
    {ref="4:77",spell=10796,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=7952,item=8591,points={{1,55.2,75.6}},costs={{"g",10000}},reps={{530,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:77:10796:vendor
    {ref="4:78",spell=10799,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=7952,item=8592,points={{1,55.2,75.6}},costs={{"g",10000}},reps={{530,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:78:10799:vendor
    {ref="4:164",spell=10873,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=7955,item=8563,points={{27,56.2,46.3}},costs={{"g",10000}},reps={{54,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:164:10873:vendor
    {ref="4:162",spell=10969,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=7955,item=8595,points={{27,56.2,46.3}},costs={{"g",10000}},reps={{54,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:162:10969:vendor
    {ref="2:59",spell=13819,kind="class_unlock",scope="solo_scope_not_yet_individually_verified",requiredClass=2,minLevel=10,races={1,3}}, -- PROW 2:59:13819:class_unlock
    {ref="4:163",spell=17453,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=7955,item=13321,points={{27,56.2,46.3}},costs={{"g",10000}},reps={{54,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:163:17453:vendor
    {ref="4:165",spell=17454,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=7955,item=13322,points={{27,56.2,46.3}},costs={{"g",10000}},reps={{54,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:165:17454:vendor
    {ref="4:203",spell=17462,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4731,item=13331,points={{18,61.8,51.8}},costs={{"g",10000}},reps={{68,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:203:17462:vendor
    {ref="4:198",spell=17463,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4731,item=13332,points={{18,61.8,51.8}},costs={{"g",10000}},reps={{68,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:198:17463:vendor
    {ref="4:199",spell=17464,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4731,item=13333,points={{18,61.8,51.8}},costs={{"g",10000}},reps={{68,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:199:17464:vendor
    {ref="4:200",spell=17465,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4731,item=13334,points={{18,61.8,51.8}},costs={{"g",100000}},reps={{68,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:200:17465:vendor
    {ref="4:87",spell=18989,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=3685,item=15277,points={{7,47.6,58}},costs={{"g",10000}},reps={{81,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:87:18989:vendor
    {ref="4:88",spell=18990,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=3685,item=15290,points={{7,47.6,58}},costs={{"g",10000}},reps={{81,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:88:18990:vendor
    {ref="4:126",spell=22717,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=12783,item=29468,points={{84,76.2,65.6}},costs={{"i",137642,15}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:126:22717:vendor
    {ref="4:34",spell=22718,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=12796,item=29466,points={{85,41.8,72.6}},costs={{"i",137642,15}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:34:22718:vendor
    {ref="4:121",spell=22719,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=12783,item=29465,points={{84,76.2,65.6}},costs={{"i",137642,15}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:121:22719:vendor
    {ref="4:124",spell=22720,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=12783,item=29467,points={{84,76.2,65.6}},costs={{"i",137642,15}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:124:22720:vendor
    {ref="4:36",spell=22721,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=12796,item=29472,points={{85,41.8,72.6}},costs={{"i",137642,15}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:36:22721:vendor
    {ref="4:40",spell=22722,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=12796,item=29470,points={{85,41.8,72.6}},costs={{"i",137642,15}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:40:22722:vendor
    {ref="4:128",spell=22723,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=12783,item=29471,points={{84,76.2,65.6}},costs={{"i",137642,15}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:128:22723:vendor
    {ref="4:38",spell=22724,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=12796,item=29469,points={{85,41.8,72.6}},costs={{"i",137642,15}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:38:22724:vendor
    {ref="4:12",spell=23219,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4730,item=18767,points={{89,42.6,32.8}},costs={{"g",100000}},reps={{69,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:12:23219:vendor
    {ref="4:11",spell=23221,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4730,item=18766,points={{89,42.6,32.8}},costs={{"g",100000}},reps={{69,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:11:23221:vendor
    {ref="4:168",spell=23222,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=7955,item=18774,points={{27,56.2,46.3}},costs={{"g",100000}},reps={{54,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:168:23222:vendor
    {ref="4:167",spell=23223,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=7955,item=18773,points={{27,56.2,46.3}},costs={{"g",100000}},reps={{54,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:167:23223:vendor
    {ref="4:166",spell=23225,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=7955,item=18772,points={{27,56.2,46.3}},costs={{"g",100000}},reps={{54,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:166:23225:vendor
    {ref="4:85",spell=23227,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4885,item=18776,points={{70,65.2,51.4}},costs={{"g",100000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:85:23227:vendor
    {ref="4:112",spell=23227,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=43694,item=18776,points={{84,77,67.8}},costs={{"g",100000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:112:23227:vendor
    {ref="4:187",spell=23227,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=384,item=18776,points={{37,84,65.4}},costs={{"g",100000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:187:23227:vendor
    {ref="4:86",spell=23228,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4885,item=18778,points={{70,65.2,51.4}},costs={{"g",100000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:86:23228:vendor
    {ref="4:113",spell=23228,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=43694,item=18778,points={{84,77,67.8}},costs={{"g",100000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:113:23228:vendor
    {ref="4:188",spell=23228,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=384,item=18778,points={{37,84,65.4}},costs={{"g",100000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:188:23228:vendor
    {ref="4:84",spell=23229,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4885,item=18777,points={{70,65.2,51.4}},costs={{"g",100000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:84:23229:vendor
    {ref="4:111",spell=23229,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=43694,item=18777,points={{84,77,67.8}},costs={{"g",100000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:111:23229:vendor
    {ref="4:186",spell=23229,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=384,item=18777,points={{37,84,65.4}},costs={{"g",100000}},reps={{72,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:186:23229:vendor
    {ref="4:174",spell=23238,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=1261,item=18786,points={{27,70.6,48.9}},costs={{"g",100000}},reps={{47,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:174:23238:vendor
    {ref="4:175",spell=23239,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=1261,item=18787,points={{27,70.6,48.9}},costs={{"g",100000}},reps={{47,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:175:23239:vendor
    {ref="4:176",spell=23240,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=1261,item=18785,points={{27,70.6,48.9}},costs={{"g",100000}},reps={{47,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:176:23240:vendor
    {ref="4:74",spell=23241,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=7952,item=18788,points={{1,55.2,75.6}},costs={{"g",100000}},reps={{530,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:74:23241:vendor
    {ref="4:75",spell=23242,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=7952,item=18789,points={{1,55.2,75.6}},costs={{"g",100000}},reps={{530,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:75:23242:vendor
    {ref="4:76",spell=23243,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=7952,item=18790,points={{1,55.2,75.6}},costs={{"g",100000}},reps={{530,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:76:23243:vendor
    {ref="4:202",spell=23246,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4731,item=18791,points={{18,61.8,51.8}},costs={{"g",100000}},reps={{68,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:202:23246:vendor
    {ref="4:89",spell=23247,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=3685,item=18793,points={{7,47.6,58}},costs={{"g",100000}},reps={{81,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:89:23247:vendor
    {ref="4:91",spell=23248,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=3685,item=18795,points={{7,47.6,58}},costs={{"g",100000}},reps={{81,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:91:23248:vendor
    {ref="4:90",spell=23249,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=3685,item=18794,points={{7,47.6,58}},costs={{"g",100000}},reps={{81,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:90:23249:vendor
    {ref="4:28",spell=23250,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=3362,item=18796,points={{85,61.6,35.6}},costs={{"g",100000}},reps={{76,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:28:23250:vendor
    {ref="4:29",spell=23251,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=3362,item=18797,points={{85,61.6,35.6}},costs={{"g",100000}},reps={{76,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:29:23251:vendor
    {ref="4:30",spell=23252,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=3362,item=18798,points={{85,61.6,35.6}},costs={{"g",100000}},reps={{76,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:30:23252:vendor
    {ref="4:13",spell=23338,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4730,item=18902,points={{89,42.6,32.8}},costs={{"g",100000}},reps={{69,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:13:23338:vendor
    {ref="4:156",spell=32235,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=43768,item=25470,points={{84,71.4,72}},costs={{"g",500000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:156:32235:vendor
    {ref="4:217",spell=32235,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35101,item=25470,points={{100,54.2,62.6}},costs={{"g",500000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:217:32235:vendor
    {ref="4:244",spell=32235,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20510,item=25470,points={{104,37.6,56}},costs={{"g",500000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:244:32235:vendor
    {ref="4:269",spell=32235,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=25470,points={{125,57.8,42.5}},costs={{"g",500000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:269:32235:vendor
    {ref="4:286",spell=32235,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35131,item=25470,points={{114,58.9,68.1}},costs={{"g",500000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:286:32235:vendor
    {ref="4:155",spell=32239,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=43768,item=25471,points={{84,71.4,72}},costs={{"g",500000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:155:32239:vendor
    {ref="4:216",spell=32239,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35101,item=25471,points={{100,54.2,62.6}},costs={{"g",500000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:216:32239:vendor
    {ref="4:243",spell=32239,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20510,item=25471,points={{104,37.6,56}},costs={{"g",500000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:243:32239:vendor
    {ref="4:268",spell=32239,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=25471,points={{125,57.8,42.5}},costs={{"g",500000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:268:32239:vendor
    {ref="4:285",spell=32239,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35131,item=25471,points={{114,58.9,68.1}},costs={{"g",500000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:285:32239:vendor
    {ref="4:157",spell=32240,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=43768,item=25472,points={{84,71.4,72}},costs={{"g",500000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:157:32240:vendor
    {ref="4:218",spell=32240,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35101,item=25472,points={{100,54.2,62.6}},costs={{"g",500000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:218:32240:vendor
    {ref="4:245",spell=32240,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20510,item=25472,points={{104,37.6,56}},costs={{"g",500000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:245:32240:vendor
    {ref="4:271",spell=32240,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=25472,points={{125,57.8,42.5}},costs={{"g",500000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:271:32240:vendor
    {ref="4:287",spell=32240,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35131,item=25472,points={{114,58.9,68.1}},costs={{"g",500000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:287:32240:vendor
    {ref="4:158",spell=32242,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=43768,item=25473,points={{84,71.4,72}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:158:32242:vendor
    {ref="4:219",spell=32242,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35101,item=25473,points={{100,54.2,62.6}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:219:32242:vendor
    {ref="4:246",spell=32242,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20510,item=25473,points={{104,37.6,56}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:246:32242:vendor
    {ref="4:272",spell=32242,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=25473,points={{125,57.8,42.5}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:272:32242:vendor
    {ref="4:288",spell=32242,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35131,item=25473,points={{114,58.9,68.1}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:288:32242:vendor
    {ref="4:20",spell=32243,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=44918,item=25474,points={{85,48,58.6}},costs={{"g",500000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:20:32243:vendor
    {ref="4:215",spell=32243,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35099,item=25474,points={{100,54.2,41.6}},costs={{"g",500000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:215:32243:vendor
    {ref="4:252",spell=32243,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20494,item=25474,points={{104,29,29.4}},costs={{"g",500000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:252:32243:vendor
    {ref="4:280",spell=32243,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=25474,points={{125,57.8,42.5}},costs={{"g",500000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:280:32243:vendor
    {ref="4:298",spell=32243,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35132,item=25474,points={{114,42.2,55.4}},costs={{"g",500000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:298:32243:vendor
    {ref="4:21",spell=32244,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=44918,item=25475,points={{85,48,58.6}},costs={{"g",500000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:21:32244:vendor
    {ref="4:209",spell=32244,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35099,item=25475,points={{100,54.2,41.6}},costs={{"g",500000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:209:32244:vendor
    {ref="4:250",spell=32244,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20494,item=25475,points={{104,29,29.4}},costs={{"g",500000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:250:32244:vendor
    {ref="4:267",spell=32244,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=25475,points={{125,57.8,42.5}},costs={{"g",500000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:267:32244:vendor
    {ref="4:292",spell=32244,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35132,item=25475,points={{114,42.2,55.4}},costs={{"g",500000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:292:32244:vendor
    {ref="4:22",spell=32245,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=44918,item=25476,points={{85,48,58.6}},costs={{"g",500000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:22:32245:vendor
    {ref="4:210",spell=32245,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35099,item=25476,points={{100,54.2,41.6}},costs={{"g",500000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:210:32245:vendor
    {ref="4:251",spell=32245,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20494,item=25476,points={{104,29,29.4}},costs={{"g",500000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:251:32245:vendor
    {ref="4:270",spell=32245,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=25476,points={{125,57.8,42.5}},costs={{"g",500000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:270:32245:vendor
    {ref="4:293",spell=32245,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35132,item=25476,points={{114,42.2,55.4}},costs={{"g",500000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:293:32245:vendor
    {ref="4:16",spell=32246,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=44918,item=25477,points={{85,48,58.6}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:16:32246:vendor
    {ref="4:213",spell=32246,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35099,item=25477,points={{100,54.2,41.6}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:213:32246:vendor
    {ref="4:255",spell=32246,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20494,item=25477,points={{104,29,29.4}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:255:32246:vendor
    {ref="4:278",spell=32246,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=25477,points={{125,57.8,42.5}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:278:32246:vendor
    {ref="4:297",spell=32246,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35132,item=25477,points={{114,42.2,55.4}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:297:32246:vendor
    {ref="4:161",spell=32289,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=43768,item=25527,points={{84,71.4,72}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:161:32289:vendor
    {ref="4:222",spell=32289,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35101,item=25527,points={{100,54.2,62.6}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:222:32289:vendor
    {ref="4:249",spell=32289,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20510,item=25527,points={{104,37.6,56}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:249:32289:vendor
    {ref="4:277",spell=32289,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=25527,points={{125,57.8,42.5}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:277:32289:vendor
    {ref="4:291",spell=32289,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35131,item=25527,points={{114,58.9,68.1}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:291:32289:vendor
    {ref="4:159",spell=32290,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=43768,item=25528,points={{84,71.4,72}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:159:32290:vendor
    {ref="4:220",spell=32290,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35101,item=25528,points={{100,54.2,62.6}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:220:32290:vendor
    {ref="4:247",spell=32290,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20510,item=25528,points={{104,37.6,56}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:247:32290:vendor
    {ref="4:273",spell=32290,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=25528,points={{125,57.8,42.5}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:273:32290:vendor
    {ref="4:289",spell=32290,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35131,item=25528,points={{114,58.9,68.1}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:289:32290:vendor
    {ref="4:160",spell=32292,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=43768,item=25529,points={{84,71.4,72}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:160:32292:vendor
    {ref="4:221",spell=32292,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35101,item=25529,points={{100,54.2,62.6}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:221:32292:vendor
    {ref="4:248",spell=32292,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20510,item=25529,points={{104,37.6,56}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:248:32292:vendor
    {ref="4:275",spell=32292,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=25529,points={{125,57.8,42.5}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:275:32292:vendor
    {ref="4:290",spell=32292,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35131,item=25529,points={{114,58.9,68.1}},costs={{"g",1000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:290:32292:vendor
    {ref="4:17",spell=32295,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=44918,item=25531,points={{85,48,58.6}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:17:32295:vendor
    {ref="4:211",spell=32295,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35099,item=25531,points={{100,54.2,41.6}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:211:32295:vendor
    {ref="4:253",spell=32295,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20494,item=25531,points={{104,29,29.4}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:253:32295:vendor
    {ref="4:274",spell=32295,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=25531,points={{125,57.8,42.5}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:274:32295:vendor
    {ref="4:295",spell=32295,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35132,item=25531,points={{114,42.2,55.4}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:295:32295:vendor
    {ref="4:18",spell=32296,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=44918,item=25532,points={{85,48,58.6}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:18:32296:vendor
    {ref="4:214",spell=32296,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35099,item=25532,points={{100,54.2,41.6}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:214:32296:vendor
    {ref="4:256",spell=32296,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20494,item=25532,points={{104,29,29.4}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:256:32296:vendor
    {ref="4:279",spell=32296,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=25532,points={{125,57.8,42.5}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:279:32296:vendor
    {ref="4:294",spell=32296,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35132,item=25532,points={{114,42.2,55.4}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:294:32296:vendor
    {ref="4:19",spell=32297,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=44918,item=25533,points={{85,48,58.6}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:19:32297:vendor
    {ref="4:212",spell=32297,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35099,item=25533,points={{100,54.2,41.6}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:212:32297:vendor
    {ref="4:254",spell=32297,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20494,item=25533,points={{104,29,29.4}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:254:32297:vendor
    {ref="4:276",spell=32297,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=25533,points={{125,57.8,42.5}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:276:32297:vendor
    {ref="4:296",spell=32297,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=35132,item=25533,points={{114,42.2,55.4}},costs={{"g",1000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:296:32297:vendor
    {ref="4:193",spell=33660,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=16264,item=28936,points={{94,61,54.6}},costs={{"g",100000}},reps={{911,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:193:33660:vendor
    {ref="4:70",spell=34406,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=17584,item=28481,points={{103,81.5,51.4}},costs={{"g",10000}},reps={{930,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:70:34406:vendor
    {ref="2:48",spell=34767,kind="progress_family",rule="class",requiredClass=2,minLevel=17,races={10}}, -- PROW 2:48:34767:progress_family
    {ref="2:49",spell=34769,kind="class_unlock",scope="solo_scope_not_yet_individually_verified",requiredClass=2,minLevel=10,races={10}}, -- PROW 2:49:34769:class_unlock
    {ref="4:224",spell=34790,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=21485,item=29228,points={{107,42.8,42.6}},costs={{"i",26044,20},{"i",26045,100}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:224:34790:vendor
    {ref="4:226",spell=34790,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=21474,item=29228,points={{107,42.8,42.6}},costs={{"i",26044,20},{"i",26045,100}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:226:34790:vendor
    {ref="4:192",spell=34795,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=16264,item=28927,points={{94,61,54.6}},costs={{"g",10000}},reps={{911,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:192:34795:vendor
    {ref="4:228",spell=34896,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20241,item=29227,points={{107,53.5,37}},costs={{"g",1000000}},reps={{941,42000}},factions={"Horde"},classes={},races={},remote=true,progressRule="nagrand_ogres"}, -- PROW 4:228:34896:vendor
    {ref="4:236",spell=34896,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20240,item=29227,points={{107,54.5,75.1}},costs={{"g",1000000}},reps={{978,42000}},factions={"Alliance"},classes={},races={},remote=true,progressRule="nagrand_ogres"}, -- PROW 4:236:34896:vendor
    {ref="4:234",spell=34897,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20241,item=29231,points={{107,53.5,37}},costs={{"g",1000000}},reps={{941,42000}},factions={"Horde"},classes={},races={},remote=true,progressRule="nagrand_ogres"}, -- PROW 4:234:34897:vendor
    {ref="4:242",spell=34897,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20240,item=29231,points={{107,54.5,75.1}},costs={{"g",1000000}},reps={{978,42000}},factions={"Alliance"},classes={},races={},remote=true,progressRule="nagrand_ogres"}, -- PROW 4:242:34897:vendor
    {ref="4:230",spell=34898,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20241,item=29229,points={{107,53.5,37}},costs={{"g",1000000}},reps={{941,42000}},factions={"Horde"},classes={},races={},remote=true,progressRule="nagrand_ogres"}, -- PROW 4:230:34898:vendor
    {ref="4:238",spell=34898,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20240,item=29229,points={{107,54.5,75.1}},costs={{"g",1000000}},reps={{978,42000}},factions={"Alliance"},classes={},races={},remote=true,progressRule="nagrand_ogres"}, -- PROW 4:238:34898:vendor
    {ref="4:232",spell=34899,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20241,item=29230,points={{107,53.5,37}},costs={{"g",1000000}},reps={{941,42000}},factions={"Horde"},classes={},races={},remote=true,progressRule="nagrand_ogres"}, -- PROW 4:232:34899:vendor
    {ref="4:240",spell=34899,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20240,item=29230,points={{107,54.5,75.1}},costs={{"g",1000000}},reps={{978,42000}},factions={"Alliance"},classes={},races={},remote=true,progressRule="nagrand_ogres"}, -- PROW 4:240:34899:vendor
    {ref="4:191",spell=35018,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=16264,item=29222,points={{94,61,54.6}},costs={{"g",10000}},reps={{911,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:191:35018:vendor
    {ref="4:190",spell=35020,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=16264,item=29220,points={{94,61,54.6}},costs={{"g",10000}},reps={{911,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:190:35020:vendor
    {ref="4:189",spell=35022,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=16264,item=29221,points={{94,61,54.6}},costs={{"g",10000}},reps={{911,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:189:35022:vendor
    {ref="4:194",spell=35025,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=16264,item=29223,points={{94,61,54.6}},costs={{"g",100000}},reps={{911,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:194:35025:vendor
    {ref="4:195",spell=35027,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=16264,item=29224,points={{94,61,54.6}},costs={{"g",100000}},reps={{911,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:195:35027:vendor
    {ref="4:42",spell=35028,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=12796,item=34129,points={{85,41.8,72.6}},costs={{"i",137642,15}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:42:35028:vendor
    {ref="4:72",spell=35710,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=17584,item=29744,points={{103,81.5,51.4}},costs={{"g",10000}},reps={{930,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:72:35710:vendor
    {ref="4:71",spell=35711,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=17584,item=29743,points={{103,81.5,51.4}},costs={{"g",10000}},reps={{930,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:71:35711:vendor
    {ref="4:68",spell=35712,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=17584,item=29746,points={{103,81.5,51.4}},costs={{"g",100000}},reps={{930,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:68:35712:vendor
    {ref="4:67",spell=35713,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=17584,item=29745,points={{103,81.5,51.4}},costs={{"g",100000}},reps={{930,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:67:35713:vendor
    {ref="4:69",spell=35714,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=17584,item=29747,points={{103,81.5,51.4}},costs={{"g",100000}},reps={{930,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:69:35714:vendor
    {ref="4:227",spell=39315,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20241,item=31830,points={{107,53.5,37}},costs={{"g",700000}},reps={{941,42000}},factions={"Horde"},classes={},races={},remote=true,progressRule="nagrand_ogres"}, -- PROW 4:227:39315:vendor
    {ref="4:235",spell=39315,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20240,item=31830,points={{107,54.5,75.1}},costs={{"g",700000}},reps={{978,42000}},factions={"Alliance"},classes={},races={},remote=true,progressRule="nagrand_ogres"}, -- PROW 4:235:39315:vendor
    {ref="4:223",spell=39316,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=21485,item=28915,points={{107,42.8,42.6}},costs={{"i",26044,15},{"i",26045,70}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:223:39316:vendor
    {ref="4:225",spell=39316,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=21474,item=28915,points={{107,42.8,42.6}},costs={{"i",26044,15},{"i",26045,70}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:225:39316:vendor
    {ref="4:229",spell=39317,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20241,item=31832,points={{107,53.5,37}},costs={{"g",700000}},reps={{941,42000}},factions={"Horde"},classes={},races={},remote=true,progressRule="nagrand_ogres"}, -- PROW 4:229:39317:vendor
    {ref="4:237",spell=39317,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20240,item=31832,points={{107,54.5,75.1}},costs={{"g",700000}},reps={{978,42000}},factions={"Alliance"},classes={},races={},remote=true,progressRule="nagrand_ogres"}, -- PROW 4:237:39317:vendor
    {ref="4:231",spell=39318,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20241,item=31834,points={{107,53.5,37}},costs={{"g",700000}},reps={{941,42000}},factions={"Horde"},classes={},races={},remote=true,progressRule="nagrand_ogres"}, -- PROW 4:231:39318:vendor
    {ref="4:239",spell=39318,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20240,item=31834,points={{107,54.5,75.1}},costs={{"g",700000}},reps={{978,42000}},factions={"Alliance"},classes={},races={},remote=true,progressRule="nagrand_ogres"}, -- PROW 4:239:39318:vendor
    {ref="4:233",spell=39319,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20241,item=31836,points={{107,53.5,37}},costs={{"g",700000}},reps={{941,42000}},factions={"Horde"},classes={},races={},remote=true,progressRule="nagrand_ogres"}, -- PROW 4:233:39319:vendor
    {ref="4:241",spell=39319,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=20240,item=31836,points={{107,54.5,75.1}},costs={{"g",700000}},reps={{978,42000}},factions={"Alliance"},classes={},races={},remote=true,progressRule="nagrand_ogres"}, -- PROW 4:241:39319:vendor
    {ref="4:258",spell=39798,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=23367,item=32314,points={{108,64.3,66.2}},costs={{"g",2000000}},reps={{1031,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:258:39798:vendor
    {ref="4:260",spell=39800,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=23367,item=32317,points={{108,64.3,66.2}},costs={{"g",2000000}},reps={{1031,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:260:39800:vendor
    {ref="4:259",spell=39801,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=23367,item=32316,points={{108,64.3,66.2}},costs={{"g",2000000}},reps={{1031,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:259:39801:vendor
    {ref="4:261",spell=39802,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=23367,item=32318,points={{108,64.3,66.2}},costs={{"g",2000000}},reps={{1031,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:261:39802:vendor
    {ref="4:257",spell=39803,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=23367,item=32319,points={{108,64.3,66.2}},costs={{"g",2000000}},reps={{1031,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:257:39803:vendor
    {ref="4:262",spell=43927,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=17904,item=33999,points={{102,79.3,63.7}},costs={{"g",20000000}},reps={{942,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:262:43927:vendor
    {ref="2:63",spell=44151,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=34061,profession=202,exp=2}, -- PROW 2:63:44151:craft_observed
    {ref="2:62",spell=44153,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=34060,profession=202,exp=2}, -- PROW 2:62:44153:craft_observed
    {ref="4:123",spell=48027,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=12783,item=35906,points={{84,76.2,65.6}},costs={{"i",137642,15}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:123:48027:vendor
    {ref="4:180",spell=54729,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=29587,item=40775,points={{23,84,49.8}},costs={{"g",10000000}},reps={},factions={},classes={{6},{6}},races={},remote=true}, -- PROW 4:180:54729:vendor
    {ref="4:301",spell=54753,kind="owned_cache",scope="solo_scope_not_yet_individually_verified",rewardItem=43962,container=44751}, -- PROW 4:301:54753:owned_cache
    {ref="2:64",spell=55531,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=41508,profession=202,requiredFaction="Horde",exp=3}, -- PROW 2:64:55531:craft_observed
    {ref="1:46",spell=59569,kind="instance",scope="solo_scope_not_yet_individually_verified",exp=3,instance=595,raid=false,shared=false,modes={2},points={{75,56.9,82.4}},instanceName="The Culling of Stratholme",fresh=true,condition="Heroic timed run: defeat Infinite Corruptor within 25 minutes of the first Scourge wave; loot the guaranteed mount if the condition is met.",guaranteed=true}, -- PROW 1:46:59569:instance
    {ref="4:299",spell=59570,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32533,item=43955,points={{115,59.8,53}},costs={{"g",20000000}},reps={{1091,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:299:59570:vendor
    {ref="4:310",spell=59785,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32294,item=43956,points={{123,51.7,17.2},{1334,51.6,17.6}},costs={{"i",137642,15}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:310:59785:vendor
    {ref="4:309",spell=59788,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=39173,item=44077,points={{123,51.8,17.3},{1334,51.8,17.4}},costs={{"i",137642,15}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:309:59788:vendor
    {ref="4:311",spell=59788,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32296,item=44077,points={{123,51.7,17.2},{1334,51.6,17.6}},costs={{"i",137642,15}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:311:59788:vendor
    {ref="4:283",spell=59791,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=44230,points={{125,57.8,42.5}},costs={{"g",100000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:283:59791:vendor
    {ref="4:284",spell=59793,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=44231,points={{125,57.8,42.5}},costs={{"g",100000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:284:59793:vendor
    {ref="4:308",spell=59797,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32540,item=44080,points={{120,66.1,61.4}},costs={{"g",25000000}},reps={{1119,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:308:59797:vendor
    {ref="4:307",spell=59799,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32540,item=43958,points={{120,66.1,61.4}},costs={{"g",25000000}},reps={{1119,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:307:59799:vendor
    {ref="4:264",spell=60114,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=44225,points={{125,57.8,42.5}},costs={{"g",7500000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:264:60114:vendor
    {ref="4:265",spell=60116,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=44226,points={{125,57.8,42.5}},costs={{"g",7500000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:265:60116:vendor
    {ref="2:65",spell=60424,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=44413,profession=202,requiredFaction="Alliance",exp=3}, -- PROW 2:65:60424:craft_observed
    {ref="4:266",spell=61229,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=44689,points={{125,57.8,42.5}},costs={{"g",20000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:266:61229:vendor
    {ref="4:263",spell=61230,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=44690,points={{125,57.8,42.5}},costs={{"g",20000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:263:61230:vendor
    {ref="4:300",spell=61294,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=31910,item=44707,points={{119,54.6,56.1}},reps={{1105,21000}},factions={},classes={},races={},remote=false}, -- PROW 4:300:61294:vendor
    {ref="2:69",spell=61309,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=44558,profession=197,recipe=60971,exp=3}, -- PROW 2:69:61309:craft_observed
    {ref="4:281",spell=61425,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=44235,points={{125,57.8,42.5}},costs={{"g",200000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:281:61425:vendor
    {ref="4:282",spell=61447,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32216,item=44234,points={{125,57.8,42.5}},costs={{"g",200000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:282:61447:vendor
    {ref="2:67",spell=61451,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=44554,profession=197,recipe=60969,exp=3}, -- PROW 2:67:61451:craft_observed
    {ref="4:306",spell=61469,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32540,item=44086,points={{120,66.1,61.4}},costs={{"g",100000000}},reps={{1119,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:306:61469:vendor
    {ref="4:305",spell=61470,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=32540,item=43961,points={{120,66.1,61.4}},costs={{"g",100000000}},reps={{1119,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:305:61470:vendor
    {ref="4:92",spell=64657,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=3685,item=46100,points={{7,47.6,58}},costs={{"g",10000}},reps={{81,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:92:64657:vendor
    {ref="4:25",spell=64658,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=3362,item=46099,points={{85,61.6,35.6}},costs={{"g",10000}},reps={{76,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:25:64658:vendor
    {ref="2:66",spell=64731,kind="fishing_source",scope="solo_scope_not_yet_individually_verified",rewardItem=46109,maps={113},ancestor=true,group="sea-wrath",detail="Fish actual eligible Northrend fishing pools; not guaranteed from open water.",exp=3}, -- PROW 2:66:64731:fishing_source
    {ref="2:72",spell=64731,kind="fishing_source",scope="solo_scope_not_yet_individually_verified",rewardItem=46109,maps={198,249,241,201,204,205},group="sea-cata",detail="Fish actual eligible Cataclysm fishing pools; not guaranteed from open water.",exp=4}, -- PROW 2:72:64731:fishing_source
    {ref="2:76",spell=64731,kind="fishing_source",scope="solo_scope_not_yet_individually_verified",rewardItem=46109,maps={424},ancestor=true,group="sea-mop",detail="Fish actual eligible Pandaria fishing pools; not guaranteed from open water.",exp=5}, -- PROW 2:76:64731:fishing_source
    {ref="4:197",spell=64977,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4731,item=46308,points={{18,61.8,51.8}},costs={{"g",10000}},reps={{68,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:197:64977:vendor
    {ref="4:201",spell=66846,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4731,item=47101,points={{18,61.8,51.8}},costs={{"g",100000}},reps={{68,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:201:66846:vendor
    {ref="4:8",spell=66847,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=4730,item=47100,points={{89,42.6,32.8}},costs={{"g",10000}},reps={{69,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:8:66847:vendor
    {ref="2:57",spell=69820,kind="class_unlock",scope="solo_scope_not_yet_individually_verified",requiredClass=2,minLevel=10,races={6}}, -- PROW 2:57:69820:class_unlock
    {ref="2:56",spell=69826,kind="progress_family",rule="class",requiredClass=2,minLevel=17,races={6}}, -- PROW 2:56:69826:progress_family
    {ref="2:51",spell=73629,kind="class_unlock",scope="solo_scope_not_yet_individually_verified",requiredClass=2,minLevel=10,races={11}}, -- PROW 2:51:73629:class_unlock
    {ref="2:52",spell=73630,kind="progress_family",rule="class",requiredClass=2,minLevel=17,races={11}}, -- PROW 2:52:73630:progress_family
    {ref="2:68",spell=75596,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=54797,profession=197,recipe=75597,exp=3}, -- PROW 2:68:75596:craft_observed
    {ref="2:61",spell=84751,kind="advanced_family",rule="archaeology",rewardItem=60954,texture=461833,currency=393,quantity=100,artifact="Fossilized Raptor",maps={17,22,23,25,36,47,49,50,51,56,65,66,70,71,78,199},exp=1}, -- PROW 2:61:84751:advanced_family
    {ref="4:24",spell=87090,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=48510,item=62461,points={{85,36.2,86.6}},costs={{"g",10000}},reps={{1133,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:24:87090:vendor
    {ref="4:23",spell=87091,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=48510,item=62462,points={{85,36.2,86.6}},costs={{"g",100000}},reps={{1133,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:23:87091:vendor
    {ref="4:99",spell=88748,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=48617,item=63044,points={{249,54,33.2}},costs={{"g",1000000}},reps={{1173,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:99:88748:vendor
    {ref="4:445",spell=88748,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=122463,item=63044,points={{1165,47.7,91.6}},costs={{"g",1000000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:445:88748:vendor
    {ref="4:100",spell=88749,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=48617,item=63045,points={{249,54,33.2}},costs={{"g",1000000}},reps={{1173,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:100:88749:vendor
    {ref="4:446",spell=88749,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=122463,item=63045,points={{1165,47.7,91.6}},costs={{"g",1000000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:446:88749:vendor
    {ref="2:39",spell=88990,kind="residual_action",rule="offer",rewardItem=63125,npcs={46602,51495,51501,51504,51512,52268,142086,46572,51496,51502,51503,142185,142856},achievement=4988,guild=true,reps={{1168,42000}}}, -- PROW 2:39:88990:residual_action
    {ref="2:40",spell=90621,kind="residual_action",rule="offer",rewardItem=62298,npcs={46602,51495,51501,51504,51512,52268,142086,46572,51496,51502,51503,142185,142856},achievement=4912,guild=true,reps={{1168,42000}},requiredFaction="Alliance"}, -- PROW 2:40:90621:residual_action
    {ref="2:71",spell=92155,kind="advanced_family",rule="archaeology",rewardItem=64883,texture=461839,currency=401,quantity=150,artifact="Ultramarine Qiraji Battle Tank",maps={249},exp=4}, -- PROW 2:71:92155:advanced_family
    {ref="2:70",spell=93326,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=65891,profession=171,exp=4}, -- PROW 2:70:93326:craft_observed
    {ref="2:41",spell=93644,kind="residual_action",rule="offer",rewardItem=67107,npcs={46602,51495,51501,51504,51512,52268,142086,46572,51496,51502,51503,142185,142856},achievement=5492,guild=true,reps={{1168,42000}},requiredFaction="Horde"}, -- PROW 2:41:93644:residual_action
    {ref="1:63",spell=98204,kind="instance",scope="solo_scope_not_yet_individually_verified",exp=4,instance=568,raid=false,shared=false,modes={2},points={{95,81.8,64.3}},instanceName="Zul'Aman (Cataclysm dungeon)",fresh=true,condition="Heroic timed run: rescue all four hostages by defeating their animal bosses before execution; start the timer with Vol'jin and loot the fourth hostage reward.",guaranteed=true}, -- PROW 1:63:98204:instance
    {ref="4:5",spell=103195,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=55285,item=73838,points={{89,48.2,21.8}},costs={{"g",10000}},reps={{1134,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:5:103195:vendor
    {ref="4:6",spell=103196,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=55285,item=73839,points={{89,48.2,21.8}},costs={{"g",100000}},reps={{1134,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:6:103196:vendor
    {ref="2:78",spell=120043,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=82453,profession=755,exp=5}, -- PROW 2:78:120043:craft_observed
    {ref="4:61",spell=120395,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91004,points={{85,69.8,41}},costs={{"g",10000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{25,26}},remote=true}, -- PROW 4:61:120395:vendor
    {ref="4:62",spell=120395,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91004,points={{85,69.8,41}},costs={{"g",10000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:62:120395:vendor
    {ref="4:148",spell=120395,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91004,points={{84,67.8,18.4}},costs={{"g",10000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:148:120395:vendor
    {ref="4:149",spell=120395,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91004,points={{84,67.8,18.4}},costs={{"g",10000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{25,26}},remote=true}, -- PROW 4:149:120395:vendor
    {ref="4:59",spell=120822,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91010,points={{85,69.8,41}},costs={{"g",100000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{25,26}},remote=true}, -- PROW 4:59:120822:vendor
    {ref="4:60",spell=120822,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91010,points={{85,69.8,41}},costs={{"g",100000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:60:120822:vendor
    {ref="4:146",spell=120822,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91010,points={{84,67.8,18.4}},costs={{"g",100000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:146:120822:vendor
    {ref="4:147",spell=120822,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91010,points={{84,67.8,18.4}},costs={{"g",100000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{25,26}},remote=true}, -- PROW 4:147:120822:vendor
    {ref="2:80",spell=121836,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=83090,profession=755,exp=5}, -- PROW 2:80:121836:craft_observed
    {ref="2:77",spell=121837,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=83088,profession=755,exp=5}, -- PROW 2:77:121837:craft_observed
    {ref="2:79",spell=121838,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=83087,profession=755,exp=5}, -- PROW 2:79:121838:craft_observed
    {ref="2:81",spell=121839,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=83089,profession=755,exp=5}, -- PROW 2:81:121839:craft_observed
    {ref="4:315",spell=123886,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=64599,item=85262,points={{422,55,35.5}},costs={{"g",100000000}},reps={{1337,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:315:123886:vendor
    {ref="2:42",spell=124408,kind="residual_action",rule="offer",rewardItem=85666,npcs={46602,51495,51501,51504,51512,52268,142086,46572,51496,51502,51503,142185,142856},achievement=6682,guild=true,reps={{1168,42000}}}, -- PROW 2:42:124408:residual_action
    {ref="2:74",spell=126507,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=87250,profession=202,recipe=127138,exp=5}, -- PROW 2:74:126507:craft_observed
    {ref="2:73",spell=126508,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=87251,profession=202,recipe=127139,exp=5}, -- PROW 2:73:126508:craft_observed
    {ref="4:326",spell=127164,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=73306,item=87774,points={{554,42.6,54.6}},costs={{"c",777,100000}},reps={{1492,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:326:127164:vendor
    {ref="4:324",spell=127216,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=64518,item=87788,points={{379,65.4,61.6}},costs={{"g",30000000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:324:127216:vendor
    {ref="4:322",spell=127220,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=64518,item=87789,points={{379,65.4,61.6}},costs={{"g",30000000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:322:127220:vendor
    {ref="4:43",spell=127286,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91008,points={{85,69.8,41}},costs={{"g",10000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{25,26}},remote=true}, -- PROW 4:43:127286:vendor
    {ref="4:44",spell=127286,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91008,points={{85,69.8,41}},costs={{"g",10000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:44:127286:vendor
    {ref="4:130",spell=127286,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91008,points={{84,67.8,18.4}},costs={{"g",10000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:130:127286:vendor
    {ref="4:131",spell=127286,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91008,points={{84,67.8,18.4}},costs={{"g",10000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{25,26}},remote=true}, -- PROW 4:131:127286:vendor
    {ref="4:45",spell=127287,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91009,points={{85,69.8,41}},costs={{"g",10000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{25,26}},remote=true}, -- PROW 4:45:127287:vendor
    {ref="4:46",spell=127287,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91009,points={{85,69.8,41}},costs={{"g",10000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:46:127287:vendor
    {ref="4:132",spell=127287,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91009,points={{84,67.8,18.4}},costs={{"g",10000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:132:127287:vendor
    {ref="4:133",spell=127287,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91009,points={{84,67.8,18.4}},costs={{"g",10000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{25,26}},remote=true}, -- PROW 4:133:127287:vendor
    {ref="4:47",spell=127288,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91005,points={{85,69.8,41}},costs={{"g",10000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{25,26}},remote=true}, -- PROW 4:47:127288:vendor
    {ref="4:48",spell=127288,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91005,points={{85,69.8,41}},costs={{"g",10000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:48:127288:vendor
    {ref="4:134",spell=127288,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91005,points={{84,67.8,18.4}},costs={{"g",10000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:134:127288:vendor
    {ref="4:135",spell=127288,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91005,points={{84,67.8,18.4}},costs={{"g",10000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{25,26}},remote=true}, -- PROW 4:135:127288:vendor
    {ref="4:63",spell=127289,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91006,points={{85,69.8,41}},costs={{"g",10000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{25,26}},remote=true}, -- PROW 4:63:127289:vendor
    {ref="4:64",spell=127289,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91006,points={{85,69.8,41}},costs={{"g",10000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:64:127289:vendor
    {ref="4:150",spell=127289,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91006,points={{84,67.8,18.4}},costs={{"g",10000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:150:127289:vendor
    {ref="4:151",spell=127289,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91006,points={{84,67.8,18.4}},costs={{"g",10000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{25,26}},remote=true}, -- PROW 4:151:127289:vendor
    {ref="4:65",spell=127290,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91007,points={{85,69.8,41}},costs={{"g",10000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{25,26}},remote=true}, -- PROW 4:65:127290:vendor
    {ref="4:66",spell=127290,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91007,points={{85,69.8,41}},costs={{"g",10000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:66:127290:vendor
    {ref="4:152",spell=127290,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91007,points={{84,67.8,18.4}},costs={{"g",10000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:152:127290:vendor
    {ref="4:153",spell=127290,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91007,points={{84,67.8,18.4}},costs={{"g",10000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{25,26}},remote=true}, -- PROW 4:153:127290:vendor
    {ref="4:55",spell=127293,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91012,points={{85,69.8,41}},costs={{"g",100000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{25,26}},remote=true}, -- PROW 4:55:127293:vendor
    {ref="4:56",spell=127293,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91012,points={{85,69.8,41}},costs={{"g",100000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:56:127293:vendor
    {ref="4:142",spell=127293,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91012,points={{84,67.8,18.4}},costs={{"g",100000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:142:127293:vendor
    {ref="4:143",spell=127293,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91012,points={{84,67.8,18.4}},costs={{"g",100000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{25,26}},remote=true}, -- PROW 4:143:127293:vendor
    {ref="4:49",spell=127295,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91011,points={{85,69.8,41}},costs={{"g",100000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{25,26}},remote=true}, -- PROW 4:49:127295:vendor
    {ref="4:50",spell=127295,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91011,points={{85,69.8,41}},costs={{"g",100000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:50:127295:vendor
    {ref="4:136",spell=127295,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91011,points={{84,67.8,18.4}},costs={{"g",100000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:136:127295:vendor
    {ref="4:137",spell=127295,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91011,points={{84,67.8,18.4}},costs={{"g",100000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{25,26}},remote=true}, -- PROW 4:137:127295:vendor
    {ref="4:51",spell=127302,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91013,points={{85,69.8,41}},costs={{"g",100000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{25,26}},remote=true}, -- PROW 4:51:127302:vendor
    {ref="4:52",spell=127302,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91013,points={{85,69.8,41}},costs={{"g",100000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:52:127302:vendor
    {ref="4:138",spell=127302,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91013,points={{84,67.8,18.4}},costs={{"g",100000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:138:127302:vendor
    {ref="4:139",spell=127302,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91013,points={{84,67.8,18.4}},costs={{"g",100000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{25,26}},remote=true}, -- PROW 4:139:127302:vendor
    {ref="4:53",spell=127308,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91014,points={{85,69.8,41}},costs={{"g",100000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{25,26}},remote=true}, -- PROW 4:53:127308:vendor
    {ref="4:54",spell=127308,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91014,points={{85,69.8,41}},costs={{"g",100000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:54:127308:vendor
    {ref="4:140",spell=127308,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91014,points={{84,67.8,18.4}},costs={{"g",100000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:140:127308:vendor
    {ref="4:141",spell=127308,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91014,points={{84,67.8,18.4}},costs={{"g",100000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{25,26}},remote=true}, -- PROW 4:141:127308:vendor
    {ref="4:57",spell=127310,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91015,points={{85,69.8,41}},costs={{"g",100000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{25,26}},remote=true}, -- PROW 4:57:127310:vendor
    {ref="4:58",spell=127310,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=66022,item=91015,points={{85,69.8,41}},costs={{"g",100000}},reps={{1352,42000}},factions={"Horde"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:58:127310:vendor
    {ref="4:144",spell=127310,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91015,points={{84,67.8,18.4}},costs={{"g",100000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{1,2,3,4,5,6,7,8,9,10,11,22,27,28,29,30,31,32,34,35,36,37,52,70,84,85,86,91}},remote=true}, -- PROW 4:144:127310:vendor
    {ref="4:145",spell=127310,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=65068,item=91015,points={{84,67.8,18.4}},costs={{"g",100000}},reps={{1353,42000}},factions={"Alliance"},classes={},races={{25,26}},remote=true}, -- PROW 4:145:127310:vendor
    {ref="4:330",spell=129932,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=64595,item=89305,points={{388,48.8,70.5}},costs={{"g",15000000}},reps={{1270,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:330:129932:vendor
    {ref="4:329",spell=129934,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=64595,item=89307,points={{388,48.8,70.5}},costs={{"g",5000000}},reps={{1270,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:329:129934:vendor
    {ref="4:331",spell=129935,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=64595,item=89306,points={{388,48.8,70.5}},costs={{"g",25000000}},reps={{1270,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:331:129935:vendor
    {ref="4:332",spell=132036,kind="local_source",scope="solo_scope_not_yet_individually_verified",rule="material",rewardItem=90655,target=64403,zoneMap=390,materials={{86546,1}},consume={{"i",86546,1}},points={{390,35.6,26},{390,38.6,64.6},{390,56.2,42.6}},detail="Use owned Sky Crystal to remove Alani's protection; only the crystal user receives the eligible reward. Confirm actual original Vale patrol and solo combat."}, -- PROW 4:332:132036:local_source
    {ref="2:75",spell=134359,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=95416,profession=202,exp=5}, -- PROW 2:75:134359:craft_observed
    {ref="4:319",spell=138641,kind="incubation",scope="conditional_solo_inventory_and_farm",egg=94295,hatched=94296,zoneMap=507,eggFamily="primal"}, -- PROW 4:319:138641:incubation
    {ref="4:317",spell=138642,kind="incubation",scope="conditional_solo_inventory_and_farm",egg=94295,hatched=94296,zoneMap=507,eggFamily="primal"}, -- PROW 4:317:138642:incubation
    {ref="4:318",spell=138643,kind="incubation",scope="conditional_solo_inventory_and_farm",egg=94295,hatched=94296,zoneMap=507,eggFamily="primal"}, -- PROW 4:318:138643:incubation
    {ref="4:320",spell=140249,kind="gated_exchange",scope="solo_scope_not_yet_individually_verified",rewardItem=95564,npc=68000,points={{504,64.6,74.6}},costs={{"g",30000000}},requiredFaction="Alliance",reps={{1387,42000}}}, -- PROW 4:320:140249:gated_exchange
    {ref="4:321",spell=140250,kind="gated_exchange",scope="solo_scope_not_yet_individually_verified",rewardItem=95565,npc=67672,points={{504,33.4,32.4}},costs={{"g",30000000}},requiredFaction="Horde",reps={{1388,42000}}}, -- PROW 4:321:140250:gated_exchange
    {ref="4:327",spell=148428,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=73307,item=103638,points={{554,74.9,44.9}},costs={{"c",789,500}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:327:148428:vendor
    {ref="2:83",spell=169952,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=115363,profession=197,recipe=168850,exp=6}, -- PROW 2:83:169952:craft_observed
    {ref="4:340",spell=171625,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=85932,item=116664,points={{622,46.6,76.7}},costs={{"c",823,5000},{"g",50000000}},reps={{1731,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:340:171625:vendor
    {ref="2:38",spell=171627,kind="residual_action",rule="offer",rewardItem=116666,npcs={46602,51495,51501,51504,51512,52268,142086,46572,51496,51502,51503,142185,142856},achievement=9669,guild=true,reps={{1168,42000}}}, -- PROW 2:38:171627:residual_action
    {ref="4:370",spell=171633,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=92805,item=116671,points={{534,55.2,74.8}},costs={{"i",124099,1000}},reps={{1850,9000}},factions={},classes={},races={},remote=true}, -- PROW 4:370:171633:vendor
    {ref="4:350",spell=171634,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=87394,item=116672,points={{550,50.5,41.4}},costs={{"c",823,5000},{"g",50000000}},reps={{1711,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:350:171634:vendor
    {ref="4:338",spell=171825,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=92501,item=116768,points={{622,51.2,61.8}},costs={{"c",823,5000},{"g",500000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:338:171825:vendor
    {ref="4:342",spell=171825,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=86382,item=116768,points={{624,65.2,64.2}},costs={{"c",823,5000},{"g",500000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:342:171825:vendor
    {ref="4:339",spell=171829,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=85946,item=116772,points={{622,44.5,75}},costs={{"c",823,5000},{"g",50000000}},reps={{1515,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:339:171829:vendor
    {ref="4:344",spell=171829,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=86037,item=116772,points={{624,53.4,59.8}},costs={{"c",823,5000},{"g",50000000}},reps={{1515,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:344:171829:vendor
    {ref="4:343",spell=171832,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=128759,item=116775,points={{624,49.2,55}},costs={{"i",137642,100},{"g",50000000}},reps={{1681,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:343:171832:vendor
    {ref="4:337",spell=171833,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=128756,item=116776,points={{622,54.8,16.8}},costs={{"i",137642,100},{"g",50000000}},reps={{1682,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:337:171833:vendor
    {ref="4:341",spell=171842,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=86036,item=116785,points={{624,53.9,62.6}},costs={{"c",823,5000},{"g",50000000}},reps={{1445,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:341:171842:vendor
    {ref="2:82",spell=171844,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=108883,profession=165,exp=6}, -- PROW 2:82:171844:craft_observed
    {ref="4:154",spell=171846,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=87501,item=116789,points={{84,73,59.5}},costs={{"g",1000000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:154:171846:vendor
    {ref="4:367",spell=183117,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=95424,item=123974,points={{534,57.8,59.4},{534,60.4,46.6}},costs={{"c",823,150000}},reps={{1849,3000}},factions={},classes={},races={},remote=true}, -- PROW 4:367:183117:vendor
    {ref="4:371",spell=190690,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=92805,item=128480,points={{534,55.2,74.8}},costs={{"i",124099,5000}},reps={{1850,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:371:190690:vendor
    {ref="4:368",spell=190977,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=96014,item=128526,points={{534,61.6,45.6}},costs={{"g",25000000}},reps={{1848,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:368:190977:vendor
    {ref="4:369",spell=190977,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=90974,item=128526,points={{534,58.4,60.4}},costs={{"g",25000000}},reps={{1847,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:369:190977:vendor
    {ref="2:84",spell=213209,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=137686,profession=164,recipe=213916,exp=7}, -- PROW 2:84:213209:craft_observed
    {ref="2:86",spell=213339,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=129962,profession=165,exp=7}, -- PROW 2:86:213339:craft_observed
    {ref="4:374",spell=214791,kind="residual_action",rule="offer",rewardItem=138811,npcs={108825},fishing=true}, -- PROW 4:374:214791:residual_action
    {ref="4:380",spell=215159,kind="residual_action",rule="crystal_search",rewardItem=138258,zoneMap=630,exp=7}, -- PROW 4:380:215159:residual_action
    {ref="4:377",spell=227956,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=107109,item=141713,points={{627,48.8,13.5}},costs={{"c",1275,150}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:377:227956:vendor
    {ref="4:384",spell=230401,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=115887,item=142369,points={{650,32.4,66.8}},costs={{"g",100000000}},reps={{2018,42000}},factions={},classes={},races={},remote=false}, -- PROW 4:384:230401:vendor
    {ref="1:98",spell=231428,kind="residual_action",rule="legacyboss",rewardItem=142552,instance=1651,instanceName="Return to Karazhan",fresh=true,raid=false,shared=false,maps={809,810,811,812,813,814,815,816,817,818,819,820,821,822},points={{42,46.7,70.1}},exp=7}, -- PROW 1:98:231428:residual_action
    {ref="4:393",spell=235764,kind="incubation",scope="conditional_solo_inventory_and_farm",egg=153190,hatched=153191,zoneMap=905,eggFamily="fel"}, -- PROW 4:393:235764:incubation
    -- TT-164 documented farm locations (historical reports, no live spawn guarantee): Sethrak Relic Hunter; Faithless Aggressor/Skycaller farm reports: https://www.wowhead.com/item=163576/captured-dune-scavenger
    {ref="4:461",spell=237286,kind="zone_drop",scope="conditional_solo_zone_farming",rewardItem=163576,zoneMap=864,points={{864,48,75},{864,55,40}}}, -- PROW 4:461:237286:zone_drop
    {ref="4:459",spell=237287,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=135804,item=161773,points={{864,56.7,49.7}},costs={{"g",125000000}},reps={{2158,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:459:237287:vendor
    {ref="4:405",spell=242305,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=127151,item=152791,points={{831,67.6,55.8},{883,66.2,57.8},{886,56.6,30.2}},costs={{"g",100000000}},reps={{2170,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:405:242305:vendor
    -- TT-164 documented farm locations (historical reports, no live spawn guarantee): Loa-Gutter Drudges at Torga's Rest: https://www.wowhead.com/item=163575/reins-of-a-tamed-bloodfeaster
    {ref="4:457",spell=243795,kind="zone_drop",scope="conditional_solo_zone_farming",rewardItem=163575,zoneMap=863,points={{863,60,21}}}, -- PROW 4:457:243795:zone_drop
    {ref="4:444",spell=244712,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=131287,item=161664,points={{1164,67.2,71.7}},costs={{"g",900000000}},reps={{2103,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:444:244712:vendor
    {ref="4:401",spell=253004,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=127151,item=152794,points={{831,67.6,55.8},{883,66.2,57.8},{886,56.6,30.2}},costs={{"g",100000000}},reps={{2170,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:401:253004:vendor
    {ref="4:402",spell=253005,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=127151,item=152795,points={{831,67.6,55.8},{883,66.2,57.8},{886,56.6,30.2}},costs={{"g",100000000}},reps={{2170,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:402:253005:vendor
    {ref="4:404",spell=253006,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=127151,item=152793,points={{831,67.6,55.8},{883,66.2,57.8},{886,56.6,30.2}},costs={{"g",100000000}},reps={{2170,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:404:253006:vendor
    {ref="4:403",spell=253007,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=127151,item=152797,points={{831,67.6,55.8},{883,66.2,57.8},{886,56.6,30.2}},costs={{"g",100000000}},reps={{2170,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:403:253007:vendor
    {ref="4:406",spell=253008,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=127151,item=152796,points={{831,67.6,55.8},{883,66.2,57.8},{886,56.6,30.2}},costs={{"g",100000000}},reps={{2170,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:406:253008:vendor
    {ref="4:396",spell=253106,kind="incubation",scope="conditional_solo_inventory_and_farm",egg=153190,hatched=153191,zoneMap=905,eggFamily="fel"}, -- PROW 4:396:253106:incubation
    {ref="4:394",spell=253108,kind="incubation",scope="conditional_solo_inventory_and_farm",egg=153190,hatched=153191,zoneMap=905,eggFamily="fel"}, -- PROW 4:394:253108:incubation
    {ref="4:395",spell=253109,kind="incubation",scope="conditional_solo_inventory_and_farm",egg=153190,hatched=153191,zoneMap=905,eggFamily="fel"}, -- PROW 4:395:253109:incubation
    {ref="2:85",spell=253711,kind="fishing_source",scope="solo_scope_not_yet_individually_verified",rewardItem=152912,maps={830,885},group="nettle",detail="Fish fel lava in Krokuun or Antoran Wastes, not ordinary water.",exp=7}, -- PROW 2:85:253711:fishing_source
    {ref="4:414",spell=253711,kind="fishing_source",scope="solo_scope_not_yet_individually_verified",rewardItem=152912,maps={830,885},group="nettle",detail="Fish fel lava in Krokuun or Antoran Wastes, not ordinary water."}, -- PROW 4:414:253711:fishing_source
    {ref="2:87",spell=256123,kind="component_combine",scope="solo_scope_not_yet_individually_verified",rewardItem=153594,materials={{158886,1},{158887,1}},exp=8}, -- PROW 2:87:256123:component_combine
    {ref="4:419",spell=259213,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=135808,item=161911,points={{1161,67.5,21.5}},costs={{"g",100000000}},reps={{2160,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:419:259213:vendor
    {ref="4:436",spell=260172,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=135800,item=161912,points={{942,59.2,69.3}},costs={{"g",100000000}},reps={{2162,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:436:260172:vendor
    {ref="4:427",spell=260173,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=135815,item=161910,points={{896,37.8,49}},costs={{"g",125000000}},reps={{2161,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:427:260173:vendor
    -- TT-164 documented farm locations (historical reports, no live spawn guarantee): Documented Hexthralled farming route, Falconer drop confirmed: https://www.wowhead.com/item=163574/chewed-on-reins-of-the-terrified-pack-mule
    {ref="4:428",spell=260174,kind="zone_drop",scope="conditional_solo_zone_farming",rewardItem=163574,zoneMap=896,points={{896,28.80,31.87},{896,27.42,24.30},{896,29.00,20.80},{896,34.13,17.30},{896,28.28,25.64},{896,27.57,27.90},{896,29.83,18.00},{896,35.49,13.00},{896,29.79,27.63},{896,31.62,21.23},{896,33.20,20.85},{896,30.44,20.64},{896,29.25,22.31}}}, -- PROW 4:428:260174:zone_drop
    -- TT-164 documented farm locations (historical reports, no live spawn guarantee): Brineworks, eligible shipwright/cannoneer/strikesmith mobs: https://wow.gg/guides/goldenmanes-reins-mount-guide
    {ref="4:438",spell=260175,kind="zone_drop",scope="conditional_solo_zone_farming",rewardItem=163573,zoneMap=942,points={{942,69.5,50.4}}}, -- PROW 4:438:260175:zone_drop
    {ref="2:88",spell=261437,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=161134,profession=202,exp=8}, -- PROW 2:88:261437:craft_observed
    {ref="4:418",spell=266925,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=148922,item=166745,points={{1161,66,32.2}},costs={{"c",1710,1000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:418:266925:vendor
    {ref="4:442",spell=266925,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=148923,item=166745,points={{1165,44.4,94.4}},costs={{"c",1710,1000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:442:266925:vendor
    {ref="2:50",spell=270562,kind="class_unlock",scope="solo_scope_not_yet_individually_verified",requiredClass=2,minLevel=10,races={34}}, -- PROW 2:50:270562:class_unlock
    {ref="2:53",spell=270564,kind="class_unlock",scope="solo_scope_not_yet_individually_verified",requiredClass=2,minLevel=10,races={3}}, -- PROW 2:53:270564:class_unlock
    {ref="4:443",spell=275837,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=131287,item=161665,points={{1164,67.2,71.7}},costs={{"g",125000000}},reps={{2103,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:443:275837:vendor
    {ref="4:455",spell=275838,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=135459,item=161666,points={{863,39.1,79.4}},costs={{"g",900000000}},reps={{2156,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:455:275838:vendor
    {ref="4:460",spell=275840,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=135804,item=161667,points={{864,56.7,49.7}},costs={{"g",900000000}},reps={{2158,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:460:275840:vendor
    {ref="4:456",spell=275841,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=135459,item=161774,points={{863,39.1,79.4}},costs={{"g",125000000}},reps={{2156,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:456:275841:vendor
    {ref="4:426",spell=275859,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=135815,item=161908,points={{896,37.8,49}},costs={{"g",900000000}},reps={{2161,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:426:275859:vendor
    {ref="4:437",spell=275866,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=135800,item=161909,points={{942,59.2,69.3}},costs={{"g",900000000}},reps={{2162,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:437:275866:vendor
    {ref="4:420",spell=275868,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=135808,item=161879,points={{1161,67.5,21.5}},costs={{"g",900000000}},reps={{2160,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:420:275868:vendor
    {ref="2:89",spell=278803,kind="fishing_source",scope="solo_scope_not_yet_individually_verified",rewardItem=163131,maps={862,863,864,895,896,942,1462},group="searay",detail="Fish eligible coastal waters around Kul Tiras or Zandalar, including Mechagon; no Nazjatar.",exp=8}, -- PROW 2:89:278803:fishing_source
    {ref="4:423",spell=288506,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=148927,item=166436,points={{1161,66.8,25.7}},costs={{"c",1717,350}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:423:288506:vendor
    {ref="4:449",spell=288506,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=148924,item=166436,points={{1165,51.22,95.08}},costs={{"c",1716,350}},reps={},factions={"Horde"},classes={},races={},remote=false}, -- PROW 4:449:288506:vendor
    {ref="4:417",spell=288711,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=148922,item=166471,points={{1161,66,32.2}},costs={{"c",1710,500}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:417:288711:vendor
    {ref="4:441",spell=288711,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=148923,item=166471,points={{1165,44.4,94.4}},costs={{"c",1710,500}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:441:288711:vendor
    {ref="4:447",spell=288714,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=148924,item=166469,points={{1165,51.22,95.08}},costs={{"c",1716,750}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:447:288714:vendor
    {ref="4:448",spell=288735,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=148924,item=166464,points={{1165,51.22,95.08}},costs={{"c",1716,200}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:448:288735:vendor
    {ref="4:421",spell=288736,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=148927,item=166465,points={{1161,66.8,25.7}},costs={{"c",1717,200}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:421:288736:vendor
    {ref="4:422",spell=288740,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=148927,item=166463,points={{1161,66.8,25.7}},costs={{"c",1717,750}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:422:288740:vendor
    {ref="2:58",spell=290608,kind="class_unlock",scope="solo_scope_not_yet_individually_verified",requiredClass=2,minLevel=10,races={31}}, -- PROW 2:58:290608:class_unlock
    {ref="4:474",spell=291538,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=153512,item=167170,points={{1355,49.1,62.2}},costs={{"c",1721,250}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:474:291538:vendor
    {ref="4:471",spell=292407,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=153509,item=167167,points={{1355,37.8,55.8}},costs={{"c",1721,250}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:471:292407:vendor
    {ref="4:430",spell=294143,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=167751,profession=2720,special=true,recipe=294193}, -- PROW 4:430:294143:craft_observed
    {ref="4:470",spell=300150,kind="residual_action",rule="fabious",rewardItem=169201,zoneMap=1355,material=122674,points={{1355,26.1,29.7},{1355,38.2,9.6},{1355,38.8,53},{1355,48.8,85.2},{1355,75.6,51.6}}}, -- PROW 4:470:300150:residual_action
    {ref="4:472",spell=300151,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=154653,item=169203,points={{1355,38.1,55.4}},costs={{"i",168802,150}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:472:300151:vendor
    {ref="4:473",spell=300151,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=154652,item=169203,points={{1355,48.8,60.6}},costs={{"i",168802,150}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:473:300151:vendor
    {ref="4:475",spell=300153,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=152084,item=169202,points={{1355,39.1,54.4},{1355,47,61.5}},costs={{"i",170100,1},{"i",169780,2},{"i",169783,4}},reps={},factions={},classes={},races={},remote=false}, -- PROW 4:475:300153:vendor
    {ref="4:482",spell=312767,kind="residual_action",rule="dream_catcher",rewardItem=180728,material=178675,zoneMap=1565,flag=60306,points={{1565,62.5,51.6}},exp=9}, -- PROW 4:482:312767:residual_action
    {ref="4:97",spell=316340,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=155496,item=174770,points={{1473,46.2,64}},costs={{"c",1719,100000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:97:316340:vendor
    {ref="1:176",spell=316637,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=174836,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:176:316637:vendor
    {ref="4:485",spell=318051,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=163714,item=180748,points={{1565,43,47}},costs={{"c",1813,5000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:485:318051:vendor
    {ref="4:476",spell=332245,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=162447,item=180415,points={{1565,59.6,52.9}},costs={{"c",1885,5},{"c",1813,5000}},reps={{2464,4}},factions={},classes={},races={},remote=false}, -- PROW 4:476:332245:vendor
    {ref="4:483",spell=332252,kind="local_source",scope="solo_scope_not_yet_individually_verified",rule="maze",rewardItem=180727,target=171699,zoneMap=1565,flag=61192,points={{1565,31,54.5}},detail="Start Oaken Assembly at 31,54.5. Follow blue lanterns in order: left 29.6,56.3; right 29.8,57.8; left 29.2,58.5; right 28.9,58.8; forward 28.1,58.1; straight to tame gladerunner. Defeat Shizgher then click Runner. Restart from entrance if invalidated; no proximity-based completion."}, -- PROW 4:483:332252:local_source
    {ref="4:479",spell=332256,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=158556,item=180729,points={{1565,48.4,50.4},{1701,59.6,31.8}},reps={{2465,42000}},factions={},classes={},races={},remote=false}, -- PROW 4:479:332256:vendor
    {ref="4:516",spell=332484,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=173003,item=182082,points={{1536,50.6,53.4}},reps={{2410,42000}},factions={},classes={},races={},remote=false}, -- PROW 4:516:332484:vendor
    {ref="4:518",spell=332923,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=173705,item=182954,points={{1525,73,52}},costs={{"c",1816,2000}},reps={{2439,42000}},factions={},classes={},races={},remote=false}, -- PROW 4:518:332923:vendor
    {ref="4:484",spell=334352,kind="local_source",scope="solo_scope_not_yet_individually_verified",rule="material",rewardItem=180731,target=355041,zoneMap=1565,flag=61074,materials={{180753,1}},points={{1565,63.8,37.5}},detail="Bring the owned Gardening Toolkit to Twinklestar for Moonsight; inspect Cache of the Moon behind him."}, -- PROW 4:484:334352:local_source
    {ref="1:180",spell=334482,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=192557,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:180:334482:vendor
    -- TT-164 documented farm locations (historical reports, no live spawn guarantee): Neonate Bonetooths and Diseased Galescreamers: https://trueendgame.com/callow-flayedwing/ ; https://www.wowhead.com/item=184104/blight-touched-egg
    {ref="4:517",spell=336038,kind="incubation",scope="conditional_solo_inventory_and_farm",egg=184104,hatched=184103,zoneMap=1536,eggFamily="blight",points={{1536,44.2,51.4},{1536,57,71}}}, -- PROW 4:517:336038:incubation
    {ref="4:522",spell=339588,kind="progress_family",rule="blanchy",rewardItem=182614,zoneMap=1525,flag=62107,finalQuest=62050,points={{1525,63.1,43.1}},npc=173468}, -- PROW 4:522:339588:progress_family
    {ref="1:177",spell=340068,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=182717,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:177:340068:vendor
    {ref="4:477",spell=340503,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=162447,item=183053,points={{1565,59.6,52.9}},costs={{"c",1885,5},{"c",1813,5000}},reps={{2464,4}},factions={},classes={},races={},remote=true}, -- PROW 4:477:340503:vendor
    {ref="4:523",spell=341639,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=156822,item=183518,points={{1525,61.4,63.8}},costs={{"g",300000000}},reps={{2413,3000},{2413,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:523:341639:vendor
    {ref="4:489",spell=342334,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=160470,item=183740,points={{1533,52.2,47}},reps={{2407,42000}},factions={},classes={},races={},remote=false}, -- PROW 4:489:342334:vendor
    {ref="4:540",spell=342668,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187666,profession=2819,special=true}, -- PROW 4:540:342668:craft_observed
    {ref="4:547",spell=342671,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187639,profession=2819,special=true}, -- PROW 4:547:342671:craft_observed
    {ref="4:556",spell=342678,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187660,profession=2819,special=true}, -- PROW 4:556:342678:craft_observed
    {ref="4:506",spell=343550,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=179321,item=186480,points={{1961,63.5,23.3}},costs={{"c",1767,1000}},reps={{2470,42000}},factions={},classes={},races={},remote=false}, -- PROW 4:506:343550:vendor
    {ref="4:552",spell=346719,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187669,profession=2819,special=true}, -- PROW 4:552:346719:craft_observed
    {ref="4:504",spell=347251,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=178257,item=186648,points={{1961,61.6,21.7}},costs={{"c",1931,5000}},reps={{2472,6}},factions={},classes={},races={},remote=true}, -- PROW 4:504:347251:vendor
    {ref="4:598",spell=349935,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=200564,item=204382,points={{2151,34.1,60}},costs={{"c",2118,100000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:598:349935:vendor
    {ref="4:621",spell=350219,kind="residual_action",rule="magmashell",rewardItem=192777,zoneMap=2022,material=201883,points={{2022,71,25},{2022,71.8,25.1}}}, -- PROW 4:621:350219:residual_action
    {ref="4:530",spell=352309,kind="owned_cache",scope="solo_scope_not_yet_individually_verified",rewardItem=185973,container=185972}, -- PROW 4:530:352309:owned_cache
    {ref="4:580",spell=352926,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=199425,item=192800,points={{2085,61.2,46.8}},costs={{"c",2118,3000},{"i",202039,150}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:580:352926:vendor
    {ref="4:508",spell=353858,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=179321,item=186495,points={{1961,63.5,23.3}},costs={{"c",1767,1000}},reps={{2470,42000}},factions={},classes={},races={},remote=false}, -- PROW 4:508:353858:vendor
    {ref="4:509",spell=353873,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=179321,item=186477,points={{1961,63.5,23.3}},costs={{"c",1767,1000}},reps={{2470,42000}},factions={},classes={},races={},remote=false}, -- PROW 4:509:353873:vendor
    {ref="4:507",spell=353885,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=179321,item=186490,points={{1961,63.5,23.3}},costs={{"c",1767,1000}},reps={{2470,42000}},factions={},classes={},races={},remote=false}, -- PROW 4:507:353885:vendor
    {ref="4:505",spell=354356,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=179321,item=186647,points={{1961,63.5,23.3}},costs={{"c",1767,5000}},reps={{2470,21000}},factions={},classes={},races={},remote=true}, -- PROW 4:505:354356:vendor
    {ref="4:501",spell=354358,kind="local_source",scope="solo_scope_not_yet_individually_verified",rule="feed",rewardItem=186646,target=180063,zoneMap=1961,materials={{187153,10}},points={{1961,42.8,32.7}},detail="Feed owned Tasty Mawshrooms to Darkmaul; cumulative total is ten. Use actual interaction progress, not bag count as previously fed count.",farm="Collect Tasty Mawshrooms from available Invasive Mawshroom treasures. Daily availability and cumulative fed progress must be checked."}, -- PROW 4:501:354358:local_source
    {ref="4:502",spell=354361,kind="local_source",scope="solo_scope_not_yet_individually_verified",rule="feed",rewardItem=186651,target=179871,zoneMap=1961,materials={{187054,10}},points={{1961,25.7,51.1}},detail="Return owned Lost Razorwing Eggs at the nest; cumulative total is ten. Use actual interaction progress, not bag count as returned count.",farm="Obtain Lost Razorwing Eggs from eligible Korthia mobs; check current loot and daily availability. No fixed rate."}, -- PROW 4:502:354361:local_source
    {ref="1:178",spell=358319,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=187525,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:178:358319:vendor
    {ref="4:562",spell=359229,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=182257,item=187629,points={{1970,34.8,64.1}},costs={{"c",1813,5000}},reps={{2478,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:562:359229:vendor
    {ref="4:537",spell=359230,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187630,profession=2819,special=true}, -- PROW 4:537:359230:craft_observed
    {ref="4:538",spell=359231,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187631,profession=2819,special=true}, -- PROW 4:538:359231:craft_observed
    {ref="4:533",spell=359232,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187632,profession=2819,special=true}, -- PROW 4:533:359232:craft_observed
    {ref="4:561",spell=359276,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=182257,item=187640,points={{1970,34.8,64.1}},costs={{"c",1813,5000}},reps={{2478,21000}},factions={},classes={},races={},remote=true}, -- PROW 4:561:359276:vendor
    {ref="4:551",spell=359277,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187641,profession=2819,special=true}, -- PROW 4:551:359277:craft_observed
    {ref="4:539",spell=359278,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187638,profession=2819,special=true}, -- PROW 4:539:359278:craft_observed
    {ref="4:535",spell=359364,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187663,profession=2819,special=true}, -- PROW 4:535:359364:craft_observed
    {ref="4:536",spell=359366,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187665,profession=2819,special=true}, -- PROW 4:536:359366:craft_observed
    {ref="4:541",spell=359367,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187664,profession=2819,special=true}, -- PROW 4:541:359367:craft_observed
    {ref="4:546",spell=359372,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187667,profession=2819,special=true}, -- PROW 4:546:359372:craft_observed
    {ref="4:549",spell=359373,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187668,profession=2819,special=true}, -- PROW 4:549:359373:craft_observed
    {ref="4:534",spell=359376,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187670,profession=2819,special=true}, -- PROW 4:534:359376:craft_observed
    {ref="4:555",spell=359377,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187671,profession=2819,special=true}, -- PROW 4:555:359377:craft_observed
    {ref="4:553",spell=359378,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187672,profession=2819,special=true}, -- PROW 4:553:359378:craft_observed
    {ref="4:542",spell=359401,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187677,profession=2819,special=true}, -- PROW 4:542:359401:craft_observed
    {ref="4:554",spell=359402,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187678,profession=2819,special=true}, -- PROW 4:554:359402:craft_observed
    {ref="4:545",spell=359403,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187679,profession=2819,special=true}, -- PROW 4:545:359403:craft_observed
    {ref="1:179",spell=359407,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=187682,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:179:359407:vendor
    {ref="4:594",spell=359409,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=199448,item=198871,points={{2024,14,49.6}},costs={{"i",195502,1},{"i",195496,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:594:359409:vendor
    {ref="4:543",spell=359413,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=187683,profession=2819,special=true}, -- PROW 4:543:359413:craft_observed
    {ref="4:592",spell=359622,kind="local_source",scope="solo_scope_not_yet_individually_verified",rule="patrol",rewardItem=201440,target=195353,zoneMap=2024,points={{2024,25.8,46.7},{2024,26.3,44.9},{2024,27.7,44.4},{2024,27.9,48.1},{2024,29.8,46.2}},detail="Check Breezebiter's cave approach and actual airborne patrol; ordinary respawn is not a daily lockout."}, -- PROW 4:592:359622:local_source
    {ref="2:55",spell=363613,kind="class_unlock",scope="solo_scope_not_yet_individually_verified",requiredClass=2,minLevel=10,races={30}}, -- PROW 2:55:363613:class_unlock
    {ref="4:548",spell=363703,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=188809,profession=2819,special=true}, -- PROW 4:548:363703:craft_observed
    {ref="4:550",spell=363706,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=188810,profession=2819,special=true}, -- PROW 4:550:363706:craft_observed
    {ref="4:544",spell=367673,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=190580,profession=2819,special=true}, -- PROW 4:544:367673:craft_observed
    {ref="4:560",spell=368128,kind="local_source",scope="solo_scope_not_yet_individually_verified",rule="chest",rewardItem=190766,target=375363,zoneMap=1970,points={{1970,46.1,24.1},{1970,46.4,5.1},{1970,46.6,26.8},{1970,46.8,12.3},{1970,48.8,42.4},{1970,50.2,44.6},{1970,57.6,23},{1970,58.4,40.3},{1970,60.1,32.3},{1970,60.9,19.7},{1970,61,16.5},{1970,63.3,21},{1970,66.6,32.1},{1970,67.6,29.5}},detail="Search for the actual Mawsworn supply chest. Random mount reward; no guaranteed spawn, reset or drop rate."}, -- PROW 4:560:368128:local_source
    {ref="4:630",spell=371176,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=203615,item=191838,points={{2133,55.9,55.4}},costs={{"i",204727,100}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:630:371176:vendor
    {ref="4:622",spell=373859,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=191135,item=192601,points={{2022,26.4,55.4}},reps={},factions={},classes={},races={},remote=false}, -- PROW 4:622:373859:vendor
    {ref="4:628",spell=374138,kind="progress_family",rule="seething",rewardItem=192779,zoneMap=2133,flag=73410,points={{2133,32.3,39.4}}}, -- PROW 4:628:374138:progress_family
    {ref="4:596",spell=374157,kind="residual_action",rule="combine",rewardItem=192785,material=204352,quantity=50,zoneMap=2151}, -- PROW 4:596:374157:residual_action
    {ref="4:623",spell=374162,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=193310,item=192786,points={{2022,34.8,46.6}},costs={{"i",202173,1000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:623:374162:vendor
    {ref="4:607",spell=374194,kind="residual_action",rule="mammoth_pair",rewardItem=192790,exp=10}, -- PROW 4:607:374194:residual_action
    {ref="4:595",spell=376879,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=199448,item=198873,points={{2024,14,49.6}},costs={{"i",193633,1},{"i",193696,1},{"i",193708,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:595:376879:vendor
    {ref="4:602",spell=384963,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=200559,item=198808,points={{2151,35.6,59.5}},costs={{"g",800000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:602:384963:vendor
    {ref="4:615",spell=384963,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=198429,item=198808,points={{2118,45.3,61.3}},costs={{"g",800000}},reps={},factions={},classes={},races={{52,70},{52,70},{52,70},{52,70}},remote=true}, -- PROW 4:615:384963:vendor
    {ref="4:603",spell=385115,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=200559,item=198810,points={{2151,35.6,59.5}},costs={{"g",800000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:603:385115:vendor
    {ref="4:616",spell=385115,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=198429,item=198810,points={{2118,45.3,61.3}},costs={{"g",800000}},reps={},factions={},classes={},races={{52,70},{52,70},{52,70},{52,70}},remote=true}, -- PROW 4:616:385115:vendor
    {ref="4:599",spell=385131,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=200559,item=198809,points={{2151,35.6,59.5}},costs={{"g",800000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:599:385131:vendor
    {ref="4:612",spell=385131,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=198429,item=198809,points={{2118,45.3,61.3}},costs={{"g",800000}},reps={},factions={},classes={},races={{52,70},{52,70},{52,70},{52,70}},remote=true}, -- PROW 4:612:385131:vendor
    {ref="4:606",spell=385134,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=200559,item=198811,points={{2151,35.6,59.5}},costs={{"g",800000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:606:385134:vendor
    {ref="4:619",spell=385134,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=198429,item=198811,points={{2118,45.3,61.3}},costs={{"g",800000}},reps={},factions={},classes={},races={{52,70},{52,70},{52,70},{52,70}},remote=true}, -- PROW 4:619:385134:vendor
    {ref="4:593",spell=385738,kind="gated_exchange",scope="solo_scope_not_yet_individually_verified",rewardItem=201454,npc=190892,points={{2024,19,24}},costs={{"i",201420,20},{"i",201421,20},{"i",201422,20}},flag=72278,interaction=true}, -- PROW 4:593:385738:gated_exchange
    {ref="1:181",spell=387231,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=199412,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:181:387231:vendor
    {ref="4:601",spell=394216,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=200559,item=201702,points={{2151,35.6,59.5}},costs={{"g",400000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:601:394216:vendor
    {ref="4:614",spell=394216,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=198429,item=201702,points={{2118,45.3,61.3}},costs={{"g",400000}},reps={},factions={},classes={},races={{52,70},{52,70},{52,70},{52,70}},remote=true}, -- PROW 4:614:394216:vendor
    {ref="4:605",spell=394218,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=200559,item=201704,points={{2151,35.6,59.5}},costs={{"g",400000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:605:394218:vendor
    {ref="4:618",spell=394218,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=198429,item=201704,points={{2118,45.3,61.3}},costs={{"g",400000}},reps={},factions={},classes={},races={{52,70},{52,70},{52,70},{52,70}},remote=true}, -- PROW 4:618:394218:vendor
    {ref="4:600",spell=394219,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=200559,item=201720,points={{2151,35.6,59.5}},costs={{"g",400000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:600:394219:vendor
    {ref="4:613",spell=394219,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=198429,item=201720,points={{2118,45.3,61.3}},costs={{"g",400000}},reps={},factions={},classes={},races={{52,70},{52,70},{52,70},{52,70}},remote=true}, -- PROW 4:613:394219:vendor
    {ref="4:604",spell=394220,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=200559,item=201719,points={{2151,35.6,59.5}},costs={{"g",400000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:604:394220:vendor
    {ref="4:617",spell=394220,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=198429,item=201719,points={{2118,45.3,61.3}},costs={{"g",400000}},reps={},factions={},classes={},races={{52,70},{52,70},{52,70},{52,70}},remote=true}, -- PROW 4:617:394220:vendor
    {ref="1:182",spell=406637,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=204798,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:182:406637:vendor
    {ref="4:629",spell=408627,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=203615,item=205197,points={{2133,55.9,55.4}},costs={{"i",204727,400}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:629:408627:vendor
    {ref="4:627",spell=408651,kind="progress_family",rule="active_quest",rewardItem=205204,quest=74906,claimOnly=true}, -- PROW 4:627:408651:progress_family
    {ref="4:589",spell=414316,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=208346,item=206673,points={{2025,51.1,56.6}},costs={{"c",2594,3000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 4:589:414316:vendor
    {ref="4:582",spell=414323,kind="blocked",scope="solo_scope_not_yet_individually_verified",reason="No executable source predicate yet"}, -- PROW 4:582:414323:blocked
    {ref="4:588",spell=414323,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=208346,item=206674,points={{2025,51.1,56.6}},costs={{"c",2594,3000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 4:588:414323:vendor
    {ref="4:587",spell=414324,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=208343,item=206675,points={{2025,51.1,56.7}},costs={{"c",2594,3000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:587:414324:vendor
    {ref="4:584",spell=414326,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=208341,item=206676,points={{2025,51,56.7}},costs={{"c",2594,3000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:584:414326:vendor
    {ref="4:586",spell=414327,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=208347,item=206678,points={{2025,51.1,56.6}},costs={{"c",2594,3000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:586:414327:vendor
    {ref="4:585",spell=414328,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=208342,item=206679,points={{2025,51,56.6}},costs={{"c",2594,3000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:585:414328:vendor
    {ref="4:583",spell=414334,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=208338,item=206680,points={{2025,51,56.7}},costs={{"c",2594,3000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:583:414334:vendor
    {ref="1:183",spell=422486,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=209060,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:183:422486:vendor
    {ref="4:566",spell=423871,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=211265,item=209947,points={{2200,59.8,16.9}},costs={{"i",211376,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:566:423871:vendor
    {ref="4:569",spell=423877,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=211265,item=209950,points={{2200,59.8,16.9}},costs={{"i",211376,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:569:423877:vendor
    {ref="4:565",spell=424476,kind="residual_action",rule="cache",rewardItem=210059,container=210218}, -- PROW 4:565:424476:residual_action
    {ref="4:567",spell=424479,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=211265,item=210058,points={{2200,59.8,16.9}},costs={{"i",211376,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:567:424479:vendor
    {ref="4:568",spell=424482,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=211265,item=210057,points={{2200,59.8,16.9}},costs={{"i",211376,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:568:424482:vendor
    {ref="4:571",spell=426955,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=211265,item=210769,points={{2200,59.8,16.9}},costs={{"i",211376,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:571:426955:vendor
    {ref="4:570",spell=427043,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=211265,item=210775,points={{2200,59.8,16.9}},costs={{"i",211376,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:570:427043:vendor
    {ref="1:184",spell=434462,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=213438,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:184:434462:vendor
    {ref="4:645",spell=447057,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=223728,item=221753,points={{2339,39.1,24}},costs={{"c",2815,11375}},reps={{2590,23}},factions={},classes={},races={},remote=true}, -- PROW 4:645:447057:vendor
    {ref="4:647",spell=447151,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=226205,item=223153,points={{2248,74.4,45.2}},costs={{"i",225557,900}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:647:447151:vendor
    {ref="4:666",spell=447176,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=221390,item=222989,points={{2214,43.1,32.9}},costs={{"c",2815,11375}},reps={{2594,23}},factions={},classes={},races={},remote=true}, -- PROW 4:666:447176:vendor
    {ref="4:635",spell=447185,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=223750,item=223264,points={{2255,55.3,41.2}},costs={{"c",3056,3940}},reps={{2600,23}},factions={},classes={},races={},remote=true}, -- PROW 4:635:447185:vendor
    {ref="4:634",spell=447957,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=223750,item=223274,points={{2255,55.3,41.2}},costs={{"c",3056,2815}},reps={{2600,22}},factions={},classes={},races={},remote=true}, -- PROW 4:634:447957:vendor
    {ref="2:90",spell=448186,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=221967,profession=202,exp=11}, -- PROW 2:90:448186:craft_observed
    {ref="4:664",spell=448188,kind="advanced_family",rule="machine_weekly",quest=83333,zoneMap=2214,points={{2214,47.51,31.99}},exp=11}, -- PROW 4:664:448188:advanced_family
    {ref="4:633",spell=448680,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=224734,item=223276,points={{2255,56.4,43.3}},costs={{"c",3056,2020}},reps={{2601,8}},factions={},classes={},races={},remote=true}, -- PROW 4:633:448680:vendor
    {ref="4:632",spell=448685,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=224729,item=223278,points={{2255,55.9,42.1}},costs={{"c",3056,2020}},reps={{2605,8}},factions={},classes={},races={},remote=false}, -- PROW 4:632:448685:vendor
    {ref="4:636",spell=448689,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=224733,item=223279,points={{2255,45,16.7}},costs={{"c",3056,2020}},reps={{2607,8}},factions={},classes={},races={},remote=false}, -- PROW 4:636:448689:vendor
    {ref="4:640",spell=448939,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=213145,item=223314,points={{2215,41.3,53.1},{2215,42.4,55}},costs={{"c",2815,11375}},reps={{2570,23}},factions={},classes={},races={},remote=true}, -- PROW 4:640:448939:vendor
    {ref="4:639",spell=448978,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=213145,item=223317,points={{2215,41.3,53.1},{2215,42.4,55}},costs={{"c",2815,8125}},reps={{2570,21}},factions={},classes={},races={},remote=true}, -- PROW 4:639:448978:vendor
    {ref="4:638",spell=448979,kind="residual_action",rule="cache",rewardItem=223318,container=228741}, -- PROW 4:638:448979:residual_action
    {ref="4:665",spell=449269,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=221390,item=223505,points={{2214,43.1,32.9}},costs={{"c",2815,8125}},reps={{2594,19}},factions={},classes={},races={},remote=true}, -- PROW 4:665:449269:vendor
    {ref="4:644",spell=449418,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=223728,item=223571,points={{2339,39.1,24}},costs={{"c",2815,8125}},reps={{2590,18}},factions={},classes={},races={},remote=true}, -- PROW 4:644:449418:vendor
    {ref="2:54",spell=453785,kind="class_unlock",scope="solo_scope_not_yet_individually_verified",requiredClass=2,minLevel=10,races={84,85}}, -- PROW 2:54:453785:class_unlock
    {ref="1:185",spell=458335,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=226357,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:185:458335:vendor
    {ref="4:673",spell=465999,kind="gated_exchange",scope="solo_scope_not_yet_individually_verified",rewardItem=229935,npc=231406,points={{2346,39.2,22.2}},costs={{"c",2815,8125}},reps={{2673,42000}}}, -- PROW 4:673:465999:gated_exchange
    {ref="4:669",spell=466002,kind="gated_exchange",scope="solo_scope_not_yet_individually_verified",rewardItem=229936,npc=231409,points={{2346,43.6,50.8}},costs={{"c",2815,8125}},reps={{2653,15}}}, -- PROW 4:669:466002:gated_exchange
    {ref="4:679",spell=466013,kind="gated_exchange",scope="solo_scope_not_yet_individually_verified",rewardItem=229946,npc=231407,points={{2346,53.3,72.7}},costs={{"c",2815,11375}},reps={{2671,42000}}}, -- PROW 4:679:466013:gated_exchange
    {ref="4:670",spell=466016,kind="gated_exchange",scope="solo_scope_not_yet_individually_verified",rewardItem=229944,npc=231409,points={{2346,43.6,50.8}},costs={{"c",2815,11375}},reps={{2653,19}}}, -- PROW 4:670:466016:gated_exchange
    {ref="4:686",spell=466017,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=228286,item=229941,points={{2346,43,82.8}},costs={{"i",234741,25}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:686:466017:vendor
    {ref="4:672",spell=466018,kind="gated_exchange",scope="solo_scope_not_yet_individually_verified",rewardItem=229950,npc=231396,points={{2346,30.8,38.2}},costs={{"c",2815,11375}},reps={{2669,21000}},previous={86961}}, -- PROW 4:672:466018:gated_exchange
    {ref="4:675",spell=466019,kind="gated_exchange",scope="solo_scope_not_yet_individually_verified",rewardItem=229948,npc=231405,points={{2346,63.4,16.7}},costs={{"c",2815,8125}},reps={{2675,42000}}}, -- PROW 4:675:466019:gated_exchange
    {ref="4:683",spell=466020,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=234776,item=229949,points={{2346,25.8,38.1}},reps={},factions={},classes={},races={},remote=false}, -- PROW 4:683:466020:vendor
    {ref="4:684",spell=466021,kind="advanced_family",rule="shipping_streak",faction=2653,renown=8,buff=1222389,zoneMap=2346,exp=11}, -- PROW 4:684:466021:advanced_family
    {ref="4:685",spell=466023,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=228286,item=229952,points={{2346,43,82.8}},costs={{"i",234741,25}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:685:466023:vendor
    {ref="4:687",spell=466025,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=228286,item=229954,points={{2346,43,82.8}},costs={{"i",234741,25}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:687:466025:vendor
    {ref="4:677",spell=466028,kind="gated_exchange",scope="solo_scope_not_yet_individually_verified",rewardItem=229956,npc=231408,points={{2346,27.5,72.8}},costs={{"c",2815,11375}},reps={{2677,42000}}}, -- PROW 4:677:466028:gated_exchange
    {ref="2:99",spell=466133,kind="vendor",scope="solo_scope_not_yet_individually_verified",exp=11,npc=226250,item=229974,points={{2339,47.6,45}},costs={{"c",2815,10000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 2:99:466133:vendor
    {ref="4:663",spell=473137,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=234390,item=233058,points={{2369,70,48.4}},costs={{"c",3090,10000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:663:473137:vendor
    {ref="1:187",spell=1217235,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=235549,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:187:1217235:vendor
    {ref="2:91",spell=1218317,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=235712,profession=755,exp=11}, -- PROW 2:91:1218317:craft_observed
    {ref="1:186",spell=1221694,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=237141,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:186:1221694:vendor
    {ref="4:656",spell=1223187,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=235252,item=237484,points={{2472,40.6,29.2}},costs={{"c",2815,11375}},reps={{2658,19}},factions={},classes={},races={},remote=true}, -- PROW 4:656:1223187:vendor
    {ref="4:637",spell=1226421,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=240852,item=238829,points={{2215,28.3,56.2}},costs={{"c",2815,8125}},reps={{2688,9}},factions={},classes={},races={},remote=true}, -- PROW 4:637:1226421:vendor
    {ref="4:642",spell=1228865,kind="owned_cache",scope="solo_scope_not_yet_individually_verified",rewardItem=239563,container=239546}, -- PROW 4:642:1228865:owned_cache
    {ref="4:658",spell=1233518,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=241624,item=242717,points={{2371,50.4,36.3}},costs={{"c",3303,10}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:658:1233518:vendor
    {ref="4:655",spell=1233546,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=235252,item=242729,points={{2472,40.6,29.2}},costs={{"c",2815,8125}},reps={{2658,15}},factions={},classes={},races={},remote=true}, -- PROW 4:655:1233546:vendor
    {ref="4:657",spell=1233547,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=241624,item=242730,points={{2371,50.4,36.3}},costs={{"c",3303,7}},reps={},factions={},classes={},races={},remote=true}, -- PROW 4:657:1233547:vendor
    {ref="4:653",spell=1241070,kind="residual_action",rule="combine",rewardItem=246159,material=246240,quantity=20}, -- PROW 4:653:1241070:residual_action
    {ref="2:100",spell=1241263,kind="vendor",scope="solo_scope_not_yet_individually_verified",exp=11,npc=226250,item=246237,points={{2339,47.6,45}},costs={{"c",2815,10000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 2:100:1241263:vendor
    {ref="4:696",spell=1243593,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=240407,item=246734,points={{2413,50.9,50.7}},costs={{"c",3316,6000}},reps={{2704,16}},factions={},classes={},races={},remote=true}, -- PROW 4:696:1243593:vendor
    {ref="1:188",spell=1245517,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=247822,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:188:1245517:vendor
    {ref="1:189",spell=1246781,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=248248,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:189:1246781:vendor
    {ref="4:729",spell=1251630,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=240279,item=250889,points={{2437,45.9,65.9}},costs={{"c",3316,8000}},reps={{2696,19}},factions={},classes={},races={},remote=true}, -- PROW 4:729:1251630:vendor
    {ref="5:865",spell=1251680,kind="advanced_family",rule="trading_offer",exp=12}, -- PROW 5:865:1251680:advanced_family
    {ref="5:864",spell=1251689,kind="advanced_family",rule="trading_offer",exp=12}, -- PROW 5:864:1251689:advanced_family
    {ref="4:697",spell=1253929,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=240407,item=252014,points={{2413,50.9,50.7}},costs={{"c",3316,8000}},reps={{2704,19}},factions={},classes={},races={},remote=true}, -- PROW 4:697:1253929:vendor
    {ref="4:704",spell=1253938,kind="local_source",scope="solo_scope_not_yet_individually_verified",rule="treasure",rewardItem=252017,target=614483,zoneMap=2413,flag=93587,materials={{260531,150}},points={{2413,40.6,28}},detail="Check exact sporeglider treasure with all 150 recorded items in bags; verify actual interaction."}, -- PROW 4:704:1253938:local_source
    {ref="4:705",spell=1260354,kind="local_source",scope="solo_scope_not_yet_individually_verified",rule="interact",rewardItem=256423,target=615963,zoneMap=2413,points={{2413,41.3,67.9},{2413,46.7,67.8}},detail="Interact with Fungal Mallet in Fungara Village, then hit the gong; inspect actual treasure eligibility."}, -- PROW 4:705:1260354:local_source
    {ref="4:703",spell=1260356,kind="gated_exchange",scope="solo_scope_not_yet_individually_verified",rewardItem=256424,npc=242358,points={{2413,66.2,25.5}},costs={{"i",255826,500}},previous={90474},interaction=true}, -- PROW 4:703:1260356:gated_exchange
    {ref="4:694",spell=1261291,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=240838,item=257142,points={{2395,43.5,47.4}},costs={{"c",3316,8000}},reps={{2710,19}},factions={},classes={},races={},remote=true}, -- PROW 4:694:1261291:vendor
    {ref="4:693",spell=1261322,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=240838,item=257154,points={{2395,43.5,47.4}},costs={{"c",3316,6000}},reps={{2710,17}},factions={},classes={},races={},remote=true}, -- PROW 4:693:1261322:vendor
    {ref="4:724",spell=1261334,kind="progress_family",rule="owned_container",rewardItem=257180,container=260940}, -- PROW 4:724:1261334:progress_family
    {ref="4:728",spell=1261357,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=240279,item=257219,points={{2437,45.9,65.9}},costs={{"c",3316,6000}},reps={{2696,17}},factions={},classes={},races={},remote=true}, -- PROW 4:728:1261357:vendor
    {ref="4:733",spell=1261360,kind="local_source",scope="solo_scope_not_yet_individually_verified",rule="treasure",rewardItem=257223,target=539046,zoneMap=2437,flag=90793,previous={93560},materials={{259223,1},{259221,1},{259220,1},{259219,1}},points={{2437,46.8,81.9}},detail="Check Honored Warrior's Cache with four distinct recorded items and completed unlock quest."}, -- PROW 4:733:1261360:local_source
    {ref="4:734",spell=1261576,kind="local_source",scope="solo_scope_not_yet_individually_verified",rule="treasure",rewardItem=257444,target=539047,zoneMap=2437,flag=90794,materials={{259361,1000}},points={{2437,44.7,44.1}},detail="Check exact treasure with 1,000 recorded items in bags; verify actual interaction."}, -- PROW 4:734:1261576:local_source
    {ref="4:725",spell=1261579,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=248328,item=257445,points={{2405,52.6,72.9}},costs={{"c",3316,6000}},reps={{2699,17}},factions={},classes={},races={},remote=true}, -- PROW 4:725:1261579:vendor
    {ref="4:727",spell=1261583,kind="local_source",scope="solo_scope_not_yet_individually_verified",rule="treasure",rewardItem=257446,target=605169,zoneMap=2405,flag=93237,points={{2405,49.9,79.3}},detail="Check final Clutch of Predaxas treasure and avoid cave lightning; actual preceding puzzle stage may still be required."}, -- PROW 4:727:1261583:local_source
    {ref="4:723",spell=1261584,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=258328,item=257447,points={{2444,39.3,81}},costs={{"c",3316,6000}},reps={{2770,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:723:1261584:vendor
    {ref="4:722",spell=1261585,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=258328,item=257448,points={{2444,39.3,81}},costs={{"c",3316,6000}},reps={{2770,42000}},factions={},classes={},races={},remote=true}, -- PROW 4:722:1261585:vendor
    {ref="4:726",spell=1266702,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=248328,item=260696,points={{2405,52.6,72.9}},costs={{"c",3316,8000}},reps={{2699,19}},factions={},classes={},races={},remote=true}, -- PROW 4:726:1266702:vendor
    {ref="2:106",spell=1268919,kind="residual_action",rule="local_object",rewardItem=262496,object=655978,zoneMap=2635,flag=96802,points={{2635,60.4,68.2}},instruction="Check the recorded chest interaction in the actual interior; do not infer prior delve completion or solo access.",exp=12}, -- PROW 2:106:1268919:residual_action
    {ref="2:104",spell=1268926,kind="vendor",scope="solo_scope_not_yet_individually_verified",exp=12,npc=242398,item=262502,points={{2393,52.8,77.9}},costs={{"c",2803,10000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 2:104:1268926:vendor
    {ref="2:93",spell=1287359,kind="craft_observed",scope="solo_scope_not_yet_individually_verified",rewardItem=270058,profession=165,exp=12}, -- PROW 2:93:1287359:craft_observed
    {ref="1:192",spell=1296731,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=275440,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:192:1296731:vendor
    {ref="1:190",spell=1296734,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=275442,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:190:1296734:vendor
    {ref="1:191",spell=1296756,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=275444,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:191:1296756:vendor
    {ref="1:194",spell=1296758,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=275445,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:194:1296758:vendor
    {ref="1:193",spell=1296759,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=275446,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:193:1296759:vendor
    {ref="1:195",spell=1296760,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=197711,item=275447,points={{2393,42.1,58.8}},costs={{"i",279396,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 1:195:1296760:vendor
    {ref="4:711",spell=1297216,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=257598,item=275653,points={{2512,51.6,49.8}},costs={{"c",3546,2500}},reps={{2773,5}},factions={},classes={},races={},remote=true}, -- PROW 4:711:1297216:vendor
    {ref="4:709",spell=1297217,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=272751,item=275654,points={{2509,51.2,62.4}},costs={{"c",3448,10000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 4:709:1297217:vendor
    {ref="2:105",spell=1298808,kind="vendor",scope="solo_scope_not_yet_individually_verified",exp=12,npc=242399,item=276162,points={{2393,52.5,78.9}},costs={{"c",3316,10}},reps={},factions={},classes={},races={},remote=true}, -- PROW 2:105:1298808:vendor
    {ref="4:714",spell=1299963,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=268228,item=276551,points={{2512,58.8,45}},costs={{"c",3316,8000}},reps={{2772,19}},factions={},classes={},races={},remote=true}, -- PROW 4:714:1299963:vendor
    {ref="4:713",spell=1300778,kind="vendor",scope="solo_scope_not_yet_individually_verified",npc=268228,item=276802,points={{2512,58.8,45}},costs={{"c",3316,6000}},reps={{2772,17}},factions={},classes={},races={},remote=true}, -- PROW 4:713:1300778:vendor
    {ref="5:866",spell=1314168,kind="advanced_family",rule="trading_offer",exp=12}, -- PROW 5:866:1314168:advanced_family
    {ref="5:863",spell=1314169,kind="advanced_family",rule="trading_bonus",rewardItem=282649,exp=12}, -- PROW 5:863:1314169:advanced_family
    {ref="4:102",spell=17229,kind="quest",scope="conditional_solo_prerequisite_review",quest=29034,condition="Alliance Get Them While They're Young from Rivern Frostwind; Horde poison exposure then Venomhide Eggs (four eggs) from Mor'vek. Final quest IDs already sourced 29034/13906; 20 whiskers/teeth respectively, 20 Runecloth, 20 Rugged Leather; Horde 80g verified; Alliance current gold requirement not reverified. One offered daily per day, track actual quest availability and inventory, not assumed elapsed days. Current faction counterpart collection and intermediate IDs/coordinates remain to reconcile."}, -- PROW 4:102:17229:quest
    {ref="2:112",spell=41513,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=11111,rewardItem=32857,choiceGroup="netherwing",points={{111,67.6,18.4}},exp=2}, -- PROW 2:112:41513:free_claim
    {ref="2:118",spell=41513,kind="vendor",scope="conditional_solo_prerequisite_review",exp=2,npc=23489,item=32857,points={{104,65.6,85.9}},costs={{"g",2000000}},reps={{1015,42000}},factions={},classes={},races={},remote=false}, -- PROW 2:118:41513:vendor
    {ref="2:113",spell=41514,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=11112,rewardItem=32858,choiceGroup="netherwing",points={{111,66.8,18.4}},exp=2}, -- PROW 2:113:41514:free_claim
    {ref="2:116",spell=41514,kind="vendor",scope="conditional_solo_prerequisite_review",exp=2,npc=23489,item=32858,points={{104,65.6,85.9}},costs={{"g",2000000}},reps={{1015,42000}},factions={},classes={},races={},remote=false}, -- PROW 2:116:41514:vendor
    {ref="2:110",spell=41515,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=11109,rewardItem=32859,choiceGroup="netherwing",points={{111,67.8,17.2}},exp=2}, -- PROW 2:110:41515:free_claim
    {ref="2:117",spell=41515,kind="vendor",scope="conditional_solo_prerequisite_review",exp=2,npc=23489,item=32859,points={{104,65.6,85.9}},costs={{"g",2000000}},reps={{1015,42000}},factions={},classes={},races={},remote=false}, -- PROW 2:117:41515:vendor
    {ref="2:111",spell=41516,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=11110,rewardItem=32860,choiceGroup="netherwing",points={{111,67.8,18}},exp=2}, -- PROW 2:111:41516:free_claim
    {ref="2:119",spell=41516,kind="vendor",scope="conditional_solo_prerequisite_review",exp=2,npc=23489,item=32860,points={{104,65.6,85.9}},costs={{"g",2000000}},reps={{1015,42000}},factions={},classes={},races={},remote=false}, -- PROW 2:119:41516:vendor
    {ref="2:115",spell=41517,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=11114,rewardItem=32861,choiceGroup="netherwing",points={{111,66.6,18.6}},exp=2}, -- PROW 2:115:41517:free_claim
    {ref="2:120",spell=41517,kind="vendor",scope="conditional_solo_prerequisite_review",exp=2,npc=23489,item=32861,points={{104,65.6,85.9}},costs={{"g",2000000}},reps={{1015,42000}},factions={},classes={},races={},remote=false}, -- PROW 2:120:41517:vendor
    {ref="2:114",spell=41518,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=11113,rewardItem=32862,choiceGroup="netherwing",points={{111,66.6,17.8}},exp=2}, -- PROW 2:114:41518:free_claim
    {ref="2:121",spell=41518,kind="vendor",scope="conditional_solo_prerequisite_review",exp=2,npc=23489,item=32862,points={{104,65.6,85.9}},costs={{"g",2000000}},reps={{1015,42000}},factions={},classes={},races={},remote=false}, -- PROW 2:121:41518:vendor
    {ref="3:170",spell=43900,kind="vendor",scope="conditional_solo_prerequisite_review",npc=24510,item=33977,points={},costs={{"g",1000000}},reps={},factions={},classes={},races={},remote=false,limited=true}, -- PROW 3:170:43900:vendor
    {ref="3:172",spell=43900,kind="vendor",scope="conditional_solo_prerequisite_review",npc=24468,item=33977,points={{27,53.6,38.6}},costs={{"g",1000000}},reps={},factions={},classes={},races={},remote=false,limited=true}, -- PROW 3:172:43900:vendor
    {ref="4:179",spell=48778,kind="quest_progress",scope="conditional_solo_prerequisite_review",quest=12687}, -- PROW 4:179:48778:quest_progress
    {ref="2:223",spell=54729,kind="vendor",scope="conditional_solo_prerequisite_review",exp=7,npc=93550,item=40775,points={{647,44.2,37.5}},costs={{"g",10000000}},reps={},factions={},classes={{6},{6},{6}},races={},remote=true}, -- PROW 2:223:54729:vendor
    {ref="1:21",spell=59961,kind="advanced_family",rule="encounter_criteria",achievement=2136,exp=3,goals={{"Timely Death",602,2,false,false,"Loken",{},"Defeat Loken in at most two minutes; direct Heroic entry in Storm Peaks, no public queue.","Halls of Lightning"}}}, -- PROW 1:21:59961:advanced_family
    {ref="3:164",spell=60024,kind="blocked",scope="conditional_solo_prerequisite_review",reason="Exact outstanding criteria/action not established"}, -- PROW 3:164:60024:blocked
    {ref="2:24",spell=60025,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=2143}, -- PROW 2:24:60025:milestone
    {ref="2:22",spell=61996,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=2536}, -- PROW 2:22:61996:milestone
    {ref="2:23",spell=61997,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=2537}, -- PROW 2:23:61997:milestone
    {ref="3:270",spell=62048,kind="vendor",scope="conditional_solo_prerequisite_review",npc=158061,item=186469,points={{75,50.7,41.1}},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:270:62048:vendor
    {ref="2:123",spell=63232,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33307,item=45125,points={{118,76.4,19.2}},costs={{"c",241,100}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 2:123:63232:vendor
    {ref="2:151",spell=63635,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33554,item=45593,points={{118,76,24.4}},costs={{"c",241,100}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 2:151:63635:vendor
    {ref="2:128",spell=63636,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33310,item=45586,points={{118,76.4,19.4}},costs={{"c",241,100}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 2:128:63636:vendor
    {ref="2:148",spell=63637,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33653,item=45591,points={{118,76.2,19.2}},costs={{"c",241,100}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 2:148:63637:vendor
    {ref="2:145",spell=63638,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33650,item=45589,points={{118,76.4,19.6}},costs={{"c",241,100}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 2:145:63638:vendor
    {ref="2:142",spell=63639,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33657,item=45590,points={{118,76.2,19.2}},costs={{"c",241,100}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 2:142:63639:vendor
    {ref="2:137",spell=63640,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33553,item=45595,points={{118,76.4,24.2}},costs={{"c",241,100}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 2:137:63640:vendor
    {ref="2:131",spell=63641,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33556,item=45592,points={{118,76.2,24.4}},costs={{"c",241,100}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 2:131:63641:vendor
    {ref="2:154",spell=63642,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33557,item=45596,points={{118,76.2,23.8}},costs={{"c",241,100}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 2:154:63642:vendor
    {ref="2:134",spell=63643,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33555,item=45597,points={{118,76.4,24}},costs={{"c",241,100}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 2:134:63643:vendor
    {ref="2:122",spell=63844,kind="residual_action",rule="offer",rewardItem=45725,npcs={33307,33310,33553,33554,33555,33556,33557,33650,33653,33657},exp=3}, -- PROW 2:122:63844:residual_action
    {ref="4:101",spell=64659,kind="quest",scope="conditional_solo_prerequisite_review",quest=13906,condition="Alliance Get Them While They're Young from Rivern Frostwind; Horde poison exposure then Venomhide Eggs (four eggs) from Mor'vek. Final quest IDs already sourced 29034/13906; 20 whiskers/teeth respectively, 20 Runecloth, 20 Rugged Leather; Horde 80g verified; Alliance current gold requirement not reverified. One offered daily per day, track actual quest availability and inventory, not assumed elapsed days. Current faction counterpart collection and intermediate IDs/coordinates remain to reconcile."}, -- PROW 4:101:64659:quest
    {ref="2:143",spell=65637,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33657,item=46745,points={{118,76.2,19.2}},costs={{"c",241,5},{"g",5000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 2:143:65637:vendor
    {ref="2:149",spell=65638,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33653,item=46744,points={{118,76.2,19.2}},costs={{"c",241,5},{"g",5000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 2:149:65638:vendor
    {ref="2:155",spell=65639,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33557,item=46751,points={{118,76.2,23.8}},costs={{"c",241,5},{"g",5000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 2:155:65639:vendor
    {ref="2:124",spell=65640,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33307,item=46752,points={{118,76.4,19.2}},costs={{"c",241,5},{"g",5000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 2:124:65640:vendor
    {ref="2:132",spell=65641,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33556,item=46750,points={{118,76.2,24.4}},costs={{"c",241,5},{"g",5000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 2:132:65641:vendor
    {ref="2:146",spell=65642,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33650,item=46747,points={{118,76.4,19.6}},costs={{"c",241,5},{"g",5000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 2:146:65642:vendor
    {ref="2:129",spell=65643,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33310,item=46748,points={{118,76.4,19.4}},costs={{"c",241,5},{"g",5000000}},reps={},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 2:129:65643:vendor
    {ref="2:152",spell=65644,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33554,item=46743,points={{118,76,24.4}},costs={{"c",241,5},{"g",5000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 2:152:65644:vendor
    {ref="2:135",spell=65645,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33555,item=46746,points={{118,76.4,24}},costs={{"c",241,5},{"g",5000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 2:135:65645:vendor
    {ref="2:138",spell=65646,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=33553,item=46749,points={{118,76.4,24.2}},costs={{"c",241,5},{"g",5000000}},reps={},factions={"Horde"},classes={},races={},remote=true}, -- PROW 2:138:65646:vendor
    {ref="2:140",spell=66087,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=34881,item=46813,points={{118,76.2,19.6}},costs={{"c",241,150}},reps={{1094,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 2:140:66087:vendor
    {ref="2:157",spell=66088,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=34772,item=46814,points={{118,76.2,24}},costs={{"c",241,150}},reps={{1124,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 2:157:66088:vendor
    {ref="2:141",spell=66090,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=34881,item=46815,points={{118,76.2,19.6}},costs={{"c",241,100}},reps={{1094,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 2:141:66090:vendor
    {ref="2:158",spell=66091,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=34772,item=46816,points={{118,76.2,24}},costs={{"c",241,100}},reps={{1124,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 2:158:66091:vendor
    {ref="2:126",spell=66906,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=34885,item=47179,points={{118,69.4,23.1}},costs={{"c",241,100}},reps={},factions={},classes={{2}},races={},remote=true}, -- PROW 2:126:66906:vendor
    {ref="2:127",spell=67466,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=34885,item=47180,points={{118,69.4,23.1}},costs={{"c",241,100}},reps={},factions={},classes={},races={},remote=true}, -- PROW 2:127:67466:vendor
    {ref="4:204",spell=75207,kind="quest",scope="conditional_solo_prerequisite_review",quest=25371,rewardItem=54465,claimOnly=true,condition="Vashj'ir Seahorse: distinguish underwater zone introductory access from mount reward; use earliest incomplete visible quest, not swim-to-terminal coordinate blindly."}, -- PROW 4:204:75207:quest
    {ref="1:49",spell=88331,kind="advanced_family",rule="encounter_criteria",achievement=4845,exp=4,goals={{"No Static at All",657,2,false,false,"Asaad",{},"Defeat Asaad without receiving Static Cling; jump when he casts it if needed, or defeat him before it occurs.","The Vortex Pinnacle"}}}, -- PROW 1:49:88331:advanced_family
    {ref="1:50",spell=88335,kind="advanced_family",rule="encounter_criteria",achievement=4853,exp=4,goals={{"Parasite Evening",669,3,true,true,"Magmaw",{},"Defeat Magmaw before parasites can infect you; direct damage, check credit.","Blackwing Descent"},{"Silence is Golden",669,3,true,true,"Atramedes",{},"Defeat Atramedes without reaching the maximum sound threshold; kill quickly and avoid sound mechanics.","Blackwing Descent"},{"Full of Sound and Fury",669,3,true,true,"Chimaeron",{},"Defeat Chimaeron without dying; check the actual criterion before killing.","Blackwing Descent"},{"Heroic: Al'Akir",754,5,true,true,"Al'Akir",{{249,38.37,80.63}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Throne of the Four Winds"}}}, -- PROW 1:50:88335:advanced_family
    {ref="2:160",spell=88741,kind="vendor",scope="conditional_solo_prerequisite_review",exp=4,npc=48531,item=65356,points={},costs={{"c",391,200}},reps={{1178,42000}},factions={"Horde"},classes={},races={},remote=false}, -- PROW 2:160:88741:vendor
    {ref="2:162",spell=88741,kind="vendor",scope="conditional_solo_prerequisite_review",exp=4,npc=47328,item=65356,points={},costs={{"c",391,200}},reps={{1177,42000}},factions={"Alliance"},classes={},races={},remote=false}, -- PROW 2:162:88741:vendor
    {ref="2:163",spell=92231,kind="vendor",scope="conditional_solo_prerequisite_review",exp=4,npc=47328,item=64998,points={},costs={{"c",391,165}},reps={{1177,42000}},factions={"Alliance"},classes={},races={},remote=false}, -- PROW 2:163:92231:vendor
    {ref="2:161",spell=92232,kind="vendor",scope="conditional_solo_prerequisite_review",exp=4,npc=48531,item=64999,points={},costs={{"c",391,165}},reps={{1178,42000}},factions={"Horde"},classes={},races={},remote=false}, -- PROW 2:161:92232:vendor
    {ref="2:159",spell=97359,kind="advanced_family",rule="criterion_quest",rewardItem=69213,achievement=5866,exp=4}, -- PROW 2:159:97359:advanced_family
    {ref="2:16",spell=97501,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=9598}, -- PROW 2:16:97501:milestone
    {ref="2:17",spell=97501,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=9599}, -- PROW 2:17:97501:milestone
    {ref="3:179",spell=102346,kind="vendor",scope="conditional_solo_prerequisite_review",npc=14846,item=72140,points={{407,48,69.5}},costs={{"c",515,180}},reps={},factions={},classes={},races={},remote=false,limited=true}, -- PROW 3:179:102346:vendor
    {ref="3:196",spell=102349,kind="residual_action",rule="cache",rewardItem=72145,container=45072}, -- PROW 3:196:102349:residual_action
    {ref="3:199",spell=102349,kind="vendor",scope="conditional_solo_prerequisite_review",npc=32837,item=72145,points={{1,51.91,41.87},{7,47.11,59.89},{18,61.35,52.98},{94,47.64,47.31}},costs={{"i",44791,500}},reps={},factions={"Horde"},classes={},races={},remote=false,limited=true}, -- PROW 3:199:102349:vendor
    {ref="3:200",spell=102349,kind="vendor",scope="conditional_solo_prerequisite_review",npc=32836,item=72145,points={{27,54.11,50.81},{37,43.03,65.32},{57,55.72,51.31},{97,49.01,51.19}},costs={{"i",44791,500}},reps={},factions={"Alliance"},classes={},races={},remote=false,limited=true}, -- PROW 3:200:102349:vendor
    {ref="3:188",spell=102350,kind="vendor",scope="conditional_solo_prerequisite_review",npc=211812,item=72146,points={{37,32.2,50.4}},costs={{"i",49927,270}},reps={},factions={"Alliance"},classes={},races={},remote=false,limited=true}, -- PROW 3:188:102350:vendor
    {ref="3:191",spell=102350,kind="vendor",scope="conditional_solo_prerequisite_review",npc=214481,item=72146,points={{1,41.9,17.3}},costs={{"i",49927,270}},reps={},factions={"Horde"},classes={},races={},remote=false,limited=true}, -- PROW 3:191:102350:vendor
    {ref="3:177",spell=103081,kind="vendor",scope="conditional_solo_prerequisite_review",npc=14846,item=73766,points={{407,48,69.5}},costs={{"c",515,180}},reps={},factions={},classes={},races={},remote=false,limited=true}, -- PROW 3:177:103081:vendor
    {ref="2:170",spell=113199,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=30188,rewardItem=79802,choiceGroup="cloud_serpent",points={{371,57.7,45}},exp=5}, -- PROW 2:170:113199:free_claim
    {ref="2:173",spell=113199,kind="vendor",scope="conditional_solo_prerequisite_review",exp=5,npc=58414,item=79802,points={{371,56.7,44.3}},costs={{"g",30000000}},reps={{1271,42000}},factions={},classes={},races={},remote=true}, -- PROW 2:173:113199:vendor
    {ref="2:174",spell=118089,kind="vendor",scope="conditional_solo_prerequisite_review",exp=5,npc=63721,item=81354,points={{418,68.4,43.5}},costs={{"g",9500000}},reps={{1302,42000}},factions={},classes={},races={},remote=true}, -- PROW 2:174:118089:vendor
    {ref="4:314",spell=118737,kind="advanced_family",rule="pandaren_rep",achievement=6827,requiredFaction="Alliance"}, -- PROW 4:314:118737:advanced_family
    {ref="2:168",spell=123992,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=31810,rewardItem=85430,choiceGroup="cloud_serpent",points={{371,57.7,45}},exp=5}, -- PROW 2:168:123992:free_claim
    {ref="2:171",spell=123992,kind="vendor",scope="conditional_solo_prerequisite_review",exp=5,npc=58414,item=85430,points={{371,56.7,44.3}},costs={{"g",30000000}},reps={{1271,42000}},factions={},classes={},races={},remote=true}, -- PROW 2:171:123992:vendor
    {ref="2:169",spell=123993,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=31811,rewardItem=85429,choiceGroup="cloud_serpent",points={{371,57.7,45}},exp=5}, -- PROW 2:169:123993:free_claim
    {ref="2:172",spell=123993,kind="vendor",scope="conditional_solo_prerequisite_review",exp=5,npc=58414,item=85429,points={{371,56.7,44.3}},costs={{"g",30000000}},reps={{1271,42000}},factions={},classes={},races={},remote=true}, -- PROW 2:172:123993:vendor
    {ref="4:328",spell=127154,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=31277,rewardItem=87768,choiceGroup="shado_pan",points={{388,49.5,70.5}}}, -- PROW 4:328:127154:free_claim
    {ref="1:66",spell=127156,kind="advanced_family",rule="encounter_criteria",achievement=6927,exp=5,goals={{"Glintrok N' Roll",994,2,false,false,"Gekkan",{},"After the Glintrok Scout spots you, defeat Gekkan and all entourage within five minutes.","Mogu'shan Palace"}}}, -- PROW 1:66:127156:advanced_family
    {ref="1:67",spell=127161,kind="advanced_family",rule="encounter_criteria",achievement=6932,exp=5,goals={{"Heroic: Stone Guard",1008,5,true,true,"Stone Guard",{{379,59.6,39.1}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Mogu'shan Vaults"},{"Heroic: Feng the Accursed",1008,5,true,true,"Feng the Accursed",{{379,59.6,39.1}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Mogu'shan Vaults"},{"Heroic: Gara'jal the Spiritbinder",1008,5,true,true,"Gara'jal the Spiritbinder",{{379,59.6,39.1}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Mogu'shan Vaults"},{"Heroic: The Spirit Kings",1008,5,true,true,"The Spirit Kings",{{379,59.6,39.1}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Mogu'shan Vaults"},{"Heroic: Elegon",1008,5,true,true,"Elegon",{{379,59.6,39.1}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Mogu'shan Vaults"},{"Heroic: Will of the Emperor",1008,5,true,true,"Will of the Emperor",{{379,59.6,39.1}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Mogu'shan Vaults"}}}, -- PROW 1:67:127161:advanced_family
    {ref="3:244",spell=127165,kind="vendor",scope="conditional_solo_prerequisite_review",exp=5,npc=118828,item=87775,points={{554,43,55.4}},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:244:127165:vendor
    {ref="2:14",spell=127169,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=10356}, -- PROW 2:14:127169:milestone
    {ref="2:15",spell=127169,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=10355}, -- PROW 2:15:127169:milestone
    {ref="2:176",spell=127174,kind="vendor",scope="conditional_solo_prerequisite_review",exp=5,npc=59908,item=87781,points={{390,63.2,22},{390,84.2,62.7}},costs={{"g",5000000}},reps={{1269,42000}},factions={},classes={},races={},remote=true}, -- PROW 2:176:127174:vendor
    {ref="2:177",spell=127176,kind="vendor",scope="conditional_solo_prerequisite_review",exp=5,npc=59908,item=87782,points={{390,63.2,22},{390,84.2,62.7}},costs={{"g",25000000}},reps={{1269,42000}},factions={},classes={},races={},remote=true}, -- PROW 2:177:127176:vendor
    {ref="2:178",spell=127177,kind="vendor",scope="conditional_solo_prerequisite_review",exp=5,npc=59908,item=87783,points={{390,63.2,22},{390,84.2,62.7}},costs={{"g",15000000}},reps={{1269,42000}},factions={},classes={},races={},remote=true}, -- PROW 2:178:127177:vendor
    {ref="2:192",spell=127271,kind="vendor",scope="conditional_solo_prerequisite_review",exp=6,npc=85984,item=87791,points={},costs={{"i",117397,100}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:192:127271:vendor
    {ref="2:175",spell=129918,kind="progress_family",rule="rep_offer",rewardItem=89304,faction=1341,standing=42000,cost=100000000,exp=5}, -- PROW 2:175:129918:progress_family
    {ref="2:181",spell=130086,kind="vendor",scope="conditional_solo_prerequisite_review",exp=5,npc=58706,item=89362,points={{376,53.2,51.6}},costs={{"g",4250000}},reps={{1272,42000}},factions={},classes={},races={},remote=true}, -- PROW 2:181:130086:vendor
    {ref="2:179",spell=130092,kind="vendor",scope="conditional_solo_prerequisite_review",exp=5,npc=64605,item=89363,points={{390,82.2,29.4}},costs={{"g",6000000}},reps={{1345,42000}},factions={},classes={},races={},remote=true}, -- PROW 2:179:130092:vendor
    {ref="2:182",spell=130137,kind="vendor",scope="conditional_solo_prerequisite_review",exp=5,npc=58706,item=89390,points={{376,53.2,51.6}},costs={{"g",27625000}},reps={{1272,42000}},factions={},classes={},races={},remote=true}, -- PROW 2:182:130137:vendor
    {ref="2:180",spell=130138,kind="vendor",scope="conditional_solo_prerequisite_review",exp=5,npc=58706,item=89391,points={{376,53.2,51.6}},costs={{"g",12750000}},reps={{1272,42000}},factions={},classes={},races={},remote=true}, -- PROW 2:180:130138:vendor
    {ref="4:313",spell=130985,kind="advanced_family",rule="pandaren_rep",achievement=6828,requiredFaction="Horde"}, -- PROW 4:313:130985:advanced_family
    {ref="2:20",spell=133023,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=7860}, -- PROW 2:20:133023:milestone
    {ref="2:21",spell=133023,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=7862}, -- PROW 2:21:133023:milestone
    {ref="2:166",spell=135416,kind="vendor",scope="conditional_solo_prerequisite_review",exp=5,npc=69059,item=93168,points={{418,94.5,29.2}},costs={{"g",20000000}},reps={{1376,42000}},factions={"Alliance"},classes={},races={},remote=true}, -- PROW 2:166:135416:vendor
    {ref="2:167",spell=135418,kind="vendor",scope="conditional_solo_prerequisite_review",exp=5,npc=69060,item=93169,points={{418,10.8,53.4}},costs={{"g",20000000}},reps={{1375,42000}},factions={"Horde"},classes={},races={},remote=true}, -- PROW 2:167:135418:vendor
    {ref="2:164",spell=136163,kind="quest",scope="conditional_solo_prerequisite_review",quest=32455,rewardItem=93385,claimOnly=true,condition="Landfall: keep Shieldwall and Dominance Offensive as faction-specific paths. Use reputation milestone and current next story quest, not armored vendor purchase; skip completed faction reward identity.",exp=5}, -- PROW 2:164:136163:quest
    {ref="2:165",spell=136164,kind="quest",scope="conditional_solo_prerequisite_review",quest=32399,rewardItem=93386,claimOnly=true,condition="Landfall: keep Shieldwall and Dominance Offensive as faction-specific paths. Use reputation milestone and current next story quest, not armored vendor purchase; skip completed faction reward identity.",exp=5}, -- PROW 2:165:136164:quest
    {ref="2:185",spell=138424,kind="observed_family",rule="warbringer",rewardItem=94230,npc=69841,points={{371,52.56,18.85},{379,75.11,67.47},{388,36.58,85.67},{422,47.42,61.54}},exp=5}, -- PROW 2:185:138424:observed_family
    {ref="2:187",spell=138425,kind="observed_family",rule="warbringer",rewardItem=94229,npc=69769,points={{371,52.56,18.85},{379,75.11,67.47},{388,36.58,85.67},{422,47.42,61.54},{418,38.8,67.6}},exp=5}, -- PROW 2:187:138425:observed_family
    {ref="2:186",spell=138426,kind="observed_family",rule="warbringer",rewardItem=94231,npc=69842,points={{371,52.56,18.85},{379,75.11,67.47},{388,36.58,85.67},{422,47.42,61.54}},exp=5}, -- PROW 2:186:138426:observed_family
    {ref="4:316",spell=138640,kind="quest_progress",scope="conditional_solo_prerequisite_review",quest=32617}, -- PROW 4:316:138640:quest_progress
    {ref="2:19",spell=142266,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=8302}, -- PROW 2:19:142266:milestone
    {ref="2:18",spell=142478,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=8304}, -- PROW 2:18:142478:milestone
    {ref="3:229",spell=142910,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=98690,item=129922,points={},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:229:142910:vendor
    {ref="1:81",spell=171436,kind="advanced_family",rule="encounter_criteria",achievement=8985,exp=6,goals={{"Flame On!",1228,14,true,false,"Kargath Bladefist",{},"Defeat Kargath without destroying any fire pillars. Avoid leading him into a pillar; defeat him quickly.","Highmaul"}}}, -- PROW 1:81:171436:advanced_family
    {ref="2:218",spell=171616,kind="vendor",scope="conditional_solo_prerequisite_review",exp=6,npc=95470,item=116655,points={},costs={{"g",200000000}},reps={},factions={"Alliance"},classes={},races={},remote=false}, -- PROW 2:218:171616:vendor
    {ref="2:220",spell=171616,kind="vendor",scope="conditional_solo_prerequisite_review",exp=6,npc=95471,item=116655,points={},costs={{"g",200000000}},reps={},factions={"Horde"},classes={},races={},remote=false}, -- PROW 2:220:171616:vendor
    {ref="2:198",spell=171617,kind="quest",scope="conditional_solo_prerequisite_review",exp=6,quest=36994,condition="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."}, -- PROW 2:198:171617:quest
    {ref="2:204",spell=171617,kind="quest",scope="conditional_solo_prerequisite_review",exp=6,quest=37059,condition="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."}, -- PROW 2:204:171617:quest
    {ref="2:199",spell=171623,kind="quest",scope="conditional_solo_prerequisite_review",exp=6,quest=37021,condition="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."}, -- PROW 2:199:171623:quest
    {ref="2:205",spell=171623,kind="quest",scope="conditional_solo_prerequisite_review",exp=6,quest=37069,condition="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."}, -- PROW 2:205:171623:quest
    {ref="2:213",spell=171624,kind="observed_family",rule="invasion",rewardItem=116663,container=116980,flag=37640,exp=6}, -- PROW 2:213:171624:observed_family
    {ref="2:210",spell=171626,kind="vendor",scope="conditional_solo_prerequisite_review",exp=6,npc=85427,item=116665,points={},costs={{"c",823,5000},{"g",50000000}},reps={{1710,42000}},factions={"Alliance"},classes={},races={},remote=false}, -- PROW 2:210:171626:vendor
    {ref="2:217",spell=171628,kind="vendor",scope="conditional_solo_prerequisite_review",exp=6,npc=95470,item=116667,points={},costs={{"g",100000000}},reps={},factions={"Alliance"},classes={},races={},remote=false}, -- PROW 2:217:171628:vendor
    {ref="2:219",spell=171628,kind="vendor",scope="conditional_solo_prerequisite_review",exp=6,npc=95471,item=116667,points={},costs={{"g",100000000}},reps={},factions={"Horde"},classes={},races={},remote=false}, -- PROW 2:219:171628:vendor
    {ref="2:193",spell=171629,kind="advanced_family",rule="stables",rewardItem=116668,achievement=9539,requiredFaction="Alliance",material=118469,zoneMap=550,exp=6}, -- PROW 2:193:171629:advanced_family
    {ref="2:194",spell=171629,kind="advanced_family",rule="stables",rewardItem=116668,achievement=9705,requiredFaction="Horde",material=118469,zoneMap=550,exp=6}, -- PROW 2:194:171629:advanced_family
    {ref="1:80",spell=171632,kind="advanced_family",rule="encounter_criteria",achievement=9396,exp=6,goals={{"Come With Me If You Want to Live",1175,2,false,false,"Gug'rokk",{},"Defeat Slave Watcher Crushto, speak to Croman, keep him alive and accompanying you, then defeat Gug'rokk. Confirm current NPC availability and credit; known historical bugs are not assumed fixed.","Bloodmaul Slag Mines"}}}, -- PROW 1:80:171632:advanced_family
    {ref="2:212",spell=171635,kind="observed_family",rule="invasion",rewardItem=116673,container=116980,flag=37640,exp=6}, -- PROW 2:212:171635:observed_family
    {ref="2:197",spell=171637,kind="quest",scope="conditional_solo_prerequisite_review",exp=6,quest=37004,condition="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."}, -- PROW 2:197:171637:quest
    {ref="2:203",spell=171637,kind="quest",scope="conditional_solo_prerequisite_review",exp=6,quest=37041,condition="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."}, -- PROW 2:203:171637:quest
    {ref="2:200",spell=171638,kind="quest",scope="conditional_solo_prerequisite_review",exp=6,quest=37013,condition="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."}, -- PROW 2:200:171638:quest
    {ref="2:206",spell=171638,kind="quest",scope="conditional_solo_prerequisite_review",exp=6,quest=37079,condition="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."}, -- PROW 2:206:171638:quest
    {ref="2:216",spell=171826,kind="advanced_family",rule="mission",rewardItem=116769,followerType=1,maps={582,590},exp=6}, -- PROW 2:216:171826:advanced_family
    {ref="2:201",spell=171831,kind="quest",scope="conditional_solo_prerequisite_review",exp=6,quest=36982,condition="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."}, -- PROW 2:201:171831:quest
    {ref="2:207",spell=171831,kind="quest",scope="conditional_solo_prerequisite_review",exp=6,quest=37104,condition="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."}, -- PROW 2:207:171831:quest
    {ref="2:211",spell=171836,kind="observed_family",rule="invasion",rewardItem=116779,container=116980,flag=37640,exp=6}, -- PROW 2:211:171836:observed_family
    {ref="2:195",spell=171838,kind="advanced_family",rule="stables",rewardItem=116781,achievement=9540,requiredFaction="Alliance",material=118470,zoneMap=550,exp=6}, -- PROW 2:195:171838:advanced_family
    {ref="2:196",spell=171838,kind="advanced_family",rule="stables",rewardItem=116781,achievement=9706,requiredFaction="Horde",material=118470,zoneMap=550,exp=6}, -- PROW 2:196:171838:advanced_family
    {ref="2:209",spell=171839,kind="vendor",scope="conditional_solo_prerequisite_review",exp=6,npc=87015,item=116782,points={},costs={{"c",823,5000},{"g",50000000}},reps={{1708,42000}},factions={"Horde"},classes={},races={},remote=false}, -- PROW 2:209:171839:vendor
    {ref="2:202",spell=171841,kind="quest",scope="conditional_solo_prerequisite_review",exp=6,quest=37028,condition="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."}, -- PROW 2:202:171841:quest
    {ref="2:208",spell=171841,kind="quest",scope="conditional_solo_prerequisite_review",exp=6,quest=37111,condition="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."}, -- PROW 2:208:171841:quest
    {ref="2:214",spell=171843,kind="observed_family",rule="invasion",rewardItem=116786,container=116980,flag=37640,exp=6}, -- PROW 2:214:171843:observed_family
    {ref="2:221",spell=171850,kind="quest",scope="conditional_solo_prerequisite_review",quest=44058,rewardItem=137573,claimOnly=true,condition="Llothien Prowler: first inspect Torn Invitation ownership, then start/advance Noble Event chain; only if absent route independently feasible Withered Army Training or eligible cache source; no duplicate starter farming while quest active.",exp=7}, -- PROW 2:221:171850:quest
    {ref="2:25",spell=175700,kind="progress_family",rule="mount_meta",achievement=9713,children={59567,59568,59650,41516,41518,59571,59569,107842,69395,59570}}, -- PROW 2:25:175700:progress_family
    {ref="2:44",spell=179244,kind="advanced_family",rule="heirloom",achievement=9909,requiredFaction="Horde",threshold=35}, -- PROW 2:44:179244:advanced_family
    {ref="2:43",spell=179245,kind="advanced_family",rule="heirloom",achievement=9909,requiredFaction="Alliance",threshold=35}, -- PROW 2:43:179245:advanced_family
    {ref="2:215",spell=189364,kind="advanced_family",rule="mission",rewardItem=128311,followerType=1,maps={582,590},exp=6}, -- PROW 2:215:189364:advanced_family
    {ref="3:181",spell=191314,kind="vendor",scope="conditional_solo_prerequisite_review",npc=96362,item=128671,points={{582,44.2,51},{590,47.3,38.4}},reps={},factions={},classes={},races={},remote=false,limited=true}, -- PROW 3:181:191314:vendor
    {ref="4:345",spell=191633,kind="advanced_family",rule="criterion_quest",rewardItem=128706,achievement=10018}, -- PROW 4:345:191633:advanced_family
    {ref="1:89",spell=193007,kind="advanced_family",rule="encounter_criteria",achievement=11180,exp=7,goals={{"Scare Bear",1520,14,true,false,"Ursoc",{},"Free Tur Ragepaw before engaging Ursoc. Keep Tur alive, then defeat Ursoc independently; confirm actual credit.","The Emerald Nightmare"}}}, -- PROW 1:89:193007:advanced_family
    {ref="4:372",spell=193695,kind="blocked",scope="conditional_solo_prerequisite_review",reason="Exact outstanding criteria/action not established"}, -- PROW 4:372:193695:blocked
    {ref="3:223",spell=194464,kind="vendor",scope="conditional_solo_prerequisite_review",exp=2,npc=98685,item=129923,points={{111,54.4,38.8}},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:223:194464:vendor
    {ref="5:318",spell=196681,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=41193,minLevel=45,rewardItem=131734,previous={41192},exp=7}, -- PROW 5:318:196681:staged_reward
    {ref="4:385",spell=200175,kind="quest_progress",scope="conditional_solo_prerequisite_review",quest=40378}, -- PROW 4:385:200175:quest_progress
    {ref="4:373",spell=204166,kind="blocked",scope="conditional_solo_prerequisite_review",reason="Exact outstanding criteria/action not established"}, -- PROW 4:373:204166:blocked
    {ref="4:378",spell=213158,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=45020,minLevel=45,rewardItem=137577,previous={45018},progressPrevious=true}, -- PROW 4:378:213158:staged_reward
    {ref="4:382",spell=213163,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=44969,minLevel=45,rewardItem=137578,previous={44968},progressPrevious=true}, -- PROW 4:382:213163:staged_reward
    {ref="4:386",spell=213164,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=44988,minLevel=45,rewardItem=137579,previous={44987},progressPrevious=true}, -- PROW 4:386:213164:staged_reward
    {ref="4:391",spell=213165,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=45019,minLevel=45,rewardItem=137580,previous={45017},progressPrevious=true}, -- PROW 4:391:213165:staged_reward
    {ref="2:12",spell=213350,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=12932}, -- PROW 2:12:213350:milestone
    {ref="2:13",spell=213350,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=12931}, -- PROW 2:13:213350:milestone
    {ref="4:494",spell=215545,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=64530,minLevel=60,rewardItem=186479,requiredCovenant=2,previous={64556},claimOnly=true,starterItem=187283}, -- PROW 4:494:215545:staged_reward
    {ref="4:375",spell=215558,kind="advanced_family",rule="ratstallion",rewardItem=138387,achievement=11066,zoneMap=628,points={{628,68.9,58.4},{628,67,17.5}}}, -- PROW 4:375:215558:advanced_family
    {ref="2:26",spell=223814,kind="advanced_family",rule="toy",achievement=11176,threshold=300}, -- PROW 2:26:223814:advanced_family
    {ref="1:88",spell=225765,kind="advanced_family",rule="encounter_criteria",achievement=11163,exp=7,goals={{"No Time to Waste",1516,23,false,false,"Advisor Vandros",{},"Defeat Advisor Vandros without killing Timeless Wraiths. Avoid incidental cleave on the wraiths.","The Arcway"}}}, -- PROW 1:88:225765:advanced_family
    {ref="3:176",spell=228919,kind="vendor",scope="conditional_solo_prerequisite_review",npc=55103,item=142398,points={{407,52.5,88.7}},costs={{"i",124669,500}},reps={},factions={},classes={},races={},remote=false,limited=true}, -- PROW 3:176:228919:vendor
    {ref="2:228",spell=229376,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=45354,previous={45845,45846,45847},minLevel=45,requiredClass=8,npc=108247,points={{735,56.3,38}},exp=7}, -- PROW 2:228:229376:recruitment_progress
    {ref="2:230",spell=229377,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=45789,previous={45788},minLevel=45,requiredClass=5,npc=102709,points={{702,48,21.9}},exp=7}, -- PROW 2:230:229377:recruitment_progress
    {ref="2:242",spell=229385,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=46350,previous={46349},minLevel=45,requiredClass=10,npc=120726,points={{379,73.9,88.9}},exp=7}, -- PROW 2:242:229385:recruitment_progress
    {ref="2:243",spell=229386,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=46337,previous={46336},minLevel=45,requiredClass=3,npc=119943,points={{739,42.9,45.7}},exp=7}, -- PROW 2:243:229386:recruitment_progress
    {ref="2:222",spell=229387,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=46813,previous={46812},minLevel=45,requiredClass=6,exp=7}, -- PROW 2:222:229387:recruitment_progress
    {ref="2:236",spell=229388,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=46207,previous={46208},minLevel=45,requiredClass=1,npc=96469,points={{695,58.3,84.6}},exp=7}, -- PROW 2:236:229388:recruitment_progress
    {ref="2:229",spell=229417,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=46334,previous={46333},minLevel=45,requiredClass=12,npc=108784,points={{720,60.1,50.8}},exp=7}, -- PROW 2:229:229417:recruitment_progress
    {ref="2:245",spell=229438,kind="vendor",scope="conditional_solo_prerequisite_review",exp=7,npc=100661,item=142226,points={{739,58.8,31.8}},costs={{"c",1220,1000}},reps={},factions={},classes={{3},{3},{3}},races={},remote=true}, -- PROW 2:245:229438:vendor
    {ref="2:244",spell=229439,kind="vendor",scope="conditional_solo_prerequisite_review",exp=7,npc=100661,item=142228,points={{739,58.8,31.8}},costs={{"c",1220,1000}},reps={},factions={},classes={{3},{3},{3}},races={},remote=true}, -- PROW 2:244:229439:vendor
    {ref="4:389",spell=230987,kind="quest",scope="conditional_solo_prerequisite_review",quest=45372,rewardItem=142436,claimOnly=true,condition="Arcanist's Manasaber: Insurrection/Suramar campaign; select actual current earliest available quest, not an allied-race recruitment shortcut."}, -- PROW 4:389:230987:quest
    {ref="2:237",spell=231434,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=46089,previous={46103},minLevel=45,requiredClass=4,requiredFaction="Alliance",npc=98099,points={{626,20,21.4}},exp=7}, -- PROW 2:237:231434:recruitment_progress
    {ref="2:238",spell=231434,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=46178,previous={46103},minLevel=45,requiredClass=4,requiredFaction="Horde",npc=98099,points={{626,20,21.4}},exp=7}, -- PROW 2:238:231434:recruitment_progress
    {ref="2:231",spell=231435,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=45770,previous={46074},minLevel=45,requiredClass=2,npc=90250,points={{24,52.3,78.1}},exp=7}, -- PROW 2:231:231435:recruitment_progress
    {ref="2:235",spell=231442,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=46792,previous={46791},minLevel=45,requiredClass=7,npc=106521,points={{726,28.4,45}},exp=7}, -- PROW 2:235:231442:recruitment_progress
    {ref="2:241",spell=231523,kind="vendor",scope="conditional_solo_prerequisite_review",exp=7,npc=121282,item=143492,points={{626,42.5,82.2}},costs={{"c",1220,1000}},reps={},factions={},classes={{4},{4},{4}},races={},remote=true}, -- PROW 2:241:231523:vendor
    {ref="2:240",spell=231524,kind="vendor",scope="conditional_solo_prerequisite_review",exp=7,npc=121282,item=143491,points={{626,42.5,82.2}},costs={{"c",1220,1000}},reps={},factions={},classes={{4},{4},{4}},races={},remote=true}, -- PROW 2:240:231524:vendor
    {ref="2:239",spell=231525,kind="vendor",scope="conditional_solo_prerequisite_review",exp=7,npc=121282,item=143490,points={{626,42.5,82.2}},costs={{"c",1220,1000}},reps={},factions={},classes={{4},{4},{4}},races={},remote=true}, -- PROW 2:239:231525:vendor
    {ref="2:232",spell=231587,kind="vendor",scope="conditional_solo_prerequisite_review",exp=7,npc=99976,item=143503,points={},costs={{"c",1220,1000}},reps={},factions={},classes={{2},{2},{2}},races={},remote=false}, -- PROW 2:232:231587:vendor
    {ref="2:234",spell=231588,kind="vendor",scope="conditional_solo_prerequisite_review",exp=7,npc=99976,item=143504,points={},costs={{"c",1220,1000}},reps={},factions={},classes={{2},{2},{2}},races={},remote=false}, -- PROW 2:234:231588:vendor
    {ref="2:233",spell=231589,kind="vendor",scope="conditional_solo_prerequisite_review",exp=7,npc=99976,item=143505,points={},costs={{"c",1220,1000}},reps={},factions={},classes={{2},{2},{2}},races={},remote=false}, -- PROW 2:233:231589:vendor
    {ref="2:224",spell=232412,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=46243,previous={46242},minLevel=45,requiredClass=9,npc=119166,points={{717,35.6,38.4}},exp=7}, -- PROW 2:224:232412:recruitment_progress
    {ref="4:388",spell=233364,kind="paragon",scope="conditional_solo_prerequisite_review",quest=46748,paragonFaction=1859,cacheItem=152105,zoneMap=680}, -- PROW 4:388:233364:paragon
    {ref="2:225",spell=238452,kind="vendor",scope="conditional_solo_prerequisite_review",exp=7,npc=101097,item=143637,points={{717,37.7,31}},costs={{"c",1220,1000}},reps={},factions={},classes={{9},{9},{9}},races={},remote=true}, -- PROW 2:225:238452:vendor
    {ref="1:99",spell=239049,kind="blocked",scope="conditional_solo_prerequisite_review",reason="Exact outstanding criteria/action not established",exp=8}, -- PROW 1:99:239049:blocked
    {ref="4:383",spell=242874,kind="paragon",scope="conditional_solo_prerequisite_review",quest=46743,paragonFaction=1828,cacheItem=152104,zoneMap=650}, -- PROW 4:383:242874:paragon
    {ref="4:390",spell=242875,kind="paragon",scope="conditional_solo_prerequisite_review",quest=46747,paragonFaction=1883,cacheItem=152103,zoneMap=641}, -- PROW 4:390:242875:paragon
    {ref="4:379",spell=242881,kind="paragon",scope="conditional_solo_prerequisite_review",quest=46745,paragonFaction=1900,cacheItem=152102,zoneMap=630}, -- PROW 4:379:242881:paragon
    {ref="4:387",spell=242882,kind="paragon",scope="conditional_solo_prerequisite_review",quest=46746,paragonFaction=1948,cacheItem=152106,zoneMap=634}, -- PROW 4:387:242882:paragon
    {ref="5:667",spell=243025,kind="advanced_family",rule="secret_chain",chain="riddler",exp=7}, -- PROW 5:667:243025:advanced_family
    {ref="5:666",spell=247402,kind="advanced_family",rule="secret_chain",chain="lucid",exp=7}, -- PROW 5:666:247402:advanced_family
    {ref="3:178",spell=247448,kind="vendor",scope="conditional_solo_prerequisite_review",npc=14846,item=153485,points={{407,48,69.5}},costs={{"c",515,1000}},reps={},factions={},classes={},races={},remote=false,limited=true}, -- PROW 3:178:247448:vendor
    {ref="4:399",spell=254069,kind="paragon",scope="conditional_solo_prerequisite_review",quest=48977,paragonFaction=2165,cacheItem=152923,zoneMap=886}, -- PROW 4:399:254069:paragon
    {ref="4:398",spell=254258,kind="paragon",scope="conditional_solo_prerequisite_review",quest=48977,paragonFaction=2165,cacheItem=152923,zoneMap=886}, -- PROW 4:398:254258:paragon
    {ref="4:397",spell=254259,kind="paragon",scope="conditional_solo_prerequisite_review",quest=48977,paragonFaction=2165,cacheItem=152923,zoneMap=886}, -- PROW 4:397:254259:paragon
    {ref="4:392",spell=254260,kind="residual_action",rule="demon_criterion",rewardItem=153041,achievement=12103,zoneMap=830,points={{830,60,78}},exp=7}, -- PROW 4:392:254260:residual_action
    {ref="2:254",spell=254811,kind="observed_family",rule="salvage",rewardItem=163586,container=173950,exp=8}, -- PROW 2:254:254811:observed_family
    {ref="2:267",spell=254811,kind="observed_family",rule="salvage",rewardItem=163586,container=173991,exp=8}, -- PROW 2:267:254811:observed_family
    {ref="2:31",spell=258022,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=50071,previous={49266},minLevel=40,requiredFaction="Alliance",npc=130810,points={{940,48.6,40.4}}}, -- PROW 2:31:258022:recruitment_progress
    {ref="2:29",spell=258060,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=48433,previous={48403},minLevel=40,requiredFaction="Horde",npc=126134,points={{650,56.6,92.6}}}, -- PROW 2:29:258060:recruitment_progress
    {ref="2:34",spell=258845,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=49614,previous={49354},minLevel=40,requiredFaction="Horde",npc=130133,points={{110,58.2,19.4}}}, -- PROW 2:34:258845:recruitment_progress
    {ref="2:35",spell=259202,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=48962,previous={49787},minLevel=40,requiredFaction="Alliance",npc=130919,points={{95,79.6,19.7}}}, -- PROW 2:35:259202:recruitment_progress
    {ref="4:435",spell=259741,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=56108,minLevel=50,rewardItem=170069,requiredFaction="Alliance"}, -- PROW 4:435:259741:staged_reward
    {ref="2:37",spell=263707,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=53719,previous={53830},minLevel=40,requiredFaction="Horde",npc=146335,points={{1165,42.4,9.2}}}, -- PROW 2:37:263707:recruitment_progress
    {ref="4:462",spell=267270,kind="quest",scope="conditional_solo_prerequisite_review",quest=50944,condition="Kua'fon historical 29 days including first quest if no missed day; Child of Torcali initial seven-daily phase then further feeding/daily stages, don't reuse Kua'fon timing; Scrapforged Mechaspider historical 12-day Mechagon chain after daily unlock, final Drive It Away Today requires materials including 8 Chain Ignitercoil (full bill not verified); Shadowbarb Drone approximately 30 daily stages with final saddle turn-in, pet battles required. Actual quest availability, prerequisite/pet team, item list and exact stage remain explicit. Do not infer elapsed time from imported progress or automatically repeat completed stages."}, -- PROW 4:462:267270:quest
    {ref="2:32",spell=267274,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=51479,previous={52955},minLevel=40,requiredFaction="Horde",npc=143845,points={{1,41.2,16.8}}}, -- PROW 2:32:267274:recruitment_progress
    {ref="2:27",spell=271646,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=53566,previous={51474},minLevel=40,requiredFaction="Alliance",npc=140309,points={{1159,57,30.6}}}, -- PROW 2:27:271646:recruitment_progress
    {ref="5:669",spell=275623,kind="local_source",scope="conditional_solo_prerequisite_review",rule="material",rewardItem=161479,target=140474,zoneMap=942,materials={{161345,1}},consume={{"i",161345,1}},points={{942,46.56,36.13}},detail="Carry the owned Abhorrent Essence of the Abyss to the Saltstone Mine summoning site; summon and defeat the eligible Adherent independently. The earlier altar combines fragments, not the owned essence. No guaranteed reward.",exp=8}, -- PROW 5:669:275623:local_source
    {ref="2:255",spell=278979,kind="observed_family",rule="salvage",rewardItem=163585,container=173950,exp=8}, -- PROW 2:255:278979:observed_family
    {ref="2:264",spell=278979,kind="observed_family",rule="salvage",rewardItem=163585,container=173989,exp=8}, -- PROW 2:264:278979:observed_family
    {ref="2:268",spell=278979,kind="observed_family",rule="salvage",rewardItem=163585,container=173991,exp=8}, -- PROW 2:268:278979:observed_family
    {ref="2:271",spell=278979,kind="observed_family",rule="salvage",rewardItem=163585,container=173992,exp=8}, -- PROW 2:271:278979:observed_family
    {ref="2:276",spell=278979,kind="observed_family",rule="salvage",rewardItem=163585,container=173990,exp=8}, -- PROW 2:276:278979:observed_family
    {ref="2:277",spell=278979,kind="observed_family",rule="salvage",rewardItem=163585,container=173996,exp=8}, -- PROW 2:277:278979:observed_family
    {ref="2:279",spell=278979,kind="observed_family",rule="salvage",rewardItem=163585,container=173997,exp=8}, -- PROW 2:279:278979:observed_family
    {ref="2:249",spell=279454,kind="blocked",scope="conditional_solo_prerequisite_review",reason="Exact outstanding criteria/action not established",exp=8}, -- PROW 2:249:279454:blocked
    {ref="2:250",spell=279454,kind="blocked",scope="conditional_solo_prerequisite_review",reason="Exact outstanding criteria/action not established",exp=8}, -- PROW 2:250:279454:blocked
    {ref="2:256",spell=279466,kind="observed_family",rule="salvage",rewardItem=163584,container=173950,exp=8}, -- PROW 2:256:279466:observed_family
    {ref="2:265",spell=279466,kind="observed_family",rule="salvage",rewardItem=163584,container=173989,exp=8}, -- PROW 2:265:279466:observed_family
    {ref="2:253",spell=279467,kind="observed_family",rule="salvage",rewardItem=163583,container=173950,exp=8}, -- PROW 2:253:279467:observed_family
    {ref="2:257",spell=279467,kind="observed_family",rule="salvage",rewardItem=163583,container=173949,exp=8}, -- PROW 2:257:279467:observed_family
    {ref="2:262",spell=279467,kind="observed_family",rule="salvage",rewardItem=163583,container=173989,exp=8}, -- PROW 2:262:279467:observed_family
    {ref="2:270",spell=279467,kind="observed_family",rule="salvage",rewardItem=163583,container=173992,exp=8}, -- PROW 2:270:279467:observed_family
    {ref="2:273",spell=279467,kind="observed_family",rule="salvage",rewardItem=163583,container=173993,exp=8}, -- PROW 2:273:279467:observed_family
    {ref="2:258",spell=279469,kind="observed_family",rule="salvage",rewardItem=163582,container=173949,exp=8}, -- PROW 2:258:279469:observed_family
    {ref="2:274",spell=279469,kind="observed_family",rule="salvage",rewardItem=163582,container=173993,exp=8}, -- PROW 2:274:279469:observed_family
    {ref="2:10",spell=280729,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=12933}, -- PROW 2:10:280729:milestone
    {ref="2:11",spell=280729,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=12934}, -- PROW 2:11:280729:milestone
    {ref="2:5",spell=280730,kind="blocked",scope="conditional_solo_prerequisite_review",reason="Exact outstanding criteria/action not established"}, -- PROW 2:5:280730:blocked
    {ref="2:30",spell=282682,kind="recruitment_progress",scope="conditional_solo_prerequisite_review",quest=53720,previous={54851},minLevel=40,requiredFaction="Alliance",npc=148798,points={{942,71.1,43.9}}}, -- PROW 2:30:282682:recruitment_progress
    {ref="2:280",spell=288712,kind="advanced_family",rule="private_island",exp=8}, -- PROW 2:280:288712:advanced_family
    {ref="2:252",spell=288720,kind="observed_family",rule="salvage",rewardItem=166468,container=173950,exp=8}, -- PROW 2:252:288720:observed_family
    {ref="2:259",spell=288720,kind="observed_family",rule="salvage",rewardItem=166468,container=173988,exp=8}, -- PROW 2:259:288720:observed_family
    {ref="2:261",spell=288720,kind="observed_family",rule="salvage",rewardItem=166468,container=173989,exp=8}, -- PROW 2:261:288720:observed_family
    {ref="2:266",spell=288720,kind="observed_family",rule="salvage",rewardItem=166468,container=173991,exp=8}, -- PROW 2:266:288720:observed_family
    {ref="2:269",spell=288720,kind="observed_family",rule="salvage",rewardItem=166468,container=173992,exp=8}, -- PROW 2:269:288720:observed_family
    {ref="2:272",spell=288720,kind="observed_family",rule="salvage",rewardItem=166468,container=173993,exp=8}, -- PROW 2:272:288720:observed_family
    {ref="2:275",spell=288720,kind="observed_family",rule="salvage",rewardItem=166468,container=173990,exp=8}, -- PROW 2:275:288720:observed_family
    {ref="2:278",spell=288720,kind="observed_family",rule="salvage",rewardItem=166468,container=173997,exp=8}, -- PROW 2:278:288720:observed_family
    {ref="2:263",spell=288721,kind="observed_family",rule="salvage",rewardItem=166467,container=173989,exp=8}, -- PROW 2:263:288721:observed_family
    {ref="2:260",spell=288722,kind="observed_family",rule="salvage",rewardItem=166466,container=173988,exp=8}, -- PROW 2:260:288722:observed_family
    {ref="2:248",spell=290328,kind="advanced_family",rule="criterion_quest",rewardItem=169162,achievement=13250,exp=8}, -- PROW 2:248:290328:advanced_family
    {ref="4:465",spell=294038,kind="cache_claim",scope="conditional_solo_prerequisite_review",quest=53982}, -- PROW 4:465:294038:cache_claim
    {ref="4:466",spell=294038,kind="cache_claim",scope="conditional_solo_prerequisite_review",quest=55976}, -- PROW 4:466:294038:cache_claim
    {ref="4:464",spell=294039,kind="advanced_family",rule="criterion_quest",rewardItem=169194,achievement=13638}, -- PROW 4:464:294039:advanced_family
    {ref="3:245",spell=294568,kind="vendor",scope="conditional_solo_prerequisite_review",exp=6,npc=151987,item=167894,points={{624,42.8,54.5}},costs={{"c",1166,5000}},reps={},factions={"Horde"},classes={},races={},remote=false}, -- PROW 3:245:294568:vendor
    {ref="3:248",spell=294568,kind="vendor",scope="conditional_solo_prerequisite_review",exp=6,npc=151955,item=167894,points={{622,36.9,72.5}},costs={{"c",1166,5000}},reps={},factions={"Alliance"},classes={},races={},remote=false}, -- PROW 3:248:294568:vendor
    {ref="3:246",spell=294569,kind="vendor",scope="conditional_solo_prerequisite_review",exp=6,npc=151987,item=167895,points={{624,42.8,54.5}},costs={{"c",1166,5000}},reps={},factions={"Horde"},classes={},races={},remote=false}, -- PROW 3:246:294569:vendor
    {ref="3:249",spell=294569,kind="vendor",scope="conditional_solo_prerequisite_review",exp=6,npc=151955,item=167895,points={{622,36.9,72.5}},costs={{"c",1166,5000}},reps={},factions={"Alliance"},classes={},races={},remote=false}, -- PROW 3:249:294569:vendor
    {ref="4:415",spell=295386,kind="advanced_family",rule="criterion_quest",rewardItem=168056,achievement=13517}, -- PROW 4:415:295386:advanced_family
    {ref="4:439",spell=295387,kind="advanced_family",rule="criterion_quest",rewardItem=168055,achievement=13517}, -- PROW 4:439:295387:advanced_family
    {ref="4:429",spell=296788,kind="advanced_family",rule="criterion_quest",rewardItem=168329,achievement=13541}, -- PROW 4:429:296788:advanced_family
    {ref="4:463",spell=297560,kind="quest",scope="conditional_solo_prerequisite_review",quest=55798,condition="Kua'fon historical 29 days including first quest if no missed day; Child of Torcali initial seven-daily phase then further feeding/daily stages, don't reuse Kua'fon timing; Scrapforged Mechaspider historical 12-day Mechagon chain after daily unlock, final Drive It Away Today requires materials including 8 Chain Ignitercoil (full bill not verified); Shadowbarb Drone approximately 30 daily stages with final saddle turn-in, pet battles required. Actual quest availability, prerequisite/pet team, item list and exact stage remain explicit. Do not infer elapsed time from imported progress or automatically repeat completed stages."}, -- PROW 4:463:297560:quest
    {ref="4:431",spell=299159,kind="quest",scope="conditional_solo_prerequisite_review",quest=55622,condition="Kua'fon historical 29 days including first quest if no missed day; Child of Torcali initial seven-daily phase then further feeding/daily stages, don't reuse Kua'fon timing; Scrapforged Mechaspider historical 12-day Mechagon chain after daily unlock, final Drive It Away Today requires materials including 8 Chain Ignitercoil (full bill not verified); Shadowbarb Drone approximately 30 daily stages with final saddle turn-in, pet battles required. Actual quest availability, prerequisite/pet team, item list and exact stage remain explicit. Do not infer elapsed time from imported progress or automatically repeat completed stages."}, -- PROW 4:431:299159:quest
    {ref="4:467",spell=300146,kind="quest_progress",scope="conditional_solo_prerequisite_review",quest=56214}, -- PROW 4:467:300146:quest_progress
    {ref="4:468",spell=300147,kind="quest_progress",scope="conditional_solo_prerequisite_review",quest=56217}, -- PROW 4:468:300147:quest_progress
    {ref="2:251",spell=303767,kind="blocked",scope="conditional_solo_prerequisite_review",reason="Exact outstanding criteria/action not established",exp=8}, -- PROW 2:251:303767:blocked
    {ref="2:295",spell=305182,kind="blocked",scope="conditional_solo_prerequisite_review",reason="Exact outstanding criteria/action not established",exp=8}, -- PROW 2:295:305182:blocked
    {ref="2:430",spell=305182,kind="advanced_family",rule="vision",rewardItem=174654,achievement=41929,zoneMap=2339,masks=5,points={{2339,34.6,68.45}},exp=11}, -- PROW 2:430:305182:advanced_family
    {ref="2:33",spell=305592,kind="quest_progress",scope="conditional_solo_prerequisite_review",quest=57497}, -- PROW 2:33:305592:quest_progress
    {ref="2:36",spell=306423,kind="quest_progress",scope="conditional_solo_prerequisite_review",quest=57448}, -- PROW 2:36:306423:quest_progress
    {ref="2:367",spell=312754,kind="quest",scope="conditional_solo_prerequisite_review",quest=58407,rewardItem=180948,claimOnly=true,condition="Venthyr gargons: two distinct terminal story rewards, same covenant chain where overlap proven; check actual campaign/renown and character access.",exp=9}, -- PROW 2:367:312754:quest
    {ref="2:348",spell=312759,kind="quest",scope="conditional_solo_prerequisite_review",quest=58159,rewardItem=180263,claimOnly=true,condition="Night Fae runestags: advance eligible covenant story chapters, not unrelated reputation grind; distinguish already-earned reward from cross-covenant use requirement.",exp=9}, -- PROW 2:348:312759:quest
    {ref="2:349",spell=312761,kind="quest",scope="conditional_solo_prerequisite_review",quest=60108,rewardItem=180721,claimOnly=true,condition="Night Fae runestags: advance eligible covenant story chapters, not unrelated reputation grind; distinguish already-earned reward from cross-covenant use requirement.",exp=9}, -- PROW 2:349:312761:quest
    {ref="4:529",spell=312762,kind="progress_family",rule="active_quest",rewardItem=184167,quest=63180,previous=60285,zoneMap=1543,flag=63433,points={{1543,53.4,79.3}}}, -- PROW 4:529:312762:progress_family
    {ref="2:309",spell=312763,kind="advanced_family",rule="mission",rewardItem=183052,followerType=123,maps={1698,1699,1700,1701,1702,1703,1707,1708},exp=9}, -- PROW 2:309:312763:advanced_family
    {ref="2:308",spell=312776,kind="advanced_family",rule="mission",rewardItem=183617,followerType=123,maps={1698,1699,1700,1701,1702,1703,1707,1708},exp=9}, -- PROW 2:308:312776:advanced_family
    {ref="2:326",spell=312777,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=171973,item=181316,points={{1707,31.6,48}},costs={{"c",1813,2500}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:326:312777:vendor
    {ref="2:341",spell=312777,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=159238,item=181316,points={{1536,55.2,68.2}},costs={{"c",1813,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:341:312777:vendor
    {ref="2:359",spell=312777,kind="progress_family",rule="conservatory",rewardItem=181316,covenant=3,zoneMap=1662,spirits={178884,178883,178882},catalyst=176832,quantity=4,exp=9}, -- PROW 2:359:312777:progress_family
    {ref="2:378",spell=312777,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=164966,item=181316,points={{1525,28,43},{1699,58.8,80}},costs={{"c",1813,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:378:312777:vendor
    {ref="2:307",spell=315427,kind="vendor",scope="conditional_solo_prerequisite_review",exp=8,npc=160711,item=174649,points={{1530,44.5,75.4}},costs={{"i",174230,1}},reps={},factions={},classes={},races={},remote=true}, -- PROW 2:307:315427:vendor
    {ref="2:301",spell=316276,kind="vendor",scope="conditional_solo_prerequisite_review",exp=8,npc=160714,item=174754,points={{1527,55.1,32.9}},costs={{"g",228000000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:301:316276:vendor
    {ref="2:299",spell=316339,kind="quest",scope="conditional_solo_prerequisite_review",exp=8,quest=58866,condition="Kua'fon historical 29 days including first quest if no missed day; Child of Torcali initial seven-daily phase then further feeding/daily stages, don't reuse Kua'fon timing; Scrapforged Mechaspider historical 12-day Mechagon chain after daily unlock, final Drive It Away Today requires materials including 8 Chain Ignitercoil (full bill not verified); Shadowbarb Drone approximately 30 daily stages with final saddle turn-in, pet battles required. Actual quest availability, prerequisite/pet team, item list and exact stage remain explicit. Do not infer elapsed time from imported progress or automatically repeat completed stages."}, -- PROW 2:299:316339:quest
    {ref="2:435",spell=316340,kind="vendor",scope="conditional_solo_prerequisite_review",exp=11,npc=238138,item=174770,points={{2339,34.4,68.4}},costs={{"c",3149,20000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 2:435:316340:vendor
    {ref="2:302",spell=316802,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=58887,minLevel=50,rewardItem=174859,previous={58879},progressPrevious=true,exp=8}, -- PROW 2:302:316802:staged_reward
    {ref="4:510",spell=327405,kind="cache_claim",scope="conditional_solo_prerequisite_review",quest=61095}, -- PROW 4:510:327405:cache_claim
    {ref="2:364",spell=332243,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=174914,item=180413,points={{1701,60.2,33.2}},costs={{"c",1813,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:364:332243:vendor
    {ref="2:354",spell=332244,kind="progress_family",rule="conservatory",rewardItem=180414,covenant=3,zoneMap=1662,spirits={177700,177699,177698},catalyst=176832,quantity=2,exp=9}, -- PROW 2:354:332244:progress_family
    {ref="2:351",spell=332246,kind="observed_family",rule="renown",rewardItem=180722,covenant=3,renown=39,exp=9}, -- PROW 2:351:332246:observed_family
    {ref="2:363",spell=332246,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=174914,item=180722,points={{1701,60.2,33.2}},costs={{"c",1885,40},{"c",1813,100}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:363:332246:vendor
    {ref="2:357",spell=332247,kind="progress_family",rule="conservatory",rewardItem=180723,covenant=3,zoneMap=1662,spirits={177700,177699,177698},catalyst=176832,quantity=4,exp=9}, -- PROW 2:357:332247:progress_family
    {ref="2:360",spell=332248,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=174766,item=180724,points={{1819,56.1,51.3}},costs={{"c",1813,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:360:332248:vendor
    {ref="2:330",spell=332455,kind="quest",scope="conditional_solo_prerequisite_review",quest=59555,rewardItem=182077,claimOnly=true,condition="Necrolord Tauralus: separate Renown 5/Enemy at the Door and Third Fall of Kel'Thuzad terminal quest. Renown 80 use unlock not acquisition; only route current first incomplete eligible quest.",exp=9}, -- PROW 2:330:332455:quest
    {ref="2:346",spell=332456,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=172176,item=182076,points={{1698,52.5,41.2}},costs={{"c",1813,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:346:332456:vendor
    {ref="2:335",spell=332460,kind="advanced_family",rule="criterion_quest",rewardItem=182074,achievement=14751,exp=9}, -- PROW 2:335:332460:advanced_family
    {ref="2:331",spell=332462,kind="quest",scope="conditional_solo_prerequisite_review",quest=59020,rewardItem=181822,claimOnly=true,condition="Necrolord Tauralus: separate Renown 5/Enemy at the Door and Third Fall of Kel'Thuzad terminal quest. Renown 80 use unlock not acquisition; only route current first incomplete eligible quest.",exp=9}, -- PROW 2:331:332462:quest
    {ref="2:332",spell=332464,kind="observed_family",rule="renown",rewardItem=181821,covenant=4,renown=39,exp=9}, -- PROW 2:332:332464:observed_family
    {ref="2:345",spell=332464,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=172176,item=181821,points={{1698,52.5,41.2}},costs={{"c",1885,50},{"c",1813,100}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:345:332464:vendor
    {ref="2:344",spell=332466,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=172176,item=181815,points={{1698,52.5,41.2}},costs={{"c",1885,100},{"c",1813,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:344:332466:vendor
    {ref="2:336",spell=332467,kind="advanced_family",rule="criterion_quest",rewardItem=181820,achievement=14752,exp=9}, -- PROW 2:336:332467:advanced_family
    {ref="2:381",spell=332882,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=174710,item=180461,points={{1699,54,25.6}},costs={{"c",1885,100},{"c",1813,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:381:332882:vendor
    {ref="4:526",spell=332904,kind="assault_cache",scope="conditional_solo_prerequisite_review",rewardItem=185996,container=185990,quests={63822,64554},unlockQuest=63902}, -- PROW 4:526:332904:assault_cache
    {ref="2:383",spell=332927,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=174710,item=183715,points={{1699,54,25.6}},costs={{"c",1813,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:383:332927:vendor
    {ref="2:366",spell=332932,kind="quest",scope="conditional_solo_prerequisite_review",quest=58440,rewardItem=180945,claimOnly=true,condition="Venthyr gargons: two distinct terminal story rewards, same covenant chain where overlap proven; check actual campaign/renown and character access.",exp=9}, -- PROW 2:366:332932:quest
    {ref="2:377",spell=332949,kind="progress_family",rule="tribute",rewardItem=182209,covenant=2,zoneMap=1644,object=356741,npc=165269,exp=9}, -- PROW 2:377:332949:progress_family
    {ref="2:368",spell=333021,kind="observed_family",rule="renown",rewardItem=182332,covenant=2,renown=39,exp=9}, -- PROW 2:368:333021:observed_family
    {ref="2:380",spell=333021,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=174710,item=182332,points={{1699,54,25.6}},costs={{"c",1885,50},{"c",1813,100}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:380:333021:vendor
    {ref="2:379",spell=333023,kind="advanced_family",rule="mirror_network",covenant=2,introQuest=59740,introTitle="Repair and Restore",kit=181363,kitVendor=166133,exp=9}, -- PROW 2:379:333023:advanced_family
    {ref="4:519",spell=333027,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=62046,minLevel=60,rewardItem=182589,previous={62045},progressPrevious=true}, -- PROW 4:519:333027:staged_reward
    {ref="2:325",spell=334365,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=171973,item=180726,points={{1707,31.6,48}},costs={{"c",1813,2500}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:325:334365:vendor
    {ref="2:340",spell=334365,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=159238,item=180726,points={{1536,55.2,68.2}},costs={{"c",1813,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:340:334365:vendor
    {ref="2:358",spell=334365,kind="progress_family",rule="conservatory",rewardItem=180726,covenant=3,zoneMap=1662,spirits={177700,177699,177698},catalyst=176832,quantity=4,exp=9}, -- PROW 2:358:334365:progress_family
    {ref="2:373",spell=334365,kind="progress_family",rule="tribute",rewardItem=180726,covenant=2,zoneMap=1644,object=356712,npc=171836,exp=9}, -- PROW 2:373:334365:progress_family
    {ref="2:374",spell=334365,kind="progress_family",rule="tribute",rewardItem=180726,covenant=2,zoneMap=1644,object=356709,npc=171830,exp=9}, -- PROW 2:374:334365:progress_family
    {ref="2:365",spell=334366,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=174914,item=180730,points={{1701,60.2,33.2}},costs={{"c",1885,75},{"c",1813,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:365:334366:vendor
    {ref="2:320",spell=334382,kind="advanced_family",rule="ascension_trial",covenant=1,introQuest=60498,introTitle="Overcoming the Trial",npc=172325,boss="Mad Mortimer",trial="Loyalty",exp=9}, -- PROW 2:320:334382:advanced_family
    {ref="2:319",spell=334386,kind="residual_action",rule="local_object",rewardItem=180762,zoneMap=1533,object=356818,flag=61688,points={{1533,60.2,78.2}},covenant=1,instruction="Inspect the exact local treasure only after confirming the required anima channel and actual availability.",exp=9}, -- PROW 2:319:334386:residual_action
    {ref="2:328",spell=334386,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=174937,item=180762,points={{1708,63.3,30.6}},costs={{"c",1885,100},{"c",1813,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:328:334386:vendor
    {ref="2:316",spell=334391,kind="quest",scope="conditional_solo_prerequisite_review",quest=58181,rewardItem=180763,claimOnly=true,condition="Kyrian Phalynx: Building the Base and A New Age distinct terminal rewards; inspect current covenant chapter/renown before routing.",exp=9}, -- PROW 2:316:334391:quest
    {ref="2:329",spell=334398,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=174937,item=180764,points={{1708,63.3,30.6}},costs={{"c",1813,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:329:334398:vendor
    {ref="2:318",spell=334403,kind="observed_family",rule="renown",rewardItem=180765,covenant=1,renown=39,exp=9}, -- PROW 2:318:334403:observed_family
    {ref="2:315",spell=334406,kind="quest",scope="conditional_solo_prerequisite_review",quest=61697,rewardItem=180766,claimOnly=true,condition="Kyrian Phalynx: Building the Base and A New Age distinct terminal rewards; inspect current covenant chapter/renown before routing.",exp=9}, -- PROW 2:315:334406:quest
    {ref="2:323",spell=334408,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=171973,item=180767,points={{1707,31.6,48}},costs={{"c",1813,2500}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:323:334408:vendor
    {ref="2:322",spell=334409,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=171973,item=180768,points={{1707,31.6,48}},costs={{"c",1813,2500}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:322:334409:vendor
    {ref="4:486",spell=334433,kind="local_source",scope="conditional_solo_prerequisite_review",rule="treasure",rewardItem=180772,target=355449,zoneMap=1533,flag=61183,previous={61191},achievement=14339,points={{1533,36.1,26.6}},detail="Lost shards achievement and exact predecessor complete. Check Silverwind Larion bell and spawned chest; verify actual claim."}, -- PROW 4:486:334433:local_source
    {ref="2:324",spell=336039,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=171973,item=181300,points={{1707,31.6,48}},costs={{"c",1813,2500}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:324:336039:vendor
    {ref="2:339",spell=336039,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=159238,item=181300,points={{1536,55.2,68.2}},costs={{"c",1813,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:339:336039:vendor
    {ref="2:356",spell=336039,kind="progress_family",rule="conservatory",rewardItem=181300,covenant=3,zoneMap=1662,spirits={178878,178877,178874},catalyst=176832,quantity=4,exp=9}, -- PROW 2:356:336039:progress_family
    {ref="2:371",spell=336039,kind="progress_family",rule="tribute",rewardItem=181300,covenant=2,zoneMap=1644,object=356697,npc=171833,exp=9}, -- PROW 2:371:336039:progress_family
    {ref="2:372",spell=336039,kind="progress_family",rule="tribute",rewardItem=181300,covenant=2,zoneMap=1644,object=356693,npc=168444,exp=9}, -- PROW 2:372:336039:progress_family
    {ref="2:334",spell=336041,kind="advanced_family",rule="covenant_craft",rewardItem=182078,covenant=4,zoneMap=1536,exp=9}, -- PROW 2:334:336041:advanced_family
    {ref="2:337",spell=336041,kind="residual_action",rule="offer",rewardItem=182078,npcs={167042},covenant=4,exp=9}, -- PROW 2:337:336041:residual_action
    {ref="2:321",spell=336064,kind="advanced_family",rule="ascension_trial",covenant=1,introQuest=60498,introTitle="Overcoming the Trial",npc=172333,boss="Azaruux",trial="Wisdom",exp=9}, -- PROW 2:321:336064:advanced_family
    {ref="2:338",spell=336064,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=159238,item=181317,points={{1536,55.2,68.2}},costs={{"c",1813,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:338:336064:vendor
    {ref="2:355",spell=336064,kind="progress_family",rule="conservatory",rewardItem=181317,covenant=3,zoneMap=1662,spirits={178879,178880,178881},catalyst=176832,quantity=4,exp=9}, -- PROW 2:355:336064:progress_family
    {ref="2:375",spell=336064,kind="progress_family",rule="tribute",rewardItem=181317,covenant=2,zoneMap=1644,object=356728,npc=171831,exp=9}, -- PROW 2:375:336064:progress_family
    {ref="2:376",spell=336064,kind="progress_family",rule="tribute",rewardItem=181317,covenant=2,zoneMap=1644,object=356725,npc=168447,exp=9}, -- PROW 2:376:336064:progress_family
    {ref="2:385",spell=339956,kind="torghast_trial",scope="conditional_solo_prerequisite_review",rewardItem=186655,achievement=15089,mode="flawless",layer=12,points={{1543,48.2,39.4}},exp=9}, -- PROW 2:385:339956:torghast_trial
    {ref="2:311",spell=341766,kind="advanced_family",rule="mission",rewardItem=183615,followerType=123,maps={1698,1699,1700,1701,1702,1703,1707,1708},exp=9}, -- PROW 2:311:341766:advanced_family
    {ref="2:310",spell=341776,kind="advanced_family",rule="mission",rewardItem=183618,followerType=123,maps={1698,1699,1700,1701,1702,1703,1707,1708},exp=9}, -- PROW 2:310:341776:advanced_family
    {ref="4:478",spell=342666,kind="cache_claim",scope="conditional_solo_prerequisite_review",quest=61098}, -- PROW 4:478:342666:cache_claim
    {ref="2:361",spell=342667,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=174766,item=183801,points={{1819,56.1,51.3}},costs={{"c",1813,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:361:342667:vendor
    {ref="2:312",spell=344574,kind="observed_family",rule="necroray",rewardItem=184160,container=184158,egg=184159,caches={181732,181733},exp=9}, -- PROW 2:312:344574:observed_family
    {ref="2:314",spell=344575,kind="observed_family",rule="necroray",rewardItem=184162,container=184158,egg=184159,caches={181732,181733},exp=9}, -- PROW 2:314:344575:observed_family
    {ref="2:313",spell=344576,kind="observed_family",rule="necroray",rewardItem=184161,container=184158,egg=184159,caches={181732,181733},exp=9}, -- PROW 2:313:344576:observed_family
    {ref="5:670",spell=344577,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=63684,minLevel=60,rewardItem=184168,starterItem=185475,exp=9}, -- PROW 5:670:344577:staged_reward
    {ref="2:388",spell=344578,kind="torghast_trial",scope="conditional_solo_prerequisite_review",rewardItem=184166,achievement=14570,mode="corridors",layer=8,points={{1543,48.2,39.4}},exp=9}, -- PROW 2:388:344578:torghast_trial
    {ref="1:116",spell=344659,kind="blocked",scope="conditional_solo_prerequisite_review",reason="Exact outstanding criteria/action not established",exp=9}, -- PROW 1:116:344659:blocked
    {ref="4:493",spell=347536,kind="cache_claim",scope="conditional_solo_prerequisite_review",quest=64266}, -- PROW 4:493:347536:cache_claim
    {ref="4:491",spell=347810,kind="cache_claim",scope="conditional_solo_prerequisite_review",quest=64012}, -- PROW 4:491:347810:cache_claim
    {ref="3:258",spell=350220,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=255019,item=192778,points={{2112,81.5,47.2}},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:258:350220:vendor
    {ref="2:396",spell=351408,kind="advanced_family",rule="criterion_quest",rewardItem=192792,achievement=19481,exp=10}, -- PROW 2:396:351408:advanced_family
    {ref="4:525",spell=352441,kind="assault_cache",scope="conditional_solo_prerequisite_review",rewardItem=186000,container=185991,quests={63823},unlockQuest=63902}, -- PROW 4:525:352441:assault_cache
    {ref="4:524",spell=352742,kind="assault_cache",scope="conditional_solo_prerequisite_review",rewardItem=186103,container=185992,quests={63543},unlockQuest=63902}, -- PROW 4:524:352742:assault_cache
    {ref="2:350",spell=353856,kind="observed_family",rule="renown",rewardItem=186493,covenant=3,renown=45,exp=9}, -- PROW 2:350:353856:observed_family
    {ref="2:362",spell=353857,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=174914,item=186494,points={{1701,60.2,33.2}},costs={{"c",1813,7500}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:362:353857:vendor
    {ref="4:496",spell=353859,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=64528,minLevel=60,rewardItem=186492,requiredCovenant=3,previous={64556},claimOnly=true,starterItem=187281}, -- PROW 4:496:353859:staged_reward
    {ref="2:382",spell=353866,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=174710,item=186478,points={{1699,54,25.6}},costs={{"c",1813,7500}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:382:353866:vendor
    {ref="2:369",spell=353872,kind="observed_family",rule="renown",rewardItem=186476,covenant=2,renown=45,exp=9}, -- PROW 2:369:353872:observed_family
    {ref="2:317",spell=353875,kind="observed_family",rule="renown",rewardItem=186482,covenant=1,renown=45,exp=9}, -- PROW 2:317:353875:observed_family
    {ref="4:495",spell=353877,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=64529,minLevel=60,rewardItem=186483,requiredCovenant=1,previous={64556},claimOnly=true,starterItem=187282}, -- PROW 4:495:353877:staged_reward
    {ref="2:327",spell=353880,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=174937,item=186485,points={{1708,63.3,30.6}},costs={{"c",1813,7500}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:327:353880:vendor
    {ref="2:333",spell=353883,kind="observed_family",rule="renown",rewardItem=186487,covenant=4,renown=45,exp=9}, -- PROW 2:333:353883:observed_family
    {ref="2:347",spell=353884,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=172176,item=186488,points={{1698,52.5,41.2}},costs={{"c",1813,7500}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:347:353884:vendor
    {ref="4:527",spell=354352,kind="cache_claim",scope="conditional_solo_prerequisite_review",quest=64267}, -- PROW 4:527:354352:cache_claim
    {ref="4:531",spell=354354,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=64202,minLevel=60,rewardItem=186713,previous={64197,64198,64199,64200,64201}}, -- PROW 4:531:354354:staged_reward
    {ref="4:490",spell=354355,kind="advanced_family",rule="criterion_quest",rewardItem=186654,achievement=15064}, -- PROW 4:490:354355:advanced_family
    {ref="4:492",spell=354359,kind="cache_claim",scope="conditional_solo_prerequisite_review",quest=64012}, -- PROW 4:492:354359:cache_claim
    {ref="4:503",spell=354362,kind="quest",scope="conditional_solo_prerequisite_review",quest=64292,rewardItem=186643,claimOnly=true,condition="Maelie: only one qualifying interaction per available day, six different days, then terminal claim. Find actual current spawn and check daily progress; do not assume historical coordinates active or repeat on same reset."}, -- PROW 4:503:354362:quest
    {ref="3:251",spell=359013,kind="vendor",scope="conditional_solo_prerequisite_review",exp=7,npc=180899,item=187595,points={{627,68.6,49.2}},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:251:359013:vendor
    {ref="2:246",spell=359318,kind="advanced_family",rule="mage_tower",rewardItem=188674,achievement=15310,zoneMap=646,npc=117871,points={{646,45.43,62.16}},exp=7}, -- PROW 2:246:359318:advanced_family
    {ref="4:532",spell=359381,kind="advanced_family",rule="criterion_quest",rewardItem=187673,achievement=15336}, -- PROW 4:532:359381:advanced_family
    {ref="4:590",spell=360954,kind="quest",scope="conditional_solo_prerequisite_review",quest=66027,rewardItem=194705,claimOnly=true,condition="Use exact saved terminal/predecessor quest IDs, not mount spell IDs as quests. Renewed Proto-Drake: Waking Shores Skyriding; Windborne Velocidrake: Ohn'ahran Plains Shady Sanctuary; Highland Drake: Azure Span Calling the Blue Dragons; Cliffside Wylderdrake: Thaldraszus Back to the Future; Winding Slitherdrake: Zaralek Cavern Worst of the Worst; Grotto Netherwing Drake: permanent Dragon Keeping questline; Flourishing Whimsydrake: Emerald Welcome, access via Ancient Bough portal and Merithria. Blizzard confirms Emerald Dream reward path. Route current first incomplete eligible campaign step rather than terminal quest blindly; skip collected mount, no fabricated full chain or duplicate quest waypoint."}, -- PROW 4:590:360954:quest
    {ref="2:387",spell=363136,kind="torghast_trial",scope="conditional_solo_prerequisite_review",rewardItem=188696,achievement=15254,mode="gauntlet",layer=4,points={{1543,48.2,39.4}},exp=9}, -- PROW 2:387:363136:torghast_trial
    {ref="2:389",spell=363178,kind="advanced_family",rule="torghast_drop",exp=9,points={{1543,48.2,39.4}}}, -- PROW 2:389:363178:advanced_family
    {ref="2:386",spell=363297,kind="torghast_trial",scope="conditional_solo_prerequisite_review",rewardItem=188736,achievement=15322,mode="flawless",layer=16,points={{1543,48.2,39.4}},exp=9}, -- PROW 2:386:363297:torghast_trial
    {ref="4:557",spell=363701,kind="quest",scope="conditional_solo_prerequisite_review",quest=65732,rewardItem=188808,claimOnly=true,condition="Patient Bufonid: seven daily turn-ins followed immediately by 65732. First three: 15 Vespoid Honey (quest-active), 30 Tenebrous Ribs, 200 Shrouded Cloth. Verify later materials and active quest before purchasing or farming; separate remaining reset waits from active work; no invented items."}, -- PROW 4:557:363701:quest
    {ref="4:625",spell=368893,kind="quest",scope="conditional_solo_prerequisite_review",quest=74563,rewardItem=204361,claimOnly=true,condition="Use exact saved terminal/predecessor quest IDs, not mount spell IDs as quests. Renewed Proto-Drake: Waking Shores Skyriding; Windborne Velocidrake: Ohn'ahran Plains Shady Sanctuary; Highland Drake: Azure Span Calling the Blue Dragons; Cliffside Wylderdrake: Thaldraszus Back to the Future; Winding Slitherdrake: Zaralek Cavern Worst of the Worst; Grotto Netherwing Drake: permanent Dragon Keeping questline; Flourishing Whimsydrake: Emerald Welcome, access via Ancient Bough portal and Merithria. Blizzard confirms Emerald Dream reward path. Route current first incomplete eligible campaign step rather than terminal quest blindly; skip collected mount, no fabricated full chain or duplicate quest waypoint."}, -- PROW 4:625:368893:quest
    {ref="4:620",spell=368896,kind="quest",scope="conditional_solo_prerequisite_review",quest=68795,rewardItem=194034,claimOnly=true,condition="Use exact saved terminal/predecessor quest IDs, not mount spell IDs as quests. Renewed Proto-Drake: Waking Shores Skyriding; Windborne Velocidrake: Ohn'ahran Plains Shady Sanctuary; Highland Drake: Azure Span Calling the Blue Dragons; Cliffside Wylderdrake: Thaldraszus Back to the Future; Winding Slitherdrake: Zaralek Cavern Worst of the Worst; Grotto Netherwing Drake: permanent Dragon Keeping questline; Flourishing Whimsydrake: Emerald Welcome, access via Ancient Bough portal and Merithria. Blizzard confirms Emerald Dream reward path. Route current first incomplete eligible campaign step rather than terminal quest blindly; skip collected mount, no fabricated full chain or duplicate quest waypoint."}, -- PROW 4:620:368896:quest
    {ref="4:575",spell=368899,kind="quest",scope="conditional_solo_prerequisite_review",quest=70220,rewardItem=194549,claimOnly=true,condition="Use exact saved terminal/predecessor quest IDs, not mount spell IDs as quests. Renewed Proto-Drake: Waking Shores Skyriding; Windborne Velocidrake: Ohn'ahran Plains Shady Sanctuary; Highland Drake: Azure Span Calling the Blue Dragons; Cliffside Wylderdrake: Thaldraszus Back to the Future; Winding Slitherdrake: Zaralek Cavern Worst of the Worst; Grotto Netherwing Drake: permanent Dragon Keeping questline; Flourishing Whimsydrake: Emerald Welcome, access via Ancient Bough portal and Merithria. Blizzard confirms Emerald Dream reward path. Route current first incomplete eligible campaign step rather than terminal quest blindly; skip collected mount, no fabricated full chain or duplicate quest waypoint."}, -- PROW 4:575:368899:quest
    {ref="4:579",spell=368901,kind="quest",scope="conditional_solo_prerequisite_review",quest=66040,rewardItem=194521,claimOnly=true,condition="Use exact saved terminal/predecessor quest IDs, not mount spell IDs as quests. Renewed Proto-Drake: Waking Shores Skyriding; Windborne Velocidrake: Ohn'ahran Plains Shady Sanctuary; Highland Drake: Azure Span Calling the Blue Dragons; Cliffside Wylderdrake: Thaldraszus Back to the Future; Winding Slitherdrake: Zaralek Cavern Worst of the Worst; Grotto Netherwing Drake: permanent Dragon Keeping questline; Flourishing Whimsydrake: Emerald Welcome, access via Ancient Bough portal and Merithria. Blizzard confirms Emerald Dream reward path. Route current first incomplete eligible campaign step rather than terminal quest blindly; skip collected mount, no fabricated full chain or duplicate quest waypoint."}, -- PROW 4:579:368901:quest
    {ref="2:47",spell=369666,kind="quest_progress",scope="conditional_solo_prerequisite_review",quest=65564}, -- PROW 2:47:369666:quest_progress
    {ref="2:45",spell=370620,kind="quest_progress",scope="conditional_solo_prerequisite_review",quest=65653}, -- PROW 2:45:370620:quest_progress
    {ref="2:46",spell=370620,kind="quest_progress",scope="conditional_solo_prerequisite_review",quest=63490}, -- PROW 2:46:370620:quest_progress
    {ref="2:422",spell=373967,kind="advanced_family",rule="criterion_quest",rewardItem=192751,achievement=19486,exp=10}, -- PROW 2:422:373967:advanced_family
    {ref="2:391",spell=374032,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=70821,rewardItem=192761,choiceGroup="skitterfly",points={{2022,47.7,83.2}},exp=10}, -- PROW 2:391:374032:free_claim
    {ref="2:394",spell=374032,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=189226,item=192761,points={{2022,47.1,82.6}},costs={{"i",193053,20},{"i",201401,5},{"c",2003,750}},reps={{2507,25}},factions={},classes={},races={},remote=true}, -- PROW 2:394:374032:vendor
    {ref="2:392",spell=374034,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=70821,rewardItem=192762,choiceGroup="skitterfly",points={{2022,47.7,83.2}},exp=10}, -- PROW 2:392:374034:free_claim
    {ref="2:395",spell=374034,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=189226,item=192762,points={{2022,47.1,82.6}},costs={{"i",193053,20},{"i",201401,5},{"c",2003,750}},reps={{2507,25}},factions={},classes={},races={},remote=true}, -- PROW 2:395:374034:vendor
    {ref="2:393",spell=374048,kind="advanced_family",rule="scout_pack",faction=2507,renown=25,maps={2022,2023,2024,2025,2112},exp=10}, -- PROW 2:393:374048:advanced_family
    {ref="4:581",spell=374071,kind="advanced_family",rule="criterion_quest",rewardItem=192765,achievement=19485}, -- PROW 4:581:374071:advanced_family
    {ref="2:425",spell=374097,kind="advanced_family",rule="criterion_quest",rewardItem=192774,achievement=16492,exp=10}, -- PROW 2:425:374097:advanced_family
    {ref="2:426",spell=374098,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=196516,item=192775,points={{2112,38.1,37.7},{2151,35.7,59.8}},costs={{"c",2118,2000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 2:426:374098:vendor
    {ref="1:133",spell=374155,kind="blocked",scope="conditional_solo_prerequisite_review",reason="Exact outstanding criteria/action not established",exp=10}, -- PROW 1:133:374155:blocked
    {ref="2:398",spell=374172,kind="advanced_family",rule="criterion_quest",rewardItem=192788,achievement=19482,exp=10}, -- PROW 2:398:374172:advanced_family
    {ref="2:397",spell=374196,kind="observed_family",rule="huntcache",rewardItem=192791,container=200468,quest=70906,reps={{2503,5}},exp=10}, -- PROW 2:397:374196:observed_family
    {ref="2:420",spell=374204,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=209192,item=192796,points={{2025,61.4,31.4}},costs={{"c",2657,20000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 2:420:374204:vendor
    {ref="4:577",spell=374247,kind="quest",scope="conditional_solo_prerequisite_review",quest=71209,rewardItem=192799,claimOnly=true,condition="Lizi: five daily quests after Initiate's Day Out; day one 20 Fluorescent Fluid, day three 10 Thousandbite Piranha. Day two source conflict: 20 High-Fiber Leaf in Method versus 10 in early Wowhead; actual quest authoritative. Do not invent fourth/fifth items or buy before actual requirements."}, -- PROW 4:577:374247:quest
    {ref="2:423",spell=374278,kind="residual_action",rule="combine",rewardItem=192807,material=209419,quantity=20,exp=10}, -- PROW 2:423:374278:residual_action
    {ref="5:671",spell=376873,kind="progress_family",rule="active_quest",rewardItem=198870,quest=72738,previous=72808,zoneMap=2022,points={{2022,20,40}},claimOnly=true,exp=10}, -- PROW 5:671:376873:progress_family
    {ref="2:399",spell=376875,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=70972,rewardItem=198872,choiceGroup="scouting_ottuk",points={{2024,13.8,49.7}},exp=10}, -- PROW 2:399:376875:free_claim
    {ref="2:403",spell=376875,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=193006,item=198872,points={{2024,13.16,49.2}},costs={{"i",201403,2},{"i",201400,2},{"c",2003,750}},reps={{2511,25}},factions={},classes={},races={},remote=true}, -- PROW 2:403:376875:vendor
    {ref="2:400",spell=376880,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=70972,rewardItem=200118,choiceGroup="scouting_ottuk",points={{2024,13.8,49.7}},exp=10}, -- PROW 2:400:376880:free_claim
    {ref="2:404",spell=376880,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=193006,item=200118,points={{2024,13.16,49.2}},costs={{"i",201403,2},{"i",201400,2},{"c",2003,750}},reps={{2511,25}},factions={},classes={},races={},remote=true}, -- PROW 2:404:376880:vendor
    {ref="2:407",spell=376898,kind="blocked",scope="conditional_solo_prerequisite_review",reason="Exact outstanding criteria/action not established",exp=10}, -- PROW 2:407:376898:blocked
    {ref="2:401",spell=376910,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=72328,rewardItem=201426,choiceGroup="war_ottuk",points={{2024,13.8,49.7}},exp=10}, -- PROW 2:401:376910:free_claim
    {ref="2:405",spell=376910,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=193006,item=201426,points={{2024,13.16,49.2}},costs={{"i",201403,5},{"i",201400,5},{"c",2003,1000}},reps={{2511,30}},factions={},classes={},races={},remote=true}, -- PROW 2:405:376910:vendor
    {ref="2:8",spell=376912,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=15834}, -- PROW 2:8:376912:milestone
    {ref="2:9",spell=376912,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=15833}, -- PROW 2:9:376912:milestone
    {ref="2:402",spell=376913,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=72328,rewardItem=201425,choiceGroup="war_ottuk",points={{2024,13.8,49.7}},exp=10}, -- PROW 2:402:376913:free_claim
    {ref="2:406",spell=376913,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=193006,item=201425,points={{2024,13.16,49.2}},costs={{"i",201403,5},{"i",201400,5},{"c",2003,1000}},reps={{2511,30}},factions={},classes={},races={},remote=true}, -- PROW 2:406:376913:vendor
    {ref="2:390",spell=385260,kind="advanced_family",rule="criterion_quest",rewardItem=198822,achievement=19479,exp=10}, -- PROW 2:390:385260:advanced_family
    {ref="2:424",spell=385262,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=210608,item=198824,points={{2022,58.4,67.8},{2023,64.2,41.6},{2024,45.6,39.7},{2025,51.1,43.4}},costs={{"i",207026,1000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 2:424:385262:vendor
    {ref="4:609",spell=394216,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=72263,rewardItem=201702,choiceGroup="vorquin",points={{2118,45.3,61.3}}}, -- PROW 4:609:394216:free_claim
    {ref="4:611",spell=394218,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=72263,rewardItem=201704,choiceGroup="vorquin",points={{2118,45.3,61.3}}}, -- PROW 4:611:394218:free_claim
    {ref="4:608",spell=394219,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=72263,rewardItem=201720,choiceGroup="vorquin",points={{2118,45.3,61.3}}}, -- PROW 4:608:394219:free_claim
    {ref="4:610",spell=394220,kind="free_claim",scope="conditional_solo_prerequisite_review",quest=72263,rewardItem=201719,choiceGroup="vorquin",points={{2118,45.3,61.3}}}, -- PROW 4:610:394220:free_claim
    {ref="4:576",spell=395644,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=72512,minLevel=10,previous={66676}}, -- PROW 4:576:395644:staged_reward
    {ref="3:257",spell=404018,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=255019,item=210140,points={{2112,81.5,47.2}},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:257:404018:vendor
    {ref="4:591",spell=407555,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=73199,minLevel=36,rewardItem=206162,allowedClasses={5,7,8,9,11,13},previous={73197,73198},claimOnly=true}, -- PROW 4:591:407555:staged_reward
    {ref="2:409",spell=408313,kind="quest",scope="conditional_solo_prerequisite_review",quest=75598,rewardItem=205155,claimOnly=true,condition="Big Slick: use actual Glimmerogg Racer friendship and Briggul available daily/eligible bonus turn-ins. Do not guess days remaining or farm unnecessary pet items; shared Zaralek objectives only where verified.",exp=10}, -- PROW 2:409:408313:quest
    {ref="4:624",spell=408648,kind="progress_family",rule="criterion_nav",achievement=17785,activity="treasure",criteriaPoints={{"Chest of the Flights",2133,56.03,3.07},{"Charred Egg",2133,30.06,41.93},{"Long-Lost Cache",2133,62.71,53.75}}}, -- PROW 4:624:408648:progress_family
    {ref="2:408",spell=408653,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=204693,item=205209,points={{2133,58.1,53.8}},costs={{"i",205188,85},{"i",204985,170}},reps={{2564,3}},factions={},classes={},races={},remote=true}, -- PROW 2:408:408653:vendor
    {ref="3:211",spell=408654,kind="residual_action",rule="offer",rewardItem=205208,npcs={98685,98690,101759,118828,151955,151987,180899,234555,239840,252687,255019},limited=true}, -- PROW 3:211:408654:residual_action
    {ref="2:410",spell=408655,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=202468,item=205207,points={{2133,56.5,55.6}},costs={{"c",2003,800}},reps={{2564,18}},factions={},classes={},races={},remote=true}, -- PROW 2:410:408655:vendor
    {ref="4:573",spell=412088,kind="quest",scope="conditional_solo_prerequisite_review",quest=76465,rewardItem=206156,claimOnly=true,condition="Use exact saved terminal/predecessor quest IDs, not mount spell IDs as quests. Renewed Proto-Drake: Waking Shores Skyriding; Windborne Velocidrake: Ohn'ahran Plains Shady Sanctuary; Highland Drake: Azure Span Calling the Blue Dragons; Cliffside Wylderdrake: Thaldraszus Back to the Future; Winding Slitherdrake: Zaralek Cavern Worst of the Worst; Grotto Netherwing Drake: permanent Dragon Keeping questline; Flourishing Whimsydrake: Emerald Welcome, access via Ancient Bough portal and Merithria. Blizzard confirms Emerald Dream reward path. Route current first incomplete eligible campaign step rather than terminal quest blindly; skip collected mount, no fabricated full chain or duplicate quest waypoint."}, -- PROW 4:573:412088:quest
    {ref="4:440",spell=413825,kind="quest",scope="conditional_solo_prerequisite_review",quest=75874,rewardItem=206566,claimOnly=true,condition="Time to Fly: respective Horde Zuldazar and Alliance Boralus quest offers, historical level 30; confirm current faction and level, do not auto-route wrong faction or assume learning counterpart."}, -- PROW 4:440:413825:quest
    {ref="4:416",spell=413827,kind="quest",scope="conditional_solo_prerequisite_review",quest=75877,rewardItem=206567,claimOnly=true,condition="Time to Fly: respective Horde Zuldazar and Alliance Boralus quest offers, historical level 30; confirm current faction and level, do not auto-route wrong faction or assume learning counterpart."}, -- PROW 4:416:413827:quest
    {ref="5:672",spell=418078,kind="advanced_family",rule="pattie_secret",achievement=18646,exp=10}, -- PROW 5:672:418078:advanced_family
    {ref="3:272",spell=420097,kind="vendor",scope="conditional_solo_prerequisite_review",npc=158061,item=208572,points={{71,62.6,50.4}},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:272:420097:vendor
    {ref="2:418",spell=423873,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=208156,item=209949,points={{2200,50.3,61.6}},costs={{"c",2003,1200}},reps={{2574,17}},factions={},classes={},races={},remote=true}, -- PROW 2:418:423873:vendor
    {ref="2:417",spell=423891,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=208156,item=209951,points={{2200,50.3,61.6}},costs={{"c",2003,1200}},reps={{2574,17}},factions={},classes={},races={},remote=true}, -- PROW 2:417:423891:vendor
    {ref="5:673",spell=424082,kind="progress_family",rule="held_pair",rewardItem=210022,materials={{209055,1},{209781,1},{208984,1}},instruction="All three exact boosters held. Check actual Empowered Arcane Forge access; combine manually there. Do not recommend group-dependent booster gathering.",exp=10}, -- PROW 5:673:424082:progress_family
    {ref="4:572",spell=425338,kind="quest",scope="conditional_solo_prerequisite_review",quest=76318,rewardItem=210412,claimOnly=true,condition="Use exact saved terminal/predecessor quest IDs, not mount spell IDs as quests. Renewed Proto-Drake: Waking Shores Skyriding; Windborne Velocidrake: Ohn'ahran Plains Shady Sanctuary; Highland Drake: Azure Span Calling the Blue Dragons; Cliffside Wylderdrake: Thaldraszus Back to the Future; Winding Slitherdrake: Zaralek Cavern Worst of the Worst; Grotto Netherwing Drake: permanent Dragon Keeping questline; Flourishing Whimsydrake: Emerald Welcome, access via Ancient Bough portal and Merithria. Blizzard confirms Emerald Dream reward path. Route current first incomplete eligible campaign step rather than terminal quest blindly; skip collected mount, no fabricated full chain or duplicate quest waypoint."}, -- PROW 4:572:425338:quest
    {ref="4:574",spell=427041,kind="quest_progress",scope="conditional_solo_prerequisite_review",quest=77762}, -- PROW 4:574:427041:quest_progress
    {ref="2:411",spell=427222,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=211209,item=210831,points={{2200,50.2,61.8}},costs={{"c",2777,1}},reps={{2574,5}},factions={},classes={},races={},remote=true}, -- PROW 2:411:427222:vendor
    {ref="2:416",spell=427224,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=211209,item=210833,points={{2200,50.2,61.8}},costs={{"c",2777,1}},reps={{2574,5}},factions={},classes={},races={},remote=true}, -- PROW 2:416:427224:vendor
    {ref="2:415",spell=427226,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=211209,item=210945,points={{2200,50.2,61.8}},costs={{"c",2777,1}},reps={{2574,5}},factions={},classes={},races={},remote=true}, -- PROW 2:415:427226:vendor
    {ref="2:413",spell=427546,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=211209,item=210946,points={{2200,50.2,61.8}},costs={{"c",2777,1}},reps={{2574,5}},factions={},classes={},races={},remote=true}, -- PROW 2:413:427546:vendor
    {ref="2:412",spell=427549,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=211209,item=210948,points={{2200,50.2,61.8}},costs={{"c",2777,1}},reps={{2574,5}},factions={},classes={},races={},remote=true}, -- PROW 2:412:427549:vendor
    {ref="2:414",spell=427724,kind="vendor",scope="conditional_solo_prerequisite_review",exp=10,npc=211209,item=210969,points={{2200,50.2,61.8}},costs={{"c",2777,1}},reps={{2574,5}},factions={},classes={},races={},remote=true}, -- PROW 2:414:427724:vendor
    {ref="3:187",spell=427777,kind="vendor",scope="conditional_solo_prerequisite_review",npc=211812,item=210973,points={{37,32.2,50.4}},costs={{"i",49927,270}},reps={},factions={"Alliance"},classes={},races={},remote=false,limited=true}, -- PROW 3:187:427777:vendor
    {ref="3:190",spell=427777,kind="vendor",scope="conditional_solo_prerequisite_review",npc=214481,item=210973,points={{1,41.9,17.3}},costs={{"i",49927,270}},reps={},factions={"Horde"},classes={},races={},remote=false,limited=true}, -- PROW 3:190:427777:vendor
    {ref="2:433",spell=428068,kind="progress_family",rule="ordered_quest",rewardItem=211089,quest=90136,previous={90129,90130,90131,90132,90133,90135,90523},points={{2339,34,68.2}},exp=11}, -- PROW 2:433:428068:progress_family
    {ref="4:196",spell=430225,kind="quest",scope="conditional_solo_prerequisite_review",quest=78189,rewardItem=211873,claimOnly=true,condition="Gilnean Prowler: actual Reclamation of Gilneas campaign state and next available quest before 78189; don't route terminal reward when starter or phase unavailable."}, -- PROW 4:196:430225:quest
    {ref="3:197",spell=432455,kind="residual_action",rule="cache",rewardItem=212599,container=216874,quest=73192,requiredFaction="Alliance"}, -- PROW 3:197:432455:residual_action
    {ref="3:198",spell=432455,kind="residual_action",rule="cache",rewardItem=212599,container=216874,quest=79558,requiredFaction="Horde"}, -- PROW 3:198:432455:residual_action
    {ref="4:667",spell=442358,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=84025,minLevel=0,rewardItem=221765,previous={84024},claimOnly=true}, -- PROW 4:667:442358:staged_reward
    {ref="2:96",spell=446052,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=81510,minLevel=80,rewardItem=219391,previous={81514},progressPrevious=true,exp=11}, -- PROW 2:96:446052:staged_reward
    {ref="4:699",spell=447173,kind="quest_progress",scope="conditional_solo_prerequisite_review",quest=96510}, -- PROW 4:699:447173:quest_progress
    {ref="4:688",spell=447195,kind="progress_family",rule="criterion_nav",achievement=40702,activity="glyph",criteriaPoints={{"Dhar Oztan",2248,23.05,58.6},{"Dhar Durgaz",2248,44.51,79.73},{"Sunken Shield",2248,68.28,71.83},{"Cinderbrew Meadery",2248,78.23,42.64},{"Ironwold",2248,71.91,47.19},{"Mourning Rise",2248,62.1,44.86},{"The Three Shields",2248,75.72,22.13},{"Thunderhead Peak",2248,56.19,17.79},{"Thul Medran",2248,47.76,26.74},{"Storm's Watch",2248,37.85,40.94},{"The Stonevault Exterior",2214,46.85,10.19},{"Gundargaz",2214,49.02,31.61},{"Lost Mines",2214,57.26,31.59},{"Chittering Den",2214,69.42,34.45},{"The Rumbling Wastes",2214,56.26,56.07},{"Taelloch Mine",2214,62.89,66.1},{"The Waterworks",2214,46.43,51.57},{"The Living Grotto",2214,49.33,66.13},{"Abyssal Excavation",2214,63.9,94.93},{"Dunelle's Kindness",2215,69.94,44.2},{"Sanguine Grasps",2215,63.65,65.35},{"The Fangs",2215,62.96,51.84},{"Tenir's Ascent",2215,57.68,64.6},{"Sina's Yearning",2215,57.17,32.59},{"Mereldar",2215,43.32,52.75},{"Fortune's Fall",2215,30.79,51.56},{"Bleak Sand",2215,62.76,7.21},{"Velhan's Claim",2215,45.69,12.3},{"Priory of the Sacred Flame",2215,35.4,33.85},{"Arathi's End",2255,63.43,16.98},{"Trickling Abyss",2255,70.58,25.19},{"Siegehold",2255,46.69,21.29},{"Ruptured Lake",2255,25.14,40.58},{"Eye of Ansurek",2255,43.12,57.02},{"Silken Ward",2255,57.61,57.55},{"Untamed Valley",2255,65.43,51.76},{"Rak-Ush",2255,73.21,84.11},{"The Maddening Deep",2255,66.29,85.05},{"Old Sacrificial Pit",2213,13.32,33.52}}}, -- PROW 4:688:447195:progress_family
    {ref="4:641",spell=448850,kind="advanced_family",rule="derby",achievement=40539,buff=456024,maps={2248,2214,2215,2255}}, -- PROW 4:641:448850:advanced_family
    {ref="2:428",spell=448934,kind="advanced_family",rule="criterion_quest",rewardItem=223313,achievement=41201,exp=11}, -- PROW 2:428:448934:advanced_family
    {ref="2:28",spell=449415,kind="advanced_family",rule="criterion_quest",rewardItem=223572,achievement=40307}, -- PROW 2:28:449415:advanced_family
    {ref="4:631",spell=451489,kind="quest_progress",scope="conditional_solo_prerequisite_review",quest=83722}, -- PROW 4:631:451489:quest_progress
    {ref="3:218",spell=452643,kind="vendor",scope="conditional_solo_prerequisite_review",exp=1,npc=234555,item=224398,points={{84,56,19},{85,52.8,83}},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:218:452643:vendor
    {ref="3:222",spell=452645,kind="vendor",scope="conditional_solo_prerequisite_review",exp=2,npc=98685,item=224399,points={{111,54.4,38.8}},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:222:452645:vendor
    {ref="2:94",spell=452779,kind="blocked",scope="conditional_solo_prerequisite_review",reason="Exact outstanding criteria/action not established",exp=11}, -- PROW 2:94:452779:blocked
    {ref="3:271",spell=463133,kind="blocked",scope="conditional_solo_prerequisite_review",reason="Exact outstanding criteria/action not established"}, -- PROW 3:271:463133:blocked
    {ref="4:676",spell=466001,kind="cache_claim",scope="conditional_solo_prerequisite_review",quest=85807}, -- PROW 4:676:466001:cache_claim
    {ref="4:678",spell=466014,kind="cache_claim",scope="conditional_solo_prerequisite_review",quest=85809}, -- PROW 4:678:466014:cache_claim
    {ref="4:680",spell=466022,kind="cache_claim",scope="conditional_solo_prerequisite_review",quest=85810}, -- PROW 4:680:466022:cache_claim
    {ref="4:674",spell=466024,kind="cache_claim",scope="conditional_solo_prerequisite_review",quest=85806}, -- PROW 4:674:466024:cache_claim
    {ref="3:228",spell=468353,kind="vendor",scope="conditional_solo_prerequisite_review",exp=3,npc=98690,item=231374,points={},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:228:468353:vendor
    {ref="3:213",spell=471538,kind="residual_action",rule="offer",rewardItem=232624,npcs={98685,98690,101759,118828,151955,151987,180899,234555,239840,252687,255019},limited=true}, -- PROW 3:213:471538:residual_action
    {ref="4:662",spell=471562,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=85811,minLevel=80,rewardItem=232639,previous={85799,85800,85801,85802,85803}}, -- PROW 4:662:471562:staged_reward
    {ref="3:192",spell=472253,kind="vendor",scope="conditional_solo_prerequisite_review",npc=15909,item=232901,points={{80,53.8,35.3}},costs={{"i",21100,75}},reps={},factions={},classes={},races={},remote=false,limited=true}, -- PROW 3:192:472253:vendor
    {ref="3:193",spell=472253,kind="vendor",scope="conditional_solo_prerequisite_review",npc=15898,item=232901,points={{80,36.6,58.6},{85,48.6,57},{87,29.6,14.6},{88,70.6,28},{89,34.6,12.6},{90,66.2,35.8}},costs={{"i",21100,75}},reps={},factions={},classes={},races={},remote=false,limited=true}, -- PROW 3:193:472253:vendor
    {ref="3:194",spell=472253,kind="vendor",scope="conditional_solo_prerequisite_review",npc=15864,item=232901,points={{80,53.6,35.3}},costs={{"i",21100,75}},reps={},factions={},classes={},races={},remote=false,limited=true}, -- PROW 3:194:472253:vendor
    {ref="4:660",spell=472752,kind="advanced_family",rule="criterion_quest",rewardItem=232991,achievement=41133}, -- PROW 4:660:472752:advanced_family
    {ref="4:671",spell=473188,kind="cache_claim",scope="conditional_solo_prerequisite_review",quest=85808}, -- PROW 4:671:473188:cache_claim
    {ref="2:247",spell=473472,kind="advanced_family",rule="criterion_quest",rewardItem=235515,achievement=40953,exp=8}, -- PROW 2:247:473472:advanced_family
    {ref="4:661",spell=474086,kind="quest",scope="conditional_solo_prerequisite_review",quest=86485,rewardItem=233489,claimOnly=true,condition="Prismatic Snapdragon: A Lifeline then ten daily quests, actual available stage and items; do not schedule final 86485 before predecessor or assume every stage shares daily reset."}, -- PROW 4:661:474086:quest
    {ref="3:247",spell=1214920,kind="vendor",scope="conditional_solo_prerequisite_review",exp=6,npc=151987,item=234716,points={{624,42.8,54.5}},costs={{"c",1166,5000}},reps={},factions={"Horde"},classes={},races={},remote=false}, -- PROW 3:247:1214920:vendor
    {ref="3:250",spell=1214920,kind="vendor",scope="conditional_solo_prerequisite_review",exp=6,npc=151955,item=234716,points={{622,36.9,72.5}},costs={{"c",1166,5000}},reps={},factions={"Alliance"},classes={},races={},remote=false}, -- PROW 3:250:1214920:vendor
    {ref="3:252",spell=1214940,kind="vendor",scope="conditional_solo_prerequisite_review",exp=7,npc=180899,item=234721,points={{627,68.6,49.2}},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:252:1214940:vendor
    {ref="3:238",spell=1214946,kind="vendor",scope="conditional_solo_prerequisite_review",exp=4,npc=101759,item=234730,points={},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:238:1214946:vendor
    {ref="3:243",spell=1214974,kind="vendor",scope="conditional_solo_prerequisite_review",exp=5,npc=118828,item=234740,points={{554,43,55.4}},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:243:1214974:vendor
    {ref="2:429",spell=1218314,kind="advanced_family",rule="vision",rewardItem=235709,achievement=41966,zoneMap=2339,masks=8,points={{2339,34.6,68.45}},exp=11}, -- PROW 2:429:1218314:advanced_family
    {ref="2:434",spell=1218316,kind="vendor",scope="conditional_solo_prerequisite_review",exp=11,npc=238138,item=235711,points={{2339,34.4,68.4}},costs={{"c",3149,40000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 2:434:1218316:vendor
    {ref="4:652",spell=1221132,kind="staged_reward",scope="conditional_solo_prerequisite_review",quest=88976,minLevel=80,rewardItem=242713,claimOnly=true}, -- PROW 4:652:1221132:staged_reward
    {ref="4:648",spell=1223191,kind="advanced_family",rule="criterion_quest",rewardItem=237485,achievement=41980}, -- PROW 4:648:1223191:advanced_family
    {ref="3:210",spell=1226144,kind="residual_action",rule="offer",rewardItem=238739,npcs={98685,98690,101759,118828,151955,151987,180899,234555,239840,252687,255019},limited=true}, -- PROW 3:210:1226144:residual_action
    {ref="4:689",spell=1233516,kind="quest",scope="conditional_solo_prerequisite_review",quest=85213,rewardItem=242715,claimOnly=true,condition="K'arroc Swiftwing: actual Midnight prologue progress, 85212 candidate and quest 85213 availability; no obsolete prepatch-only or current availability inference from date alone."}, -- PROW 4:689:1233516:quest
    {ref="4:654",spell=1233559,kind="quest",scope="conditional_solo_prerequisite_review",quest=90769,rewardItem=242733,claimOnly=true,condition="Blue Barry: K'aresh Trust renown 9 and Ba'eth four-day chain, actual current quest stage and reset; no terminal claim before last stage."}, -- PROW 4:654:1233559:quest
    {ref="4:659",spell=1233561,kind="residual_action",rule="cache",rewardItem=242734,container=245611,quest=85460,accountFirst=true}, -- PROW 4:659:1233561:residual_action
    {ref="3:254",spell=1237631,kind="vendor",scope="conditional_solo_prerequisite_review",exp=8,npc=239840,item=245695,points={{862,46.1,94.9},{1161,70.8,17.3}},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:254:1237631:vendor
    {ref="3:253",spell=1237703,kind="vendor",scope="conditional_solo_prerequisite_review",exp=8,npc=239840,item=245694,points={{862,46.1,94.9},{1161,70.8,17.3}},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:253:1237703:vendor
    {ref="4:730",spell=1243582,kind="quest",scope="conditional_solo_prerequisite_review",quest=92899,rewardItem=246731,claimOnly=true,condition="Dusk Grimlynx: History Lesson and prior quest candidate, resolve zone/map mismatch before waypoint; use current earliest eligible quest, not assumed location."}, -- PROW 4:730:1243582:quest
    {ref="4:700",spell=1243598,kind="advanced_family",rule="haranir_recruit",achievement=61506,quest=95324,exp=12}, -- PROW 4:700:1243598:advanced_family
    {ref="4:649",spell=1250578,kind="advanced_family",rule="phase_orbs",rewardItem=250240,achievement=61017,wrap=235499,system=29,tree=1115,talent="Secrets of the Depths",aura=1214374,zoneMap=2371,maps={2371,2472},upgradePoint={2371,50.3,36.3},points={{2371,43.1,21.6},{2371,44.2,16.9},{2371,47.2,15.8},{2371,47.7,37.3},{2371,48.6,38.5},{2371,50.1,36.2},{2371,50.5,54.1},{2371,50.6,35.1},{2371,51,36.7},{2371,51,69.1},{2371,51.2,67.7},{2371,52.2,64.9},{2371,53.4,20.6},{2371,53.7,48.4},{2371,54.3,63.2},{2371,54.5,50.1},{2371,54.9,63.8},{2371,56,21.5},{2371,56.5,20.9},{2371,58.9,57.5},{2371,59.4,60.5},{2371,60.3,28.4},{2371,60.5,55.5},{2371,60.6,29.7},{2371,60.6,42},{2371,61.1,27.3},{2371,61.2,39.2},{2371,62.6,41.6},{2371,64,46},{2371,64.9,52.2},{2371,64.9,55},{2371,66,48.8},{2371,69.7,55.3},{2371,70.3,32},{2371,74,57.5},{2371,75.7,34.4},{2371,76,32.6},{2371,76,58.2},{2371,77.3,38},{2371,78.4,48.9},{2472,34.9,57.9},{2472,39.6,32.4},{2472,40.2,68.2},{2472,42.8,50.3},{2472,44.3,26.9},{2472,44.3,34.6},{2472,45.2,50},{2472,48.6,70.2},{2472,53.2,60.4},{2472,55.8,33.6},{2472,56.5,86.7},{2472,60.5,57.2},{2472,60.7,55.3},{2472,61.1,89},{2472,62.1,29.3}},exp=11}, -- PROW 4:649:1250578:advanced_family
    {ref="2:440",spell=1251433,kind="observed_family",rule="preyvendor",rewardItem=250782,npcs={241928,248658,257632,257633},exp=12}, -- PROW 2:440:1251433:observed_family
    {ref="4:735",spell=1253924,kind="progress_family",rule="criterion_nav",achievement=62386,activity="treasure",criteriaPoints={{"Final Clutch of Predaxas",2405,48.9,78.31},{"Bloody Sack",2405,64.5,75.49},{"Stellar Stash",2444,53.2,32.23},{"Scout's Pack",2444,49.05,20.12},{"Quivering Egg",2405,31.46,44.49},{"Discarded Energy Pike",2405,35.73,41.4},{"Half-Digested Viscera",2405,38.06,68.76},{"Malignant Chest",2405,54.1,43.92},{"Forgotten Researcher's Cache",2405,47.99,78.45},{"Embedded Spear",2405,55.4,75.4},{"Exaliburn",2405,28.34,72.85},{"Faindel's Quiver",2405,43.02,81.92}}}, -- PROW 4:735:1253924:progress_family
    {ref="4:739",spell=1261293,kind="quest",scope="conditional_solo_prerequisite_review",quest=90867,rewardItem=257143,claimOnly=true,condition="Peridot Dragonhawk, Relinquished Scarlet Charger and Emerald Hawkstrider: distinct campaign terminals and actual eligible story progress, no guessed full quest chains or automatic access from terminal ID."}, -- PROW 4:739:1261293:quest
    {ref="4:692",spell=1261296,kind="advanced_family",rule="soiree",rewardItem=257144,achievement=62190,zoneMap=2395,factions={2711,2712,2713,2714},choices={91629,89289},weeklies={90573,90574,90575,90576},favor=238987,exp=12}, -- PROW 4:692:1261296:advanced_family
    {ref="4:736",spell=1261298,kind="progress_family",rule="criterion_nav",achievement=61584,activity="glyph",criteriaPoints={{"Silvermoon City",2395,58.92,19.5},{"Path of Dawn",2395,49.46,48.05},{"Dawnstar Spire",2395,62.61,62.8},{"Daggerspine Point",2395,33.45,65.27},{"Fairbreeze Village",2395,43.19,46.42},{"Brightwing Estate",2395,65.23,32.63},{"Goldenmist Village",2395,39.96,59.63},{"Sunsail Anchorage",2395,39.45,45.63},{"Tranquillien",2395,52.49,67.62},{"Suncrown Tree",2395,58.43,58.31},{"Revantusk Sedge",2437,19.22,70.74},{"Shadebasin Watch",2437,42.94,34.36},{"Temple of Akil'zon",2437,53.61,80.39},{"Temple of Jan'alai",2437,51.49,23.56},{"Strait of Hexx'alor",2437,53.21,54.5},{"Witherbark Bluffs",2437,39.54,19.72},{"Nalorakk's Prowl",2437,30.45,84.72},{"Zeb'Alar Lumberyard",2437,27.91,28.63},{"Solemn Valley",2437,46.69,82.23},{"Spiritpaw Burrow",2437,42.75,80.19},{"Roots of Teldrassil",2413,34.58,23.13},{"Roots of Amirdrassil",2413,69.36,45.84},{"Roots of Nordrassil",2413,73.08,25.89},{"Fungara Village",2413,44.56,62.86},{"Roots of Shaldrassil",2413,26.53,61.39},{"Rift of Aln",2413,61.86,67.5},{"Ethereum Refinery",2405,38.91,76.11},{"Gnawing Reach",2405,54.95,45.54},{"Master's Perch",2405,45.29,52.27},{"Obscurion Citadel",2405,65.08,71.93},{"Shadowguard Point",2405,36.08,37.3},{"The Bladeburrows",2405,39.9,70.98},{"The Gorging Pit",2405,49.25,87.48},{"The Ingress",2405,35.67,61.09},{"The Molt",2405,37.16,49.96},{"The Voidspire",2405,51.32,62.77}}}, -- PROW 4:736:1261298:progress_family
    {ref="4:721",spell=1261332,kind="cache_claim",scope="conditional_solo_prerequisite_review",quest=94492}, -- PROW 4:721:1261332:cache_claim
    {ref="2:449",spell=1261336,kind="vendor",scope="conditional_solo_prerequisite_review",exp=12,npc=259939,item=257191,points={{2393,56.9,67}},costs={{"c",3392,2000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 2:449:1261336:vendor
    {ref="2:450",spell=1261337,kind="vendor",scope="conditional_solo_prerequisite_review",exp=12,npc=259939,item=257192,points={{2393,56.9,67}},costs={{"c",3392,2550}},reps={},factions={},classes={},races={},remote=true}, -- PROW 2:450:1261337:vendor
    {ref="2:447",spell=1261338,kind="blocked",scope="conditional_solo_prerequisite_review",reason="Exact outstanding criteria/action not established",exp=12}, -- PROW 2:447:1261338:blocked
    {ref="2:441",spell=1261348,kind="observed_family",rule="preyvendor",rewardItem=257197,npcs={241928,248658,257632,257633},exp=12}, -- PROW 2:441:1261348:observed_family
    {ref="2:103",spell=1261349,kind="blocked",scope="conditional_solo_prerequisite_review",reason="Exact outstanding criteria/action not established",exp=12}, -- PROW 2:103:1261349:blocked
    {ref="2:442",spell=1261362,kind="progress_family",rule="warbear",rewardItem=257225,zoneMap=2585,materials={{242639,5}},points={{2585,55.8,38.8}},exp=12}, -- PROW 2:442:1261362:progress_family
    {ref="4:737",spell=1261391,kind="quest",scope="conditional_solo_prerequisite_review",quest=86902,rewardItem=257240,claimOnly=true,condition="Peridot Dragonhawk, Relinquished Scarlet Charger and Emerald Hawkstrider: distinct campaign terminals and actual eligible story progress, no guessed full quest chains or automatic access from terminal ID."}, -- PROW 4:737:1261391:quest
    {ref="3:206",spell=1261668,kind="residual_action",rule="offer",rewardItem=257511,npcs={98685,98690,101759,118828,151955,151987,180899,234555,239840,252687,255019},quests={92857},limited=true}, -- PROW 3:206:1261668:residual_action
    {ref="3:207",spell=1261671,kind="residual_action",rule="offer",rewardItem=257513,npcs={98685,98690,101759,118828,151955,151987,180899,234555,239840,252687,255019},quests={92857},limited=true}, -- PROW 3:207:1261671:residual_action
    {ref="3:208",spell=1261677,kind="residual_action",rule="offer",rewardItem=257514,npcs={98685,98690,101759,118828,151955,151987,180899,234555,239840,252687,255019},quests={92857},limited=true}, -- PROW 3:208:1261677:residual_action
    {ref="3:209",spell=1261681,kind="residual_action",rule="offer",rewardItem=257516,npcs={98685,98690,101759,118828,151955,151987,180899,234555,239840,252687,255019},quests={92857},limited=true}, -- PROW 3:209:1261681:residual_action
    {ref="3:255",spell=1263387,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=252687,item=258515,points={{1670,56.3,63.7}},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:255:1263387:vendor
    {ref="3:212",spell=1264184,kind="residual_action",rule="offer",rewardItem=258884,npcs={98685,98690,101759,118828,151955,151987,180899,234555,239840,252687,255019},limited=true}, -- PROW 3:212:1264184:residual_action
    {ref="3:256",spell=1264988,kind="vendor",scope="conditional_solo_prerequisite_review",exp=9,npc=252687,item=259463,points={{1670,56.3,63.7}},costs={{"c",1166,5000}},reps={},factions={},classes={},races={},remote=false}, -- PROW 3:256:1264988:vendor
    {ref="4:738",spell=1265785,kind="quest",scope="conditional_solo_prerequisite_review",quest=88769,rewardItem=260233,claimOnly=true,condition="Peridot Dragonhawk, Relinquished Scarlet Charger and Emerald Hawkstrider: distinct campaign terminals and actual eligible story progress, no guessed full quest chains or automatic access from terminal ID."}, -- PROW 4:738:1265785:quest
    {ref="4:717",spell=1266703,kind="advanced_family",rule="research",rewardItem=260697,achievement=62385,zoneMap=2405,quests={93970,94790},points={{2405,52.6,72.8}}}, -- PROW 4:717:1266703:advanced_family
    {ref="4:695",spell=1270673,kind="progress_family",rule="criterion_nav",achievement=61263,activity="treasure",criteriaPoints={{"Failed Shroom Jumper's Satchel",2413,71.6,31},{"Sporelord's Fight Prize",2413,73.6,65.3},{"Kemet's Simmering Cauldron",2413,55.6,39.5},{"Impenetrably Sealed Gourd",2413,27.5,67.9},{"Burning Branch of the World Tree",2413,47.1,50.3},{"Reliquary's Lost Paintbrush",2413,62.9,51.3}}}, -- PROW 4:695:1270673:progress_family
    {ref="4:698",spell=1270675,kind="quest_progress",scope="conditional_solo_prerequisite_review",quest=96502}, -- PROW 4:698:1270675:quest_progress
    {ref="2:445",spell=1271698,kind="vendor",scope="conditional_solo_prerequisite_review",exp=12,npc=255503,item=264348,points={{2393,48.7,50.4}},costs={{"c",3316,6000}},reps={},factions={},classes={},races={},remote=true}, -- PROW 2:445:1271698:vendor
    {ref="2:6",spell=1276650,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=62103}, -- PROW 2:6:1276650:milestone
    {ref="2:7",spell=1276650,kind="milestone",scope="conditional_solo_prerequisite_review",achievement=62096}, -- PROW 2:7:1276650:milestone
    {ref="2:446",spell=1282936,kind="vendor",scope="conditional_solo_prerequisite_review",exp=12,npc=255503,item=268578,points={{2393,48.7,50.4}},costs={{"c",3316,4500}},reps={{2792,8}},factions={},classes={},races={},remote=true}, -- PROW 2:446:1282936:vendor
    {ref="2:443",spell=1286606,kind="residual_action",rule="local_object",rewardItem=269828,zoneMap=2585,object=649189,materials={{271999,1}},points={{2585,50.6,47.3}},instruction="Place the held Misplaced Ritual Candle at the exact local ritual site; begin only if the actual ritual is available and independently feasible.",exp=12}, -- PROW 2:443:1286606:residual_action
    {ref="2:444",spell=1287357,kind="local_source",scope="conditional_solo_prerequisite_review",rule="interact",rewardItem=270041,target=649380,zoneMap=2594,points={{2594,38,63.6},{2594,41,73},{2594,46.6,46},{2594,47.9,72.1},{2594,50.1,55.1},{2594,53.4,55.4},{2594,62,77.1},{2594,66,74}},detail="Search kelp for actual Void-Touched Snapdragon interaction; chance unknown; no reset inferred.",exp=12}, -- PROW 2:444:1287357:local_source
    {ref="4:712",spell=1292668,kind="quest",scope="conditional_solo_prerequisite_review",quest=96305,rewardItem=273838,claimOnly=true,condition="Spirit of Tok'jara: use existing six-day Du'gal chain after Zul'jarra's Forces renown 10; actual next quest and timer, no route before rank or stage, full IDs remain open."}, -- PROW 4:712:1292668:quest
    {ref="2:454",spell=1294648,kind="vendor",scope="conditional_solo_prerequisite_review",exp=12,npc=265559,item=274649,points={{2599,59.25,19.51},{2600,47.8,81.23}},costs={{"c",3316,15}},reps={},factions={},classes={},races={},remote=false,rotating=true,requireAchievement=62873}, -- PROW 2:454:1294648:vendor
    {ref="2:452",spell=1294663,kind="vendor",scope="conditional_solo_prerequisite_review",exp=12,npc=265559,item=274650,points={{2599,59.25,19.51},{2600,47.8,81.23}},costs={{"c",3316,15}},reps={},factions={},classes={},races={},remote=false,rotating=true,requireAchievement=62874}, -- PROW 2:452:1294663:vendor
    {ref="4:710",spell=1297224,kind="progress_family",rule="criterion_nav",achievement=63359,activity="treasure",criteriaPoints={{"Possessed Vase",2512,31.4,83.5},{"Tarnished Amani Glaive",2512,55.2,38},{"Damaged Loa Trinket",2512,46.9,29.6},{"Ornate Bottle",2512,67,28},{"Waterlogged Basket",2512,49.5,32},{"Crumbling Urn",2512,73.5,56.5},{"Fangbound Sack",2512,45.9,66.3},{"Malfunctioning Staff",2512,75.4,68.4},{"Jaktu's Cursed Blade",2512,60.4,59.5},{"Venomjade Necklace",2512,64.7,36.6},{"Stinking Vessel",2512,53.1,43.1},{"Smoldering Incense",2512,29.5,67.2},{"Forgotten Mask",2512,64.9,78.9},{"Zul'jan's Stash",2512,43.9,26.5}}}, -- PROW 4:710:1297224:progress_family
    {ref="2:108",spell=1297404,kind="advanced_family",rule="solo_nemesis",rewardItem=275657,achievement=63333,entranceMap=2634,points={{2512,51.2,30.3}},exp=12}, -- PROW 2:108:1297404:advanced_family
    {ref="2:448",spell=1297407,kind="blocked",scope="conditional_solo_prerequisite_review",reason="No executable source predicate yet",exp=12}, -- PROW 2:448:1297407:blocked
    {ref="2:451",spell=1297408,kind="vendor",scope="conditional_solo_prerequisite_review",exp=12,npc=252956,item=275660,points={{2393,55.7,65.8}},costs={{"c",3392,2250}},reps={},factions={},classes={},races={},remote=false}, -- PROW 2:451:1297408:vendor
    {ref="2:453",spell=1297427,kind="vendor",scope="conditional_solo_prerequisite_review",exp=12,npc=265559,item=275664,points={{2599,59.25,19.51},{2600,47.8,81.23}},costs={{"c",3316,15}},reps={},factions={},classes={},races={},remote=false,rotating=true}, -- PROW 2:453:1297427:vendor
    {ref="4:708",spell=1299965,kind="advanced_family",rule="criterion_quest",rewardItem=276553,achievement=63653}, -- PROW 4:708:1299965:advanced_family
    {ref="4:707",spell=1300777,kind="progress_family",rule="criterion_nav",achievement=63630,activity="inscription",criteriaPoints={{"To a daughter",2509,49.5,56.6},{"To parents",2638,13,64.4},{"To a captain",2509,52.9,33.9},{"To failure",2509,45.8,61.8},{"To a sister",2509,46.8,7.6},{"To a stranger",2509,42.5,33},{"To a lover",2509,52.2,45.2},{"To a dream",2509,55.6,40.6},{"To sons",2509,42.9,39.9},{"To a father",2509,47.2,28.8},{"To comrades",2509,38,48.1},{"To a shield-bearer",2509,56.5,22.9}}}, -- PROW 4:707:1300777:progress_family
    {ref="3:12",spell=1301331,kind="vendor",scope="conditional_solo_prerequisite_review",npc=266188,item=276926,points={{2393,39.3,80.3}},costs={{"c",3316,2500}},reps={{2838,5}},factions={},classes={},races={},remote=false}, -- PROW 3:12:1301331:vendor
    {ref="2:109",spell=1314715,kind="advanced_family",rule="criterion_quest",rewardItem=283363,achievement=63715,exp=12}, -- PROW 2:109:1314715:advanced_family
    {ref="1:15",spell=17481,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=1,instance=329,encounter=456,raid=false,shared=false,modes={1},points={{23,43.76,17.52}},guaranteed=false,approach=true}, -- PROW 1:15:17481:instance
    {ref="2:188",spell=30174,kind="fishing_source",scope="conditional_solo_combat_or_summon_review",rewardItem=23720,maps={582,590},summon=116158,requiredFaction="Alliance",group="cavedwellerA",detail="Use your own faction-specific summoning fish in eligible garrison water, defeat the Cavedweller independently. Riding Turtle and Sea Turtle share this summon.",exp=6}, -- PROW 2:188:30174:fishing_source
    {ref="2:190",spell=30174,kind="fishing_source",scope="conditional_solo_combat_or_summon_review",rewardItem=23720,maps={582,590},summon=112633,requiredFaction="Horde",group="cavedwellerH",detail="Use your own faction-specific summoning fish in eligible garrison water, defeat the Cavedweller independently. Riding Turtle and Sea Turtle share this summon.",exp=6}, -- PROW 2:190:30174:fishing_source
    {ref="1:20",spell=41252,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=2,instance=556,encounter=542,raid=false,shared=false,modes={2},points={{108,44.93,65.61}},guaranteed=false}, -- PROW 1:20:41252:instance
    {ref="1:19",spell=46628,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=2,instance=585,encounter=533,raid=false,shared=false,modes={2},points={{122,61.23,30.94}},guaranteed=false}, -- PROW 1:19:46628:instance
    {ref="1:48",spell=59996,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=3,instance=575,encounter=643,raid=false,shared=false,modes={2},points={{117,57,47}},guaranteed=false}, -- PROW 1:48:59996:instance
    {ref="4:302",spell=60002,kind="hunt",scope="conditional_solo_combat_or_summon_review",npc=32491,points={{120,31,69},{120,35,76},{120,51,70},{120,52,34}},condition="Search for the actual eligible rare; spawn and loot eligibility must be observed."}, -- PROW 4:302:60002:hunt
    {ref="3:268",spell=61465,kind="blocked",scope="conditional_solo_combat_or_summon_review",reason="No executable source predicate yet"}, -- PROW 3:268:61465:blocked
    {ref="3:276",spell=61465,kind="blocked",scope="conditional_solo_combat_or_summon_review",reason="No executable source predicate yet"}, -- PROW 3:276:61465:blocked
    {ref="3:269",spell=61467,kind="blocked",scope="conditional_solo_combat_or_summon_review",reason="No executable source predicate yet"}, -- PROW 3:269:61467:blocked
    {ref="3:277",spell=61467,kind="blocked",scope="conditional_solo_combat_or_summon_review",reason="No executable source predicate yet"}, -- PROW 3:277:61467:blocked
    {ref="3:267",spell=62048,kind="blocked",scope="conditional_solo_combat_or_summon_review",reason="No executable source predicate yet"}, -- PROW 3:267:62048:blocked
    {ref="2:189",spell=64731,kind="fishing_source",scope="conditional_solo_combat_or_summon_review",rewardItem=46109,maps={582,590},summon=116158,requiredFaction="Alliance",group="cavedwellerA",detail="Use your own faction-specific summoning fish in eligible garrison water, defeat the Cavedweller independently. Riding Turtle and Sea Turtle share this summon.",exp=6}, -- PROW 2:189:64731:fishing_source
    {ref="2:191",spell=64731,kind="fishing_source",scope="conditional_solo_combat_or_summon_review",rewardItem=46109,maps={582,590},summon=112633,requiredFaction="Horde",group="cavedwellerH",detail="Use your own faction-specific summoning fish in eligible garrison water, defeat the Cavedweller independently. Riding Turtle and Sea Turtle share this summon.",exp=6}, -- PROW 2:191:64731:fishing_source
    {ref="4:312",spell=88718,kind="hunt",scope="conditional_solo_combat_or_summon_review",npc=50062,points={{207,42,43.6},{207,43,50.79},{207,49.12,55.6},{207,50.5,63.5},{207,53.72,39.71},{207,55.05,54.11}},condition="Search for the actual eligible rare; spawn and loot eligibility must be observed."}, -- PROW 4:312:88718:hunt
    {ref="1:62",spell=88742,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=4,instance=657,encounter=115,raid=false,shared=false,modes={1,2},points={{249,76.76,84.44}},guaranteed=false}, -- PROW 1:62:88742:instance
    {ref="1:60",spell=88746,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=4,instance=725,encounter=111,raid=false,shared=false,modes={1,2},points={{207,47.5,52.05}},guaranteed=false}, -- PROW 1:60:88746:instance
    {ref="4:98",spell=88750,kind="figurine_search",scope="conditional_solo_combat_or_summon_review",points={{249,50.4,31.5},{249,64.6,30.2},{249,72,43.8},{249,69.8,58.1},{249,73.4,73.6},{249,51.9,70.8},{249,50.4,72.2},{249,50.2,73.6},{249,49.1,75.9},{249,51.1,79.7},{249,47.2,76.6},{249,33.2,72},{249,31.5,69.2},{249,30.9,67.5},{249,30.9,66.3},{249,33.2,67.7},{249,37.1,64},{249,38.2,60.7},{249,33.2,62.8},{249,33,60.1},{249,30.6,60.5},{249,30.4,62.6},{249,28.5,63.7},{249,26.2,65},{249,25.5,65.8},{249,22,64},{249,24.4,59.9},{249,25.4,51},{249,31.9,45.2},{249,32.7,47.6},{249,38.4,54.9},{249,40.8,49.7},{249,50.4,50.6},{249,51,50.8},{249,51.4,51.1},{249,52.1,51.2},{249,51.8,49.3},{249,48.1,46.4},{249,46.2,44.5},{249,39.9,45},{249,40.1,43.4},{249,40.1,38.4},{249,33.2,28},{249,33.6,25.3},{249,29.9,24.9},{249,29.8,20.4},{249,34.3,21.2},{249,34.3,19.6},{249,45.2,16},{249,52.2,28}},condition="Start near Zidormi (56.0, 35.2), sweep all 50 published Cataclysm Uldum figurine sites in the fixed route, then return to Zidormi to change phase for Ishak if eligible. Confirm genuine figurine before using it; it leads to Dormus in a separate phase. No guaranteed spawn or respawn time."}, -- PROW 4:98:88750:figurine_search
    {ref="1:64",spell=96491,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=4,instance=859,encounter=176,raid=false,shared=false,modes={2},points={{50,72,32.9}},guaranteed=false}, -- PROW 1:64:96491:instance
    {ref="1:65",spell=96499,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=4,instance=859,encounter=181,raid=false,shared=false,modes={2},points={{50,72,32.9}},guaranteed=false}, -- PROW 1:65:96499:instance
    {ref="1:51",spell=98718,kind="hunt",scope="conditional_solo_combat_or_summon_review",exp=4,npc=50005,points={{204,39.4,71.9},{204,40.4,73.8},{204,41,76.6},{204,41.8,73.4},{204,42.2,76},{205,38.5,67},{205,46.2,48.6},{205,57.2,80.8},{205,66.4,44.2}},condition="Search for the actual eligible rare; spawn and loot eligibility must be observed."}, -- PROW 1:51:98718:hunt
    {ref="1:71",spell=127158,kind="world_boss",scope="conditional_solo_combat_or_summon_review",exp=5,worldBoss=1,boss="Sha of Anger",points={{379,53.53,65.26}},encounter=691}, -- PROW 1:71:127158:world_boss
    {ref="3:275",spell=127158,kind="blocked",scope="conditional_solo_combat_or_summon_review",reason="No executable source predicate yet"}, -- PROW 3:275:127158:blocked
    {ref="1:70",spell=130965,kind="world_boss",scope="conditional_solo_combat_or_summon_review",exp=5,worldBoss=2,boss="Galleon",points={{376,70.79,63.51}},encounter=725}, -- PROW 1:70:130965:world_boss
    {ref="1:69",spell=138423,kind="world_boss",scope="conditional_solo_combat_or_summon_review",exp=5,worldBoss=4,boss="Oondasta",points={{507,49.9,56.8}},encounter=826}, -- PROW 1:69:138423:world_boss
    {ref="1:68",spell=139442,kind="world_boss",scope="conditional_solo_combat_or_summon_review",exp=5,worldBoss=3,boss="Nalak",points={{504,60,37.7}},encounter=814}, -- PROW 1:68:139442:world_boss
    {ref="4:325",spell=148476,kind="hunt",scope="conditional_solo_combat_or_summon_review",npc=73167,points={{554,66,58.8}},condition="Repeatable mount loot; ordinary daily quest flag is not the mount lock."}, -- PROW 4:325:148476:hunt
    {ref="4:356",spell=171619,kind="daily_rare",scope="conditional_solo_combat_or_summon_review",npc=95053,flag=39287,points={{534,22.8,40}}}, -- PROW 4:356:171619:daily_rare
    {ref="4:359",spell=171619,kind="daily_rare",scope="conditional_solo_combat_or_summon_review",npc=95056,flag=39289,points={{534,47,52.6}}}, -- PROW 4:359:171619:daily_rare
    {ref="4:362",spell=171619,kind="daily_rare",scope="conditional_solo_combat_or_summon_review",npc=95044,flag=39288,points={{534,13.8,60.2},{534,15.6,63.4}}}, -- PROW 4:362:171619:daily_rare
    {ref="4:365",spell=171619,kind="daily_rare",scope="conditional_solo_combat_or_summon_review",npc=95054,flag=39290,points={{534,32.6,74}}}, -- PROW 4:365:171619:daily_rare
    {ref="4:352",spell=171620,kind="hunt",scope="conditional_solo_combat_or_summon_review",npc=50990,points={{550,50.2,34.8},{550,55.8,35.2},{550,60.8,31.8},{550,62.8,15.8},{550,65,20.2}},condition="Search for the actual eligible rare; spawn and loot eligibility must be observed."}, -- PROW 4:352:171620:hunt
    {ref="4:351",spell=171622,kind="hunt",scope="conditional_solo_combat_or_summon_review",npc=50981,points={{550,67.6,42.6},{550,72.8,53.4},{550,76,30.6},{550,79.6,56.6},{550,84.6,64}},condition="Search for the actual eligible rare; spawn and loot eligibility must be observed."}, -- PROW 4:351:171622:hunt
    {ref="4:355",spell=171630,kind="daily_rare",scope="conditional_solo_combat_or_summon_review",npc=95053,flag=39287,points={{534,22.8,40}}}, -- PROW 4:355:171630:daily_rare
    {ref="4:358",spell=171630,kind="daily_rare",scope="conditional_solo_combat_or_summon_review",npc=95056,flag=39289,points={{534,47,52.6}}}, -- PROW 4:358:171630:daily_rare
    {ref="4:361",spell=171630,kind="daily_rare",scope="conditional_solo_combat_or_summon_review",npc=95044,flag=39288,points={{534,13.8,60.2},{534,15.6,63.4}}}, -- PROW 4:361:171630:daily_rare
    {ref="4:364",spell=171630,kind="daily_rare",scope="conditional_solo_combat_or_summon_review",npc=95054,flag=39290,points={{534,32.6,74}}}, -- PROW 4:364:171630:daily_rare
    {ref="4:347",spell=171636,kind="hunt",scope="conditional_solo_combat_or_summon_review",npc=50992,points={{525,23.1,65.6},{525,52.2,50.4},{525,58.4,19.2},{525,63.4,79.6},{525,64.6,52}},condition="Search for the actual eligible rare; spawn and loot eligibility must be observed."}, -- PROW 4:347:171636:hunt
    {ref="4:354",spell=171824,kind="hunt",scope="conditional_solo_combat_or_summon_review",npc=51015,points={{535,54.8,81.4},{535,62,33.2},{535,62.6,46},{535,67.4,59.8},{535,80.4,56}},condition="Search for the actual eligible rare; spawn and loot eligibility must be observed."}, -- PROW 4:354:171824:hunt
    {ref="1:82",spell=171828,kind="world_boss",scope="conditional_solo_combat_or_summon_review",exp=6,worldBoss=9,boss="Rukhmar",points={{542,37,39.3}},encounter=1262}, -- PROW 1:82:171828:world_boss
    {ref="4:353",spell=171830,kind="hunt",scope="conditional_solo_combat_or_summon_review",npc=50883,points={{539,39.6,36.8},{539,43,31.6},{539,44.6,43.6},{539,45.8,68.2},{539,54,30.8},{539,56.8,52.2}},condition="Search for the actual eligible rare; spawn and loot eligibility must be observed."}, -- PROW 4:353:171830:hunt
    {ref="4:357",spell=171837,kind="daily_rare",scope="conditional_solo_combat_or_summon_review",npc=95053,flag=39287,points={{534,22.8,40}}}, -- PROW 4:357:171837:daily_rare
    {ref="4:360",spell=171837,kind="daily_rare",scope="conditional_solo_combat_or_summon_review",npc=95056,flag=39289,points={{534,47,52.6}}}, -- PROW 4:360:171837:daily_rare
    {ref="4:363",spell=171837,kind="daily_rare",scope="conditional_solo_combat_or_summon_review",npc=95044,flag=39288,points={{534,13.8,60.2},{534,15.6,63.4}}}, -- PROW 4:363:171837:daily_rare
    {ref="4:366",spell=171837,kind="daily_rare",scope="conditional_solo_combat_or_summon_review",npc=95054,flag=39290,points={{534,32.6,74}}}, -- PROW 4:366:171837:daily_rare
    {ref="4:349",spell=171849,kind="hunt",scope="conditional_solo_combat_or_summon_review",npc=50985,points={{543,42,25},{543,43.2,55.5},{543,45.4,47.5},{543,47,54.1},{543,51.4,43.1}},condition="Search for the actual eligible rare; spawn and loot eligibility must be observed."}, -- PROW 4:349:171849:hunt
    {ref="4:348",spell=171851,kind="hunt",scope="conditional_solo_combat_or_summon_review",npc=81001,points={{525,13.1,50.4}},condition="Search for the actual eligible rare; spawn and loot eligibility must be observed."}, -- PROW 4:348:171851:hunt
    {ref="4:346",spell=179478,kind="interaction",scope="conditional_solo_combat_or_summon_review",interaction="voidtalon",points={{525,39,26},{525,47.7,27.6},{525,51.1,19.9},{525,52.4,18.9},{525,53.8,17.5},{535,39.9,55.6},{535,46.3,52.6},{535,47.1,48.8},{535,52.1,41.1},{535,52.3,25.8},{539,41.9,75.7},{539,43.7,70.9},{539,48.9,70.2},{539,49.6,71.6},{539,50.3,71.5},{539,50.9,72.5},{539,51.6,74.8},{542,36.4,18.3},{542,47,20.1},{542,50.4,6.1},{542,60.8,11.2},{543,43.3,34.2},{543,46.9,21.2},{543,51.6,38.8},{543,54,45.8},{543,56,40.7},{550,40.5,47.6},{550,44,30.7},{550,45.9,31.4},{550,57.3,26.7},{550,59.5,10.2}}}, -- PROW 4:346:179478:interaction
    {ref="1:142",spell=201098,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=10,instance=2579,encounter=2538,raid=false,shared=false,modes={23},points={{2025,61,84.3}},instanceName="Dawn of the Infinite",condition="Mythic Chrono-Lord Deios: Reins of the Quantum Courser transforms into one random uncollected mount from its documented dungeon reward pool.",guaranteed=false}, -- PROW 1:142:201098:instance
    -- Quantum Courser alternate-source pool: https://warcraft.wiki.gg/wiki/Reins_of_the_Quantum_Courser
    {ref="6:1",spell=17481,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=10,instance=2579,encounter=2538,raid=false,shared=false,modes={23},points={{2025,61,84.3}},instanceName="Dawn of the Infinite",condition="Mythic Chrono-Lord Deios: Reins of the Quantum Courser transforms into one random uncollected mount from its documented dungeon reward pool.",guaranteed=false}, -- PROW 6:1:17481:instance
    {ref="6:2",spell=41252,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=10,instance=2579,encounter=2538,raid=false,shared=false,modes={23},points={{2025,61,84.3}},instanceName="Dawn of the Infinite",condition="Mythic Chrono-Lord Deios: Reins of the Quantum Courser transforms into one random uncollected mount from its documented dungeon reward pool.",guaranteed=false}, -- PROW 6:2:41252:instance
    {ref="6:3",spell=46628,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=10,instance=2579,encounter=2538,raid=false,shared=false,modes={23},points={{2025,61,84.3}},instanceName="Dawn of the Infinite",condition="Mythic Chrono-Lord Deios: Reins of the Quantum Courser transforms into one random uncollected mount from its documented dungeon reward pool.",guaranteed=false}, -- PROW 6:3:46628:instance
    {ref="6:4",spell=59996,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=10,instance=2579,encounter=2538,raid=false,shared=false,modes={23},points={{2025,61,84.3}},instanceName="Dawn of the Infinite",condition="Mythic Chrono-Lord Deios: Reins of the Quantum Courser transforms into one random uncollected mount from its documented dungeon reward pool.",guaranteed=false}, -- PROW 6:4:59996:instance
    {ref="6:5",spell=88742,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=10,instance=2579,encounter=2538,raid=false,shared=false,modes={23},points={{2025,61,84.3}},instanceName="Dawn of the Infinite",condition="Mythic Chrono-Lord Deios: Reins of the Quantum Courser transforms into one random uncollected mount from its documented dungeon reward pool.",guaranteed=false}, -- PROW 6:5:88742:instance
    {ref="6:6",spell=88746,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=10,instance=2579,encounter=2538,raid=false,shared=false,modes={23},points={{2025,61,84.3}},instanceName="Dawn of the Infinite",condition="Mythic Chrono-Lord Deios: Reins of the Quantum Courser transforms into one random uncollected mount from its documented dungeon reward pool.",guaranteed=false}, -- PROW 6:6:88746:instance
    {ref="6:7",spell=96491,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=10,instance=2579,encounter=2538,raid=false,shared=false,modes={23},points={{2025,61,84.3}},instanceName="Dawn of the Infinite",condition="Mythic Chrono-Lord Deios: Reins of the Quantum Courser transforms into one random uncollected mount from its documented dungeon reward pool.",guaranteed=false}, -- PROW 6:7:96491:instance
    {ref="6:8",spell=96499,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=10,instance=2579,encounter=2538,raid=false,shared=false,modes={23},points={{2025,61,84.3}},instanceName="Dawn of the Infinite",condition="Mythic Chrono-Lord Deios: Reins of the Quantum Courser transforms into one random uncollected mount from its documented dungeon reward pool.",guaranteed=false}, -- PROW 6:8:96499:instance
    {ref="6:9",spell=229499,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=10,instance=2579,encounter=2538,raid=false,shared=false,modes={23},points={{2025,61,84.3}},instanceName="Dawn of the Infinite",condition="Mythic Chrono-Lord Deios: Reins of the Quantum Courser transforms into one random uncollected mount from its documented dungeon reward pool.",guaranteed=false}, -- PROW 6:9:229499:instance
    {ref="6:10",spell=254813,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=10,instance=2579,encounter=2538,raid=false,shared=false,modes={23},points={{2025,61,84.3}},instanceName="Dawn of the Infinite",condition="Mythic Chrono-Lord Deios: Reins of the Quantum Courser transforms into one random uncollected mount from its documented dungeon reward pool.",guaranteed=false}, -- PROW 6:10:254813:instance
    {ref="6:11",spell=266058,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=10,instance=2579,encounter=2538,raid=false,shared=false,modes={23},points={{2025,61,84.3}},instanceName="Dawn of the Infinite",condition="Mythic Chrono-Lord Deios: Reins of the Quantum Courser transforms into one random uncollected mount from its documented dungeon reward pool.",guaranteed=false}, -- PROW 6:11:266058:instance
    {ref="6:12",spell=273541,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=10,instance=2579,encounter=2538,raid=false,shared=false,modes={23},points={{2025,61,84.3}},instanceName="Dawn of the Infinite",condition="Mythic Chrono-Lord Deios: Reins of the Quantum Courser transforms into one random uncollected mount from its documented dungeon reward pool.",guaranteed=false}, -- PROW 6:12:273541:instance
    {ref="6:13",spell=299158,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=10,instance=2579,encounter=2538,raid=false,shared=false,modes={23},points={{2025,61,84.3}},instanceName="Dawn of the Infinite",condition="Mythic Chrono-Lord Deios: Reins of the Quantum Courser transforms into one random uncollected mount from its documented dungeon reward pool.",guaranteed=false}, -- PROW 6:13:299158:instance
    {ref="6:14",spell=336036,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=10,instance=2579,encounter=2538,raid=false,shared=false,modes={23},points={{2025,61,84.3}},instanceName="Dawn of the Infinite",condition="Mythic Chrono-Lord Deios: Reins of the Quantum Courser transforms into one random uncollected mount from its documented dungeon reward pool.",guaranteed=false}, -- PROW 6:14:336036:instance
    {ref="6:15",spell=353263,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=10,instance=2579,encounter=2538,raid=false,shared=false,modes={23},points={{2025,61,84.3}},instanceName="Dawn of the Infinite",condition="Mythic Chrono-Lord Deios: Reins of the Quantum Courser transforms into one random uncollected mount from its documented dungeon reward pool.",guaranteed=false}, -- PROW 6:15:353263:instance
    {ref="5:665",spell=223018,kind="world_quest_reward",scope="conditional_solo_combat_or_summon_review",quest=43798,unlockQuest=43761,rewardItem=138201,zoneMap=790,npc=111573,exp=7}, -- PROW 5:665:223018:world_quest_reward
    {ref="1:97",spell=229499,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=7,instance=1651,encounter=1835,raid=false,shared=false,modes={23},points={{42,46.7,70.1}},instanceName="Return to Karazhan",condition="Ordinary Mythic Attumen the Huntsman.",guaranteed=false}, -- PROW 1:97:229499:instance
    {ref="4:381",spell=238454,kind="interaction",scope="conditional_solo_combat_or_summon_review",interaction="wrathsteed",quest=46243,zoneMap=646,points={{646,45,51.3}}}, -- PROW 4:381:238454:interaction
    {ref="4:408",spell=243652,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=152790,target=127288,zoneMap=885,flag=48821,points={{885,63.8,22}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate."}, -- PROW 4:408:243652:local_source
    {ref="4:413",spell=253058,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=152814,target=126852,zoneMap=882,flag=48695,points={{882,55.6,60.6}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate."}, -- PROW 4:413:253058:local_source
    {ref="4:412",spell=253107,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=152844,target=126867,zoneMap=882,flag=48705,points={{882,33.8,47.4}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate."}, -- PROW 4:412:253107:local_source
    {ref="4:409",spell=253660,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=152903,target=126040,zoneMap=885,flag=48809,points={{885,64,20.8}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate."}, -- PROW 4:409:253660:local_source
    {ref="4:410",spell=253660,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=152903,target=126199,zoneMap=885,flag=48810,points={{885,53,36.6}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate."}, -- PROW 4:410:253660:local_source
    {ref="4:407",spell=253661,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=152905,target=122958,zoneMap=885,flag=49183,points={{885,61.8,37.6}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate."}, -- PROW 4:407:253661:local_source
    {ref="4:411",spell=253662,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=152904,target=126912,zoneMap=882,flag=48721,points={{882,50,9.4}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate."}, -- PROW 4:411:253662:local_source
    {ref="1:110",spell=254813,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=8,instance=1754,encounter=2095,raid=false,shared=false,modes={23},points={{895,84.6,78.7}},guaranteed=false}, -- PROW 1:110:254813:instance
    {ref="1:111",spell=266058,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=8,instance=1762,encounter=2172,raid=false,shared=false,modes={23},points={{862,37.6,39.4}},guaranteed=false}, -- PROW 1:111:266058:instance
    {ref="1:114",spell=273541,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=8,instance=1841,encounter=2158,raid=false,shared=false,modes={23},points={{863,51.6,65.3}},guaranteed=false}, -- PROW 1:114:273541:instance
    {ref="2:290",spell=279456,kind="observed_family",rule="warfront",rewardItem=163579,npc=142741,zoneMap=14,flag=53085,requiredFaction="Alliance",points={{14,53.8,58.2}},exp=8}, -- PROW 2:290:279456:observed_family
    {ref="2:291",spell=279457,kind="observed_family",rule="warfront",rewardItem=163578,npc=142739,zoneMap=14,flag=53088,requiredFaction="Horde",points={{14,49,40}},exp=8}, -- PROW 2:291:279457:observed_family
    {ref="2:289",spell=279569,kind="observed_family",rule="warfront",rewardItem=163644,npc=142709,zoneMap=14,flagA=53083,flagH=53504,points={{14,65.3,70.6}},exp=8}, -- PROW 2:289:279569:observed_family
    {ref="2:293",spell=279608,kind="observed_family",rule="warfront",rewardItem=163646,npc=142423,zoneMap=14,flagA=53014,flagH=53518,points={{14,27.4,55.8},{14,33.7,36.7}},exp=8}, -- PROW 2:293:279608:observed_family
    {ref="2:294",spell=279611,kind="observed_family",rule="warfront",rewardItem=163645,npc=142437,zoneMap=14,flagA=53022,flagH=53526,points={{14,56.8,45.1}},exp=8}, -- PROW 2:294:279611:observed_family
    {ref="2:292",spell=279868,kind="observed_family",rule="warfront",rewardItem=163706,npc=142692,zoneMap=14,flagA=53091,flagH=53517,points={{14,67.5,61}},exp=8}, -- PROW 2:292:279868:observed_family
    {ref="2:281",spell=288438,kind="observed_family",rule="warfront",rewardItem=166438,npc=149652,zoneMap=62,flag=54883,requiredFaction="Alliance",points={{62,49.5,25.1}},exp=8}, -- PROW 2:281:288438:observed_family
    {ref="2:284",spell=288438,kind="observed_family",rule="warfront",rewardItem=166428,npc=149660,zoneMap=62,flag=54890,requiredFaction="Horde",points={{62,49.68,24.94}},exp=8}, -- PROW 2:284:288438:observed_family
    {ref="2:282",spell=288495,kind="observed_family",rule="warfront",rewardItem=166432,npc=148787,zoneMap=62,flagA=54695,flagH=54696,points={{62,56.48,30.73}},exp=8}, -- PROW 2:282:288495:observed_family
    {ref="2:286",spell=288499,kind="observed_family",rule="kodo",rewardItem=166433,npc=148790,zoneMap=62,points={{62,37.01,65.01},{62,38,66},{62,41.27,54.01},{62,41,65},{62,41.31,65.48},{62,43.81,67.51},{62,44.01,54.01},{62,44.04,67.56},{62,45,51.3},{62,45.01,67.01},{62,38.5,33},{62,39.2,56.5},{62,44,65}},exp=8}, -- PROW 2:286:288499:observed_family
    {ref="2:283",spell=288503,kind="observed_family",rule="warfront",rewardItem=166803,npc=148037,zoneMap=62,flag=54431,requiredFaction="Horde",points={{62,40.69,73.23}},exp=8}, -- PROW 2:283:288503:observed_family
    {ref="2:287",spell=288503,kind="observed_family",rule="warfront",rewardItem=166434,npc=147701,zoneMap=62,flag=54277,requiredFaction="Alliance",points={{62,63.45,20.01},{62,64.39,20.09},{62,65.54,19.98},{62,66.68,19.09}},exp=8}, -- PROW 2:287:288503:observed_family
    {ref="2:285",spell=288505,kind="observed_family",rule="warfront",rewardItem=166437,npc=149655,zoneMap=62,flag=54886,requiredFaction="Alliance",points={{62,50.79,32.22}},exp=8}, -- PROW 2:285:288505:observed_family
    {ref="2:288",spell=288505,kind="observed_family",rule="warfront",rewardItem=166435,npc=149663,zoneMap=62,flag=54892,requiredFaction="Horde",points={{62,39.79,32.94}},exp=8}, -- PROW 2:288:288505:observed_family
    {ref="4:432",spell=291492,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=168823,target=151934,zoneMap=1462,flag=55512,points={{1462,52.6,41}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate."}, -- PROW 4:432:291492:local_source
    {ref="4:433",spell=297157,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=168370,target=152182,zoneMap=1462,flag=55811,points={{1462,65.6,78.3}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate."}, -- PROW 4:433:297157:local_source
    {ref="1:100",spell=298367,kind="advanced_family",rule="rotating_boss",quest=52196,worldBoss=2210,npc=138794,zoneMap=864,points={{864,44.3,55.5}},exp=8}, -- PROW 1:100:298367:advanced_family
    {ref="1:112",spell=299158,kind="instance",scope="conditional_solo_combat_or_summon_review",exp=8,instance=2097,encounter=2355,raid=false,shared=false,modes={23},points={{1462,73.1,36.3}},instanceName="Operation: Mechagon",condition="Ordinary Mythic HK-8 mount source; not the hard-mode reward.",guaranteed=false}, -- PROW 1:112:299158:instance
    {ref="4:469",spell=300149,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=169163,target=152290,zoneMap=1355,flag=56298,flying=true,points={{1355,62.4,59.6},{1355,64.8,51.8},{1355,60.2,47.4},{1355,58.2,41.4},{1355,53.8,42.2},{1355,54.6,50.6},{1355,57.6,51.8}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate."}, -- PROW 4:469:300149:local_source
    {ref="2:304",spell=312751,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=173887,target=157153,zoneMap=1530,flag=57344,phaseQuest=57008,points={{1530,30.6,37.8},{1530,32.4,44},{1530,35.6,34.1}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate.",exp=8}, -- PROW 2:304:312751:local_source
    {ref="4:521",spell=312753,kind="residual_action",rule="target",rewardItem=180581,zoneMap=1525,npc=166679,flag=59900,points={{1525,51.9,51.8}},covenant=2,instruction="Exact matching rare is currently targeted. Check solo capability and actual loot eligibility; do not infer unused loot or spawn availability from a tracking flag alone.",lootReset="daily",searchNote="Venthyr only. Search Hopecrusher near the Chalice District and confirm the spawn."}, -- PROW 4:521:312753:residual_action
    {ref="4:488",spell=312765,kind="interaction",scope="conditional_solo_combat_or_summon_review",interaction="sundancer",ownedItem=180445,zoneMap=1533,points={{1533,60.04,93.97}}}, -- PROW 4:488:312765:interaction
    {ref="2:306",spell=315014,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="material",rewardItem=174752,target=163042,zoneMap=1530,phaseQuest=57008,materials={{174927,1}},consume={{"i",174927,1}},points={{1530,29,53}},detail="Use the owned Zan-Tien Lasso on the actual Ivory Cloud Serpent during the observed Mogu assault. Do not kill it.",farm="Farm eligible Mogu assault enemies for Zan-Tien Lasso while this exact assault is active.",exp=8}, -- PROW 2:306:315014:local_source
    {ref="2:300",spell=315847,kind="progress_family",rule="live_target",rewardItem=174641,npc=157134,maps={1527},flag=57259,exp=8,lootReset="daily",points={{1527,73.9,83.5}},searchNote="Switch to the assault version of Uldum through Zidormi if needed. Ishak can spawn during any of the three assaults; search the elevated platform near the Vortex Pinnacle. No specific assault rotation is required."}, -- PROW 2:300:315847:progress_family
    {ref="2:296",spell=315987,kind="interaction",scope="conditional_solo_combat_or_summon_review",interaction="mail_original",points={{1469,39.2,49.1},{1469,40,78.4},{1469,52.8,76.2},{1469,60.2,51},{1469,67.6,39.2},{1470,49.7,87},{1470,54.8,57.8},{1470,61.8,75.6},{1470,62,30.6},{1470,75.7,64.6}},exp=8}, -- PROW 2:296:315987:interaction
    {ref="2:432",spell=315987,kind="interaction",scope="conditional_solo_combat_or_summon_review",interaction="mail_revisited",points={{2403,39.2,49.1},{2403,40,78.4},{2403,52.8,76.2},{2403,60.2,51},{2403,67.6,39.2},{2404,49.7,87},{2404,54.8,57.8},{2404,61.8,75.6},{2404,62,30.6},{2404,75.7,64.6}},exp=11}, -- PROW 2:432:315987:interaction
    {ref="2:297",spell=316275,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=174753,target=157146,zoneMap=1527,flag=57273,phaseQuest=55350,points={{1527,68.3,31.9}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate.",exp=8}, -- PROW 2:297:316275:local_source
    {ref="2:298",spell=316337,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=174769,target=162147,zoneMap=1527,flag=58696,phaseQuest=56308,points={{1527,30.7,49.8}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate.",exp=8}, -- PROW 2:298:316337:local_source
    {ref="4:458",spell=316493,kind="interaction",scope="conditional_solo_combat_or_summon_review",interaction="quickhoof",ownedItem=161128,zoneMap=864,points={{864,26.4,52.6},{864,27.6,65.4},{864,29.6,63.8},{864,30,60.8},{864,52.6,89.2},{864,53.2,85.2},{864,53.8,84},{864,54.2,51},{864,54.4,54.8},{864,54.6,53},{864,54.8,80.8},{864,55.4,73.2},{864,55.8,68.6},{864,55.8,75.8},{864,55.8,78.6}}}, -- PROW 4:458:316493:interaction
    {ref="2:305",spell=316722,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=174841,target=157160,zoneMap=1530,flag=57345,phaseQuest=57008,points={{1530,13.1,25.5}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate.",exp=8}, -- PROW 2:305:316722:local_source
    {ref="2:303",spell=316723,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=174840,target=157466,zoneMap=1530,flag=57363,phaseQuest=57008,points={{1530,33.7,68.6}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate.",exp=8}, -- PROW 2:303:316723:local_source
    {ref="2:352",spell=318051,kind="residual_action",rule="offer",rewardItem=180748,npcs={163714},covenant=3,exp=9}, -- PROW 2:352:318051:residual_action
    {ref="4:514",spell=332457,kind="advanced_family",rule="neena",covenant=4,introQuest=59615,introTitle="Every Dog Has Its Day",neenaNPC=162151,anka=175510,keyItem=184354,constructAchievement=14751,recipe=326379,flesh=178061,fleshQty=20,exp=9,npc=162586,zoneMap=1536,points={{1536,44.5,51.96}},dailyAttemptFlag=58783}, -- PROW 4:514:332457:advanced_family
    {ref="2:343",spell=332466,kind="residual_action",rule="target",rewardItem=181815,zoneMap=1536,npc=168147,flag=58784,dailySummonFlag=58454,points={{1536,50.4,48.2}},instruction="Exact matching rare is currently targeted. Check solo capability and actual loot eligibility; do not infer unused loot or spawn availability from a tracking flag alone.",exp=9,lootReset="daily",covenant=4,searchNote="Necrolord only. Before traveling, confirm rank-three Anima Conductor and channel to Theater of Pain; check Sabriel the Bonecleaver summon and actual loot entitlement."}, -- PROW 2:343:332466:residual_action
    {ref="4:515",spell=332478,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=182085,target=162819,zoneMap=1536,flag=58889,points={{1536,34.4,79.4}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate."}, -- PROW 4:515:332478:local_source
    {ref="4:513",spell=332480,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=182084,target=162690,zoneMap=1536,flag=58851,points={{1536,65.8,36}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate."}, -- PROW 4:513:332480:local_source
    {ref="2:370",spell=332882,kind="residual_action",rule="target",rewardItem=180461,zoneMap=1525,npc=165290,flag=59612,points={{1525,45.8,79}},instruction="Exact matching rare is currently targeted. Check solo capability and actual loot eligibility; do not infer unused loot or spawn availability from a tracking flag alone.",exp=9,lootReset="unknown",covenant=2,searchNote="Venthyr only. Before traveling, check Anima Conductor channel to Wanecrypt Hill; activate Harika the Horrid through the ballista event if available."}, -- PROW 2:370:332882:residual_action
    {ref="4:520",spell=332905,kind="residual_action",rule="target",rewardItem=180582,zoneMap=1525,npc=166521,flag=59869,points={{1525,62.6,47.2}},instruction="Exact matching rare is currently targeted. Check solo capability and actual loot eligibility; do not infer unused loot or spawn availability from a tracking flag alone.",lootReset="daily"}, -- PROW 4:520:332905:residual_action
    {ref="4:480",spell=334364,kind="interaction",scope="conditional_solo_combat_or_summon_review",interaction="gormtamer",zoneMap=1565,points={{1565,26.4,54.3}}}, -- PROW 4:480:334364:interaction
    {ref="2:353",spell=334366,kind="residual_action",rule="target",rewardItem=180730,zoneMap=1565,npc=168647,flag=61632,points={{1565,30,55}},instruction="Exact matching rare is currently targeted. Check solo capability and actual loot eligibility; do not infer unused loot or spawn availability from a tracking flag alone.",exp=9,lootReset="unknown",covenant=3,searchNote="Night Fae only. Before traveling, check Anima Conductor channel to Tirna Scithe; confirm Valfir the Unrelenting is attackable."}, -- PROW 2:353:334366:residual_action
    {ref="1:131",spell=336036,kind="residual_action",rule="legacyboss",rewardItem=181819,instance=2286,instanceName="The Necrotic Wake",encounter=2396,raid=false,shared=false,maps={1666,1667,1668},points={{1533,40,55.3}},exp=9}, -- PROW 1:131:336036:residual_action
    {ref="4:511",spell=336042,kind="residual_action",rule="target",rewardItem=182079,zoneMap=1536,npc=157309,flag=61720,points={{1536,58.6,74.2}},instruction="Exact matching rare is currently targeted. Check solo capability and actual loot eligibility; do not infer unused loot or spawn availability from a tracking flag alone.",lootReset="daily"}, -- PROW 4:511:336042:residual_action
    {ref="2:342",spell=336045,kind="residual_action",rule="target",rewardItem=182080,zoneMap=1536,npc=162741,flag=58872,points={{1536,31.4,35.4}},instruction="Exact matching rare is currently targeted. Check solo capability and actual loot eligibility; do not infer unused loot or spawn availability from a tracking flag alone.",exp=9,lootReset="unknown",covenant=4,searchNote="Necrolord only. Before traveling, check Anima Conductor channel to House of Constructs; summon Gieger if the interaction is available."}, -- PROW 2:342:336045:residual_action
    {ref="4:481",spell=339632,kind="interaction",scope="conditional_solo_combat_or_summon_review",interaction="gulper",ownedItem=175247,zoneMap=1565,points={{1565,32.45,30.27}}}, -- PROW 4:481:339632:interaction
    {ref="4:559",spell=342680,kind="interaction",scope="conditional_solo_combat_or_summon_review",interaction="hirukon",ownedItem=187923,zoneMap=1970,points={{1970,52.2,75.2}}}, -- PROW 4:559:342680:interaction
    {ref="4:512",spell=344228,kind="advanced_family",rule="target_pool",rewardItem=184062,zoneMap=1536,npcs={162853,162872,162873,162874,162875,162880},flag=62786,lootReset="unknown",points={{1536,50,49}},searchNote="Outdoor Theater of Pain arena, not the dungeon. Check the six ordinary rotating champions; Sabriel is excluded. Verify whether the current attempt is loot-eligible; shared flag and repeated kills do not prove another chance."}, -- PROW 4:512:344228:advanced_family
    {ref="4:497",spell=347250,kind="progress_family",rule="owned_container",rewardItem=186489,container=187182}, -- PROW 4:497:347250:progress_family
    {ref="1:129",spell=353263,kind="progress_family",rule="dungeon",rewardItem=186638,instance=2441,encounter=2455,raid=false,shared=false,modes={2,23},maps={1989,1990,1991,1992,1993,1995,1996,1997},points={{2016,88.9,44.3},{2472,36.3,12.2}},exp=9}, -- PROW 1:129:353263:progress_family
    {ref="4:528",spell=354353,kind="residual_action",rule="target",rewardItem=186659,zoneMap=1543,npc=179460,flag=64164,instruction="Exact matching rare is currently targeted. Check solo capability and actual loot eligibility; do not infer unused loot or spawn availability from a tracking flag alone.",lootReset="daily"}, -- PROW 4:528:354353:residual_action
    {ref="4:499",spell=354357,kind="residual_action",rule="target",rewardItem=186645,zoneMap=1961,npc=179684,flag=64233,points={{1961,44.3,29.5},{1961,60.6,23.1}},instruction="Exact matching rare is currently targeted. Check solo capability and actual loot eligibility; do not infer unused loot or spawn availability from a tracking flag alone.",lootReset="daily",searchNote="Check Caretaker Kah-Dee at Keeper\'s Respite for the tracking event; follow Kah-Bear and interact with the bait to summon Malbog if available."}, -- PROW 4:499:354357:residual_action
    {ref="4:500",spell=354360,kind="residual_action",rule="target",rewardItem=186652,zoneMap=1961,npc=180160,flag=64455,points={{1961,56.3,66.2}},instruction="Exact matching rare is currently targeted. Check solo capability and actual loot eligibility; do not infer unused loot or spawn availability from a tracking flag alone.",lootReset="event_daily"}, -- PROW 4:500:354360:residual_action
    {ref="4:498",spell=356501,kind="residual_action",rule="target",rewardItem=187183,zoneMap=1961,npc=179472,flag=64246,instruction="Exact matching rare is currently targeted. Check solo capability and actual loot eligibility; do not infer unused loot or spawn availability from a tracking flag alone.",lootReset="event_daily"}, -- PROW 4:498:356501:residual_action
    {ref="4:558",spell=368105,kind="local_source",scope="conditional_solo_combat_or_summon_review",rule="daily",rewardItem=190765,target=182120,zoneMap=1970,flag=65706,points={{1970,63.8,27}},detail="Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate."}, -- PROW 4:558:368105:local_source
    {ref="4:597",spell=374090,kind="residual_action",rule="pool",rewardItem=192772,zoneMap=2151,npcs={200537,200579,200584,200600,200610,200681,200717,200721,200885,200904,200911,200956,200960,200978,201013,201181,203353}}, -- PROW 4:597:374090:residual_action
    {ref="4:578",spell=385266,kind="zenet",scope="conditional_solo_inventory_and_farm",egg=200879,rewardItem=198825,zoneMap=2023,npc=193209,points={{2023,31.5,64}},lootReset="unknown"}, -- PROW 4:578:385266:zenet
    {ref="4:626",spell=408647,kind="residual_action",rule="target",rewardItem=205203,zoneMap=2133,npc=203625,flag=75333,points={{2133,42.2,65.9}},instruction="Exact matching rare is currently targeted. Check solo capability and actual loot eligibility; do not infer unused loot or spawn availability from a tracking flag alone.",lootReset="cycle"}, -- PROW 4:626:408647:residual_action
    {ref="3:266",spell=420097,kind="blocked",scope="conditional_solo_combat_or_summon_review",reason="No executable source predicate yet"}, -- PROW 3:266:420097:blocked
    {ref="2:419",spell=432610,kind="progress_family",rule="live_target",rewardItem=212645,npc=208029,maps={2024},exp=10,lootReset="unknown"}, -- PROW 2:419:432610:progress_family
    {ref="2:431",spell=447189,kind="progress_family",rule="live_target",rewardItem=223265,npc=239581,maps={2403,2404},exp=11,lootReset="unknown"}, -- PROW 2:431:447189:progress_family
    {ref="4:646",spell=447213,kind="interaction",scope="conditional_solo_combat_or_summon_review",interaction="alunira",ownedItem=224026,material=224025,zoneMap=2248,points={{2248,23.18,58.45}}}, -- PROW 4:646:447213:interaction
    {ref="4:643",spell=448941,kind="residual_action",rule="target",rewardItem=223315,zoneMap=2215,npc=207802,flag=81763,points={{2215,48.9,32},{2215,54.7,36.9},{2215,58,49.2},{2215,58.6,28.7}},instruction="Exact Beledar rare target observed; confirm its current void phase and solo loot eligibility.",lootReset="event_daily"}, -- PROW 4:643:448941:residual_action
    {ref="4:682",spell=466026,kind="progress_family",rule="live_target",rewardItem=229953,npc=234621,maps={2346},lootReset="unknown"}, -- PROW 4:682:466026:progress_family
    {ref="4:681",spell=466027,kind="residual_action",rule="target",rewardItem=229955,zoneMap=2346,npc=231310,flag=90492,points={{2346,41.2,91.4}},instruction="Exact rare is already present; verify current entitlement and do not assume the summon material alone proves access.",lootReset="unknown"}, -- PROW 4:681:466027:residual_action
    {ref="2:439",spell=1218229,kind="advanced_family",rule="vision_gryphon",zoneMap=2404,npc=237991,exp=11}, -- PROW 2:439:1218229:advanced_family
    {ref="2:438",spell=1218305,kind="progress_family",rule="live_target",rewardItem=235705,npc=238079,maps={2404},exp=11,lootReset="unknown"}, -- PROW 2:438:1218305:progress_family
    {ref="2:436",spell=1218306,kind="progress_family",rule="live_target",rewardItem=235706,npc=238836,maps={2403},exp=11,lootReset="unknown"}, -- PROW 2:436:1218306:progress_family
    {ref="2:437",spell=1218307,kind="progress_family",rule="live_target",rewardItem=235707,npc=238145,maps={2403},exp=11,lootReset="unknown"}, -- PROW 2:437:1218307:progress_family
    {ref="4:651",spell=1240632,kind="residual_action",rule="target",rewardItem=246067,zoneMap=2371,npc=232195,flag=90593,points={{2371,70.2,49.7}},instruction="Exact matching rare is currently targeted. Check solo capability and actual loot eligibility; do not infer unused loot or spawn availability from a tracking flag alone.",lootReset="event_daily"}, -- PROW 4:651:1240632:residual_action
    {ref="4:650",spell=1241076,kind="progress_family",rule="live_target",rewardItem=246160,npc=234845,maps={2371},flag=91293,lootReset="unknown",points={{2371,74.0,32.5}},searchQuest=89561,searchNote="Phase Diving introduction must be complete. Equip Reshii Wraps and enter Untethered Space using a Phase Conduit. At the Oasis use Phase Warp to reach Sthaarbs if spawned; verify solo capability."}, -- PROW 4:650:1241076:progress_family
    {ref="4:701",spell=1243597,kind="residual_action",rule="pool",rewardItem=246735,zoneMap=2413,npcs={248741,249844,249849,249902,249962,249997,250086,250180,250226,250231,250246,250317,250321,250347,250358}}, -- PROW 4:701:1243597:residual_action
    {ref="4:702",spell=1253927,kind="residual_action",rule="pool",rewardItem=252012,zoneMap=2413,npcs={248741,249844,249849,249902,249962,249997,250086,250180,250226,250231,250246,250317,250321,250347,250358}}, -- PROW 4:702:1253927:residual_action
    {ref="4:719",spell=1261155,kind="residual_action",rule="pool",rewardItem=257085,zoneMap=2405,npcs={238498,241443,244272,245044,245182,256770,256808,256821,256922,256923,256924,256925,256926,257027,257199,257231,248068,248459,248700,248791,248823}}, -- PROW 4:719:1261155:residual_action
    {ref="4:691",spell=1261302,kind="residual_action",rule="pool",rewardItem=257147,zoneMap=2395,npcs={240129,246332,246633,250582,250683,250719,250754,250780,250806,250826,250841,250876,255302,255329,255348}}, -- PROW 4:691:1261302:residual_action
    {ref="4:731",spell=1261316,kind="residual_action",rule="pool",rewardItem=257152,zoneMap=2437,npcs={242023,242024,242025,242026,242027,242028,242031,242032,242033,242034,242035,245691,245692,245975,247976}}, -- PROW 4:731:1261316:residual_action
    {ref="4:690",spell=1261323,kind="residual_action",rule="pool",rewardItem=257156,zoneMap=2395,npcs={240129,246332,246633,250582,250683,250719,250754,250780,250806,250826,250841,250876,255302,255329,255348}}, -- PROW 4:690:1261323:residual_action
    {ref="4:732",spell=1261351,kind="residual_action",rule="pool",rewardItem=257200,zoneMap=2437,npcs={242023,242024,242025,242026,242027,242028,242031,242032,242033,242034,242035,245691,245692,245975,247976}}, -- PROW 4:732:1261351:residual_action
    {ref="4:720",spell=1266700,kind="residual_action",rule="pool",rewardItem=260635,zoneMap=2405,npcs={238498,241443,244272,245044,245182,256770,256808,256821,256922,256923,256924,256925,256926,257027,257199,257231,248068,248459,248700,248791,248823}}, -- PROW 4:720:1266700:residual_action
    {ref="4:716",spell=1299961,kind="residual_action",rule="pool",rewardItem=276549,zoneMap=2512,npcs={256631,257906,258916,258920,261109,261142,263456,264854,265237,265262,268049,268090,255087,255088,255927,257863,258254}}, -- PROW 4:716:1299961:residual_action
    {ref="4:715",spell=1300779,kind="residual_action",rule="pool",rewardItem=276803,zoneMap=2512,npcs={256631,257906,258916,258920,261109,261142,263456,264854,265237,265262,268049,268090,255087,255088,255927,257863,258254}}, -- PROW 4:715:1300779:residual_action
    {ref="5:601",spell=23509,kind="vendor",scope="conditional_already_earned_solo_claim_only",npc=13218,item=19029,points={{91,49.3,82.5}},costs={{"i",137642,15}},reps={},factions={"Horde"},classes={},races={},remote=false}, -- PROW 5:601:23509:vendor
    {ref="5:600",spell=23510,kind="vendor",scope="conditional_already_earned_solo_claim_only",npc=13216,item=19030,points={{91,44.3,18.3}},costs={{"i",137642,15}},reps={},factions={"Alliance"},classes={},races={},remote=false}, -- PROW 5:600:23510:vendor
    {ref="5:625",spell=100332,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=70909,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:625:100332:earned_exchange
    {ref="5:650",spell=100333,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=70910,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:650:100333:earned_exchange
    {ref="5:608",spell=146615,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=102514,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:608:146615:earned_exchange
    {ref="5:634",spell=146622,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=102533,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:634:146622:earned_exchange
    {ref="5:539",spell=171832,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=116775,npc=93917,requiredFaction="Horde",resource=137642,quantity=100,gold=50000000,points={{624,48.9,57.3}},exp=6}, -- PROW 5:539:171832:earned_exchange
    {ref="5:603",spell=171832,kind="vendor",scope="conditional_already_earned_solo_claim_only",npc=85115,item=116775,points={{1478,48.4,23.8}},costs={{"i",137642,100},{"g",45000000}},reps={},factions={"Horde"},classes={},races={},remote=false}, -- PROW 5:603:171832:vendor
    {ref="5:538",spell=171833,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=116776,npc=93914,requiredFaction="Alliance",resource=137642,quantity=100,gold=50000000,points={{622,54.8,18.8}},exp=6}, -- PROW 5:538:171833:earned_exchange
    {ref="5:602",spell=171833,kind="vendor",scope="conditional_already_earned_solo_claim_only",npc=80882,item=116776,points={{1478,44.2,74}},costs={{"i",137642,100},{"g",45000000}},reps={},factions={"Alliance"},classes={},races={},remote=false}, -- PROW 5:602:171833:vendor
    {ref="5:621",spell=171834,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=116777,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:621:171834:earned_exchange
    {ref="5:644",spell=171835,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=116778,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:644:171835:earned_exchange
    {ref="5:620",spell=183889,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=124089,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:620:183889:earned_exchange
    {ref="5:643",spell=185052,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=124540,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:643:185052:earned_exchange
    {ref="5:606",spell=223341,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=140353,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:606:223341:earned_exchange
    {ref="5:648",spell=223354,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=140354,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:648:223354:earned_exchange
    {ref="5:652",spell=223363,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=140348,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:652:223363:earned_exchange
    {ref="5:615",spell=223578,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=140350,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:615:223578:earned_exchange
    {ref="5:638",spell=229486,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=142235,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:638:229486:earned_exchange
    {ref="5:614",spell=229487,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=142234,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:614:229487:earned_exchange
    {ref="5:619",spell=229512,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=142237,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:619:229512:earned_exchange
    {ref="5:645",spell=230988,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=142437,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:645:230988:earned_exchange
    {ref="5:626",spell=232523,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=143648,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:626:232523:earned_exchange
    {ref="5:649",spell=232525,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=143649,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:649:232525:earned_exchange
    {ref="5:616",spell=242896,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=152870,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:616:242896:earned_exchange
    {ref="5:640",spell=242897,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=152869,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:640:242897:earned_exchange
    {ref="5:613",spell=261433,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=163122,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:613:261433:earned_exchange
    {ref="5:637",spell=261434,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=163121,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:637:261434:earned_exchange
    {ref="5:639",spell=270560,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=163124,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:639:270560:earned_exchange
    {ref="5:622",spell=272481,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=163123,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:622:272481:earned_exchange
    {ref="5:604",spell=281887,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=165019,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:604:281887:earned_exchange
    {ref="5:628",spell=281888,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=173714,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:628:281888:earned_exchange
    {ref="5:653",spell=281889,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=173713,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:653:281889:earned_exchange
    {ref="5:629",spell=281890,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=165020,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:629:281890:earned_exchange
    {ref="5:624",spell=327407,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=184014,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:624:327407:earned_exchange
    {ref="5:647",spell=327408,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=184013,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:647:327408:earned_exchange
    {ref="5:642",spell=347255,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=187680,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:642:347255:earned_exchange
    {ref="5:618",spell=347256,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=187681,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:618:347256:earned_exchange
    {ref="5:641",spell=348769,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=186179,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:641:348769:earned_exchange
    {ref="5:617",spell=348770,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=186178,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:617:348770:earned_exchange
    {ref="5:651",spell=349823,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=187642,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:651:349823:earned_exchange
    {ref="5:627",spell=349824,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=187644,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:627:349824:earned_exchange
    {ref="1:153",spell=353265,kind="quest",scope="conditional_already_earned_solo_claim_only",quest=91487,rewardItem=186640,claimOnly=true,condition="Manaforge renown 8/14 reward quests: only route outside-raid claim if actual required renown and entitlement achieved; no planned new raid renown grind; distinct from permanent deferral of raid-dependent paths. Check cost and quest offer.",exp=11}, -- PROW 1:153:353265:quest
    {ref="5:610",spell=394737,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=201789,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:610:394737:earned_exchange
    {ref="5:633",spell=394738,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=201788,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:633:394738:earned_exchange
    {ref="5:646",spell=409032,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=205245,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:646:409032:earned_exchange
    {ref="5:623",spell=409034,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=205246,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:623:409034:earned_exchange
    {ref="5:609",spell=424534,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=210070,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:609:424534:earned_exchange
    {ref="5:632",spell=424535,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=210069,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:632:424535:earned_exchange
    {ref="5:605",spell=434470,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=213439,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:605:434470:earned_exchange
    {ref="5:630",spell=434477,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=213440,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:630:434477:earned_exchange
    {ref="5:635",spell=447405,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=221813,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:635:447405:earned_exchange
    {ref="5:611",spell=449325,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=223511,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:611:449325:earned_exchange
    {ref="1:148",spell=466000,kind="vendor",scope="conditional_already_earned_solo_claim_only",exp=11,npc=235621,item=229924,points={},costs={{"g",5000000}},reps={{2685,17}},factions={},classes={},races={},remote=false}, -- PROW 1:148:466000:vendor
    {ref="1:149",spell=466011,kind="vendor",scope="conditional_already_earned_solo_claim_only",exp=11,npc=235621,item=229940,points={},costs={{"g",7770000}},reps={{2685,20}},factions={},classes={},races={},remote=false}, -- PROW 1:149:466011:vendor
    {ref="1:147",spell=466012,kind="vendor",scope="conditional_already_earned_solo_claim_only",exp=11,npc=235621,item=229945,points={},costs={{"g",5000000}},reps={{2685,8}},factions={},classes={},races={},remote=false}, -- PROW 1:147:466012:vendor
    {ref="5:631",spell=466145,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=229988,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:631:466145:earned_exchange
    {ref="5:607",spell=466146,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=229989,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:607:466146:earned_exchange
    {ref="1:154",spell=1233542,kind="quest",scope="conditional_already_earned_solo_claim_only",quest=91954,rewardItem=242728,claimOnly=true,condition="Manaforge renown 8/14 reward quests: only route outside-raid claim if actual required renown and entitlement achieved; no planned new raid renown grind; distinct from permanent deferral of raid-dependent paths. Check cost and quest offer.",exp=11}, -- PROW 1:154:1233542:quest
    {ref="5:612",spell=1234820,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=243157,npc=73190,requiredFaction="Alliance",resource=103533,quantity=1,gold=0,points={{84,76.8,65.6}}}, -- PROW 5:612:1234820:earned_exchange
    {ref="5:636",spell=1234821,kind="earned_exchange",scope="conditional_already_earned_solo_claim_only",item=243159,npc=73151,requiredFaction="Horde",resource=103533,quantity=1,gold=0,points={{85,41.8,73}}}, -- PROW 5:636:1234821:earned_exchange
    {ref="1:9",spell=25953,kind="residual_action",rule="raidtrash",rewardItem=21218,instance=531,zoneMap=327,maps={319,320,321},points={{327,46.76,7.53}},exp=1}, -- PROW 1:9:25953:residual_action
    {ref="1:11",spell=26054,kind="residual_action",rule="raidtrash",rewardItem=21321,instance=531,zoneMap=327,maps={319,320,321},points={{327,46.76,7.53}},exp=1}, -- PROW 1:11:26054:residual_action
    {ref="1:12",spell=26055,kind="residual_action",rule="raidtrash",rewardItem=21324,instance=531,zoneMap=327,maps={319,320,321},points={{327,46.76,7.53}},exp=1}, -- PROW 1:12:26055:residual_action
    {ref="1:10",spell=26056,kind="residual_action",rule="raidtrash",rewardItem=21323,instance=531,zoneMap=327,maps={319,320,321},points={{327,46.76,7.53}},exp=1}, -- PROW 1:10:26056:residual_action
    {ref="1:16",spell=36702,kind="instance",scope="legacy_raid_solo_candidate",exp=2,instance=532,encounter=1553,raid=true,shared=true,modes={3},points={{42,46.87,74.69}},instanceName="Karazhan",guaranteed=false}, -- PROW 1:16:36702:instance
    {ref="1:17",spell=40192,kind="instance",scope="legacy_raid_solo_candidate",exp=2,instance=550,encounter=1576,raid=true,shared=true,modes={4},points={{109,73.73,63.71}},instanceName="Tempest Keep",guaranteed=false}, -- PROW 1:17:40192:instance
    {ref="1:29",spell=59567,kind="instance",scope="legacy_raid_solo_candidate",exp=3,instance=616,encounter=1617,raid=true,shared=true,modes={3},points={{114,27.5,26.6}},instanceName="The Eye of Eternity",guaranteed=false}, -- PROW 1:29:59567:instance
    {ref="1:31",spell=59567,kind="instance",scope="legacy_raid_solo_candidate",exp=3,instance=616,encounter=1617,raid=true,shared=true,modes={4},points={{114,27.5,26.6}},instanceName="The Eye of Eternity",guaranteed=false}, -- PROW 1:31:59567:instance
    {ref="1:30",spell=59568,kind="instance",scope="legacy_raid_solo_candidate",exp=3,instance=616,encounter=1617,raid=true,shared=true,modes={3},points={{114,27.5,26.6}},instanceName="The Eye of Eternity",guaranteed=false}, -- PROW 1:30:59568:instance
    {ref="1:32",spell=59568,kind="instance",scope="legacy_raid_solo_candidate",exp=3,instance=616,encounter=1617,raid=true,shared=true,modes={4},points={{114,27.5,26.6}},instanceName="The Eye of Eternity",guaranteed=false}, -- PROW 1:32:59568:instance
    {ref="1:28",spell=59571,kind="instance",scope="legacy_raid_solo_candidate",exp=3,instance=615,encounter=1616,raid=true,shared=true,modes={4},points={{115,60,56.7}},instanceName="The Obsidian Sanctum",condition="Leave all three lieutenant drakes alive before engaging Sartharion.",guaranteed=true}, -- PROW 1:28:59571:instance
    {ref="1:27",spell=59650,kind="instance",scope="legacy_raid_solo_candidate",exp=3,instance=615,encounter=1616,raid=true,shared=true,modes={3},points={{115,60,56.7}},instanceName="The Obsidian Sanctum",condition="Leave all three lieutenant drakes alive before engaging Sartharion.",guaranteed=true}, -- PROW 1:27:59650:instance
    {ref="1:24",spell=61465,kind="residual_action",rule="raidpool",rewardItem=43959,instance=624,zoneMap=123,maps={156},points={{123,50,11.9}},requiredFaction="Alliance",exp=3}, -- PROW 1:24:61465:residual_action
    {ref="1:25",spell=61467,kind="residual_action",rule="raidpool",rewardItem=44083,instance=624,zoneMap=123,maps={156},points={{123,50,11.9}},requiredFaction="Horde",exp=3}, -- PROW 1:25:61467:residual_action
    {ref="1:37",spell=63796,kind="instance",scope="legacy_raid_solo_candidate",exp=3,instance=603,encounter=1649,raid=true,shared=true,modes={14},points={{120,41.5,17.9}},instanceName="Ulduar",condition="Defeat Yogg-Saron with zero Keeper assistance.",guaranteed=false}, -- PROW 1:37:63796:instance
    {ref="1:5",spell=69395,kind="instance",scope="legacy_raid_solo_candidate",exp=1,instance=249,encounter=1651,raid=true,shared=true,modes={3},points={{70,52.3,76.2}},instanceName="Onyxia's Lair",guaranteed=false}, -- PROW 1:5:69395:instance
    {ref="1:6",spell=69395,kind="instance",scope="legacy_raid_solo_candidate",exp=1,instance=249,encounter=1651,raid=true,shared=true,modes={4},points={{70,52.3,76.2}},instanceName="Onyxia's Lair",guaranteed=false}, -- PROW 1:6:69395:instance
    {ref="1:45",spell=72286,kind="instance",scope="legacy_raid_solo_candidate",exp=3,instance=631,encounter=1636,raid=true,shared=true,modes={6},points={{118,53.7,87}},instanceName="Icecrown Citadel",guaranteed=false}, -- PROW 1:45:72286:instance
    {ref="1:42",spell=73313,kind="staged_reward",scope="legacy_raid_solo_candidate",quest=24915,minLevel=30,rewardItem=52200,previous={24914},claimOnly=true,exp=3}, -- PROW 1:42:73313:staged_reward
    {ref="1:52",spell=88744,kind="instance",scope="legacy_raid_solo_candidate",exp=4,instance=754,encounter=155,raid=true,shared=true,modes={3,4,5,6},points={{249,38.37,80.63}},instanceName="Throne of the Four Winds",guaranteed=false}, -- PROW 1:52:88744:instance
    {ref="1:55",spell=97493,kind="instance",scope="legacy_raid_solo_candidate",exp=4,instance=720,encounter=198,raid=true,shared=false,modes={14,15},points={{198,47.3,78.1}},instanceName="Firelands",guaranteed=false}, -- PROW 1:55:97493:instance
    {ref="1:54",spell=101542,kind="instance",scope="legacy_raid_solo_candidate",exp=4,instance=720,encounter=194,raid=true,shared=false,modes={14,15},points={{198,47.3,78.1}},instanceName="Firelands",guaranteed=false}, -- PROW 1:54:101542:instance
    {ref="1:58",spell=107842,kind="instance",scope="legacy_raid_solo_candidate",exp=4,instance=967,encounter=333,raid=true,shared=true,modes={3,4,5,6},points={{71,64.7,49.9},{75,61.9,27.2}},instanceName="Dragon Soul",guaranteed=false}, -- PROW 1:58:107842:instance
    {ref="1:59",spell=107845,kind="instance",scope="legacy_raid_solo_candidate",exp=4,instance=967,encounter=333,raid=true,shared=true,modes={5,6},points={{71,64.7,49.9},{75,61.9,27.2}},instanceName="Dragon Soul",guaranteed=false}, -- PROW 1:59:107845:instance
    {ref="1:57",spell=110039,kind="instance",scope="legacy_raid_solo_candidate",exp=4,instance=967,encounter=331,raid=true,shared=true,modes={3,4,5,6},points={{71,64.7,49.9},{75,61.9,27.2}},instanceName="Dragon Soul",guaranteed=false}, -- PROW 1:57:110039:instance
    {ref="1:72",spell=127170,kind="instance",scope="legacy_raid_solo_candidate",exp=5,instance=1008,encounter=726,raid=true,shared=true,modes={3,4,5,6},points={{379,59.6,39.1}},instanceName="Mogu'shan Vaults",guaranteed=false}, -- PROW 1:72:127170:instance
    {ref="1:74",spell=136471,kind="instance",scope="legacy_raid_solo_candidate",exp=5,instance=1098,encounter=819,raid=true,shared=true,modes={3,4,5,6},points={{504,63.4,32.6}},instanceName="Throne of Thunder",guaranteed=false}, -- PROW 1:74:136471:instance
    {ref="1:75",spell=139448,kind="instance",scope="legacy_raid_solo_candidate",exp=5,instance=1098,encounter=828,raid=true,shared=true,modes={3,4,5,6},points={{504,63.4,32.6}},instanceName="Throne of Thunder",guaranteed=false}, -- PROW 1:75:139448:instance
    {ref="1:79",spell=148417,kind="instance",scope="legacy_raid_solo_candidate",exp=5,instance=1136,encounter=869,raid=true,shared=false,modes={16},points={{390,72.3,44.3},{1530,72.3,44.3}},instanceName="Siege of Orgrimmar",guaranteed=false}, -- PROW 1:79:148417:instance
    {ref="1:83",spell=171621,kind="instance",scope="legacy_raid_solo_candidate",exp=6,instance=1205,encounter=959,raid=true,shared=false,modes={16},points={{543,51.55,27.23}},instanceName="Blackrock Foundry",guaranteed=false}, -- PROW 1:83:171621:instance
    {ref="1:91",spell=171827,kind="instance",scope="legacy_raid_solo_candidate",exp=7,instance=1530,encounter=1737,raid=true,shared=false,modes={16},points={{680,43.3,62.3},{680,44.1,59.7}},instanceName="The Nighthold",guaranteed=false}, -- PROW 1:91:171827:instance
    {ref="1:86",spell=182912,kind="instance",scope="legacy_raid_solo_candidate",exp=6,instance=1448,encounter=1438,raid=true,shared=false,modes={16},points={{534,45.56,53.61}},instanceName="Hellfire Citadel",guaranteed=false}, -- PROW 1:86:182912:instance
    {ref="1:90",spell=213134,kind="instance",scope="legacy_raid_solo_candidate",exp=7,instance=1530,encounter=1737,raid=true,shared=false,modes={14,15,16},points={{680,43.3,62.3},{680,44.1,59.7}},instanceName="The Nighthold",guaranteed=false}, -- PROW 1:90:213134:instance
    {ref="1:92",spell=232519,kind="instance",scope="legacy_raid_solo_candidate",exp=7,instance=1676,encounter=1861,raid=true,shared=false,modes={14,15,16},points={{646,64.3,21}},instanceName="Tomb of Sargeras",guaranteed=false}, -- PROW 1:92:232519:instance
    {ref="1:96",spell=243651,kind="instance",scope="legacy_raid_solo_candidate",exp=7,instance=1712,encounter=2031,raid=true,shared=false,modes={16},points={{885,54.9,62.3}},instanceName="Antorus, the Burning Throne",guaranteed=false}, -- PROW 1:96:243651:instance
    {ref="1:95",spell=253088,kind="instance",scope="legacy_raid_solo_candidate",exp=7,instance=1712,encounter=1987,raid=true,shared=false,modes={14,15,16},points={{885,54.9,62.3}},instanceName="Antorus, the Burning Throne",guaranteed=false}, -- PROW 1:95:253088:instance
    {ref="1:103",spell=289083,kind="advanced_family",rule="solo_lfr",instance=2070,encounter=2343,allianceWing=1947,hordeWing=1950,points={{1161,74,13.4},{1163,68,33.6}},exp=8}, -- PROW 1:103:289083:advanced_family
    {ref="1:104",spell=289083,kind="instance",scope="legacy_raid_solo_candidate",exp=8,instance=2070,encounter=2334,raid=true,shared=false,modes={14,15,16},points={{1161,70.5,35.3},{1165,38.8,2.4}},instanceName="Battle of Dazar'alor",guaranteed=false}, -- PROW 1:104:289083:instance
    {ref="1:105",spell=289555,kind="instance",scope="legacy_raid_solo_candidate",exp=8,instance=2070,encounter=2343,raid=true,shared=false,modes={16},points={{1161,70.5,35.3},{1165,38.8,2.4}},instanceName="Battle of Dazar'alor",guaranteed=false}, -- PROW 1:105:289555:instance
    {ref="1:108",spell=308814,kind="instance",scope="legacy_raid_solo_candidate",exp=8,instance=2217,encounter=2375,raid=true,shared=false,modes={16},points={{1527,55.1,43.8},{1530,41.6,45.5}},instanceName="Ny'alotha, the Waking City",guaranteed=false}, -- PROW 1:108:308814:instance
    {ref="1:120",spell=351195,kind="instance",scope="legacy_raid_solo_candidate",exp=9,instance=2450,encounter=2441,raid=true,shared=false,modes={16},points={{1543,69.8,31.8}},instanceName="Sanctum of Domination",guaranteed=false}, -- PROW 1:120:351195:instance
    {ref="1:119",spell=354351,kind="instance",scope="legacy_raid_solo_candidate",exp=9,instance=2450,encounter=2439,raid=true,shared=false,modes={14,15,16},points={{1543,69.8,31.8}},instanceName="Sanctum of Domination",guaranteed=false}, -- PROW 1:119:354351:instance
    {ref="1:123",spell=368158,kind="instance",scope="legacy_raid_solo_candidate",exp=9,instance=2481,encounter=2464,raid=true,shared=false,modes={16},points={{1970,80.9,53.4}},instanceName="Sepulcher of the First Ones",guaranteed=false}, -- PROW 1:123:368158:instance
    {ref="1:26",spell=413922,kind="advanced_family",rule="valiance",achievement=18372,instance=533,encounter=1607,apple=208068,npc=206572,exp=3}, -- PROW 1:26:413922:advanced_family
    {ref="1:137",spell=424484,kind="instance",scope="legacy_raid_solo_candidate",exp=10,instance=2549,encounter=2519,raid=true,shared=false,modes={16},points={{2200,27.3,30.9}},instanceName="Amirdrassil, the Dream's Hope",guaranteed=false}, -- PROW 1:137:424484:instance
    {ref="5:518",spell=60118,kind="blocked",scope="conditional_pvp_solo_source_review",reason="Exact outstanding criteria/action not established"}, -- PROW 5:518:60118:blocked
    {ref="5:519",spell=60119,kind="blocked",scope="conditional_pvp_solo_source_review",reason="Exact outstanding criteria/action not established"}, -- PROW 5:519:60119:blocked
    {ref="5:511",spell=222202,kind="milestone",scope="conditional_pvp_solo_source_review",achievement=12895}, -- PROW 5:511:222202:milestone
    {ref="5:515",spell=222236,kind="milestone",scope="conditional_pvp_solo_source_review",achievement=12911}, -- PROW 5:515:222236:milestone
    {ref="5:514",spell=222237,kind="milestone",scope="conditional_pvp_solo_source_review",achievement=12910}, -- PROW 5:514:222237:milestone
    {ref="5:512",spell=222238,kind="milestone",scope="conditional_pvp_solo_source_review",achievement=12903}, -- PROW 5:512:222238:milestone
    {ref="5:513",spell=222240,kind="milestone",scope="conditional_pvp_solo_source_review",achievement=12906}, -- PROW 5:513:222240:milestone
    {ref="5:516",spell=222241,kind="milestone",scope="conditional_pvp_solo_source_review",achievement=12914}, -- PROW 5:516:222241:milestone
    {ref="5:517",spell=281044,kind="milestone",scope="conditional_pvp_solo_source_review",achievement=12917}, -- PROW 5:517:281044:milestone
    {ref="5:664",spell=447160,kind="blocked",scope="conditional_pvp_solo_source_review",reason="Exact outstanding criteria/action not established",exp=11}, -- PROW 5:664:447160:blocked
    {ref="1:34",spell=63956,kind="advanced_family",rule="encounter_criteria",achievement=12401,exp=3,goals={{"Stokin' the Furnace",603,14,true,true,"Ignis the Furnace Master",{{120,41.5,17.9}},"Defeat Ignis within four minutes. Verify credit before advancing.","Ulduar"},{"Crazy Cat Lady",603,14,true,true,"Auriaya",{{120,41.5,17.9}},"Defeat Auriaya without killing her Sanctum Sentries; use direct single-target attacks and avoid cleave.","Ulduar"},{"One Light in the Darkness",603,14,true,true,"Yogg-Saron",{{120,41.5,17.9}},"Use no more than one Keeper's assistance. If already eligible for the zero-Keeper mount attempt, use that same clear; verify actual criterion.","Ulduar"}}}, -- PROW 1:34:63956:advanced_family
    {ref="1:33",spell=63963,kind="advanced_family",rule="encounter_criteria",achievement=12401,exp=3,goals={{"Stokin' the Furnace",603,14,true,true,"Ignis the Furnace Master",{{120,41.5,17.9}},"Defeat Ignis within four minutes. Verify credit before advancing.","Ulduar"},{"Crazy Cat Lady",603,14,true,true,"Auriaya",{{120,41.5,17.9}},"Defeat Auriaya without killing her Sanctum Sentries; use direct single-target attacks and avoid cleave.","Ulduar"},{"One Light in the Darkness",603,14,true,true,"Yogg-Saron",{{120,41.5,17.9}},"Use no more than one Keeper's assistance. If already eligible for the zero-Keeper mount attempt, use that same clear; verify actual criterion.","Ulduar"}}}, -- PROW 1:33:63963:advanced_family
    {ref="1:44",spell=72807,kind="advanced_family",rule="encounter_criteria",achievement=4603,exp=3,goals={{"Boned (25 player)",631,4,true,true,"Lord Marrowgar",{{118,53.7,87}},"Defeat Marrowgar without any player spending more than eight seconds impaled; kill quickly, verify credit.","Icecrown Citadel"},{"I've Gone and Made a Mess (25 player)",631,4,true,true,"Deathbringer Saurfang",{{118,53.7,87}},"Defeat Saurfang before the recorded maximum Mark of the Fallen Champion casts (three for 10-player, five for 25-player).","Icecrown Citadel"}}}, -- PROW 1:44:72807:advanced_family
    {ref="1:43",spell=72808,kind="advanced_family",rule="encounter_criteria",achievement=4602,exp=3,goals={{"Boned (10 player)",631,3,true,true,"Lord Marrowgar",{{118,53.7,87}},"Defeat Marrowgar without any player spending more than eight seconds impaled; kill quickly, verify credit.","Icecrown Citadel"},{"I've Gone and Made a Mess (10 player)",631,3,true,true,"Deathbringer Saurfang",{{118,53.7,87}},"Defeat Saurfang before the recorded maximum Mark of the Fallen Champion casts (three for 10-player, five for 25-player).","Icecrown Citadel"}}}, -- PROW 1:43:72808:advanced_family
    {ref="1:53",spell=97560,kind="advanced_family",rule="encounter_criteria",achievement=5828,exp=4,goals={{"Heroic: Beth'tilac",720,15,true,false,"Beth'tilac",{{198,47.3,78.1}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Firelands"},{"Heroic: Lord Rhyolith",720,15,true,false,"Lord Rhyolith",{{198,47.3,78.1}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Firelands"},{"Heroic: Alysrazor",720,15,true,false,"Alysrazor",{{198,47.3,78.1}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Firelands"},{"Heroic: Shannox",720,15,true,false,"Shannox",{{198,47.3,78.1}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Firelands"},{"Heroic: Baleroc",720,15,true,false,"Baleroc",{{198,47.3,78.1}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Firelands"},{"Heroic: Majordomo Fandral Staghelm",720,15,true,false,"Majordomo Fandral Staghelm",{{198,47.3,78.1}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Firelands"}}}, -- PROW 1:53:97560:advanced_family
    {ref="1:56",spell=107844,kind="advanced_family",rule="encounter_criteria",achievement=6169,exp=4,goals={{"Don't Stand So Close to Me",967,3,true,true,"Morchok",{{71,64.7,49.9},{75,61.9,27.2}},"Defeat Morchok alone without a proximity violation during Black Blood of the Earth.","Dragon Soul"},{"Heroic: Morchok",967,5,true,true,"Morchok",{{71,64.7,49.9},{75,61.9,27.2}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Dragon Soul"},{"Heroic: Warlord Zon'ozz",967,5,true,true,"Warlord Zon'ozz",{{71,64.7,49.9},{75,61.9,27.2}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Dragon Soul"},{"Heroic: Yor'sahj the Unsleeping",967,5,true,true,"Yor'sahj the Unsleeping",{{71,64.7,49.9},{75,61.9,27.2}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Dragon Soul"},{"Heroic: Hagara the Stormbinder",967,5,true,true,"Hagara the Stormbinder",{{71,64.7,49.9},{75,61.9,27.2}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Dragon Soul"},{"Heroic: Ultraxion",967,5,true,true,"Ultraxion",{{71,64.7,49.9},{75,61.9,27.2}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Dragon Soul"},{"Heroic: Warmaster Blackhorn",967,5,true,true,"Warmaster Blackhorn",{{71,64.7,49.9},{75,61.9,27.2}},"Defeat the named boss independently on the recorded Heroic difficulty. Review any other missing special encounter achievement before committing the kill.","Dragon Soul"}}}, -- PROW 1:56:107844:advanced_family
    {ref="1:73",spell=136400,kind="blocked",scope="conditional_missing_criteria_solo_review",reason="No executable source predicate yet",exp=5}, -- PROW 1:73:136400:blocked
    {ref="1:76",spell=148392,kind="advanced_family",rule="encounter_criteria",achievement=8454,exp=5,goals={{"Gamon Will Save Us!",1136,14,true,false,"General Nazgrim",{{390,72.3,44.3},{1530,72.3,44.3}},"Free Gamon before entering the Cleft of Shadow. Ensure he participates and survives General Nazgrim's defeat.","Siege of Orgrimmar"},{"Rescue Raiders",1136,14,true,false,"Kor'kron Dark Shaman",{{390,72.3,44.3},{1530,72.3,44.3}},"Loot the cage key from Mokvar, free prisoners, rescue the unwilling combatants and Ji Firepaw before defeating the Dark Shaman. Do not kill neutral captives.","Siege of Orgrimmar"}}}, -- PROW 1:76:148392:advanced_family
    {ref="1:84",spell=186305,kind="advanced_family",rule="encounter_criteria",achievement=10149,exp=6,goals={{"Waves Came Crashing Down All Around",1448,14,true,false,"Kormrok",{{534,45.56,53.61}},"Defeat Kormrok without wave damage; avoid waves or defeat him before the first wave.","Hellfire Citadel"},{"A Race Against Slime",1448,14,true,false,"Kilrogg Deadeye",{{534,45.56,53.61}},"Defeat Kilrogg rapidly while Ariok remains alive.","Hellfire Citadel"},{"Don't Fear the Reaper",1448,14,true,false,"Hellfire High Council",{{534,45.56,53.61}},"Defeat all three council members within ten seconds of one another; use coordinated area damage without allowing an early kill.","Hellfire Citadel"},{"Pro Toss",1448,14,true,false,"Shadow-Lord Iskar",{{534,45.56,53.61}},"Do not pick up the Eye of Anzu; defeat Iskar alone if survivable.","Hellfire Citadel"},{"Non-Lethal Enforcer",1448,14,true,false,"Tyrant Velhari",{{534,45.56,53.61}},"Defeat Velhari without killing the Ancient Enforcer; avoid incidental area damage.","Hellfire Citadel"},{"This Land Was Green and Good Until...",1448,14,true,false,"Fel Lord Zakuun",{{534,45.56,53.61}},"Defeat Zakuun without absorbing any Rumbling Fissures.","Hellfire Citadel"},{"You Gotta Keep 'em Separated",1448,14,true,false,"Xhul'horac",{{534,45.56,53.61}},"Defeat Xhul'horac without causing Shadowfel Annihilations.","Hellfire Citadel"}}}, -- PROW 1:84:186305:advanced_family
    {ref="1:101",spell=250735,kind="blocked",scope="conditional_missing_criteria_solo_review",reason="No executable source predicate yet",exp=8}, -- PROW 1:101:250735:blocked
    {ref="1:93",spell=253087,kind="advanced_family",rule="encounter_criteria",achievement=11987,exp=7,goals={{"This is the War Room!",1712,14,true,false,"Antoran High Command",{{885,54.9,62.3}},"Defeat Antoran High Command while placing at most three Felshield Emitters; use none if independently survivable.","Antorus, the Burning Throne"}}}, -- PROW 1:93:253087:advanced_family
    {ref="1:102",spell=289101,kind="blocked",scope="conditional_missing_criteria_solo_review",reason="No executable source predicate yet",exp=8}, -- PROW 1:102:289101:blocked
    {ref="1:113",spell=290718,kind="blocked",scope="conditional_missing_criteria_solo_review",reason="No executable source predicate yet",exp=8}, -- PROW 1:113:290718:blocked
    {ref="1:106",spell=292419,kind="blocked",scope="conditional_missing_criteria_solo_review",reason="No executable source predicate yet",exp=8}, -- PROW 1:106:292419:blocked
    {ref="1:107",spell=316343,kind="blocked",scope="conditional_missing_criteria_solo_review",reason="No executable source predicate yet",exp=8}, -- PROW 1:107:316343:blocked
    {ref="1:117",spell=332903,kind="advanced_family",rule="encounter_criteria",achievement=14355,exp=9,goals={{"Taking Care of Business",2296,14,true,false,"Huntsman Altimor",{},"Walk Margore, Bargast, and Hecutis to all four corners of the kennels before defeating them and Altimor. Control damage to avoid prematurely ending the phases.","Castle Nathria"}}}, -- PROW 1:117:332903:advanced_family
    {ref="1:118",spell=339957,kind="blocked",scope="conditional_missing_criteria_solo_review",reason="No executable source predicate yet",exp=9}, -- PROW 1:118:339957:blocked
    {ref="1:130",spell=346554,kind="blocked",scope="conditional_missing_criteria_solo_review",reason="No executable source predicate yet",exp=9}, -- PROW 1:130:346554:blocked
    {ref="1:121",spell=359379,kind="blocked",scope="conditional_missing_criteria_solo_review",reason="No executable source predicate yet",exp=9}, -- PROW 1:121:359379:blocked
    {ref="1:134",spell=374275,kind="blocked",scope="conditional_missing_criteria_solo_review",reason="No executable source predicate yet",exp=10}, -- PROW 1:134:374275:blocked
    {ref="1:135",spell=408649,kind="blocked",scope="conditional_missing_criteria_solo_review",reason="No executable source predicate yet",exp=10}, -- PROW 1:135:408649:blocked
    {ref="1:136",spell=424474,kind="blocked",scope="conditional_missing_criteria_solo_review",reason="No executable source predicate yet",exp=10}, -- PROW 1:136:424474:blocked
    {ref="2:421",spell=424607,kind="advanced_family",rule="criterion_quest",rewardItem=210142,achievement=19458,exp=10}, -- PROW 2:421:424607:advanced_family
    {ref="2:384",spell=440444,kind="blocked",scope="conditional_missing_criteria_solo_review",reason="Exact outstanding criteria/action not established",exp=9}, -- PROW 2:384:440444:blocked
    {ref="2:427",spell=1262886,kind="blocked",scope="conditional_missing_criteria_solo_review",reason="Exact outstanding criteria/action not established",exp=11}, -- PROW 2:427:1262886:blocked
    {ref="4:487",spell=342335,kind="advanced_family",rule="council_cache",rewardItem=183741,zoneMap=1533,flag=60977,sourceFlag=60933,points={{1533,53.5,88.7}}}, -- PROW 4:487:342335:advanced_family
    {ref="1:128",spell=346141,kind="instance",scope="solo_specific_source_supported",exp=9,instance=2289,raid=false,shared=false,modes={2,23},points={{1536,59.3,64.8}},instanceName="Plaguefall",fresh=true,condition="Clear all four bosses completely solo on Heroic or Mythic; then return to Domina Venomblade's area and interact with the Curious Slime Serpent.",guaranteed=true}, -- PROW 1:128:346141:instance
    {ref="5:674",spell=428013,kind="advanced_family",rule="felcycle_prologue",quest=84684,exp=11}, -- PROW 5:674:428013:advanced_family
    {ref="1:162",spell=449264,kind="blocked",scope="conditional_nonlegacy_dungeon_solo_review",reason="No executable source predicate yet",exp=11}, -- PROW 1:162:449264:blocked
    {ref="1:173",spell=1300776,kind="blocked",scope="conditional_nonlegacy_dungeon_solo_review",reason="No executable source predicate yet",exp=12}, -- PROW 1:173:1300776:blocked
}
-- Exact source-ref bindings from retained prerequisite/scope evidence; guidance is not a certified route.
Data.guidance = {
    ["1:101"]={spell=250735,rule="Launch-era guide recommends mixed classes and coordinated requirements; no reliable current one-character route found in returned evidence. Keep exact missing criteria blocked until modern evidence. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=12806},
    ["1:102"]={spell=289101,rule="2025 guide corroborates final achievement requires three online characters; older report identifies Jaina snowman and other mechanics. No extra accounts/players. Block if group-dependent criteria remain. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=13315},
    ["1:106"]={spell=292419,rule="The Best of Us 13768 requires surviving player with Essence of Azeroth; 2024 report notes encounter nerf made criterion inaccessible. Do not infer permanent removal or current solo solution; check actual remaining criteria and current mechanic. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=13687},
    ["1:107"]={spell=316343,rule="Cleansing Treatment 14147 requires all growths killed within 10 sec; 2025 guide reports two players needed. Other children reported solo on Normal. Block meta if this remains incomplete; later positive one-character method can supersede. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=14146},
    ["1:113"]={spell=290718,rule="Wiki describes solo King Mechagon button method and hard-mode reward; historical solo video supports possibility, other guide says hard mode cannot be soloed and reward descriptions differ. Do not assert guaranteed current solo drop or repeat the old group-random reward model. Require current Mythic hard-mode evidence and verify ordinary drop alternative separately. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=13624},
    ["1:116"]={spell=344659,rule="Shadowlands and Dragonflight Mythic dungeon Glory metas: current actual incomplete individual achievements, required difficulty and solo feasibility each, not ordinary boss kill. No queue recommendation; block unresolved criteria, preserve completed children and independently proven solo actions. Group within each dungeon only when exact objective and entry/reset available.",achievement=14322},
    ["1:117"]={spell=332903,rule="2026 solo guide reports full meta possible alone; exact criterion mechanics, class and live difficulty still require verification. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=14355},
    ["1:118"]={spell=339957,rule="2025 and 2026 sources agree a multiplayer criterion remains; 2026 guide identifies four covenant representatives at prisms, but guide details should not replace exact client achievement criteria. Block if missing mandatory multiplayer criterion; preserve previously completed progress. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=15130},
    ["1:121"]={spell=359379,rule="Jailer orb timing and mind-control/pillar mechanics reported to require group; primary source lists meta children. No proven one-character method; block outstanding unsupported mechanics, not ordinary raid drops. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=15491},
    ["1:130"]={spell=346554,rule="Original Shadowlands full hard mode and So'leah required. March 2026 reports conflict: scaled/activation bug reported, later March 17 comment says back to legacy level and soloable; forum thread marked fixed. Do not conflate modern seasonal deathless hard-mode loot with legacy mount. Current exact activation, completion flag and independently soloable encounter sequence still need positive proof. Preserve candidate, no permanent exclusion."},
    ["1:133"]={spell=374155,rule="Shadowlands and Dragonflight Mythic dungeon Glory metas: current actual incomplete individual achievements, required difficulty and solo feasibility each, not ordinary boss kill. No queue recommendation; block unresolved criteria, preserve completed children and independently proven solo actions. Group within each dungeon only when exact objective and entry/reset available.",achievement=16295},
    ["1:134"]={spell=374275,rule="16355 requires individual raid achievements; returned achievement guide/armory records do not establish all solo methods. User confirms Dragonflight raid soloability, not meta criteria. Block meta until outstanding criteria each positively verified. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=16355},
    ["1:135"]={spell=408649,rule="Current retail achievement comments report solo completion but excerpt does not establish method; preserve as lead, not definitive solo classification. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=18251},
    ["1:136"]={spell=424474,rule="19349 requires distinct raid achievements including rune and healing objectives. Sources establish meta criteria, not full one-character completion. Keep separate from soloable Fyrakk direct loot route; gate on each remaining criterion. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=19349},
    ["1:153"]={spell=353265,rule="Manaforge renown 8/14 reward quests: only route outside-raid claim if actual required renown and entitlement achieved; no planned new raid renown grind; distinct from permanent deferral of raid-dependent paths. Check cost and quest offer."},
    ["1:154"]={spell=1233542,rule="Manaforge renown 8/14 reward quests: only route outside-raid claim if actual required renown and entitlement achieved; no planned new raid renown grind; distinct from permanent deferral of raid-dependent paths. Check cost and quest offer."},
    ["1:21"]={spell=59961,rule="2019 source identifies historical blockers: ICC both sizes Been Waiting a Long Time for This (pet-class possible but unreliable), Portal Jockey requires targeted healing; Firelands Only the Penitent formerly six; Throne of Thunder Soft Hands formerly multiple; Siege of Orgrimmar Go Long, Criss Cross, Giant Dinosaur vs Mega Snail formerly multiple; Hellfire Don't Fear the Reaper, Get In My Belly, Nearly Indestructible; Legion Fruit of All Evil, Great Soul Great Purpose, Imagined Dragons World Tour, Sky Walker. Glory of the Hero, Cataclysm Raider and Dragon Soul not flagged by that guide, not current proof. Evaluate only live incomplete children and positively verified modern class-specific solo methods; older party sizes are historical warning not permanent exclusion. No current exact solo-method or every-child evidence established."},
    ["1:27"]={spell=59650,rule="Sartharion 25/10-player respectively, three drakes alive at pull. Achievement is result not prerequisite; verify correct raid size and current loot/lockout, do not clear drakes prematurely.",achievement=2051},
    ["1:28"]={spell=59571,rule="Sartharion 25/10-player respectively, three drakes alive at pull. Achievement is result not prerequisite; verify correct raid size and current loot/lockout, do not clear drakes prematurely.",achievement=2054},
    ["1:33"]={spell=63963,rule="Both drakes share current meta 12401; 2025 solo walkthrough and 2026 solo report support retaining. Do not require old separate raid sizes. Exact individual criteria and live rewards still need verification. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=12401},
    ["1:34"]={spell=63956,rule="Both drakes share current meta 12401; 2025 solo walkthrough and 2026 solo report support retaining. Do not require old separate raid sizes. Exact individual criteria and live rewards still need verification. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=12401},
    ["1:37"]={spell=63796,rule="Mimiron's Head Feat of Strength records acquisition, not prerequisite. Actual ordinary source Yogg-Saron with zero Keeper assistance; preserve separate event/cache source eligibility, no independent achievement route."},
    ["1:42"]={spell=73313,rule="Friendly Ashen Verdict on DK/Paladin/Warrior, Shadow's Edge, Feast of Souls, Unholy/Blood/Frost Infusion, Splintered Throne 50 Shadowfrost Shards from ICC 25-player bosses, then legendary and final chest reward chain. June 2026 report confirms solo player completed Unholy and Blood Infusion but difficult; exact independent solo mechanics on eligible class remain unproven, no helper-based route. Existing eligible already-earned chest/quest or affordable tradeable mount alternative retained. Weekly raid lockouts, actual drops, chain and class gates; no fixed completion duration."},
    ["1:43"]={spell=72808,rule="2019 source identifies historical blockers: ICC both sizes Been Waiting a Long Time for This (pet-class possible but unreliable), Portal Jockey requires targeted healing; Firelands Only the Penitent formerly six; Throne of Thunder Soft Hands formerly multiple; Siege of Orgrimmar Go Long, Criss Cross, Giant Dinosaur vs Mega Snail formerly multiple; Hellfire Don't Fear the Reaper, Get In My Belly, Nearly Indestructible; Legion Fruit of All Evil, Great Soul Great Purpose, Imagined Dragons World Tour, Sky Walker. Glory of the Hero, Cataclysm Raider and Dragon Soul not flagged by that guide, not current proof. Evaluate only live incomplete children and positively verified modern class-specific solo methods; older party sizes are historical warning not permanent exclusion. No current exact solo-method or every-child evidence established."},
    ["1:44"]={spell=72807,rule="2019 source identifies historical blockers: ICC both sizes Been Waiting a Long Time for This (pet-class possible but unreliable), Portal Jockey requires targeted healing; Firelands Only the Penitent formerly six; Throne of Thunder Soft Hands formerly multiple; Siege of Orgrimmar Go Long, Criss Cross, Giant Dinosaur vs Mega Snail formerly multiple; Hellfire Don't Fear the Reaper, Get In My Belly, Nearly Indestructible; Legion Fruit of All Evil, Great Soul Great Purpose, Imagined Dragons World Tour, Sky Walker. Glory of the Hero, Cataclysm Raider and Dragon Soul not flagged by that guide, not current proof. Evaluate only live incomplete children and positively verified modern class-specific solo methods; older party sizes are historical warning not permanent exclusion. No current exact solo-method or every-child evidence established."},
    ["1:49"]={spell=88331,rule="Older soloist guide flags I Hate That Song and Crushing Bones and Cracking Skulls. Do not route unfinished flagged criteria without current positive solo method. No blanket group exclusion based on old guide. If every problematic child is already complete, evaluate only outstanding criteria. Actual current child IDs and class-specific evidence required."},
    ["1:50"]={spell=88335,rule="2019 source identifies historical blockers: ICC both sizes Been Waiting a Long Time for This (pet-class possible but unreliable), Portal Jockey requires targeted healing; Firelands Only the Penitent formerly six; Throne of Thunder Soft Hands formerly multiple; Siege of Orgrimmar Go Long, Criss Cross, Giant Dinosaur vs Mega Snail formerly multiple; Hellfire Don't Fear the Reaper, Get In My Belly, Nearly Indestructible; Legion Fruit of All Evil, Great Soul Great Purpose, Imagined Dragons World Tour, Sky Walker. Glory of the Hero, Cataclysm Raider and Dragon Soul not flagged by that guide, not current proof. Evaluate only live incomplete children and positively verified modern class-specific solo methods; older party sizes are historical warning not permanent exclusion. No current exact solo-method or every-child evidence established."},
    ["1:53"]={spell=97560,rule="2019 source identifies historical blockers: ICC both sizes Been Waiting a Long Time for This (pet-class possible but unreliable), Portal Jockey requires targeted healing; Firelands Only the Penitent formerly six; Throne of Thunder Soft Hands formerly multiple; Siege of Orgrimmar Go Long, Criss Cross, Giant Dinosaur vs Mega Snail formerly multiple; Hellfire Don't Fear the Reaper, Get In My Belly, Nearly Indestructible; Legion Fruit of All Evil, Great Soul Great Purpose, Imagined Dragons World Tour, Sky Walker. Glory of the Hero, Cataclysm Raider and Dragon Soul not flagged by that guide, not current proof. Evaluate only live incomplete children and positively verified modern class-specific solo methods; older party sizes are historical warning not permanent exclusion. No current exact solo-method or every-child evidence established."},
    ["1:56"]={spell=107844,rule="2019 source identifies historical blockers: ICC both sizes Been Waiting a Long Time for This (pet-class possible but unreliable), Portal Jockey requires targeted healing; Firelands Only the Penitent formerly six; Throne of Thunder Soft Hands formerly multiple; Siege of Orgrimmar Go Long, Criss Cross, Giant Dinosaur vs Mega Snail formerly multiple; Hellfire Don't Fear the Reaper, Get In My Belly, Nearly Indestructible; Legion Fruit of All Evil, Great Soul Great Purpose, Imagined Dragons World Tour, Sky Walker. Glory of the Hero, Cataclysm Raider and Dragon Soul not flagged by that guide, not current proof. Evaluate only live incomplete children and positively verified modern class-specific solo methods; older party sizes are historical warning not permanent exclusion. No current exact solo-method or every-child evidence established."},
    ["1:66"]={spell=127156,rule="Older guide flags School's Out Forever requiring five; current solo workaround unproven. If every problematic child is already complete, evaluate only outstanding criteria. Actual current child IDs and class-specific evidence required."},
    ["1:67"]={spell=127161,rule="Older guide flags Anything You Can Do I Can Do Better, Sorry Were You Looking for This and I Heard You Like Amber; nullification barrier self-target limitation described. Current individual mechanics unverified. If every problematic child is already complete, evaluate only outstanding criteria. Actual current child IDs and class-specific evidence required."},
    ["1:73"]={spell=136400,rule="2019 source identifies historical blockers: ICC both sizes Been Waiting a Long Time for This (pet-class possible but unreliable), Portal Jockey requires targeted healing; Firelands Only the Penitent formerly six; Throne of Thunder Soft Hands formerly multiple; Siege of Orgrimmar Go Long, Criss Cross, Giant Dinosaur vs Mega Snail formerly multiple; Hellfire Don't Fear the Reaper, Get In My Belly, Nearly Indestructible; Legion Fruit of All Evil, Great Soul Great Purpose, Imagined Dragons World Tour, Sky Walker. Glory of the Hero, Cataclysm Raider and Dragon Soul not flagged by that guide, not current proof. Evaluate only live incomplete children and positively verified modern class-specific solo methods; older party sizes are historical warning not permanent exclusion. No current exact solo-method or every-child evidence established."},
    ["1:76"]={spell=148392,rule="2019 source identifies historical blockers: ICC both sizes Been Waiting a Long Time for This (pet-class possible but unreliable), Portal Jockey requires targeted healing; Firelands Only the Penitent formerly six; Throne of Thunder Soft Hands formerly multiple; Siege of Orgrimmar Go Long, Criss Cross, Giant Dinosaur vs Mega Snail formerly multiple; Hellfire Don't Fear the Reaper, Get In My Belly, Nearly Indestructible; Legion Fruit of All Evil, Great Soul Great Purpose, Imagined Dragons World Tour, Sky Walker. Glory of the Hero, Cataclysm Raider and Dragon Soul not flagged by that guide, not current proof. Evaluate only live incomplete children and positively verified modern class-specific solo methods; older party sizes are historical warning not permanent exclusion. No current exact solo-method or every-child evidence established."},
    ["1:80"]={spell=171632,rule="Older guide lists no explicit group restriction for this meta, not proof every criterion soloable; check each current child. If every problematic child is already complete, evaluate only outstanding criteria. Actual current child IDs and class-specific evidence required."},
    ["1:81"]={spell=171436,rule="Older guide flags Ashes Ashes, He Shoots He Ores and Would You Give Me a Hand; historical class-specific workaround and group mechanics cannot certify current eligibility. If every problematic child is already complete, evaluate only outstanding criteria. Actual current child IDs and class-specific evidence required."},
    ["1:84"]={spell=186305,rule="2019 source identifies historical blockers: ICC both sizes Been Waiting a Long Time for This (pet-class possible but unreliable), Portal Jockey requires targeted healing; Firelands Only the Penitent formerly six; Throne of Thunder Soft Hands formerly multiple; Siege of Orgrimmar Go Long, Criss Cross, Giant Dinosaur vs Mega Snail formerly multiple; Hellfire Don't Fear the Reaper, Get In My Belly, Nearly Indestructible; Legion Fruit of All Evil, Great Soul Great Purpose, Imagined Dragons World Tour, Sky Walker. Glory of the Hero, Cataclysm Raider and Dragon Soul not flagged by that guide, not current proof. Evaluate only live incomplete children and positively verified modern class-specific solo methods; older party sizes are historical warning not permanent exclusion. No current exact solo-method or every-child evidence established."},
    ["1:88"]={spell=225765,rule="Older guide flags I Got What You Mead and Poor Unfortunate Souls plus class-gated Black Rook Moan (Druid roots/DK Chains of Ice reported). Current solo workarounds not proven. If every problematic child is already complete, evaluate only outstanding criteria. Actual current child IDs and class-specific evidence required."},
    ["1:89"]={spell=193007,rule="2019 source identifies historical blockers: ICC both sizes Been Waiting a Long Time for This (pet-class possible but unreliable), Portal Jockey requires targeted healing; Firelands Only the Penitent formerly six; Throne of Thunder Soft Hands formerly multiple; Siege of Orgrimmar Go Long, Criss Cross, Giant Dinosaur vs Mega Snail formerly multiple; Hellfire Don't Fear the Reaper, Get In My Belly, Nearly Indestructible; Legion Fruit of All Evil, Great Soul Great Purpose, Imagined Dragons World Tour, Sky Walker. Glory of the Hero, Cataclysm Raider and Dragon Soul not flagged by that guide, not current proof. Evaluate only live incomplete children and positively verified modern class-specific solo methods; older party sizes are historical warning not permanent exclusion. No current exact solo-method or every-child evidence established."},
    ["1:93"]={spell=253087,rule="Guide identifies needing another target to separate Shivarra mothers; dated source not proof of modern mechanics. Do not route meta until actual remaining criteria and solo method verified. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=11987},
    ["1:99"]={spell=239049,rule="Obsidian Krolusk: require actual unfinished BFA dungeon child criteria and positive proof of solo mechanics on required difficulty; legacy entry alone insufficient. Suppress unsupported objectives, not all alternative mounts.",achievement=12812},
    ["2:10"]={spell=280729,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:103"]={spell=1261349,rule="TWW and Midnight delve/encounter achievements: actual incomplete children, required tier, story and solo mechanics; no generic delve count substitution, prioritize eligible limited season if confirmed, otherwise normal expansion order.",achievement=61906},
    ["2:108"]={spell=1297404,rule="Let Me Solo Him: Azta'rec 63333 explicitly solo Tier ?? nemesis, separate first-week Fabled achievement. Check actual current season and unlock; event-first only if still available, never route group version.",achievement=63333},
    ["2:109"]={spell=1314715,rule="Loa-Blessed Wayfarer: check successful qualifying Labyrinth of Kindo'jan and recovery via Kinduru before re-running; existing Blizzard hotfix evidence reused, exact live achievement/difficulty eligibility required.",achievement=63715},
    ["2:11"]={spell=280729,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:110"]={spell=41515,rule="At exalted, On Wings of Nether quest sequence gives one free color; claim an eligible uncollected choice before buying remaining colors from Hurlunk NPC 23489 (nominal 200g each). Distinguish quest choice from six independent quest rewards. Use live completion/choice and actual remaining mount identities, account/faction access and gold; no forced purchase before free selection. Existing rep progression retained; exact pre-exalted chain and live merchant still conditional."},
    ["2:111"]={spell=41516,rule="At exalted, On Wings of Nether quest sequence gives one free color; claim an eligible uncollected choice before buying remaining colors from Hurlunk NPC 23489 (nominal 200g each). Distinguish quest choice from six independent quest rewards. Use live completion/choice and actual remaining mount identities, account/faction access and gold; no forced purchase before free selection. Existing rep progression retained; exact pre-exalted chain and live merchant still conditional."},
    ["2:112"]={spell=41513,rule="At exalted, On Wings of Nether quest sequence gives one free color; claim an eligible uncollected choice before buying remaining colors from Hurlunk NPC 23489 (nominal 200g each). Distinguish quest choice from six independent quest rewards. Use live completion/choice and actual remaining mount identities, account/faction access and gold; no forced purchase before free selection. Existing rep progression retained; exact pre-exalted chain and live merchant still conditional."},
    ["2:113"]={spell=41514,rule="At exalted, On Wings of Nether quest sequence gives one free color; claim an eligible uncollected choice before buying remaining colors from Hurlunk NPC 23489 (nominal 200g each). Distinguish quest choice from six independent quest rewards. Use live completion/choice and actual remaining mount identities, account/faction access and gold; no forced purchase before free selection. Existing rep progression retained; exact pre-exalted chain and live merchant still conditional."},
    ["2:114"]={spell=41518,rule="At exalted, On Wings of Nether quest sequence gives one free color; claim an eligible uncollected choice before buying remaining colors from Hurlunk NPC 23489 (nominal 200g each). Distinguish quest choice from six independent quest rewards. Use live completion/choice and actual remaining mount identities, account/faction access and gold; no forced purchase before free selection. Existing rep progression retained; exact pre-exalted chain and live merchant still conditional."},
    ["2:115"]={spell=41517,rule="At exalted, On Wings of Nether quest sequence gives one free color; claim an eligible uncollected choice before buying remaining colors from Hurlunk NPC 23489 (nominal 200g each). Distinguish quest choice from six independent quest rewards. Use live completion/choice and actual remaining mount identities, account/faction access and gold; no forced purchase before free selection. Existing rep progression retained; exact pre-exalted chain and live merchant still conditional."},
    ["2:116"]={spell=41514,rule="At exalted, On Wings of Nether quest sequence gives one free color; claim an eligible uncollected choice before buying remaining colors from Hurlunk NPC 23489 (nominal 200g each). Distinguish quest choice from six independent quest rewards. Use live completion/choice and actual remaining mount identities, account/faction access and gold; no forced purchase before free selection. Existing rep progression retained; exact pre-exalted chain and live merchant still conditional."},
    ["2:117"]={spell=41515,rule="At exalted, On Wings of Nether quest sequence gives one free color; claim an eligible uncollected choice before buying remaining colors from Hurlunk NPC 23489 (nominal 200g each). Distinguish quest choice from six independent quest rewards. Use live completion/choice and actual remaining mount identities, account/faction access and gold; no forced purchase before free selection. Existing rep progression retained; exact pre-exalted chain and live merchant still conditional."},
    ["2:118"]={spell=41513,rule="At exalted, On Wings of Nether quest sequence gives one free color; claim an eligible uncollected choice before buying remaining colors from Hurlunk NPC 23489 (nominal 200g each). Distinguish quest choice from six independent quest rewards. Use live completion/choice and actual remaining mount identities, account/faction access and gold; no forced purchase before free selection. Existing rep progression retained; exact pre-exalted chain and live merchant still conditional."},
    ["2:119"]={spell=41516,rule="At exalted, On Wings of Nether quest sequence gives one free color; claim an eligible uncollected choice before buying remaining colors from Hurlunk NPC 23489 (nominal 200g each). Distinguish quest choice from six independent quest rewards. Use live completion/choice and actual remaining mount identities, account/faction access and gold; no forced purchase before free selection. Existing rep progression retained; exact pre-exalted chain and live merchant still conditional."},
    ["2:12"]={spell=213350,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:120"]={spell=41517,rule="At exalted, On Wings of Nether quest sequence gives one free color; claim an eligible uncollected choice before buying remaining colors from Hurlunk NPC 23489 (nominal 200g each). Distinguish quest choice from six independent quest rewards. Use live completion/choice and actual remaining mount identities, account/faction access and gold; no forced purchase before free selection. Existing rep progression retained; exact pre-exalted chain and live merchant still conditional."},
    ["2:121"]={spell=41518,rule="At exalted, On Wings of Nether quest sequence gives one free color; claim an eligible uncollected choice before buying remaining colors from Hurlunk NPC 23489 (nominal 200g each). Distinguish quest choice from six independent quest rewards. Use live completion/choice and actual remaining mount identities, account/faction access and gold; no forced purchase before free selection. Existing rep progression retained; exact pre-exalted chain and live merchant still conditional."},
    ["2:13"]={spell=213350,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:14"]={spell=127169,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:15"]={spell=127169,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:159"]={spell=97359,rule="Firelands Invasion daily progression: initial 20 Marks of the World Tree for Calling for Reinforcements; two 150-mark branches Druids of the Talon and Shadow Wardens; once both complete three 125-mark vendor unlocks. Track actual 5866 missing criteria, phase and available daily quests. Nominal milestone costs are not guaranteed remaining currency; do not add obsolete prior costs or infer daily income from historical phase-specific yields. Exact current branch quest IDs and waypoints open."},
    ["2:16"]={spell=97501,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:164"]={spell=136163,rule="Landfall: keep Shieldwall and Dominance Offensive as faction-specific paths. Use reputation milestone and current next story quest, not armored vendor purchase; skip completed faction reward identity."},
    ["2:165"]={spell=136164,rule="Landfall: keep Shieldwall and Dominance Offensive as faction-specific paths. Use reputation milestone and current next story quest, not armored vendor purchase; skip completed faction reward identity."},
    ["2:168"]={spell=123992,rule="Choosing the One quest 30138 selects color for Riding the Skies. One reward, then eligible merchant alternatives; use saved final IDs and actual egg choice. At Shado-Pan exalted, short quest chain at Shado-Pan Garrison leads to Surprise Attack! 31277 with predecessor 31266 from existing evidence. No group requirement established; exact intermediate IDs and actual access remain conditional."},
    ["2:169"]={spell=123993,rule="Choosing the One quest 30138 selects color for Riding the Skies. One reward, then eligible merchant alternatives; use saved final IDs and actual egg choice. At Shado-Pan exalted, short quest chain at Shado-Pan Garrison leads to Surprise Attack! 31277 with predecessor 31266 from existing evidence. No group requirement established; exact intermediate IDs and actual access remain conditional."},
    ["2:17"]={spell=97501,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:170"]={spell=113199,rule="Choosing the One quest 30138 selects color for Riding the Skies. One reward, then eligible merchant alternatives; use saved final IDs and actual egg choice. At Shado-Pan exalted, short quest chain at Shado-Pan Garrison leads to Surprise Attack! 31277 with predecessor 31266 from existing evidence. No group requirement established; exact intermediate IDs and actual access remain conditional."},
    ["2:18"]={spell=142478,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:188"]={spell=30174,rule="Draenor Angler unlocks Fishing Shack level 3 blueprint, build own shack; Luring Nat requires 100 Draenor Fishing (older 700 total obsolete candidate), then recruitment chain and assign Nat to shack. Lunker turn-ins grant nominal 350 friendship and 1 Lucky Coin each; Best Friend 42000 and 100 coins vendor cost; buffs and current progress change remaining fish count. Garrison cavedwellers separate mount drops and coin source. Keep only independently attainable fish/summon paths; do not suggest group farm. Exact current quest chain IDs and scope still open."},
    ["2:189"]={spell=64731,rule="Draenor Angler unlocks Fishing Shack level 3 blueprint, build own shack; Luring Nat requires 100 Draenor Fishing (older 700 total obsolete candidate), then recruitment chain and assign Nat to shack. Lunker turn-ins grant nominal 350 friendship and 1 Lucky Coin each; Best Friend 42000 and 100 coins vendor cost; buffs and current progress change remaining fish count. Garrison cavedwellers separate mount drops and coin source. Keep only independently attainable fish/summon paths; do not suggest group farm. Exact current quest chain IDs and scope still open."},
    ["2:19"]={spell=142266,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:190"]={spell=30174,rule="Draenor Angler unlocks Fishing Shack level 3 blueprint, build own shack; Luring Nat requires 100 Draenor Fishing (older 700 total obsolete candidate), then recruitment chain and assign Nat to shack. Lunker turn-ins grant nominal 350 friendship and 1 Lucky Coin each; Best Friend 42000 and 100 coins vendor cost; buffs and current progress change remaining fish count. Garrison cavedwellers separate mount drops and coin source. Keep only independently attainable fish/summon paths; do not suggest group farm. Exact current quest chain IDs and scope still open."},
    ["2:191"]={spell=64731,rule="Draenor Angler unlocks Fishing Shack level 3 blueprint, build own shack; Luring Nat requires 100 Draenor Fishing (older 700 total obsolete candidate), then recruitment chain and assign Nat to shack. Lunker turn-ins grant nominal 350 friendship and 1 Lucky Coin each; Best Friend 42000 and 100 coins vendor cost; buffs and current progress change remaining fish count. Garrison cavedwellers separate mount drops and coin source. Keep only independently attainable fish/summon paths; do not suggest group farm. Exact current quest chain IDs and scope still open."},
    ["2:192"]={spell=127271,rule="Draenor Angler unlocks Fishing Shack level 3 blueprint, build own shack; Luring Nat requires 100 Draenor Fishing (older 700 total obsolete candidate), then recruitment chain and assign Nat to shack. Lunker turn-ins grant nominal 350 friendship and 1 Lucky Coin each; Best Friend 42000 and 100 coins vendor cost; buffs and current progress change remaining fish count. Garrison cavedwellers separate mount drops and coin source. Keep only independently attainable fish/summon paths; do not suggest group farm. Exact current quest chain IDs and scope still open."},
    ["2:193"]={spell=171629,rule="Advanced Husbandry: own level-2 Stables Black Claw of Sethe; Stable Master: own level-3 Stables Garn-Tooth Necklace. For each item, six required Nagrand targets Gorian Beast-Lasher, Moth of Wrath, Thundercall, Ironbore, Karak, Maimclaw crossed with all six training mounts = 36 eligible kills per achievement before prior credits. No Darkwing Roc in achievement matrix. Reuse eligible training kills with claw; at level 3 obtain training whistles independently even after base mounts earned. Verify live criteria, item access and whistle behavior (older guide charge limits may have changed). No assumption every kill credits multiple mounts or both achievement items; no other player's garrison required."},
    ["2:194"]={spell=171629,rule="Advanced Husbandry: own level-2 Stables Black Claw of Sethe; Stable Master: own level-3 Stables Garn-Tooth Necklace. For each item, six required Nagrand targets Gorian Beast-Lasher, Moth of Wrath, Thundercall, Ironbore, Karak, Maimclaw crossed with all six training mounts = 36 eligible kills per achievement before prior credits. No Darkwing Roc in achievement matrix. Reuse eligible training kills with claw; at level 3 obtain training whistles independently even after base mounts earned. Verify live criteria, item access and whistle behavior (older guide charge limits may have changed). No assumption every kill credits multiple mounts or both achievement items; no other player's garrison required."},
    ["2:195"]={spell=171838,rule="Advanced Husbandry: own level-2 Stables Black Claw of Sethe; Stable Master: own level-3 Stables Garn-Tooth Necklace. For each item, six required Nagrand targets Gorian Beast-Lasher, Moth of Wrath, Thundercall, Ironbore, Karak, Maimclaw crossed with all six training mounts = 36 eligible kills per achievement before prior credits. No Darkwing Roc in achievement matrix. Reuse eligible training kills with claw; at level 3 obtain training whistles independently even after base mounts earned. Verify live criteria, item access and whistle behavior (older guide charge limits may have changed). No assumption every kill credits multiple mounts or both achievement items; no other player's garrison required."},
    ["2:196"]={spell=171838,rule="Advanced Husbandry: own level-2 Stables Black Claw of Sethe; Stable Master: own level-3 Stables Garn-Tooth Necklace. For each item, six required Nagrand targets Gorian Beast-Lasher, Moth of Wrath, Thundercall, Ironbore, Karak, Maimclaw crossed with all six training mounts = 36 eligible kills per achievement before prior credits. No Darkwing Roc in achievement matrix. Reuse eligible training kills with claw; at level 3 obtain training whistles independently even after base mounts earned. Verify live criteria, item access and whistle behavior (older guide charge limits may have changed). No assumption every kill credits multiple mounts or both achievement items; no other player's garrison required."},
    ["2:197"]={spell=171637,rule="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."},
    ["2:198"]={spell=171617,rule="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."},
    ["2:199"]={spell=171623,rule="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."},
    ["2:20"]={spell=133023,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:200"]={spell=171638,rule="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."},
    ["2:201"]={spell=171831,rule="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."},
    ["2:202"]={spell=171841,rule="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."},
    ["2:203"]={spell=171637,rule="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."},
    ["2:204"]={spell=171617,rule="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."},
    ["2:205"]={spell=171623,rule="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."},
    ["2:206"]={spell=171638,rule="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."},
    ["2:207"]={spell=171831,rule="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."},
    ["2:208"]={spell=171841,rule="Own Stables and capture animals via supplied lasso. Historical guide lists ordered targets Rakkiri, Great-Tusk, Riplash, Gezz'ran, Bulbapore, Gorian Beast-Lasher, Darkwing Roc, Moth of Wrath, Thundercall, Ironbore, Karak the Great Hunter, Maimclaw. Clefthoof/talbuk all 12, boar last 10, riverbeast last 9, elekk/wolf last 7. Each animal starts separately; use live available quests rather than assume simultaneous unlock or fixed current duration. Group same target visits across active training quests, require correct training mount summoned. Coordinate and intermediate IDs remain open."},
    ["2:21"]={spell=133023,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:22"]={spell=61996,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:221"]={spell=171850,rule="Llothien Prowler: first inspect Torn Invitation ownership, then start/advance Noble Event chain; only if absent route independently feasible Withered Army Training or eligible cache source; no duplicate starter farming while quest active."},
    ["2:222"]={spell=229387,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:224"]={spell=232412,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:225"]={spell=238452,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:228"]={spell=229376,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:229"]={spell=229417,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:23"]={spell=61997,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:230"]={spell=229377,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:231"]={spell=231435,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:232"]={spell=231587,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:233"]={spell=231589,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:234"]={spell=231588,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:235"]={spell=231442,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:236"]={spell=229388,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:237"]={spell=231434,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:238"]={spell=231434,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:239"]={spell=231525,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:24"]={spell=60025,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:240"]={spell=231524,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:241"]={spell=231523,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:242"]={spell=229385,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:243"]={spell=229386,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:244"]={spell=229439,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:245"]={spell=229438,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["2:246"]={spell=359318,rule="Mage Tower permanently available per Blizzard; seven unique encounter types, specialization determines which can be attempted. Track encounter criteria rather than seven clears of same encounter; route only eligible spec, never require a group or Timewalking event.",achievement=15310},
    ["2:247"]={spell=473472,rule="A Farewell to Arms: recurse actual missing BFA children, Normal+ Ny'alotha and other criteria individually require correct difficulty and solo mechanics. Preserve partial/completed progress; no blanket certification of all BFA activities.",achievement=40953},
    ["2:248"]={spell=290328,rule="Draenor: Explorer, Loremaster, Master Treasure Hunter (100 Draenor treasures excluding Tanaan), Securing Draenor and Tanaan Diplomat; inspect live current list due to historic flying changes. BFA Part Two: Part One, exploration of Nazjatar and Mechagon, revered with Rustbolt Resistance and faction-appropriate Nazjatar faction (Waveblade Ankoan or Unshackled). Blizzard historical account-wide confirmation; current flying access not mount reward. Route only missing individual criteria with confirmed solo actions. Exact child asset IDs and locations open."},
    ["2:249"]={spell=279454,rule="Conqueror of Azeroth: both faction-specific metas require War Mode children; check already earned criteria, suppress any outstanding required team/intentional assistance or player-dependent criteria lacking independent method. Do not treat War Mode toggled as completion.",achievement=12605},
    ["2:25"]={spell=175700,rule="Nine distinct children: Azure, Blue, Black, Purple (Violet) Netherwing, Twilight, Bronze, Blazing, Onyxian, Red. Match live criteria/assets to catalog identity before routing. Malygos shared visit, Sartharion separate raid sizes with three drakes alive, Infinite Corruptor timed heroic Culling of Stratholme, Dragon Soul, Onyxia, Netherwing and Wyrmrest. Exact live criterion IDs and collection state still required; do not duplicate ordinary routes or assume two Sartharion sizes independently available in same lockout."},
    ["2:250"]={spell=279454,rule="Conqueror of Azeroth: both faction-specific metas require War Mode children; check already earned criteria, suppress any outstanding required team/intentional assistance or player-dependent criteria lacking independent method. Do not treat War Mode toggled as completion.",achievement=12604},
    ["2:251"]={spell=303767,rule="Honeyback Hivemother: I'm On Island Time meta distinct from bee friendship; recurse actual child criteria and group only positively solo tasks, not island expedition matchmaking."},
    ["2:26"]={spell=223814,rule="Mechanized Lumber Extractor: 300 unique learned toys criterion. No direct mount waypoint; existing toy count from collection achievement. Do not invent missing toy catalog or route; only verified solo acquisition under cap.",achievement=11176},
    ["2:27"]={spell=271646,rule="10.1.5 removed legacy achievement requirements and set account character level threshold to 40. Begin relevant recruitment at Stormwind/Orgrimmar Embassy, use terminal/predecessor IDs from existing evidence; current race and faction eligibility, chain stage and solo encounter must be live verified. No obsolete exalted grinds, no assumption Earthen/Haranir same rules."},
    ["2:28"]={spell=449415,rule="Earthen and Haranir: distinct current recruitment prerequisites, faction/level and live embassy offer, no generic legacy recruitment template. Actual campaign/achievement completion and claim state required.",achievement=40307},
    ["2:29"]={spell=258060,rule="10.1.5 removed legacy achievement requirements and set account character level threshold to 40. Begin relevant recruitment at Stormwind/Orgrimmar Embassy, use terminal/predecessor IDs from existing evidence; current race and faction eligibility, chain stage and solo encounter must be live verified. No obsolete exalted grinds, no assumption Earthen/Haranir same rules."},
    ["2:295"]={spell=305182,rule="Black Serpent: preserve original versus revisited criteria and reward entitlement; verify five-mask and upgrades under actual version, no automatic eight-mask inference. Solo scenario access and current eligible rotation required.",achievement=13994},
    ["2:297"]={spell=316275,rule="Rotfeaster and Corpse Eater require separate Amathet/Aqir phases, actual active phase and rare loot eligibility before travel. Do not infer simultaneous availability from Uldum map or quest IDs."},
    ["2:298"]={spell=316337,rule="Rotfeaster and Corpse Eater require separate Amathet/Aqir phases, actual active phase and rare loot eligibility before travel. Do not infer simultaneous availability from Uldum map or quest IDs."},
    ["2:299"]={spell=316339,rule="Kua'fon historical 29 days including first quest if no missed day; Child of Torcali initial seven-daily phase then further feeding/daily stages, don't reuse Kua'fon timing; Scrapforged Mechaspider historical 12-day Mechagon chain after daily unlock, final Drive It Away Today requires materials including 8 Chain Ignitercoil (full bill not verified); Shadowbarb Drone approximately 30 daily stages with final saddle turn-in, pet battles required. Actual quest availability, prerequisite/pet team, item list and exact stage remain explicit. Do not infer elapsed time from imported progress or automatically repeat completed stages."},
    ["2:30"]={spell=282682,rule="10.1.5 removed legacy achievement requirements and set account character level threshold to 40. Begin relevant recruitment at Stormwind/Orgrimmar Embassy, use terminal/predecessor IDs from existing evidence; current race and faction eligibility, chain stage and solo encounter must be live verified. No obsolete exalted grinds, no assumption Earthen/Haranir same rules."},
    ["2:302"]={spell=316802,rule="Seven separate daily feeds of Gersahl Greens gathered in Uldum, not necessarily consecutive, then reward quest. Requires BFA Uldum phase from Black Empire campaign. Actual daily flag, greens, alpaca spawn and source scope required. Do not assume reset by zone exit or fixed spawn time."},
    ["2:303"]={spell=316723,rule="Warring Clans 57008 is phase candidate, not quest reward. Combine Ha-Li, Ren, Anh-De and Ivory Cloud Serpent only active Mogu assault; lasso interaction distinct from rare kills. Verify actual phase, lockouts and solo prerequisites."},
    ["2:304"]={spell=312751,rule="Warring Clans 57008 is phase candidate, not quest reward. Combine Ha-Li, Ren, Anh-De and Ivory Cloud Serpent only active Mogu assault; lasso interaction distinct from rare kills. Verify actual phase, lockouts and solo prerequisites."},
    ["2:305"]={spell=316722,rule="Warring Clans 57008 is phase candidate, not quest reward. Combine Ha-Li, Ren, Anh-De and Ivory Cloud Serpent only active Mogu assault; lasso interaction distinct from rare kills. Verify actual phase, lockouts and solo prerequisites."},
    ["2:306"]={spell=315014,rule="Warring Clans 57008 is phase candidate, not quest reward. Combine Ha-Li, Ren, Anh-De and Ivory Cloud Serpent only active Mogu assault; lasso interaction distinct from rare kills. Verify actual phase, lockouts and solo prerequisites."},
    ["2:31"]={spell=258022,rule="10.1.5 removed legacy achievement requirements and set account character level threshold to 40. Begin relevant recruitment at Stormwind/Orgrimmar Embassy, use terminal/predecessor IDs from existing evidence; current race and faction eligibility, chain stage and solo encounter must be live verified. No obsolete exalted grinds, no assumption Earthen/Haranir same rules."},
    ["2:315"]={spell=334406,rule="Kyrian Phalynx: Building the Base and A New Age distinct terminal rewards; inspect current covenant chapter/renown before routing."},
    ["2:316"]={spell=334391,rule="Kyrian Phalynx: Building the Base and A New Age distinct terminal rewards; inspect current covenant chapter/renown before routing."},
    ["2:32"]={spell=267274,rule="10.1.5 removed legacy achievement requirements and set account character level threshold to 40. Begin relevant recruitment at Stormwind/Orgrimmar Embassy, use terminal/predecessor IDs from existing evidence; current race and faction eligibility, chain stage and solo encounter must be live verified. No obsolete exalted grinds, no assumption Earthen/Haranir same rules."},
    ["2:33"]={spell=305592,rule="Mechagnome/Vulpera: reuse level 40 recruitment rule from prior reconciliation, faction and current embassy quest eligibility; no obsolete exalted grind."},
    ["2:330"]={spell=332455,rule="Necrolord Tauralus: separate Renown 5/Enemy at the Door and Third Fall of Kel'Thuzad terminal quest. Renown 80 use unlock not acquisition; only route current first incomplete eligible quest."},
    ["2:331"]={spell=332462,rule="Necrolord Tauralus: separate Renown 5/Enemy at the Door and Third Fall of Kel'Thuzad terminal quest. Renown 80 use unlock not acquisition; only route current first incomplete eligible quest."},
    ["2:334"]={spell=336041,rule="Bonesewn Fleshroc: require Abomination Stitching level 5 and live craft access, exact special recipe and actual material deficit; do not assume standard profession skill or generic work order."},
    ["2:335"]={spell=332460,rule="Abominable Stitching: separate build-each-required construct and broader meta; use exact missing constructs and child criteria, avoid re-crafting completed units. No guessed recipe/materials.",achievement=14751},
    ["2:336"]={spell=332467,rule="Abominable Stitching: separate build-each-required construct and broader meta; use exact missing constructs and child criteria, avoid re-crafting completed units. No guessed recipe/materials.",achievement=14752},
    ["2:34"]={spell=258845,rule="10.1.5 removed legacy achievement requirements and set account character level threshold to 40. Begin relevant recruitment at Stormwind/Orgrimmar Embassy, use terminal/predecessor IDs from existing evidence; current race and faction eligibility, chain stage and solo encounter must be live verified. No obsolete exalted grinds, no assumption Earthen/Haranir same rules."},
    ["2:348"]={spell=312759,rule="Night Fae runestags: advance eligible covenant story chapters, not unrelated reputation grind; distinguish already-earned reward from cross-covenant use requirement."},
    ["2:349"]={spell=312761,rule="Night Fae runestags: advance eligible covenant story chapters, not unrelated reputation grind; distinguish already-earned reward from cross-covenant use requirement."},
    ["2:35"]={spell=259202,rule="10.1.5 removed legacy achievement requirements and set account character level threshold to 40. Begin relevant recruitment at Stormwind/Orgrimmar Embassy, use terminal/predecessor IDs from existing evidence; current race and faction eligibility, chain stage and solo encounter must be live verified. No obsolete exalted grinds, no assumption Earthen/Haranir same rules."},
    ["2:36"]={spell=306423,rule="Mechagnome/Vulpera: reuse level 40 recruitment rule from prior reconciliation, faction and current embassy quest eligibility; no obsolete exalted grind."},
    ["2:366"]={spell=332932,rule="Venthyr gargons: two distinct terminal story rewards, same covenant chain where overlap proven; check actual campaign/renown and character access."},
    ["2:367"]={spell=312754,rule="Venthyr gargons: two distinct terminal story rewards, same covenant chain where overlap proven; check actual campaign/renown and character access."},
    ["2:37"]={spell=263707,rule="10.1.5 removed legacy achievement requirements and set account character level threshold to 40. Begin relevant recruitment at Stormwind/Orgrimmar Embassy, use terminal/predecessor IDs from existing evidence; current race and faction eligibility, chain stage and solo encounter must be live verified. No obsolete exalted grinds, no assumption Earthen/Haranir same rules."},
    ["2:384"]={spell=440444,rule="20501 includes Walking in Maw-mphis and Better to Be Lucky Than Dead 14744; four-player rune activation for Herald rares supported by wiki and recent guide. PTR comment claims solo Herald kills, but does not establish solo activation. Block incomplete required group summon unless current positive evidence of solo activation or eligible already-spawned rare access establishes independently repeatable route. Completed child progress remains valid. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=20501},
    ["2:385"]={spell=339956,rule="Mawsworn Charger: flawless runs on layer 12 of all six wings; Soulshredder: flawless runs on layer 16 of all six wings; Corridor Creeper: Twisting Corridors layer 8, Blizzard identifies Signs of the Lion from Bolvar in Oribos as original access quest; Ebonclaw: Jailer's Gauntlet layer 4. Keep separate mode/layer requirements; no unsupported assumption that higher-layer clears automatically credit lower ones. Use live unlock and actual criterion progress, route only missing feasible solo wing/layer; check legacy access and scoring before recommending.",achievement=15089},
    ["2:386"]={spell=363297,rule="Mawsworn Charger: flawless runs on layer 12 of all six wings; Soulshredder: flawless runs on layer 16 of all six wings; Corridor Creeper: Twisting Corridors layer 8, Blizzard identifies Signs of the Lion from Bolvar in Oribos as original access quest; Ebonclaw: Jailer's Gauntlet layer 4. Keep separate mode/layer requirements; no unsupported assumption that higher-layer clears automatically credit lower ones. Use live unlock and actual criterion progress, route only missing feasible solo wing/layer; check legacy access and scoring before recommending.",achievement=15322},
    ["2:387"]={spell=363136,rule="Mawsworn Charger: flawless runs on layer 12 of all six wings; Soulshredder: flawless runs on layer 16 of all six wings; Corridor Creeper: Twisting Corridors layer 8, Blizzard identifies Signs of the Lion from Bolvar in Oribos as original access quest; Ebonclaw: Jailer's Gauntlet layer 4. Keep separate mode/layer requirements; no unsupported assumption that higher-layer clears automatically credit lower ones. Use live unlock and actual criterion progress, route only missing feasible solo wing/layer; check legacy access and scoring before recommending.",achievement=15254},
    ["2:388"]={spell=344578,rule="Mawsworn Charger: flawless runs on layer 12 of all six wings; Soulshredder: flawless runs on layer 16 of all six wings; Corridor Creeper: Twisting Corridors layer 8, Blizzard identifies Signs of the Lion from Bolvar in Oribos as original access quest; Ebonclaw: Jailer's Gauntlet layer 4. Keep separate mode/layer requirements; no unsupported assumption that higher-layer clears automatically credit lower ones. Use live unlock and actual criterion progress, route only missing feasible solo wing/layer; check legacy access and scoring before recommending.",achievement=14570},
    ["2:390"]={spell=385260,rule="Centaur of Attention, Closing Time, Army of the Fed, Flight Club, Wake Me Up and Across the Isles are overlapping zone/activity achievements. Use actual live missing child criteria, event availability and independently achievable contribution requirements; no duplicated objectives or presumption public event threshold is soloable. Link eligible shared progress with A World Awoken.",achievement=19479},
    ["2:391"]={spell=374032,rule="Confirm scouting Ottuk renown 25, war renown 30; each free choice distinct. Scouting remaining vendor nominal 750 Dragon Isles Supplies, 2 Aquatic Maw, 2 Mastodon Tusk; war remaining nominal 1000 supplies, 5 each per existing saved cost evidence (live check). Skitterfly Riding at renown 25 gives one free choice. Quest progress, actual offers, currency and prerequisites evaluated before cost; no duplicate free rewards."},
    ["2:392"]={spell=374034,rule="Confirm scouting Ottuk renown 25, war renown 30; each free choice distinct. Scouting remaining vendor nominal 750 Dragon Isles Supplies, 2 Aquatic Maw, 2 Mastodon Tusk; war remaining nominal 1000 supplies, 5 each per existing saved cost evidence (live check). Skitterfly Riding at renown 25 gives one free choice. Quest progress, actual offers, currency and prerequisites evaluated before cost; no duplicate free rewards."},
    ["2:396"]={spell=351408,rule="Centaur of Attention, Closing Time, Army of the Fed, Flight Club, Wake Me Up and Across the Isles are overlapping zone/activity achievements. Use actual live missing child criteria, event availability and independently achievable contribution requirements; no duplicated objectives or presumption public event threshold is soloable. Link eligible shared progress with A World Awoken.",achievement=19481},
    ["2:397"]={spell=374196,rule="Plainswalker Bearer: verify eligible first Grand Hunt spoils, actual reset scope and available hunt stage before recommending; independent completion/contribution must be proven, no assuming all public hunt stages solo or alt-farmable."},
    ["2:398"]={spell=374172,rule="Centaur of Attention, Closing Time, Army of the Fed, Flight Club, Wake Me Up and Across the Isles are overlapping zone/activity achievements. Use actual live missing child criteria, event availability and independently achievable contribution requirements; no duplicated objectives or presumption public event threshold is soloable. Link eligible shared progress with A World Awoken.",achievement=19482},
    ["2:399"]={spell=376875,rule="Confirm scouting Ottuk renown 25, war renown 30; each free choice distinct. Scouting remaining vendor nominal 750 Dragon Isles Supplies, 2 Aquatic Maw, 2 Mastodon Tusk; war remaining nominal 1000 supplies, 5 each per existing saved cost evidence (live check). Skitterfly Riding at renown 25 gives one free choice. Quest progress, actual offers, currency and prerequisites evaluated before cost; no duplicate free rewards."},
    ["2:400"]={spell=376880,rule="Confirm scouting Ottuk renown 25, war renown 30; each free choice distinct. Scouting remaining vendor nominal 750 Dragon Isles Supplies, 2 Aquatic Maw, 2 Mastodon Tusk; war remaining nominal 1000 supplies, 5 each per existing saved cost evidence (live check). Skitterfly Riding at renown 25 gives one free choice. Quest progress, actual offers, currency and prerequisites evaluated before cost; no duplicate free rewards."},
    ["2:401"]={spell=376910,rule="Confirm scouting Ottuk renown 25, war renown 30; each free choice distinct. Scouting remaining vendor nominal 750 Dragon Isles Supplies, 2 Aquatic Maw, 2 Mastodon Tusk; war remaining nominal 1000 supplies, 5 each per existing saved cost evidence (live check). Skitterfly Riding at renown 25 gives one free choice. Quest progress, actual offers, currency and prerequisites evaluated before cost; no duplicate free rewards."},
    ["2:402"]={spell=376913,rule="Confirm scouting Ottuk renown 25, war renown 30; each free choice distinct. Scouting remaining vendor nominal 750 Dragon Isles Supplies, 2 Aquatic Maw, 2 Mastodon Tusk; war remaining nominal 1000 supplies, 5 each per existing saved cost evidence (live check). Skitterfly Riding at renown 25 gives one free choice. Quest progress, actual offers, currency and prerequisites evaluated before cost; no duplicate free rewards."},
    ["2:407"]={spell=376898,rule="Centaur of Attention, Closing Time, Army of the Fed, Flight Club, Wake Me Up and Across the Isles are overlapping zone/activity achievements. Use actual live missing child criteria, event availability and independently achievable contribution requirements; no duplicated objectives or presumption public event threshold is soloable. Link eligible shared progress with A World Awoken.",achievement=19483},
    ["2:409"]={spell=408313,rule="Big Slick: use actual Glimmerogg Racer friendship and Briggul available daily/eligible bonus turn-ins. Do not guess days remaining or farm unnecessary pet items; shared Zaralek objectives only where verified."},
    ["2:421"]={spell=424607,rule="19458 expansion meta; Oct 2026 updated guide includes solo Obsidian Key farming alternative, while other sources report group-dependent world event progression. Community Feast participation is not inherently a group requirement; do not schedule unsupported event thresholds or dungeon criteria. Evaluate each outstanding child; preserve independently rewarding mount routes. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=19458},
    ["2:422"]={spell=373967,rule="Centaur of Attention, Closing Time, Army of the Fed, Flight Club, Wake Me Up and Across the Isles are overlapping zone/activity achievements. Use actual live missing child criteria, event availability and independently achievable contribution requirements; no duplicated objectives or presumption public event threshold is soloable. Link eligible shared progress with A World Awoken.",achievement=19486},
    ["2:425"]={spell=374097,rule="Into the Storm and Que Zara(lek), Zara(lek): use live incomplete children and available independently achievable objectives, not generic elemental storms or Zaralek events. Combine with broader expansion meta; block unproven encounter/group requirements.",achievement=16492},
    ["2:427"]={spell=1262886,rule="61451 requires all bosses in Nerub-ar Palace, Liberation of Undermine and Manaforge Omega on any qualifying difficulty. If outstanding, defer nonlegacy raid work; already complete permits review of other remaining solo criteria. No queue recommendation. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review.",achievement=61451},
    ["2:428"]={spell=448934,rule="TWW and Midnight delve/encounter achievements: actual incomplete children, required tier, story and solo mechanics; no generic delve count substitution, prioritize eligible limited season if confirmed, otherwise normal expansion order.",achievement=41201},
    ["2:429"]={spell=1218314,rule="Mastering the Visions: both Revisited cities full clear with eight masks. Check exact mask unlocks and current rotation, then unfinished eligible city only; no original-version or five-mask substitution.",achievement=41966},
    ["2:43"]={spell=179245,rule="Heirloom Hoarder 9909 requires 35 distinct learned heirlooms, not 35 owned bag items or upgrades. Both faction chauffeur appearances use shared reward; check existing achievement, mail entitlement and collection. Buy independently obtainable missing heirlooms only with actual cumulative gold cost under cap; no independent mount destination."},
    ["2:430"]={spell=305182,rule="Black Serpent: preserve original versus revisited criteria and reward entitlement; verify five-mask and upgrades under actual version, no automatic eight-mask inference. Solo scenario access and current eligible rotation required.",achievement=41929},
    ["2:433"]={spell=428068,rule="Voidfire Deathcycle: require Revisited Visions access, masked bike/Haymar unlock, actual missing parts and recipes, and current city rotation. Only independently obtainable parts/crafts or purchases within combined cost cap; no work-order assumption."},
    ["2:44"]={spell=179244,rule="Heirloom Hoarder 9909 requires 35 distinct learned heirlooms, not 35 owned bag items or upgrades. Both faction chauffeur appearances use shared reward; check existing achievement, mail entitlement and collection. Buy independently obtainable missing heirlooms only with actual cumulative gold cost under cap; no independent mount destination."},
    ["2:447"]={spell=1261338,rule="Preyseeker's Nightmare: preserve unresolved Season 1 versus ongoing achievement availability; no active route absent positive current eligibility/reissue proof, no permanent removal based on one conflict."},
    ["2:45"]={spell=370620,rule="Dark Iron heritage and Blood Elf heritage follow-up routes: verify current race, level, applicable heritage/reputation and class-specific quest offer. Blood Knight and other Blood Elf branches are alternatives, not mandatory combined prerequisites; never apply stale level thresholds without current evidence."},
    ["2:46"]={spell=370620,rule="Dark Iron heritage and Blood Elf heritage follow-up routes: verify current race, level, applicable heritage/reputation and class-specific quest offer. Blood Knight and other Blood Elf branches are alternatives, not mandatory combined prerequisites; never apply stale level thresholds without current evidence."},
    ["2:47"]={spell=369666,rule="Dark Iron heritage and Blood Elf heritage follow-up routes: verify current race, level, applicable heritage/reputation and class-specific quest offer. Blood Knight and other Blood Elf branches are alternatives, not mandatory combined prerequisites; never apply stale level thresholds without current evidence."},
    ["2:5"]={spell=280730,rule="Pandaren Ambassador requires listed launch reputations exalted; exact live faction criterion set and character/account applicability remain mandatory. Pureheart 100 exalted uses live criterion not summed character standing. Reuse indexed faction paths; no separate achievement waypoint. Timewalking bonus only if actual active event and applicable eligible activities; do not require group farming. No fabricated rate or complete criteria count."},
    ["2:6"]={spell=1276650,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:61"]={spell=84751,rule="Reuse saved source paths: Nether-Warped Egg actual seven-day incubation, Sea Turtle eligible fishing pools and garrison alternate, Pond Nettle Argus fel lava, archaeology projects and rotating Spirit of Eche'ro 600 fragments. Verify actual source, quest availability, skill/project eligibility and present inventory/progress. No probability or duration invented, no new static evidence claimed. Exact archaeology project selection and current event rotation still open."},
    ["2:62"]={spell=44153,rule="Reuse previous detailed bills for Flying Machine/Turbo-Charged, Sky Golem, Crowd Pummeler, Pandaria panthers and Vial of the Sands without re-research. Before route, resolve recipe identity/learned status and actual schematic, use existing ingredients, check craft cooldown and cumulative gold expenditure including dependencies, finished mount market price, and any soulbound material source. Sky Golem 30 daily components is time gate not active effort; Jeweled Onyx uses physical panthers not learned mounts. If current schematic differs, block pending reconciliation. No asserted new static ingredients or universal eligibility."},
    ["2:63"]={spell=44151,rule="Reuse previous detailed bills for Flying Machine/Turbo-Charged, Sky Golem, Crowd Pummeler, Pandaria panthers and Vial of the Sands without re-research. Before route, resolve recipe identity/learned status and actual schematic, use existing ingredients, check craft cooldown and cumulative gold expenditure including dependencies, finished mount market price, and any soulbound material source. Sky Golem 30 daily components is time gate not active effort; Jeweled Onyx uses physical panthers not learned mounts. If current schematic differs, block pending reconciliation. No asserted new static ingredients or universal eligibility."},
    ["2:64"]={spell=55531,rule="Shared recipe bill: 12 Titansteel Bars, 40 Handfuls of Cobalt Bolts, 2 Arctic Fur, 1 Salvaged Iron Golem Parts, 8 Goblin-Machined Pistons, 1 Elementium-Plated Exhaust Pipe. Exact schematic/faction reputation as existing evidence. Actual vendor component prices and finished mount AH comparison, skill and faction counterpart collection require live checks; avoid crafting both unnecessarily."},
    ["2:65"]={spell=60424,rule="Shared recipe bill: 12 Titansteel Bars, 40 Handfuls of Cobalt Bolts, 2 Arctic Fur, 1 Salvaged Iron Golem Parts, 8 Goblin-Machined Pistons, 1 Elementium-Plated Exhaust Pipe. Exact schematic/faction reputation as existing evidence. Actual vendor component prices and finished mount AH comparison, skill and faction counterpart collection require live checks; avoid crafting both unnecessarily."},
    ["2:66"]={spell=64731,rule="Reuse saved source paths: Nether-Warped Egg actual seven-day incubation, Sea Turtle eligible fishing pools and garrison alternate, Pond Nettle Argus fel lava, archaeology projects and rotating Spirit of Eche'ro 600 fragments. Verify actual source, quest availability, skill/project eligibility and present inventory/progress. No probability or duration invented, no new static evidence claimed. Exact archaeology project selection and current event rotation still open."},
    ["2:67"]={spell=61451,rule="Retail Flying Carpet spell 60969: 6 Bolt of Imbued Frostweave, 4 Iceweb Spider Silk, 4 Green Dye, 5 Heavy Silken Thread (do not use original Classic recipe). Magnificent spell 60971: 12 Bolt of Imbued Frostweave, 4 Monarch Topaz, 4 Red Dye, 2 Yellow Dye, 4 Iceweb Spider Silk. Frosty spell 75597: one each Moonshroud, Spellweave, Ebonweave, 4 Frozen Orbs. Creeping spell 168850: 100 Hexweave Cloth, 20 Sorcerous Air. Pattern price and crafting cost separate. Current recipe skill and use restrictions still require live check; exact alternate material cooldown/availability not assumed."},
    ["2:68"]={spell=75596,rule="Retail Flying Carpet spell 60969: 6 Bolt of Imbued Frostweave, 4 Iceweb Spider Silk, 4 Green Dye, 5 Heavy Silken Thread (do not use original Classic recipe). Magnificent spell 60971: 12 Bolt of Imbued Frostweave, 4 Monarch Topaz, 4 Red Dye, 2 Yellow Dye, 4 Iceweb Spider Silk. Frosty spell 75597: one each Moonshroud, Spellweave, Ebonweave, 4 Frozen Orbs. Creeping spell 168850: 100 Hexweave Cloth, 20 Sorcerous Air. Pattern price and crafting cost separate. Current recipe skill and use restrictions still require live check; exact alternate material cooldown/availability not assumed."},
    ["2:69"]={spell=61309,rule="Retail Flying Carpet spell 60969: 6 Bolt of Imbued Frostweave, 4 Iceweb Spider Silk, 4 Green Dye, 5 Heavy Silken Thread (do not use original Classic recipe). Magnificent spell 60971: 12 Bolt of Imbued Frostweave, 4 Monarch Topaz, 4 Red Dye, 2 Yellow Dye, 4 Iceweb Spider Silk. Frosty spell 75597: one each Moonshroud, Spellweave, Ebonweave, 4 Frozen Orbs. Creeping spell 168850: 100 Hexweave Cloth, 20 Sorcerous Air. Pattern price and crafting cost separate. Current recipe skill and use restrictions still require live check; exact alternate material cooldown/availability not assumed."},
    ["2:7"]={spell=1276650,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:70"]={spell=93326,rule="Reuse previous detailed bills for Flying Machine/Turbo-Charged, Sky Golem, Crowd Pummeler, Pandaria panthers and Vial of the Sands without re-research. Before route, resolve recipe identity/learned status and actual schematic, use existing ingredients, check craft cooldown and cumulative gold expenditure including dependencies, finished mount market price, and any soulbound material source. Sky Golem 30 daily components is time gate not active effort; Jeweled Onyx uses physical panthers not learned mounts. If current schematic differs, block pending reconciliation. No asserted new static ingredients or universal eligibility."},
    ["2:71"]={spell=92155,rule="Reuse saved source paths: Nether-Warped Egg actual seven-day incubation, Sea Turtle eligible fishing pools and garrison alternate, Pond Nettle Argus fel lava, archaeology projects and rotating Spirit of Eche'ro 600 fragments. Verify actual source, quest availability, skill/project eligibility and present inventory/progress. No probability or duration invented, no new static evidence claimed. Exact archaeology project selection and current event rotation still open."},
    ["2:72"]={spell=64731,rule="Reuse saved source paths: Nether-Warped Egg actual seven-day incubation, Sea Turtle eligible fishing pools and garrison alternate, Pond Nettle Argus fel lava, archaeology projects and rotating Spirit of Eche'ro 600 fragments. Verify actual source, quest availability, skill/project eligibility and present inventory/progress. No probability or duration invented, no new static evidence claimed. Exact archaeology project selection and current event rotation still open."},
    ["2:73"]={spell=126508,rule="Goblin Depleted-Kyparium Rocket: 12 Living Steel, 200 Kyparite, 3 Orb of Mystery, 12 High-Explosive Gunpowder, 12 Spirit of Harmony, 20 Ghost Iron Bolts. Gnomish Geosynchronous: 12 Living Steel, 12 Trillium Bars, 12 Spirit of Harmony, 20 Ghost Iron Bolts, 3 Orb of Mystery. Pandaria Engineering 75 specialization prerequisite for crafting, not proof buyer needs profession. Goblin bill corroborated by PTR and existing recipe source; validate current live schematic. Actual cost cap/market comparison and craft eligibility required."},
    ["2:74"]={spell=126507,rule="Goblin Depleted-Kyparium Rocket: 12 Living Steel, 200 Kyparite, 3 Orb of Mystery, 12 High-Explosive Gunpowder, 12 Spirit of Harmony, 20 Ghost Iron Bolts. Gnomish Geosynchronous: 12 Living Steel, 12 Trillium Bars, 12 Spirit of Harmony, 20 Ghost Iron Bolts, 3 Orb of Mystery. Pandaria Engineering 75 specialization prerequisite for crafting, not proof buyer needs profession. Goblin bill corroborated by PTR and existing recipe source; validate current live schematic. Actual cost cap/market comparison and craft eligibility required."},
    ["2:75"]={spell=134359,rule="Reuse previous detailed bills for Flying Machine/Turbo-Charged, Sky Golem, Crowd Pummeler, Pandaria panthers and Vial of the Sands without re-research. Before route, resolve recipe identity/learned status and actual schematic, use existing ingredients, check craft cooldown and cumulative gold expenditure including dependencies, finished mount market price, and any soulbound material source. Sky Golem 30 daily components is time gate not active effort; Jeweled Onyx uses physical panthers not learned mounts. If current schematic differs, block pending reconciliation. No asserted new static ingredients or universal eligibility."},
    ["2:76"]={spell=64731,rule="Reuse saved source paths: Nether-Warped Egg actual seven-day incubation, Sea Turtle eligible fishing pools and garrison alternate, Pond Nettle Argus fel lava, archaeology projects and rotating Spirit of Eche'ro 600 fragments. Verify actual source, quest availability, skill/project eligibility and present inventory/progress. No probability or duration invented, no new static evidence claimed. Exact archaeology project selection and current event rotation still open."},
    ["2:77"]={spell=121837,rule="Reuse previous detailed bills for Flying Machine/Turbo-Charged, Sky Golem, Crowd Pummeler, Pandaria panthers and Vial of the Sands without re-research. Before route, resolve recipe identity/learned status and actual schematic, use existing ingredients, check craft cooldown and cumulative gold expenditure including dependencies, finished mount market price, and any soulbound material source. Sky Golem 30 daily components is time gate not active effort; Jeweled Onyx uses physical panthers not learned mounts. If current schematic differs, block pending reconciliation. No asserted new static ingredients or universal eligibility."},
    ["2:78"]={spell=120043,rule="Reuse previous detailed bills for Flying Machine/Turbo-Charged, Sky Golem, Crowd Pummeler, Pandaria panthers and Vial of the Sands without re-research. Before route, resolve recipe identity/learned status and actual schematic, use existing ingredients, check craft cooldown and cumulative gold expenditure including dependencies, finished mount market price, and any soulbound material source. Sky Golem 30 daily components is time gate not active effort; Jeweled Onyx uses physical panthers not learned mounts. If current schematic differs, block pending reconciliation. No asserted new static ingredients or universal eligibility."},
    ["2:79"]={spell=121838,rule="Reuse previous detailed bills for Flying Machine/Turbo-Charged, Sky Golem, Crowd Pummeler, Pandaria panthers and Vial of the Sands without re-research. Before route, resolve recipe identity/learned status and actual schematic, use existing ingredients, check craft cooldown and cumulative gold expenditure including dependencies, finished mount market price, and any soulbound material source. Sky Golem 30 daily components is time gate not active effort; Jeweled Onyx uses physical panthers not learned mounts. If current schematic differs, block pending reconciliation. No asserted new static ingredients or universal eligibility."},
    ["2:8"]={spell=376912,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:80"]={spell=121836,rule="Reuse previous detailed bills for Flying Machine/Turbo-Charged, Sky Golem, Crowd Pummeler, Pandaria panthers and Vial of the Sands without re-research. Before route, resolve recipe identity/learned status and actual schematic, use existing ingredients, check craft cooldown and cumulative gold expenditure including dependencies, finished mount market price, and any soulbound material source. Sky Golem 30 daily components is time gate not active effort; Jeweled Onyx uses physical panthers not learned mounts. If current schematic differs, block pending reconciliation. No asserted new static ingredients or universal eligibility."},
    ["2:81"]={spell=121839,rule="Reuse previous detailed bills for Flying Machine/Turbo-Charged, Sky Golem, Crowd Pummeler, Pandaria panthers and Vial of the Sands without re-research. Before route, resolve recipe identity/learned status and actual schematic, use existing ingredients, check craft cooldown and cumulative gold expenditure including dependencies, finished mount market price, and any soulbound material source. Sky Golem 30 daily components is time gate not active effort; Jeweled Onyx uses physical panthers not learned mounts. If current schematic differs, block pending reconciliation. No asserted new static ingredients or universal eligibility."},
    ["2:82"]={spell=171844,rule="Dustmane: Draenor Leatherworking 100, 100 Burnished Leather, 20 Sorcerous Air, pattern nominal five Secret of Draenor Leatherworking. Elderhorn: Legion Leatherworking 100, 50 Stonehide Leather, 25 Blood of Sargeras, 10 Felhide. Void-Corrupted Lynx: own BoP Broken Lynx Leash from Ritual Sites, recipe from chests/rare spoils; Midnight Leatherworking 90, at least 40 Mote of Primal Energy. Remaining full Lynx reagent quantities and quality not verified; work order may be needed for non-leatherworker, which is not independent solo farming unless user already has a legitimate self-craft route or directly obtainable market alternative. Do not route required external assistance or presume max renown required for every leash drop (sources disagree). Live skill, use, recipe and gold cap checks."},
    ["2:83"]={spell=169952,rule="Retail Flying Carpet spell 60969: 6 Bolt of Imbued Frostweave, 4 Iceweb Spider Silk, 4 Green Dye, 5 Heavy Silken Thread (do not use original Classic recipe). Magnificent spell 60971: 12 Bolt of Imbued Frostweave, 4 Monarch Topaz, 4 Red Dye, 2 Yellow Dye, 4 Iceweb Spider Silk. Frosty spell 75597: one each Moonshroud, Spellweave, Ebonweave, 4 Frozen Orbs. Creeping spell 168850: 100 Hexweave Cloth, 20 Sorcerous Air. Pattern price and crafting cost separate. Current recipe skill and use restrictions still require live check; exact alternate material cooldown/availability not assumed."},
    ["2:84"]={spell=213209,rule="Plans Fel Core Hound Harness item 137687 drops from Tichondrius in Nighthold. Legion Blacksmithing 100 candidate; craft spell 213916: 100 Demonsteel Bars, 50 Blood of Sargeras, 10 Infernal Brimstone, 10 Felhide. Verify learned recipe, access/loot on legacy raid and actual cost; alternative finished mount purchase if affordable."},
    ["2:85"]={spell=253711,rule="Reuse saved source paths: Nether-Warped Egg actual seven-day incubation, Sea Turtle eligible fishing pools and garrison alternate, Pond Nettle Argus fel lava, archaeology projects and rotating Spirit of Eche'ro 600 fragments. Verify actual source, quest availability, skill/project eligibility and present inventory/progress. No probability or duration invented, no new static evidence claimed. Exact archaeology project selection and current event rotation still open."},
    ["2:86"]={spell=213339,rule="Dustmane: Draenor Leatherworking 100, 100 Burnished Leather, 20 Sorcerous Air, pattern nominal five Secret of Draenor Leatherworking. Elderhorn: Legion Leatherworking 100, 50 Stonehide Leather, 25 Blood of Sargeras, 10 Felhide. Void-Corrupted Lynx: own BoP Broken Lynx Leash from Ritual Sites, recipe from chests/rare spoils; Midnight Leatherworking 90, at least 40 Mote of Primal Energy. Remaining full Lynx reagent quantities and quality not verified; work order may be needed for non-leatherworker, which is not independent solo farming unless user already has a legitimate self-craft route or directly obtainable market alternative. Do not route required external assistance or presume max renown required for every leash drop (sources disagree). Live skill, use, recipe and gold cap checks."},
    ["2:87"]={spell=256123,rule="Xiwyllag ATV: subtract owned engine/chassis separately; buy missing components only if combined acquisition expense fits cap; never require both professions on one character or assume a work order is solo. Verify actual craft unlock and complete recipe for self-craft."},
    ["2:88"]={spell=261437,rule="BFA Engineering 150 candidate; 50 Platinum Ore, 100 Storm Silver Ore, 20 Expulsom, 20 Azerite Forged Protection Plating, 20 Blast-Fired Electric Servomotor, 20 Crush Resistant Stabilizer, 1 Barely Stable Azerite Reactor, 1 Mecha-Mogul Mk1 Remote Activation Device. Exact recipe and component source gates (including profession-specific eligibility), current solo dungeon mechanics and live cost remain unverified. Do not treat recipe bill as already obtained."},
    ["2:89"]={spell=278803,rule="Great Sea Ray: route eligible ocean fishing only, stop on learned mount or obtained item; no per-cast probability or daily lockout inferred."},
    ["2:9"]={spell=376912,rule="Source confirms thresholds 50,100,150,200,250,300,350,400,500,600 usable mounts on one character. Existing exact achievement IDs retained; read live criterion quantity/completion on eligible character. These are passive milestone rewards, not destinations or additional independent farm attempts. Rank ordinary eligible acquisition paths normally; suppress collected rewards and use actual collection after milestone completion. No separate ETA or extra waypoint. This is a reconciliation of already researched thresholds, not new mount research."},
    ["2:90"]={spell=448186,rule="Reuse previous detailed bills for Flying Machine/Turbo-Charged, Sky Golem, Crowd Pummeler, Pandaria panthers and Vial of the Sands without re-research. Before route, resolve recipe identity/learned status and actual schematic, use existing ingredients, check craft cooldown and cumulative gold expenditure including dependencies, finished mount market price, and any soulbound material source. Sky Golem 30 daily components is time gate not active effort; Jeweled Onyx uses physical panthers not learned mounts. If current schematic differs, block pending reconciliation. No asserted new static ingredients or universal eligibility."},
    ["2:91"]={spell=1218317,rule="Khaz Algar Jewelcrafting 30; recipe from Big Keech in Orgrimmar Vision (72.4,34.9) with at least one mask and Jewelcrafting. Bill: 1 Void-Bound Orb of Mystery, 1 Unusual Gems, 20 Shadow Infused Onyx, 4 Black Blood Infused Bars. Recipe soulbound, component drops Warbound reported. Require own solo vision progression and precise remaining item source/loot scopes, actual crafting/work-order access and total gold cost. No repeat of already-owned items."},
    ["2:92"]={spell=3363,rule="Reuse saved source paths: Nether-Warped Egg actual seven-day incubation, Sea Turtle eligible fishing pools and garrison alternate, Pond Nettle Argus fel lava, archaeology projects and rotating Spirit of Eche'ro 600 fragments. Verify actual source, quest availability, skill/project eligibility and present inventory/progress. No probability or duration invented, no new static evidence claimed. Exact archaeology project selection and current event rotation still open."},
    ["2:93"]={spell=1287359,rule="Dustmane: Draenor Leatherworking 100, 100 Burnished Leather, 20 Sorcerous Air, pattern nominal five Secret of Draenor Leatherworking. Elderhorn: Legion Leatherworking 100, 50 Stonehide Leather, 25 Blood of Sargeras, 10 Felhide. Void-Corrupted Lynx: own BoP Broken Lynx Leash from Ritual Sites, recipe from chests/rare spoils; Midnight Leatherworking 90, at least 40 Mote of Primal Energy. Remaining full Lynx reagent quantities and quality not verified; work order may be needed for non-leatherworker, which is not independent solo farming unless user already has a legitimate self-craft route or directly obtainable market alternative. Do not route required external assistance or presume max renown required for every leash drop (sources disagree). Live skill, use, recipe and gold cap checks."},
    ["2:94"]={spell=452779,rule="TWW and Midnight delve/encounter achievements: actual incomplete children, required tier, story and solo mechanics; no generic delve count substitution, prioritize eligible limited season if confirmed, otherwise normal expansion order.",achievement=40438},
    ["2:96"]={spell=446052,rule="Delver's Dirigible: check actual Ship It! offer, Restored Coffer Key and eligible Bountiful Delve completion/access after expansion transition; do not schedule keys or delve if reward already earned."},
    ["3:164"]={spell=60024,rule="Reuse verified event reconciliation for Turbulent Timeways IV voucher and Violet Proto-Drake. Voucher already earned claim or legitimate rotating vendor only; no scaled dungeon farm; one voucher gives one mount. Holiday meta only actual missing active, solo-feasible criteria; group criteria must be earned or proven solo. No new completion claim or source research."},
    ["3:197"]={spell=432455,rule="Noble Flying Carpet: reuse exact prior event cohort; distinguish alternate quest references and same basket reward, event-first only active and independently feasible Daetan combat, actual first attempt account/character scope unresolved. Do not double-count same reward attempt."},
    ["3:198"]={spell=432455,rule="Noble Flying Carpet: reuse exact prior event cohort; distinguish alternate quest references and same basket reward, event-first only active and independently feasible Daetan combat, actual first attempt account/character scope unresolved. Do not double-count same reward attempt."},
    ["3:206"]={spell=1261668,rule="Reuse verified event reconciliation for Turbulent Timeways IV voucher and Violet Proto-Drake. Voucher already earned claim or legitimate rotating vendor only; no scaled dungeon farm; one voucher gives one mount. Holiday meta only actual missing active, solo-feasible criteria; group criteria must be earned or proven solo. No new completion claim or source research."},
    ["3:207"]={spell=1261671,rule="Reuse verified event reconciliation for Turbulent Timeways IV voucher and Violet Proto-Drake. Voucher already earned claim or legitimate rotating vendor only; no scaled dungeon farm; one voucher gives one mount. Holiday meta only actual missing active, solo-feasible criteria; group criteria must be earned or proven solo. No new completion claim or source research."},
    ["3:208"]={spell=1261677,rule="Reuse verified event reconciliation for Turbulent Timeways IV voucher and Violet Proto-Drake. Voucher already earned claim or legitimate rotating vendor only; no scaled dungeon farm; one voucher gives one mount. Holiday meta only actual missing active, solo-feasible criteria; group criteria must be earned or proven solo. No new completion claim or source research."},
    ["3:209"]={spell=1261681,rule="Reuse verified event reconciliation for Turbulent Timeways IV voucher and Violet Proto-Drake. Voucher already earned claim or legitimate rotating vendor only; no scaled dungeon farm; one voucher gives one mount. Holiday meta only actual missing active, solo-feasible criteria; group criteria must be earned or proven solo. No new completion claim or source research."},
    ["3:271"]={spell=463133,rule="Coldflame Tempest: use existing eight-child anniversary evidence, live event availability and actual unfinished criteria; block scaled boss or group Codex requirements unless completed/positively soloable. Event priority cannot override solo gate."},
    ["4:101"]={spell=64659,rule="Alliance Get Them While They're Young from Rivern Frostwind; Horde poison exposure then Venomhide Eggs (four eggs) from Mor'vek. Final quest IDs already sourced 29034/13906; 20 whiskers/teeth respectively, 20 Runecloth, 20 Rugged Leather; Horde 80g verified; Alliance current gold requirement not reverified. One offered daily per day, track actual quest availability and inventory, not assumed elapsed days. Current faction counterpart collection and intermediate IDs/coordinates remain to reconcile."},
    ["4:102"]={spell=17229,rule="Alliance Get Them While They're Young from Rivern Frostwind; Horde poison exposure then Venomhide Eggs (four eggs) from Mor'vek. Final quest IDs already sourced 29034/13906; 20 whiskers/teeth respectively, 20 Runecloth, 20 Rugged Leather; Horde 80g verified; Alliance current gold requirement not reverified. One offered daily per day, track actual quest availability and inventory, not assumed elapsed days. Current faction counterpart collection and intermediate IDs/coordinates remain to reconcile."},
    ["4:179"]={spell=48778,rule="Acherus Deathcharger: route active Death Knight starter objective; if class/starting route not applicable, preserve mount reward alternative only if verified. No new grind from terminal quest if already earned."},
    ["4:196"]={spell=430225,rule="Gilnean Prowler: actual Reclamation of Gilneas campaign state and next available quest before 78189; don't route terminal reward when starter or phase unavailable."},
    ["4:204"]={spell=75207,rule="Vashj'ir Seahorse: distinguish underwater zone introductory access from mount reward; use earliest incomplete visible quest, not swim-to-terminal coordinate blindly."},
    ["4:313"]={spell=130985,rule="Pandaren Ambassador requires listed launch reputations exalted; exact live faction criterion set and character/account applicability remain mandatory. Pureheart 100 exalted uses live criterion not summed character standing. Reuse indexed faction paths; no separate achievement waypoint. Timewalking bonus only if actual active event and applicable eligible activities; do not require group farming. No fabricated rate or complete criteria count."},
    ["4:314"]={spell=118737,rule="Pandaren Ambassador requires listed launch reputations exalted; exact live faction criterion set and character/account applicability remain mandatory. Pureheart 100 exalted uses live criterion not summed character standing. Reuse indexed faction paths; no separate achievement waypoint. Timewalking bonus only if actual active event and applicable eligible activities; do not require group farming. No fabricated rate or complete criteria count."},
    ["4:316"]={spell=138640,rule="Bone-White Primal Raptor: 9999 bones minus current usable inventory; use verified solo dinosaur kills on Isle of Giants and turn-in only when full count, no invented rate."},
    ["4:328"]={spell=127154,rule="Choosing the One quest 30138 selects color for Riding the Skies. One reward, then eligible merchant alternatives; use saved final IDs and actual egg choice. At Shado-Pan exalted, short quest chain at Shado-Pan Garrison leads to Surprise Attack! 31277 with predecessor 31266 from existing evidence. No group requirement established; exact intermediate IDs and actual access remain conditional."},
    ["4:345"]={spell=191633,rule="Draenor: Explorer, Loremaster, Master Treasure Hunter (100 Draenor treasures excluding Tanaan), Securing Draenor and Tanaan Diplomat; inspect live current list due to historic flying changes. BFA Part Two: Part One, exploration of Nazjatar and Mechagon, revered with Rustbolt Resistance and faction-appropriate Nazjatar faction (Waveblade Ankoan or Unshackled). Blizzard historical account-wide confirmation; current flying access not mount reward. Route only missing individual criteria with confirmed solo actions. Exact child asset IDs and locations open."},
    ["4:372"]={spell=193695,rule="Free For All, More For Me 11474: 20 completions each of four Legion PvP world quests (Black Rook Rumble, Operation Murloc Freedom, Bareback Brawl, Darkbrul Arena); same achievement with faction reward. Check actual per-character criteria and active WQ objective. Route only independently completable active quests, not forced team or arranged PvP.",achievement=11474},
    ["4:373"]={spell=204166,rule="Free For All, More For Me 11474: 20 completions each of four Legion PvP world quests (Black Rook Rumble, Operation Murloc Freedom, Bareback Brawl, Darkbrul Arena); same achievement with faction reward. Check actual per-character criteria and active WQ objective. Route only independently completable active quests, not forced team or arranged PvP.",achievement=11474},
    ["4:374"]={spell=214791,rule="Nominal 42000 friendship threshold, 50 reputation per Drowned Mana (500 per ten); separate 100 mana purchase. At unbuffed zero 840 for reputation plus 100 purchase, but compute only from actual remaining reputation, buff-adjusted turn-in and inventory; no fixed catch rate. Do not spend mount reserve twice."},
    ["4:375"]={spell=215558,rule="Ratstallion: achievement 11066 cumulative eligible 20,000 Sightless Eyes, not spendable balance. Show actual criterion deficit; only verified independent Underbelly activities; do not require PvP opponents or team participation.",achievement=11066},
    ["4:378"]={spell=213158,rule="Correct earlier 14-day wording: historical detailed guide enumerates 15 stages (initial pet level 25, then 14 ordered steps); actual elapsed days depend on daily reset, availability and existing progress. Common sequence: city visit, 3 local pet battles, 5 local WQs, 3 pet-battle WQs, rare elite WQ, 3 pet battles, 3 PvP WQs, buy bonding item, 3 specified pet battles with flying teammates, dungeon boss, 3 pet battles with specified family, raid boss, 3 pet-battle WQs with required family, reunion. Bloodgazer Azsuna Serpentrix/Skorpyron and purple blossom; Direbeak Stormheim Fenryr/Krosus and fake teeth; Sharptalon Val'sharah Dresaron/Xavius and dirty spoon; Snowfeather Highmountain Naraxas/Ursoc and tiny pack. Require own hatchling, actual eligible solo WQs, pet team and legacy direct-entry encounter kills. Daily stage and current PvP world quest solo feasibility, exact intermediate IDs and coordinates remain conditional; no group queue or alt reset workaround. Ursoc quest 44967 verified."},
    ["4:379"]={spell=242881,rule="10,000 reputation beyond exalted per cache; use exact faction and supply quest from saved record, do not multiply same shared Army of the Light Gleaming Footlocker by three mounts. Wiki notes Warband character completing progress receives cache for Warband reputations and cache is Warbound; do NOT apply modern Warband scope to Legion factions without live faction/account check. Track overflow, outstanding cache and individual current reward entitlement; no assumed drop rates."},
    ["4:381"]={spell=238454,rule="Blizzard patch 9.1.5 explicitly makes Breaching the Tomb 11546 one account completion, not per-class repeat. Current class must finish its own order hall campaign and recruit Legionfall champion (Champions of Legionfall 47137), Maiev at Deliverance Point 44.6,63.4 Broken Shore candidate. Then exact class final quest and class-specific eligibility, including variants' actual vendor/quest offers; retain original terminal IDs. Older artifact Power Ascended requirement conflicts with later removed/relaxed reports; no forced artifact grind. Do not rerun account-wide achievement or recommend inaccessible class routes; if legacy campaign stage specifically requires a group, block unless already earned or solo proof. This refines prior research rather than claiming every campaign step proven."},
    ["4:382"]={spell=213163,rule="Correct earlier 14-day wording: historical detailed guide enumerates 15 stages (initial pet level 25, then 14 ordered steps); actual elapsed days depend on daily reset, availability and existing progress. Common sequence: city visit, 3 local pet battles, 5 local WQs, 3 pet-battle WQs, rare elite WQ, 3 pet battles, 3 PvP WQs, buy bonding item, 3 specified pet battles with flying teammates, dungeon boss, 3 pet battles with specified family, raid boss, 3 pet-battle WQs with required family, reunion. Bloodgazer Azsuna Serpentrix/Skorpyron and purple blossom; Direbeak Stormheim Fenryr/Krosus and fake teeth; Sharptalon Val'sharah Dresaron/Xavius and dirty spoon; Snowfeather Highmountain Naraxas/Ursoc and tiny pack. Require own hatchling, actual eligible solo WQs, pet team and legacy direct-entry encounter kills. Daily stage and current PvP world quest solo feasibility, exact intermediate IDs and coordinates remain conditional; no group queue or alt reset workaround. Ursoc quest 44967 verified."},
    ["4:383"]={spell=242874,rule="10,000 reputation beyond exalted per cache; use exact faction and supply quest from saved record, do not multiply same shared Army of the Light Gleaming Footlocker by three mounts. Wiki notes Warband character completing progress receives cache for Warband reputations and cache is Warbound; do NOT apply modern Warband scope to Legion factions without live faction/account check. Track overflow, outstanding cache and individual current reward entitlement; no assumed drop rates."},
    ["4:384"]={spell=230401,rule="Talon's Vengeance: 100 reputation per Mark of Prey; open-world PvP areas versus group battlegrounds distinct. Do not schedule group queues, arranged kills or other-player-dependent grinding as solo. Already exalted and unlocked merchant can be a solo purchase; otherwise suppress until independent qualifying path proven."},
    ["4:385"]={spell=200175,rule="Felsaber: require actual Demon Hunter starting progression; use active class quest 40378 only when eligible. No arbitrary unlock from predecessor flag."},
    ["4:386"]={spell=213164,rule="Correct earlier 14-day wording: historical detailed guide enumerates 15 stages (initial pet level 25, then 14 ordered steps); actual elapsed days depend on daily reset, availability and existing progress. Common sequence: city visit, 3 local pet battles, 5 local WQs, 3 pet-battle WQs, rare elite WQ, 3 pet battles, 3 PvP WQs, buy bonding item, 3 specified pet battles with flying teammates, dungeon boss, 3 pet battles with specified family, raid boss, 3 pet-battle WQs with required family, reunion. Bloodgazer Azsuna Serpentrix/Skorpyron and purple blossom; Direbeak Stormheim Fenryr/Krosus and fake teeth; Sharptalon Val'sharah Dresaron/Xavius and dirty spoon; Snowfeather Highmountain Naraxas/Ursoc and tiny pack. Require own hatchling, actual eligible solo WQs, pet team and legacy direct-entry encounter kills. Daily stage and current PvP world quest solo feasibility, exact intermediate IDs and coordinates remain conditional; no group queue or alt reset workaround. Ursoc quest 44967 verified."},
    ["4:387"]={spell=242882,rule="10,000 reputation beyond exalted per cache; use exact faction and supply quest from saved record, do not multiply same shared Army of the Light Gleaming Footlocker by three mounts. Wiki notes Warband character completing progress receives cache for Warband reputations and cache is Warbound; do NOT apply modern Warband scope to Legion factions without live faction/account check. Track overflow, outstanding cache and individual current reward entitlement; no assumed drop rates."},
    ["4:388"]={spell=233364,rule="10,000 reputation beyond exalted per cache; use exact faction and supply quest from saved record, do not multiply same shared Army of the Light Gleaming Footlocker by three mounts. Wiki notes Warband character completing progress receives cache for Warband reputations and cache is Warbound; do NOT apply modern Warband scope to Legion factions without live faction/account check. Track overflow, outstanding cache and individual current reward entitlement; no assumed drop rates."},
    ["4:389"]={spell=230987,rule="Arcanist's Manasaber: Insurrection/Suramar campaign; select actual current earliest available quest, not an allied-race recruitment shortcut."},
    ["4:390"]={spell=242875,rule="10,000 reputation beyond exalted per cache; use exact faction and supply quest from saved record, do not multiply same shared Army of the Light Gleaming Footlocker by three mounts. Wiki notes Warband character completing progress receives cache for Warband reputations and cache is Warbound; do NOT apply modern Warband scope to Legion factions without live faction/account check. Track overflow, outstanding cache and individual current reward entitlement; no assumed drop rates."},
    ["4:391"]={spell=213165,rule="Correct earlier 14-day wording: historical detailed guide enumerates 15 stages (initial pet level 25, then 14 ordered steps); actual elapsed days depend on daily reset, availability and existing progress. Common sequence: city visit, 3 local pet battles, 5 local WQs, 3 pet-battle WQs, rare elite WQ, 3 pet battles, 3 PvP WQs, buy bonding item, 3 specified pet battles with flying teammates, dungeon boss, 3 pet battles with specified family, raid boss, 3 pet-battle WQs with required family, reunion. Bloodgazer Azsuna Serpentrix/Skorpyron and purple blossom; Direbeak Stormheim Fenryr/Krosus and fake teeth; Sharptalon Val'sharah Dresaron/Xavius and dirty spoon; Snowfeather Highmountain Naraxas/Ursoc and tiny pack. Require own hatchling, actual eligible solo WQs, pet team and legacy direct-entry encounter kills. Daily stage and current PvP world quest solo feasibility, exact intermediate IDs and coordinates remain conditional; no group queue or alt reset workaround. Ursoc quest 44967 verified."},
    ["4:392"]={spell=254260,rule="Bleakhoof Ruinstrider: use actual achievement quantity 2000 qualifying Argus demons; route only known qualifying independently killable enemies, combine nearby Argus targets; no generic kills or rate.",achievement=12103},
    ["4:397"]={spell=254259,rule="10,000 reputation beyond exalted per cache; use exact faction and supply quest from saved record, do not multiply same shared Army of the Light Gleaming Footlocker by three mounts. Wiki notes Warband character completing progress receives cache for Warband reputations and cache is Warbound; do NOT apply modern Warband scope to Legion factions without live faction/account check. Track overflow, outstanding cache and individual current reward entitlement; no assumed drop rates."},
    ["4:398"]={spell=254258,rule="10,000 reputation beyond exalted per cache; use exact faction and supply quest from saved record, do not multiply same shared Army of the Light Gleaming Footlocker by three mounts. Wiki notes Warband character completing progress receives cache for Warband reputations and cache is Warbound; do NOT apply modern Warband scope to Legion factions without live faction/account check. Track overflow, outstanding cache and individual current reward entitlement; no assumed drop rates."},
    ["4:399"]={spell=254069,rule="10,000 reputation beyond exalted per cache; use exact faction and supply quest from saved record, do not multiply same shared Army of the Light Gleaming Footlocker by three mounts. Wiki notes Warband character completing progress receives cache for Warband reputations and cache is Warbound; do NOT apply modern Warband scope to Legion factions without live faction/account check. Track overflow, outstanding cache and individual current reward entitlement; no assumed drop rates."},
    ["4:414"]={spell=253711,rule="Reuse saved source paths: Nether-Warped Egg actual seven-day incubation, Sea Turtle eligible fishing pools and garrison alternate, Pond Nettle Argus fel lava, archaeology projects and rotating Spirit of Eche'ro 600 fragments. Verify actual source, quest availability, skill/project eligibility and present inventory/progress. No probability or duration invented, no new static evidence claimed. Exact archaeology project selection and current event rotation still open."},
    ["4:415"]={spell=295386,rule="Two Sides to Every Tale 13517: requires both factions' qualifying Zandalar/Kul Tiras story and war campaigns through Tides of Vengeance. Shared achievement, faction-specific reward. Check existing opposite-faction progress and current eligible campaign steps; do not duplicate work across characters.",achievement=13517},
    ["4:416"]={spell=413827,rule="Time to Fly: respective Horde Zuldazar and Alliance Boralus quest offers, historical level 30; confirm current faction and level, do not auto-route wrong faction or assume learning counterpart."},
    ["4:429"]={spell=296788,rule="Mechacycle Model W: Mecha-Done children, not a crafting recipe. Evaluate live remaining criteria, time-gated Mechagon activities and blueprint availability; block unknown or required group-only steps.",achievement=13541},
    ["4:430"]={spell=294143,rule="Mechanocat Laser Pointer spell 294193: 8 S.P.A.R.E. Crates (2000 Spare Parts), 5 Energy Cells, 4 Chain Ignitercoil. Charge empty cells only when Charging Station is active; ignitercoil from rares/chests/quests or vendor offer at actual current cost. Existing blueprint and Pascal unlock apply; no ordinary profession assumption. Verify solo acquisition activities and current gold cap; older vendor price reports not live."},
    ["4:431"]={spell=299159,rule="Kua'fon historical 29 days including first quest if no missed day; Child of Torcali initial seven-daily phase then further feeding/daily stages, don't reuse Kua'fon timing; Scrapforged Mechaspider historical 12-day Mechagon chain after daily unlock, final Drive It Away Today requires materials including 8 Chain Ignitercoil (full bill not verified); Shadowbarb Drone approximately 30 daily stages with final saddle turn-in, pet battles required. Actual quest availability, prerequisite/pet team, item list and exact stage remain explicit. Do not infer elapsed time from imported progress or automatically repeat completed stages."},
    ["4:435"]={spell=259741,rule="Honeyback Harvester: check Alliance-specific access, honeyback friendship and hive reputation separately; progress actual jelly deficit and active stage, claim Leaving the Hive only if available."},
    ["4:439"]={spell=295387,rule="Two Sides to Every Tale 13517: requires both factions' qualifying Zandalar/Kul Tiras story and war campaigns through Tides of Vengeance. Shared achievement, faction-specific reward. Check existing opposite-faction progress and current eligible campaign steps; do not duplicate work across characters.",achievement=13517},
    ["4:440"]={spell=413825,rule="Time to Fly: respective Horde Zuldazar and Alliance Boralus quest offers, historical level 30; confirm current faction and level, do not auto-route wrong faction or assume learning counterpart."},
    ["4:449"]={spell=288506,rule="Sandy Nightsaber: compare already-held faction medals to 350 and verify merchant offer. For deficit use only independently achievable eligible medal activities; do not route group Warfront participation or assume quest 57959 is a visible prerequisite."},
    ["4:462"]={spell=267270,rule="Kua'fon historical 29 days including first quest if no missed day; Child of Torcali initial seven-daily phase then further feeding/daily stages, don't reuse Kua'fon timing; Scrapforged Mechaspider historical 12-day Mechagon chain after daily unlock, final Drive It Away Today requires materials including 8 Chain Ignitercoil (full bill not verified); Shadowbarb Drone approximately 30 daily stages with final saddle turn-in, pet battles required. Actual quest availability, prerequisite/pet team, item list and exact stage remain explicit. Do not infer elapsed time from imported progress or automatically repeat completed stages."},
    ["4:463"]={spell=297560,rule="Kua'fon historical 29 days including first quest if no missed day; Child of Torcali initial seven-daily phase then further feeding/daily stages, don't reuse Kua'fon timing; Scrapforged Mechaspider historical 12-day Mechagon chain after daily unlock, final Drive It Away Today requires materials including 8 Chain Ignitercoil (full bill not verified); Shadowbarb Drone approximately 30 daily stages with final saddle turn-in, pet battles required. Actual quest availability, prerequisite/pet team, item list and exact stage remain explicit. Do not infer elapsed time from imported progress or automatically repeat completed stages."},
    ["4:464"]={spell=294039,rule="Snapback Scuttler: decompose Undersea Usurper into actual unfinished children; combine companion, treasure and rare objectives only where exact criteria overlap. No route to completed child or unsupported group event.",achievement=13638},
    ["4:465"]={spell=294038,rule="Royal Snapdragon: faction-specific paragon supply caches; query current progress/claimable cache first, no duplicate faction grind or guaranteed reward. Use eligible solo Nazjatar reputation activities."},
    ["4:466"]={spell=294038,rule="Royal Snapdragon: faction-specific paragon supply caches; query current progress/claimable cache first, no duplicate faction grind or guaranteed reward. Use eligible solo Nazjatar reputation activities."},
    ["4:467"]={spell=300146,rule="Nazjatar rank 20 companion chain: one faction's valid completion teaches counterpart; check collection before beginning second chain, use actual companion rank and daily eligibility."},
    ["4:468"]={spell=300147,rule="Nazjatar rank 20 companion chain: one faction's valid completion teaches counterpart; check collection before beginning second chain, use actual companion rank and daily eligibility."},
    ["4:475"]={spell=300153,rule="Crimson Tidestallion: first check merchant unlock and cape, then daily actual mount offer; if absent no exchange route today. If present solve actual extended-cost chain from inventory, not a fixed historical price."},
    ["4:478"]={spell=342666,rule="Shadowlands Undying Army/Wild Hunt supplies: check standing, current paragon bar and claimable cache; route independently eligible reputation sources and stop when cache ready, not guaranteed mount."},
    ["4:486"]={spell=334433,rule="Silverwind Larion: 45 outdoor and five dungeon shards (2 Necrotic Wake, 3 Spires of Ascension); use exact missing shard evidence, direct legacy instance solo access only if proven. Then mallet and vesper interaction; achievement alone is not mount reward."},
    ["4:490"]={spell=354355,rule="Breaking the Chains: recurse missing child achievements, link rotating assault criteria and Korthia actions to independently verified tasks; shared criteria with other mounts need one completion. Block group-dependent or unproven criteria; no single destination.",achievement=15064},
    ["4:491"]={spell=347810,rule="Beryl Shardhide and Fierce Razorwing share Death's Advance supplies, each 10,000 reputation after Exalted. One eligible cache can satisfy either mount; consolidate shared reputation and claim progress, stop when both collected. Check actual reward eligibility and independently achievable tasks."},
    ["4:492"]={spell=354359,rule="Beryl Shardhide and Fierce Razorwing share Death's Advance supplies, each 10,000 reputation after Exalted. One eligible cache can satisfy either mount; consolidate shared reputation and claim progress, stop when both collected. Check actual reward eligibility and independently achievable tasks."},
    ["4:493"]={spell=347536,rule="Archivists' Codex rank 6 plus 10,000 reputation per supplies cache; Ve'nari Appreciative plus 10,000 per Mysterious Gift. Separate factions and actual paragon bar/claim state. No guaranteed mount per cache or assumed current reward rates."},
    ["4:494"]={spell=215545,rule="Confirm Gravewing Crystal Venthyr-only quest, Wiki calls source Broken Gatecrasher vignette, prior NPC Stonecrusher identity requires reconciliation. Preserve original Summer Wilderling Saddle and Kyrian quest source evidence; verify own covenant, current event availability, solo encounter and actual starter eligibility; no blanket event drop or assumed guarantee."},
    ["4:495"]={spell=353877,rule="Confirm Gravewing Crystal Venthyr-only quest, Wiki calls source Broken Gatecrasher vignette, prior NPC Stonecrusher identity requires reconciliation. Preserve original Summer Wilderling Saddle and Kyrian quest source evidence; verify own covenant, current event availability, solo encounter and actual starter eligibility; no blanket event drop or assumed guarantee."},
    ["4:496"]={spell=353859,rule="Confirm Gravewing Crystal Venthyr-only quest, Wiki calls source Broken Gatecrasher vignette, prior NPC Stonecrusher identity requires reconciliation. Preserve original Summer Wilderling Saddle and Kyrian quest source evidence; verify own covenant, current event availability, solo encounter and actual starter eligibility; no blanket event drop or assumed guarantee."},
    ["4:503"]={spell=354362,rule="Maelie: only one qualifying interaction per available day, six different days, then terminal claim. Find actual current spawn and check daily progress; do not assume historical coordinates active or repeat on same reset."},
    ["4:510"]={spell=327405,rule="Shadowlands Undying Army/Wild Hunt supplies: check standing, current paragon bar and claimable cache; route independently eligible reputation sources and stop when cache ready, not guaranteed mount."},
    ["4:518"]={spell=332923,rule="Inquisition Gargon: use Avowed standing as progress; buy only with actual Exalted offer and current price. Do not treat group-assisted elite/inquisitor objectives as solo without proof."},
    ["4:519"]={spell=333027,rule="Worldedge Gorger source, Impressionable Gorger Spawn starter, then seven-stage Endmire quest chain. Recent guide reports preliminary quest required for starter; exact prerequisite identity not verified here. Require own summon eligibility/solo combat and actual starter/chain stage. No refarming when starter already earned."},
    ["4:522"]={spell=339588,rule="One gift per reset, nonconsecutive allowed: 8 oats from Westfall farms, brush from Snickersnee (Revendreth 63.36,61.70), 4 horseshoes near Darkhaven, empty bucket (63.26,61.60) filled in Bastion/Ardenweald, blanket from Ta'tru (51.10,78.80) with rotating material cost (check live), 3 apples from Mims (40.85,46.80). Blanchy intercept candidate 63.2,43.0 Revendreth. Prepare remaining supplies ahead only when known and needed; verify precise phase/map IDs and stage flags. No realm hop or group finder; no fixed spawn timer adopted."},
    ["4:524"]={spell=352742,rule="Harvester's Dredwing, Wild Hunt Legsplitter and Undying Darkhound are RNG rewards from their matching Maw covenant assault completion chests, not generic kills or quest-guaranteed mounts. Check active assault identity, unlock 63902 candidate and actual unfinished assault objectives; independently achievable objectives only, claim chest once eligible; do not restart completed assault."},
    ["4:525"]={spell=352441,rule="Harvester's Dredwing, Wild Hunt Legsplitter and Undying Darkhound are RNG rewards from their matching Maw covenant assault completion chests, not generic kills or quest-guaranteed mounts. Check active assault identity, unlock 63902 candidate and actual unfinished assault objectives; independently achievable objectives only, claim chest once eligible; do not restart completed assault."},
    ["4:526"]={spell=332904,rule="Harvester's Dredwing, Wild Hunt Legsplitter and Undying Darkhound are RNG rewards from their matching Maw covenant assault completion chests, not generic kills or quest-guaranteed mounts. Check active assault identity, unlock 63902 candidate and actual unfinished assault objectives; independently achievable objectives only, claim chest once eligible; do not restart completed assault."},
    ["4:527"]={spell=354352,rule="Archivists' Codex rank 6 plus 10,000 reputation per supplies cache; Ve'nari Appreciative plus 10,000 per Mysterious Gift. Separate factions and actual paragon bar/claim state. No guaranteed mount per cache or assumed current reward rates."},
    ["4:529"]={spell=312762,rule="Mawsworn Soulhunter: require Beastwarrens access and currently active eligible Shadehound hunt before routing; loot lockout distinct from hunt quest flag. No group summon/kill requirement assumed resolved."},
    ["4:531"]={spell=354354,rule="Hand of Nilganihmaht: check five distinct rings already owned or socketed; Necrolord assault plus quest gate for Stone ring, Rift for Runed Band and hand. Route first missing accessible ring or piece only; no generic Maw loop, no final hand until all five present. Verify hidden flags and assault phase."},
    ["4:532"]={spell=359381,rule="From A to Zereth: use current incomplete story/treasure/rare children and exact shared zone tasks; respect access, rare eligibility and solo gates; never infer missing count from generic map completion.",achievement=15336},
    ["4:533"]={spell=359232,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:534"]={spell=359376,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:535"]={spell=359364,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:536"]={spell=359366,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:537"]={spell=359230,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:538"]={spell=359231,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:539"]={spell=359278,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:540"]={spell=342668,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:541"]={spell=359367,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:542"]={spell=359401,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:543"]={spell=359413,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:544"]={spell=367673,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:545"]={spell=359403,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:546"]={spell=359372,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:547"]={spell=342671,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:548"]={spell=363703,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:549"]={spell=359373,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:550"]={spell=363706,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:551"]={spell=359277,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:552"]={spell=346719,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:553"]={spell=359378,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:554"]={spell=359402,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:555"]={spell=359377,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:556"]={spell=342678,rule="Use saved 24-row schematic/reagent matrix; shared unlock is separate from per-mount schematic. Research Dealic Understanding and complete Protoform Synthesis for basic reagent drops, then Sopranian Understanding, Finding Tahli/The Final Song, and after daily reset The Lost Component and A New Architect for mount forge; Deathrunner schematic is an unlock reward. Check current unlock flags before routing any schematic. Prioritize already-affordable known recipes under cap and solo-only reagent/schematic activities, including solo-capable legacy raid access for Serenade and Curious Crystalsniffer; do not infer boss room availability without live state. For each recipe, subtract owned motes/lattice/rare reagent from actual current schematic counts, avoid duplicate shared trips and distinguish learning schematic from crafting. Conflicting mote counts require recipe readback, no invented count or rate. Preserve recorded coordinates and special access; check whether live recipe/quest access is character-specific."},
    ["4:557"]={spell=363701,rule="Patient Bufonid: seven daily turn-ins followed immediately by 65732. First three: 15 Vespoid Honey (quest-active), 30 Tenebrous Ribs, 200 Shrouded Cloth. Verify later materials and active quest before purchasing or farming; separate remaining reset waits from active work; no invented items."},
    ["4:572"]={spell=425338,rule="Use exact saved terminal/predecessor quest IDs, not mount spell IDs as quests. Renewed Proto-Drake: Waking Shores Skyriding; Windborne Velocidrake: Ohn'ahran Plains Shady Sanctuary; Highland Drake: Azure Span Calling the Blue Dragons; Cliffside Wylderdrake: Thaldraszus Back to the Future; Winding Slitherdrake: Zaralek Cavern Worst of the Worst; Grotto Netherwing Drake: permanent Dragon Keeping questline; Flourishing Whimsydrake: Emerald Welcome, access via Ancient Bough portal and Merithria. Blizzard confirms Emerald Dream reward path. Route current first incomplete eligible campaign step rather than terminal quest blindly; skip collected mount, no fabricated full chain or duplicate quest waypoint."},
    ["4:573"]={spell=412088,rule="Use exact saved terminal/predecessor quest IDs, not mount spell IDs as quests. Renewed Proto-Drake: Waking Shores Skyriding; Windborne Velocidrake: Ohn'ahran Plains Shady Sanctuary; Highland Drake: Azure Span Calling the Blue Dragons; Cliffside Wylderdrake: Thaldraszus Back to the Future; Winding Slitherdrake: Zaralek Cavern Worst of the Worst; Grotto Netherwing Drake: permanent Dragon Keeping questline; Flourishing Whimsydrake: Emerald Welcome, access via Ancient Bough portal and Merithria. Blizzard confirms Emerald Dream reward path. Route current first incomplete eligible campaign step rather than terminal quest blindly; skip collected mount, no fabricated full chain or duplicate quest waypoint."},
    ["4:574"]={spell=427041,rule="Ochre Dreamtalon: separate 23-day reported stage timeline from active effort; next available sprout interaction only, wait state across resets; actual timer and prerequisites authoritative."},
    ["4:575"]={spell=368899,rule="Use exact saved terminal/predecessor quest IDs, not mount spell IDs as quests. Renewed Proto-Drake: Waking Shores Skyriding; Windborne Velocidrake: Ohn'ahran Plains Shady Sanctuary; Highland Drake: Azure Span Calling the Blue Dragons; Cliffside Wylderdrake: Thaldraszus Back to the Future; Winding Slitherdrake: Zaralek Cavern Worst of the Worst; Grotto Netherwing Drake: permanent Dragon Keeping questline; Flourishing Whimsydrake: Emerald Welcome, access via Ancient Bough portal and Merithria. Blizzard confirms Emerald Dream reward path. Route current first incomplete eligible campaign step rather than terminal quest blindly; skip collected mount, no fabricated full chain or duplicate quest waypoint."},
    ["4:576"]={spell=395644,rule="Divine Kiss: require Lizi learned, actual Maruuk renown 25, one essence, one rank-3 incense, three eligible breath items. Verify Godoloto quest offer and solo Nokhud boss access/drop difficulty before farm, no group queue; track item deficits and cost."},
    ["4:577"]={spell=374247,rule="Lizi: five daily quests after Initiate's Day Out; day one 20 Fluorescent Fluid, day three 10 Thousandbite Piranha. Day two source conflict: 20 High-Fiber Leaf in Method versus 10 in early Wowhead; actual quest authoritative. Do not invent fourth/fifth items or buy before actual requirements."},
    ["4:579"]={spell=368901,rule="Use exact saved terminal/predecessor quest IDs, not mount spell IDs as quests. Renewed Proto-Drake: Waking Shores Skyriding; Windborne Velocidrake: Ohn'ahran Plains Shady Sanctuary; Highland Drake: Azure Span Calling the Blue Dragons; Cliffside Wylderdrake: Thaldraszus Back to the Future; Winding Slitherdrake: Zaralek Cavern Worst of the Worst; Grotto Netherwing Drake: permanent Dragon Keeping questline; Flourishing Whimsydrake: Emerald Welcome, access via Ancient Bough portal and Merithria. Blizzard confirms Emerald Dream reward path. Route current first incomplete eligible campaign step rather than terminal quest blindly; skip collected mount, no fabricated full chain or duplicate quest waypoint."},
    ["4:581"]={spell=374071,rule="Centaur of Attention, Closing Time, Army of the Fed, Flight Club, Wake Me Up and Across the Isles are overlapping zone/activity achievements. Use actual live missing child criteria, event availability and independently achievable contribution requirements; no duplicated objectives or presumption public event threshold is soloable. Link eligible shared progress with A World Awoken.",achievement=19485},
    ["4:590"]={spell=360954,rule="Use exact saved terminal/predecessor quest IDs, not mount spell IDs as quests. Renewed Proto-Drake: Waking Shores Skyriding; Windborne Velocidrake: Ohn'ahran Plains Shady Sanctuary; Highland Drake: Azure Span Calling the Blue Dragons; Cliffside Wylderdrake: Thaldraszus Back to the Future; Winding Slitherdrake: Zaralek Cavern Worst of the Worst; Grotto Netherwing Drake: permanent Dragon Keeping questline; Flourishing Whimsydrake: Emerald Welcome, access via Ancient Bough portal and Merithria. Blizzard confirms Emerald Dream reward path. Route current first incomplete eligible campaign step rather than terminal quest blindly; skip collected mount, no fabricated full chain or duplicate quest waypoint."},
    ["4:591"]={spell=407555,rule="Tarecgosa: Dragonwrath ownership and eligible class/quest chain before Veiled Ossuary terminal reward. If legendary missing, route only independently verified legacy legendary stages; no assumption old group mechanics solo."},
    ["4:608"]={spell=394219,rule="Confirmed free one of four unarmored Vorquin from intro quest; nominal 40g each remaining unarmored, 80g each armored. Tethalash Valdrakken (26,34) candidate; verify exact map, access, actual offers and already-collected state. Twelve refs represent seven mount identities with alternate vendors/quest paths, not twelve purchases. Claim free choice first only if legitimately accessible."},
    ["4:609"]={spell=394216,rule="Confirmed free one of four unarmored Vorquin from intro quest; nominal 40g each remaining unarmored, 80g each armored. Tethalash Valdrakken (26,34) candidate; verify exact map, access, actual offers and already-collected state. Twelve refs represent seven mount identities with alternate vendors/quest paths, not twelve purchases. Claim free choice first only if legitimately accessible."},
    ["4:610"]={spell=394220,rule="Confirmed free one of four unarmored Vorquin from intro quest; nominal 40g each remaining unarmored, 80g each armored. Tethalash Valdrakken (26,34) candidate; verify exact map, access, actual offers and already-collected state. Twelve refs represent seven mount identities with alternate vendors/quest paths, not twelve purchases. Claim free choice first only if legitimately accessible."},
    ["4:611"]={spell=394218,rule="Confirmed free one of four unarmored Vorquin from intro quest; nominal 40g each remaining unarmored, 80g each armored. Tethalash Valdrakken (26,34) candidate; verify exact map, access, actual offers and already-collected state. Twelve refs represent seven mount identities with alternate vendors/quest paths, not twelve purchases. Claim free choice first only if legitimately accessible."},
    ["4:612"]={spell=385131,rule="Confirmed free one of four unarmored Vorquin from intro quest; nominal 40g each remaining unarmored, 80g each armored. Tethalash Valdrakken (26,34) candidate; verify exact map, access, actual offers and already-collected state. Twelve refs represent seven mount identities with alternate vendors/quest paths, not twelve purchases. Claim free choice first only if legitimately accessible."},
    ["4:613"]={spell=394219,rule="Confirmed free one of four unarmored Vorquin from intro quest; nominal 40g each remaining unarmored, 80g each armored. Tethalash Valdrakken (26,34) candidate; verify exact map, access, actual offers and already-collected state. Twelve refs represent seven mount identities with alternate vendors/quest paths, not twelve purchases. Claim free choice first only if legitimately accessible."},
    ["4:614"]={spell=394216,rule="Confirmed free one of four unarmored Vorquin from intro quest; nominal 40g each remaining unarmored, 80g each armored. Tethalash Valdrakken (26,34) candidate; verify exact map, access, actual offers and already-collected state. Twelve refs represent seven mount identities with alternate vendors/quest paths, not twelve purchases. Claim free choice first only if legitimately accessible."},
    ["4:615"]={spell=384963,rule="Confirmed free one of four unarmored Vorquin from intro quest; nominal 40g each remaining unarmored, 80g each armored. Tethalash Valdrakken (26,34) candidate; verify exact map, access, actual offers and already-collected state. Twelve refs represent seven mount identities with alternate vendors/quest paths, not twelve purchases. Claim free choice first only if legitimately accessible."},
    ["4:616"]={spell=385115,rule="Confirmed free one of four unarmored Vorquin from intro quest; nominal 40g each remaining unarmored, 80g each armored. Tethalash Valdrakken (26,34) candidate; verify exact map, access, actual offers and already-collected state. Twelve refs represent seven mount identities with alternate vendors/quest paths, not twelve purchases. Claim free choice first only if legitimately accessible."},
    ["4:617"]={spell=394220,rule="Confirmed free one of four unarmored Vorquin from intro quest; nominal 40g each remaining unarmored, 80g each armored. Tethalash Valdrakken (26,34) candidate; verify exact map, access, actual offers and already-collected state. Twelve refs represent seven mount identities with alternate vendors/quest paths, not twelve purchases. Claim free choice first only if legitimately accessible."},
    ["4:618"]={spell=394218,rule="Confirmed free one of four unarmored Vorquin from intro quest; nominal 40g each remaining unarmored, 80g each armored. Tethalash Valdrakken (26,34) candidate; verify exact map, access, actual offers and already-collected state. Twelve refs represent seven mount identities with alternate vendors/quest paths, not twelve purchases. Claim free choice first only if legitimately accessible."},
    ["4:619"]={spell=385134,rule="Confirmed free one of four unarmored Vorquin from intro quest; nominal 40g each remaining unarmored, 80g each armored. Tethalash Valdrakken (26,34) candidate; verify exact map, access, actual offers and already-collected state. Twelve refs represent seven mount identities with alternate vendors/quest paths, not twelve purchases. Claim free choice first only if legitimately accessible."},
    ["4:620"]={spell=368896,rule="Use exact saved terminal/predecessor quest IDs, not mount spell IDs as quests. Renewed Proto-Drake: Waking Shores Skyriding; Windborne Velocidrake: Ohn'ahran Plains Shady Sanctuary; Highland Drake: Azure Span Calling the Blue Dragons; Cliffside Wylderdrake: Thaldraszus Back to the Future; Winding Slitherdrake: Zaralek Cavern Worst of the Worst; Grotto Netherwing Drake: permanent Dragon Keeping questline; Flourishing Whimsydrake: Emerald Welcome, access via Ancient Bough portal and Merithria. Blizzard confirms Emerald Dream reward path. Route current first incomplete eligible campaign step rather than terminal quest blindly; skip collected mount, no fabricated full chain or duplicate quest waypoint."},
    ["4:624"]={spell=408648,rule="Into the Storm and Que Zara(lek), Zara(lek): use live incomplete children and available independently achievable objectives, not generic elemental storms or Zaralek events. Combine with broader expansion meta; block unproven encounter/group requirements.",achievement=17785},
    ["4:625"]={spell=368893,rule="Use exact saved terminal/predecessor quest IDs, not mount spell IDs as quests. Renewed Proto-Drake: Waking Shores Skyriding; Windborne Velocidrake: Ohn'ahran Plains Shady Sanctuary; Highland Drake: Azure Span Calling the Blue Dragons; Cliffside Wylderdrake: Thaldraszus Back to the Future; Winding Slitherdrake: Zaralek Cavern Worst of the Worst; Grotto Netherwing Drake: permanent Dragon Keeping questline; Flourishing Whimsydrake: Emerald Welcome, access via Ancient Bough portal and Merithria. Blizzard confirms Emerald Dream reward path. Route current first incomplete eligible campaign step rather than terminal quest blindly; skip collected mount, no fabricated full chain or duplicate quest waypoint."},
    ["4:631"]={spell=451489,rule="Siesbarg: starter Vial of Tka'ktath's Blood before sequential 1500 chitin, 1000 venom, 500 blood; track actual active quest and relevant inventory, not total kills. Only independently killable qualifying mobs, no invented rate."},
    ["4:632"]={spell=448685,rule="Severed Threads: group by mutually exclusive weekly General/Vizier pact and actual Warband progress; no recommendation to swap before allowed reset. Separate Kej deficit and actual merchant access."},
    ["4:636"]={spell=448689,rule="Severed Threads: group by mutually exclusive weekly General/Vizier pact and actual Warband progress; no recommendation to swap before allowed reset. Separate Kej deficit and actual merchant access."},
    ["4:641"]={spell=448850,rule="Mereldar Derby: live schedule and 60-minute Derby Dasher buff, only required remaining fish and timely quest turn-in; event-first while actually active and attainable. Do not assume any fish qualifies or automatic award; preserve exact list as unresolved.",achievement=40539},
    ["4:648"]={spell=1223191,rule="Vigilante: actual missing warrants and current availability; route accessible independently completable target, not all warrant IDs or fixed rotation without evidence.",achievement=41980},
    ["4:649"]={spell=1250578,rule="Phase-Lost-and-Found: actual missing appearances, Reshii Wraps rank 3 or rank 4 kill-triggered orbs as applicable. Track loot/appearance IDs separately; no deterministic drops or inferred orb reset.",achievement=61017},
    ["4:652"]={spell=1221132,rule="Resplendent K'arroc quest after Ecological Stability and Curious Slateback RNG from eligible Ecological Succession weekly cache. Share activity progress where criteria match, inspect first account weekly cache claim, no assumption alt repeats yield mount."},
    ["4:654"]={spell=1233559,rule="Blue Barry: K'aresh Trust renown 9 and Ba'eth four-day chain, actual current quest stage and reset; no terminal claim before last stage."},
    ["4:659"]={spell=1233561,rule="Resplendent K'arroc quest after Ecological Stability and Curious Slateback RNG from eligible Ecological Succession weekly cache. Share activity progress where criteria match, inspect first account weekly cache claim, no assumption alt repeats yield mount."},
    ["4:660"]={spell=472752,rule="Isle Remember You: actual missing island child criteria, storm-specific access and overlapping Thrayir/Prismatic tasks only if criteria match. No generic island completion proxy.",achievement=41133},
    ["4:661"]={spell=474086,rule="Prismatic Snapdragon: A Lifeline then ten daily quests, actual available stage and items; do not schedule final 86485 before predecessor or assume every stage shares daily reset."},
    ["4:662"]={spell=471562,rule="Thrayir: Whirling from Ksvir during storm, Cyclonic from Zek'ul/storm fishing, Torrential seven fragments, Thunderous five chest fragments including outside storm, Turbulent three scattered fragments during storm. Check existing assembled keys/fragments, verify live storm/access and independently feasible rare kills. Five runestones at Forgotten Vault 72.6,61.4 candidate; activate only available keys, final claim 85811."},
    ["4:667"]={spell=442358,rule="Stonevault Mechsuit: verify starter obtained, quest 84024/84025 available and solo eligible dungeon source; otherwise block unsupported dungeon or random drop. Terminal reward is not direct boss mount loot."},
    ["4:671"]={spell=473188,rule="Undermine: four cartel troves plus separate Darkfuse trove, each exact faction and current paragon progress/claim. Weekly cartel pact selection constrains reputation tasks; no duplicate simultaneous cartel selection, no guaranteed mount or vendor price."},
    ["4:672"]={spell=466018,rule="Darkfuse Demolisher: preserve Revered versus Exalted conflict; do not activate purchase on reputation alone. Reuse earlier Darkfuse weekly solo-source evidence; verify merchant actual offer and quest 86961 semantics."},
    ["4:674"]={spell=466024,rule="Undermine: four cartel troves plus separate Darkfuse trove, each exact faction and current paragon progress/claim. Weekly cartel pact selection constrains reputation tasks; no duplicate simultaneous cartel selection, no guaranteed mount or vendor price."},
    ["4:676"]={spell=466001,rule="Undermine: four cartel troves plus separate Darkfuse trove, each exact faction and current paragon progress/claim. Weekly cartel pact selection constrains reputation tasks; no duplicate simultaneous cartel selection, no guaranteed mount or vendor price."},
    ["4:678"]={spell=466014,rule="Undermine: four cartel troves plus separate Darkfuse trove, each exact faction and current paragon progress/claim. Weekly cartel pact selection constrains reputation tasks; no duplicate simultaneous cartel selection, no guaranteed mount or vendor price."},
    ["4:680"]={spell=466022,rule="Undermine: four cartel troves plus separate Darkfuse trove, each exact faction and current paragon progress/claim. Weekly cartel pact selection constrains reputation tasks; no duplicate simultaneous cartel selection, no guaranteed mount or vendor price."},
    ["4:688"]={spell=447195,rule="Khaz Algar and Midnight glyph metas: enumerate actual missing glyph children and verified coordinates, group by zone; distinguish each expansion and avoid revisiting completed glyphs.",achievement=40702},
    ["4:689"]={spell=1233516,rule="K'arroc Swiftwing: actual Midnight prologue progress, 85212 candidate and quest 85213 availability; no obsolete prepatch-only or current availability inference from date alone."},
    ["4:692"]={spell=1261296,rule="Life of the Party: four noble faction standings and Saltheril's Soiree availability; track each individually, respect selection and current event eligibility. No invented standing thresholds.",achievement=62190},
    ["4:695"]={spell=1270673,rule="Staring Into The Void research and Treasures of Harandar are separate achievements. Use actual missing research stages/treasure criteria and verified locations; no generic exploration substitution.",achievement=61263},
    ["4:698"]={spell=1270675,rule="Harandar moths: shared 50 and 120 collected thresholds, not 170 total or two independent farm loops. Verify Hara'ti unlock and actual progress/claim availability; no unverified currency deduction."},
    ["4:699"]={spell=447173,rule="Harandar moths: shared 50 and 120 collected thresholds, not 170 total or two independent farm loops. Verify Hara'ti unlock and actual progress/claim availability; no unverified currency deduction."},
    ["4:700"]={spell=1243598,rule="Earthen and Haranir: distinct current recruitment prerequisites, faction/level and live embassy offer, no generic legacy recruitment template. Actual campaign/achievement completion and claim state required.",achievement=61506},
    ["4:703"]={spell=1260356,rule="Echo of Aln'sharan: require campaign chain before shard farm; then actual 500-shard deficit, blessing interaction and airborne encounter. Do not model as rare kill. No route to terminal encounter until access proven."},
    ["4:707"]={spell=1300777,rule="Coiled Isle treasures, 250 Temple Patrols and Assault the Vault meta overlap in zone but not identical criteria. Use exact unfinished criteria and combine verified shared patrol progress, current patrol/strike/incursion availability, solo feasibility; no assumed altar talents or reset.",achievement=63630},
    ["4:708"]={spell=1299965,rule="Coiled Isle treasures, 250 Temple Patrols and Assault the Vault meta overlap in zone but not identical criteria. Use exact unfinished criteria and combine verified shared patrol progress, current patrol/strike/incursion availability, solo feasibility; no assumed altar talents or reset.",achievement=63653},
    ["4:709"]={spell=1297217,rule="Caustic Venomfang: inspect merchant actual currency identity, count and access before routing. Prior 10,000 quantity candidate, no fabricated ID or activity rate."},
    ["4:710"]={spell=1297224,rule="Coiled Isle treasures, 250 Temple Patrols and Assault the Vault meta overlap in zone but not identical criteria. Use exact unfinished criteria and combine verified shared patrol progress, current patrol/strike/incursion availability, solo feasibility; no assumed altar talents or reset.",achievement=63359},
    ["4:712"]={spell=1292668,rule="Spirit of Tok'jara: use existing six-day Du'gal chain after Zul'jarra's Forces renown 10; actual next quest and timer, no route before rank or stage, full IDs remain open."},
    ["4:717"]={spell=1266703,rule="Staring Into The Void research and Treasures of Harandar are separate achievements. Use actual missing research stages/treasure criteria and verified locations; no generic exploration substitution.",achievement=62385},
    ["4:718"]={spell=3363,rule="Reuse saved source paths: Nether-Warped Egg actual seven-day incubation, Sea Turtle eligible fishing pools and garrison alternate, Pond Nettle Argus fel lava, archaeology projects and rotating Spirit of Eche'ro 600 fragments. Verify actual source, quest availability, skill/project eligibility and present inventory/progress. No probability or duration invented, no new static evidence claimed. Exact archaeology project selection and current event rotation still open."},
    ["4:721"]={spell=1261332,rule="Duskbrute Harrower: Slayer's Duellum Trove paragon cache; actual standing/claimable cache, independently achievable tasks, no assumed increment or guaranteed drop."},
    ["4:730"]={spell=1243582,rule="Dusk Grimlynx: History Lesson and prior quest candidate, resolve zone/map mismatch before waypoint; use current earliest eligible quest, not assumed location."},
    ["4:733"]={spell=1261360,rule="Ancestral War Bear: honor cache is reward node, not an automatic waypoint before quest gate. Resolve 93560 and current access; do not invent unlock criteria."},
    ["4:735"]={spell=1253924,rule="Light Up the Night: actual missing Midnight exploration criteria, exact map discovery waypoints only once validated; no single achievement destination.",achievement=62386},
    ["4:736"]={spell=1261298,rule="Khaz Algar and Midnight glyph metas: enumerate actual missing glyph children and verified coordinates, group by zone; distinguish each expansion and avoid revisiting completed glyphs.",achievement=61584},
    ["4:737"]={spell=1261391,rule="Peridot Dragonhawk, Relinquished Scarlet Charger and Emerald Hawkstrider: distinct campaign terminals and actual eligible story progress, no guessed full quest chains or automatic access from terminal ID."},
    ["4:738"]={spell=1265785,rule="Peridot Dragonhawk, Relinquished Scarlet Charger and Emerald Hawkstrider: distinct campaign terminals and actual eligible story progress, no guessed full quest chains or automatic access from terminal ID."},
    ["4:739"]={spell=1261293,rule="Peridot Dragonhawk, Relinquished Scarlet Charger and Emerald Hawkstrider: distinct campaign terminals and actual eligible story progress, no guessed full quest chains or automatic access from terminal ID."},
    ["5:318"]={spell=196681,rule="Reuse saved source paths: Nether-Warped Egg actual seven-day incubation, Sea Turtle eligible fishing pools and garrison alternate, Pond Nettle Argus fel lava, archaeology projects and rotating Spirit of Eche'ro 600 fragments. Verify actual source, quest availability, skill/project eligibility and present inventory/progress. No probability or duration invented, no new static evidence claimed. Exact archaeology project selection and current event rotation still open."},
    ["5:511"]={spell=222202,rule="Reuse prior solo-mechanics review: seven thresholds already researched, account honor level and actual progress not spendable honor. Independently feasible world quests or uncontested activities only; no group queue. No separate milestone waypoint. No new source research or assumed honor rates."},
    ["5:512"]={spell=222238,rule="Reuse prior solo-mechanics review: seven thresholds already researched, account honor level and actual progress not spendable honor. Independently feasible world quests or uncontested activities only; no group queue. No separate milestone waypoint. No new source research or assumed honor rates."},
    ["5:513"]={spell=222240,rule="Reuse prior solo-mechanics review: seven thresholds already researched, account honor level and actual progress not spendable honor. Independently feasible world quests or uncontested activities only; no group queue. No separate milestone waypoint. No new source research or assumed honor rates."},
    ["5:514"]={spell=222237,rule="Reuse prior solo-mechanics review: seven thresholds already researched, account honor level and actual progress not spendable honor. Independently feasible world quests or uncontested activities only; no group queue. No separate milestone waypoint. No new source research or assumed honor rates."},
    ["5:515"]={spell=222236,rule="Reuse prior solo-mechanics review: seven thresholds already researched, account honor level and actual progress not spendable honor. Independently feasible world quests or uncontested activities only; no group queue. No separate milestone waypoint. No new source research or assumed honor rates."},
    ["5:516"]={spell=222241,rule="Reuse prior solo-mechanics review: seven thresholds already researched, account honor level and actual progress not spendable honor. Independently feasible world quests or uncontested activities only; no group queue. No separate milestone waypoint. No new source research or assumed honor rates."},
    ["5:517"]={spell=281044,rule="Reuse prior solo-mechanics review: seven thresholds already researched, account honor level and actual progress not spendable honor. Independently feasible world quests or uncontested activities only; no group queue. No separate milestone waypoint. No new source research or assumed honor rates."},
    ["5:518"]={spell=60118,rule="Kill current opposite-faction leaders according to live 614/619 criteria; no mandatory group size established by achievement itself. Historical raids and guidance do not prove current solo combat capability. Require positive current solo kill/access proof for each missing leader; incidental PvP defenders can interfere. No raid group route. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review."},
    ["5:519"]={spell=60119,rule="Kill current opposite-faction leaders according to live 614/619 criteria; no mandatory group size established by achievement itself. Historical raids and guidance do not prove current solo combat capability. Require positive current solo kill/access proof for each missing leader; incidental PvP defenders can interfere. No raid group route. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review."},
    ["5:664"]={spell=447160,rule="Player reports explicitly no required actual player combat post-TWW; use War Mode world quests and uncontested supply crates for eligible zone Honor, verify all remaining meta children and access. No mandatory group activity recommended. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review."},
    ["5:665"]={spell=223018,rule="Fathom Dweller: complete missing sequential hidden orb stage, not generic Kosumoth kill. Once unlocked, check displayed mount reward versus pet and actual loot eligibility; group/solo combat proof required."},
    ["5:666"]={spell=247402,rule="Lucid Nightmare: do not treat maze reset as all-chain reset. Resume verified current puzzle stage, preserve maze-specific daily scope and route to final crypt only after actual completion."},
    ["5:667"]={spell=243025,rule="Riddler's Mind-Worm: eight pages followed by Westfall chest; use exact next known stage, preserve weekly versus other reset uncertainty; avoid starting late if inability to finish in same reset, no fabricated completion flags."},
    ["5:670"]={spell=344577,rule="Bound Shadehound: track Ve'nari access, Dowser, puzzle/pages and intermediate items; require 200 each Stygia Dust and Sliver (20 bars), subtract inventory including bars already made, then forge, lost soul and binding quest. Existing stage coordinates are candidates; never send to final altar before eligible. Separate actual material and hidden-stage progress."},
    ["5:671"]={spell=376873,rule="Otto: obtain shades and barrel before sequence; check 100 Frigid Floe Fish, 25 Calamitous Carp, one Kingfin in correct order and actual barrel state. No repeated step after verified stage completion; no fishing rate assumed."},
    ["5:672"]={spell=418078,rule="Pattie: Whodunnit? persists after launch event per existing evidence. Use actual clue/criterion stage, no event-first flag solely from original event, no fabricated hidden-stage flags or route.",achievement=18646},
    ["5:674"]={spell=428013,rule="Blizzard developer article explicitly documents solo pressure-plate solution by dragging statues; ninth puzzle awards mount, twelfth cosmetics. Preserve solo alternate mechanics; verify other eight/nine steps and required pet/tool/access rather than assume entire puzzle solved by one detail. Reconcile as an outstanding prerequisite gate: use actual achievement/quest/criterion progress and route only independently feasible missing objectives. Already-earned claim remains eligible if current reward entitlement confirmed; unsupported required stages remain blocked. No new research credit for the earlier solo review."},
}
Data.catalogScope = {
    [10790]={status="excluded",reason="never implemented path excluded"},
    [15779]={status="unavailable",reason="retired source defer pending positive revival"},
    [16055]={status="unavailable",reason="retired source defer pending positive revival"},
    [16056]={status="unavailable",reason="retired source defer pending positive revival"},
    [16080]={status="unavailable",reason="retired source defer pending positive revival"},
    [16081]={status="unavailable",reason="retired source defer pending positive revival"},
    [16082]={status="unavailable",reason="retired source defer pending positive revival"},
    [16083]={status="unavailable",reason="retired source defer pending positive revival"},
    [16084]={status="unavailable",reason="retired source defer pending positive revival"},
    [17450]={status="unavailable",reason="retired source defer pending positive revival"},
    [17459]={status="unavailable",reason="retired source defer pending positive revival"},
    [17460]={status="unavailable",reason="retired source defer pending positive revival"},
    [17461]={status="unavailable",reason="retired source defer pending positive revival"},
    [18991]={status="unavailable",reason="retired source defer pending positive revival"},
    [18992]={status="unavailable",reason="retired source defer pending positive revival"},
    [23161]={status="unavailable",reason="retired source defer pending positive revival"},
    [23214]={status="unavailable",reason="retired source defer pending positive revival"},
    [24242]={status="unavailable",reason="retired source defer pending positive revival"},
    [24252]={status="unavailable",reason="retired source defer pending positive revival"},
    [25863]={status="excluded",reason="never implemented path excluded"},
    [26655]={status="excluded",reason="never implemented path excluded"},
    [26656]={status="unavailable",reason="retired source defer pending positive revival"},
    [37015]={status="unavailable",reason="retired source defer pending positive revival"},
    [42776]={status="unmapped",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival; promotion scope check only not assumed cash or gameplay"},
    [42777]={status="unmapped",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival; promotion scope check only not assumed cash or gameplay"},
    [43688]={status="unavailable",reason="retired source defer pending positive revival"},
    [43899]={status="unavailable",reason="retired source defer pending positive revival"},
    [44744]={status="unavailable",reason="retired source defer pending positive revival"},
    [46197]={status="unmapped",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival; promotion scope check only not assumed cash or gameplay"},
    [46199]={status="unmapped",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival; promotion scope check only not assumed cash or gameplay"},
    [48025]={status="unmapped",reason="conditional solo prerequisite review"},
    [49193]={status="unavailable",reason="retired source defer pending positive revival"},
    [49322]={status="unavailable",reason="retired source defer pending positive revival; past rotation conditional frozen or returning offer"},
    [49379]={status="unmapped",reason="conditional solo prerequisite review; retired source defer pending positive revival"},
    [51412]={status="unmapped",reason="retired source defer pending positive revival; promotion scope check only not assumed cash or gameplay"},
    [58615]={status="unavailable",reason="retired source defer pending positive revival"},
    [58983]={status="unavailable",reason="retired source defer pending positive revival"},
    [59976]={status="unavailable",reason="retired source defer pending positive revival"},
    [60021]={status="unavailable",reason="retired source defer pending positive revival"},
    [64927]={status="unavailable",reason="retired source defer pending positive revival"},
    [65439]={status="unavailable",reason="retired source defer pending positive revival"},
    [65917]={status="unmapped",reason="retired source defer pending positive revival; promotion scope check only not assumed cash or gameplay"},
    [67336]={status="unavailable",reason="retired source defer pending positive revival"},
    [68056]={status="unavailable",reason="retired source defer pending positive revival"},
    [68057]={status="unavailable",reason="retired source defer pending positive revival"},
    [68187]={status="unavailable",reason="retired source defer pending positive revival"},
    [68188]={status="unavailable",reason="retired source defer pending positive revival"},
    [71342]={status="unmapped",reason="conditional solo prerequisite review"},
    [71810]={status="unavailable",reason="retired source defer pending positive revival"},
    [74856]={status="unmapped",reason="retired source defer pending positive revival; promotion scope check only not assumed cash or gameplay; past rotation conditional frozen or returning offer"},
    [74918]={status="unmapped",reason="promotion scope check only not assumed cash or gameplay"},
    [75614]={status="unavailable",reason="paid shop or paid entitlement path excluded; past rotation conditional frozen or returning offer"},
    [75973]={status="unavailable",reason="retired source defer pending positive revival; past rotation conditional frozen or returning offer"},
    [93623]={status="unmapped",reason="promotion scope check only not assumed cash or gameplay"},
    [96503]={status="unmapped",reason="promotion scope check only not assumed cash or gameplay"},
    [97581]={status="unmapped",reason="promotion scope check only not assumed cash or gameplay"},
    [98727]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [101282]={status="unavailable",reason="retired source defer pending positive revival"},
    [101573]={status="unmapped",reason="retired source defer pending positive revival; promotion scope check only not assumed cash or gameplay"},
    [101821]={status="unavailable",reason="retired source defer pending positive revival"},
    [102488]={status="unmapped",reason="retired source defer pending positive revival; promotion scope check only not assumed cash or gameplay"},
    [102514]={status="unmapped",reason="promotion scope check only not assumed cash or gameplay"},
    [107203]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival; past rotation conditional frozen or returning offer"},
    [107516]={status="unavailable",reason="retired source defer pending positive revival; past rotation conditional frozen or returning offer"},
    [107517]={status="unavailable",reason="retired source defer pending positive revival; past rotation conditional frozen or returning offer"},
    [110051]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [113120]={status="unmapped",reason="retired source defer pending positive revival; promotion scope check only not assumed cash or gameplay"},
    [121820]={status="unavailable",reason="retired source defer pending positive revival"},
    [122708]={status="excluded",reason="gold cap excluded current published price"},
    [123182]={status="unavailable",reason="retired source defer pending positive revival"},
    [124550]={status="unavailable",reason="retired source defer pending positive revival"},
    [124659]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [127178]={status="unavailable",reason="retired source defer pending positive revival"},
    [127209]={status="unavailable",reason="retired source defer pending positive revival"},
    [127213]={status="unavailable",reason="retired source defer pending positive revival"},
    [129552]={status="unavailable",reason="retired source defer pending positive revival"},
    [132117]={status="unavailable",reason="retired source defer pending positive revival"},
    [132118]={status="unavailable",reason="retired source defer pending positive revival"},
    [132119]={status="unavailable",reason="retired source defer pending positive revival"},
    [134573]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [136505]={status="unmapped",reason="retired source defer pending positive revival; promotion scope check only not assumed cash or gameplay; past rotation conditional frozen or returning offer"},
    [139407]={status="unavailable",reason="retired source defer pending positive revival"},
    [139595]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [142073]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [142515]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [142641]={status="unavailable",reason="retired source defer pending positive revival"},
    [142878]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [148396]={status="unavailable",reason="retired source defer pending positive revival"},
    [148618]={status="unavailable",reason="retired source defer pending positive revival"},
    [148619]={status="unavailable",reason="retired source defer pending positive revival"},
    [148620]={status="unavailable",reason="retired source defer pending positive revival"},
    [149801]={status="unavailable",reason="retired source defer pending positive revival"},
    [153489]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [155741]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [163024]={status="unavailable",reason="paid shop or paid entitlement path excluded; past rotation conditional frozen or returning offer"},
    [163025]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [170347]={status="unavailable",reason="retired source defer pending positive revival"},
    [171840]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [171845]={status="unavailable",reason="retired source defer pending positive revival"},
    [171847]={status="unavailable",reason="retired source defer pending positive revival; past rotation conditional frozen or returning offer"},
    [171848]={status="unavailable",reason="retired source defer pending positive revival"},
    [180545]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [186828]={status="unavailable",reason="retired source defer pending positive revival"},
    [189043]={status="unavailable",reason="retired source defer pending positive revival"},
    [189044]={status="unavailable",reason="retired source defer pending positive revival"},
    [189998]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [189999]={status="unavailable",reason="retired source defer pending positive revival"},
    [213115]={status="excluded",reason="gold cap excluded current published price"},
    [213349]={status="excluded",reason="never implemented path excluded"},
    [227986]={status="unavailable",reason="retired source defer pending positive revival"},
    [227988]={status="unavailable",reason="retired source defer pending positive revival"},
    [227989]={status="unavailable",reason="retired source defer pending positive revival"},
    [227991]={status="unavailable",reason="retired source defer pending positive revival"},
    [227994]={status="unavailable",reason="retired source defer pending positive revival"},
    [227995]={status="unavailable",reason="retired source defer pending positive revival"},
    [230844]={status="unavailable",reason="retired source defer pending positive revival"},
    [232405]={status="unavailable",reason="retired source defer pending positive revival"},
    [239013]={status="excluded",reason="gold cap excluded current published price"},
    [239770]={status="unavailable",reason="retired source defer pending positive revival"},
    [243201]={status="unavailable",reason="retired source defer pending positive revival"},
    [243512]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [245723]={status="unavailable",reason="retired source defer pending positive revival"},
    [245725]={status="unavailable",reason="retired source defer pending positive revival"},
    [253639]={status="unavailable",reason="retired source defer pending positive revival"},
    [254812]={status="unavailable",reason="retired source defer pending positive revival"},
    [255695]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [255696]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [259395]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [259740]={status="excluded",reason="gold cap excluded current published price"},
    [261395]={status="excluded",reason="group required excluded"},
    [262022]={status="unavailable",reason="retired source defer pending positive revival"},
    [262023]={status="unavailable",reason="retired source defer pending positive revival"},
    [262024]={status="unavailable",reason="retired source defer pending positive revival"},
    [262027]={status="unavailable",reason="retired source defer pending positive revival"},
    [264058]={status="unavailable",reason="retired source defer pending positive revival"},
    [272472]={status="unavailable",reason="retired source defer pending positive revival"},
    [272770]={status="unavailable",reason="paid shop or paid entitlement path excluded; past rotation conditional frozen or returning offer"},
    [274610]={status="unavailable",reason="retired source defer pending positive revival"},
    [278966]={status="unavailable",reason="retired source defer pending positive revival"},
    [279474]={status="excluded",reason="gold cap excluded current published price"},
    [281554]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [288587]={status="excluded",reason="gold cap excluded current published price"},
    [288589]={status="excluded",reason="gold cap excluded current published price"},
    [289639]={status="unavailable",reason="retired source defer pending positive revival"},
    [290132]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [290133]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [290134]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [294197]={status="unavailable",reason="retired source defer pending positive revival"},
    [299170]={status="excluded",reason="gold cap excluded current published price"},
    [300154]={status="unavailable",reason="retired source defer pending positive revival"},
    [302143]={status="unavailable",reason="retired source defer pending positive revival"},
    [302361]={status="unavailable",reason="paid shop or paid entitlement path excluded; past rotation conditional frozen or returning offer"},
    [302362]={status="unavailable",reason="paid shop or paid entitlement path excluded; past rotation conditional frozen or returning offer"},
    [306421]={status="unmapped",reason="conditional solo prerequisite review; conditional pvp solo source review"},
    [307256]={status="unavailable",reason="retired source defer pending positive revival"},
    [307263]={status="unavailable",reason="retired source defer pending positive revival"},
    [307932]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [308078]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [308087]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [308250]={status="unmapped",reason="conditional solo prerequisite review; conditional pvp solo source review"},
    [315132]={status="unavailable",reason="retired source defer pending positive revival"},
    [317177]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [326390]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [332400]={status="unavailable",reason="retired source defer pending positive revival"},
    [332482]={status="excluded",reason="never implemented path excluded"},
    [341821]={status="unavailable",reason="retired source defer pending positive revival"},
    [346136]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [347812]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [348162]={status="unavailable",reason="retired source defer pending positive revival"},
    [349943]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [353036]={status="unavailable",reason="retired source defer pending positive revival"},
    [353264]={status="excluded",reason="deferred nonlegacy raid"},
    [356488]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [358072]={status="unavailable",reason="retired source defer pending positive revival"},
    [359317]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [359380]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [359545]={status="unavailable",reason="retired source defer pending positive revival"},
    [359843]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [365559]={status="unavailable",reason="retired source defer pending positive revival"},
    [366647]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [366789]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [366790]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [366791]={status="unavailable",reason="retired source defer pending positive revival"},
    [366962]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival; past rotation conditional frozen or returning offer"},
    [367620]={status="unavailable",reason="retired source defer pending positive revival"},
    [367676]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [367826]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [367875]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [368126]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [369451]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [369476]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [369480]={status="excluded",reason="never implemented path excluded"},
    [370346]={status="unavailable",reason="retired source defer pending positive revival"},
    [370770]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [372995]={status="excluded",reason="never implemented path excluded"},
    [377071]={status="unavailable",reason="retired source defer pending positive revival"},
    [381529]={status="unavailable",reason="retired source defer pending positive revival"},
    [386452]={status="unavailable",reason="retired source defer pending positive revival"},
    [395095]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [397406]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [400733]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [400976]={status="unavailable",reason="retired source defer pending positive revival"},
    [408977]={status="unavailable",reason="retired source defer pending positive revival"},
    [411565]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [414986]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [417245]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [417888]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [418286]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [419345]={status="unavailable",reason="paid shop or paid entitlement path excluded; past rotation conditional frozen or returning offer"},
    [419567]={status="unavailable",reason="retired source defer pending positive revival"},
    [424009]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [424539]={status="unavailable",reason="retired source defer pending positive revival"},
    [424601]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [425416]={status="unavailable",reason="retired source defer pending positive revival"},
    [427435]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [428005]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [428060]={status="unavailable",reason="retired source defer pending positive revival"},
    [428062]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [428065]={status="excluded",reason="never implemented path excluded"},
    [428067]={status="unavailable",reason="retired source defer pending positive revival; past rotation conditional frozen or returning offer"},
    [431357]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [431359]={status="unavailable",reason="paid shop or paid entitlement path excluded; past rotation conditional frozen or returning offer"},
    [431360]={status="unavailable",reason="paid shop or paid entitlement path excluded; past rotation conditional frozen or returning offer"},
    [431992]={status="unavailable",reason="retired source defer pending positive revival"},
    [432558]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [432562]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [433281]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [435044]={status="unavailable",reason="retired source defer pending positive revival"},
    [435082]={status="unavailable",reason="retired source defer pending positive revival"},
    [435084]={status="unavailable",reason="retired source defer pending positive revival"},
    [435103]={status="unavailable",reason="retired source defer pending positive revival"},
    [435107]={status="unavailable",reason="retired source defer pending positive revival"},
    [435108]={status="unavailable",reason="retired source defer pending positive revival"},
    [435109]={status="unavailable",reason="retired source defer pending positive revival"},
    [435115]={status="unavailable",reason="retired source defer pending positive revival"},
    [435118]={status="unavailable",reason="retired source defer pending positive revival"},
    [435123]={status="unavailable",reason="retired source defer pending positive revival"},
    [435124]={status="unavailable",reason="retired source defer pending positive revival"},
    [435125]={status="unavailable",reason="retired source defer pending positive revival"},
    [435126]={status="unavailable",reason="retired source defer pending positive revival"},
    [435127]={status="unavailable",reason="retired source defer pending positive revival"},
    [435128]={status="unavailable",reason="retired source defer pending positive revival"},
    [435131]={status="unavailable",reason="retired source defer pending positive revival"},
    [435133]={status="unavailable",reason="retired source defer pending positive revival"},
    [435145]={status="unavailable",reason="retired source defer pending positive revival"},
    [435146]={status="unavailable",reason="retired source defer pending positive revival"},
    [435147]={status="unavailable",reason="retired source defer pending positive revival"},
    [435149]={status="unavailable",reason="retired source defer pending positive revival"},
    [435150]={status="unavailable",reason="retired source defer pending positive revival"},
    [435153]={status="unavailable",reason="retired source defer pending positive revival"},
    [435160]={status="unavailable",reason="retired source defer pending positive revival"},
    [435161]={status="unavailable",reason="retired source defer pending positive revival"},
    [437162]={status="unavailable",reason="retired source defer pending positive revival"},
    [439138]={status="unavailable",reason="retired source defer pending positive revival"},
    [441324]={status="unavailable",reason="retired source defer pending positive revival"},
    [441325]={status="unavailable",reason="retired source defer pending positive revival"},
    [441794]={status="unavailable",reason="retired source defer pending positive revival"},
    [443660]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [446017]={status="unavailable",reason="retired source defer pending positive revival; paid shop or paid entitlement path excluded"},
    [446022]={status="unavailable",reason="retired source defer pending positive revival; paid shop or paid entitlement path excluded"},
    [446352]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [447190]={status="excluded",reason="deferred nonlegacy raid"},
    [447413]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [448845]={status="excluded",reason="never implemented path excluded"},
    [448849]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [448851]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [449126]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [449132]={status="unavailable",reason="retired source defer pending positive revival"},
    [449133]={status="excluded",reason="never implemented path excluded"},
    [449140]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [449141]={status="excluded",reason="never implemented path excluded"},
    [449142]={status="unavailable",reason="retired source defer pending positive revival"},
    [449258]={status="unmapped",reason="conditional solo combat or summon review"},
    [449466]={status="unavailable",reason="retired source defer pending positive revival"},
    [451486]={status="excluded",reason="deferred nonlegacy raid"},
    [451487]={status="unavailable",reason="retired source defer pending positive revival"},
    [451491]={status="excluded",reason="deferred nonlegacy raid"},
    [453255]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [454682]={status="unavailable",reason="retired source defer pending positive revival"},
    [457485]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [457650]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [457654]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [457656]={status="unavailable",reason="retired source defer pending positive revival"},
    [457659]={status="excluded",reason="never implemented path excluded"},
    [459193]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [459784]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [463025]={status="unavailable",reason="retired source defer pending positive revival"},
    [464443]={status="unavailable",reason="retired source defer pending positive revival"},
    [465235]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [466144]={status="unavailable",reason="retired source defer pending positive revival"},
    [466423]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [466464]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [466811]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [466812]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [466838]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [466845]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [468068]={status="excluded",reason="deferred nonlegacy raid"},
    [468205]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [471696]={status="unavailable",reason="retired source defer pending positive revival"},
    [472157]={status="unavailable",reason="retired source defer pending positive revival"},
    [472479]={status="unmapped",reason="conditional solo prerequisite review"},
    [472487]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [472488]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [472489]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [473739]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [473741]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [473743]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [473744]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [473745]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [473861]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1216422]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1216430]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1216542]={status="unavailable",reason="retired source defer pending positive revival"},
    [1217340]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1217341]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1217342]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1217343]={status="excluded",reason="never implemented path excluded"},
    [1217760]={status="excluded",reason="deferred nonlegacy raid"},
    [1217965]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1217994]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1218012]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1218013]={status="unmapped",reason="conditional solo prerequisite review"},
    [1218014]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1218069]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1219705]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1221155]={status="excluded",reason="deferred nonlegacy raid"},
    [1224048]={status="unavailable",reason="retired source defer pending positive revival"},
    [1226511]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1226531]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1226532]={status="excluded",reason="never implemented path excluded"},
    [1226533]={status="excluded",reason="never implemented path excluded"},
    [1226740]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1226760]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1226851]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1226855]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1226856]={status="excluded",reason="never implemented path excluded"},
    [1226983]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1227076]={status="unavailable",reason="retired source defer pending positive revival"},
    [1227192]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [1229276]={status="unavailable",reason="retired source defer pending positive revival"},
    [1229283]={status="unavailable",reason="retired source defer pending positive revival"},
    [1229288]={status="unavailable",reason="retired source defer pending positive revival"},
    [1233511]={status="excluded",reason="deferred nonlegacy raid"},
    [1233925]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1234303]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1234305]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1234573]={status="excluded",reason="deferred nonlegacy raid"},
    [1234859]={status="excluded",reason="never implemented path excluded"},
    [1234971]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [1235513]={status="unavailable",reason="retired source defer pending positive revival"},
    [1235756]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1235763]={status="excluded",reason="never implemented path excluded"},
    [1235803]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1235806]={status="excluded",reason="never implemented path excluded"},
    [1235817]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1235819]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1235820]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1236262]={status="unavailable",reason="retired source defer pending positive revival"},
    [1238729]={status="unavailable",reason="retired source defer pending positive revival"},
    [1238827]={status="excluded",reason="never implemented path excluded"},
    [1239138]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1240003]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1241429]={status="unavailable",reason="retired source defer pending positive revival"},
    [1242272]={status="unavailable",reason="retired source defer pending positive revival"},
    [1242904]={status="excluded",reason="deferred nonlegacy raid"},
    [1243003]={status="unavailable",reason="retired source defer pending positive revival"},
    [1243589]={status="unavailable",reason="retired source defer pending positive revival"},
    [1244247]={status="unmapped",reason="retired source defer pending positive revival; promotion scope check only not assumed cash or gameplay"},
    [1244259]={status="excluded",reason="never implemented path excluded"},
    [1244260]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1244261]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1245197]={status="excluded",reason="never implemented path excluded"},
    [1245198]={status="unmapped",reason="conditional solo prerequisite review"},
    [1245202]={status="excluded",reason="never implemented path excluded"},
    [1245205]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1245357]={status="excluded",reason="never implemented path excluded"},
    [1245358]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1245359]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1245361]={status="excluded",reason="never implemented path excluded"},
    [1245370]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1245604]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [1247422]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [1247662]={status="unmapped",reason="conditional solo prerequisite review"},
    [1248309]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1250285]={status="excluded",reason="never implemented path excluded"},
    [1250287]={status="excluded",reason="never implemented path excluded"},
    [1250288]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1250481]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1250482]={status="unavailable",reason="retired source defer pending positive revival"},
    [1250879]={status="unavailable",reason="retired source defer pending positive revival"},
    [1250880]={status="unavailable",reason="retired source defer pending positive revival"},
    [1250881]={status="unavailable",reason="retired source defer pending positive revival"},
    [1250882]={status="unavailable",reason="retired source defer pending positive revival"},
    [1250884]={status="unavailable",reason="retired source defer pending positive revival"},
    [1250886]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251255]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251265]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251279]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251281]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251283]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251284]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251295]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251297]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251298]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251300]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251305]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251307]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251309]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251311]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251396]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251397]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251398]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251399]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251400]={status="unavailable",reason="retired source defer pending positive revival"},
    [1251685]={status="excluded",reason="never implemented path excluded"},
    [1251690]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1251697]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1251762]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1251764]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1251765]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1253129]={status="unavailable",reason="retired source defer pending positive revival"},
    [1253130]={status="unavailable",reason="retired source defer pending positive revival"},
    [1255159]={status="unavailable",reason="retired source defer pending positive revival"},
    [1255179]={status="unavailable",reason="retired source defer pending positive revival"},
    [1255246]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1255264]={status="unavailable",reason="retired source defer pending positive revival"},
    [1255431]={status="unavailable",reason="retired source defer pending positive revival"},
    [1255456]={status="unavailable",reason="retired source defer pending positive revival"},
    [1255463]={status="unavailable",reason="retired source defer pending positive revival"},
    [1255467]={status="unavailable",reason="retired source defer pending positive revival"},
    [1255471]={status="unavailable",reason="retired source defer pending positive revival"},
    [1255475]={status="unavailable",reason="retired source defer pending positive revival"},
    [1255477]={status="unavailable",reason="retired source defer pending positive revival"},
    [1255478]={status="unavailable",reason="retired source defer pending positive revival"},
    [1255480]={status="unavailable",reason="retired source defer pending positive revival"},
    [1255482]={status="unavailable",reason="retired source defer pending positive revival"},
    [1256677]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1257058]={status="unavailable",reason="retired source defer pending positive revival"},
    [1257081]={status="unavailable",reason="retired source defer pending positive revival"},
    [1258573]={status="unavailable",reason="retired source defer pending positive revival"},
    [1258574]={status="unavailable",reason="retired source defer pending positive revival"},
    [1261369]={status="unmapped",reason="unknown source scope check only"},
    [1261629]={status="unavailable",reason="retired source defer pending positive revival"},
    [1261648]={status="unavailable",reason="retired source defer pending positive revival"},
    [1262840]={status="unavailable",reason="retired source defer pending positive revival"},
    [1263369]={status="excluded",reason="never implemented path excluded"},
    [1263635]={status="unavailable",reason="retired source defer pending positive revival"},
    [1264621]={status="unmapped",reason="known availability conflict scope check only"},
    [1264643]={status="unmapped",reason="known availability conflict scope check only"},
    [1265784]={status="unavailable",reason="retired source defer pending positive revival"},
    [1266211]={status="excluded",reason="group required excluded"},
    [1266248]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1266579]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1266980]={status="excluded",reason="deferred nonlegacy raid"},
    [1266982]={status="unavailable",reason="retired source defer pending positive revival"},
    [1266993]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1266997]={status="excluded",reason="never implemented path excluded"},
    [1267002]={status="excluded",reason="never implemented path excluded"},
    [1267004]={status="excluded",reason="never implemented path excluded"},
    [1267077]={status="unavailable",reason="retired source defer pending positive revival"},
    [1268809]={status="unavailable",reason="retired source defer pending positive revival"},
    [1268924]={status="unavailable",reason="retired source defer pending positive revival"},
    [1268949]={status="unavailable",reason="retired source defer pending positive revival"},
    [1269181]={status="unavailable",reason="retired source defer pending positive revival"},
    [1269273]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1269277]={status="excluded",reason="never implemented path excluded"},
    [1269279]={status="excluded",reason="never implemented path excluded"},
    [1269280]={status="excluded",reason="never implemented path excluded"},
    [1269556]={status="excluded",reason="never implemented path excluded"},
    [1270520]={status="unavailable",reason="retired source defer pending positive revival"},
    [1270521]={status="excluded",reason="never implemented path excluded"},
    [1270522]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1270523]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1271549]={status="unmapped",reason="promotion scope check only not assumed cash or gameplay"},
    [1279352]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1282268]={status="unmapped",reason="unknown source scope check only"},
    [1282274]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1282275]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1282276]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1282450]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1282453]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1282471]={status="unmapped",reason="known availability conflict scope check only"},
    [1283837]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1283838]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1283906]={status="unmapped",reason="unknown source scope check only"},
    [1283908]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1283910]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1283911]={status="unmapped",reason="unknown source scope check only"},
    [1284640]={status="unavailable",reason="retired source defer pending positive revival"},
    [1284679]={status="unavailable",reason="retired source defer pending positive revival"},
    [1284973]={status="excluded",reason="deferred nonlegacy raid"},
    [1285897]={status="unavailable",reason="retired source defer pending positive revival"},
    [1291315]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [1292102]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1292342]={status="unmapped",reason="unknown source scope check only"},
    [1292344]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1292345]={status="unmapped",reason="unknown source scope check only"},
    [1292356]={status="unavailable",reason="paid shop or paid entitlement path excluded; retired source defer pending positive revival"},
    [1293028]={status="unavailable",reason="retired source defer pending positive revival"},
    [1293456]={status="unavailable",reason="retired source defer pending positive revival"},
    [1294677]={status="unmapped",reason="unknown source scope check only"},
    [1294767]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1295958]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1296315]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1296670]={status="excluded",reason="group required excluded"},
    [1296672]={status="excluded",reason="group required excluded"},
    [1296724]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1296985]={status="unmapped",reason="unknown source scope check only"},
    [1296986]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1296987]={status="unmapped",reason="unknown source scope check only"},
    [1296988]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1296989]={status="unmapped",reason="unknown source scope check only"},
    [1297220]={status="excluded",reason="deferred nonlegacy raid"},
    [1297405]={status="excluded",reason="deferred nonlegacy raid"},
    [1297808]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1298439]={status="unmapped",reason="conditional solo prerequisite review"},
    [1299156]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1301070]={status="excluded",reason="group required excluded"},
    [1301074]={status="excluded",reason="group required excluded"},
    [1301775]={status="unavailable",reason="retired source defer pending positive revival"},
    [1301817]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1305204]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1305206]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1305207]={status="unavailable",reason="past rotation conditional frozen or returning offer"},
    [1305209]={status="unmapped",reason="unknown source scope check only"},
    [1305612]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1309109]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1309110]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1309112]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1309114]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1309340]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1309376]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1311627]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1313280]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1313284]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1313363]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1313788]={status="excluded",reason="gold cap excluded current published price"},
    [1314165]={status="unmapped",reason="unknown source scope check only"},
    [1314166]={status="unmapped",reason="unknown source scope check only"},
    [1314189]={status="excluded",reason="paid shop or paid entitlement path excluded"},
    [1320798]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1320801]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1320802]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1320803]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1321944]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1323203]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
    [1325226]={status="unmapped",reason="No source path in the saved acquisition index; research or current availability unresolved."},
}

-- Exact source observation overlay for the remaining .83 evidence set.
Data.remainingEvidence = {
    ["2:48"]={spell=34767}, -- RROW 2:48:34767
    ["2:56"]={spell=69826}, -- RROW 2:56:69826
    ["2:52"]={spell=73630}, -- RROW 2:52:73630
    ["2:61"]={spell=84751,item=60954}, -- RROW 2:61:84751
    ["2:39"]={spell=88990,item=63125}, -- RROW 2:39:88990
    ["2:40"]={spell=90621,item=62298}, -- RROW 2:40:90621
    ["2:71"]={spell=92155,item=64883}, -- RROW 2:71:92155
    ["2:41"]={spell=93644,item=67107}, -- RROW 2:41:93644
    ["2:42"]={spell=124408,item=85666}, -- RROW 2:42:124408
    ["2:38"]={spell=171627,item=116666}, -- RROW 2:38:171627
    ["4:374"]={spell=214791,item=138811}, -- RROW 4:374:214791
    ["4:380"]={spell=215159,item=138258}, -- RROW 4:380:215159
    ["1:98"]={spell=231428,item=142552}, -- RROW 1:98:231428
    ["4:470"]={spell=300150,item=169201}, -- RROW 4:470:300150
    ["4:482"]={spell=312767,item=180728}, -- RROW 4:482:312767
    ["4:522"]={spell=339588,item=182614}, -- RROW 4:522:339588
    ["4:621"]={spell=350219,item=192777}, -- RROW 4:621:350219
    ["4:628"]={spell=374138,item=192779}, -- RROW 4:628:374138
    ["4:596"]={spell=374157,item=192785}, -- RROW 4:596:374157
    ["4:607"]={spell=374194,item=192790}, -- RROW 4:607:374194
    ["4:627"]={spell=408651,item=205204}, -- RROW 4:627:408651
    ["4:582"]={spell=414323}, -- RROW 4:582:414323
    ["4:565"]={spell=424476,item=210059}, -- RROW 4:565:424476
    ["4:664"]={spell=448188,item=223269}, -- RROW 4:664:448188
    ["4:638"]={spell=448979,item=223318}, -- RROW 4:638:448979
    ["4:684"]={spell=466021,item=229947}, -- RROW 4:684:466021
    ["4:653"]={spell=1241070,item=246159}, -- RROW 4:653:1241070
    ["5:865"]={spell=1251680,item=250926}, -- RROW 5:865:1251680
    ["5:864"]={spell=1251689,item=250928}, -- RROW 5:864:1251689
    ["4:724"]={spell=1261334,item=257180}, -- RROW 4:724:1261334
    ["2:106"]={spell=1268919,item=262496}, -- RROW 2:106:1268919
    ["5:866"]={spell=1314168,item=282648}, -- RROW 5:866:1314168
    ["5:863"]={spell=1314169,item=282649}, -- RROW 5:863:1314169
    ["1:21"]={spell=59961,item=44160,achievement=2136}, -- RROW 1:21:59961
    ["3:164"]={spell=60024,item=44177,achievement=2144}, -- RROW 3:164:60024
    ["2:122"]={spell=63844,item=45725}, -- RROW 2:122:63844
    ["1:49"]={spell=88331,item=62900,achievement=4845}, -- RROW 1:49:88331
    ["1:50"]={spell=88335,item=62901,achievement=4853}, -- RROW 1:50:88335
    ["2:159"]={spell=97359,item=69213,achievement=5866}, -- RROW 2:159:97359
    ["3:196"]={spell=102349,item=72145}, -- RROW 3:196:102349
    ["4:314"]={spell=118737,item=81559,achievement=6827}, -- RROW 4:314:118737
    ["1:66"]={spell=127156,item=87769,achievement=6927}, -- RROW 1:66:127156
    ["1:67"]={spell=127161,item=87773,achievement=6932}, -- RROW 1:67:127161
    ["2:175"]={spell=129918,item=89304}, -- RROW 2:175:129918
    ["4:313"]={spell=130985,item=89785,achievement=6828}, -- RROW 4:313:130985
    ["1:81"]={spell=171436,item=116383,achievement=8985}, -- RROW 1:81:171436
    ["2:193"]={spell=171629,item=116668,achievement=9539}, -- RROW 2:193:171629
    ["2:194"]={spell=171629,item=116668,achievement=9705}, -- RROW 2:194:171629
    ["1:80"]={spell=171632,item=116670,achievement=9396}, -- RROW 1:80:171632
    ["2:216"]={spell=171826,item=116769}, -- RROW 2:216:171826
    ["2:195"]={spell=171838,item=116781,achievement=9540}, -- RROW 2:195:171838
    ["2:196"]={spell=171838,item=116781,achievement=9706}, -- RROW 2:196:171838
    ["2:25"]={spell=175700,item=118676,achievement=9713}, -- RROW 2:25:175700
    ["2:44"]={spell=179244,item=122703,achievement=9909}, -- RROW 2:44:179244
    ["2:43"]={spell=179245,item=120968,achievement=9909}, -- RROW 2:43:179245
    ["2:215"]={spell=189364,item=128311}, -- RROW 2:215:189364
    ["4:345"]={spell=191633,item=128706,achievement=10018}, -- RROW 4:345:191633
    ["1:89"]={spell=193007,item=141216,achievement=11180}, -- RROW 1:89:193007
    ["4:372"]={spell=193695,item=129280,achievement=11474}, -- RROW 4:372:193695
    ["4:373"]={spell=204166,item=143864,achievement=11474}, -- RROW 4:373:204166
    ["4:375"]={spell=215558,item=138387,achievement=11066}, -- RROW 4:375:215558
    ["2:26"]={spell=223814,item=140500,achievement=11176}, -- RROW 2:26:223814
    ["1:88"]={spell=225765,item=141217,achievement=11163}, -- RROW 1:88:225765
    ["1:99"]={spell=239049,item=161215,achievement=12812}, -- RROW 1:99:239049
    ["5:667"]={spell=243025,item=147835}, -- RROW 5:667:243025
    ["5:666"]={spell=247402,item=151623}, -- RROW 5:666:247402
    ["4:392"]={spell=254260,item=153041,achievement=12103}, -- RROW 4:392:254260
    ["2:249"]={spell=279454,item=163577,achievement=12605}, -- RROW 2:249:279454
    ["2:250"]={spell=279454,item=163577,achievement=12604}, -- RROW 2:250:279454
    ["2:5"]={spell=280730,item=163982,achievement=12866}, -- RROW 2:5:280730
    ["2:280"]={spell=288712,item=166470}, -- RROW 2:280:288712
    ["2:248"]={spell=290328,item=169162,achievement=13250}, -- RROW 2:248:290328
    ["4:464"]={spell=294039,item=169194,achievement=13638}, -- RROW 4:464:294039
    ["4:415"]={spell=295386,item=168056,achievement=13517}, -- RROW 4:415:295386
    ["4:439"]={spell=295387,item=168055,achievement=13517}, -- RROW 4:439:295387
    ["4:429"]={spell=296788,item=168329,achievement=13541}, -- RROW 4:429:296788
    ["2:251"]={spell=303767,achievement=40956}, -- RROW 2:251:303767
    ["2:295"]={spell=305182,item=174654,achievement=13994}, -- RROW 2:295:305182
    ["2:430"]={spell=305182,item=174654,achievement=41929}, -- RROW 2:430:305182
    ["4:529"]={spell=312762,item=184167,quest=63180}, -- RROW 4:529:312762
    ["2:309"]={spell=312763,item=183052}, -- RROW 2:309:312763
    ["2:308"]={spell=312776,item=183617}, -- RROW 2:308:312776
    ["2:359"]={spell=312777,item=181316}, -- RROW 2:359:312777
    ["2:354"]={spell=332244,item=180414}, -- RROW 2:354:332244
    ["2:357"]={spell=332247,item=180723}, -- RROW 2:357:332247
    ["2:335"]={spell=332460,item=182074,achievement=14751}, -- RROW 2:335:332460
    ["2:336"]={spell=332467,item=181820,achievement=14752}, -- RROW 2:336:332467
    ["2:377"]={spell=332949,item=182209}, -- RROW 2:377:332949
    ["2:379"]={spell=333023,item=183798}, -- RROW 2:379:333023
    ["2:358"]={spell=334365,item=180726}, -- RROW 2:358:334365
    ["2:373"]={spell=334365,item=180726}, -- RROW 2:373:334365
    ["2:374"]={spell=334365,item=180726}, -- RROW 2:374:334365
    ["2:320"]={spell=334382,item=180761}, -- RROW 2:320:334382
    ["2:319"]={spell=334386,item=180762}, -- RROW 2:319:334386
    ["2:356"]={spell=336039,item=181300}, -- RROW 2:356:336039
    ["2:371"]={spell=336039,item=181300}, -- RROW 2:371:336039
    ["2:372"]={spell=336039,item=181300}, -- RROW 2:372:336039
    ["2:334"]={spell=336041,item=182078}, -- RROW 2:334:336041
    ["2:337"]={spell=336041,item=182078}, -- RROW 2:337:336041
    ["2:321"]={spell=336064,item=181317}, -- RROW 2:321:336064
    ["2:355"]={spell=336064,item=181317}, -- RROW 2:355:336064
    ["2:375"]={spell=336064,item=181317}, -- RROW 2:375:336064
    ["2:376"]={spell=336064,item=181317}, -- RROW 2:376:336064
    ["2:311"]={spell=341766,item=183615}, -- RROW 2:311:341766
    ["2:310"]={spell=341776,item=183618}, -- RROW 2:310:341776
    ["1:116"]={spell=344659,item=184183,achievement=14322}, -- RROW 1:116:344659
    ["2:396"]={spell=351408,item=192792,achievement=19481}, -- RROW 2:396:351408
    ["4:490"]={spell=354355,item=186654,achievement=15064}, -- RROW 4:490:354355
    ["2:246"]={spell=359318,item=188674,achievement=15310}, -- RROW 2:246:359318
    ["4:532"]={spell=359381,item=187673,achievement=15336}, -- RROW 4:532:359381
    ["2:389"]={spell=363178,item=188700}, -- RROW 2:389:363178
    ["2:422"]={spell=373967,item=192751,achievement=19486}, -- RROW 2:422:373967
    ["2:393"]={spell=374048,item=192764}, -- RROW 2:393:374048
    ["4:581"]={spell=374071,item=192765,achievement=19485}, -- RROW 4:581:374071
    ["2:425"]={spell=374097,item=192774,achievement=16492}, -- RROW 2:425:374097
    ["1:133"]={spell=374155,item=192784,achievement=16295}, -- RROW 1:133:374155
    ["2:398"]={spell=374172,item=192788,achievement=19482}, -- RROW 2:398:374172
    ["2:423"]={spell=374278,item=192807}, -- RROW 2:423:374278
    ["5:671"]={spell=376873,item=198870}, -- RROW 5:671:376873
    ["2:407"]={spell=376898,item=211862,achievement=19483}, -- RROW 2:407:376898
    ["2:390"]={spell=385260,item=198822,achievement=19479}, -- RROW 2:390:385260
    ["4:624"]={spell=408648,achievement=17785}, -- RROW 4:624:408648
    ["3:211"]={spell=408654,item=205208}, -- RROW 3:211:408654
    ["5:672"]={spell=418078,item=208152,achievement=18646}, -- RROW 5:672:418078
    ["5:673"]={spell=424082,item=210022}, -- RROW 5:673:424082
    ["2:433"]={spell=428068,item=211089,quest=90136}, -- RROW 2:433:428068
    ["3:197"]={spell=432455,item=212599,quest=73192}, -- RROW 3:197:432455
    ["3:198"]={spell=432455,item=212599,quest=79558}, -- RROW 3:198:432455
    ["4:688"]={spell=447195,item=223267,achievement=40702}, -- RROW 4:688:447195
    ["4:641"]={spell=448850,item=223286,achievement=40539}, -- RROW 4:641:448850
    ["2:428"]={spell=448934,item=223313,achievement=41201}, -- RROW 2:428:448934
    ["2:28"]={spell=449415,item=223572,achievement=40307}, -- RROW 2:28:449415
    ["2:94"]={spell=452779,item=224415,achievement=40438}, -- RROW 2:94:452779
    ["3:271"]={spell=463133,item=228760,achievement=40976}, -- RROW 3:271:463133
    ["3:213"]={spell=471538,item=232624}, -- RROW 3:213:471538
    ["4:660"]={spell=472752,item=232991,achievement=41133}, -- RROW 4:660:472752
    ["2:247"]={spell=473472,item=235515,achievement=40953}, -- RROW 2:247:473472
    ["2:429"]={spell=1218314,item=235709,achievement=41966}, -- RROW 2:429:1218314
    ["4:648"]={spell=1223191,item=237485,achievement=41980}, -- RROW 4:648:1223191
    ["3:210"]={spell=1226144,item=238739}, -- RROW 3:210:1226144
    ["4:659"]={spell=1233561,item=242734,quest=85460}, -- RROW 4:659:1233561
    ["4:700"]={spell=1243598,item=246736,achievement=61506,quest=95324}, -- RROW 4:700:1243598
    ["4:649"]={spell=1250578,item=250240,achievement=61017}, -- RROW 4:649:1250578
    ["4:735"]={spell=1253924,item=252011,achievement=62386}, -- RROW 4:735:1253924
    ["4:692"]={spell=1261296,item=257144,achievement=62190}, -- RROW 4:692:1261296
    ["4:736"]={spell=1261298,item=257145,achievement=61584}, -- RROW 4:736:1261298
    ["2:447"]={spell=1261338,item=257193,achievement=42703}, -- RROW 2:447:1261338
    ["2:103"]={spell=1261349,item=257199,achievement=61906}, -- RROW 2:103:1261349
    ["2:442"]={spell=1261362,item=257225}, -- RROW 2:442:1261362
    ["3:206"]={spell=1261668,item=257511}, -- RROW 3:206:1261668
    ["3:207"]={spell=1261671,item=257513}, -- RROW 3:207:1261671
    ["3:208"]={spell=1261677,item=257514}, -- RROW 3:208:1261677
    ["3:209"]={spell=1261681,item=257516}, -- RROW 3:209:1261681
    ["3:212"]={spell=1264184,item=258884}, -- RROW 3:212:1264184
    ["4:717"]={spell=1266703,item=260697,achievement=62385}, -- RROW 4:717:1266703
    ["4:695"]={spell=1270673,item=263579,achievement=61263}, -- RROW 4:695:1270673
    ["2:443"]={spell=1286606,item=269828}, -- RROW 2:443:1286606
    ["4:710"]={spell=1297224,item=275656,achievement=63359}, -- RROW 4:710:1297224
    ["2:108"]={spell=1297404,item=275657,achievement=63333}, -- RROW 2:108:1297404
    ["2:448"]={spell=1297407,item=275659}, -- RROW 2:448:1297407
    ["4:708"]={spell=1299965,item=276553,achievement=63653}, -- RROW 4:708:1299965
    ["4:707"]={spell=1300777,item=276801,achievement=63630}, -- RROW 4:707:1300777
    ["2:109"]={spell=1314715,item=283363,achievement=63715}, -- RROW 2:109:1314715
    ["3:268"]={spell=61465,item=43959}, -- RROW 3:268:61465
    ["3:276"]={spell=61465,item=43959}, -- RROW 3:276:61465
    ["3:269"]={spell=61467,item=44083}, -- RROW 3:269:61467
    ["3:277"]={spell=61467,item=44083}, -- RROW 3:277:61467
    ["3:267"]={spell=62048,item=186469}, -- RROW 3:267:62048
    ["3:275"]={spell=127158,item=87771}, -- RROW 3:275:127158
    ["1:100"]={spell=298367,item=174842}, -- RROW 1:100:298367
    ["4:521"]={spell=312753,item=180581}, -- RROW 4:521:312753
    ["2:300"]={spell=315847,item=174641}, -- RROW 2:300:315847
    ["2:352"]={spell=318051,item=180748}, -- RROW 2:352:318051
    ["4:514"]={spell=332457,item=182075}, -- RROW 4:514:332457
    ["2:343"]={spell=332466,item=181815}, -- RROW 2:343:332466
    ["2:370"]={spell=332882,item=180461}, -- RROW 2:370:332882
    ["4:520"]={spell=332905,item=180582}, -- RROW 4:520:332905
    ["2:353"]={spell=334366,item=180730}, -- RROW 2:353:334366
    ["1:131"]={spell=336036,item=181819}, -- RROW 1:131:336036
    ["4:511"]={spell=336042,item=182079}, -- RROW 4:511:336042
    ["2:342"]={spell=336045,item=182080}, -- RROW 2:342:336045
    ["4:512"]={spell=344228,item=184062}, -- RROW 4:512:344228
    ["4:497"]={spell=347250,item=186489}, -- RROW 4:497:347250
    ["1:129"]={spell=353263,item=186638}, -- RROW 1:129:353263
    ["4:528"]={spell=354353,item=186659}, -- RROW 4:528:354353
    ["4:499"]={spell=354357,item=186645}, -- RROW 4:499:354357
    ["4:500"]={spell=354360,item=186652}, -- RROW 4:500:354360
    ["4:498"]={spell=356501,item=187183}, -- RROW 4:498:356501
    ["4:597"]={spell=374090,item=192772}, -- RROW 4:597:374090
    ["4:626"]={spell=408647,item=205203}, -- RROW 4:626:408647
    ["3:266"]={spell=420097,item=208572}, -- RROW 3:266:420097
    ["2:419"]={spell=432610,item=212645}, -- RROW 2:419:432610
    ["2:431"]={spell=447189,item=223265}, -- RROW 2:431:447189
    ["4:643"]={spell=448941,item=223315}, -- RROW 4:643:448941
    ["4:682"]={spell=466026,item=229953}, -- RROW 4:682:466026
    ["4:681"]={spell=466027,item=229955}, -- RROW 4:681:466027
    ["2:439"]={spell=1218229,item=235700}, -- RROW 2:439:1218229
    ["2:438"]={spell=1218305,item=235705}, -- RROW 2:438:1218305
    ["2:436"]={spell=1218306,item=235706}, -- RROW 2:436:1218306
    ["2:437"]={spell=1218307,item=235707}, -- RROW 2:437:1218307
    ["4:651"]={spell=1240632,item=246067}, -- RROW 4:651:1240632
    ["4:650"]={spell=1241076,item=246160}, -- RROW 4:650:1241076
    ["4:701"]={spell=1243597,item=246735}, -- RROW 4:701:1243597
    ["4:702"]={spell=1253927,item=252012}, -- RROW 4:702:1253927
    ["4:719"]={spell=1261155,item=257085}, -- RROW 4:719:1261155
    ["4:691"]={spell=1261302,item=257147}, -- RROW 4:691:1261302
    ["4:731"]={spell=1261316,item=257152}, -- RROW 4:731:1261316
    ["4:690"]={spell=1261323,item=257156}, -- RROW 4:690:1261323
    ["4:732"]={spell=1261351,item=257200}, -- RROW 4:732:1261351
    ["4:720"]={spell=1266700,item=260635}, -- RROW 4:720:1266700
    ["4:716"]={spell=1299961,item=276549}, -- RROW 4:716:1299961
    ["4:715"]={spell=1300779,item=276803}, -- RROW 4:715:1300779
    ["1:9"]={spell=25953,item=21218}, -- RROW 1:9:25953
    ["1:11"]={spell=26054,item=21321}, -- RROW 1:11:26054
    ["1:12"]={spell=26055,item=21324}, -- RROW 1:12:26055
    ["1:10"]={spell=26056,item=21323}, -- RROW 1:10:26056
    ["1:24"]={spell=61465,item=43959}, -- RROW 1:24:61465
    ["1:25"]={spell=61467,item=44083}, -- RROW 1:25:61467
    ["1:103"]={spell=289083,item=166518}, -- RROW 1:103:289083
    ["1:26"]={spell=413922,item=206585}, -- RROW 1:26:413922
    ["5:518"]={spell=60118,item=44223,achievement=614}, -- RROW 5:518:60118
    ["5:519"]={spell=60119,item=44224,achievement=619}, -- RROW 5:519:60119
    ["5:664"]={spell=447160,item=223158,achievement=40097}, -- RROW 5:664:447160
    ["1:34"]={spell=63956,item=45801,achievement=12401}, -- RROW 1:34:63956
    ["1:33"]={spell=63963,item=45802,achievement=12401}, -- RROW 1:33:63963
    ["1:44"]={spell=72807,item=51955,achievement=4603}, -- RROW 1:44:72807
    ["1:43"]={spell=72808,item=51954,achievement=4602}, -- RROW 1:43:72808
    ["1:53"]={spell=97560,item=69230,achievement=5828}, -- RROW 1:53:97560
    ["1:56"]={spell=107844,item=77068,achievement=6169}, -- RROW 1:56:107844
    ["1:73"]={spell=136400,item=93662,achievement=8124}, -- RROW 1:73:136400
    ["1:76"]={spell=148392,item=104208,achievement=8454}, -- RROW 1:76:148392
    ["1:84"]={spell=186305,item=127140,achievement=10149}, -- RROW 1:84:186305
    ["1:101"]={spell=250735,item=163216,achievement=12806}, -- RROW 1:101:250735
    ["1:93"]={spell=253087,item=152815,achievement=11987}, -- RROW 1:93:253087
    ["1:102"]={spell=289101,item=166539,achievement=13315}, -- RROW 1:102:289101
    ["1:113"]={spell=290718,item=168830,achievement=13624}, -- RROW 1:113:290718
    ["1:106"]={spell=292419,item=167171,achievement=13687}, -- RROW 1:106:292419
    ["1:107"]={spell=316343,item=174861,achievement=14146}, -- RROW 1:107:316343
    ["1:117"]={spell=332903,item=182596,achievement=14355}, -- RROW 1:117:332903
    ["1:118"]={spell=339957,item=186653,achievement=15130}, -- RROW 1:118:339957
    ["1:130"]={spell=346554,item=186637,achievement=15178}, -- RROW 1:130:346554
    ["1:121"]={spell=359379,item=187675,achievement=15491}, -- RROW 1:121:359379
    ["1:134"]={spell=374275,item=192806,achievement=16355}, -- RROW 1:134:374275
    ["1:135"]={spell=408649,item=205205,achievement=18251}, -- RROW 1:135:408649
    ["1:136"]={spell=424474,item=210060,achievement=19349}, -- RROW 1:136:424474
    ["2:421"]={spell=424607,item=210142,achievement=19458}, -- RROW 2:421:424607
    ["2:384"]={spell=440444,item=217612,achievement=20501}, -- RROW 2:384:440444
    ["2:427"]={spell=1262886,item=258188,achievement=61451}, -- RROW 2:427:1262886
    ["4:487"]={spell=342335,item=183741}, -- RROW 4:487:342335
    ["5:674"]={spell=428013,item=229348}, -- RROW 5:674:428013
    ["1:162"]={spell=449264,item=225548}, -- RROW 1:162:449264
    ["1:173"]={spell=1300776,item=276804}, -- RROW 1:173:1300776
}

-- Exact local Argus rare sources; tracking flags are advisory, not proof of spawn or loot.
Data.felEggSources = {
    [830]={npc=126419,flag=48667,point={830,70.5,33.7},name="Naroua"},
    [882]={npc=126898,flag=48712,point={882,44.2,49.8},name="Sabuul"},
    [885]={npc=126208,flag=48812,point={885,64.3,48.2},name="Varga"},
}
-- Per-character ordered Kosumoth attunement; exterior approach coordinates.
Data.kosumothStages = {
    {flag=43715,point={646,37.2,71.8},detail="Speak with Drak'thul until the initial dialogue is exhausted."},
    {flag=43725,point={646,37.2,71.8},detail="Return the Weathered Relic to Drak'thul and continue his dialogue."},
    {flag=43727,point={646,37.2,71.8},detail="Continue the next Drak'thul dialogue."},
    {flag=43728,point={646,37.2,71.8},detail="Continue the next Drak'thul dialogue."},
    {flag=43729,point={646,37.2,71.8},detail="Finish the Drak'thul dialogue before beginning the orbs."},
    {flag=43730,point={630,38.0,37.4},detail="Orb 1: enter the shrub-hidden cave in Azsuna and interact with the orb inside."},
    {flag=43731,point={634,33.9,75.9},detail="Orb 2: enter the cave behind the tree in Stormheim; avoid or defeat the hostile ghost before interacting."},
    {flag=43732,point={641,41.5,81.3},detail="Orb 3: enter the Val'sharah cave, pass the rocks beside the small table and find the orb behind the servitor."},
    {flag=43733,point={646,29.2,78.4},detail="Orb 4: swim to the concealed Broken Shore cave; avoid damaging geysers."},
    {flag=43734,point={630,59.3,13.1},detail="Orb 5: find the Azsuna cavern among the crystals and inspect the round object inside."},
    {flag=43735,point={619,67.3,14.8},detail="Orb 6: underwater cave northeast of the Broken Isles, below the great white shark; confirm underwater access."},
    {flag=43736,point={650,55.8,38.5},detail="Orb 7: enter the shrub-hidden Highmountain cave, not the adjacent cave; inspect the skull."},
    {flag=43737,point={630,54.0,26.1},detail="Orb 8: enter the concealed Azsuna cave and find the orb among the plants."},
    {flag=43760,point={790,79.2,89.1},detail="Orb 9: outdoor Eye of Azshara shipwreck. Use underwater breathing if needed; enter below, work upward through openings, then descend to the kelp-hidden cavern."},
    {flag=43761,point={646,37.5,71.6},detail="Orb 10: interact with the orb behind Drak'thul and finish the conversation."},
}
-- Character-specific acquisition stage identities and candidate locations.
Data.blanchyStages = {
    {flag=62038,item=182581,count=8,name="Handful of Oats",points={{52,56.5,36.7}},detail="Search the farm for oat sacks."},
    {flag=62042,item=182585,count=1,name="Grooming Brush",points={{1525,63.4,61.8}},detail="Inspect Snickersnee's brush interaction."},
    {flag=62047,item=182595,count=4,name="Sturdy Horseshoe",points={{1525,61.2,69.4},{1525,63.2,65.7},{1525,64.2,58.4},{1525,65.1,74.1},{1525,68.1,68.8},{1525,70.3,59},{1525,74.5,57.8}},detail="Search roadsides; sweep all recorded horseshoe locations."},
    {flag=62049,item=182599,count=1,name="Bucket of Clean Water",points={{1525,63.3,61.6}},detail="Obtain the empty bucket, then fill it in actual water in Bastion or Ardenweald."},
    {flag=62048,item=182597,count=1,name="Comfortable Saddle Blanket",npc=171808,points={{1525,51.13,78.8}},detail="Inspect Ta'tru's rotating blanket cost."},
    {flag=62050,item=179271,count=3,name="Dredhollow Apple",npc=167815,points={{1525,40.8,46.6}},detail="Inspect Mims' current apple offer."},
}
Data.seethingOrbPoints = {{2133,25.2,44.8},{2133,26.8,47},{2133,27.7,49},{2133,28,51.3},{2133,28.7,55.3},{2133,29.1,42.5},{2133,29.9,48},{2133,30.2,40},{2133,31.2,51.9},{2133,32.7,52.2},{2133,34.4,45.7},{2133,35.7,48.8},{2133,35.8,41.4},{2133,36.2,44},{2133,37.6,46.7}}
Data.siesbargStages = {
    {flag=83627,name="The Beginning of Something Beautiful"},
    {flag=83719,item=225950,count=1500,name="Those Are Chitin Words",detail="Collect chitin from qualifying independently killable nerubians."},
    {flag=83720,item=226135,count=1000,name="Venom? More Like Get 'Em",detail="Collect venom from qualifying independently killable elite or rare nerubians."},
    {flag=83721,item=226136,count=500,name="A Small Ocean's Worth of Blood",detail="Collect blood from qualifying ascended nerubians; verify actual credit."},
    {flag=84246,name="Witnessing Brilliance"},
    {flag=83722,name="Consolation Flies"},
}
Data.thrayirKeys = {
    {flag=85800,item=232569,name="Cyclonic",rare=231357,rareFlag=85405,point={2369,32.7,73}},
    {flag=85799,item=232570,name="Turbulent",fragment=234327,count=3,point={2369,38.19,51.78},detail="Search ghost dirtpile (38.19,51.78), ghost cave (67.07,78.44), and ghost cave (52.39,38.59); individual fragment completion is not observed."},
    {flag=85802,item=232571,name="Whirling",rare=231368,rareFlag=85406,point={2375,37.9,76.1}},
    {flag=85801,item=232572,name="Torrential",fragment=234328,count=7,detail="Collect fragments from independently killable qualifying storm enemies."},
    {flag=85803,item=232573,name="Thunderous",fragment=232605,count=5,detail="Search eligible island treasure, including underwater chests outside the storm."},
}

Data.engineeringOptions = {{item=48933,map=114,label="Borean Tundra",option=38054},{item=48933,map=117,label="Howling Fjord",option=38055},{item=48933,map=119,label="Sholozar Basin",option=38056},{item=48933,map=118,label="Icecrown",option=38057},{item=48933,map=120,label="Storm Peaks",option=38058},{item=48933,map=125,label="Underground...",option=38059},{item=144341,map=630,label="Azsuna",option=46325},{item=144341,map=641,label="Val'sharah",option=46326},{item=144341,map=650,label="Highmountain",option=46327},{item=144341,map=634,label="Stormheim",option=46328},{item=144341,map=680,label="Suramar",option=46329},{item=112059,map=542,label="\"A jagged landscape\"",option=42586},{item=112059,map=535,label="\"A reddish-orange forest\"",option=42587},{item=112059,map=539,label="\"Shadows...\"",option=42588},{item=112059,map=552,label="\"Grassy plains\"",option=42589},{item=112059,map=543,label="\"Primal forest\"",option=42590},{item=112059,map=525,label="\"Lava and snow\"",option=42591},{item=172924,map=1670,label="Oribos, The Eternal City",option=51934},{item=172924,map=1533,label="Bastion, Home of the Kyrian",option=51935},{item=172924,map=1536,label="Maldraxxus, Citadel of the Necrolords",option=51936},{item=172924,map=1565,label="Ardenweald, Forest of the Night Fae",option=51937},{item=172924,map=1525,label="Revendreth, Court of the Venthyr",option=51938},{item=172924,map=1543,label="The Maw, Wasteland of the Damned",option=51939},{item=172924,map=1961,label="Korthia, City of Secrets",option=51941},{item=172924,map=1970,label="Zereth Mortis, Enlightened Haven",option=51942},{item=198156,map=1978,label="\"Carelessly leap into the portal, you daredevil\"",option=63907},{item=198156,map=2022,label="Waking Shores (random location)",option=63911},{item=198156,map=2023,label="Ohn'ahran Plains (random location)",option=63910},{item=198156,map=2024,label="Azure Span (random location)",option=63909},{item=198156,map=2025,label="Thaldraszus (random location)",option=63908},{item=198156,map=2151,label="Forbidden Reach (random location)",option=108016},{item=198156,map=2133,label="Zaralek Cavern (random location)",option=109715},{item=198156,map=2200,label="Emerald Dream (random location)",option=114080},{item=221966,map=2255,label="Azj-Kahet (random location)",option=122358},{item=221966,map=2215,label="Hallowfall (random location)",option=122359},{item=221966,map=2214,label="Ringing Deeps (random location)",option=122360},{item=221966,map=2248,label="Isle of Dorn (random location)",option=122361},{item=221966,map=2346,label="Undermine (random location)",option=131563},{item=221966,map=2274,label="\"Carelessly leap into the portal, you daredevil\"",option=122362},{item=248485,map=2405,label="Voidstorm",option=134978},{item=248485,map=2413,label="Harandar",option=134979},{item=248485,map=2437,label="Zul'Aman",option=134980},{item=248485,map=2395,label="Eversong Woods",option=134981},{item=248485,map=2537,label="\"Leap first and worry about the consequences later!\"",option=134982}}

-- TT-132: independently checked outdoor rare-pool visit facts. These are
-- route approach points, not predictions of live spawn or guaranteed solo/loot eligibility.
-- Sources: Wowhead Midnight zone rare guides, Forbidden Reach rare guide,
-- Method Coiled Isle rare guide, and Wowhead Cursed Surges guide.
-- NPC/visit quest cross-check: public factual records in kemayo/wow-handynotes-midnight
-- a16c496a639dec6b65f2fcf66858857b24565d10 (zones/EversongWoods.lua,
-- Harandar.lua, Zulaman.lua, Voidstorm.lua, CoiledIsle.lua) and
-- kemayo/wow-handynotes-dragonflight 44fe9fc740240ab28ea2ff9a2df0603453d84197
-- (zones/ForbiddenReach.lua; the 74336-74351 daily visit quests).
-- Quest completion defers a visit, not proof of an item-specific loot lockout.
-- No RareScanner source, runtime interface, or settings are incorporated.
-- TT-132: individual loot flags are separate from reputation/visit evidence.
-- Midnight daily flags matched independently to NPC loot records in HandyNotes
-- EversongWoods 99d66701, Voidstorm 89223915, Harandar a5ef3885,
-- Zulaman 19565f1d and CoiledIsle e9cab4fa. Daily shared mount loot is
-- documented in zone collection guides. Event-specific records require a
-- living matching local target; Forbidden Reach mount reset is unresolved.
Data.rarePoolVisits = {
    [2151]={
        [200537]={name="Gahz'raxes",point={2151,26.7,41.4},visitFlag=74337,note="Underwater cave.",lootReset="unknown"},
        [200579]={name="Ishyra",point={2151,41,14.4},visitFlag=74338,lootReset="unknown"},
        [200584]={name="Vraken the Hunter",point={2151,58.2,48.3},visitFlag=74336,lootReset="unknown"},
        [200600]={name="Reisa the Drowned",point={2151,47.7,20.7},visitFlag=74339,lootReset="unknown"},
        [200610]={name="Duzalgor",point={2151,36.8,32.5},visitFlag=74340,note="Cave approach; obtain the antidote if required.",lootReset="unknown"},
        [200681]={name="Bonesifter Marwak",point={2151,43.7,61.2},visitFlag=74341,lootReset="unknown"},
        [200717]={name="Galakhad",point={2151,44.7,79.4},visitFlag=74342,lootReset="unknown"},
        [200721]={name="Grugoth the Hullcrusher",point={2151,43.9,90.5},visitFlag=74343,lootReset="unknown"},
        [200885]={name="Lady Shaz'ra",point={2151,59.7,58.8},visitFlag=74344,lootReset="unknown"},
        [200904]={name="Veltrax",point={2151,73,67.4},visitFlag=74345,lootReset="unknown"},
        [200911]={name="Volcanakk",point={2151,74.5,54.6},visitFlag=74351,note="Cave approach.",lootReset="unknown"},
        [200956]={name="Ookbeard",point={2151,36.7,12.2},visitFlag=74349,lootReset="unknown"},
        [200960]={name="Warden Entrix",point={2151,51.9,59.4},visitFlag=74348,note="War Creche entrance; find the rare inside.",lootReset="unknown"},
        [200978]={name="Pyrachniss",point={2151,51.7,72.8},visitFlag=74350,note="War Creche interior; verify the accessible route.",lootReset="unknown"},
        [201013]={name="Wyrmslayer Angvardi",point={2151,61.7,34},visitFlag=74347,lootReset="unknown"},
        [201181]={name="Mad-Eye Carrey",point={2151,67.9,45.3},visitFlag=74346,lootReset="unknown"},
        [203353]={name="Loot Specialist",point={2151,43.7,61.2},note="General zone approach only; this NPC roams. No exact visit flag established.",lootReset="unknown"},
    },
    [2395]={
        [240129]={name="Overfester Hydra",point={2395,54.7,60.2},lootReset="daily",lootFlag=92392},
        [246332]={name="Warden of Weeds",point={2395,51.4,75},lootReset="daily",lootFlag=91280},
        [246633]={name="Harried Hawkstrider",point={2395,44.8,78.5},lootReset="daily",lootFlag=91315},
        [250582]={name="Bloated Snapdragon",point={2395,37.7,64.3},lootReset="daily",lootFlag=92366},
        [250683]={name="Coralfang",point={2395,36.3,36.4},lootReset="daily",lootFlag=92389},
        [250719]={name="Cre'van",point={2395,63,48.8},lootReset="daily",lootFlag=92391},
        [250754]={name="Lady Liminus",point={2395,36.7,77.2},lootReset="daily",lootFlag=92393},
        [250780]={name="Waverly",point={2395,34.8,21},lootReset="daily",lootFlag=92395,note="Interact with the nearby sunflower if required."},
        [250806]={name="Lost Guardian",point={2395,59.1,79.2},lootReset="daily",lootFlag=92399},
        [250826]={name="Banuran",point={2395,56.4,77.6},lootReset="daily",lootFlag=92403},
        [250841]={name="Bad Zed",point={2395,49,87.8},lootReset="daily",lootFlag=92404},
        [250876]={name="Terrinor",point={2395,40.4,85.3},lootReset="daily",lootFlag=92409},
        [255302]={name="Duskburn",point={2395,42.4,69.1},lootReset="daily",lootFlag=93550},
        [255329]={name="Malfunctioning Construct",point={2395,51.7,46},lootReset="daily",lootFlag=93555},
        [255348]={name="Dame Bloodshed",point={2395,45.9,39},lootReset="daily",lootFlag=93561},
    },
    [2405]={
        [238498]={name="Territorial Voidscythe",point={2405,34,82.2},lootReset="daily",lootFlag=91050},
        [241443]={name="Tremora",point={2405,36.3,83.7},lootReset="daily",lootFlag=91048,note="Tunnel approach."},
        [244272]={name="Sundereth the Caller",point={2405,29.5,50.1},lootReset="daily",lootFlag=90805},
        [245044]={name="Nightbrood",point={2405,40.2,41.2},lootReset="daily",lootFlag=91051},
        [245182]={name="Eruundi",point={2444,41.3,89.8},visitFlag=91047,note="Slayer's Rise; verify PvP-area access.",pvp=true,lootReset="excluded"},
        [256770]={name="Bilemaw the Gluttonous",point={2405,35.5,50.2},lootReset="daily",lootFlag=93884},
        [256808]={name="Ravengerus",point={2405,48.8,53.2},lootReset="daily",lootFlag=93895,note="Rare elite; group may be needed."},
        [256821]={name="Far'thana the Mad",point={2405,53.9,62.7},lootReset="daily",lootFlag=93896,note="Rare elite; group may be needed."},
        [256922]={name="Screammaxa the Matriarch",point={2405,43.7,51.5},lootReset="daily",lootFlag=93966},
        [256923]={name="Bane of the Vilebloods",point={2405,47.1,80.6},lootReset="daily",lootFlag=93946,note="Cave approach."},
        [256924]={name="Aeonelle Blackstar",point={2405,39.2,63.9},lootReset="daily",lootFlag=93944,note="Cave approach."},
        [256925]={name="Lotus Darkblossom",point={2405,37.9,71.8},lootReset="daily",lootFlag=93947},
        [256926]={name="Queen o' War",point={2405,55.7,79.5},lootReset="daily",lootFlag=93934},
        [257027]={name="Rakshur the Bonegrinder",point={2444,46.4,40.9},visitFlag=93953,note="Forced PvP area.",pvp=true,lootReset="excluded"},
        [257199]={name="Hardin Steellock",point={2444,28.5,56.8},visitFlag=94461,note="Faction/PvP encounter.",pvp=true,lootReset="excluded"},
        [257231]={name="Gar'chak Skullcleave",point={2444,69.7,77.3},visitFlag=94461,note="Faction/PvP encounter.",pvp=true,lootReset="excluded"},
        [248068]={name="Nullspiral",point={2405,29.8,68},lootReset="event_daily",lootFlag=94460,note="Stormarion Assault rare; verify event and group availability."},
        [248459]={name="The Many-Broken",point={2405,28.8,70.2},lootReset="event_daily",lootFlag=94458,note="Stormarion Assault rare; verify event and group availability."},
        [248700]={name="Abysslick",point={2405,28.2,66},lootReset="event_daily",lootFlag=94462,note="Stormarion Assault rare; verify event and group availability."},
        [248791]={name="Voidseer Orivane",point={2405,30,69.2},lootReset="event_daily",lootFlag=94459,note="Stormarion Assault rare; verify event and group availability."},
        [248823]={name="Blackcore",point={2405,24.7,67.9},lootReset="event_daily",lootFlag=94463,note="Stormarion Assault rare; verify event, summon items and group availability."},
    },
    [2413]={
        [248741]={name="Rhazul",point={2413,51.2,45.3},lootReset="daily",lootFlag=91832},
        [249844]={name="Chironex",point={2413,68,40.3},lootReset="daily",lootFlag=92137},
        [249849]={name="Ha'kalawe",point={2413,67.7,62.3},lootReset="daily",lootFlag=92142},
        [249902]={name="Tallcap the Truthspreader",point={2413,72.6,69.3},lootReset="daily",lootFlag=92148},
        [249962]={name="Queen Lashtongue",point={2413,59.9,46.8},lootReset="daily",lootFlag=92154},
        [249997]={name="Chlorokyll",point={2413,64.9,48.1},lootReset="daily",lootFlag=92161},
        [250086]={name="Stumpy",point={2413,65.7,32.8},lootReset="daily",lootFlag=92168,note="Rare elite; group may be needed."},
        [250180]={name="Serrasa",point={2413,56.8,34.2},lootReset="daily",lootFlag=92170},
        [250226]={name="Mindrot",point={2413,46.4,32.8},lootReset="daily",lootFlag=92172},
        [250231]={name="Dracaena",point={2413,40.7,43},lootReset="daily",lootFlag=92176},
        [250246]={name="Treetop",point={2413,36.6,75.2},lootReset="daily",lootFlag=92183},
        [250317]={name="Oro'ohna",point={2413,28.1,81.8},lootReset="daily",lootFlag=92190,note="Rare elite; group may be needed."},
        [250321]={name="Pterrock",point={2413,27.2,70.2},lootReset="daily",lootFlag=92191},
        [250347]={name="Ahl'ua'huhi",point={2413,39.7,60.7},lootReset="daily",lootFlag=92193},
        [250358]={name="Annulus the Worldshaker",point={2413,44.5,16.1},lootReset="daily",lootFlag=92194,note="Rare elite; group may be needed."},
    },
    [2437]={
        [242023]={name="Necrohexxer Raz'ka",point={2437,34.4,33},lootReset="daily",lootFlag=89569},
        [242024]={name="The Snapping Scourge",point={2437,51.9,18.8},lootReset="daily",lootFlag=89570},
        [242025]={name="Skullcrusher Harak",point={2437,51.8,72.9},lootReset="daily",lootFlag=89571},
        [242026]={name="Elder Oaktalon",point={2437,33.7,89},lootReset="daily",lootFlag=89572},
        [242027]={name="Depthborn Eelamental",point={2437,47.7,20.5},lootReset="daily",lootFlag=89573},
        [242028]={name="Lightwood Borer",point={2437,28.8,24.5},lootReset="daily",lootFlag=89575},
        [242031]={name="Spinefrill",point={2437,30.6,44.6},lootReset="daily",lootFlag=89578},
        [242032]={name="Oophaga",point={2437,46.6,51.3},lootReset="daily",lootFlag=89579},
        [242033]={name="Tiny Vermin",point={2437,47.8,34.4},lootReset="daily",lootFlag=89580},
        [242034]={name="Voidtouched Crustacean",point={2437,21.5,70.5},lootReset="daily",lootFlag=89581},
        [242035]={name="The Devouring Invader",point={2437,39.6,21},lootReset="daily",lootFlag=89583,note="Cave approach."},
        [245691]={name="The Decaying Diamondback",point={2437,46.4,43.4},lootReset="daily",lootFlag=91072,note="Rare elite; verify summon and group requirements."},
        [245692]={name="Ash'an the Empowered",point={2437,45.3,41.7},lootReset="daily",lootFlag=91073,note="Rare elite; group may be needed."},
        [245975]={name="Mrrlokk",point={2437,50.9,65.2},lootReset="daily",lootFlag=91174},
        [247976]={name="Poacher Rav'ik",point={2437,39,50.2},lootReset="daily",lootFlag=91634,note="Trigger the trap if required."},
    },
    [2512]={
        [256631]={name="Big Mon",point={2512,70,63.4},lootReset="daily",lootFlag=93829},
        [257906]={name="Coin-Eye Skully",point={2512,57.3,66.1},lootReset="daily",lootFlag=94619},
        [258916]={name="Garsecg",point={2512,69.5,44.8},lootReset="daily",lootFlag=94856},
        [258920]={name="Nar'zira",point={2512,52.4,43.1},lootReset="daily",lootFlag=94860,note="Tomb entrance."},
        [261109]={name="Sss'alik",point={2512,57.3,40.5},lootReset="daily",lootFlag=95447},
        [261142]={name="Destra",point={2512,52.1,32.3},lootReset="daily",lootFlag=95452},
        [263456]={name="Szarith the Fanged",point={2613,39.6,27.2},lootReset="daily",lootFlag=96030,note="Inside the Underbelly of the Vaults of Atal'Utek; verify access."},
        [264854]={name="Farthik the Plunderer",point={2512,53.8,72},lootReset="daily",lootFlag=96491,note="Interact with the unguarded chest if required."},
        [265237]={name="Lockjaw",point={2512,31.6,56.8},lootReset="daily",lootFlag=96456},
        [265262]={name="Hisstara",point={2512,43.9,50.9},lootReset="daily",lootFlag=96464},
        [268049]={name="Siltmouth",point={2512,50,69.1},lootReset="daily",lootFlag=97112},
        [268090]={name="Kari'zah the Forgotten",point={2512,24.9,73.5},lootReset="daily",lootFlag=97122},
        [255087]={name="Malformed Leviathan",point={2512,46.9,62.2},lootReset="event_daily",lootFlag=93673,note="Cursed Surge boss; check current event and group availability."},
        [255088]={name="Looming Mutagenitor",point={2512,26.7,64.8},lootReset="event_daily",lootFlag=93718,note="Cursed Surge boss; check current event and group availability."},
        [255927]={name="Venom Lancer Ori'kassi",point={2512,67.6,77.8},lootReset="event_daily",lootFlag=93722,note="Cursed Surge boss; check current event and group availability."},
        [257863]={name="Vassti, the Exalted Broodmother",point={2512,45.2,28.6},lootReset="event_daily",lootFlag=93676,note="Cursed Surge boss; check current event and group availability."},
        [258254]={name="Ss'akrithos",point={2512,71.2,31.3},lootReset="event_daily",lootFlag=93715,note="Cursed Surge boss; check current event and group availability."},
    },
}
