# MC LUMO SHADERS

**Vanilla RTX Bedrock style shader for any PC.**

One shader for everything: realistic light, real shadows, moving water and soft 3D clouds, and it still looks like Minecraft.

![Colorful forest under soft 3D clouds](MC-LUMO-SHADERS/images/1-landscape.jpg)

## Features

- **Ray tracing**: light bounces from block to block, and metal blocks become mirrors
- **Blocks with depth**: bricks, planks and copper get relief and shine, no resource pack needed
- **Redrawn Nether and End portals**, purple End sky, glowing lava
- **Dark caves and horror mode**, with a flashlight and a VHS camera effect
- **Wet blocks and puddles** in the rain
- **Full bright and minimum light** (check your server rules)
- **Simple menus**, translated into your game language

| | |
|---|---|
| ![Glowstone lighting a room with iron mirrors](MC-LUMO-SHADERS/images/2-ray-tracing.jpg) | ![Copper and bricks with relief in a trial chamber](MC-LUMO-SHADERS/images/3-materials.jpg) |
| ![End portal and Nether portal side by side](MC-LUMO-SHADERS/images/4-portals.jpg) | ![Lava falls and glowing lava lakes](MC-LUMO-SHADERS/images/5-nether.jpg) |
| ![Purple sky with stars and a beacon](MC-LUMO-SHADERS/images/6-the-end.jpg) | ![Dark mineshaft with a red glow](MC-LUMO-SHADERS/images/7-horror.jpg) |

## Presets

| Preset | For | What you get |
|---|---|---|
| **LOW** | small PCs | the fastest, no shadows |
| **MEDIUM** | most PCs | shadows, clear water and 3D clouds |
| **HIGH** | good PCs | colored lights, block relief and sun rays |
| **RTX** | powerful PCs | full ray tracing |

## Compatibility

- Minecraft **1.16.5 to 26.3**, with **Iris** or **OptiFine**
- Tested in game on 26.3
- Ray tracing needs Iris 1.6 or newer and an OpenGL 4.3 graphics card, and does not work on macOS
- Distant Horizons works with Iris only
- Works with 3D resource packs

## Install

1. Install **Iris** or **OptiFine**
2. Put the .zip from this page in your `shaderpacks` folder
3. Pick **MC LUMO SHADERS** in the shader menu of the game

## Build from source

There is nothing to compile: Minecraft compiles the shader when it loads it. You only need to make the .zip.

| Where | Content |
|---|---|
| `MC-LUMO-SHADERS/shaders/` | source code of the shader (GLSL) |
| `MC-LUMO-SHADERS/tools/` | Python scripts that generate the menus, the translations and the block lists |
| the .zip next to this file | latest version, ready to play |

- **Make the .zip** (Windows): double-click `build.bat` in `MC-LUMO-SHADERS`, the file appears in `MC-LUMO-SHADERS/build/`.
- **After editing the menus or the texts** in `tools/`: `python tools/build.py shaders`, from the `MC-LUMO-SHADERS` folder

The version number is `VER` in `MC-LUMO-SHADERS/tools/build.py`.

## Credits

Created and tested by **MATTRAX**, made with Claude, the AI by Anthropic. Inspired by the mood of Complementary Reimagined and Minecraft RTX. The code was written for this shader.

## License

Free to play and to add to modpacks. Please do not copy the code or re-upload the shader. See [LICENSE](LICENSE).
