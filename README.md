# Ant Defence - playable web builds

Mini 3D tower defence made in Godot 4.7 (Compatibility renderer, non-threaded web export).

- v2: https://cryeong.github.io/ant-defence-play/v2/  (the alien runs to each slot and builds; ants ~3x bigger and dark red; `?ants=0.7` / `?ants=1.5` scales ants on top of that)
- v1: https://cryeong.github.io/ant-defence-play/v1/  (unchanged)
- Godot project source (v2): `source/`; v1 snapshot: `source_v1/`

Controls: swipe / mouse-drag left-right to turn the hill, pinch or scroll to zoom, tap a glowing ring to order a tree (green) or cannon (orange), tap a built cannon to order an upgrade, tap green orbs to collect Goo. The alien runs to each slot, builds for about 1.8 s, then the building appears. Several orders queue up (numbered).
