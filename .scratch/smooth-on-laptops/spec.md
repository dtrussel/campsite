# Smooth on laptops

Status: ready-for-agent

Agreed with the user on 2026-12-27, after `/improve-codebase-architecture` on "the game stutters and lags on my laptop". The terms (graphics quality, warm-up) are in `GLOSSARY.md`. Tickets 01&ndash;06 are in `issues/`; start with 01.

## Problem Statement

The game stutters and runs slowly on an ordinary laptop. A player can change only the blur, which is a small part of the cost.

## What was measured

Software rendering (llvmpipe, no graphics card), 1280&times;720, the camp by day unless noted. Trust the order and the counts, not the exact shares: repeat readings drifted by up to 8%.

- **Sun shadows** are 645 of 965 draw calls and 1.37 of 1.75 million triangles. With them off, a frame takes 56% of the time. Everything casts, 45 m out, into 4 maps, the ink outlines included.
- **The ground shader** works the fixed map plan out again for every pixel: up to about 16%.
- **The post pass** about 12%, prop and character outlines 7%, glow 5%, grass 4%.
- **First uses:** the first mob of each kind takes about 40 ms (the second 1.4 ms), because its scene loads when it is first spawned. The first torch made one frame about 170 ms longer.
- **Scripts and physics** take 0.8 ms a frame by day and 1.9 ms with 14 mobs. Pooling mobs or moving code to C++ would not help.

## Solution

1. Measure: a frame budget in the checks, a frame-rate display, frame times in the playtest log.
2. Spend much less on sun shadows for everyone.
3. Warm a run up behind the loading screen.
4. One graphics quality setting: Low, Medium or High.
5. Paint the ground once, while the camp loads.

## Targets

On the user's laptop, at 1280&times;720 with 14 mobs on the field: a steady 60 fps on Medium, at least 30 fps on Low. The laptop's model, and whether they play maximised, are still to be told.

## Implementation Decisions

- **The look:** changes for everyone may alter the picture only where it is not noticed in normal play. The user approves before-and-after pictures of day, sunset and night before anything that changes the look is merged.
- **Delivery:** each ticket lands by itself, with its own measurements, so the user can try it before the next lands.
- **Shadows:** the far forest keeps casting on High, because without it the sunset by the forest edge visibly changes. Medium and Low drop it. Keeping outlines out of the shadow maps needs a small trial: Godot has no per-pass switch.
- **Warm-up:** at most 3 s longer loading on the user's laptop. If that is too tight, the Moon-Eater loads during the day before its night.
- **Graphics quality:** one row in the pause menu. It is a device setting (`user://settings.cfg`), not profile or run state. The title screen follows it. One module owns it and is the only place that knows what each level costs.

| | High | Medium | Low |
|---|---|---|---|
| Sun shadows | all | nearer, no far forest | none, brightness corrected |
| Blur (default) | Soft | Off | Off |
| Outlines on props | yes | no | no |
| Glow | yes | yes | no |
| Grass | all | all | half |
| 3D picture, at most | window size | 720 lines | 540 lines |

- Heroes and mobs keep their outlines, and menus and text stay sharp, on every level.
- **Blur** keeps its own row. Picking a level sets blur to that level's default; the player may change it after. A blur setting saved before levels existed is kept.
- **First start:** everyone starts on Medium, current players too. If the game stays under 30 fps for 20 s, it suggests Low once. It never changes the level by itself.
- **Ground:** baked while the camp loads, never shipped as a file, so it always matches the map plan. Its time counts toward the 3 s.

## Testing Decisions

- Draw calls and triangles for a set day and night view are held to a budget in `tools/check.sh`. They need a renderer (Xvfb), not a graphics card. Milliseconds are never pass/fail.
- Pure parts get unit tests; settings and the log get a smoke scenario.

## Out of Scope

- Smoothing movement between physics steps. Looked at again if the game still feels jerky once it is fast enough.
- Batching the forest, compressing textures, pooling mobs, C++.
- Rules, balance and the save format.
