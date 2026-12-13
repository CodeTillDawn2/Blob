class_name BlobStatsResource
extends Resource
## Data-driven hero configuration for Mote (Godot 4 equivalent of the Unity project's
## Ryan Hipple ScriptableObject BlobConfiguration). Edit in the Inspector or swap .tres
## presets to tune feel, growth curves, morph limits, climbing, digestion, and tentacles.

@export_group("Mass & Growth Over Time")
## Initial biological mass (kg-equivalent). Volume = mass / density.
@export var starting_mass: float = 1.0
## Mass per cubic meter (density). Keeps Volume = Mass / Density physically consistent.
@export var density: float = 1.0
## Enable continuous passive growth over time (ambient absorption / unbounded cube nature).
@export var passive_growth_enabled: bool = true
## Linear mass gained per second when passive growth is enabled.
@export var passive_growth_linear_per_sec: float = 0.045
## Compounding percentage mass gained per second (0.015 = +1.5%/sec) for Katamari momentum.
@export var passive_growth_percent_per_sec: float = 0.012
## How smoothly actual physical mass catches up to target mass (higher = snappier swell).
@export var growth_lerp_speed: float = 4.5
## Optional upper cap (<= 0 means truly unbounded growth!).
@export var max_mass_cap: float = 0.0

@export_group("Volume-Conserving Morphing")
## How fast Mote reshapes along the log-ratio volume-preserving manifold.
@export var morph_response_speed: float = 9.0
## Minimum axis ratio relative to natural cube side s = V^(1/3).
## 0.25 means Mote can compress down to 25% of its normal width or height!
@export_range(0.15, 0.75) var min_axis_ratio: float = 0.24
## Maximum axis ratio relative to natural cube side s = V^(1/3).
## 3.2 means Mote can stretch up to 3.2x taller/longer to reach ledges or bridge gaps!
@export_range(1.4, 5.0) var max_axis_ratio: float = 3.2

## Preset: Slip through narrow cracks (thin X, tall/long Y & Z)
@export var slip_width_ratio: float = 0.30
@export_range(0.1, 0.9) var slip_height_share: float = 0.35

## Preset: Flatten / Pancake under low gates (low Y, wide X & Z)
@export var flatten_height_ratio: float = 0.27

## Preset: Tower / Reach to climb ledges (tall Y, narrow X & Z)
@export var tower_height_ratio: float = 2.45

## Preset: Rigid Bridge (hardens into a taut long beam along Z to cantilever across gaps!)
@export var rigid_length_ratio: float = 2.85

## Preset: Wall Stick (compresses flat against a vertical wall while spreading wider for suction)
@export var wall_stick_depth_ratio: float = 0.50

## Fine manual stretch rate (log-units per second) when using Q / Z fine controls
@export var fine_morph_rate: float = 1.35

@export_group("Advanced Slime Superpowers")
## Movement speed multiplier while holding Rigid Bridge across a chasm.
@export var rigid_move_speed_mult: float = 0.68
## Speed at which Mote strains through multiple jail bars and reforms on the far side (progress/sec).
@export var bar_strain_speed: float = 1.15
## Speed at which Mote streams through small drainage holes and curved tubes (meters/sec).
@export var tube_flow_speed: float = 3.8
## Free-direction crawl speed while suction-stuck to a vertical wall (meters/sec).
@export var wall_stick_crawl_speed: float = 3.8
## Outward kick impulse when jumping off a stuck wall.
@export var wall_jump_push_speed: float = 6.2
## Upward impulse when jumping off a stuck wall.
@export var wall_jump_up_speed: float = 6.6
## How fast rubber-band slingshot tension charges (0..1 per second).
@export var slingshot_charge_rate: float = 0.95
## Maximum backward elastic stretch ratio at 100% slingshot tension (conserving volume!).
@export var slingshot_max_stretch_ratio: float = 2.75
## Launch speed at minimum vs full rubber-band tension (meters/sec).
@export var slingshot_min_speed: float = 8.0
@export var slingshot_max_speed: float = 21.5
## Upward trajectory elevation added to camera/facing aim on slingshot release.
@export_range(0.05, 0.75) var slingshot_upward_arc: float = 0.32

@export_group("Locomotion & Ledge Pour-Over Climbing")
## Base movement speed at unit cube size (scales gently with size so huge Mote feels weighty yet swift).
@export var base_move_speed: float = 5.4
## Acceleration on ground.
@export var ground_acceleration: float = 18.0
## Air control acceleration.
@export var air_acceleration: float = 7.5
## Base jump impulse at unit cube size (scales with sqrt of cube side).
@export var base_jump_velocity: float = 5.8
## Allow a late jump just after leaving a ledge and an early one just before landing.
@export_range(0.0, 0.25) var coyote_time: float = 0.10
@export_range(0.0, 0.25) var jump_buffer_time: float = 0.13
## Releasing jump while rising cuts vertical speed once, for short hops.
@export_range(0.2, 1.0) var jump_release_multiplier: float = 0.52
## Tap Flatten in midair to dive and send a ripple across the floor.
@export var splashdown_speed: float = 11.0
@export var splashdown_radius_factor: float = 2.2
@export var splashdown_cooldown: float = 1.4
## Minimum height Mote's stretched top crown must rise ABOVE a ledge lip to pour forward over it (meters).
@export var min_lip_clearance: float = 0.22
## How fast Mote pours its upper mass forward over a ledge lip when pushing forward (progress/sec).
@export var ledge_pour_speed: float = 1.65
## Fraction of pour progress where enough mass sits on top to pull the tail up & reform on the ledge.
@export_range(0.35, 0.85) var ledge_commit_threshold: float = 0.55
## How quickly the trailing tail retracts upward to reform on top once committed.
@export var ledge_reform_speed: float = 3.2
## Gravity multiplier (slightly weighty gelatinous bounce).
@export var gravity_multiplier: float = 1.45
## Rotation smoothing speed toward movement direction.
@export var turn_speed: float = 10.5

@export_group("Digestion & Stomach")
## Acid damage per second dealt to engulfed organic flesh (deliberately slow for gruesome melt!).
@export var digest_dps: float = 10.5
## Suction pull strength drawing touching edible objects inward into the translucent belly.
@export var engulf_pull_strength: float = 11.5
## Fraction of digested organic nutrition converted directly into hero mass.
@export var nutrition_to_mass_ratio: float = 1.0
## Seconds a detached non-organic relic floats inside Mote before sliding out behind onto the floor.
## Set to 0.0 to leave non-organics behind immediately as soon as flesh melts off!
@export var non_organic_carry_seconds: float = 5.5
## Maximum indigestible metal/relic trophies carried inside Mote's belly at once.
@export var max_belly_remnants: int = 4
## If true, compressing thinner than a rigid non-organic item squeezes it out behind Mote!
@export var squeeze_expels_non_organics: bool = true

@export_group("Tentacles")
## Base reach of slime tentacles (multiplied by current natural cube side).
@export var tentacle_reach_factor: float = 2.2
## Cooldown between manual/auto tentacle smacks (seconds).
@export var tentacle_cooldown: float = 0.45
## Impulse force imparted by a tentacle smack.
@export var tentacle_whap_impulse: float = 7.5
## Damage dealt per tentacle smack.
@export var tentacle_damage: float = 12.0

@export_group("Jiggle & Visual Feel")
## Spring stiffness for gelatinous inertia wobble.
@export var jiggle_stiffness: float = 38.0
## Spring damping for gelatinous inertia wobble.
@export var jiggle_damping: float = 6.2
## Maximum vertex jiggle displacement in local space.
@export var jiggle_max_offset: float = 0.32
