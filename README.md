# CleaningGuy

A cleaning simulation game with chemistry crafting and life-sim elements, built in Godot 4.

## Art Style
- PS1 low-poly aesthetic
- Pixelated textures (64-128px)
- Vertex jitter and affine texture mapping

## Running the Game
1. Open project in Godot 4.2+
2. Press F5 to run

## Controls
- WASD: Move
- Mouse: Look
- E: Interact
- Left Click: Use tool
- Tab: Inventory
- Escape: Pause

## Project Structure
```
cleaningguy/
├── data/           # JSON game data
├── scenes/         # Scene files (.tscn)
├── scripts/        # GDScript files
│   ├── autoloads/  # Singleton managers
│   ├── player/     # Player systems
│   └── ...
├── shaders/        # Visual shaders
└── assets/         # Models, textures, audio
```

## Development Status
- [x] Phase 1: Foundation
- [ ] Phase 2: Data Layer
- [ ] Phase 3-11: See game_design_doc.md
