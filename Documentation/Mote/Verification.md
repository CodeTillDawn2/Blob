# Mote in Blackwater, Sewer Escape and the Powers Sandbox

The [controls and upgrade guide](../../godot/README.md#body-upgrades) covers keyboard, mouse and controller bindings. Open the [Godot project](../../godot/project.godot) and press **F5**, then **F1** from Blackwater to reach Sewer Escape. **F2** switches to the Powers Sandbox and starts a fresh run.

## Medieval Blackwater

[Play Blackwater Living for Windows](../../Build/Blackwater/Blackwater-Living.exe) · [Credits](../../Build/Blackwater/Blackwater-Living-Credits.txt)

The Windows export has a valid executable header and embedded Godot pack footer. Its copied SHA-256 matches the fleet output at `B82344DC6381A458DB4F75A34EC62E37953BEEF7406F9D64917C56D9966AF639`. Gameplay checks ran in Godot. The standalone executable was not launched.

Compare the same copper penny, masonry, twine, lantern and travelling keg across districts. The penny is 2.5 cm across, the keg is 18 cm long and the bricks are 20 cm long. The [landmark script](../../godot/scripts/world/blackwater_scale.gd) converts their physical sizes to district units. The route, hazards and live actors retain local gameplay units. The landmarks are visual scenery.

| 1 cm | 2.79 cm |
| --- | --- |
| ![Mortar Cracks](Medieval/01-droplet.png) | ![Silt Gardens](Medieval/scale-13.png) |
| **7.77 cm** | **30.48 cm** |
| ![Ember Run](Medieval/scale-25.png) | ![The Last Sump](Medieval/scale-40.png) |

[Facing right in Tower after releasing both controls](Medieval/02-tower.png) · [Three simultaneous grabs](Medieval/03-shoal.png)

The scripted comparison visits locks 1, 13, 25 and 40 directly. Its clock is independent of the full traversal test. The release uses a selection from Drowned Vault and Undercroft Living. Master asset libraries remain intact.

| Fleet job | Machine | Result | Peak RAM | CPU time |
| --- | --- | --- | ---: | ---: |
| `f261212-184323-16ff02` | PeterWorkLaptop | Initial scale smoke test passed | 685 MB | 18.5 s |
| `f261212-185207-7248ea` | backlash-bot-01 | Preview caught a stale material reference | 720 MB | 6.4 s |
| `f261212-185208-962cf9` | backlash-bot-01 | Smoke test caught the same reference | 686 MB | 6.4 s |
| `f261212-185612-5d33aa` | backlash-bot-01 | Corrected preview passed | 685 MB | 10.4 s |
| `f261212-185613-5355fc` | PeterWorkLaptop | Corrected smoke test passed | 690 MB | 19.6 s |
| `f261212-185752-b1c59f` | backlash-bot-01 | Final six captures passed | 683 MB | 10.2 s |
| `f261212-185753-62285c` | PeterWorkLaptop | Final smoke test passed including turns, persistent forms, AI and all 40 locks | 685 MB | 21.3 s |
| `f261212-185755-181cc4` | DESKTOP-ITC50UT | Windows export succeeded with no logged errors or warnings, 114,161,552 bytes | 677 MB | 11.6 s |

Superseded queued jobs `f261212-171222-8200a1`, `f261212-184322-f220ee`, `f261212-185001-df0da8`, `f261212-185441-abdfc3` and `f261212-185616-6bf9be` were cancelled before placement.

## Earlier Blackwater with Undercroft Living

The [controls](../../godot/README.md#reading-the-course) now use persistent form selection. The [right-facing Tower capture](Living/01-blackwater.png) was taken after releasing both movement and Tower. The [pause guide](Living/06-controls.png) shows the new reset controls. The [feeding shoal](Living/03-shoal.png) includes moving prey and a hunter.

![Blackwater with animated prey and a hunter](Living/03-shoal.png)

The six species come from [Undercroft Living](../../AssetPacks/UndercroftLiving/README.md). The [course integration](../../godot/scripts/world/blackwater_wildlife.gd) uses the pack's three skinned detail levels and animation controller, bounds patrols to the lock, and connects strikes to Mote's recoverable mass. [Creature credits](../../godot/living/Credits.txt)

The final smoke run checked starting in Slip, turning right and stopping, retaining forms after release, relaxing, guard contact and the death clip. The separate navigation test cleared 40 locks with 120 meals in 685.38 simulated seconds. It uses the deterministic course simulation. The action checks use live actors.

| Fleet job | Machine | Result | Peak RAM | CPU time |
| --- | --- | --- | ---: | ---: |
| `f261212-171032-f77087` | backlash-bot-01 | First living actor test passed | 707 MB | 11.0 s |
| `f261212-171033-ce466d` | backlash-bot-01 | First living actor preview passed | 685 MB | 42.1 s |
| `f261212-171159-2c802e` | backlash-bot-01 | Final smoke checks passed | 685 MB | 10.8 s |
| `f261212-171200-0db317` | backlash-bot-01 | Final six gameplay captures succeeded | 685 MB | 11.4 s |

## Earlier Blackwater build

The Windows build is [Blackwater-Mote.exe](../../Build/Blackwater/Blackwater-Mote.exe). The earlier Blackwater.exe is unchanged. The export log includes Mote’s course scene, growth and player scripts, the upgrade menu and the Drowned Vault assets. The copied binary and the fleet output have matching SHA-256 hashes (`7948ca77e2e442e7018faceaa8b782e6d6cd4cba6cd15541f4c82f6ba35ad18f`). The tests ran in Godot. The standalone executable was checked for its Windows header and embedded Godot pack, but was not launched.

**F5** starts Blackwater. Press **F** right away to grab the first meal. After three meals, buy Extra tentacle twice in **U** and try a single cast at the center of the five prey in lock 2. Both purchases together use 16% of the mass earned at that point. The [course guide](../../godot/README.md#blackwater--from-1-cm-to-one-foot) explains the available moves, the cost of each upgrade and how to recover after spending.

![Mote casting three tentacles in Blackwater](Blackwater/03-shoal.png)

[Opening at 1 cm](Blackwater/01-blackwater.png) · [Upgrade shop](Blackwater/02-shop.png) · [Charging at the barricade](Blackwater/04-launch.png) · [Pulling a sluice valve](Blackwater/05-valve.png) · [Pause and controls](Blackwater/06-controls.png)

## Try the three-target grab in the sandbox

1. From the sandbox spawn, open **U** and select **Extra tentacle**. Press **Enter** twice. The two purchases cost 0.072 kg combined.
2. Close with **U**. Press **F** facing the three gold morsels. Each tentacle wraps a different morsel.
3. Buy **Splashdown**, jump with **Space** and tap **C** in the air. The impact draws loose slime back toward Mote.

The sandbox grows Mote over time. Turn passive growth off with **T** for precise comparisons. The starting mass in Sewer Escape is 0.008 kg. Reach 0.020 kg to afford a second tentacle there.

## Runtime captures

| Sewer Escape | Powers Sandbox |
| --- | --- |
| [Opening HUD and scale](01-basin.png) | [Body upgrades and remaining mass](03-upgrades.png) |
| [Mote close up](02-portrait.png) | [Slingshot aim and charge](04-draw.png) |
| | [Three simultaneous grabs](05-tentacles.png) |
| | [Splashdown impact](06-splash.png) |

The [capture script](../../godot/scripts/testing/mote_preview.gd) defaults to Blackwater and jumps to specific locks for the screenshots. The `--sewer` option selects Sewer Escape and the sandbox. It sets a close camera for the portrait and action shots and disables sandbox passive growth for reproducible prices. The [smoke test](../../godot/scripts/testing/smoke_test.gd) includes the [Blackwater route and input checks](../../godot/scripts/testing/blackwater_test.gd). The course test steers through the lock simulation, with separate input checks on the player. Physical controller feel and a manual playthrough are outside these automated checks.

## Fleet runs on December 12, 2026

| Job | Machine | Result | Peak RAM | CPU time |
| --- | --- | --- | ---: | ---: |
| `f261212-124542-5e371e` | DESKTOP-ITC50UT | First preview succeeded with six images | 1741 MB | 53.0 s |
| `f261212-124648-c73853` | backlash-bot-01 | Earlier launcher failed before starting Godot. The fleet template was corrected. | — | — |
| `f261212-131858-b64fc7` | DESKTOP-ITC50UT | Six images, exit 0. Godot warned about two objects at exit. The capture script now releases the scene before quitting. | 1507 MB | 21.0 s |
| `f261212-134551-b84f00` | backlash-bot-01 | Passed the Godot 4.7.1 smoke test including the three practice targets, exit 0 | 758 MB | 6.1 s |
| `f261212-134552-5f3226` | DESKTOP-ITC50UT | Final Forward+ preview on RTX 3070, six images and clean exit 0 | 1367 MB | 13.8 s |
| `f261212-140332-b158e5` | DESKTOP-ITC50UT | First Blackwater import identified two inferred types, subsequently corrected | 664 MB | 9.1 s |
| `f261212-140648-5030ca` | backlash-bot-02 | Action checks passed. Route test aimed at food behind the bars in lock 3. Test steering corrected. | 653 MB | 12.8 s |
| `f261212-140649-2e85a6` | DESKTOP-ITC50UT | Blackwater preview succeeded. Five images retained. Jumping between locks in the capture script had left a wheel open in the sixth. | 1251 MB | 14.9 s |
| `f261212-143344-b4ed5a` | PeterWorkLaptop | Passed all three scenes. Blackwater completed 40 locks, 14 crossing types and 120 meals in 685.38 simulated seconds, ending at 30.48 cm. | 665 MB | 15.1 s |
| `f261212-143022-86ac82` | DESKTOP-ITC50UT | Windows release export succeeded, 132,916,080 bytes. The gameplay files match the passing run. Only the test driver and capture script changed after export staging. | 713 MB | 36.1 s |
| `f261212-144401-6708c2` | DESKTOP-ITC50UT | Final Blackwater preview succeeded with six images. Confirmed the coil reaches the sluice valve in lock 13. | 1250 MB | 15.9 s |

Superseded queue entries `f261212-123027-0f7308`, `f261212-124209-9829fa`, `f261212-132815-13a8c1`, `f261212-134331-b3171e`, `f261212-135240-90e607` and `f261212-140455-8457d5` were cancelled before placement.
