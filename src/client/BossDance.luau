-- Authored poses. Right/left reach, torso pitch/yaw, jaw, arm spread,
-- camera azimuth, elevation, target height, lens, direction hint.
local poses={
 A={1.45,.38,-.22,.24,0,.16,-.42,.54,.6,47,"Step sideways"},
 B={1.8,1.8,-.45,0,.23,.1,.15,.87,.32,68,"Leave the circle"},
 C={1.1,.25,.1,-.84,.1,.81,-.94,.31,.45,61,"Cross the bar"},
 D={-.3,-.3,-.57,.12,.48,1.1,.71,1.04,.38,72,"Get behind the fan"},
 E={.8,.8,.38,0,.45,1.28,0,.18,.66,59,"Avoid the ring"},
 F={.14,.14,-.33,0,.96,.46,-.19,.35,.75,46,"Move behind"},
 G={1.64,1.64,.02,.35,0,.08,.82,.67,.51,52,"Stay between lines"},
 H={1.82,-.27,-.16,.91,.18,.55,.61,.29,.55,56,"Dodge diagonally"},
 I={-.48,.67,-.58,0,.25,.19,.19,.14,.27,73,"Back away"},
 J={1.3,1.3,-.25,0,.87,-.41,-.28,.48,.68,48,"Avoid the jaws"},
 K={.4,1.45,.22,-.35,.32,.39,-.61,.86,.46,54,"Leave the trail"},
 L={-.2,1.53,.12,.88,.16,.72,.96,.44,.63,60,"Move right"},
 M={2.16,2.16,.41,0,.36,.5,-.17,1.12,.65,65,"Avoid the drops"},
 N={.55,.55,.08,.15,.76,.08,.08,.58,.72,43,"Sidestep"},
 O={.68,1.74,.31,.52,.23,.65,-.88,.77,.61,62,"Wait inside"},
 P={1.48,1.48,-.14,-.21,.13,.95,.48,.51,.52,55,"Stay between rays"},
 Q={2.21,.28,-.41,-.27,.25,.09,-.67,.22,.34,70,"Avoid the far ring"},
 R={1.53,-.2,.12,-.88,.16,.72,-.96,.44,.63,60,"Move left"},
 S={1.13,1.11,-.09,.68,.21,.33,.94,.58,.57,57,"Stay between rails"},
 T={.68,1.92,.15,-.62,.36,.57,.38,.92,.59,49,"Dodge the triangle"},
 U={.24,1.04,-.06,.66,.55,.16,-.55,.67,.38,59,"Watch behind you"},
 V={-.34,-.34,.27,.22,.46,1.31,.72,.21,.52,66,"Stay in the gap"},
 W={1.72,.44,-.36,-.12,.19,.22,.06,.29,.39,64,"Leave the lane"},
 X={-.27,1.82,-.16,-.91,.18,.55,-.74,.27,.51,56,"Dodge diagonally"},
 Y={1.97,.72,.26,.52,.17,1.12,.51,1.01,.48,69,"Avoid the spokes"},
 Z={.25,2.27,.14,-.29,.38,.07,-.21,.72,.76,51,"Leave the zigzag"},
}
local D={poses=poses}
local routes={
 MGB="KMB", -- goblin_chief encore
 UJP="UJN", -- bat_matriarch encore
 GQT="GQB", -- kobold_tunnel_boss encore
 KSO="KVG", -- brood_mother encore
 WHA="BSK", -- hob_captain encore
 ICT="UHG", -- bone_captain encore
 HBE="KSQ", -- orc_warlord encore
 XJN="TJW", -- naga_matriarch encore
 KDN="AVN", -- elf_huntmaster encore
 MQJ="QIJ", -- frost_bear encore
 SXK="KXU", -- wraith_lord encore
 BXA="FTS", -- forge_lord encore
 GIY="BRQ", -- golem_lord encore
 TMV="RMD", -- wyvern_queen encore
 XAM="XIM", -- ice_elf_warchief encore
 OTN="ONJ", -- hive_matron encore
 IUX="UQX", -- dark_matriarch encore
 EWB="CDF", -- dragonkin_tyrant encore
 GLI="GZF", -- hollow_king encore
 XTB="TGH", -- frost_jarl encore
 SYO="PKE", -- lich_archivist encore
 OSI="OKF", -- demon_noble encore
 YHE="OLC", -- stormwing_lord encore
 MTQ="FGQ", -- last_furnace encore
 TXG="BXG", -- labyrinth_lord encore
 APG="SZG", -- trial_boss_1 encore
 YHX="AXT", -- trial_boss_2 encore
 YMB="OMH", -- trial_boss_3 encore
 LOA="ZYA", -- vigil encore
 SZQ="KLQ", -- arcflash encore
 NJU="NJU", -- vesper encore
 TOQ="GIO", -- rimeheart encore
 SIM="GBQ", -- bastion encore
 IMN="BQJ", -- oldcairn encore
 JEB="JEF", -- cinderjaw encore
 BPM="FZM", -- ashmaw encore
 YHO="OKT", -- hollowcoil encore
 ZYU="LAW", -- stormcrown encore
 LRQ="SSQ", -- winterjarl encore
 XHJ="TKJ", -- deepcoil encore
 IQP="UYN", -- oldmarrow encore
 LEU="ZYU", -- cathedral encore
 ELE="CZY", -- hc_bell_warden encore
 PHJ="ZKJ", -- hc_brassjaw encore
 IHB="BHH", -- hc_gral encore
 XGA="TGS", -- hc_hrimgar encore
 SHQ="KHO", -- hc_hrodmar encore
 NDB="AND", -- hc_ilvaren encore
 TSD="GKV", -- hc_silk_widow encore
 YMX="OIT", -- hc_sivhra encore
 KMB="KMF", -- hc_skrit encore
 MHV="MWD", -- hc_vathrek encore
 GTW="GBD", -- hc_warden encore
 CNW="SND", -- hc_white_sow encore
 WQB="DHF", -- kiln encore
 GDJ="WUJ", -- lastwinter encore
 XYX="XOX", -- tessera encore

 JGB="JBQ", -- ws_breaker_e
 JYB="JKB", -- ws_breaker_d
 JQB="JHQ", -- ws_breaker_c
 JHB="JZG", -- ws_breaker_b
 JMB="JGM", -- ws_breaker_a
 JNB="JCB", -- ws_breaker_s
 PGO="YEO", -- ws_echo_e
 PYO="YUE", -- ws_echo_d
 PWO="YPO", -- ws_echo_c
 PQO="YOX", -- ws_echo_b
 PHO="YLO", -- ws_echo_a
 PMO="YCW", -- ws_echo_s
 VDF="WDF", -- wyvern_queen
 ZPA="ZLO", -- arcflash
 FMB="FJM", -- ashmaw
 GIQ="BGH", -- bastion
 VDU="WNE", -- bat_matriarch
 LCR="USK", -- bone_captain
 JOK="NVJ", -- brood_mother
 EGC="TYG", -- cathedral
 FQB="HJF", -- cinderjaw
 UXL="UXS", -- dark_matriarch
 WJO="TJK", -- deepcoil
 RDF="SUE", -- demon_noble
 NFP="CJF", -- dragonkin_tyrant
 SAP="WAA", -- elf_huntmaster
 QBI="HZF", -- forge_lord
 DIL="IJQ", -- frost_bear
 RQE="CIS", -- frost_jarl
 AJB="JNA", -- goblin_chief
 IQM="BQM", -- golem_lord
 OEC="YQU", -- hc_bell_warden
 JFN="ZJF", -- hc_brassjaw
 BRI="HYO", -- hc_gral
 EQX="IXQ", -- hc_hrimgar
 LPQ="KDB", -- hc_hrodmar
 ASZ="XAA", -- hc_ilvaren
 WKO="VKN", -- hc_silk_widow
 ZVS="WIY", -- hc_sivhra
 KWC="DQH", -- hc_skrit
 FVE="WFE", -- hc_vathrek
 GXI="GBS", -- hc_warden
 HDB="DIJ", -- hc_white_sow
 KJT="CNV", -- hive_matron
 GHA="BSA", -- hob_captain
 ETO="EGC", -- hollow_king
 WDI="TJQ", -- hollowcoil
 PSG="IWA", -- ice_elf_warchief
 WFA="ZGF", -- kiln
 KWQ="KVQ", -- kobold_tunnel_boss
 GWC="GZG", -- labyrinth_lord
 MEF="MFE", -- last_furnace
 VEJ="WIJ", -- lastwinter
 TZO="PXE", -- lich_archivist
 HWO="KJT", -- naga_matriarch
 MQI="MQB", -- oldcairn
 UFY="UFY", -- oldmarrow
 RLI="SSH", -- orc_warlord
 OQS="IOX", -- rimeheart
 YZE="CLM", -- stormcrown
 VZP="WLA", -- stormwing_lord
 XTP="XNO", -- tessera
 TGA="BAS", -- trial_boss_1
 SYX="XZG", -- trial_boss_2
 QEM="OEM", -- trial_boss_3
 VFN="JJJ", -- vesper
 OEI="EYB", -- vigil
 XQA="HIS", -- winterjarl
 DUE="UEW", -- wraith_lord
 RSH="RRS", -- tb_bamboo_c
 ALW="RDA", -- tb_bamboo_d
 GTA="BHS", -- tb_bastion_a
 QGX="BGQ", -- tb_bastion_s
 KOD="TVQ", -- tb_bog_c
 UJB="TJD", -- tb_bog_d
 DWK="VJG", -- tb_burrows_b
 WUH="DJV", -- tb_burrows_c
 BWD="QDJ", -- tb_burrows_d
 MBF="FMO", -- tb_caldera_a
 IFM="QFM", -- tb_caldera_s
 EYC="YYY", -- tb_cathedral_a
 TEO="UYO", -- tb_cathedral_b
 OGZ="GYE", -- tb_cathedral_s
 QKD="QIM", -- tb_cavern_d
 YTM="OMC", -- tb_celestial_s
 CGQ="GBK", -- tb_citadel_a
 HGA="BKA", -- tb_citadel_b
 CXO="ZGK", -- tb_clockwork_a
 LER="ZSA", -- tb_clockwork_b
 TCI="KYZ", -- tb_clockwork_c
 HRI="SHJ", -- tb_colosseum_a
 DRL="XHS", -- tb_colosseum_b
 AHC="ASB", -- tb_colosseum_c
 IPV="CMY", -- tb_colosseum_s
 SJT="RIT", -- tb_coral_b
 OPM="TRN", -- tb_coral_c
 WKU="TEO", -- tb_coral_d
 QSZ="IXB", -- tb_crevasse_a
 GUQ="IQT", -- tb_crevasse_b
 CKB="IDQ", -- tb_crevasse_c
 UXE="GUE", -- tb_crypt_b
 LJO="KGU", -- tb_crypt_c
 DJR="DJA", -- tb_den_c
 JDR="NJJ", -- tb_den_d
 BHL="JDD", -- tb_den_e
 WEV="TBG", -- tb_drowned_a
 JUC="TKO", -- tb_drowned_b
 ODW="OTE", -- tb_drowned_c
 IBQ="HMQ", -- tb_forge_c
 AGC="ABA", -- tb_fort_d
 ICR="DHQ", -- tb_giant_a
 DQM="IMQ", -- tb_giant_s
 UTO="UOY", -- tb_graveyard_b
 KUB="QUG", -- tb_graveyard_c
 HUG="UKJ", -- tb_graveyard_d
 TVJ="VJN", -- tb_grove_b
 YJK="NOY", -- tb_hive_b
 ESD="ITA", -- tb_ice_c
 HJV="VKR", -- tb_jungle_b
 DKS="VDJ", -- tb_jungle_c
 NMF="WJM", -- tb_lair_a
 WFM="FQD", -- tb_lavatube_a
 KFB="FDQ", -- tb_lavatube_b
 TYZ="PXG", -- tb_library_a
 CPO="PWO", -- tb_library_b
 ZTE="PZG", -- tb_lichtower_a
 UXZ="PUC", -- tb_lichtower_s
 SRL="SXP", -- tb_manor_b
 UCH="UGP", -- tb_manor_c
 CPW="ZDB", -- tb_market_d
 KAG="OMA", -- tb_market_e
 QWA="ZRA", -- tb_mine_d
 XSR="XEU", -- tb_mirror_a
 PLR="XSX", -- tb_mirror_b
 TKO="RNO", -- tb_mushroom_c
 KME="NEO", -- tb_mushroom_d
 BUK="ROQ", -- tb_mushroom_e
 WJT="KVN", -- tb_nest_c
 XNF="XHF", -- tb_obsidian_a
 SHX="XIA", -- tb_obsidian_b
 FZY="XLM", -- tb_obsidian_s
 IQW="HSQ", -- tb_quarry_b
 DQB="MBQ", -- tb_quarry_c
 MQC="QBH", -- tb_quarry_d
 VPZ="WJS", -- tb_ridge_a
 DAR="WDJ", -- tb_ridge_b
 UZY="XEG", -- tb_rift_s
 VMD="WMA", -- tb_roost_a
 DPS="WDH", -- tb_roost_b
 GJK="VGR", -- tb_roots_a
 WHU="RVG", -- tb_roots_b
 KJW="VKJ", -- tb_roots_c
 EHQ="TGB", -- tb_ruin_b
 LWK="TSS", -- tb_ruin_c
 SNE="IOM", -- tb_saltflat_a
 WSC="XTE", -- tb_saltflat_b
 MOP="IQB", -- tb_saltflat_c
 TEA="EOG", -- tb_sanctum_b
 JTI="OXQ", -- tb_sanctum_c
 VYE="WYG", -- tb_skyisle_a
 DVP="WSA", -- tb_skyisle_b
 MYZ="OGB", -- tb_skyisle_s
 JKM="JON", -- tb_slime_d
 BOB="ODJ", -- tb_slime_e
 MZT="MFA", -- tb_starfall_a
 YMO="OMD", -- tb_starfall_s
 ZSE="LDW", -- tb_stormpeak_a
 VZY="LEO", -- tb_stormpeak_s
 WCG="ZDA", -- tb_subway_c
 GAC="GKG", -- tb_subway_d
 AWB="ZEL", -- tb_subway_e
 GHK="VSR", -- tb_thornmaze_b
 WJP="RVA", -- tb_thornmaze_c
 JHU="RVR", -- tb_thornmaze_d
 ITE="CGS", -- tb_throne_a
 UXQ="HQG", -- tb_tomb_a
 GUT="UDA", -- tb_tomb_b
 JCO="GOB", -- tb_tomb_c
 UAK="UBH", -- tb_tomb_d
 BTP="ZNJ", -- tb_toybox_e
 GRA="YRB", -- tb_warcamp_a
 AQH="BDA", -- tb_warcamp_b
 LGA="SAB", -- tb_warcamp_c
 GMD="BMQ", -- ws_break_a
 CQG="BKG", -- ws_break_b
 WHB="BSQ", -- ws_break_c
 QDC="GBM", -- ws_break_d
 AGK="BGB", -- ws_break_e
 MWI="GQM", -- ws_break_s
 FKM="FDK", -- ws_far_ash_a
 MFI="FOM", -- ws_far_ash_b
 NBF="FNE", -- ws_far_ash_c
 BFK="FDA", -- ws_far_ash_d
 AFU="FMA", -- ws_far_ash_e
 EFZ="FQE", -- ws_far_ash_s
 OWC="TQB", -- ws_far_flood_a
 CJE="TUE", -- ws_far_flood_b
 DOW="TKD", -- ws_far_flood_c
 WBC="TGG", -- ws_far_flood_d
 KUW="TOB", -- ws_far_flood_e
 GVE="TGK", -- ws_far_flood_s
 EZQ="IEO", -- ws_far_frost_a
 XSE="ISS", -- ws_far_frost_b
 PSA="IMA", -- ws_far_frost_c
 KSC="IBG", -- ws_far_frost_d
 IBU="IDK", -- ws_far_frost_e
 MQZ="IHQ", -- ws_far_frost_s
 DYV="JTO", -- ws_far_sand_a
 SJW="OKQ", -- ws_far_sand_b
 KUM="OZR", -- ws_far_sand_c
 WLB="RWO", -- ws_far_sand_d
 DBU="QDE", -- ws_far_sand_e
 EMT="EFM", -- ws_far_sand_s
 UTS="YEU", -- ws_far_silent_a
 HXE="USX", -- ws_far_silent_b
 DUA="UDX", -- ws_far_silent_c
 OUK="UGQ", -- ws_far_silent_d
 UBH="YNU", -- ws_far_silent_e
 TYU="EUO", -- ws_far_silent_s
 TRA="CBS", -- ws_herald_a
 GPC="CYW", -- ws_herald_b
 AQL="YAQ", -- ws_herald_c
 RHA="BDR", -- ws_herald_d
 NGC="RCB", -- ws_herald_e
 YGI="CAS", -- ws_herald_s
 XHG="RTS", -- ws_isle_knight_a
 GAR="BAD", -- ws_isle_knight_b
 LAC="TSX", -- ws_isle_knight_c
 ADI="WQB", -- ws_isle_knight_d
 HBL="BKS", -- ws_isle_knight_e
 PXE="BDM", -- ws_isle_knight_s
 VTK="NWC", -- ws_isle_queen_a
 JTD="NDA", -- ws_isle_queen_b
 KVP="NKA", -- ws_isle_queen_c
 THJ="NOK", -- ws_isle_queen_d
 NKB="NFA", -- ws_isle_queen_e
 YVO="CNG", -- ws_isle_queen_s
 QIG="QCB", -- ws_stone_a
 IBW="QRB", -- ws_stone_b
 DIC="MDQ", -- ws_stone_c
 MHQ="QMB", -- ws_stone_d
 BQA="QMA", -- ws_stone_e
 IMX="QHQ", -- ws_stone_s
 JVG="VKG", -- ws_thorn_a
 HKP="VKS", -- ws_thorn_b
 UPJ="VRQ", -- ws_thorn_c
 KGH="VTR", -- ws_thorn_d
 AKJ="VON", -- ws_thorn_e
 TWY="VCO", -- ws_thorn_s
 EVW="TDO", -- ws_tide_a
 CWO="TOT", -- ws_tide_b
 WDR="TBD", -- ws_tide_c
 KCO="TNA", -- ws_tide_d
 JWB="TNQ", -- ws_tide_e
 OYE="ETO", -- ws_tide_s
 BMQ="KMQ", -- mid_cavern
 AKW="KHS", -- mid_mine
 KJP="NKO", -- mid_nest
 GIA="BSS", -- mid_fort
 LUC="UFE", -- mid_crypt
 WHC="TDB", -- mid_ruin
 DHJ="NJD", -- mid_grove
 JIQ="IGQ", -- mid_ice
 QIF="FLH", -- mid_forge
 TJK="ONG", -- mid_hive
 REX="UCS", -- mid_throne
 SAK="IDA", -- mid_snowfield
 APD="WRA", -- mid_ridge
 DFN="WQO", -- mid_lair
 WAB="ZDK", -- mid_street
 KTB="ZBB", -- mid_toybox
 UKJ="VNT", -- mid_slime
 HCK="ODA", -- mid_market
 OTK="RON", -- mid_mushroom
 DHR="EJD", -- mid_den
 GWA="ZGA", -- mid_subway
 UTB="UQN", -- mid_graveyard
 JUW="QOJ", -- mid_bog
 PST="RTA", -- mid_coral
 SLH="RSA", -- mid_bamboo
 PKG="VRG", -- mid_thornmaze
 DWU="DDQ", -- mid_burrows
 CGU="QGB", -- mid_tomb
 IMB="MHB", -- mid_quarry
 KHD="VSK", -- mid_jungle
 ULR="SSX", -- mid_manor
 REL="ZKO", -- mid_clockwork
 WJK="VZQ", -- mid_roots
 GLA="BYO", -- mid_warcamp
 LHD="KSH", -- mid_colosseum
 CEW="TQO", -- mid_drowned
 GSQ="ISQ", -- mid_crevasse
 OTI="YGB", -- mid_sanctum
 SMC="INO", -- mid_saltflat
 TUZ="PUE", -- mid_library
 QGA="GHB", -- mid_citadel
 FWB="FTO", -- mid_lavatube
 ETG="YBO", -- mid_cathedral
 XFP="FXI", -- mid_obsidian
 XLR="XSS", -- mid_mirror
 VAD="WJA", -- mid_roost
 YDP="WDQ", -- mid_skyisle
 IDQ="BHQ", -- mid_giant
 FIM="QFD", -- mid_caldera
 ZPV="LWA", -- mid_stormpeak
 ZUT="UGY", -- mid_lichtower
 HGC="BBG", -- mid_bastion
 MYS="MEO", -- mid_starfall
 ZUX="XKO", -- mid_rift
 YTE="COE", -- mid_celestial
 YOB="NXG",SMO="XCN",GIK="FWD",PWF="QMW", -- Saltwind and Jeju
 GIB="ZGB",EQO="LYZ",HXC="XAK",IVQ="YEC", -- Line Nine
}
D.routes=routes
-- Each cue describes a moving set piece in boss-height units.
-- The same gesture drives the actor, camera and effect. No separate render connections.
local sin,cos,pi=math.sin,math.cos,math.pi
local function path(c,i,n,k)
 local u=(i-1)/n
 local a=u*2*pi
 local s=if i%2==0 then 1 else -1
 local r=(math.ceil(i/2)-1)/(n/2-1)
 local x=2*u-1
 local b=sin(k*pi)
 if c=="A" then return x*(1.3-k),1.25-u*.4-k*.53,k*.95-.5,.5,-.4,0
 elseif c=="B" then return x,.62*k-.28+.15*(i%2),-.38,.65,0,0
 elseif c=="C" then return .44*cos(a+k),1.42-.32*k+.08*(i%2),.44*sin(a+k),.22,0,-cos(a+k)*.45
 elseif c=="D" then return s*(.9-.55*k+r*.22),1.35-k*1.4+r*.38,k-.65,.52,.48,s*.35
 elseif c=="E" then return .59*cos(a),.69+.59*sin(a),-.52,.32,0,a
 elseif c=="F" then return x*.79,k*(.6+.34*sin(i*13))-.1,.25*cos(a),.42,0,.27*sin(k*5+i)
 elseif c=="G" then return s*(.22+r*.32+.7*(1-k)),.5,-.38,1.15,0,0
 elseif c=="H" then return s*(.55+.2*r),1.4-1.28*k,-.3+k*.6,.38,0,s*pi*k
 elseif c=="I" then return x*.87,1.6-1.54*k+.23*sin(i),-.33*cos(a),.65,0,x*.16
 elseif c=="J" then return (r-.5)*1.4,.55+s*(.65-.5*k),-.38+.48*r,.29,0,.25*x
 elseif c=="K" then return s*(.3+r*.69),r+.23+b*.21,-.35+.48*r,.23,i*pi*.5,-s*.9
 elseif c=="L" then return s*(.35+.28*sin(i*27+k*7)),r*1.28,-.26,.41,0,s*sin(i*9)*.7
 elseif c=="M" then return .85*cos(a),1.65-1.6*k+.32*sin(a),.54*sin(a),.52,-.41,-.21
 elseif c=="N" then return (.85-.39*k)*sin(a+5*k),.69+.44*cos(a*3+k*7),.48*cos(a+k*5),.14,k*6,a+k*6
 elseif c=="O" then return .77*cos(a+3*k),.4+.31*sin(a+3*k),.67*sin(a+3*k),.25,pi*.5,a
 elseif c=="P" then return s*(.32+r*.54),.35+r*.66+.21*sin(k*6+i),-.28+.46*r,.27,k*5,a+k
 elseif c=="Q" then return x*.99,.08+b*(.17+.24*cos(i)),.19*sin(i),.22,k*i,i*2
 elseif c=="R" then return s*(.32+r*.46),.5*k+.16*cos(i),.3*sin(i),1.17,0,.19*sin(r+k*4)
 elseif c=="S" then return s*(.82-k*.63),.1+r*.94,.21*cos(r),.54,0,s*(k*pi-.67)
 elseif c=="T" then return x,.45+.39*sin(a+k*6),-.73+1.16*k,.39,0,.6*cos(a+k*6)
 elseif c=="U" then return .74*cos(a),k*(1+.25*sin(i))-.25,.51*sin(a),.48,0,.35*sin(i+k*4)
 elseif c=="V" then return s*(.6+.19*cos(r*7+k*4)),r*k*1.28,-.24+.2*sin(r*7),.38,0,s*sin(r*7+k*4)
 elseif c=="W" then return s*(.25+r*.74),.63+r*(k-.33),-.25-r*.29,.55-.25*r,0,s*(.5+r*.62)
 elseif c=="X" then return s*(.35+r*.31),.5+.37*sin(i),-.23,.65,k*4,a+k*pi
 elseif c=="Y" then return x*.71,1.06-math.abs(x)*.48,-.26,.42+.19*cos(a),0,.67*sin(k*7+r)
 else return .66*cos(a+k*2),.66+.66*sin(a+k*2),-.42,.24,0,a+k*2-pi/2 end
end
D.path=path
local function render(plan,code,k,base,side,h,tint)
 if not plan.props then
    local folder=Instance.new("Folder")
    folder.Name="BossOverture"
    folder.Parent=workspace.CurrentCamera
    plan.cleanup=plan.cleanup or {}
    table.insert(plan.cleanup,function() folder:Destroy() end)
    plan.props={}
    for i=1,12 do
        local p=Instance.new("Part")
        p.Anchored=true
        p.CanCollide=false
        p.CanTouch=false
        p.CanQuery=false
        p.CastShadow=false
        -- (splinters that taper to a point: most are dark stone with the boss's colour in it, every
        -- third one lit. They were twelve glowing rods.)
        local lit=i%3==0
        p.Shape=if i%2==0 then Enum.PartType.CornerWedge else Enum.PartType.Wedge
        p.Material=if lit then Enum.Material.Neon else Enum.Material.Slate
        p.Color=if lit then tint:Lerp(Color3.new(1,1,1),.35) else tint:Lerp(Color3.new(.05,.05,.08),.66)
        if lit then
            -- (a splinter of light: a tapering Beam along it, never a lit wedge)
            p.Size=Vector3.new(.1,1,.1)*h
            pcall(function() (require(script.Parent:WaitForChild("FxShipped")) :: any).wear(p) end)
        end
        p.Parent=folder
        plan.props[i]=p
    end
 end
 local front=Vector3.yAxis:Cross(side)
 local basis=CFrame.fromMatrix(base,-side,Vector3.yAxis,front)
 local width=if code=="P" or code=="X" or code=="B" then .15 elseif code=="L" or code=="E" then .025 else .059
 for i,p in plan.props do
    local f=math.clamp(k*1.18-(i%4)*.06,0,1)
    local x,y,z,l,rx,rz=path(code,i,12,f)
    p.Size=Vector3.new(if i%3==0 then width*.7 else width*1.35,l,if i%3==0 then .024 else width*.8)*h
    p.CFrame=basis*CFrame.new(-x*h,y*h,z*h)*CFrame.Angles(rx,0,rz)
    p.Transparency=1-(if i%3==0 then .8 else 1)*math.min(1,5*f,5*(1-f))
 end
end
local performing=setmetatable({},{__mode="k"})
-- Rehearse on the scene clock so delayed streaming, Skip and shortened scenes
-- cannot leave the actor halfway through a gesture.
function D.direct(plan,seq,base,side,h,tint)
 local route=routes[seq]
 if not route then return end
 local actor=plan.subject
 local state={seq=seq,t=0}
 plan.cleanup=plan.cleanup or {}
 table.insert(plan.cleanup,function()
    if actor and performing[actor]==state then performing[actor]=nil end
 end)
 plan.stage=function(i,k)
    state.t=(i-1+k)*.67
    if actor then performing[actor]=state end
    render(plan,route:sub(i,i),k,base,side,h,tint)
 end
end
-- The gestures alone, over a filmed scene's shots (client/Cinematics): the boss moves, nothing flies
-- round it. One beat a shot; a scene that is skipped lets go of it.
function D.act(plan,seq)
 local actor=plan.subject
 if not actor or not (routes[seq] or poses[seq:sub(1,1)]) then return end
 local state={seq=seq,t=0}
 plan.cleanup=plan.cleanup or {}
 table.insert(plan.cleanup,function()
    if performing[actor]==state then performing[actor]=nil end
 end)
 plan.stage=function(i,k)
    state.t=(math.min(i,3)-1+k)*.67
    performing[actor]=state
 end
end
-- A FILMED SCENE HAS IT (client/BossSet): state = { joints = { name = CFrame }, body = CFrame?,
-- still = 0..1 }, read every frame. The joints lie over its own idling (over nothing when it is
-- still); body carries the whole of it from where the server has it. Let go, it eases home.
local staged=setmetatable({},{__mode="k"})
function D.stage(model,state) staged[model]=state end
function D.unstage(model,state)
 if staged[model]~=state then return end
 state.leave=os.clock()
end
-- (its scene is over and its body on the way back to its own pose)
function D.leaving(model) return staged[model]==nil or staged[model].leave~=nil end
-- -> joints, body, still (nil when no scene has it)
function D.staged(model)
 local s=staged[model]
 if not s then return nil end
 if not s.leave then return s.joints,s.body,s.still end
 local k=(os.clock()-s.leave)/.28
 if k>=1 then staged[model]=nil return nil end
 k=k*k*(3-2*k)
 local out={}
 for n,cf in s.joints do out[n]=cf:Lerp(CFrame.identity,k) end
 return out,s.body and s.body:Lerp(CFrame.identity,k),s.still*(1-k)
end
-- Also used at the first impact of each combat beat.
function D.accent(seq,beat,base,right,h,tint,fx)
 local route=routes[seq]
 if not route then return end
 local code=route:sub(beat,beat)
 local front=Vector3.yAxis:Cross(right)
 for i=1,8 do
    local x,y,z,l,rx,rz=path(code,i,8,.68)
    local at=base+(right*x+Vector3.yAxis*y+front*z)*h
    local tip=right*sin(rz)+Vector3.yAxis*(cos(rx)*cos(rz))+front*sin(rx)
    fx("CombatFx","streak",at-tip*(l*h*.5),at+tip*(l*h*.5),tint,h*.049,.31)
 end
end
function D.motion(model,pose,add,now)
 if staged[model] then return end
 local stage=performing[model]
 local sequence=if stage then stage.seq else model:GetAttribute("Dance")
 if not sequence then return end
 local attack=model:GetAttribute("BossMotion")=="overture" and model:GetAttribute("BossImpact")
 local t=if stage then stage.t elseif attack then now-attack+.46 else now-(model:GetAttribute("Overture") or 0)
 local step=if stage or not attack then .67 else .8
 if t<0 or t>=step*3 then return end
 local i=math.floor(t/step)+1
 local a=poses[sequence:sub(i,i)]
 if not a then return end
 local code=(routes[sequence] or sequence):sub(i,i)
 local k=t/step%1
 local pull=sin(pi*k)^2
 local strike=sin(2*pi*k)*pull
 local twist=a[4]*pull
 local pitch=a[3]*pull+.17*strike
 local reach,flare,roll,leg=0,0,0,0
 if code=="W" then flare=pull*.95 pitch-=strike*.6
 elseif code=="D" then pitch+=.61*strike leg=.62*pull
 elseif code=="S" then twist+=strike*1.6 roll=.27*pull
 elseif code=="H" then reach=strike*1.55 pitch-=strike*.64
 elseif code=="J" then pitch-=pull*.45 reach=-.42*pull
 elseif code=="F" then pitch+=.42*strike flare=.6*pull
 elseif code=="T" then roll=.38*strike reach=.31*pull
 elseif code=="L" then twist+=.31*pull*sin(5*pi*k) reach=.8*pull
 elseif code=="G" then flare=.86*strike reach=.4*pull
 elseif code=="A" then twist-=.57*pull reach=.79*pull
 elseif code=="Q" then leg=.94*pull pitch-=.39*pull
 elseif code=="K" then reach=-.81*strike twist+=.57*strike
 elseif code=="C" then pitch=.3*pull flare=.67*pull
 elseif code=="U" then pitch=-.45*strike reach=.62*pull
 else
    local x,y,_,_,rx,rz=path(code,3,8,k)
    twist+=.43*x*pull roll=.18*sin(rz)*pull reach=.52*y*pull flare=.3*cos(rx)*pull
 end
 local A=CFrame.Angles
 add(pose,"Body",A(pitch,twist*.55,strike*.09+roll))
 add(pose,"Torso",A(pitch*.86,twist*.63,roll*.8))
 add(pose,"Head",A(-pitch*.47+a[5]*strike,-twist*.7,0))
 add(pose,"Neck",A(.4*strike,twist*.42,0))
 add(pose,"Jaw",A(a[5]*pull,0,0))
 for n,s in {"R","L"} do
    local side=if n==1 then 1 else -1
    local limb=A(a[n]*pull+reach,side*strike*.22,side*(a[6]*pull+flare))
    add(pose,"Arm"..s,limb)
    add(pose,"Arm"..s.."2",limb)
    add(pose,"Fore"..s,A(-.5*a[n]*pull,0,0))
    add(pose,"Leg"..s,A(side*(strike*.34+leg),0,0))
    add(pose,"Wing"..s,A(.13*pull,side*strike,side*(a[6]*pull*.76+flare)))
 end
end
function D.hint(sequence)
 return poses[sequence:sub(1,1)][11].."   /   "..poses[sequence:sub(2,2)][11].."   /   "..poses[sequence:sub(3,3)][11]
end
function D.shots(P,moves,seq,origin,front,side,height,range,start,aim,fov,len,clear)
 local up=Vector3.yAxis
 local prev,last,lens=start,aim,fov
 local route=routes[seq] or seq
 for i=1,3 do
    local a=poses[seq:sub(i,i)]
    local code=route:sub(i,i)
    local top=string.find("DQMTI",code,1,true)
    local low=string.find("WCGUR",code,1,true)
    local crossing=string.find("SAKX",code,1,true)
    local look=origin+up*(height*(if low then .69 elseif top then .37 else a[9]))
    local angle=if crossing then math.sign(a[7]+.01)*.94 else a[7]*.8
    local point=clear(look,origin+(front*cos(angle)+side*sin(angle))*range+up*math.max(2,height*(if top then 1.23 elseif low then .16 else a[8])))
    local duration=if i==1 then len*.31 elseif i==2 then len*.34 else len*.35
    local dolly=moves.dolly(prev,point,last,look)
    local bend=if crossing then .27 elseif top then -.14 else .095
    local axis=if top then up else side
    local function sweep(k)
        local eye,target=dolly(k)
        return eye+axis*(sin(pi*k)*range*bend),target
    end
    local zoom=if low then 67 elseif top then 59 else math.max(52,a[10])
    P:shot(duration,sweep,{ease=if crossing then "inOut" else "smooth",fov={lens,zoom},roll={0,0}})
    prev,last,lens=point,look,zoom
 end
end
-- Stroke paths on a 3 by 3 grid. Each beat writes one part of a boss seal.
-- Directors own cue lifetimes so skipping an intro cancels the remaining strokes.
local marks={
 A="72946",B="24862",C="456",D="1793",E="147896321",F="75159",
 G="147963",H="753",I="258",J="15953",K="15369",L="74123",
 M="15937",N="15853",O="84268",P="75259",Q="12369",R="96321",
 S="98521",T="789852",U="741369",V="729",W="71539",X="951",Y="75859",Z="7913",
}
local voices={A="heavy.hit",B="earth.crack",C="heavy.hit",D="gate.red",E="bell.ring",F="gate.red",G="heavy.hit",H="frost.shatter",I="earth.crack",J="heavy.hit",K="earth.crack",L="heavy.hit",M="earth.crack",N="gate.red",O="bell.ring",P="frost.shatter",Q="earth.crack",R="heavy.hit",S="frost.shatter",T="bell.ring",U="gate.red",V="gate.red",W="earth.crack",X="heavy.hit",Y="bell.ring",Z="frost.shatter"}
function D.seal(code,center,side,size,tint,fx,sound)
 local last=nil
 for n in marks[code]:gmatch("%d") do
    local index=tonumber(n)-1
    local point=center+side*((index%3-1)*size)+Vector3.yAxis*((math.floor(index/3)-1)*size)
    if last then
        if code=="Z" or code=="Y" then fx("CombatFx","bolt",last,point,{color=tint,width=.22,life=.39,jitter=.05})
        else fx("CombatFx","streak",last,point,tint,math.clamp(size*.085,.12,.65),.49) end
    end
    last=point
 end
 fx("CombatFx","sparks",last,tint,4)
 sound(voices[code],center)
end
function D.cues(plan,score,base,side,h,tint,duration,fx,sound)
 D.direct(plan,score.script,base,side,h,tint)
 local size=math.clamp(h*.15,1.4,8)
 for i=1,3 do
    local code=score.script:sub(i,i)
    local offset=if i==2 then 0 else (i-2)*size*2.8
    local center=base+side*offset+Vector3.yAxis*(if i==2 then h*1.13 else h*.67)
    plan:at(duration*(.21+(i-1)*.29),function()
        if routes[score.script] then
            D.accent(score.script,i,base,side,h,tint,fx)
            sound(voices[code],center)
        else
            D.seal(code,center,side,size,tint,fx,sound)
        end
    end)
 end
end
return D
