# CLAUDE.md

## Overview
Musica: native desktop music player for Windows, macOS and Linux.
Fully native. No web UI, no Electron, no Tauri.

UI source of truth: Figma — https://www.figma.com/design/46oWPbCtSe1vJM8KCuhLwm/Musica-template?node-id=0-1

## Tech stack
- Language: C++
- UI: Qt Quick (QML)
- Audio decoding: FFmpeg (all formats)
- Audio output: Qt Multimedia `QAudioSink` (fed with FFmpeg-decoded PCM)
- Library storage: SQLite via Qt Sql
- Build system: CMake + Ninja, C++20, Qt >= 6.5; FFmpeg found via pkg-config

## Features
- Playback: gapless, crossfade, equalizer, ReplayGain, shuffle, repeat.
- Library: watched folders + indexed library (database).
- Integrations: media keys, system tray, mini player.
- Packaging: dev builds only for now.

## Architecture
_Placeholders, fill in as code lands._
- `app/` — entry point, Qt app setup
- `ui/` — QML views and components (match Figma)
- `audio/` — FFmpeg decode, output, gapless/crossfade, EQ, ReplayGain
- `library/` — folder watcher, scanner, tag reader, database
- `platform/` — media keys, tray, per-OS integration

## Build and run
```sh
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Debug
cmake --build build
./build/musica
# optional, Linux: launcher entry + icon (needed for the icon on Wayland)
cmake --install build --prefix ~/.local
# optional: API docs with Doxygen (target exists only if doxygen is installed)
cmake --build build --target docs   # -> build/docs/html/index.html
```
Step-by-step plans live in `docs/steps/` (start with `01-first-window.md`).

## Conventions
- Follow the Figma design for all UI.
- UI font: Neutral Sans, bundled in `ui/assets/fonts/` (SIL OFL 1.1) and loaded at startup.
- Record every bundled third-party asset (fonts, icons) in `CREDITS.md`.
- App icon: `ui/assets/images/musica.svg` is the source; `platform/windows/musica.ico` and
  `platform/macos/musica.icns` are generated from it (regenerate both when it changes).
- Keep platform-specific code isolated under `platform/`.
- Doc comments in headers use `///` (or `///<` after a member) so Doxygen picks
  them up; plain `//` is for implementation notes and group labels.
- Code style and tests: TBD.

## Open questions
- [ ] Tests and code style
- [ ] Tags and album art handling
- [ ] Playlist format
- [ ] Theme / dark mode
- [x] Database choice: SQLite (Qt Sql)
- [x] Build system: CMake
