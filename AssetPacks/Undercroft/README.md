# Undercroft

The pack contains 176 entries at challenge ratings 0 to 2 plus a basilisk and hydra. It includes NPCs, animals and swarms that can serve as encounters or scenery. Related creatures share modular parts and some variants share the same base sculpt at different scales. The catalog opens with six low-level dungeon characters.

Open Catalog.html locally in a modern browser to rotate individual models and compare detail levels. Filter by name, family or challenge rating. Inventory.csv lists the source page, challenge rating, the longest dimension in metres and triangle counts. Sizes are art choices for this pack. Scale the root to make smaller variants.

## Godot 4

Copy the entire undercroft directory into the root of a Godot project. Keep the res://undercroft/ path intact. Drag any .tscn into a scene. Each Area3D has a simple overlap box, a species metadata string and three visual tiers. Its pivot sits at ground level, with +Y up and +Z forward. These are static models without rigs, animation, AI, damage, movement or feeding scripts.

The included script applies vertex colors and selects LOD0 above 13% estimated view coverage, LOD1 down to 4.5% and LOD2 below that. For manual control, set automatic_lod to false and call show_lod(0), show_lod(1) or show_lod(2).

## Other engines

Import the GLB files in undercroft/models. Keep blackwater.png next to them. Multiply the texture by vertex color (COLOR_0) in the material. The unsuffixed file is the near mesh. The _lod1 and _lod2 files are progressively lighter versions.

Keep the SRD attribution and change notice in Credits.txt with distributions using this material.

