# Ant Defence - playable web builds

Mini 3D tower defence made in Godot 4.7 (Compatibility renderer, non-threaded web export).

- v3: https://cryeong.github.io/ant-defence-play/v3/  (updated: cannons can go anywhere on the top except over the tower, door, trail, trees or other cannons; shells follow a planned curve that clears the hill and tower and burst on first contact. Cannons, trees and the alien now stand perpendicular to the hill surface (footprint-averaged normal); ?tilt=0..1 blends from upright (0) to fully perpendicular (1, default). one stair path; from wave 3 more and more ants climb up the hill from random sides; tap anywhere on the grassy top to place a cannon (green ghost = OK, red = not allowed); cannons lob splash shells on an arc and have a bigger range; upgrades start right away without the alien)
- v3b: https://cryeong.github.io/ant-defence-play/v3b/  (v3 before the surface-alignment update, kept for comparison)
- v3a: https://cryeong.github.io/ant-defence-play/v3a/  (first v3 build, kept for comparison: slope limit on placement, shells could pass through the hill)
- v2: https://cryeong.github.io/ant-defence-play/v2/  (the alien runs to each slot and builds; ants ~3x bigger and dark red; `?ants=0.7` / `?ants=1.5` scales ants)
- v1: https://cryeong.github.io/ant-defence-play/v1/  (unchanged)
- Godot project source (v3): `source/`; v2 snapshot: `source_v2/`; v1 snapshot: `source_v1/`

Controls (v3): swipe / mouse-drag left-right to turn the hill, pinch or scroll to zoom. Tap a spot on the grassy top to preview a cannon with its range ring, then tap Build (50 Goo); the alien runs there and builds it. Tap a green ring to plant a tree. Tap a built cannon to upgrade it (starts immediately, ~1.5 s). Tap green orbs to collect Goo. Red arrows show where the next wave comes from.
