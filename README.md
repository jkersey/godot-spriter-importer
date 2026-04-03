# Spriter Importer

A Godot 4 plugin that imports `.jssn` sprite sheet files from Spriter as `SpriteFrames` resources.

## Installation

1. Copy the `addons/spriter/` folder into your Godot project's `addons/` directory
2. Open **Project → Project Settings → Plugins**
3. Enable **Spriter Importer**

## Usage

1. Copy your `.jssn` and paired `.png` files (output from the Spriter compiler) into your Godot project
2. Godot automatically imports each `.jssn` as a `SpriteFrames` resource
3. Add an `AnimatedSprite2D` node to your scene
4. In the Inspector, set **Sprite Frames** to the imported `.jssn` resource
5. Animations are named `{action}_{direction}` (e.g. `idle_north`, `walk_southeast`)

## File Format

`.jssn` files are Aseprite-compatible JSON produced by the Spriter compiler. Each file must be accompanied by a `.png` sprite sheet with the same base name in the same directory.
