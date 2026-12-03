# Musica developer documentation {#mainpage}

Musica is a native desktop music player for Windows, macOS and Linux, written
in C++ with Qt Quick (QML), FFmpeg decoding and a SQLite library.

## Source layout
- `app/`: entry point, Qt app setup, global hotkeys
- `audio/`: FFmpeg decode, `QAudioSink` output, gapless and crossfade
- `library/`: folder scanner, tag reader, SQLite database, album model, playlists
- `ui/`: QML views and components (not covered by Doxygen)
- `platform/`: per-OS integration

## Build plans
The step-by-step plans are under **Related Pages**, starting with
`docs/steps/01-first-window.md`.

## Regenerating these docs
```sh
cmake -B build -G Ninja
cmake --build build --target docs
xdg-open build/docs/html/index.html
```
Settings are in `docs/Doxyfile`. On every push to `master`, the `docs`
workflow (`.github/workflows/docs.yml`) rebuilds them and publishes them to
GitHub Pages.
