# Usage : python tools/build.py shaders
# genere les fichiers d'entree par dimension, les menus, les textes et les identifiants de blocs
import os,sys,re,shutil
P=sys.argv[1]; VER='2.7.1'; NOM='MC LUMO SHADERS'
W=lambda p,s:(os.makedirs(os.path.dirname(P+'/'+p) or P,exist_ok=True),open(P+'/'+p,'w',encoding='utf-8',newline='\n').write(s))
PROG={ # nom : (source, defines)
'shadow':('shadow',''),'shadow_solid':('shadow','TERRPASS SOLIDPASS'),'shadow_cutout':('shadow','TERRPASS'),'shadow_entities':('shadow','ENTPASS'),'gbuffers_terrain_solid':('gbuffers','TERRAIN SOLIDPASS'),
'gbuffers_basic':('simple','LINES'),'gbuffers_line':('simple','LINES'),'gbuffers_skybasic':('simple','SKY SKYBASIC'),'gbuffers_skytextured':('simple','SKY SKYTEX'),
'gbuffers_damagedblock':('simple','CRACK'),'gbuffers_armor_glint':('simple','ECLAT'),'gbuffers_spidereyes':('simple','GLOWMUL=2.5'),'gbuffers_beaconbeam':('simple','FAISCEAU'),
'gbuffers_textured':('gbuffers','PARTICLE'),'gbuffers_textured_lit':('gbuffers','PARTICLE'),'gbuffers_weather':('gbuffers','PARTICLE WEATHER'),'gbuffers_clouds':('gbuffers','PARTICLE'),
'gbuffers_terrain':('gbuffers','TERRAIN'),'gbuffers_block':('gbuffers','BLOCKENT'),'gbuffers_entities':('gbuffers','ENTITY'),'gbuffers_hand':('gbuffers','HAND VSH_IMAGE'),'gbuffers_hand_water':('gbuffers','HAND LATE'),'gbuffers_entities_translucent':('gbuffers','ENTITY LATE'),'gbuffers_block_translucent':('gbuffers','BLOCKENT LATE'),
'gbuffers_water':('water',''),'dh_terrain':('dh_terrain',''),'dh_water':('water','DHWATER'),
'deferred':('screen','PASS_GI'),'deferred1':('screen','PASS_ATROUS1'),'deferred2':('screen','PASS_ATROUS2'),'deferred3':('screen','PASS_COMBINE'),'deferred4':('screen','PASS_REFLECT'),
'composite':('screen','PASS_WATER'),'composite1':('screen','PASS_TAA'),'composite2':('screen','PASS_BLOOM'),'composite3':('screen','PASS_LENS'),'composite4':('screen','PASS_TONE'),'composite5':('screen','PASS_FONDU'),'final':('screen','PASS_FINAL')}
for dim,dn in (('world0','OVERWORLD'),('world-1','NETHER'),('world1','END')):
    shutil.rmtree(P+'/'+dim,ignore_errors=True)
    for n,(src,defs) in PROG.items():
        for st in ('VSH','FSH'):
            d=''.join('#define '+x.replace('=',' ')+'\n' for x in defs.split())
            ext='#extension GL_ARB_shader_image_load_store : enable\n' if n.startswith(('shadow','gbuffers_hand')) else ''
            W(f'{dim}/{n}.{st.lower()}',f'#version 330 compatibility\n{ext}#define {st}\n#define {dn}\n{d}#include "/program/{src}.glsl"\n')
    for n,(src,x) in {'shadowcomp':('shadowcomp',''),'shadowcomp1':('lights','#define PASS_BIN1\n'),'shadowcomp2':('lights','#define PASS_BIN2\n'),'shadowcomp3':('lights','#define PASS_PLAYER\n'),'shadowcomp4':('formes','')}.items(): W(f'{dim}/{n}.csh',f'#version 430 compatibility\n#define CSH\n#define {dn}\n{x}#include "/program/{src}.glsl"\n')
W('dimension.properties','dimension.world0=*\ndimension.world-1=minecraft:the_nether\ndimension.world1=minecraft:the_end\n')
# --- blocs
col='white orange magenta light_blue yellow lime pink gray light_gray cyan purple blue brown green red black'.split()
wood='oak spruce birch jungle acacia dark_oak mangrove cherry pale_oak bamboo crimson warped'.split()
cop=[a+b for a in('','waxed_') for b in('copper_block','exposed_copper','weathered_copper','oxidized_copper','cut_copper','exposed_cut_copper','weathered_cut_copper','oxidized_cut_copper','chiseled_copper')]
stones='stone cobblestone mossy_cobblestone stone_brick mossy_stone_brick granite polished_granite diorite polished_diorite andesite polished_andesite cobbled_deepslate polished_deepslate deepslate_brick deepslate_tile brick mud_brick sandstone smooth_sandstone red_sandstone smooth_red_sandstone prismarine prismarine_brick dark_prismarine nether_brick red_nether_brick blackstone polished_blackstone polished_blackstone_brick end_stone_brick purpur quartz smooth_quartz tuff polished_tuff tuff_brick cut_copper exposed_cut_copper weathered_cut_copper oxidized_cut_copper waxed_cut_copper'.split()
B={10001:'short_grass grass fern dandelion poppy blue_orchid allium azure_bluet red_tulip orange_tulip white_tulip pink_tulip oxeye_daisy cornflower lily_of_the_valley wither_rose torchflower dead_bush oak_sapling spruce_sapling birch_sapling jungle_sapling acacia_sapling dark_oak_sapling cherry_sapling pale_oak_sapling wheat carrots potatoes beetroots sweet_berry_bush nether_sprouts crimson_roots warped_roots sugar_cane bush firefly_bush short_dry_grass tall_dry_grass closed_eyeblossom open_eyeblossom wildflowers pink_petals leaf_litter seagrass kelp kelp_plant',
10002:'tall_grass:half=lower large_fern:half=lower sunflower:half=lower lilac:half=lower rose_bush:half=lower peony:half=lower tall_grass:half=upper large_fern:half=upper sunflower:half=upper lilac:half=upper rose_bush:half=upper peony:half=upper tall_seagrass',
10003:' '.join(w+'_leaves' for w in wood[:9])+' azalea_leaves flowering_azalea_leaves vine mangrove_roots',
10010:'iron_block chiseled_iron iron_door iron_trapdoor anvil chipped_anvil damaged_anvil hopper cauldron water_cauldron heavy_core',10011:'gold_block raw_gold_block bell light_weighted_pressure_plate',10012:' '.join(cop),10013:'netherite_block ancient_debris',
10014:'diamond_block emerald_block lapis_block',10015:'quartz_block smooth_quartz quartz_bricks quartz_pillar chiseled_quartz_block polished_granite polished_diorite polished_andesite polished_deepslate polished_blackstone polished_tuff polished_basalt smooth_stone calcite prismarine_bricks dark_prismarine prismarine purpur_block purpur_pillar polished_sulfur polished_cinnabar',
10016:' '.join(c+'_concrete '+c+'_glazed_terracotta' for c in col),10017:' '.join(w+'_planks' for w in wood)+' bookshelf crafting_table barrel',10018:'obsidian crying_obsidian coal_block',10019:'clay mud packed_mud sponge wet_sponge moss_block',10020:'amethyst_block budding_amethyst',
10022:'cobblestone mossy_cobblestone stone_bricks mossy_stone_bricks cracked_stone_bricks chiseled_stone_bricks bricks mud_bricks cobbled_deepslate deepslate_bricks cracked_deepslate_bricks deepslate_tiles cracked_deepslate_tiles chiseled_deepslate nether_bricks cracked_nether_bricks red_nether_bricks chiseled_nether_bricks polished_blackstone_bricks cracked_polished_blackstone_bricks end_stone_bricks tuff_bricks chiseled_tuff_bricks resin_bricks',
10023:'snow_block powder_snow soul_sand soul_soil '+' '.join(c+'_wool' for c in col),10025:'dirt grass_block rooted_dirt podzol mycelium',10026:'stone infested_stone deepslate infested_deepslate netherrack bedrock sculk',10027:'sand red_sand '+' '.join(c+'_concrete_powder' for c in col),
10024:' '.join(p+w+q for w in wood[:9] for p in('','stripped_') for q in('_log','_wood'))+' bamboo_block stripped_bamboo_block '+' '.join(p+w+q for w in wood[10:] for p in('','stripped_') for q in('_stem','_hyphae')),
10030:'water flowing_water bubble_column',10031:'ice packed_ice blue_ice frosted_ice',10032:'glass glass_pane tinted_glass '+' '.join(c+'_stained_glass '+c+'_stained_glass_pane' for c in col),10033:'slime_block honey_block',10034:'nether_portal',10070:'end_portal end_gateway',
10050:'lava flowing_lava lava_cauldron',10051:'torch wall_torch lantern:hanging=true lantern:hanging=false campfire:lit=true jack_o_lantern copper_torch copper_wall_torch '+' '.join(c+'_candle:lit=true' for c in col)+' candle:lit=true',10052:'fire',10053:'soul_fire soul_torch soul_wall_torch soul_lantern soul_campfire:lit=true',
10065:'redstone_block',10054:'redstone_torch:lit=true redstone_wall_torch:lit=true redstone_ore:lit=true deepslate_redstone_ore:lit=true',10055:'glowstone redstone_lamp:lit=true furnace:lit=true blast_furnace:lit=true smoker:lit=true',10056:'sea_lantern end_rod conduit sea_pickle:waterlogged=true',10066:'beacon',
10057:'ochre_froglight',10058:'verdant_froglight',10059:'pearlescent_froglight',10060:'shroomlight cave_vines:berries=true cave_vines_plant:berries=true '+' '.join(x+'copper_bulb:lit=true' for x in('','exposed_','weathered_','oxidized_','waxed_','waxed_exposed_','waxed_weathered_','waxed_oxidized_')),10061:'respawn_anchor:charges=1 respawn_anchor:charges=2 respawn_anchor:charges=3 respawn_anchor:charges=4',10062:'glow_lichen sculk_catalyst sculk_sensor calibrated_sculk_sensor',
10063:'amethyst_cluster large_amethyst_bud medium_amethyst_bud small_amethyst_bud',10064:'magma_block',
10080:'coal_ore deepslate_coal_ore',10081:'iron_ore deepslate_iron_ore',10082:'copper_ore deepslate_copper_ore',10083:'gold_ore deepslate_gold_ore nether_gold_ore gilded_blackstone',10084:'redstone_ore:lit=false deepslate_redstone_ore:lit=false',10085:'lapis_ore deepslate_lapis_ore',10086:'diamond_ore deepslate_diamond_ore',10087:'emerald_ore deepslate_emerald_ore',10088:'nether_quartz_ore',
10103:'dirt_path',
10100:' '.join(s+'_slab:type=bottom '+s+'_slab:type=top '+s+'_stairs' for s in stones+wood)+' stone_brick_wall cobblestone_wall '+' '.join(c+'_carpet '+c+'_bed' for c in col)+' farmland dirt_path chest trapped_chest ender_chest enchanting_table stonecutter lectern cactus cake daylight_detector snow:layers=1 snow:layers=2 snow:layers=3 snow:layers=4 snow:layers=5 snow:layers=6 snow:layers=7 '+' '.join(w+'_trapdoor '+w+'_door '+w+'_fence '+w+'_fence_gate' for w in wood)}
import json
LS=json.load(open(os.path.dirname(os.path.abspath(__file__))+'/lists.json'))
FIX='vine glow_lichen sculk_vein spore_blossom cobweb sugar_cane kelp kelp_plant weeping_vines weeping_vines_plant twisting_vines twisting_vines_plant cave_vines cave_vines_plant pale_hanging_moss hanging_roots cactus_flower'.split()
MET=['iron_door','iron_trapdoor','hopper','cauldron','water_cauldron','anvil','chipped_anvil','damaged_anvil','iron_bars','iron_chain','chain']+[p+q+'copper_'+r for p in('','waxed_') for q in('','exposed_','weathered_','oxidized_') for r in('door','trapdoor')]
ID={}
for k,v in B.items():
    if k!=10100:
        for x in v.split(): ID.setdefault(x,k)
drop=set(FIX+MET+['tall_grass','large_fern','sunflower','lilac','rose_bush','peony','tall_seagrass','light_weighted_pressure_plate','lava_cauldron'])
ID={x:k for x,k in ID.items() if x.split(':')[0] not in drop or k in(10060,10062)}
have={x.split(':')[0] for x in ID}
def put(xs,k):
    for x in xs:
        if x.split(':')[0] not in have: ID[x]=k
put([x for x in FIX if x not in('glow_lichen','cave_vines','cave_vines_plant')],10004); ID['cave_vines:berries=false']=10004; ID['cave_vines_plant:berries=false']=10004; put(MET,10021); ID['lava_cauldron']=10050
have={x.split(':')[0] for x in ID}
dbl=set(LS['double'])|{'tall_grass','large_fern','sunflower','lilac','rose_bush','peony','tall_seagrass','small_dripleaf','pitcher_crop'}
for x in sorted(dbl): ID[x+':half=lower']=10002; ID[x+':half=upper']=10005
have|=dbl
put([x for x in LS['plant'] if x!='dried_kelp_block'],10001); put(LS['leaves'],10003)
sl=sorted(set(LS['slab'])|{s+'_slab' for s in stones+wood}); st=sorted(set(LS['stairs'])|{s+'_stairs' for s in stones+wood})
for x in sl: ID[x+':type=bottom']=10101; ID[x+':type=top']=10102
for x in st: ID[x+':half=bottom']=10101; ID[x+':half=top']=10102
have={x.split(':')[0] for x in ID}
put(LS['thin']+[x for x in B[10100].split() if not x.split(':')[0].endswith(('_slab','_stairs'))],10100)
B={k:' '.join(x for x,j in ID.items() if j==k) for k in sorted(set(ID.values()))}
OLD={10001:'tallgrass deadbush yellow_flower red_flower sapling wheat carrots potatoes beetroots reeds nether_wart',10002:'double_plant',10003:'leaves leaves2',10004:'vine web',10010:'iron_block',10021:'iron_door iron_trapdoor anvil hopper cauldron iron_bars',10011:'gold_block',10014:'diamond_block emerald_block lapis_block',10015:'quartz_block',10016:'concrete',10017:'planks bookshelf crafting_table',10018:'obsidian coal_block',10019:'clay sponge',
10030:'water flowing_water',10031:'ice packed_ice',10032:'glass glass_pane stained_glass stained_glass_pane',10033:'slime',10034:'portal',10050:'lava flowing_lava',10051:'torch lit_pumpkin',10052:'fire',10065:'redstone_block',10054:'redstone_torch lit_redstone_ore',10055:'glowstone lit_redstone_lamp lit_furnace',10056:'sea_lantern end_rod',10066:'beacon',10064:'magma',
10080:'coal_ore',10081:'iron_ore',10083:'gold_ore',10084:'redstone_ore',10085:'lapis_ore',10086:'diamond_ore',10087:'emerald_ore',10088:'quartz_ore',10100:'ladder wooden_door stone_pressure_plate wooden_pressure_plate rail golden_rail detector_rail activator_rail unpowered_repeater powered_repeater unpowered_comparator powered_comparator stone_slab stone_slab2 wooden_slab oak_stairs stone_stairs brick_stairs stone_brick_stairs nether_brick_stairs sandstone_stairs quartz_stairs carpet bed farmland grass_path chest trapped_chest ender_chest cake snow_layer cactus trapdoor fence fence_gate'}
bl=lambda D:'\n'.join(f'block.{k}={v}' for k,v in D.items())
W('block.properties','# identifiants MC LUMO\n#if MC_VERSION >= 11300\n'+bl(B)+'\n#else\n'+bl(OLD)+'\n#endif\n')
I={10051:'torch lantern jack_o_lantern campfire lava_bucket glowstone copper_torch blaze_rod',10053:'soul_torch soul_lantern soul_campfire',10054:'redstone_torch redstone_block',10080:'coal_ore deepslate_coal_ore',10081:'iron_ore deepslate_iron_ore',10082:'copper_ore deepslate_copper_ore',10083:'gold_ore deepslate_gold_ore nether_gold_ore gilded_blackstone',10084:'redstone_ore deepslate_redstone_ore',10085:'lapis_ore deepslate_lapis_ore',10086:'diamond_ore deepslate_diamond_ore',10087:'emerald_ore deepslate_emerald_ore',10088:'nether_quartz_ore',10056:'sea_lantern end_rod beacon nether_star',10057:'ochre_froglight',10058:'verdant_froglight',10059:'pearlescent_froglight'}
met=lambda k:[f'{k}_{x}' for x in 'sword axe pickaxe shovel hoe spear helmet chestplate leggings boots horse_armor nautilus_armor'.split()]
I[10010]=' '.join(['iron_block','iron_ingot','iron_nugget','heavy_core','iron_door','iron_trapdoor','iron_bars','iron_chain','chain','anvil','chipped_anvil','damaged_anvil','hopper','cauldron','minecart','chest_minecart','furnace_minecart','hopper_minecart','tnt_minecart','bucket','water_bucket','milk_bucket','powder_snow_bucket','shears','flint_and_steel','mace','compass','chainmail_helmet','chainmail_chestplate','chainmail_leggings','chainmail_boots']+met('iron'))
I[10011]=' '.join(['gold_block','gold_ingot','gold_nugget','raw_gold_block','bell','clock','golden_apple','enchanted_golden_apple','golden_carrot']+met('golden'))
I[10012]=' '.join(['copper_block','cut_copper','chiseled_copper','copper_ingot','copper_nugget','copper_grate','copper_bars','copper_chain','copper_door','copper_trapdoor','copper_chest','lightning_rod','spyglass','brush']+met('copper'))
I[10013]=' '.join(['netherite_block','netherite_ingot','netherite_scrap','ancient_debris']+met('netherite'))
I[10014]=' '.join(['diamond','diamond_block','emerald','emerald_block','lapis_block','trident','prismarine_crystals']+met('diamond'))
I[10018]='obsidian crying_obsidian coal_block'; I[10020]='amethyst_block amethyst_shard amethyst_cluster ender_pearl ender_eye'
W('entity.properties','entity.10200=current_player\n')
W('item.properties','\n'.join(f'item.{k}={v}' for k,v in I.items())+'\n')
exec(open(os.path.dirname(os.path.abspath(__file__))+'/menus.py',encoding='utf-8').read())
print('programmes',len(PROG)*6+3)
