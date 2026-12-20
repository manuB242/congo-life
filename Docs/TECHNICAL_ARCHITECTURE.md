# CONGO LIFE — Technical Architecture

## 1. Current status

This document records a provisional direction. No Unreal project or playable build has been created yet. Engine version, plugins and asset pipeline must be validated on a suitable development computer before implementation is committed.

## 2. Proposed engine

**Unreal Engine 5** is the current candidate because it supports third-person gameplay, world-building tools and Android packaging.

Important constraint: Unreal Engine's full editor and normal Android packaging workflow require a supported desktop development environment. The project should not assume that an Android phone can compile or run the editor.

If the available development hardware cannot handle UE5, evaluate a smaller prototype or a lighter engine before investing heavily in content.

## 3. High-level modules

Potential gameplay modules:
- Player: input, movement, camera and interaction.
- World: environment, streaming and world boundaries.
- Vehicles: vehicle control and interaction.
- Missions: objectives, triggers and mission state.
- Characters: dialogue and non-player character behaviour.
- UI: menus, HUD and accessibility.
- SaveSystem: local progress and settings.

Only the player and a compact world are required for milestone 0.1.

## 4. World data

OpenStreetMap may be useful for road networks and geographic reference, subject to its ODbL attribution and share-alike requirements. It does not provide complete building geometry, interiors, textures or guaranteed ground truth.

Any imported map data must be reviewed for:
- Attribution and license compliance.
- Coordinate system and scale.
- Data completeness and accuracy.
- Suitability for a fictionalized game environment.

Do not assume that an automated map conversion produces a faithful or optimized city.

## 5. Android performance strategy

The first technical test should measure:
- Frame rate and frame-time stability.
- Memory use.
- Package size.
- Loading time.
- Thermal behaviour during sustained play.
- Input responsiveness.

Use a small map, limited material complexity, conservative texture sizes and simple lighting while validating the target device.

## 6. Source control

GitHub is the project's source-control home.

Recommended practices:
- Commit documentation and source code.
- Use Git LFS for suitable large binary assets if needed and available.
- Do not commit generated build folders, caches, intermediate files or secrets.
- Add third-party asset license and attribution records.
- Keep large raw assets outside ordinary Git history where practical.

## 7. Development environment

The Android phone can manage issues, documentation and small text changes through GitHub.

A supported Windows workstation is expected for:
- Installing and running Unreal Editor.
- Creating and editing the Unreal project.
- Importing and optimizing 3D assets.
- Packaging and profiling Android builds.

Remote/cloud development is a possible future option, but availability, cost, GPU access and Android SDK configuration must be checked rather than assumed.

## 8. Technical risks

| Risk | Mitigation |
|---|---|
| Development hardware too weak | Validate a tiny scene first; consider alternatives if necessary. |
| Android device performance | Profile early on the actual target device. |
| Inaccurate city reconstruction | Combine map references with verified visual research and manual work. |
| Asset licensing | Track source, license and attribution for every external asset. |
| Scope growth | Keep milestone 0.1 deliberately small. |
