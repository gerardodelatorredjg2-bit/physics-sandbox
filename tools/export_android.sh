#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$ROOT/build"
godot --headless --path "$ROOT" --export-debug "Android Universal (ARMv7 + ARM64)" "$ROOT/build/PhysicsSandbox-universal.apk"
echo "APK created at: $ROOT/build/PhysicsSandbox-universal.apk"
