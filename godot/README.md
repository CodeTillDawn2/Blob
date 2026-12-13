# Mote — The Unbound Gelatinous Cube (Godot 4 Rehome)

An original playable gelatinous cube hero character built for **Godot 4.3+** (Forward+), designed to rehome the **Blob** Unity prototype in Godot with clean idiomatic architecture, custom 3D assets, screen-space refraction shaders, exact mass/volume-conserving morphing, climbing, digestion, tentacles, and unbounded growth over time.

![Mote Character Concept Sheet](docs/mote_concept_sheet.jpg)

---

## Character Design: **Mote**

In a classic D&D dungeon where gelatinous cubes are mindless corridor sweepers, **Mote** is an alchemical anomaly with no upper bound on growth:

- **Outer Membrane (`OuterMembrane`)**: Silky beveled translucent emerald-jade jelly with custom screen-space refraction (`gelatinous_membrane.gdshader`), Fresnel bioluminescent rim, animated micro-ripples, velocity-lagged spring inertia jiggle, and 4 baked Blender shape keys (`Squish_Flatten`, `Stretch_Tower`, `Squeeze_Slip`, `Digest_Pulse`).
- **Sentient Inner Nucleus (`NucleusRoot`)**: Rather than cartoonish glued-on eyes, Mote houses a pulsing golden-amber alchemical heart with a blinking lens that follows motion and narrows when aiming (`NucleusCore`), a translucent cyan-jade halo that fills as the slingshot or throw charges (`NucleusAura`), and three expressive floating luminous `SensoryPearls` that slosh with inertia inside the jelly and orient toward movement/climbing.
- **Suspended Belly Flavor (`InnerBubbles` + `SuspendedKeyRelic`)**: Multi-scale suspended micro-bubbles and a floating antique brass dungeon key (toggleable via `show_starter_key_relic`), plus real engulfed biological prey that visibly float and dissolve inside Mote's translucent belly!
- **Stealth-to-Titan Progression**: As Mote grows over time (and from eating), it evolves through **6 tiers** — **Micro-Mote → Oozelet → Stalker → Predator → Juggernaut → Titan** — dynamically shifting its bioluminescent color palette from stealthy jade-cyan to aggressive golden-amber, scaling camera zoom, movement stride, and jump/climb reach. Extra tentacles are purchased separately.

![Mote’s floating key, bubbles and amber eye in Sewer Escape](../Documentation/Mote/02-portrait.png)

[In-game captures and test results](../Documentation/Mote/Verification.md) · [Original studio render](docs/mote_3d_preview.png)

---

## Opening & Running in Godot 4

1. Open **Godot 4.3+** (Forward+ renderer recommended for screen-space refraction & glow).
2. Click **Import** and select `godot/project.godot`.
3. Press **F5** to launch [Blackwater](scenes/blackwater/blackwater.tscn). Press **F1** from Blackwater for the original Sewer Escape demo. **F2** opens the Powers Sandbox Test Gym.

### Blackwater — from 1 cm to one foot

Blackwater uses the shared Mote hero scene, shop and animated tentacles. Press **Esc / Start** to pause and see the bindings, **F1** for Sewer Escape or **F2** for the sandbox. Switching levels or restarting clears purchases.

**Watch Mote grow.** A hammered penny, a little iron-bound travelling keg, lanterns and masonry keep the same physical dimensions from district to district. [Compare four stages](../Documentation/Mote/Verification.md#medieval-blackwater). The course uses its own local movement units for the challenges.

**Turn and hold a shape.** Moving turns Mote and stopping keeps the last heading. The mint chevron points forward in Blackwater. Tap Slip, Flatten, Tower, Bridge or Wall Stick once to select it. Release the button and the selection stays active. Tap it again, choose another form, or press **R / D-pad Left** to relax. Wall Stick attaches on contact. Jump, Splashdown, charged launches and throws are temporary actions. The same form controls work in Sewer Escape and the sandbox.

**Living creatures.** Giant rats and frogs flee with their gold rings. Follow the ring or catch them with a tentacle. Crabs, spiders and bats patrol the entrance and exit of each lock. Flatten or cling to lose their attention. Splashdown interrupts their attack and a charged launch can defeat them. Recover spilled mass by touching the glowing slime. The six species use the [Undercroft Living rigs and controller](living/agent.gd) with three detail levels per creature. [Creature credits](living/Credits.txt)

**Try a multi-grab.** Tap F to catch the first meal, then eat two more along the towpath. At the start of lock 2, open the shop with **U / D-pad Up**. Choose Extra tentacle twice with **Enter / A**, close with **U / B**, walk a couple of steps toward the gold rings and tap **F / X**. In every second lock, five prey gather together near the entrance. The first three open the exit. Spare meals can replace body mass spent on upgrades.

#### Spending body mass in Blackwater

A 1 cm cube weighs 1 g here. Each of the 120 required meals raises the maximum body volume. Buying an ability immediately removes mass, shrinking Mote and changing his reach. The shop shows the cost and remaining size. Blackwater scales prices to the full body mass earned so far.

| Upgrade | Fraction spent | Effect |
| --- | ---: | --- |
| Extra tentacle | 6%, 10%, 14%, 18% | Each purchase adds one simultaneous grab, up to five. |
| Splashdown | 8% | Dive into a shoal or stun a lamprey and recover spilled slime. |
| Long reach | 10% | Extend every coil by 35%. Pull valves or reach distant prey sooner. |
| Quick draw | 12% | Charge launches 50% faster. Break boards with less time at the obstacle. |

You keep at least 1 g and half the mass earned so far. Each required meal also restores up to 4% of full mass. Spare meals restore up to 25% each. **T** or **Y in the shop** toggles passive regrowth at 3.5% per second, up to the current meal limit. If you spend mass near the end, regrow or return for spare food to reach exactly 30.48 cm. Regrowth cannot open locks or replace required meals.

#### Reading the course

Use **WASD / left stick** to move and backtrack. Mouse and Xbox-style bindings appear below. The HUD changes with the last device used.

| Encounter | Keyboard and mouse | Controller |
| --- | --- | --- |
| Gold rings, valve wheel or lock | Tap F to grab. Tap when the lock wheel lights up for three pins. Large bodies can rip the lock off. | X |
| Narrow bars or curved blue pipe | Center Mote, tap Shift and move forward. Q and Z fine-tune width at bars. | LB + forward |
| Low lintel or lamprey beam | Tap C or Ctrl to flatten. Contact with a guard spills slime. | B |
| Red grate | Hold Space just before the strip. Release early for a short hop. | A |
| High shelf or sheer wall | E + W to tower over a shelf. V + W to cling and climb. Space kicks off. | Y or RB + forward, A to kick |
| Broken path | Tap B to bridge or launch across. | Toggle with D-pad Right or L3 |
| Cracked boards | Near the X, hold LMB or H past 60%, then release. Aim with the mouse. | RT, aim with right stick |
| Moon seal | Tab or F grabs the weight. Tap X to set it down on the ring or hold and release to throw. | D-pad Down or X, then LT |
| Splashdown | After purchase tap C or Ctrl in midair. | B in midair |
| Relax or cancel aim | R | D-pad Left |
| Camera | Right drag to orbit, wheel to zoom. | Right stick, R3 |
| Pause and controls | Esc or F3, then R to restart | Start, then Back to restart |

Each of the ten districts contains four 48-unit locks. Forward travel is capped at three units per second, even while launching. The straight-line minimum remains 640 seconds. Each district uses its starting side length as the local unit so controls stay usable throughout the growth curve. The route can be completed without buying any upgrades.


### Proof-of-Concept Game: *Mote: Sewer Escape* (Stealth, Combat & Scale-Gated Physics Puzzles)
You wake as a **microscopic `0.008 kg` (`0.20 m`) droplet** in a damp subterranean sewer and grow **300× in volume** (`2.40+ kg`, `1.34 m`) as you climb the food chain — **House Flies → Sewer Roaches → Giant Sewer Beetles → Sewer Rats** — flipping from hunted prey into an unstoppable sewer monster!

- **Extreme Scale Progression & Same-Map Scale-Aware LOD (`ScaleLODManager`, `MicroDetailCluster`, `HeroCameraRig`)**: Starting at `0.008 kg` (`0.20 m`), insects, damp rubble pebbles, and brick details are huge, shadowed, and razor-detailed (`near = 0.015 m`). As Mote grows orders of magnitude larger on the **exact same seamless map**, `ScaleLODManager` continuously evaluates both `entity_size / hero_cube_side` and projected screen size to step creatures, loose props, and micro-detail layers cleanly through **4 bands**: `LOD0` (full detail, shadows, vision cones, prompts, 60 Hz AI) → `LOD1` (simplified, UI/cones/shadows culled, 15 Hz AI) → `LOD2` (1-draw-call speck proxy, frozen physics) → `LOD3` (100% hidden & hibernated at zero CPU/GPU cost—and wakes seamlessly back to `LOD0` if Mote shrinks or resets!). Camera `near`/`far` planes and directional shadow cascades scale automatically in lockstep.
- **Stealth & Vision Cones**: Larger predators sweep live translucent 3D vision cones (`teal` unaware → `amber ?` suspicious → `red !` hunting). **Flatten (`C`)** inside dark **Stealth Puddles** (`-65%` visibility) or **Wall-Stick (`V`)** high on dark brick walls to vanish from sight, then trigger **Stealth Ambush Crits** (`+25%` bonus mass & instant stun!).
- **Combat & Recoverable Mass**: Mass *is* your vitality—oversized hunters, armored Beetle pincers, and telegraphed Rat lunges knock off glowing emerald `SlimeMassDrop` globules you can roll back over to re-absorb! Crack Beetle front armor and interrupt lunging Rats using **Rubber-Band Slingshot Slams (`Hold LMB`)** or **Spiral-Wrapping Tentacles (`F`)**.
- **Procedural Foley Audio**: Self-contained synthesized slime morphs, elastic slingshot twangs, wall suction, tentacle whips, stuns, metal remnant clinks, valve switches, and victory fanfare (`MoteSoundSynth`).

| Stage & Zone | Scale & Prey (Mass Gate) | Required Abilities & Scale-Gated Puzzles |
|---|---|---|
| **Stage 1 — The Drip Basin** | `0.008 kg` (`0.20 m`) • 4× **House Flies** (`≥ 0.006 kg`) | **Stealth Puddle Flatten (`C`)** + **Wall Stick (`V`)** + **Rubber-Band Slingshot (`LMB`)** or **Tentacle (`F`)** to snatch erratic hovering flies while staying hidden from bigger predators |
| **Stage 2 — Sluice Gate, Brick Crack & Pipe Maze** | `≥ 0.055 kg` (`0.38 m`) • 4× **Sewer Roaches** (`≥ 0.055 kg`) | **Flatten (`C`)** under the `0.24 m` rusted sluice gate, **Slip (`Shift`)** through the narrow brick fissure, & **Curved Tube Flow (`Shift` at pipe collar)** into the sealed drainage vault |
| **Stage 3 — Flooded Chasm, Counterweight & Cistern** | `≥ 0.250 kg` (`0.63 m`) • 3× **Giant Beetles** (`≥ 0.250 kg`) | **Rigid Bridge (`B`)** (scale-gated: too short until `0.25 kg`!) across the `1.85 m` chasm; **Tower (`E`) + C¹ L-Path Ledge Flow (`W`)** up the `1.15 m` cistern; stun armored Beetle pincers (`F` / `LMB`) or Stealth Rear Ambush; depress the **`0.40 kg` Counterweight Pressure Plate** (grow or drop brass coins `[X]`) to raise the portcullis! |
| **Stage 4 — Sluice Wheel, Storm Grate & Rat Warren** | `≥ 0.900 kg` (`0.97 m`) • 3× **Sewer Rats** (`≥ 0.900 kg`) | **Tentacle-Yank (`F`)** the **Spring Sluice Wheel** to disable the scalding steam jet, **Jail-Bar Strain (`Shift`)** through vertical iron bars, dodge telegraphed red-eye Rat lunges, stun & watch slow gruesome dissolution expose `InnerSkeleton` and drop brass rings! |
| **Stage 5 — Barricade & Sunlit Emergence Shaft** | `≥ 2.400 kg` (`1.34 m`) • **Street Emergence** | **Slingshot Smash (`Hold LMB`)** through the `0.85 kg` **Rotted Drain Barricade**, climb the `5.5 m` sunlit brick shaft via **Wall Stick (`V`) + Wall Slingshot**, and shatter open the cast-iron well cover! |

To drop Mote into any other Godot 4 level, simply instantiate `res://scenes/hero/gelatinous_hero.tscn`.

---

## Body upgrades

The prices below apply to **Sewer Escape and the sandbox**. Blackwater uses the percentage costs above.

For a quick trial, switch to the sandbox with **F2** from Sewer Escape. Open [Body upgrades](../Documentation/Mote/03-upgrades.png) with **U**, buy Extra tentacle twice and close with **U**. Face the three gold morsels at spawn and press **F** once for a [three-target grab](../Documentation/Mote/05-tentacles.png).

Press **U** or **D-pad Up** to pause and spend Mote’s body mass. Pick a row with the mouse, W/S, arrows or D-pad. Check the remaining mass and resulting growth tier, then choose **Buy** with a click, Enter or A/Cross. Close with U, Esc or B/Circle. A purchase shrinks Mote when you resume. It stays unlocked through damage and tier changes until you reset or switch levels.

| Ability | Cost | How it works |
|---|---|---|
| Extra tentacle | 0.012, 0.060, 0.220, then 0.550 kg | Start with one. Each purchase adds a simultaneous grab, up to five. Aim with movement or the camera. A cast at prey grabs distinct targets. A door, valve or item gets one precise pull. |
| Splashdown | 0.015 kg | Tap Flatten in the air to dive. The impact briefly exposes Mote, stuns eligible sewer prey, draws in loose slime and pulls sandbox prey closer. Cooldown is 1.4 seconds. |
| Long reach | 0.040 kg | Extend all tentacles by 35%. |
| Quick draw | 0.120 kg | Charge the slingshot 50% faster. |

Spending keeps at least **0.008 kg** in reserve. Pending digestion cannot be spent. For example, at 0.060 kg the first extra tentacle leaves 0.048 kg, below the 0.055 kg roach threshold. Eat more flies or turn on passive growth with **T** or **Y/Triangle** in the shop to regain size. Puzzle moves stay available from the start.

## Sewer Escape and sandbox controls

HUD prompts automatically switch live between **Keyboard & Mouse** and **Gamepad (Xbox / PlayStation / Switch Pro)** the instant you touch a controller or keyboard! All aimed/continuous abilities sit on the 4 shoulder triggers/bumpers so both thumbs stay free on the dual sticks.

| Action / Ability | Keyboard & Mouse | Controller (Xbox / PlayStation) |
|---|---|---|
| **Move / Stealth Tiptoe** | `W A S D` / Arrow Keys | **Left Stick** (analog speed!) |
| **Orbit Camera / Zoom** | `Right-Click + Drag` / `Scroll` | **Right Stick** / **`R3`** (cycle zoom) |
| **Jump / Wall kick** (tap for a hop, hold for height) | `Space` | **`A`** / **`Cross`** |
| **Slip / Jail Bars / Curved Tube** | `Shift` (Tap) | **`LB`** / **`L1`** (Tap) |
| **Flatten (Under Gates & Stealth Puddles)** | `C` or `Ctrl` (Tap) | **`B`** / **`Circle`** (Tap) |
| **Tower & Zero-Clipping Ledge Flow** | `E` (Tap) + `W` | **`Y`** / **`Triangle`** (Tap, then move) |
| **Wall Stick (Suction, 360° Crawl & Catch)** | `V` or `Alt` (Tap) | **`RB`** / **`R1`** (Tap) |
| **Rubber-Band Slingshot** | `LMB` or `H` (Hold & Release) | **`RT`** / **`R2`** (Hold, Aim R-Stick, Release) |
| **Rigid Bridge (Chasm Cantilever)** | `B` (Tap) | **`L3`** or **`D-Pad Right`** (Tap) |
| **Spiral-Wrapping Tentacle** (prey, valves, remote item grab, **Lockpicking & Door-Ripping!**) | `F` | **`X`** / **`Square`** |
| **Pick Up Non-Organic into Belly** | `Tab` / `1` / `MMB` (or `F` grab) | **`D-Pad Down`** (or `X` / `Square` grab) |
| **Eject / Scale-Powered Hurl Non-Organic** | `Tap X` Drop / `Hold & Release X` Hurl | **`Tap LT / L2`** Drop / **`Hold LT / L2`** Aim & Hurl |
| **Body upgrades** | U | D-pad Up |
| **Splashdown** (purchased) | Tap C or Ctrl in midair | Tap B / Circle in midair |
| **Relax or cancel a charged launch / throw** | `R` | **`D-Pad Left`** |
| **Passive growth / fine sculpt / feed / HUD details** | `T` / `Q` & `Z` / `G` (Feed) / F3 | Y / Triangle in the shop (growth) |
| **Reset Run / Switch Sewer ↔ Sandbox Gym** | `Backspace` / `F2` (`F1` in Gym) | **`Back / Select`** / **`Start / Options`** |

---

When charging, move the mouse or right stick to aim up, down or sideways. The final large bead marks the first wall or floor along the predicted center line. Actual contact can happen sooner because of body width. Jump presses are buffered for 130 ms before landing and accepted for 100 ms after stepping off an edge.

## Key Technical Highlights

### Exact Volume-Conserving Morphing (`BlobMorphController`)
Instead of lerping raw `(W, H, D)` dimensions (which breaks conservation of volume mid-transition), Mote stores **log-ratios** $(u_x, u_y, u_z)$ constrained strictly to the zero-sum hyperplane:
$$u_x + u_y + u_z = 0 \implies e^{u_x} \cdot e^{u_y} \cdot e^{u_z} = 1$$
At every physics frame, with volume $V = M / \rho$ and natural cube side $s = V^{1/3}$:
$$(L_x, L_y, L_z) = s \cdot (e^{u_x}, e^{u_y}, e^{u_z}) \implies L_x \cdot L_y \cdot L_z \equiv V$$
- **Environment Clearance Safety**: Before relaxing back to a cube inside a narrow crack (or growing passively inside a tight corridor), raycast clearance checks automatically cap constrained axes and extrude the conserved volume into unconstrained axes so Mote never clips into walls!
- **Bottom-Aligned Mesh**: `mote_hero.glb` rests flush at $Y = 0$ with height $1.0$, so scaling `VisualRoot` by `(L_x, L_y, L_z)` keeps Mote's base planted cleanly on the floor at every morph state and size.

### Slow, Gruesome Organic Dissolution & Non-Organic Remnants
- **Two-Stage Organic Melt (`DissolvablePrey` + `organic_acid_dissolve.gdshader`)**:
  - Engulfed Dungeon Raiders and Armored Boars slowly blister, twitch, bruise crimson, and erode with glowing frothy acid-foam holes and rising fizz bubbles inside Mote's translucent belly (~10–14s melt), gradually revealing their `InnerSkeleton` before the bones themselves crumble (or detach intact if `leave_skeleton_behind = true`).
- **Indigestible Non-Organics (`NonOrganicRemnant`)**:
  - Acid-resistant gear (`NonOrganic_Helmet`, `NonOrganic_Sword`, `NonOrganic_Shield`, `NonOrganic_Collar`) never dissolves. As flesh melts off (~45% dissolved), each piece detaches as an independent rigid body, tumbles lazily inside Mote's jelly, and is **left behind on the dungeon floor**—either trailing out behind Mote after `non_organic_carry_seconds`, squeezed out automatically when Mote slips thin through a crack, or expelled on demand with `X`.

### Unity-to-Godot Architecture Mapping
| Unity Prototype | Godot 4 Rehome |
|---|---|
| `BlobConfiguration` ScriptableObject | `BlobStatsResource` (`resources/mote_default_stats.tres`) |
| `BlobBody_Solid` + `BlobBody` | `BlobMorphController` + `BlobGrowthController` + `BlobDigestionController` |
| `BlobLocomotion` | `GelatinousHero` (`CharacterBody3D` + auto-mantle & sticky wall-climb) |
| `BlobJiggleNew` | Spring-damped vertex jiggle in `gelatinous_membrane.gdshader` + inner nucleus slosh |
| `BlobTentacles` + 4-state Animator | `BlobTentacleController` (Spawn → Ready → Smack → Despawn) |
| `TransparentWithDepthMask.shader` | `gelatinous_membrane.gdshader` (screen-space refraction + Fresnel rim) |

---

## Project Structure

```text
godot/
├── project.godot
├── icon.svg
├── docs/
│   ├── mote_concept_sheet.jpg
│   └── mote_3d_preview.png
├── assets/models/
│   ├── mote_hero.glb              # Hero 3D model with 4 BlendShapes
│   ├── mote_tentacle.glb          # Tapered slime tentacle mesh
│   └── source/mote_hero.blend     # Editable Blender 5.2 source file
├── resources/
│   ├── blob_stats_resource.gd     # Inspector-tunable Hero Resource
│   └── mote_default_stats.tres
├── shaders/
│   ├── gelatinous_membrane.gdshader
│   ├── nucleus_core.gdshader
│   └── slime_tentacle.gdshader
├── scripts/
│   ├── hero/                      # Modular hero & camera controllers
│   ├── world/                     # Edible prey & test gym manager
│   └── ui/                        # Live telemetry HUD
└── scenes/
    ├── hero/gelatinous_hero.tscn  # Drop-in playable hero scene
    ├── world/edible_morsel.tscn
    ├── ui/hero_hud.tscn
    └── playground/test_gym.tscn   # Main runnable test playground
```
