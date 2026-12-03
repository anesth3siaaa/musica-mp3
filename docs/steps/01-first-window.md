# Step 01 — First window: library grid + basic playback

## Goal
A native Qt Quick window that matches the Figma "your library" screen
(`Desktop - 1`, node `1:2`). With it you can:

1. Add a music folder.
2. Scan it into a SQLite library (tags and cover art read with FFmpeg).
3. Browse albums as a cover grid.
4. Click an album to play it with FFmpeg decoding and Qt audio output.
5. Play/pause, go to the next/previous track, see the current track, and seek on the progress bar.

## Decisions made in this step
These close two of the open questions in `CLAUDE.md`.

| Topic | Decision | Why |
|---|---|---|
| Build system | **CMake ≥ 3.21 + Ninja**, C++20 | Already suggested; first-class Qt 6 support (`qt_add_qml_module`). |
| Qt version | **Qt ≥ 6.5** (developed on 6.12) | `loadFromModule`, per-corner `Rectangle` radii, `startSystemMove/Resize`. |
| Database | **SQLite via Qt Sql (`QSQLITE`)** | Embedded, zero-config, ships with Qt on all three OSes. |
| Audio output | **FFmpeg decode → swresample → `QAudioSink`** (Qt Multimedia) | FFmpeg handles every format. `QAudioSink` is a thin cross-platform output, so no Qt media backend is involved. Output is always one fixed format (float or s16, stereo, device rate), which keeps gapless and crossfade simple later. |
| FFmpeg discovery | `pkg-config` | Works on Linux and macOS (Homebrew). Windows will need vcpkg or a prebuilt package (see Next steps). |
| Window chrome | Frameless window with a custom title bar, as in Figma | Uses `startSystemMove`/`startSystemResize`, so native snapping and Wayland behaviour still work. |
| Font | `Neutral Sans`, with the system sans as fallback | The font is not bundled yet (licence/source TBD). |

## In scope
- `app/main.cpp`: app setup and wiring.
- `audio/Decoder`: FFmpeg open, decode, resample, seek.
- `audio/AudioEngine`: a decode thread fills a PCM buffer, and a `QAudioSink` pulls from it.
- `audio/Player`: the queue plus a QML-facing API (play/pause/next/prev/seek, now playing).
- `library/Database`: schema (`folders` and `tracks` tables).
- `library/TagReader`: FFmpeg metadata, duration and embedded cover. Falls back to `cover.jpg`/`folder.jpg`.
- `library/Library`: watched folders, background scan, album model, album tracks.
- `ui/`: `Main.qml`, `Theme.qml`, `TitleBar.qml`, `TabSwitch.qml`, `IconButton.qml`, `AlbumGrid.qml`, `PlayerBar.qml`.
- Icons exported from Figma into `ui/assets/icons/`.

## Out of scope (later steps)
- Playlists tab (shown in the UI, not functional yet).
- List view (the view toggle icon is shown but does nothing yet).
- Settings screen. For now **the settings button opens "add folder"**.
- Queue menu (☰).
- Live folder watching (rescan happens at startup and when a folder is added).
- Gapless, crossfade, EQ, ReplayGain, shuffle/repeat.
- Media keys, tray, mini player.
- Tests and code style.

## Done when
- [ ] `cmake -B build -G Ninja && cmake --build build` succeeds.
- [ ] `./build/musica` opens a frameless window that looks like Figma `Desktop - 1`.
- [ ] Window can be moved by dragging the title bar, resized from the edges, and minimized/maximized/closed with the title bar buttons.
- [ ] Adding a folder fills the grid with album covers. The albums are still there after a restart.
- [ ] Clicking an album plays it. Play/pause, next and previous work, and the progress bar moves and can be clicked to seek.
- [ ] When a track ends, the next one starts.

## Build & run
```sh
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Debug
cmake --build build
./build/musica
```
Library DB: `$XDG_DATA_HOME/Musica/Musica/library.db` (Linux). Covers cache: `$XDG_CACHE_HOME/Musica/Musica/covers/`.

## Next steps (candidates for step 02)
- Settings screen from Figma (folders management first).
- List view and album detail/track list.
- Folder watcher (`QFileSystemWatcher` + debounced incremental rescan).
- Gapless: the decode thread opens the next track before the current one ends (the fixed output format already allows it).
- Windows FFmpeg via vcpkg; decide on bundling Neutral Sans.
