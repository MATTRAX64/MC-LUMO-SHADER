// ===== MC LUMO SHADERS : tous les reglages =====
// --- Rapide ---
#define LOOK 2 // [0 1 2 3]
#define AA_MODE 1 // [0 1 2]
#define SHARPEN 2 // [0 1 2 3 4 5 6 7 8 9 10]
#define SHADOW_QUALITY 2 // [0 1 2 3 4]
#define LIGHT_MODE 0 // [0 1 2]
#define REFLECT 1 // [0 1 2 3]
const int shadowMapResolution = 1024; // [512 1024 1536 2048 3072 4096 6144 8192]
const float shadowDistance = 96.0; // [48.0 64.0 96.0 128.0 160.0 192.0 256.0 320.0 384.0 512.0]
const float sunPathRotation = -30.0; // [-60.0 -45.0 -30.0 -15.0 0.0 15.0 30.0 45.0 60.0]
// --- Ombres ---
#define SHADOW_SOFT 1.0 // [0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0]
#define SHADOW_PIXEL 0 // [0 16 8]
#define LAMP_FADE
#define SHADOW_DARK 0 // [0 1 2 3 4 5 6 8 10]
#define CONTACT_SHADOWS 0 // [0 1 2]
#define SHADOW_COLORED
#define SHADOW_ENTITIES
#define TORCH_SHADOWS 0 // [0 1 2 3]
// --- Lumiere et raytracing ---
#define VOXEL_SIZE 64 // [64 96 128 192 256]
#define GI_RES 3 // [1 2 3]
#define GI_RAYS 1 // [1 2 3 4]
#define GI_DIST 12 // [12 16 24 32 48 64]
#define GI_POWER 1.0 // [0.5 0.75 1.0 1.25 1.5 2.0]
#define GI_DENOISE 0 // [0 1 2 3]
#define AO_MODE 1 // [0 1 2]
#define SUN_POWER 1.0 // [0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define BLOCKLIGHT_POWER 1.0 // [0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0]
#define NIGHT_LIGHT 1.0 // [0.0 0.25 0.5 0.75 1.0 1.5 2.0 3.0 5.0]
// --- Materiaux ---
#define PBR_MODE 1 // [0 1 2]
//#define GEN_NORMALS
#define PACK_NORMALS
#define NORMAL_STRENGTH 0.5 // [0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0]
//#define POM
//#define POM_AUTO
#define POM_DEPTH 0.05 // [0.05 0.10 0.15 0.20 0.25 0.35 0.50]
#define POM_FIN 11.0
#define POM_STEPS 32 // [16 32 48 64 96]
#define PACK_SPECULAR
#define REFLECT_STEPS 10 // [10 16 20 32 48]
#define REFLECT_DIST 48 // [16 32 48 64 96 128]
#define REFLECT_BOUNCES 1 // [1 2 3 4 6 8]
//#define REFLECT_ROUGH
#define PLAYER_REFLECT
#define SHAPE_REFLECT
#define REFLECT_POWER 1.0 // [0.25 0.5 0.75 1.0 1.25 1.5]
#define SMOOTH_BOOST 1.0 // [0.0 0.5 0.75 1.0 1.25 1.5 2.0]
#define RAIN_PUDDLES
#define EMISSIVE_POWER 1.0 // [0.0 0.5 0.75 1.0 1.5 2.0 3.0]
#define ORE_GLOW 0 // [0 1 2 3 4 5]
// --- Atmosphere ---
#define CLOUD_MODE 3 // [0 1 2 3]
#define CLOUD_HEIGHT 192 // [128 160 192 224 256 320]
#define VL_MODE 0 // [0 1 2]
#define VL_POWER 1.0 // [0.25 0.5 0.75 1.0 1.5 2.0 3.0]
#define FOG_POWER 1.0 // [0.0 0.25 0.5 0.75 1.0 1.5 2.0 3.0]
#define WATER_WAVES 1.0 // [0.0 0.25 0.5 0.75 1.0 1.5 2.0]
#define WATER_CLARITY 1.0 // [0.25 0.5 1.0 1.5 2.0 4.0]
#define WAVING_PLANTS
#define STARS
// --- Vision ---
//#define FULLBRIGHT
#define MIN_LIGHT 1.5 // [0 0.5 1 1.5 2 3 5 8 10 15 20 30 40 50 75 100]
#define HAND_LIGHT 1 // [0 1 2]
#define FLASHLIGHT 0 // [0 1 2]
#define FLASH_ANGLE 22 // [12 16 20 22 26 30 36 45]
#define FLASH_RANGE 40 // [16 24 32 40 56 72 96]
#define FLASH_POWER 1.0 // [0.5 0.75 1.0 1.5 2.0 3.0]
#define FLASH_COLOR 0 // [0 1 2 3 4]
//#define LIGHT_LEVELS
#define OUTLINE 0 // [0 1 2]
// --- Ambiance ---
//#define HORROR
#define HORROR_DARK 3 // [1 2 3 4 5]
#define HORROR_FOG 3 // [0 1 2 3 4 5]
#define HORROR_FLICKER
//#define VHS
#define VHS_POWER 1.0 // [0.25 0.5 0.75 1.0 1.5 2.0]
#define BLOOM 3 // [0 1 2 3 4 5 6 8 10]
#define DOF 0 // [0 1 2 3]
#define MOTION_BLUR 0 // [0 1 2 3]
#define GRAIN 0 // [0 1 2 3 4 5]
#define VIGNETTE 1 // [0 1 2 3 4 5]
#define CHROMA 0 // [0 1 2 3 4 5]
#define EXPOSURE 1.0 // [0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.35 1.5 1.75 2.0]
#define SATURATION 1.0 // [0.0 0.25 0.5 0.75 0.9 1.0 1.1 1.2 1.35 1.5]
#define CONTRAST 1.0 // [0.8 0.9 1.0 1.1 1.2 1.3]
#define WARMTH 0 // [-5 -4 -3 -2 -1 0 1 2 3 4 5]
#define VIBRANCE 0 // [-5 -4 -3 -2 -1 0 1 2 3 4 5]
#define GAMMA_ADJ 1.0 // [0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.5]
#define BLACK_LEVEL 0 // [-3 -2 -1 0 1 2 3 4 5]
#define HIGHLIGHTS 0 // [-3 -2 -1 0 1 2 3]
#define TINT_R 100 // [50 60 70 80 90 95 100 105 110 120 130 150]
#define TINT_G 100 // [50 60 70 80 90 95 100 105 110 120 130 150]
#define TINT_B 100 // [50 60 70 80 90 95 100 105 110 120 130 150]
#define HUE 0 // [-180 -150 -120 -90 -60 -40 -20 -10 0 10 20 40 60 90 120 150]
#define FILTER 0 // [0 1 2 3 4 5 6 7]

// ===== valeurs deduites (ne pas modifier) =====
#if (LIGHT_MODE > 0 || REFLECT == 3) && defined IRIS_FEATURE_CUSTOM_IMAGES && defined IRIS_FEATURE_COMPUTE_SHADERS
    #define VOXEL
#endif
#if LIGHT_MODE == 2 && defined VOXEL && !defined FULLBRIGHT
    #define RTGI
#endif
#if defined RTGI && TORCH_SHADOWS > 0
    #define NEE
#endif
// sans grille de lumiere : on garde l'eclairage du jeu de l'image d'avant pour le faire changer en douceur
// OptiFine recent : chemins alleges (memes images, moins de lectures)
#if !defined IS_IRIS && defined MC_VERSION && MC_VERSION >= 11700
    #define SANS_IRIS
#endif
// OptiFine : le terrain de Distant Horizons arrive par un petit mod a part (lib/pont.glsl)
#if defined SANS_IRIS && MC_VERSION >= 260300 && defined GL_ARB_shading_language_420pack
    #extension GL_ARB_shading_language_420pack : enable
    #define DH_PONT
#endif
// OptiFine : pas de grille 3D ; les lampes vues a l'ecran sont gardees en memoire et leur couleur se repand (lib/lueur.glsl)
#if defined SANS_IRIS && !defined VOXEL && !defined FULLBRIGHT
    #define LUEUR
#endif
#if (defined LAMP_FADE || defined LUEUR) && !defined VOXEL && !defined FULLBRIGHT
    #define FONDU
#endif
#define BINS (VOXEL_SIZE / 8)
#if REFLECT == 3 && defined VOXEL
    #define RTREF
  #ifndef PASS_WATER
    #define FORMES
  #endif
#endif
#if defined RTREF && defined PLAYER_REFLECT && defined SHADOW_ENTITIES && SHADOW_QUALITY >= 2
    #define PLAYER
#endif
#if REFLECT > 0 || AO_MODE > 0 || OUTLINE > 0 || defined RTGI
    #define GBUF
#endif
#define VY (VOXEL_SIZE / 2)
#if defined OVERWORLD || defined END
    #define HAS_SUN
#endif
const float shadowDistanceRenderMul = 1.0;
const float voxelDistance = 64.0;
const float shadowIntervalSize = 2.0;
const float ambientOcclusionLevel = 1.0;
const float eyeBrightnessHalflife = 6.0;
const float wetnessHalflife = 200.0;
const float drynessHalflife = 100.0;
#if defined GBUF || CLOUD_MODE > 1 || defined STARS && SHADOW_QUALITY > 0 || CLOUD_MODE == 1 && !defined MC_RENDER_STAGE_SKY
    #define FULL_SKY
#elif CLOUD_MODE == 1 && defined OVERWORLD
    #define SKY_CLOUDS
#endif
#if !defined GBUF && CLOUD_MODE < 2 && VL_MODE == 0
    #define COUCHES_FIN
#endif
#if AA_MODE == 1 || SHARPEN > 0 || CHROMA > 0 || defined VHS
    #define SPLIT_TONE
#endif
// distance de l'eau, gardee meme si une vitre ou de la glace passe devant (les vieux OptiFine n'ont pas ce neuvieme tampon)
#if defined GBUF && (defined IS_IRIS || defined MC_VERSION && MC_VERSION >= 11700)
    #define EAU_DERRIERE
#endif
/*
const int colortex0Format = R11F_G11F_B10F;
const int colortex1Format = RGBA16;
const int colortex2Format = RGBA8;
const int colortex3Format = RGBA16F;
*/
#ifdef FONDU
/*
const int colortex4Format = RG16F;
*/
#else
/*
const int colortex4Format = RGBA16F;
*/
#endif
/*
const int colortex5Format = R11F_G11F_B10F;
const int colortex6Format = RGBA16F;
const int colortex7Format = RG16F;
const int colortex8Format = R16F;
const int shadowcolor0Format = RGBA8;
*/
#ifdef FULL_SKY
// l'image part du noir : sinon Iris et OptiFine la remplissent avec le brouillard du jeu, presque blanc, qui s'ajoutait a notre ciel
const vec4 colortex0ClearColor = vec4(0.0, 0.0, 0.0, 1.0);
#endif
const bool colortex3Clear = false;
const bool colortex4Clear = false;
const bool colortex5Clear = false;
const bool colortex6Clear = false;
const bool colortex7Clear = false;
// informations affichees dans le menu
#define INFO_RT 0 // [0]
#define CR_1 0 // [0]
#define CR_2 0 // [0]
#define CR_3 0 // [0]
#define CR_4 0 // [0]
#define CR_5 0 // [0]
#define CR_6 0 // [0]
#define CR_7 0 // [0]
#define CR_8 0 // [0]
#define CR_9 0 // [0]
#define CR_10 0 // [0]
#define CR_11 0 // [0]
#define CR_12 0 // [0]
#define CR_13 0 // [0]
#define CR_14 0 // [0]
#define VERROU_RT 0 // [0]
// Iris et OptiFine ne montrent un reglage oui/non que s'il est teste par un #ifdef simple
#ifdef SHADOW_COLORED
#endif
#ifdef SHADOW_ENTITIES
#endif
#ifdef GEN_NORMALS
#endif
#ifdef PACK_NORMALS
#endif
#ifdef POM
#endif
#ifdef POM_AUTO
#endif
#ifdef PACK_SPECULAR
#endif
#ifdef REFLECT_ROUGH
#endif
#ifdef PLAYER_REFLECT
#endif
#ifdef SHAPE_REFLECT
#endif
#ifdef RAIN_PUDDLES
#endif
#ifdef WAVING_PLANTS
#endif
#ifdef STARS
#endif
#ifdef FULLBRIGHT
#endif
#ifdef LIGHT_LEVELS
#endif
#ifdef HORROR
#endif
#ifdef HORROR_FLICKER
#endif
#ifdef VHS
#endif
#ifdef LAMP_FADE
#endif
