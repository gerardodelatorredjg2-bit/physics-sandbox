# Physics Sandbox — sprite atlases

The repository retains two verified 128×128 pixel-art atlases:
- ice_biome_atlas_128.png — frozen biome details.
- lava_biome_atlas_128.png — volcanic biome details.

The four additional atlas files previously committed were truncated PNGs and have been removed so Godot can import the project cleanly. The particle world and current HUD render procedurally and do not depend on those static atlases. New UI and object sprites can be added after being validated as complete PNG files.

The live particle renderer deliberately uses one low-resolution RGBA texture for performance. Physics lives in GDScript, not in the art assets.
