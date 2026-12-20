# CONGO LIFE — Technical Architecture

## 1. Engine decision

The project is migrating from Unreal Engine 5 as an initial candidate to **Godot 4.x**. The reason is practical: the current development constraints include a low-spec computer, a modest Android phone and a zero-FCFA budget. Godot is free and open source and offers a Compatibility renderer intended for broader graphics-hardware support.

This is a provisional engineering decision, not a guarantee that the existing PC or phone can comfortably run the editor. Actual compatibility must be tested.

## 2. Current scaffold

- `project.godot`: Godot project configuration, Compatibility renderer.
- `Scenes/Main.tscn`: main scene, floor, directional light and player.
- `Scripts/city_generator.gd`: selects the real-data city generator when the Brazzaville GeoJSON is present; retains the handcrafted street blockout as a fallback.
- `Scripts/osm_city_generator.gd`: creates a first 3D Brazzaville district from real OSM roads, building footprints, land-use areas, waterways, POIs and airport features. It crops the city around the central origin, gives buildings simple volumes, roof caps and collision, and includes Maya-Maya aeroway geometry. Import limits are conservative for mobile hardware.
- `Scripts/player.gd`: CharacterBody3D movement, gravity and runtime keyboard input actions.

The procedural district and Maya-Maya airport are geometric blockouts using primitive meshes and simple materials. The airport is an approximate game-inspired landmark, not an exact reconstruction or surveyed layout. Neither area is photorealistic or comparable to Call of Duty. The scaffold is committed but has not yet been opened or tested in Godot Editor. No APK exists.

## 3. Planned modules

- Player: movement, camera, touch controls and interaction.
- World: compact districts, environment props and scene organization.
- Vehicles: driving and interaction.
- Missions: objectives, triggers and mission state.
- Characters: dialogue and non-player character behaviour.
- UI: menus, HUD and accessibility.
- SaveSystem: local progress and settings.

Only player movement and a compact test area belong to the first prototype.

## 4. Rendering and mobile constraints

Start with the Compatibility renderer and conservative scene complexity. Use small textures, limited real-time lights, simple collision, low polygon counts and avoid expensive post-processing until profiling justifies it.

The actual target phone must be tested. The current phone has limited memory, so editor use and complex 3D workloads are not assumed to be feasible on-device.

## 5. Android workflow

ChatGPT Android plus GitHub MCP can prepare and commit text-based project files. This does not run the Godot editor or export an Android package.

A computer or remote workstation with Godot 4, Android export templates and the Android SDK is required for normal APK export. Any cloud workstation must be checked for price and GPU availability before use.

## 6. World data and licensing

OpenStreetMap may help with road-network references, subject to ODbL attribution and share-alike obligations. It does not provide complete building geometry, interiors, textures or guaranteed ground truth. Imported data must be reviewed and the project must keep appropriate attribution.

## 7. Source control

- Commit source, scenes and documentation.
- Do not commit generated cache folders such as `.godot/`, exported builds or secrets.
- Use Git LFS for large binary assets if needed and available.
- Keep a record of every external asset's source, license and attribution.

## 8. Validation checklist

Before calling the prototype playable:
- Open the project in the intended Godot 4 version.
- Resolve parser and resource errors.
- Verify character movement and camera.
- Verify collision and gravity.
- Test Android input and touch controls.
- Export and test on the actual target device.
- Measure frame rate, memory, package size, loading and thermal behaviour.
