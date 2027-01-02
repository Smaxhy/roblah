-- One score per encounter. Server and camera use the same timing and palette.
local Art={}
-- Encounter ID, choreography and in-game skill name.
local book=require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("BossBook"))
Art.book=book
local named={
 goblin_chief=21,bat_matriarch=48,kobold_tunnel_boss=32,brood_mother=54,hob_captain=71,
 bone_captain=36,orc_warlord=13,naga_matriarch=66,elf_huntmaster=47,frost_bear=15,
 wraith_lord=64,forge_lord=31,golem_lord=16,wyvern_queen=82,ice_elf_warchief=25,
 hive_matron=58,dark_matriarch=74,dragonkin_tyrant=41,hollow_king=68,frost_jarl=35,
 lich_archivist=84,demon_noble=11,stormwing_lord=42,last_furnace=81,labyrinth_lord=26,
 trial_boss_1=38,trial_boss_2=85,trial_boss_3=18,
 vigil=64,arcflash=72,vesper=41,rimeheart=35,bastion=16,oldcairn=36,cinderjaw=81,
 ashmaw=51,hollowcoil=66,stormcrown=82,winterjarl=15,deepcoil=57,oldmarrow=48,
}
-- These are tactical instructions, separate from the animation letters.
-- Each row is ordered. The opening mark, previous footprint, projected
-- destination and party rear are different targets even in one combo.
local tips={
 charge="Sidestep the rush", rake="Dodge across the claw marks", ambush="Move out of the jaws",
 leap="Turn away from your path", flank="Keep to the middle lane", cross="Cut diagonally past the cross",
 hook="Step past the returning hook", volley="Weave between arrows", spear="Step off the spear line",
 hammer="Leave the first mark", after="Don't double back", cage="Stand inside the four walls",
 gate="Slip between the doors", split="Move off the center lane", blast="Back away from the boss",
 crown="Hug the throne or retreat", pulse="Move inside the shock wave", bell="Move into the first circle",
 shell="Stay close to the first mark", quake="Stay between the two rings", vent="Run across the vents",
 hunt="Turn sharply to dodge", rain="Spread out and keep moving", link="Leave the line between hunters",
 spark="Watch the back line", bridge="Leave the bridge to the rear", trail="Leave your tracks behind",
 echo="Avoid your first two tracks", bloom="Slip between petals", nest="Stand between the nests",
 swarm="Dodge the closing swarm", jaws="Move out from between the jaws", dive="Step off the landing strip",
 wing="Stay between the wings", breath="Run to the boss's side", back="Get behind the rear attacker",
 left="Move to the other side", right="Cross back after the swing", hand="Cross the clock hand",
 mirror="Leave the reflected cuts", fork="Dodge the branching paths", wheel="Move between the spokes",
 shear="Run across the moving wall", step="Slip between the footprints", dust="Move out of the dust clouds",
 seal="Stand in the gap around the seal", orbit="Move between the falling stars", mine="Don't stop on the mines",
}
local tactics={
 goblin_chief="charge ambush after",bat_matriarch="wing back hunt",kobold_tunnel_boss="mine split hammer",
 brood_mother="nest shell swarm",hob_captain="flank gate charge",bone_captain="left cross right",
 orc_warlord="right left blast",naga_matriarch="hook trail shell",elf_huntmaster="flank spear volley",
 frost_bear="leap blast rake",wraith_lord="back echo pulse",forge_lord="pulse hammer vent",
 golem_lord="blast quake dust",wyvern_queen="wing dive breath",ice_elf_warchief="volley shear flank",
 hive_matron="nest ambush bloom",dark_matriarch="after mirror back",dragonkin_tyrant="spear breath fork",
 hollow_king="crown seal bell",frost_jarl="right quake split",lich_archivist="seal hand echo",
 demon_noble="right link hunt",stormwing_lord="wing spark fork",last_furnace="vent pulse breath",
 labyrinth_lord="gate split cross",trial_boss_1="bloom gate spear",trial_boss_2="shear wheel mirror",
 trial_boss_3="quake pulse orbit",vigil="shell crown blast",arcflash="spark link echo",
 vesper="jaws breath ambush",rimeheart="shell quake shear",bastion="gate blast quake",
 oldcairn="dust pulse step",cinderjaw="breath vent hammer",ashmaw="breath rain trail",
 hollowcoil="split leap bell",stormcrown="wheel link rain",winterjarl="rake pulse charge",
 deepcoil="split jaws shell",oldmarrow="mine blast wheel",cathedral="pulse gate bell",
 hc_bell_warden="shell pulse cross",hc_brassjaw="ambush jaws spear",hc_gral="hammer right pulse",
 hc_hrimgar="pulse quake mirror",hc_hrodmar="left hook crown",hc_ilvaren="spear shear fork",
 hc_silk_widow="trail nest shell",hc_sivhra="hand wing shear",hc_skrit="mine charge cross",
 hc_vathrek="breath wing pulse",hc_warden="flank mirror blast",hc_white_sow="dive leap after",
 kiln="split vent charge",lastwinter="wing pulse ambush",tessera="mirror bloom fork",
 mid_cavern="hammer dust pulse",
 mid_mine="spear mine split",
 mid_nest="nest cage volley",
 mid_fort="flank blast spear",
 mid_crypt="left after cross",
 mid_ruin="split hand bell",
 mid_grove="leap rake ambush",
 mid_ice="gate blast shear",
 mid_forge="pulse blast vent",
 mid_hive="bloom cage swarm",
 mid_throne="right crown mirror",
 mid_snowfield="shear charge step",
 mid_ridge="spear volley dive",
 mid_lair="leap wing breath",
 mid_street="split charge after",
 mid_toybox="step nest charge",
 mid_slime="leap trail ambush",
 mid_market="rake cross mine",
 mid_mushroom="shell bloom mine",
 mid_den="leap rake right",
 mid_subway="flank split spear",
 mid_graveyard="after mine echo",
 mid_bog="ambush after trail",
 mid_coral="volley shear bloom",
 mid_bamboo="gate left rake",
 mid_thornmaze="fork mine flank",
 mid_burrows="leap split hunt",
 mid_tomb="gate flank hammer",
 mid_quarry="blast dust hammer",
 mid_jungle="mine hook back",
 mid_manor="leap left right",
 mid_clockwork="hand hand hand",
 mid_roots="link cage fork",
 mid_warcamp="flank left charge",
 mid_colosseum="left hook ambush",
 mid_drowned="shear pulse split",
 mid_crevasse="flank shear quake",
 mid_sanctum="shell seal blast",
 mid_saltflat="shear dust cross",
 mid_library="bloom echo spark",
 mid_citadel="quake gate charge",
 mid_lavatube="breath trail hammer",
 mid_cathedral="pulse bloom gate",
 mid_obsidian="mirror breath volley",
 mid_mirror="mirror left right",
 mid_roost="wing spear leap",
 mid_skyisle="wheel dive fork",
 mid_giant="blast step leap",
 mid_caldera="breath blast vent",
 mid_stormpeak="spark volley wing",
 mid_lichtower="spark after seal",
 mid_bastion="rake flank cross",
 mid_starfall="orbit wheel shear",
 mid_rift="spark after mirror",
 mid_celestial="wheel orbit pulse",
 tb_bamboo_c="shear right split",
 tb_bamboo_d="spear left charge",
 tb_bastion_a="gate bloom charge",
 tb_bastion_s="quake flank mirror",
 tb_bog_c="mine shell leap",
 tb_bog_d="leap jaws hammer",
 tb_burrows_b="back split mine",
 tb_burrows_c="split after hook",
 tb_burrows_d="hammer split leap",
 tb_caldera_a="vent rain dust",
 tb_caldera_s="shell hammer vent",
 tb_cathedral_a="pulse bell quake",
 tb_cathedral_b="jaws shell link",
 tb_cathedral_s="blast crown pulse",
 tb_cavern_d="dust hammer after",
 tb_celestial_s="orbit link spark",
 tb_citadel_a="flank shear split",
 tb_citadel_b="spear gate bridge",
 tb_clockwork_a="hand gate hand",
 tb_clockwork_b="wheel hand wheel",
 tb_clockwork_c="left hand right",
 tb_colosseum_a="ambush rake hunt",
 tb_colosseum_b="gate back rake",
 tb_colosseum_c="spear charge spear",
 tb_colosseum_s="blast pulse ambush",
 tb_coral_b="volley mine fork",
 tb_coral_c="nest bloom shell",
 tb_coral_d="shear bell after",
 tb_crevasse_a="split quake shear",
 tb_crevasse_b="split fork echo",
 tb_crevasse_c="trail step after",
 tb_crypt_b="cage seal hammer",
 tb_crypt_c="gate split hammer",
 tb_den_c="leap hunt rake",
 tb_den_d="ambush jaws leap",
 tb_den_e="charge after leap",
 tb_drowned_a="shear shear shear",
 tb_drowned_b="pulse bell split",
 tb_drowned_c="wheel shell blast",
 tb_forge_c="hammer vent pulse",
 tb_fort_d="volley flank volley",
 tb_giant_a="step blast hammer",
 tb_giant_s="pulse dust step",
 tb_graveyard_b="mine link bell",
 tb_graveyard_c="after echo hammer",
 tb_graveyard_d="nest ambush after",
 tb_grove_b="ambush fork hunt",
 tb_hive_b="swarm bloom nest",
 tb_ice_c="trail echo shear",
 tb_jungle_b="link cage hammer",
 tb_jungle_c="rake leap trail",
 tb_lair_a="nest wing breath",
 tb_lavatube_a="vent shell vent",
 tb_lavatube_b="trail vent echo",
 tb_library_a="seal fork echo",
 tb_library_b="left shear right",
 tb_lichtower_a="cage spark seal",
 tb_lichtower_s="step bridge link",
 tb_manor_b="left mirror right",
 tb_manor_c="gate split back",
 tb_market_d="flank charge step",
 tb_market_e="blast mine dust",
 tb_mine_d="flank spear split",
 tb_mirror_a="spark mirror echo",
 tb_mirror_b="left mirror back",
 tb_mushroom_c="bloom shell dust",
 tb_mushroom_d="blast dust after",
 tb_mushroom_e="hammer bell mine",
 tb_nest_c="link nest cage",
 tb_obsidian_a="mirror vent blast",
 tb_obsidian_b="volley wing fork",
 tb_obsidian_s="spark bridge mirror",
 tb_quarry_b="rake split cross",
 tb_quarry_c="rain dust hammer",
 tb_quarry_d="hammer split step",
 tb_ridge_a="wing rake leap",
 tb_ridge_b="wing dive after",
 tb_rift_s="link mirror fork",
 tb_roost_a="wing volley rain",
 tb_roost_b="wing charge dive",
 tb_roots_a="nest cage seal",
 tb_roots_b="flank trail fork",
 tb_roots_c="mine hook ambush",
 tb_ruin_b="step shear trail",
 tb_ruin_c="left shear charge",
 tb_saltflat_a="blast dust pulse",
 tb_saltflat_b="shear gate shear",
 tb_saltflat_c="trail shell hammer",
 tb_sanctum_b="seal gate shell",
 tb_sanctum_c="shell cage blast",
 tb_skyisle_a="orbit seal pulse",
 tb_skyisle_b="shear wing split",
 tb_skyisle_s="orbit bridge link",
 tb_slime_d="leap nest bloom",
 tb_slime_e="leap after leap",
 tb_starfall_a="dive trail rain",
 tb_starfall_s="orbit orbit orbit",
 tb_stormpeak_a="bridge spark charge",
 tb_stormpeak_s="shell spark bell",
 tb_subway_c="flank charge split",
 tb_subway_d="gate ambush split",
 tb_subway_e="spear split charge",
 tb_thornmaze_b="rake flank shear",
 tb_thornmaze_c="fork nest charge",
 tb_thornmaze_d="nest mine after",
 tb_throne_a="crown bridge seal",
 tb_tomb_a="cage hammer quake",
 tb_tomb_b="hook charge after",
 tb_tomb_c="gate seal hammer",
 tb_tomb_d="step flank charge",
 tb_toybox_e="hammer leap blast",
 tb_orchard_e="charge leap after",
 tb_pantry_e="rake flank dust",
 tb_luggage_e="jaws charge mine",
 tb_luggage_d="jaws mine cross",
 tb_lilypond_e="leap pulse hook",
 tb_lilypond_d="leap hook bell",
 tb_papergarden_e="spear wing step",
 tb_papergarden_d="wing mirror spear",
 tb_leviathan_s="trail jaws pulse",
 tb_upturned_s="gate hand quake",
 tb_eclipse_s="hand crown orbit",
 tb_glasswood_s="charge fork bloom",
 tb_worldspine_s="quake dive split",
 tb_glasssea_s="bell orbit jaws",
 tb_choir_s="hand echo seal",
 tb_dyingstar_s="vent orbit pulse",
 tb_kingsroad_s="crown spear seal",
 tb_firstgate_s="gate quake echo",
 tb_funfair_e="hook orbit hammer",
 tb_funfair_d="hammer orbit wheel",
 tb_nightschool_e="left right hammer",
 tb_nightschool_d="volley left cross",
 tb_nightschool_c="cross echo cage",
 tb_wreck_d="volley hook flank",
 tb_wreck_c="hook volley quake",
 tb_wreck_b="volley hook crown",
 tb_opera_c="wing pulse mirror",
 tb_opera_b="mirror gate bloom",
 tb_opera_a="pulse crown mirror",
 tb_observatory_b="orbit bell vent",
 tb_observatory_a="orbit vent crown",
 tb_observatory_s="orbit seal rain",
 tb_hourglass_a="quake hand dust",
 tb_hourglass_s="hand quake wheel",
 mid_funfair="cross step hook",
 tb_carnival_e="leap after jaws",
 tb_carnival_d="ambush jaws rake",
 tb_carnival_c="hammer pulse volley",
 tb_carnival_b="charge flank rake",
 tb_carnival_a="wheel charge quake",
 tb_carnival_s="nest hammer cage",
 last_guest="echo mirror crown",
 mid_carnival="bell jaws hammer",
 mid_lastshow="link bloom seal",
 mid_nightschool="flank mirror left",
 mid_wreck="spear charge shell",
 mid_opera="link echo wing",
 mid_observatory="split spark orbit",
 mid_hourglass="hand seal hammer",
 tb_bamboo_e="spear step after",
 tb_bog_e="leap trail dust",
 tb_thornmaze_e="rake split mine",
 tb_coral_e="shell pulse left",
 tb_tomb_s="wheel crown seal",
 tb_drowned_s="gate shell trail",
 tb_hive_s="swarm nest crown",
 tb_library_s="echo seal link",
 mid_orchard="rake left step",
 mid_pantry="blast dust mine",
 mid_luggage="gate flank charge",
 mid_lilypond="hook jaws leap",
 mid_papergarden="wing spear mirror",
 mid_leviathan="volley hook shell",
 mid_upturned="back seal trail",
 mid_eclipse="hand wheel pulse",
 mid_glasswood="right split fork",
 mid_worldspine="hammer mine quake",
 mid_glasssea="spear shell dive",
 mid_choir="mirror hand step",
 mid_dyingstar="vent hammer orbit",
 mid_kingsroad="link right hunt",
 mid_firstgate="gate spear breath",
 tb_warcamp_a="spear crown charge",
 tb_warcamp_b="step charge rake",
 tb_warcamp_c="flank ambush spear",
 ws_breaker_e="jaws gate hammer",
 ws_breaker_d="jaws wheel hammer",
 ws_breaker_c="jaws quake hammer",
 ws_breaker_b="jaws rake hammer",
 ws_breaker_a="jaws dust hammer",
 ws_breaker_s="jaws spear hammer",
 ws_echo_e="volley gate bell",
 ws_echo_d="volley wheel bell",
 ws_echo_c="volley split bell",
 ws_echo_b="volley quake bell",
 ws_echo_a="volley rake bell",
 ws_echo_s="volley dust bell",
 ws_break_e="gate flank after",
 ws_break_d="flank bridge shear",
 ws_break_c="split fork blast",
 ws_break_b="gate cross split",
 ws_break_a="dust hammer pulse",
 ws_break_s="step quake dust",
 ws_far_ash_e="spear mine vent",
 ws_far_ash_d="blast spear vent",
 ws_far_ash_c="blast dust vent",
 ws_far_ash_b="dive hammer vent",
 ws_far_ash_a="trail step vent",
 ws_far_ash_s="vent echo blast",
 ws_far_flood_e="hammer pulse bell",
 ws_far_flood_d="gate shear bell",
 ws_far_flood_c="split trail shear",
 ws_far_flood_b="pulse shear charge",
 ws_far_flood_a="shell bell shear",
 ws_far_flood_s="gate pulse shear",
 ws_far_frost_e="mine trail after",
 ws_far_frost_d="shear step quake",
 ws_far_frost_c="spear rain dust",
 ws_far_frost_b="mirror rake shear",
 ws_far_frost_a="dust shell shear",
 ws_far_frost_s="charge split quake",
 ws_far_sand_e="dive after hammer",
 ws_far_sand_d="shear dust split",
 ws_far_sand_c="wheel dust hand",
 ws_far_sand_b="cage mine ambush",
 ws_far_sand_a="hook trail dive",
 ws_far_sand_s="orbit dust spark",
 ws_far_silent_e="after back bell",
 ws_far_silent_d="after cage echo",
 ws_far_silent_c="back leap echo",
 ws_far_silent_b="gate spear echo",
 ws_far_silent_a="link after echo",
 ws_far_silent_s="shell orbit echo",
 ws_herald_e="spear flank gate",
 ws_herald_d="step flank gate",
 ws_herald_c="spear breath gate",
 ws_herald_b="blast pulse gate",
 ws_herald_a="volley crown gate",
 ws_herald_s="crown gate bridge",
 ws_isle_knight_e="gate hook charge",
 ws_isle_knight_d="leap blast shear",
 ws_isle_knight_c="left shear bell",
 ws_isle_knight_b="spear charge bridge",
 ws_isle_knight_a="shear gate crown",
 ws_isle_knight_s="hook dive quake",
 ws_isle_queen_e="breath rain after",
 ws_isle_queen_d="nest swarm after",
 ws_isle_queen_c="spear dive after",
 ws_isle_queen_b="wing rain hunt",
 ws_isle_queen_a="wing bridge swarm",
 ws_isle_queen_s="crown nest swarm",
 ws_stone_e="spear hammer mine",
 ws_stone_d="dust step hammer",
 ws_stone_c="charge hammer pulse",
 ws_stone_b="step split hammer",
 ws_stone_a="crown dust hammer",
 ws_stone_s="quake split dust",
 ws_thorn_e="mine bloom after",
 ws_thorn_d="trail fork after",
 ws_thorn_c="mine nest hammer",
 ws_thorn_b="hook link after",
 ws_thorn_a="cage fork after",
 ws_thorn_s="crown fork bloom",
 ws_tide_e="hammer after bell",
 ws_tide_d="rain shear bell",
 ws_tide_c="charge pulse bell",
 ws_tide_b="wheel shear bell",
 ws_tide_a="split shear bell",
 ws_tide_s="orbit pulse bell",
}
for id,row in tactics do
    tactics[id]=string.split(row," ")
end
local hues={.035,.57,.27,.77,.51,.095,.4,.94}
function Art.bind(model,key,theme,rank,move)
 local seed=19
 for i=1,#key do seed=(seed*131+string.byte(key,i))%2147483647 end
 local code=named[key]
 local form=if code then math.floor(code/10) else 1+seed%8
 local palette=if code then code%10 else 1+math.floor(seed/23)%8
 local t=string.lower(theme or "")
 if not code then
    if t:find("ice") or t:find("snow") or t:find("frost") then palette=5
    elseif t:find("lava") or t:find("forge") or t:find("caldera") then palette=1
    elseif t:find("grove") or t:find("hive") then palette=3 end
 end
 local v=((seed*48271)%2147483647)/2147483647
 local act=book[key] or book["mid_"..tostring(theme)] or {"IBG",move or "Heavy Guard"}
 local p={script=act[1],key=key,form=form,hue=(hues[palette]+v*.039)%1,arc=.32+.58*v,
    sign=if math.floor(seed/8)%2==0 then 1 else -1,variant=v,
    speed=1.54-.06*(rank or 4)+(seed%11)*.023,spread=15+math.floor(seed/31)%9,
    title=act[2],rays=3+math.floor(seed/83)%5}
 local moves=tactics[key]
 if moves then p.hints={tips[moves[1]],tips[moves[2]],tips[moves[3]]} end
 model:SetAttribute("Overture",workspace:GetServerTimeNow())
 model:SetAttribute("Dance",p.script)
 model:SetAttribute("ScoreForm",form)
 model:SetAttribute("ScoreTurn",p.sign*p.arc)
 return p
end
-- Named bosses alternate their original sequence with this one after a phase change.
local second={
 goblin_chief={"Stolen Dynamite","MGB","mine flank vent"},
 bat_matriarch={"Echo Chamber","UJP","echo jaws swarm"},
 kobold_tunnel_boss={"Buried Alive","GQT","gate quake cage"},
 brood_mother={"Silken Coffin","KSO","trail link seal"},
 hob_captain={"Breaking Ranks","WHA","charge hook split"},
 bone_captain={"March of the Fallen","ICT","step cross cage"},
 orc_warlord={"Blood Sport","HBE","hook leap crown"},
 naga_matriarch={"River Serpent","XJN","shear jaws hunt"},
 elf_huntmaster={"Fox Run","KDN","trail ambush hunt"},
 frost_bear={"Den Collapse","MQJ","dust quake jaws"},
 wraith_lord={"Stolen Shadow","SXK","link mirror after"},
 forge_lord={"Quenching Steel","BXA","vent shear split"},
 golem_lord={"Tectonic Plates","GIY","gate step fork"},
 wyvern_queen={"Scorched Nest","TMV","nest rain dive"},
 ice_elf_warchief={"Crystal Barrage","XAM","mirror spear rain"},
 hive_matron={"Hatching Hour","OTN","shell nest hunt"},
 dark_matriarch={"False Footprints","IUX","step echo mirror"},
 dragonkin_tyrant={"Molten Tribute","EWB","crown charge vent"},
 hollow_king={"Court of Ash","GLI","gate hand blast"},
 frost_jarl={"Long Night","XTB","shear cage hammer"},
 lich_archivist={"Erased Names","SYO","link orbit seal"},
 demon_noble={"Devil's Bargain","OSI","shell bridge blast"},
 stormwing_lord={"Eye of the Cyclone","YHE","orbit spark crown"},
 last_furnace={"Pressure Failure","MTQ","mine cage pulse"},
 labyrinth_lord={"No Exit","TXG","cage mirror gate"},
 trial_boss_1={"The Second Key","APG","split wheel gate"},
 trial_boss_2={"Glass Horizon","YHX","fork mirror shear"},
 trial_boss_3={"Falling Heaven","YMB","orbit rain hammer"},
 vigil={"Last Watch","LOA","hand seal spear"},
 arcflash={"Ground Fault","SZQ","link spark pulse"},
 vesper={"Feeding Time","NJU","hunt jaws back"},
 rimeheart={"Heart of Winter","TOQ","cage shell quake"},
 bastion={"Broken Drawbridge","SIM","bridge step dust"},
 oldcairn={"Rolling Stones","IMN","step dust hunt"},
 cinderjaw={"Swallowed Sun","JEB","jaws crown vent"},
 ashmaw={"Firestorm","BPM","vent wheel rain"},
 hollowcoil={"Spiral Abyss","YHO","orbit hook shell"},
 stormcrown={"Chain Reaction","ZYU","spark fork echo"},
 winterjarl={"Splitting Axe","LRQ","left right quake"},
 deepcoil={"Rip Current","XHJ","shear hook jaws"},
 oldmarrow={"Rattle of Bones","IQP","step pulse swarm"},
 cathedral={"Funeral Choir","LEU","hand bell echo"},
 hc_bell_warden={"Last Toll","ELE","crown hand bell"},
 hc_brassjaw={"Gear Grinder","PHJ","wheel hook jaws"},
 hc_gral={"Siege Rhythm","IHB","step hammer hammer"},
 hc_hrimgar={"Moving Glacier","XGA","shear gate split"},
 hc_hrodmar={"Anchor Chain","SHQ","link hook quake"},
 hc_ilvaren={"White Hunt","NDB","hunt volley leap"},
 hc_silk_widow={"Web of Lies","TSD","cage link ambush"},
 hc_sivhra={"Snowblind","YMX","orbit dust shear"},
 hc_skrit={"Powder Train","KMB","trail mine vent"},
 hc_vathrek={"Phoenix Dive","MHV","rain wing dive"},
 hc_warden={"Lockdown","GTW","gate cage charge"},
 hc_white_sow={"Tusks of Ice","CNW","rake hunt charge"},
 kiln={"Boiler Rupture","WQB","charge pulse vent"},
 lastwinter={"Pack Tactics","GDJ","flank ambush jaws"},
 tessera={"Kaleidoscope","XYX","mirror orbit mirror"},
}
function Art.encore(original)
 local row=second[original.key]
 if not row then return original end
 local p=table.clone(original)
 p.script=row[2]
 p.title=row[1]
 p.reprise=true
 p.speed=math.max(1.05,p.speed-.09)
 p.sign=-p.sign
 p.hue=(p.hue+.048)%1
 local steps=string.split(row[3]," ")
 p.hints={tips[steps[1]],tips[steps[2]],tips[steps[3]]}
 return p
end
-- A score spells a three-beat skill. Each mark locks at announcement.
-- Call without onlyBeat to preview all three from a single position.
function Art.cast(p,here,there,dir,emit,onlyBeat,memory)
 local sequence=if p.reprise then string.split(second[p.key][3]," ") else tactics[p.key]
 local anchor=if memory then memory.anchor else there
 local f=if memory then memory.forward else dir
 local s=Vector3.new(-f.Z,0,f.X)
 local reach=math.max(4,(anchor-here).Magnitude)
 local prev=if memory then memory.prev else there
 local aim=if memory then memory.current else there
 local lead=if memory then memory.lead else there
 local far=if memory then memory.far else there
 local side=Vector3.new(-dir.Z,0,dir.X)
 local v=there
 local t=p.speed
 local code
 local struck
 local function mark(shape,at,o)
    o.beat=code
    o.struck=struck
    emit(shape,at,o,t)
 end
 local function ray(at,d,len,w)
    mark("line",at,{dir=d.Unit,length=len,width=w})
 end
 local function pool(at,r) mark("circle",at,{radius=r}) end
 local function band(at,a,b) mark("ring",at,{inner=a,radius=b}) end
 local function fan(at,d,r,a) mark("cone",at,{dir=d.Unit,radius=r,angle=a}) end
 for i=onlyBeat or 1,onlyBeat or 3 do
    struck={}
    code=p.script:sub(i,i)
    t=p.speed+(if onlyBeat then 0 else (i-1)*.8)
    local move=sequence and sequence[i]
    if move=="charge" then ray(here,(aim-here).Magnitude>.2 and aim-here or f,85,12)
    elseif move=="rake" then
        for j=-1,1 do ray(aim+s*(j*10)-f*14,f+s*.35,32,5) end
    elseif move=="ambush" then
        for j=-1,1,2 do fan(lead+s*j*18,-s*j,22,52) end
    elseif move=="leap" then pool(lead,10)
    elseif move=="flank" then
        for j=-1,1,2 do ray(anchor+s*j*12-f*32,f,74,11) end
    elseif move=="cross" then
        ray(prev-s*32,s,64,8)
        ray(prev-f*32,f,64,8)
    elseif move=="hook" then
        ray(here,f,reach+12,8)
        ray(anchor+f*12,s*p.sign,28,10)
    elseif move=="volley" then
        for j=-1,1 do ray(here,f+s*j*.48,90,5) end
    elseif move=="spear" then ray(lead-f*50,f,100,7)
    elseif move=="hammer" then pool(anchor,12)
    elseif move=="after" then pool(prev,10)
    elseif move=="cage" then
        for j=-1,1,2 do
            ray(anchor+s*j*14-f*17,f,34,6)
            ray(anchor+f*j*14-s*17,s,34,6)
        end
    elseif move=="gate" then
        for j=-1,1,2 do ray(anchor+s*j*6,s*j,40,14) end
    elseif move=="split" then ray(anchor-f*44,f,88,15)
    elseif move=="blast" then pool(here,17)
    elseif move=="crown" then band(here,10,31)
    elseif move=="pulse" then band(here,21,34)
    elseif move=="bell" then band(anchor,10,28)
    elseif move=="shell" then band(anchor,13,34)
    elseif move=="quake" then band(here,10,19) band(here,31,43)
    elseif move=="vent" then
        for j=-1,1 do pool(anchor+f*j*17,10) end
    elseif move=="hunt" then
        pool(lead,8)
        pool(lead+(lead-aim)+f*7,7)
    elseif move=="rain" then pool(lead,8) pool(far,9)
    elseif move=="link" then
        local cable=far-aim
        local axis=if cable.Magnitude>1 then cable.Unit else s
        ray(aim-axis*12,axis,cable.Magnitude+24,10)
    elseif move=="spark" then
        ray(far-(s+f)*18,s+f,51,6)
        ray(far-(s-f)*18,s-f,51,6)
    elseif move=="bridge" then
        local delta=far-here
        ray(here,if delta.Magnitude>.1 then delta else f,delta.Magnitude+14,12)
    elseif move=="trail" then pool(prev,7) pool(aim,8)
    elseif move=="echo" then pool(anchor,10) pool(prev,9)
    elseif move=="bloom" or move=="wheel" or move=="orbit" then
        for j=0,3 do
            local a=j*math.pi/2+p.sign*(i-1)*math.pi/4
            local d=f*math.cos(a)+s*math.sin(a)
            if move=="bloom" then fan(anchor,d,25,36)
            elseif move=="wheel" then ray(here,d,61,7)
            else pool(anchor+d*(26-i*5),8) end
        end
    elseif move=="nest" then
        for j=-1,1,2 do pool(anchor+s*j*14,9) end
        pool(anchor+f*14,8)
    elseif move=="swarm" then
        for j=-1,1 do ray(anchor+(s*j-f)*18,f-s*j,36,6) end
    elseif move=="jaws" then
        for j=-1,1,2 do fan(aim+f*j*20,-f*j,24,55) end
    elseif move=="dive" then ray(lead-f*30,f,48,9) pool(lead,10)
    elseif move=="wing" then
        for j=-1,1,2 do fan(here,f+s*j,52,53) end
    elseif move=="breath" then fan(here,f,51,72)
    elseif move=="back" then fan(prev+f*15,-f,36,50)
    elseif move=="left" then fan(here,f-s*.77,45,93)
    elseif move=="right" then fan(here,f+s*.77,45,93)
    elseif move=="hand" then
        local a=(i-2)*math.pi/4*p.sign
        local d=f*math.cos(a)+s*math.sin(a)
        ray(anchor-d*36,d,72,9)
    elseif move=="mirror" then
        for j=-1,1,2 do
            local d=(f+s*j).Unit
            ray(aim-d*35,d,70,7)
        end
    elseif move=="fork" then
        ray(here,f,reach,7)
        for j=-1,1,2 do ray(anchor,f+s*j*.8,38,7) end
    elseif move=="shear" then ray(anchor-s*40+f*(i-2)*13,s,80,11)
    elseif move=="step" then
        for j=-1,1 do pool(anchor+f*j*15+s*(if j==0 then -7 else 7),9) end
    elseif move=="dust" then
        pool(far,8) pool(aim-s*10,7) pool(aim+s*10,7)
    elseif move=="seal" then pool(anchor,6) band(anchor,16,34)
    elseif move=="mine" then
        for j=-1,1 do pool(aim+s*j*16,6) end
    elseif code=="A" then ray(here,dir,110,7)
    elseif code=="B" then pool(v,10)
    elseif code=="C" then ray(v-side*32,side,64,9)
    elseif code=="D" then fan(v+dir*14,-dir,29,42)
    elseif code=="E" then band(here,17,28)
    elseif code=="F" then fan(here,dir,45,72)
    elseif code=="G" then for j=-1,1,2 do ray(here+side*j*12,dir,80,8) end
    elseif code=="H" then ray(v-(side+dir)*22,side+dir,62,10)
    elseif code=="I" then pool(here,15)
    elseif code=="J" then for j=-1,1,2 do fan(v+side*j*21,-side*j,17,65) end
    elseif code=="K" then for j=-1,1 do pool(v+dir*j*18,6) end
    elseif code=="L" then fan(here,dir-side*.8,52,70)
    elseif code=="M" then for j=0,3 do pool(v+side*math.cos(j*math.pi/2)*18+dir*math.sin(j*math.pi/2)*18,7) end
    elseif code=="N" then fan(here,dir,81,24)
    elseif code=="O" then band(v,11,20)
    elseif code=="P" then for j=-1,1,2 do ray(here,dir+side*.48*j,76,6) end
    elseif code=="Q" then band(here,31,40)
    elseif code=="R" then fan(here,dir+side*.8,52,70)
    elseif code=="S" then for j=-1,1,2 do ray(v-side*34+dir*13*j,side,68,6) end
    elseif code=="T" then for j=0,2 do local a=j*math.pi*2/3 pool(v+(dir*math.cos(a)+side*math.sin(a))*13,6) end
    elseif code=="U" then pool(v+dir*11,9)
    elseif code=="V" then for j=-1,1,2 do fan(here,dir+side*j*.9,50,32) end
    elseif code=="W" then ray(v-dir*28,dir,56,13)
    elseif code=="X" then ray(v-(dir-side)*24,dir-side,68,8)
    elseif code=="Y" then for j=0,2 do local a=j*math.pi*2/3 ray(here,dir*math.cos(a)+side*math.sin(a),48,6) end
    elseif code=="Z" then
        for j=-1,1 do
            local k=if j==0 then -1 else 1
            ray(v+dir*(j*18-9)-side*8*k,dir*18+side*16*k,24,5)
        end
    end
 end
end
-- Never move an existing damage mark. A new beat may track a new position.
-- Static traps stay at the original mark. Projectiles turn toward the target,
-- hunters pounce ahead of a fleeing player and storms seek the back line.
-- Vesra builds a glass prison at the original mark. Haeryun cuts a
-- corridor through the crater, then floods it from the far end.
local islands={
    vesra={script="YOB",hot="SMO",name="Glass Prison",rage="Queen's Lattice",hue=.48,
        hints={"Slip between spokes","Wait in the middle","Leave the nest"},
        late={"Stay between rails","Leave the marked nests","Keep inside the ring"}},
    haeryun={script="GIK",hot="PWF",name="Caldera Rush",rage="Mountain Splitter",hue=.047,
        hints={"Move between cracks","Back away from the drake","Dodge the lava trail"},
        late={"Stay between the cracks","Leave the center lane","Run behind the drake"}},
}
function Art.island(p,hot)
    local row=islands[p.key]
    if not row then return p end
    local q=table.clone(p)
    q.script=if hot then row.hot else row.script
    q.hints=if hot then row.late else row.hints
    q.title=if hot then row.rage else row.name
    q.hue=row.hue q.hot=hot
    q.speed=if hot then 1.12 else 1.36
    return q
end
local function islandBeat(p,i,here,there,dir,far,emit)
    local offset=Vector3.new(there.X-here.X,0,there.Z-here.Z)
    local forward=if offset.Magnitude>.1 then offset.Unit else dir
    local side=Vector3.new(-forward.Z,0,forward.X)
    local struck={}
    local function put(shape,at,options)
        options.beat=p.script:sub(i,i)
        options.struck=struck
        emit(shape,at,options,p.speed)
    end
    local function line(a,d,len,width) put("line",a,{dir=d.Unit,length=len,width=width}) end
    local function fire(a,r) put("circle",a,{radius=r}) end
    local function ring(a,r,R) put("ring",a,{inner=r,radius=R}) end
    if p.key=="vesra" then
        if p.hot then
            if i==1 then
                for j=-1,1,2 do line(there+side*j*11-forward*31,forward,62,7) end
            elseif i==2 then
                fire(there,10)
                if far and (far-there).Magnitude>14 then fire(far,10) end
            else ring(there,17,37) end
        elseif i==1 then
            for j=0,5 do
                local a=j*math.pi/3
                local ray=forward*math.cos(a)+side*math.sin(a)
                line(there+ray*10,ray,32,5)
            end
        elseif i==2 then ring(there,10,27)
        else fire(there,11) end
    elseif p.hot then
        if i==1 then
            for j=-1,1,2 do line(here+side*j*5,forward+side*.32*j,91,9) end
        elseif i==2 then line(here,forward,84,15)
        else put("cone",here,{dir=forward,angle=116,radius=48}) end
    elseif i==1 then
        for j=-1,1,2 do line(here+side*j*15,forward,93,9) end
    elseif i==2 then fire(here,21)
    else
        for j=1,4 do fire(here+forward*j*18,10) end
    end
end
function Art.perform(p,here,there,dir,sample,emit)
 local anchor=Vector3.new(there.X,here.Y,there.Z)
 local forward=Vector3.new(dir.X,0,dir.Z)
 local memory={anchor=anchor,forward=if forward.Magnitude>.01 then forward.Unit else Vector3.new(0,0,1),prev=anchor}
 local function step(i)
    local current,velocity,far=sample()
    if not current then return end
    if islands[p.key] then islandBeat(p,i,here,there,dir,far,emit) return end
    local code=p.script:sub(i,i)
    local goal=there
    if string.find("ADHKNPWX",code,1,true) then
        goal=current
        if code=="D" or code=="K" or code=="H" then
            local travel=velocity*.34
            if travel.Magnitude>7 then travel=travel.Unit*7 end
            goal+=travel
        end
    elseif string.find("MZTU",code,1,true) then
        goal=far or current
    end
    local flat=Vector3.new(goal.X,here.Y,goal.Z)
    local aim=flat-here
    memory.current=Vector3.new(current.X,here.Y,current.Z)
    memory.far=if far then Vector3.new(far.X,here.Y,far.Z) else memory.current
    local lead=Vector3.new(velocity.X,0,velocity.Z)*.45
    if lead.Magnitude>9 then lead=lead.Unit*9 end
    memory.lead=memory.current+lead
    Art.cast(p,here,flat,if aim.Magnitude>.5 then aim.Unit else memory.forward,emit,i,memory)
    memory.prev=memory.current
 end
 step(1)
 task.delay(.8,step,2)
 task.delay(1.6,step,3)
end
return Art
