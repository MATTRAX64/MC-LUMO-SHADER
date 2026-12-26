# menus, presets, textes (fr/en)
# --- options : nom -> (fr, aide, en, {valeur:(fr,en)})
Q=lambda *a:{str(i):x for i,x in enumerate(a)}
O={
'LOOK':('Rendu','Style général des couleurs. Minecraft RTX = contrasté et lumineux ; Reimagined = doux ; Vanilla = couleurs du jeu ; Cinéma = teintes de film.','Look',Q('Vanilla','Reimagined','Minecraft RTX','Cinéma')),
'AA_MODE':('Lissage des bords','Adoucit les bords en escalier. FXAA = très léger. TAA = le plus propre, conseillé avec le raytracing (il enlève aussi le grain).','Anti-aliasing',Q('Désactivé','FXAA (léger)','TAA (propre)')),
'SHARPEN':('Netteté','Rend l\'image plus nette. Utile avec le TAA.','Sharpening',None),
'SHADOW_QUALITY':('Qualité des ombres','Ombres du soleil et de la lune. « Réalistes » = plus floues quand l\'objet est loin du sol.','Shadows',Q('Désactivées','Simples','Douces','Réalistes','Réalistes +')),
'shadowMapResolution':('Finesse des ombres','Plus haut = ombres plus nettes, mais plus lourd.','Shadow resolution',None),
'shadowDistance':('Distance des ombres','En blocs.','Shadow distance',None),
'sunPathRotation':('Angle du soleil','Incline la course du soleil.','Sun angle',None),
'PLAYER_REFLECT':('Toi dans les reflets','Affiche ton personnage avec son skin dans le fer, l\'eau et le verre. Demande les reflets en Raytracing.','Player in reflections',None),
'SHAPE_REFLECT':('Torches et plantes','Même quand elles sont derrière toi. Demande les reflets en Raytracing.','Torches and plants',None),
'SHADOW_PIXEL':('Ombres cubiques','Bords carrés alignés sur les pixels des blocs, comme sur Bedrock. Pour les ombres du soleil et de la lune. Les torches en raytracing gardent des ombres douces.','Pixelated shadows',{'0':'Désactivées','16':'Pixels','8':'Gros cubes'}),
'LAMP_FADE':('Fondu des lampes','Une lampe posée, cassée ou prise en main s\'allume et s\'éteint en douceur (environ une demi-seconde).','Lamp fade',None),
'SHADOW_SOFT':('Douceur des ombres','Bas = bords nets, haut = bords flous.','Shadow softness',None),
'SHADOW_DARK':('Force des ombres','Assombrit les zones à l\'ombre. Avec la lumière en raytracing, règle plutôt « Lumière rebondie ».','Shadow darkness',None),
'CONTACT_SHADOWS':('Ombres de contact','Petites ombres très précises au pied des objets, même au loin.','Contact shadows',Q('Désactivées','Courtes','Longues')),
'SHADOW_COLORED':('Ombres colorées','Le verre teinté et l\'eau colorent la lumière.','Colored shadows',None),
'SHADOW_ENTITIES':('Ombres des entités','','Entity shadows',None),
'TORCH_SHADOWS':('Ombres des torches','Chaque torche ou lampe projette de vraies ombres. Marche quand « Lumière des blocs » est sur Raytracing.','Torch shadows (RT)',Q('Désactivées','Légères','Normales','Précises')),
'VIBRANCE':('Couleurs vives','Renforce surtout les couleurs ternes, sans saturer le reste.','Vibrance',None),
'GAMMA_ADJ':('Gamma','Éclaircit ou assombrit surtout les tons moyens.','Gamma',None),
'BLACK_LEVEL':('Niveau des noirs','Haut = noirs délavés, bas = noirs profonds.','Black level',None),
'HIGHLIGHTS':('Zones claires','','Highlights',None),
'TINT_R':('Rouge','','Red',None),'TINT_G':('Vert','','Green',None),'TINT_B':('Bleu','','Blue',None),
'HUE':('Décalage des teintes','Fait tourner toutes les couleurs.','Hue shift',None),
'FILTER':('Filtre','','Filter',Q('Aucun','Noir et blanc','Sépia','Très coloré','Pastel','Néon','Bande dessinée','Vision nocturne')),
'LIGHT_MODE':('Lumière des blocs','Colorée = chaque bloc éclaire avec sa couleur. Raytracing = des rayons rebondissent sur les blocs (ombres douces, rebonds de couleur), comme Minecraft RTX. Très lourd : carte graphique récente conseillée.','Block lighting',Q('Classique','Colorée','Raytracing')),
'REFLECT':('Reflets','Ciel seulement = léger. Écran = reflète ce qui est visible. Raytracing = reflète aussi les blocs hors de l\'écran.','Reflections',Q('Désactivés','Ciel seulement','Écran','Raytracing')),
'VOXEL_SIZE':('Portée du raytracing','Taille en blocs de la zone autour de toi où marchent la lumière colorée et le raytracing.','Ray tracing range',None),
'GI_RES':('Précision des rayons','Pleine = un rayon par pixel (très lourd).','Ray resolution',{'1':'Pleine','2':'Moitié','3':'Tiers'}),
'GI_RAYS':('Rayons par pixel','Plus = moins de grain, mais plus lourd.','Rays per pixel',None),
'GI_DIST':('Longueur des rayons','En blocs.','Ray length',None),
'GI_POWER':('Lumière rebondie','','Bounce strength',None),
'GI_DENOISE':('Anti-grain','Nettoie le grain du raytracing.','Denoiser',Q('Désactivé','Léger','Moyen','Fort')),
'AO_MODE':('Ombres des coins','Occlusion ambiante.','Ambient occlusion',Q('Désactivées','Rapides','Belles')),
'SUN_POWER':('Force du soleil','','Sun strength',None),'BLOCKLIGHT_POWER':('Torches et lampes','','Block light strength',None),'NIGHT_LIGHT':('Luminosité de la nuit','','Night brightness',None),
'PBR_MODE':('Matériaux','Auto = le shader devine métal, pierre polie, verre… et utilise ton pack s\'il en contient. Pack seulement = uniquement les textures LabPBR.','Materials',Q('Désactivés','Auto + pack','Pack seulement')),
'GEN_NORMALS':('Relief automatique','Fabrique les normal maps tout seul, sans pack spécial.','Generated normals',None),
'PACK_NORMALS':('Normal maps du pack','Utilise les normal maps du pack de textures s\'il en a.','Pack normal maps',None),
'NORMAL_STRENGTH':('Force du relief','','Normal strength',None),
'POM':('Vraie profondeur','Height maps : creuse les textures en 3D (parallax). Lourd.','Parallax (height maps)',None),
'POM_AUTO':('Pixels en relief','Chaque pixel de la texture devient un petit bloc en relief, réglé selon le type de bloc. Marche avec tous les packs.','Generated height maps',None),
'POM_DEPTH':('Profondeur','','Parallax depth',None),'POM_STEPS':('Précision profondeur','','Parallax quality',None),
'PACK_SPECULAR':('Specular maps du pack','Reflets et métal définis par le pack (LabPBR).','Pack specular maps',None),
'REFLECT_STEPS':('Précision des reflets','','Reflection quality',None),'REFLECT_DIST':('Distance des reflets','En blocs.','Reflection distance',None),
'REFLECT_ROUGH':('Reflets flous sur le mat','Les surfaces peu lisses reflètent flou, comme en vrai.','Rough reflections',None),'REFLECT_POWER':('Force des reflets','','Reflection strength',None),'SMOOTH_BOOST':('Brillance des blocs','','Smoothness',None),
'RAIN_PUDDLES':('Flaques sous la pluie','','Rain puddles',None),'EMISSIVE_POWER':('Éclat des lampes','','Emissive strength',None),'ORE_GLOW':('Minerais brillants','Fait briller les minerais visibles. Vérifie les règles de ton serveur.','Glowing ores',{'0':'Désactivés'}),
'CLOUD_MODE':('Nuages','','Clouds',Q('Désactivés','Plats','Blocs 3D','Style Reimagined')),'CLOUD_HEIGHT':('Hauteur des nuages','','Cloud height',None),
'VL_MODE':('Rayons de lumière','Rayons du soleil et halo coloré dans l\'air.','Light shafts',Q('Désactivés','Rapides','Beaux')),'VL_POWER':('Force des rayons','','Light shaft strength',None),'FOG_POWER':('Brouillard','','Fog',None),
'WATER_WAVES':('Vagues','','Waves',None),'WATER_CLARITY':('Clarté de l\'eau','','Water clarity',None),'WAVING_PLANTS':('Plantes qui bougent','','Waving plants',None),'STARS':('Étoiles','','Stars',None),
'FULLBRIGHT':('Full bright','Tout est éclairé au maximum. Vérifie les règles de ton serveur.','Full bright',None),
'MIN_LIGHT':('Lumière minimum','Éclaircit les endroits noirs sans enlever les ombres. En %.','Minimum light',None),
'HAND_LIGHT':('Torche en main','L\'objet lumineux tenu éclaire autour de toi.','Held light',Q('Désactivée','Douce','Forte')),
'FLASHLIGHT':('Lampe torche','Faisceau devant toi. « Avec objet lumineux » : prends une torche ou une lanterne en main pour l\'allumer.','Flashlight',Q('Désactivée','Avec objet lumineux','Toujours')),
'FLASH_ANGLE':('Largeur du faisceau','','Beam angle',None),'FLASH_RANGE':('Portée du faisceau','En blocs.','Beam range',None),'FLASH_POWER':('Force du faisceau','','Beam strength',None),'FLASH_COLOR':('Couleur lampe','','Beam color',Q('Blanc','Ancienne ampoule','Bleu froid','Rouge','Vision nocturne')),
'LIGHT_LEVELS':('Zones à monstres','Croix rouge = lumière 0, un monstre peut apparaître. Croix jaune = lumière 7 ou moins.','Light level overlay',None),
'OUTLINE':('Contours des blocs','','Outlines',Q('Désactivés','Noirs (BD)','Clairs')),
'HORROR':('Mode horreur','Nuit noire, brouillard, couleurs ternes, grain et lumières qui vacillent. À combiner avec la lampe torche.','Horror mode',None),
'HORROR_DARK':('Obscurité','','Darkness',None),'HORROR_FOG':('Brouillard d\'horreur','','Horror fog',None),'HORROR_FLICKER':('Lumières qui vacillent','','Flickering lights',None),
'VHS':('Vieille caméra (VHS)','','VHS camera',None),'VHS_POWER':('Force de l\'effet VHS','','VHS strength',None),
'BLOOM':('Halo lumineux','','Bloom',None),'DOF':('Flou d\'arrière-plan','','Depth of field',Q('Désactivé','Léger','Moyen','Fort')),'MOTION_BLUR':('Flou de mouvement','','Motion blur',Q('Désactivé','Léger','Moyen','Fort')),'GRAIN':('Grain','','Film grain',None),'VIGNETTE':('Bords sombres','','Vignette',None),'CHROMA':('Aberration chromatique','','Chromatic aberration',None),
'EXPOSURE':('Luminosité générale','','Exposure',None),'SATURATION':('Intensité des couleurs','','Saturation',None),'CONTRAST':('Contraste','','Contrast',None),'WARMTH':('Froid / chaud','','Temperature',None)}
DISPO='Disponible sur : Iris 1.6 ou plus (Fabric, Quilt, NeoForge), Oculus récent (Forge) ou Angelica (1.7.10), avec une carte OpenGL 4.3 ou plus. Indisponible sur OptiFine et sur Mac.'
I=lambda k,n,c,e: O.__setitem__(k,(n,c,e,{'0':' '}))
I('INFO_RT','Raytracing : disponible sur...',DISPO,'Ray tracing: available on...'); O['INFO_RT'][3]['0']='§b?'
CRV={}
def C_(k,n,v,c,e,ev): O[k]=(n,c,e,{'0':v}); CRV[k]=(v,ev)
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import credits
LIG=credits.lignes(VER)
for i_,(a_,b_) in enumerate(LIG): C_(f'CR_{i_+1}','§r',a_,'','§r',b_)
for k in ('LIGHT_MODE','VOXEL_SIZE','GI_RES','GI_RAYS','GI_DIST','GI_DENOISE','GI_POWER','TORCH_SHADOWS','PLAYER_REFLECT','SHAPE_REFLECT','REFLECT_DIST'):
    n,c,e,v=O[k]; O[k]=(n,(c+' ' if c else '')+DISPO,e,v)
O['REFLECT_BOUNCES']=('Reflets en chaîne','','Mirror bounces',None)
for k in ('REFLECT_BOUNCES',): n,c,e,v=O[k]; O[k]=(n,DISPO,e,v)
S={ # huit grandes pages, chacune range ses reglages par sujet ; le reste dans « Reglages avances »
'RAPIDE':('Réglages rapides','Quick settings','LOOK AA_MODE SHADOW_QUALITY REFLECT LIGHT_MODE CLOUD_MODE EXPOSURE MIN_LIGHT'),
'LUMIERES':('Lumières et ombres','Lights and shadows','[RT] [LAMPES] [OMBRES] [REFLETS]'),
'RT':('Lumière et raytracing','Light and ray tracing','LIGHT_MODE TORCH_SHADOWS GI_POWER INFO_RT [RT_PLUS]'),
'RT_PLUS':('Réglages avancés','Advanced','VOXEL_SIZE GI_RES GI_RAYS GI_DIST GI_DENOISE'),
'LAMPES':('Soleil et lampes','Sun and lamps','SUN_POWER NIGHT_LIGHT BLOCKLIGHT_POWER EMISSIVE_POWER LAMP_FADE'),
'OMBRES':('Ombres','Shadows','SHADOW_QUALITY SHADOW_PIXEL SHADOW_DARK SHADOW_SOFT shadowDistance AO_MODE [OMBRES_PLUS]'),
'OMBRES_PLUS':('Réglages avancés','Advanced','shadowMapResolution CONTACT_SHADOWS SHADOW_COLORED SHADOW_ENTITIES sunPathRotation'),
'REFLETS':('Reflets','Reflections','REFLECT REFLECT_POWER REFLECT_BOUNCES PLAYER_REFLECT SHAPE_REFLECT [REFLETS_PLUS]'),
'REFLETS_PLUS':('Réglages avancés','Advanced','REFLECT_DIST REFLECT_STEPS REFLECT_ROUGH'),
'BLOCS':('Blocs et textures','Blocks and textures','[RELIEF] [MATIERES] WAVING_PLANTS OUTLINE'),
'RELIEF':('Relief des blocs','Block relief','GEN_NORMALS NORMAL_STRENGTH POM POM_AUTO POM_DEPTH [RELIEF_PLUS]'),
'RELIEF_PLUS':('Réglages avancés','Advanced','PACK_NORMALS POM_STEPS'),
'MATIERES':('Matériaux','Materials','PBR_MODE SMOOTH_BOOST ORE_GLOW PACK_SPECULAR'),
'MONDE':('Ciel, eau et brouillard','Sky, water and fog','[CIEL] [EAU] [BRUME]'),
'CIEL':('Ciel et nuages','Sky and clouds','CLOUD_MODE CLOUD_HEIGHT STARS'),
'EAU':('Eau et pluie','Water and rain','WATER_WAVES WATER_CLARITY RAIN_PUDDLES'),
'BRUME':('Brouillard et rayons','Fog and light shafts','FOG_POWER VL_MODE VL_POWER'),
'IMAGE':('Image et filtres','Image and filters','LOOK EXPOSURE AA_MODE SHARPEN [COULEURS] [CAMERA]'),
'COULEURS':('Filtres de couleur','Color filters','FILTER CONTRAST SATURATION VIBRANCE WARMTH HUE [COULEURS_PLUS]'),
'COULEURS_PLUS':('Réglages avancés','Advanced','GAMMA_ADJ BLACK_LEVEL HIGHLIGHTS TINT_R TINT_G TINT_B'),
'CAMERA':('Effets de caméra','Camera effects','BLOOM DOF MOTION_BLUR VIGNETTE GRAIN CHROMA'),
'HORREUR':('Mode horreur','Horror mode','HORROR HORROR_DARK HORROR_FOG HORROR_FLICKER NIGHT_LIGHT [LAMPE] [VHS]'),
'LAMPE':('Lampe torche','Flashlight','FLASHLIGHT FLASH_POWER FLASH_COLOR FLASH_ANGLE FLASH_RANGE HAND_LIGHT'),
'VHS':('Vieille caméra (VHS)','VHS camera','VHS VHS_POWER GRAIN VIGNETTE CHROMA'),
'VISION':('Voir dans le noir','See in the dark','FULLBRIGHT MIN_LIGHT HAND_LIGHT LIGHT_LEVELS [LAMPE]'),
'CREDITS':('Crédits','Credits',' '.join(f'CR_{i+1}' for i in range(len(LIG))))}
PK='shadowMapResolution shadowDistance SHADOW_QUALITY LIGHT_MODE REFLECT AA_MODE SHARPEN AO_MODE PBR_MODE GEN_NORMALS POM POM_AUTO CLOUD_MODE VL_MODE BLOOM WAVING_PLANTS RAIN_PUDDLES STARS VOXEL_SIZE GI_RES GI_RAYS GI_DIST GI_DENOISE REFLECT_STEPS REFLECT_ROUGH CONTACT_SHADOWS TORCH_SHADOWS REFLECT_BOUNCES REFLECT_DIST'.split()
R={ # 4 presets, chacun ajoute des effets visibles
'LOW':('Low',      '512 48.0 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 0 64 3 1 12 0 10 0 0 0 1 48'),
'MEDIUM':('Medium','1024 96.0 2 0 1 1 2 1 1 0 0 0 3 0 3 1 1 1 64 3 1 12 0 10 0 0 0 1 48'),
'HIGH':('High',    '2048 128.0 3 1 2 2 4 2 1 1 1 1 3 2 3 1 1 1 128 2 1 24 3 32 1 1 1 1 64'),
'RTX':('RTX',      '3072 128.0 4 2 3 2 4 1 1 1 1 1 3 2 4 1 1 1 192 2 1 32 3 32 1 1 2 4 96')}
# les valeurs par defaut du shader = preset Medium
def defaut(nom):
    f=P+'/lib/settings.glsl'; t=open(f,encoding='utf-8').read()
    for o,x in zip(PK,R[nom][1].split()):
        if re.search(rf'^(?://)?#define {o}\s*$',t,re.M): t=re.sub(rf'^(?://)?#define {o}\s*$',('' if x=='1' else '//')+f'#define {o}',t,flags=re.M)
        else: t,n=re.subn(rf'^(#define {o} |const \w+ {o} = )[-\d.]+',lambda m:m[1]+x,t,flags=re.M); assert n==1,(o,n)
    open(f,'w',encoding='utf-8',newline='\n').write(t)
defaut('MEDIUM')
BOOL=set(re.findall(r'^(?://)?#define (\w+)\s*$',open(P+'/lib/settings.glsl',encoding='utf-8').read(),re.M))
vals={m[1]:m[2].split() for m in re.finditer(r'^(?:#define|const \w+) (\w+)(?: =)? [^\n]*?// \[([^\]]*)\]',open(P+'/lib/settings.glsl',encoding='utf-8').read(),re.M)}
prof=''
for k,(n,v) in R.items():
    v=v.split(); assert len(v)==len(PK),(k,len(v),len(PK)); it=[]
    for o,x in zip(PK,v):
        if o in BOOL: it.append(o if x=='1' else '!'+o)
        else: assert x in vals[o],(k,o,x); it.append(f'{o}={x}')
    prof+=f'profile.{k}='+' '.join(it)+'\n'
def page(t):
    for o in t.replace('@','').split(): assert (o[1:-1] in S if o[0]=='[' else o in O),o
    return t.replace('@','')
MAIN='<profile> [RAPIDE] [LUMIERES] [BLOCS] [MONDE] [IMAGE] [HORREUR] [VISION] [CREDITS]'
RTOK='#if defined IRIS_FEATURE_CUSTOM_IMAGES && defined IRIS_FEATURE_COMPUTE_SHADERS'
pr='# MC LUMO SHADERS - genere par build.py\niris.features.optional=CUSTOM_IMAGES COMPUTE_SHADERS BLOCK_EMISSION_ATTRIBUTE REVERSED_CULLING ENTITY_TRANSLUCENT\n'
pr+='''oldLighting=false
separateAo=true
oldHandLight=false
dynamicHandLight=true
underwaterOverlay=false
vignette=false
beacon.beam.depth=true
rain.depth=false
particles.ordering=mixed
shadowTranslucent=true
#if SHADOW_QUALITY < 2 || !defined SHADOW_ENTITIES
shadowEntities=false
shadowBlockEntities=false
#endif
#if CLOUD_MODE > 0
clouds=off
#endif
texture.noise=textures/nuages.png
alphaTest.gbuffers_water=GREATER 0.0001
alphaTest.gbuffers_textured=GREATER 0.0001
alphaTest.gbuffers_weather=GREATER 0.0001
alphaTest.gbuffers_skytextured=GREATER 0.0001
alphaTest.gbuffers_skybasic=GREATER 0.0001
alphaTest.gbuffers_spidereyes=GREATER 0.0001
alphaTest.gbuffers_beaconbeam=GREATER 0.0001
alphaTest.gbuffers_damagedblock=GREATER 0.004
blend.gbuffers_water=SRC_ALPHA ONE_MINUS_SRC_ALPHA ONE ONE_MINUS_SRC_ALPHA
blend.dh_water=SRC_ALPHA ONE_MINUS_SRC_ALPHA ONE ONE_MINUS_SRC_ALPHA
'''
for p in ('gbuffers_water','dh_water','gbuffers_entities','gbuffers_block','gbuffers_hand'): pr+=f'blend.{p}.colortex1=off\nblend.{p}.colortex2=off\n'
# particules, textes, pseudos, interfaces de mods : estompent le materiau cache derriere eux
pr+='blend.gbuffers_damagedblock.colortex2=DST_COLOR SRC_COLOR ZERO ONE\n'
for p in ('gbuffers_basic','gbuffers_line','gbuffers_beaconbeam','gbuffers_textured','gbuffers_textured_lit','gbuffers_weather','gbuffers_clouds','gbuffers_entities_translucent','gbuffers_block_translucent','gbuffers_hand_water'): pr+=f'blend.{p}.colortex2=ZERO ONE_MINUS_SRC_ALPHA ZERO ONE_MINUS_SRC_ALPHA\n'
vox='(LIGHT_MODE > 0 || REFLECT == 3) && defined IRIS_FEATURE_CUSTOM_IMAGES && defined IRIS_FEATURE_COMPUTE_SHADERS'
gb='REFLECT > 0 || AO_MODE > 0 || OUTLINE > 0 || LIGHT_MODE == 2'
pr+='''# lampe tenue : fondu
variable.int.mainId=if(heldItemId >= 10050 && heldItemId < 10090, heldItemId, heldItemId2)
variable.float.mainL=max(max(heldBlockLightValue, heldBlockLightValue2) / 15.0, if(heldItemId == 10084 || heldItemId2 == 10084, 0.4, 0.0))
uniform.float.mainR=smooth(1, mainL * if(mainId == 10059, 1.0, if(mainId == 10058, 0.5, if(mainId == 10057, 1.0, if(mainId == 10056, 0.62, if(mainId == 10054 || mainId == 10084, 1.0, if(mainId == 10053, 0.22, 1.0)))))), 1.2, 1.7)
uniform.float.mainV=smooth(2, mainL * if(mainId == 10059, 0.58, if(mainId == 10058, 1.0, if(mainId == 10057, 0.8, if(mainId == 10056, 0.88, if(mainId == 10054 || mainId == 10084, 0.16, if(mainId == 10053, 0.7, 0.56)))))), 1.2, 1.7)
uniform.float.mainB=smooth(3, mainL * if(mainId == 10059, 0.92, if(mainId == 10058, 0.52, if(mainId == 10057, 0.45, if(mainId == 10056, 1.0, if(mainId == 10054 || mainId == 10084, 0.08, if(mainId == 10053, 1.0, 0.24)))))), 1.2, 1.7)
uniform.float.mainF=smooth(4, mainL, 1.2, 1.7)
uniform.float.mainOk=1.0
# sol sec : pas de pluie dans le desert (1), un peu d'humidite sous la neige (0.7), mouille sous la pluie (0)
uniform.float.solSec=smooth(5, if(biome_precipitation == 1, 0.0, if(biome_precipitation == 2, 0.7, 1.0)), 30, 30)
# nuages : la pluie arrive en 5 secondes, eux prennent une trentaine de secondes, depart et arrivee en douceur
variable.float.nuageL=smooth(6, rainStrength, 40, 40)
uniform.float.nuageR=1.0 + smooth(7, nuageL, 40, 40)
'''
D=('world0','world-1','world1'); dis=lambda n,ds=D:''.join(f'program.{d}/{n}.enabled=false\n' for d in ds)
pr+=f'#if {vox}\ncustomTexture.atlasTex=minecraft:textures/atlas/blocks.png\n#ifdef IRIS_FEATURE_REVERSED_CULLING\nshadow.culling=reversed\n#endif\n'
for i,s in enumerate((64,96,128,192,256)):
    pr+=('#if' if i==0 else '#elif')+f' VOXEL_SIZE == {s}\nimage.voxA=voxAS red_integer r32ui unsigned_int true false {s} {s} {s}\nimage.voxB=voxBS red_integer r32ui unsigned_int true false {s} {s} {s}\nimage.light0=lightS0 rgba rgba16f half_float false false {s} {s//2} {s}\nimage.light1=lightS1 rgba rgba16f half_float false false {s} {s//2} {s}\nimage.vue0=vueS0 rgba rgba16f half_float false false {s} {s//2} {s}\nimage.vue1=vueS1 rgba rgba16f half_float false false {s} {s//2} {s}\n#if LIGHT_MODE == 2 && TORCH_SHADOWS > 0 && !defined FULLBRIGHT\nimage.binA=binAS red_integer r32ui unsigned_int false false {s//8} {s//16} {s//8*9}\nimage.binN=binNS red_integer r32ui unsigned_int false false {s//8} {s//16} {s//8*33}\n#endif\n'
PLC='REFLECT == 3 && defined PLAYER_REFLECT && defined SHADOW_ENTITIES && SHADOW_QUALITY >= 2'
pr+='#endif\n#if REFLECT == 3\nimage.faces=facesS red_integer r32ui unsigned_int true false 256 256 6\nimage.petits=petitsS red_integer r32ui unsigned_int true false 256 128 64\nimage.formes=formesS red_integer r32ui unsigned_int true false 64 32 64\n#else\n'+dis('shadowcomp4')+'#endif\n#if '+PLC+'\nimage.playV=playVS rgba rgba32f float true false 64 32\nimage.playQ=playQS rgba rgba32f float false false 3 162\nimage.skin0=skinS rgba rgba8 unsigned_byte false false 64 64\n#else\n'+dis('shadowcomp3')+'#endif\n#if LIGHT_MODE == 2 && TORCH_SHADOWS > 0 && !defined FULLBRIGHT\n#else\n'+dis('shadowcomp1')+dis('shadowcomp2')+'#endif\n#else\n'+dis('shadowcomp')+dis('shadowcomp1')+dis('shadowcomp2')+dis('shadowcomp3')+dis('shadowcomp4')+''.join([dis(q,('world-1',)) for q in ('shadow','shadow_solid','shadow_cutout','shadow_entities')])+'#if SHADOW_QUALITY == 0\n'+''.join([dis(q,('world0','world1')) for q in ('shadow','shadow_solid','shadow_cutout','shadow_entities')])+'#endif\n#endif\n'
pr+=f'#if LIGHT_MODE == 2 && defined IRIS_FEATURE_CUSTOM_IMAGES && defined IRIS_FEATURE_COMPUTE_SHADERS && !defined FULLBRIGHT\n#if GI_RES == 2\n'+''.join(f'size.buffer.colortex{i}=0.5 0.5\n' for i in(4,6,7))+'#elif GI_RES == 3\n'+''.join(f'size.buffer.colortex{i}=0.3333333 0.3333333\n' for i in(4,6,7))+'#endif\n#if GI_DENOISE < 1\n'+dis('deferred1')+'#endif\n#if GI_DENOISE < 2\n'+dis('deferred2')+'#endif\n#else\n'+dis('deferred')+dis('deferred1')+dis('deferred2')+'#endif\n'
pr+=f'#if {gb} || CLOUD_MODE > 1 || defined STARS && SHADOW_QUALITY > 0 || CLOUD_MODE == 1 && !defined MC_RENDER_STAGE_SKY || !defined IS_IRIS && MC_VERSION >= 260300 && VL_MODE > 0\n#else\n'+dis('deferred3')+'#endif\n'
pr+=f'#if {gb} || CLOUD_MODE > 1 || CLOUD_MODE == 1 && defined STARS && SHADOW_QUALITY > 0 || CLOUD_MODE == 1 && !defined MC_RENDER_STAGE_SKY\n#else\n'+dis('deferred4')+'#endif\n#if '+gb+' || VL_MODE > 0 || CLOUD_MODE > 1\n#else\n'+dis('composite')+'#endif\n'
pr+='#if AA_MODE != 2\n'+dis('composite1')+'#endif\n#if BLOOM == 0\n'+dis('composite2')+'#endif\n#if DOF == 0 && MOTION_BLUR == 0\n'+dis('composite3')+'#endif\n#if AA_MODE == 1 || SHARPEN > 0 || CHROMA > 0 || defined VHS\n#else\n'+dis('composite4')+'#endif\nsize.buffer.colortex5=0.5 0.5\n#if defined LAMP_FADE && !defined FULLBRIGHT && !('+vox+')\n#else\n'+dis('composite5')+'#endif\n'
pr+='sliders='+' '.join(k for k,v in vals.items() if len(v)>2 and k in O and not O[k][3])+'\n'+prof
# les pages ne doivent jamais etre dans un #if : Iris les lit sans preprocesseur et garde la derniere
pr+=f'screen={MAIN}\nscreen.columns=2\n'+''.join(f'screen.{k}={page(v[2])}\nscreen.{k}.columns={1 if k=="CREDITS" else 2}\n' for k,v in S.items())
def optifine(t):
    import re
    d=dis('deferred'); assert t.count(d)==1; t=t.replace(d,'#if !defined IS_IRIS && MC_VERSION >= 11700 && !defined FULLBRIGHT\nsize.buffer.colortex6=528 520\n#else\n'+d+'#endif\n')
    L=[l for l in t.split('\n') if l.startswith('profile.')]; b='\n'.join(L); assert t.count(b)==1
    o=[re.sub(r'shadowMapResolution=\d+',{'HIGH':'shadowMapResolution=1536','RTX':'shadowMapResolution=2048'}.get(l[8:].split('=')[0],r'\g<0>'),l) for l in L]
    return t.replace(b,'#if !defined IS_IRIS && MC_VERSION >= 11700\n'+'\n'.join(o)+'\n#else\n'+b+'\n#endif')
pr=optifine(pr)
W('shaders.properties',pr)
EN={'Low':'Low','High':'High','RTX':'RTX','Medium':'Medium','Pixels':'Pixels','Gros cubes':'Large cubes','Désactivé':'Off','Désactivés':'Off','Désactivée':'Off','Désactivées':'Off','Simples':'Simple','Douces':'Soft','Réalistes':'Realistic','Réalistes +':'Realistic +','Classique':'Classic','Colorée':'Colored','Raytracing':'Ray traced','Ciel seulement':'Sky only','Écran':'Screen space','Pleine':'Full','Moitié':'Half','Tiers':'Third','Léger':'Low','Moyen':'Medium','Fort':'Strong','Rapides':'Fast','Belles':'Good','Beaux':'Good','Plats':'Flat','Blocs 3D':'3D blocks','Douce':'Soft','Forte':'Strong','Avec objet lumineux':'With a held light','Toujours':'Always','Noirs (BD)':'Black (comic)','Clairs':'Bright','Blanc':'White','Ancienne ampoule':'Old bulb','Bleu froid':'Cold blue','Rouge':'Red','Vision nocturne':'Night vision','Courtes':'Short','Longues':'Long','Légères':'Light','Normales':'Normal','Précises':'Precise','Aucun':'None','Noir et blanc':'Black and white','Sépia':'Sepia','Très coloré':'Very colorful','Pastel':'Pastel','Néon':'Neon','Bande dessinée':'Comic','Pack seulement':'Pack only','Cinéma':'Cinema','FXAA (léger)':'FXAA (light)','TAA (propre)':'TAA (clean)','PC patate':'Potato PC','Petit PC':'Low-end PC','PC moyen':'Average PC','Bon PC':'Good PC','Très bon PC':'High-end PC','Raytracing (RTX)':'Ray tracing (RTX)'}
TD=os.path.dirname(os.path.abspath(__file__)); A={}; TR={}
for l in open(TD+'/aide.txt',encoding='utf-8'):
    if l.strip() and l[0]!='#': q=l.rstrip('\n').split('|'); A[q[0]]=('',q[2] if len(q)>2 else '',q[3] if len(q)>3 else '')
for l in open(TD+'/langues.txt',encoding='utf-8'):
    if l.strip() and l[0]!='#': q=l.rstrip('\n').split('|'); TR[q[0]]=q[1:]
for l in open(TD+'/langues2.txt',encoding='utf-8'):
    if l.strip() and l[0]!='#': q=l.rstrip('\n').split('|'); assert len(q)==22 and q[0] in TR,q[0]; TR[q[0]]=TR[q[0]][:11]+q[1:]
for a_,b_ in (('s.REFLETS','REFLECT'),('s.OMBRES','SHADOW_QUALITY'),('s.LAMPE','FLASHLIGHT'),('Red','TINT_R')): TR[a_]=TR[a_][:11]+TR[b_][11:]
for l in open(TD+'/langues3.txt',encoding='utf-8'):
    if l.strip() and l[0]!='#': q=l.rstrip('\n').split('|'); assert len(q)==33,(q[0],len(q)); TR[q[0]]=q[1:]
for a_,b_ in (('s.MATIERES','PBR_MODE'),('s.HORREUR','HORROR'),('s.VHS','VHS')): TR[a_]=TR[b_]
COURT={} # libelles raccourcis : a cote d'un logo de 12 pixels ils seraient coupes
for l in """ca|Desenfocament de fons|Desenfocament
da|Ray tracing-rækkevidde|Raytracing-afstand
de|Leuchtkraft der Lichtblöcke|Leuchtkraft der Blöcke
de|Stärke des indirekten Lichts|Indirektes Licht
de|Taschenlampe|Lampe
el|Specular maps του πακέτου|Specular maps πακέτου
es|Distancia de sombras|Distancia sombras
es|Precisión de la profundidad|Precisión del relieve
es|Profundidad real (parallax)|Profundidad (parallax)
es|Suavizado de bordes|Suavizado
es|Tu jugador en los reflejos|Tú en los reflejos
fi|Säteenseuranta: saatavilla...|Säteenseuranta: missä?
fr|Lampe torche|Lampe
fr|Raytracing : disponible sur...|Raytracing dispo sur...
hi|रे ट्रेसिंग: उपलब्ध है...|रे ट्रेसिंग: उपलब्ध
it|Brillantezza blocchi luminosi|Brillantezza delle luci
it|Contorni dei blocchi|Contorni blocchi
it|Portata del ray tracing|Portata ray tracing
it|Specular map del pacchetto|Specular map del pack
nl|Raytracing: beschikbaar op...|Raytracing: waar?
nl|Specular maps van het pack|Specular maps van pack
pl|Gdzie pojawiają się potwory|Strefy potworów
pt|Brilho dos blocos luminosos|Brilho das luzes
pt|Distância das sombras|Distância sombras
ro|Culoare fascicul|Culoare
ru|Сияние светящихся блоков|Сияние блоков
ru|Трассировка: доступна на...|Трассировка: где?
uk|Багаторазові відображення|Повторні відображення""".split('\n'): q=l.split('|'); COURT[q[0],q[1]]=q[2]
import sys; sys.path.insert(0,TD); import logos
IC=logos.lire()[1]
IC.update({'s.RAPIDE':'⏱','s.LUMIERES':'💡','s.LAMPES':'☀','s.BLOCS':'🧱','s.MATIERES':'💎','s.MONDE':'🌍','s.CIEL':'⛅','s.BRUME':'🌫','s.IMAGE':'🎨','s.COULEURS':'🌈','s.CAMERA':'🎥','s.HORREUR':'🦇','s.VHS':'📼','s.CREDITS':'❤','PLUS':'⚙','WATER_CLARITY':'💧'})
# couleur de la page (texte) puis couleur propre a chaque icone : tout est dans le shader, aucun pack a activer
CP={'RAPIDE':'e','LUMIERES':'6','RT':'6','LAMPES':'e','OMBRES':'7','REFLETS':'b','BLOCS':'a','RELIEF':'a','MATIERES':'a','MONDE':'b','CIEL':'b','EAU':'b','BRUME':'b','IMAGE':'d','COULEURS':'d','CAMERA':'f','HORREUR':'c','LAMPE':'e','VHS':'c','VISION':'e','CREDITS':'d'}
CI={}
for c_,k_ in {'c':'s.HORREUR s.CREDITS s.VHS TINT_R HORROR_FLICKER SATURATION WARMTH EMISSIVE_POWER VHS LIGHT_LEVELS SHADOW_COLORED DISPO HORROR_DARK','6':'p.HIGH s.RT s.LUMIERES s.BLOCS LIGHT_MODE BLOCKLIGHT_POWER TORCH_SHADOWS VL_MODE VL_POWER GI_POWER VOXEL_SIZE PACK_SPECULAR POM POM_AUTO FLASH_RANGE',
'e':'p.MEDIUM s.RAPIDE s.LAMPES s.LAMPE SUN_POWER STARS FULLBRIGHT EXPOSURE LAMP_FADE FLASHLIGHT FLASH_POWER FLASH_ANGLE MIN_LIGHT NIGHT_LIGHT HIGHLIGHTS BLOOM HAND_LIGHT sunPathRotation PACK_NORMALS',
'a':'p.LOW s.MONDE s.RELIEF TINT_G WAVING_PLANTS GEN_NORMALS NORMAL_STRENGTH POM_DEPTH POM_STEPS INFO_RT shadowDistance GI_RAYS GI_DIST SHADOW_QUALITY',
'b':'p.RTX s.REFLETS s.MATIERES REFLECT REFLECT_POWER REFLECT_BOUNCES REFLECT_DIST REFLECT_STEPS REFLECT_ROUGH SMOOTH_BOOST PBR_MODE ORE_GLOW PLAYER_REFLECT GI_RES GI_DENOISE SHARPEN AA_MODE',
'9':'s.EAU WATER_WAVES WATER_CLARITY RAIN_PUDDLES TINT_B HORROR_FOG','3':'s.BRUME s.VISION FOG_POWER CLOUD_HEIGHT MOTION_BLUR DOF','d':'s.COULEURS s.IMAGE LOOK FILTER VIBRANCE HUE FLASH_COLOR SHAPE_REFLECT SHADOW_ENTITIES CHROMA VHS_POWER',
'f':'s.CIEL s.CAMERA CLOUD_MODE HORROR CONTRAST GAMMA_ADJ OUTLINE VIGNETTE','7':'s.OMBRES PLUS SHADOW_PIXEL SHADOW_DARK SHADOW_SOFT AO_MODE CONTACT_SHADOWS shadowMapResolution BLACK_LEVEL GRAIN'}.items():
    for x_ in k_.split(): CI[x_]=c_
CO={}
for k_,v_ in S.items():
    if k_!='RAPIDE':
        for o_ in v_[2].split(): CO.setdefault(o_,CP[k_.replace('_PLUS','')])
CO['LOOK']='d'; CO['AA_MODE']='f'; CO['INFO_RT']='a'
CV={'LOOK':'fda6','FILTER':'7f6dbaea','FLASH_COLOR':'f6bca','GI_RES':'ca e'.replace(' ',''),'OUTLINE':'78f','SHADOW_PIXEL':'7ab'}
def cval(k,i,n): # couleur d'une valeur : gris = coupe, vert = leger, rouge = lourd
    c=CV.get(k) or {1:'f',2:'7a',3:'7ac',4:'7aec',5:'7ae6c'}[n]
    return '§'+c[i]
DISPEN='Available on: Iris 1.6+ (Fabric, Quilt, NeoForge), recent Oculus (Forge) or Angelica (1.7.10), with an OpenGL 4.3+ GPU. Not on OptiFine or macOS.'
AEN={'SHADOW_PIXEL':'Square edges aligned with block pixels, like Bedrock. For sun and moon shadows. Ray-traced torches keep soft shadows.','LAMP_FADE':'A lamp placed, broken or held fades in and out smoothly (about half a second).','PR_FPS':'With VSync on, your fps are capped at your screen refresh rate, so every preset shows the same number. To compare: Options > Video > VSync off.','PR_MEM':'Each click on Apply makes Iris reload everything and keep 1 to 2 GB of memory until the game is closed. Change all your settings first, apply once, and restart Minecraft after 4 or 5 changes.','PC_VRAM':'Graphics card memory used by the shader alone, in the order Low, Medium, High, RTX: about 210, 220, 320 and 470 MB at 1080p, and 780, 790, 930 and 910 MB at 4K. Minecraft and texture packs use more on top.'}
PCT=[k for k,v in vals.items() if k in O and not O[k][3] and '1.0' in v and all('.' in x and 0<=float(x)<=5 for x in v)]
manque=[]
def ico(k):
    c='PLUS' if k.endswith('_PLUS') else k
    if c not in IC: 
        manque.append('icone '+k)
        return ''
    p=k.replace('s.','').replace('_PLUS','') if k[:2]=='s.' else ''
    if c not in CI: manque.append('couleur '+c)
    return f'§{CI.get(c,"f")}{IC[c]} '+(f'§{CP[p]}' if p else '§'+CO[k] if k in CO else '')
def lang(code,ix):
    # ix : -2 francais, -1 anglais, sinon colonne de langues.txt
    def t(key,fr,en):
        if ix==-2: return fr
        if ix==-1: return en
        if key not in TR: manque.append(f'{code} {key}'); return en
        return TR[key][ix]
    o='profile.comment='+('Choisis selon ton PC. Low = le plus rapide, sans ombres. Medium = ombres, eau transparente et nuages 3D. High = lampes colorées, reflets du décor et rayons de soleil. RTX = raytracing. « Personnalisé » apparaît dès que tu changes un réglage.' if ix==-2 else 'Pick the one that fits your PC. Low = fastest, no shadows. Medium = shadows, clear water and 3D clouds. High = colored lights, scenery reflections and sun rays. RTX = ray tracing.')+'\n' if ix<0 else ''
    for k,(n,_) in R.items(): o+=f'profile.{k}={n}\n'
    for k,(a,b,_) in S.items():
        o+=f'screen.{k}={ico("s."+k)}{t("s.PLUS" if k.endswith("_PLUS") else "s."+k,a,b)}\n'
    for k,(n,c,e,v) in O.items():
        if k in CRV: o+=f'option.{k}=§r\nvalue.{k}.0={CRV[k][0 if ix==-2 else 1]}\n'; continue
        n2=t(k,n,e)
        n2=COURT.get((code[:2],n2),n2)
        i0=ico(k); i0=i0[:-2] if n2[:1]=='§' and i0[-2:-1]=='§' and i0[-3:-2]!='§' else i0
        o+=f'option.{k}={i0}{n2}\n'
        if ix<0:
            d=c if ix==-2 else (AEN[k] if k in AEN else A.get(k,('','',''))[1] if k in A else '')
            if ix==-2 and k in A and A[k][2]: d=A[k][2]+(' '+DISPO if DISPO in c else '')
            if ix==-1 and DISPO in c: d=(d+' ' if d else '')+DISPEN
            if not d: manque.append(f'{code} bulle {k}')
            if d: o+=f'option.{k}.comment={d}\n'
        if k=='INFO_RT': o+=f'value.{k}.0='+(v['0'] if ix==-2 else v['0'].replace('Mo','MB'))+'\n'; continue
        for i_,(a,b) in enumerate((v or {}).items()): o+=f'value.{k}.{a}={cval(k,i_,len(v)) if b.strip() and k[:3] not in("PR_","PC_") else ""}{b if ix==-2 or not b.strip() else t(EN.get(b,b),b,EN.get(b,b)) if k[:3] not in('PR_','PC_') and not b in ("Vanilla","Reimagined","Minecraft RTX") else b}\n'
        if k in PCT:
            for x in vals[k]: o+=f'value.{k}.{x}={float(x)*100:.0f} %\n'
    o+='suffix.MIN_LIGHT= %\n'
    for k in ('shadowDistance','GI_DIST','REFLECT_DIST','VOXEL_SIZE','FLASH_RANGE'): o+=f'suffix.{k}={t("@bloc"," blocs"," blocks")}\n'
    W(f'lang/{code}.lang',o)
EN.update({'Style Reimagined':'Reimagined style'})
ORD=['es_ES','de_DE','it_IT','pt_BR','nl_NL','pl_PL','ru_RU','tr_TR','zh_CN','ja_JP','ko_KR','sv_SE','da_DK','no_NO','fi_FI','cs_CZ','sk_SK','hu_HU','ro_RO','bg_BG','el_GR','uk_UA','hr_HR','ca_ES','id_ID','vi_VN','th_TH','hi_IN','ar_SA','fa_IR','he_IL','zh_TW']
lang('fr_FR',-2); lang('en_US',-1)
for i_,c_ in enumerate(ORD): lang(c_,i_)
import shutil
for a_,b_ in (('pt_BR','pt_PT'),('es_ES','es_MX'),('es_ES','es_AR'),('fr_FR','fr_CA'),('fr_FR','fr_BE'),('de_DE','de_AT'),('de_DE','de_CH'),('es_ES','es_CL'),('es_ES','es_EC'),('es_ES','es_UY'),('es_ES','es_VE'),('nl_NL','nl_BE'),('no_NO','nn_NO'),('hr_HR','bs_BA'),('zh_TW','zh_HK')): shutil.copy(P+f'/lang/{a_}.lang',P+f'/lang/{b_}.lang')
print('textes manquants :',sorted(set(manque)))
miss=[k for k in list(vals)+sorted(BOOL) if k not in O and k not in('HORROR','VOXEL','RTGI','RTREF','GBUF','HAS_SUN','FULL_SKY','SPLIT_TONE','NEE','PLAYER')]; print('options sans texte :',miss)
print('options',len(O),'pages',len(S),'presets',len(R))
