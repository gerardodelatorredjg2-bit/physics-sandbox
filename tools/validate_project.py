#!/usr/bin/env python3
"""Lightweight repository sanity checks; this is not a Godot/GDScript compiler."""
from pathlib import Path
import binascii
import re
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
REQUIRED = [
    "project.godot",
    "scenes/main.tscn",
    "scripts/main.gd",
    "scripts/granular_world.gd",
    "export_presets.cfg",
    "assets/app_icon.svg",
    "assets/material_icons.svg",
    "assets/sprites/generated_pack/ice_biome_atlas_128.png",
    "assets/sprites/generated_pack/lava_biome_atlas_128.png",
]
errors: list[str] = []

for relative in REQUIRED:
    if not (ROOT / relative).is_file():
        errors.append(f"Missing required file: {relative}")

def validate_png(path: Path) -> bool:
    """Check PNG signature, chunk boundaries, CRCs, and the final IEND chunk."""
    try:
        data = path.read_bytes()
    except OSError:
        return False
    if not data.startswith(b"\x89PNG\r\n\x1a\n"):
        return False
    pos = 8
    saw_ihdr = False
    saw_iend = False
    while pos < len(data):
        if pos + 12 > len(data):
            return False
        size = struct.unpack(">I", data[pos:pos + 4])[0]
        kind = data[pos + 4:pos + 8]
        end = pos + 8 + size
        if end + 4 > len(data):
            return False
        payload = data[pos + 8:end]
        expected_crc = struct.unpack(">I", data[end:end + 4])[0]
        if (binascii.crc32(kind + payload) & 0xffffffff) != expected_crc:
            return False
        if kind == b"IHDR":
            saw_ihdr = size == 13
        if kind == b"IEND":
            saw_iend = size == 0 and end + 4 == len(data)
            break
        pos = end + 4
    return saw_ihdr and saw_iend

project = (ROOT / "project.godot").read_text(encoding="utf-8") if (ROOT / "project.godot").exists() else ""
scene = (ROOT / "scenes/main.tscn").read_text(encoding="utf-8") if (ROOT / "scenes/main.tscn").exists() else ""
export = (ROOT / "export_presets.cfg").read_text(encoding="utf-8") if (ROOT / "export_presets.cfg").exists() else ""
world = (ROOT / "scripts/granular_world.gd").read_text(encoding="utf-8") if (ROOT / "scripts/granular_world.gd").exists() else ""
main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8") if (ROOT / "scripts/main.gd").exists() else ""

if 'run/main_scene="res://scenes/main.tscn"' not in project:
    errors.append("project.godot does not point to scenes/main.tscn")
if 'path="res://scripts/main.gd"' not in scene:
    errors.append("main.tscn does not attach scripts/main.gd")
for abi in ("architectures/armeabi-v7a=true", "architectures/arm64-v8a=true"):
    if abi not in export:
        errors.append(f"Android universal preset missing ABI: {abi}")
for method in ("paint_screen", "reset_world", "_simulate_step", "_step_granular", "_step_liquid", "_render_world"):
    if not re.search(rf"\bfunc\s+{re.escape(method)}\s*\(", world):
        errors.append(f"Granular simulation is missing {method}()")
for method in ("_build_hud", "_paint", "_toggle_pause", "_reset", "_layout_world", "_make_material_button"):
    if not re.search(rf"\bfunc\s+{re.escape(method)}\s*\(", main):
        errors.append(f"Main controller is missing {method}()")

if 'window/handheld/orientation=0' not in project:
    errors.append("Landscape orientation is not enabled")
if 'window/stretch/aspect="expand"' not in project:
    errors.append("Panoramic landscape expansion is not enabled")
if "textures/vram_compression/import_etc2_astc=true" not in project:
    errors.append("ETC2/ASTC import must be enabled for Android export")
for required_tuning in (
    "const GRID_W: int = 128",
    "const GRID_H: int = 48",
    "const SIM_HZ: float = 12.0",
    "const RENDER_HZ: float = 8.0",
    "const SPRITE_SCALE: int = 2",
):
    if required_tuning not in world:
        errors.append(f"Low-end performance setting missing: {required_tuning}")
if 'preload("res://assets/material_icons.svg")' not in main:
    errors.append("Material pixel-art icon atlas is not loaded by the HUD")
if 'preload("res://assets/sprites/generated_pack/ice_biome_atlas_128.png")' not in main:
    errors.append("Generated ice biome atlas is not used by the HUD")
if 'preload("res://assets/sprites/generated_pack/lava_biome_atlas_128.png")' not in main:
    errors.append("Generated lava biome atlas is not used by the HUD")

atlas_dir = ROOT / "assets/sprites/generated_pack"
for atlas in ("ice_biome_atlas_128.png", "lava_biome_atlas_128.png"):
    if not validate_png(atlas_dir / atlas):
        errors.append(f"Sprite atlas is missing or corrupt: assets/sprites/generated_pack/{atlas}")

if errors:
    print("Project validation FAILED:")
    for error in errors:
        print(f" - {error}")
    sys.exit(1)

print("Project validation OK: pixel-art HUD atlas, landscape mode, low-end tuning, Android ETC2/ASTC, and ARMv7/ARM64 preset.")
print("Note: this check does not compile GDScript or generate/test an APK.")
