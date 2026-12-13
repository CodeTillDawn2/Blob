# Blackwater Sewers and The Drowned Vault

The project includes 50 new sewer prefabs and the original 100 fantasy prefabs. Each has three authored levels of detail. Start with the [interactive catalog](Catalog.html), the [Blackwater contact sheet](Sewer-Contact-Sheet.png), the [original contact sheet](Contact-Sheet.png) or the [placement inventory](Inventory.csv).

![Wet brick, blocked pipes and overgrown masonry](Sewer-Highlights.png)

The catalog works offline in a modern browser with DecompressionStream support. Select a card, drag to orbit and switch LODs in the detail pane. Use the arrow keys to change models. Individual previews scale to fit. **See Mote at 1 cm** keeps the environment at a fixed scale and changes Mote and the field of view. The cube is an illustrative scale marker. The diorama uses orthographic framing and its own lighting. It does not simulate the player, level or physics.

## Drip Basin at 1 cm

![Mote at four sizes](Sewer-Scale.png)

The design starts with a 10 mm cube. The existing Sewer Escape prototype still starts at about 20 cm and applies minimums to growth, movement and camera distance. Installing assets leaves those systems and the existing level unchanged. A playable 1 cm start needs coordinated player, movement, camera, prey and physics tuning. At density 1 the volume of the 1 cm cube corresponds to 0.000001 game mass units. Simply changing starting mass will hit the growth controller's lower clamp.

| IDs | Collection | Placement |
| --- | --- | --- |
| 101–110 | Sewer Micro | Place 109 at Y = 0, 110 toward the far edge, grit and moss along the margins, then scatter 106–108 in the center. The crawlway is 4 mm high. |
| 111–120 | Blackwater Masonry | Use 113 and 115 for visibly blocked outlets. The matching 114 and 116 leave space for travel. 117 and 118 tile on a 2 m grid. |
| 121–130 | Blackwater Depths | Layer scum, reed jams and hanging roots around the channel. 121 needs a floor. Anchor 129 at the ceiling. |
| 131–140 | Drain Forage | Each doubling from 1 through 16 cm unlocks two foods, including grains, insects, eggs and fungi. |
| 141–150 | Deep Forage | Larger meals start at 32 cm. The final pairs are intended for titan growth beyond the first sewer. |

### Feeding progression

The pack has 43 edibles. Food is placed by the level designer and stays available as Mote grows. The size preview lists eligible foods from both collections. The following pairs add new choices at each doubling. Existing foods and the three tiny sewer creatures overlap those thresholds.

| Natural cube side | Newly available |
| --- | --- |
| 1 cm | Yeast Raft, Sour Millet, Sludge Mite, Gutter Grub, Sewer Springtail |
| 2 cm | Drain Gnat, Sump Roe |
| 4 cm | Armored Sowbug, Violet Inkcap |
| 8 cm | Furnace Roach, Algae Dumpling |
| 16 cm | Cistern Newt, Rotroot Bulb |
| 32 cm | Blind Lamprey, Cellar Crab |
| 64 cm | Whiskered Mudfish, Moldheart Squash |
| 1.28 m | Mire Hog, Cistern Bloom |
| 2.56 m | Grotto Tortoise, Spore Queen |
| 5.12 m | Canal Wyrm, Sunken Orchard |

The CSV column `gate_cm` gives the nominal Godot unlock side at density 1. `nutrition` is the amount before Mote's conversion multiplier. `kg` is the rigidbody mass and has a 0.0001 floor for tiny props. The forage values are initial tuning. For still larger encounters, duplicate a pair, multiply its dimensions and box by the size ratio and its gate, nutrition and mass by the ratio cubed. Avoid scaling a Godot physics body directly.

## Use in this project

The asset folders are already in the workspace. Existing scenes, project settings and the playable cube are unchanged. To install the project archive in another checkout of this game, preserve the directory structure and the Unity metadata.

* **Unity 2022.3, Built-in Render Pipeline** — Drag a prefab from `Assets/DrownedVault/Prefabs`. Keep the native meshes, material, shader, script and all `.meta` files together. Scenery uses layer 3 (Ground). Food and creatures use layer 7 (CanBeEaten), the Edible tag and this project's `ICanBeDigested` interface. Each has one box and one rigidbody for `BlobBody_Solid`. Treasure uses dynamic rigidbodies. The two trigger volumes need your level's event handlers.
* **Godot 4, Mote** — Instantiate from `res://drowned_vault/`. Use `blackwater`, `sewer_micro` and `forage` for new assets or `scenes` for the original collection. Keep both texture PNGs beside the project GLBs. Treasure inherits Mote's existing `res://scripts/world/non_organic_remnant.gd` for carrying, throwing and plate weight. These ten props keep their physics when the mesh changes, so looking away preserves switch weight.
* **Other projects** — Each model in the standalone archive contains its own texture, vertex colors, UVs and materials. Import with vertex colors enabled. Use the matching ID from each LOD folder in a single group at the same transform. This edition provides geometry and appearance only. Its GLBs have no script or collider dependencies.

In Unity the new collections sit beside `Prefabs` in `Assets/DrownedVault/Blackwater`, `SewerMicro` and `Forage`. The Unity digestion hook follows Blob's physical containment rules. Only the Godot version additionally enforces the explicit mass gates. For sub-8 cm assets, collider margins or contact offsets are set to 0.05 mm on the new shapes. The player's own contact tolerances and project physics settings still matter.

## Placement

Use Y up and one metre per unit. The main display face points toward local +Z. Static pieces generally place at ground level. Small stones, roots and vegetation sink slightly into the surface. Tiles 001, 002 and 018 use a 2 m grid with their walkable plane at Y = 0. Dynamic pieces use a centered pivot. To place one at rest, subtract its inventory `bottom` from the floor height and allow a small clearance.

### The original collection

| IDs | Collection | Practical use |
| --- | --- | --- |
| 001–010 | Stonework | Combine 2 m tiles and 3 m walls with the arch, stairs and viaduct. |
| 011–020 | Passages | Build a flattening, squeezing or climbing route. The tube has a physical bore. |
| 021–030 | Underworks | Build a valve room or a weight puzzle. |
| 031–040 | Hideout | Dress the cellar and leave hiding space under tables. |
| 041–050 | Treasure | Scatter ten movable relics. Moonweight 045 weighs 0.45 kg. |
| 051–060 | Arcanum | Mark landmarks with candlelight, the orrery and the portal. |
| 061–070 | Grotto | Blend rocks, fungi, roots and water plants around the stonework. |
| 071–080 | Pantry | Place ten digestible foods, from a pepper to a ham. |
| 081–090 | Denizens | Place ten posed, digestible creatures. They have physics and no locomotion, skeleton or AI. |
| 091–100 | Order of Slime | Dress a cube shrine with a vat, mass gauge, melted bars and throne. |

**A short Mote puzzle** can start with Shadow Shallows 020 on a solid tile, followed by Low Sluice 011 with its 0.24 m gap. Place Moonweight 045 beyond the sluice. Place Counterweight Plate 024 on an existing floor. Its Godot signal `plate_activated(plate_name)` fires at 0.40 kg by default. Connect it to a gate controller in your level. Disable `latch_open` to use the release signal as well. Ribbon Fissure 012 has a 0.26 m slot. The collars on Strainer Bars 013 narrow the slots to 0.21 m.

The plate and puddle are sensors and need a floor beneath them. The portal, other machinery, flames, acid and barricades are visual scenery. Teleporting, puzzle links, fluid movement, damage, light sources and breakage belong to the level. Emissive paint is visible on the mesh itself. Decoration IDs 065, 066, 070, 092 and 093 intentionally have no collision.

## Art and performance

Each design has three meshes with one shared origin and one set of gameplay shapes. Unity uses a native LODGroup and screen coverage. Godot samples camera framing and the player's natural cube side every 0.10 seconds per viewport. It increases detail for objects large relative to Mote and uses a 10% hysteresis band. Base screen-height thresholds are 18% and 4.5%, reduced to 9% and 2.25% for objects smaller than 8 cm. Only nonblocking decorations cull below 0.6%. A change in camera distance does not deactivate a collider, sensor or edible.

| Collection | LOD0 near | LOD1 middle | LOD2 far |
| --- | ---: | ---: | ---: |
| Blackwater, 50 designs | 136,016 | 51,776 | 16,298 |
| Original Vault, 100 designs | 234,100 | 94,388 | 44,250 |
| Total triangles | 370,116 | 146,164 | 60,548 |

These are geometry counts. No frame-rate or memory performance is implied. The engines load the three mesh resources and show one tier at a time. Each collection uses a shared 1024 × 1024 atlas. Blackwater adds moisture streaks, grime and pitting. Unity uses vertex alpha for the surface finish. Godot uses up to three indexed surfaces, reduced to one painted surface at LOD2. UV0 deliberately overlaps. There is no baked lightmap unwrap, rig, AI or animation set.

The project versions contain 83 solid pieces, 53 dynamic bodies, three sensors and eleven nonblocking decorations. There are 367 box shapes per engine. Compound shapes approximate the openings, steps and supports. The scenes and prefabs were checked as serialized files. Import, shader compilation and play mode in the two editors remain unverified.

## Source

The project archive includes the modeling source in `Tools/DrownedVault`. The asset files can be used without Python. The original recipes are in `vault.py` and `inlays.py`. The new collections use `micro.py`, `blackwater.py` and `forage.py`. The mesh tiers come from `levels.py` and `forms.py`. The atlas generator is in `surfaces.py`. The authoring scripts use Python and NumPy. Regeneration overwrites the generated files, so preserve customized prefabs separately. The contact and scale sheet utilities use PowerShell 7 and Node 20.
