# Undercroft Living

An independent Godot 4 project and reusable asset folder for 178 creatures.

## Try it

Import project.godot from this folder into Godot 4 and press F5. Select a species at the top, choose a detail level and press a clip button. Right-drag to orbit, scroll to zoom. Use Live AI and click the floor to place the gold target. Damage provokes the selected creature and subtracts a quarter of its starting health, rounded down with a minimum of one. Reset respawns it. The target cannot die. Strikes shows the number of successful contacts. A clip button exits AI mode.

## Install in another project

Copy just the living folder to res://living. Instance any of the .tscn files. They are CharacterBody3D scenes with a floor pivot, an approximate collision box, three skinned visuals and a controller. Put ground creatures on a collision floor. Set the spawn transform before adding the instance to the tree so it remembers the right home position. Keep physics roots at unit scale. Dimensions are in metres.

Add targets to the creature_targets group or set target_group in the Inspector. Characters do not assume any player-specific API. Only add intended targets to that group. Detection uses distance and a physics ray on the creature collision mask. A target can implement is_defeated() to opt out after death.

| Profile | Default behavior |
| --- | --- |
| Predator | Wander, notice, pursue, strike, return |
| Guard | Defend a post with a shorter pursuit leash |
| Timid | Wander and flee a nearby target |
| Ambush | Remain stationary and strike inside reach |
| Neutral | Wander until damaged by an identified attacker |

Edit temperament, stride, sight_spans, reach_spans, leash_spans, power and max_health per instance. Movement ranges scale with the longest mesh dimension. For pathfinding, assign a NavigationAgent3D in navigation and supply a baked navigation map. Without a map creatures steer directly and slide against collisions. Flying and aquatic profiles move on a horizontal plane at their spawn height. They do not plan three-dimensional flight or simulate water. The AI has no dependency on a sewer scene.

## Combat and control

- Call take_damage(amount, attacker) on the creature. Passing the attacker enables retaliation. Death disables the collision shape and leaves the final pose for your game to remove or reuse.
- Connect state_changed(previous, current), strike(victim, amount) and died. At 0.4 seconds into Attack the controller rechecks range and sight and emits at most one strike. By default it calls take_damage(amount) if the target implements it. Set deliver_damage to false if your signal handler handles damage.
- Disable ai_enabled before spawning to control the actor yourself. Use play_clip("Run") for manual playback. Manual clips have no combat effects. Disable automatic_lod and call show_lod(0), show_lod(1) or show_lod(2) for fixed quality. The selected visual starts at the current playback time. Hidden AnimationPlayers are inactive.
- Automatic LOD uses camera coverage with hysteresis. Transitions are centered near 13% and 4.5%. All three meshes are loaded, so this reduces drawing and animation work without streaming files.

## Animation library

| Clip | Seconds | Default playback |
| --- | ---: | --- |
| Idle | 2.40 | Loop |
| Walk | 1.04 | Loop |
| Run | 0.64 | Loop |
| Alert | 0.52 | Once |
| Attack | 0.80 | Once |
| Hit | 0.38 | Once |
| Eat | 1.18 | Loop |
| Death | 1.12 | Hold last pose |

These are procedural in-place keyframes on 22 shared body layouts. The same action names cover wing beats, swimming, crawling and walking. Many low-poly parts use rigid weights, with blended weights for soft forms. The rigs are intended for stylized gameplay. Extreme poses may show some clipping, sliding or seams. The clip set does not include bespoke spell, equipment or facial animation per species.

The GLBs in living/models include joints, inverse bind matrices, skin weights and all eight clips. Keep blackwater.png next to the models. Use vertex color multiplied by the shared texture. The unsuffixed GLB is the highest detail, followed by _lod1 and _lod2. In other engines set looping according to the table and implement the desired runtime logic.

Roster.csv maps species to asset keys, body layouts and AI profiles. Weighted counts only joints with direct mesh influence on the near mesh. Other bones act as parents or shared controls. Inventory.csv lists the source pages and triangle counts. Preserve Credits.txt with distributions using the adapted SRD material.
