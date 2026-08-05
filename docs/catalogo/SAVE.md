# Estado persistido

Gerado por `tools/catalogar_economia.py` a partir do `shared_state` recem-criado, ou seja: **os valores abaixo sao o estado inicial de um jogador novo**. Dois niveis de profundidade.

Serve para responder o que falta num save antigo quando um campo novo aparece — `StateMerge` preenche o que faltar, e esta arvore diz com o que.

```
accountCreatedAt                   number = 1783696295
arena                              tabela(4)
  attemptsToday                    number = 0
  date                             texto "2026-07-14"
  rank                             number = 4561
  winsToday                        number = 5
bellyMarket                        tabela(1)
  claimed                          tabela(3)
campaign                           tabela(2)
  cleared                          tabela(0)
  unlockedIndex                    number = 1
charEquip                          tabela(4)
charProgress                       tabela(471)
characterLocks                     tabela(0)
characterShards                    tabela(249)
chat                               tabela(1)
  messages                         tabela(4)
dailyLogin                         tabela(3)
  dayIndex                         number = 0
  lastClaimDate                    texto "2026-07-15"
  weekKey                          texto "account-W2"
equipmentInstances                 tabela(3)
  items                            tabela(406)
    gear:1                         tabela(4)
    gear:10                        tabela(3)
    gear:100                       tabela(3)
    gear:101                       tabela(3)
    gear:102                       tabela(3)
    gear:103                       tabela(3)
    gear:104                       tabela(3)
    gear:105                       tabela(3)
    gear:106                       tabela(3)
    gear:107                       tabela(3)
    gear:108                       tabela(3)
    gear:109                       tabela(3)
    gear:11                        tabela(3)
    gear:110                       tabela(3)
    gear:111                       tabela(3)
    gear:112                       tabela(3)
    gear:113                       tabela(3)
    gear:114                       tabela(3)
    gear:115                       tabela(3)
    gear:116                       tabela(3)
    gear:117                       tabela(3)
    gear:118                       tabela(3)
    gear:119                       tabela(3)
    gear:12                        tabela(3)
    gear:120                       tabela(3)
    gear:121                       tabela(3)
    gear:122                       tabela(3)
    gear:123                       tabela(3)
    gear:124                       tabela(3)
    gear:125                       tabela(3)
    gear:126                       tabela(3)
    gear:127                       tabela(3)
    gear:128                       tabela(3)
    gear:129                       tabela(3)
    gear:13                        tabela(3)
    gear:130                       tabela(3)
    gear:131                       tabela(3)
    gear:132                       tabela(3)
    gear:133                       tabela(3)
    gear:134                       tabela(3)
    gear:135                       tabela(3)
    gear:136                       tabela(3)
    gear:137                       tabela(3)
    gear:138                       tabela(3)
    gear:139                       tabela(3)
    gear:14                        tabela(3)
    gear:140                       tabela(3)
    gear:141                       tabela(3)
    gear:142                       tabela(3)
    gear:143                       tabela(3)
    gear:144                       tabela(3)
    gear:145                       tabela(3)
    gear:146                       tabela(3)
    gear:147                       tabela(3)
    gear:148                       tabela(3)
    gear:149                       tabela(3)
    gear:15                        tabela(3)
    gear:150                       tabela(3)
    gear:151                       tabela(3)
    gear:152                       tabela(3)
    gear:153                       tabela(3)
    gear:154                       tabela(3)
    gear:155                       tabela(3)
    gear:156                       tabela(3)
    gear:157                       tabela(3)
    gear:158                       tabela(3)
    gear:159                       tabela(3)
    gear:16                        tabela(3)
    gear:160                       tabela(3)
    gear:161                       tabela(3)
    gear:162                       tabela(3)
    gear:163                       tabela(3)
    gear:164                       tabela(3)
    gear:165                       tabela(3)
    gear:166                       tabela(3)
    gear:167                       tabela(3)
    gear:168                       tabela(3)
    gear:169                       tabela(3)
    gear:17                        tabela(3)
    gear:170                       tabela(3)
    gear:171                       tabela(3)
    gear:172                       tabela(3)
    gear:173                       tabela(3)
    gear:174                       tabela(3)
    gear:175                       tabela(3)
    gear:176                       tabela(3)
    gear:177                       tabela(3)
    gear:178                       tabela(3)
    gear:179                       tabela(3)
    gear:18                        tabela(3)
    gear:180                       tabela(3)
    gear:181                       tabela(3)
    gear:182                       tabela(3)
    gear:183                       tabela(3)
    gear:184                       tabela(3)
    gear:185                       tabela(3)
    gear:186                       tabela(3)
    gear:187                       tabela(3)
    gear:188                       tabela(3)
    gear:189                       tabela(3)
    gear:19                        tabela(3)
    gear:190                       tabela(3)
    gear:191                       tabela(3)
    gear:192                       tabela(3)
    gear:193                       tabela(3)
    gear:194                       tabela(3)
    gear:195                       tabela(3)
    gear:196                       tabela(3)
    gear:197                       tabela(3)
    gear:198                       tabela(3)
    gear:199                       tabela(3)
    gear:2                         tabela(4)
    gear:20                        tabela(3)
    gear:200                       tabela(3)
    gear:201                       tabela(3)
    gear:202                       tabela(3)
    gear:203                       tabela(3)
    gear:204                       tabela(3)
    gear:205                       tabela(3)
    gear:206                       tabela(3)
    gear:207                       tabela(3)
    gear:208                       tabela(3)
    gear:209                       tabela(3)
    gear:21                        tabela(3)
    gear:210                       tabela(3)
    gear:211                       tabela(3)
    gear:212                       tabela(3)
    gear:213                       tabela(3)
    gear:214                       tabela(3)
    gear:215                       tabela(3)
    gear:216                       tabela(3)
    gear:217                       tabela(3)
    gear:218                       tabela(3)
    gear:219                       tabela(3)
    gear:22                        tabela(3)
    gear:220                       tabela(3)
    gear:221                       tabela(3)
    gear:222                       tabela(3)
    gear:223                       tabela(3)
    gear:224                       tabela(3)
    gear:225                       tabela(3)
    gear:226                       tabela(3)
    gear:227                       tabela(3)
    gear:228                       tabela(3)
    gear:229                       tabela(3)
    gear:23                        tabela(3)
    gear:230                       tabela(3)
    gear:231                       tabela(3)
    gear:232                       tabela(3)
    gear:233                       tabela(3)
    gear:234                       tabela(3)
    gear:235                       tabela(3)
    gear:236                       tabela(3)
    gear:237                       tabela(3)
    gear:238                       tabela(3)
    gear:239                       tabela(3)
    gear:24                        tabela(3)
    gear:240                       tabela(3)
    gear:241                       tabela(3)
    gear:242                       tabela(3)
    gear:243                       tabela(3)
    gear:244                       tabela(3)
    gear:245                       tabela(3)
    gear:246                       tabela(3)
    gear:247                       tabela(3)
    gear:248                       tabela(3)
    gear:249                       tabela(3)
    gear:25                        tabela(3)
    gear:250                       tabela(3)
    gear:251                       tabela(3)
    gear:252                       tabela(3)
    gear:253                       tabela(3)
    gear:254                       tabela(3)
    gear:255                       tabela(3)
    gear:256                       tabela(3)
    gear:257                       tabela(3)
    gear:258                       tabela(3)
    gear:259                       tabela(3)
    gear:26                        tabela(3)
    gear:260                       tabela(3)
    gear:261                       tabela(3)
    gear:262                       tabela(3)
    gear:263                       tabela(3)
    gear:264                       tabela(3)
    gear:265                       tabela(3)
    gear:266                       tabela(3)
    gear:267                       tabela(3)
    gear:268                       tabela(3)
    gear:269                       tabela(3)
    gear:27                        tabela(3)
    gear:270                       tabela(3)
    gear:271                       tabela(3)
    gear:272                       tabela(3)
    gear:273                       tabela(3)
    gear:274                       tabela(3)
    gear:275                       tabela(3)
    gear:276                       tabela(3)
    gear:277                       tabela(3)
    gear:278                       tabela(3)
    gear:279                       tabela(3)
    gear:28                        tabela(3)
    gear:280                       tabela(3)
    gear:281                       tabela(3)
    gear:282                       tabela(3)
    gear:283                       tabela(3)
    gear:284                       tabela(3)
    gear:285                       tabela(3)
    gear:286                       tabela(3)
    gear:287                       tabela(3)
    gear:288                       tabela(3)
    gear:289                       tabela(3)
    gear:29                        tabela(3)
    gear:290                       tabela(3)
    gear:291                       tabela(3)
    gear:292                       tabela(3)
    gear:293                       tabela(3)
    gear:294                       tabela(3)
    gear:295                       tabela(3)
    gear:296                       tabela(3)
    gear:297                       tabela(3)
    gear:298                       tabela(3)
    gear:299                       tabela(3)
    gear:3                         tabela(4)
    gear:30                        tabela(3)
    gear:300                       tabela(3)
    gear:301                       tabela(3)
    gear:302                       tabela(3)
    gear:303                       tabela(3)
    gear:304                       tabela(3)
    gear:305                       tabela(3)
    gear:306                       tabela(3)
    gear:307                       tabela(3)
    gear:308                       tabela(3)
    gear:309                       tabela(3)
    gear:31                        tabela(3)
    gear:310                       tabela(3)
    gear:311                       tabela(3)
    gear:312                       tabela(3)
    gear:313                       tabela(3)
    gear:314                       tabela(3)
    gear:315                       tabela(3)
    gear:316                       tabela(3)
    gear:317                       tabela(3)
    gear:318                       tabela(3)
    gear:319                       tabela(3)
    gear:32                        tabela(3)
    gear:320                       tabela(3)
    gear:321                       tabela(3)
    gear:322                       tabela(3)
    gear:323                       tabela(3)
    gear:324                       tabela(3)
    gear:325                       tabela(3)
    gear:326                       tabela(3)
    gear:327                       tabela(3)
    gear:328                       tabela(3)
    gear:329                       tabela(3)
    gear:33                        tabela(3)
    gear:330                       tabela(3)
    gear:331                       tabela(3)
    gear:332                       tabela(3)
    gear:333                       tabela(3)
    gear:334                       tabela(3)
    gear:335                       tabela(3)
    gear:336                       tabela(3)
    gear:337                       tabela(3)
    gear:338                       tabela(3)
    gear:339                       tabela(3)
    gear:34                        tabela(3)
    gear:340                       tabela(3)
    gear:341                       tabela(3)
    gear:342                       tabela(3)
    gear:343                       tabela(3)
    gear:344                       tabela(3)
    gear:345                       tabela(3)
    gear:346                       tabela(3)
    gear:347                       tabela(3)
    gear:348                       tabela(3)
    gear:349                       tabela(3)
    gear:35                        tabela(3)
    gear:350                       tabela(3)
    gear:351                       tabela(3)
    gear:352                       tabela(3)
    gear:353                       tabela(3)
    gear:354                       tabela(3)
    gear:355                       tabela(3)
    gear:356                       tabela(3)
    gear:357                       tabela(3)
    gear:358                       tabela(3)
    gear:359                       tabela(3)
    gear:36                        tabela(3)
    gear:360                       tabela(3)
    gear:361                       tabela(3)
    gear:362                       tabela(3)
    gear:363                       tabela(3)
    gear:364                       tabela(3)
    gear:365                       tabela(3)
    gear:366                       tabela(3)
    gear:367                       tabela(3)
    gear:368                       tabela(3)
    gear:369                       tabela(3)
    gear:37                        tabela(3)
    gear:370                       tabela(3)
    gear:371                       tabela(3)
    gear:372                       tabela(3)
    gear:373                       tabela(3)
    gear:374                       tabela(3)
    gear:375                       tabela(3)
    gear:376                       tabela(3)
    gear:377                       tabela(3)
    gear:378                       tabela(3)
    gear:379                       tabela(3)
    gear:38                        tabela(3)
    gear:380                       tabela(3)
    gear:381                       tabela(3)
    gear:382                       tabela(3)
    gear:383                       tabela(3)
    gear:384                       tabela(3)
    gear:385                       tabela(3)
    gear:386                       tabela(3)
    gear:387                       tabela(3)
    gear:388                       tabela(3)
    gear:389                       tabela(3)
    gear:39                        tabela(3)
    gear:390                       tabela(3)
    gear:391                       tabela(3)
    gear:392                       tabela(3)
    gear:393                       tabela(3)
    gear:394                       tabela(3)
    gear:395                       tabela(3)
    gear:396                       tabela(3)
    gear:397                       tabela(3)
    gear:398                       tabela(3)
    gear:399                       tabela(3)
    gear:4                         tabela(4)
    gear:40                        tabela(3)
    gear:400                       tabela(3)
    gear:401                       tabela(3)
    gear:402                       tabela(5)
    gear:403                       tabela(5)
    gear:404                       tabela(5)
    gear:405                       tabela(5)
    gear:406                       tabela(5)
    gear:41                        tabela(3)
    gear:42                        tabela(3)
    gear:43                        tabela(3)
    gear:44                        tabela(3)
    gear:45                        tabela(3)
    gear:46                        tabela(3)
    gear:47                        tabela(3)
    gear:48                        tabela(3)
    gear:49                        tabela(3)
    gear:5                         tabela(4)
    gear:50                        tabela(3)
    gear:51                        tabela(3)
    gear:52                        tabela(3)
    gear:53                        tabela(3)
    gear:54                        tabela(3)
    gear:55                        tabela(3)
    gear:56                        tabela(3)
    gear:57                        tabela(3)
    gear:58                        tabela(3)
    gear:59                        tabela(3)
    gear:6                         tabela(4)
    gear:60                        tabela(3)
    gear:61                        tabela(3)
    gear:62                        tabela(3)
    gear:63                        tabela(3)
    gear:64                        tabela(3)
    gear:65                        tabela(3)
    gear:66                        tabela(3)
    gear:67                        tabela(3)
    gear:68                        tabela(3)
    gear:69                        tabela(3)
    gear:7                         tabela(4)
    gear:70                        tabela(3)
    gear:71                        tabela(3)
    gear:72                        tabela(3)
    gear:73                        tabela(3)
    gear:74                        tabela(3)
    gear:75                        tabela(3)
    gear:76                        tabela(3)
    gear:77                        tabela(3)
    gear:78                        tabela(3)
    gear:79                        tabela(3)
    gear:8                         tabela(3)
    gear:80                        tabela(3)
    gear:81                        tabela(3)
    gear:82                        tabela(3)
    gear:83                        tabela(3)
    gear:84                        tabela(3)
    gear:85                        tabela(3)
    gear:86                        tabela(3)
    gear:87                        tabela(3)
    gear:88                        tabela(3)
    gear:89                        tabela(3)
    gear:9                         tabela(3)
    gear:90                        tabela(3)
    gear:91                        tabela(3)
    gear:92                        tabela(3)
    gear:93                        tabela(3)
    gear:94                        tabela(3)
    gear:95                        tabela(3)
    gear:96                        tabela(3)
    gear:97                        tabela(3)
    gear:98                        tabela(3)
    gear:99                        tabela(3)
  nextId                           number = 407
  version                          number = 1
eventState                         tabela(10)
  date                             texto "2026-07-24"
  dice                             tabela(1)
    used                           number = 0
  eggs                             tabela(1)
    used                           number = 0
  find                             tabela(1)
    used                           number = 0
  hammer                           tabela(1)
    used                           number = 0
  hilo                             tabela(1)
    used                           number = 0
  luckycat                         tabela(1)
    used                           number = 0
  roulette                         tabela(1)
    used                           number = 0
  rps                              tabela(1)
    used                           number = 0
  treasure                         tabela(1)
    used                           number = 0
events                             tabela(3)
  loginDayClaimed                  tabela(7)
  taskClaimed                      tabela(4)
  taskProgress                     tabela(4)
    battlesFought                  number = 1
    energySpent                    number = 120
    itemsOpened                    number = 3
    recruitsDone                   number = 70
explore                            tabela(2)
  date                             texto "2026-07-16"
  searchesUsed                     number = 0
factionWar                         tabela(3)
  honor                            number = 0
  kills                            number = 0
  supply                           number = 6000
formation                          tabela(2)
  selectedIds                      tabela(6)
  slots                            tabela(6)
friends                            tabela(2)
  giftClaimed                      tabela(4)
  giftDate                         texto "2026-07-14"
gachaPity                          tabela(2)
  luckAccumulated                  number = 150
  rollsSinceRare                   number = 1
guild                              tabela(6)
  date                             texto ""
  dungeonAttemptsUsed              number = 0
  energySlotsUnlocked              number = 4
  redEnvelopeClaimed               boolean = false
  warPoints                        number = 0
  warRoundsUsed                    number = 0
inventory                          tabela(226)
  artifact_003                     number = 0
  chest_bronze                     number = 0
  chest_gift                       number = 1
  chest_gold                       number = 0
  chest_premium                    number = 1
  chest_silver                     number = 0
  fga_adamantite_ingot             number = 6
  fga_adventurer_backpack          number = 0
  fga_ai_backpack                  number = 1
  fga_ai_key                       number = 1
  fga_ai_open_book                 number = 2
  fga_ai_saloon_door               number = 1
  fga_alchemist_codex              number = 1
  fga_amethyst_gem                 number = 6
  fga_amethyst_ring                number = 1
  fga_ammo_pouch                   number = 1
  fga_ancient_crypt_key            number = 1
  fga_ancient_root                 number = 2
  fga_angel_ring                   number = 2
  fga_antidote_potion              number = 2
  fga_apple_tart                   number = 3
  fga_barbarian_helmet             number = 2
  fga_battle_plan                  number = 4
  fga_bestiary                     number = 1
  fga_bitter_root                  number = 1
  fga_blood_draught                number = 3
  fga_bone_armor                   number = 0
  fga_bone_earring                 number = 0
  fga_ceramic_jar                  number = 0
  fga_chain_boots                  number = 2
  fga_chain_gloves                 number = 0
  fga_chainmail_armor              number = 2
  fga_champion_belt                number = 2
  fga_charcoal_chunk               number = 6
  fga_citrine_gem                  number = 5
  fga_clockwork_key                number = 3
  fga_component_pouch              number = 1
  fga_contract_scroll              number = 4
  fga_cooked_fish                  number = 6
  fga_cooking_pan                  number = 1
  fga_crab_plate                   number = 4
  fga_crystal_bracers              number = 2
  fga_curse_cleanse_potion         number = 8
  fga_cursed_armor_set             number = 1
  fga_cursed_belt                  number = 1
  fga_cursed_doll                  number = 1
  fga_cursed_shield_armor          number = 0
  fga_darkwood_log                 number = 3
  fga_deep_eel                     number = 3
  fga_diamond_gem                  number = 1
  fga_dragon_key                   number = 3
  fga_dragon_scale_armor           number = 0
  fga_dragon_scale_armor_set       number = 1
  fga_dragon_scale_boots           number = 1
  fga_dragonfire_phial             number = 6
  fga_dried_fruit_pouch            number = 0
  fga_earthroot                    number = 6
  fga_emerald_gem                  number = 4
  fga_emerald_ring                 number = 2
  fga_fire_bomb                    number = 0
  fga_fire_dagger                  number = 1
  fga_fireproof_gloves             number = 0
  fga_frost_chest_armor            number = 2
  fga_garnet_gem                   number = 3
  fga_garnet_ring                  number = 2
  fga_gem_display_case             number = 2
  fga_gem_pouch                    number = 1
  fga_glass_dagger                 number = 2
  fga_gold_coins                   number = 0
  fga_gold_earring                 number = 0
  fga_gold_ingot                   number = 6
  fga_golden_carp                  number = 5
  fga_golden_idol                  number = 2
  fga_hardtack_biscuits            number = 3
  fga_health_potion                number = 7
  fga_heavy_crossbow               number = 0
  fga_holy_shield_armor            number = 1
  fga_honey_cake                   number = 6
  fga_horned_helmet                number = 1
  fga_ichor_vial                   number = 6
  fga_invisibility_potion          number = 7
  fga_iron_bracers                 number = 0
  fga_iron_greaves                 number = 1
  fga_iron_helmet                  number = 1
  fga_iron_shield                  number = 0
  fga_jeweled_chalice              number = 2
  fga_kite_shield                  number = 2
  fga_leather_armor                number = 2
  fga_loose_gemstones              number = 6
  fga_lost_prince_medallion        number = 0
  fga_mage_slippers                number = 2
  fga_mandrake_root                number = 6
  fga_meat_pie                     number = 4
  fga_mithril_ingot                number = 5
  fga_mushroom_skewer              number = 5
  fga_mushroom_soup                number = 4
  fga_noodle_bowl                  number = 9
  fga_obsidian_dagger              number = 1
  fga_paladin_prayer_book          number = 3
  fga_pearl_earring                number = 2
  fga_pine_plank                   number = 6
  fga_potion_rack                  number = 1
  fga_priest_armor_set             number = 2
  fga_priest_gloves                number = 1
  fga_ranger_boots                 number = 0
  fga_ranger_bracers               number = 0
  fga_ranger_cloak                 number = 0
  fga_ranger_hood                  number = 1
  fga_ranger_tunic                 number = 1
  fga_red_apple                    number = 6
  fga_rice_bowl                    number = 3
  fga_roast_meat                   number = 5
  fga_roast_meat_002               number = 7
  fga_royal_cape                   number = 0
  fga_ruby_earring                 number = 2
  fga_rune_sealed_coffer           number = 3
  fga_runed_sash                   number = 1
  fga_runed_tome                   number = 6
  fga_sapphire_gem                 number = 4
  fga_sausage_links                number = 4
  fga_sewing_needle                number = 3
  fga_shadow_cloak                 number = 0
  fga_shuriken                     number = 0
  fga_silver_dagger                number = 2
  fga_silver_fish                  number = 6
  fga_silver_ingot                 number = 6
  fga_smoke_bomb                   number = 2
  fga_spellbook                    number = 4
  fga_spiced_stew_bowl             number = 8
  fga_split_oak_log                number = 3
  fga_stamina_draught              number = 5
  fga_steel_gauntlets              number = 0
  fga_supply_crate                 number = 3
  fga_sweet_roll                   number = 3
  fga_tax_ledger                   number = 1
  fga_trail_rations_pack           number = 3
  fga_travel_trunk                 number = 1
  fga_utility_belt                 number = 2
  fga_vegetable_soup               number = 4
  fga_war_bow                      number = 2
  fga_wicker_basket                number = 3
  fga_wizard_hat                   number = 2
  fga_wooden_barrel                number = 0
  fga_wyrmroot                     number = 4
  food_01                          number = 17
  food_02                          number = 12
  food_03                          number = 12
  food_04                          number = 12
  food_05                          number = 12
  food_06                          number = 12
  food_07                          number = 10
  food_08                          number = 12
  food_10                          number = 12
  food_11                          number = 12
  food_12                          number = 12
  food_13                          number = 13
  food_14                          number = 12
  food_15                          number = 14
  food_16                          number = 12
  food_17                          number = 12
  food_18                          number = 12
  food_19                          number = 12
  food_20                          number = 12
  food_21                          number = 12
  food_22                          number = 12
  food_23                          number = 12
  food_24                          number = 12
  food_25                          number = 12
  food_26                          number = 12
  food_27                          number = 15
  food_28                          number = 12
  food_29                          number = 12
  food_30                          number = 12
  food_31                          number = 21
  food_32                          number = 12
  food_33                          number = 12
  food_34                          number = 12
  food_35                          number = 12
  food_36                          number = 12
  food_37                          number = 12
  food_38                          number = 13
  food_39                          number = 12
  food_40                          number = 12
  food_41                          number = 12
  food_42                          number = 13
  food_43                          number = 12
  food_44                          number = 12
  food_45                          number = 13
  food_46                          number = 12
  food_47                          number = 12
  food_48                          number = 12
  food_49                          number = 12
  food_50                          number = 12
  food_51                          number = 12
  food_52                          number = 12
  food_53                          number = 12
  food_54                          number = 12
  food_55                          number = 12
  gem                              number = 0
  potion                           number = 3
  scroll                           number = 1
  stamina_1                        number = 23
  stamina_2                        number = 18
  stamina_3                        number = 15
  stone_blue1                      number = 1
  stone_blue2                      number = 1
  stone_blue3                      number = 0
  stone_green1                     number = 32
  stone_green2                     number = 7
  stone_green3                     number = 4
  stone_purple1                    number = 8
  stone_purple2                    number = 0
  stone_purple3                    number = 3
  stone_red1                       number = 6
  stone_red2                       number = 0
  stone_red3                       number = 1
  stone_yellow1                    number = 5
  stone_yellow2                    number = 0
  stone_yellow3                    number = 0
  weapon                           number = 0
  xp_big                           number = 3
  xp_common                        number = 125
  xp_giant                         number = 9
  xp_large                         number = 0
  xp_low                           number = 1
  xp_ultra                         number = 0
mail                               tabela(4)
  delivered                        tabela(3)
    developer:mail_system:v1       boolean = true
    event:summer_2026:start        boolean = true
    milestone:first_battle         boolean = true
  messages                         tabela(7)
  nextId                           number = 4
  version                          number = 1
mining                             tabela(3)
  date                             texto "2026-07-14"
  freeUsed                         number = 10
  paidUsed                         number = 6
missions                           tabela(1)
  date                             texto "2026-07-26"
offline                            tabela(1)
  lastSeen                         number = 1785350016
ownedCharacters                    tabela(254)
playerCurrency                     tabela(4)
  coin                             number = 85518139
  diamond                          number = 99509374
  energy                           number = 4525
  food                             number = 211
profile                            tabela(4)
  accountId                        texto "4208468224006488"
  avatarId                         number = 64
  name                             texto "AYRTON"
  redeemed                         tabela(1)
    PIRATA100                      boolean = true
quests                             tabela(1)
  lineClaimed                      tabela(0)
recruit                            tabela(1)
  freeAt                           tabela(4)
    dragon_ball__normal            number = 1783863228
    dragon_ball__premium           number = 1783863227
    one_piece__normal              number = 1783998530
    one_piece__premium             number = 1783998529
save                               function = function: 000002BA6B15CA80
settings                           tabela(8)
  autoBattle                       boolean = false
  backgroundIndex                  number = 19
  backgroundListVersion            texto "ia_backgrounds_202"
  musicMuted                       boolean = false
  musicVolume                      number = 1
  musicVolumeBeforeMute            number = 1
  soundVolume                      number = 1
  trackIndex                       number = 13
shopStock                          tabela(3)
  count                            number = 0
  date                             texto "2026-07-26"
  items                            tabela(12)
statistics                         tabela(5)
  battles                          tabela(10)
    characters                     tabela(0)
    currentWinStreak               number = 0
    largestHit                     tabela(2)
    longestRounds                  number = 0
    longestWinStreak               number = 0
    losses                         number = 0
    recorded                       number = 0
    total                          number = 1
    totalTeamDamage                number = 0
    wins                           number = 0
  legacySeeded                     boolean = true
  resourcesSpent                   tabela(4)
    coin                           number = 0
    diamond                        number = 0
    energy                         number = 120
    food                           number = 0
  trackingStartedAt                number = 1785950080
  version                          number = 1
trialTower                         tabela(3)
  best                             number = 12
  floor                            number = 12
  milestonesClaimed                tabela(0)
worldBoss                          tabela(5)
  attacksToday                     number = 5
  bossHp                           number = 48944286
  date                             texto "2026-07-14"
  milestonesClaimed                tabela(0)
  totalDamage                      number = 1250942
```
