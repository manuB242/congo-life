# CONGO LIFE

**CONGO LIFE** is an open-world game project inspired by Brazzaville, Republic of the Congo.

## Current status

**Godot 4 migration — initial project scaffold.** This branch introduces a minimal Godot project and a first third-person test scene. The files have been committed through GitHub, but the project has not yet been opened or run in Godot Editor. Do not treat it as a tested playable build.

## Engine and workflow

- **Engine:** Godot 4.x, using the Compatibility renderer as the initial low-hardware target.
- **Language:** GDScript.
- **Version control:** GitHub.
- **Target:** Android, with desktop testing during development.
- **AI-assisted workflow:** ChatGPT Android for planning and code changes; GitHub MCP for repository operations.

ChatGPT Android can create and edit project files in this repository. It does not run Godot Editor, compile the game, or package an APK inside the chat. A computer or a suitable remote development environment is still needed to open, test and export the project.

## First prototype

- Minimal 3D test area.
- CharacterBody3D player with basic keyboard movement and gravity.
- Third-person follow camera.
- Compatibility renderer.
- Android touch controls, mobile performance profiling, assets and APK export remain future tasks.

## Repository structure

```text
project.godot
Scenes/
  Main.tscn
Scripts/
  player.gd
Docs/
  GAME_DESIGN.md
  TECHNICAL_ARCHITECTURE.md
  ROADMAP.md
```

## Principles

1. Build and test a tiny playable slice before expanding the city.
2. Keep performance and device limitations visible in every technical decision.
3. Use only assets with compatible licenses and record attribution.
4. Treat Brazzaville as a researched inspiration; do not claim exact reconstruction without validation.
5. Do not add multiplayer, a full city or complex traffic before the core prototype works.

See the documentation in `Docs/`.
