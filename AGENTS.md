# AGENTS.md

## Scope
- Iron Ascent (`iron_ascent`) Flutter 3D RPG (`Iron-Mark/Hackathon-Shipathon_2026`, branch `main`).
- Follow root `C:\Codes Local\AGENTS.md` first, then this file.

## Environment / Stack
- Flutter `>=3.47.2` + Dart `^3.13.2`, `flutter_scene: 0.23.0` (`pubspec.yaml`, `pubspec.lock`). Web release builds use Flutter `3.50.0` for `--web-content-hash`.
- `tool/vercel_build.sh` — web deployment build script.

## Important Constraints
- Do **not** downgrade `pubspec.yaml` or `pubspec.lock` SDK constraints (`>=3.47.2` / `^3.13.2`) to match older local host SDKs.
- Avoid running `flutter analyze` or `flutter test` on Windows hosts where the analyzer/runner hangs; verify builds on CI or matching Flutter `>=3.47.2` environments.
